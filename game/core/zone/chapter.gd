extends RefCounted
## Input-independent story. The scene renders this state, including the
## close-ups. Tests and live games go through the same interactions.
const Record:=preload("record.gd")
const Plan:=preload("plan.gd")
const Games:=preload("games.gd")
const Story:=preload("story.gd")
const ACTIVE:=["tray","pairs","table","beat","crown","stamp"]
const TASKS:=["tray","pairs","table","beat","post","gate"]
const FLOOR:=1./90.
var plan:=Plan.new()
var book:Record
var mode:="intro"
var page:=""
var spot:=""
var action:Games
var position:=Plan.HOME
var speed:=Vector2.ZERO
var yaw:=Plan.SPAWN_YAW
var gaze:=.0
var paused:=false
var elapsed:=.0
var step_time:=.0
var closing:=.0
var focus:=0
var near:=""
var going:=""
var path:Array[Vector2]=[]
var buttons:Array[Dictionary]=[]
var title:=""
var words:=""
var voice:=""
var tell:Array=[]
var person:=0
var selected:=""
var events:Array[Dictionary]=[]
var _before_pause:=0
var _moderate:=.0
var _last_step:=.0
var _answer:=false
var _store:Dictionary={}


func _init(options:Dictionary={},prior:Variant=null,case_id:String="") -> void:
	book=Record.new(options,prior,case_id)
	_store=prior.get("screen",{}) if book.restored and prior.get("screen",{}) is Dictionary else {}
	if book.restored:
		position=Plan.approach(book.card.anchor)
		var x:Variant=_store.get("x")
		var z:Variant=_store.get("z")
		if (x is int or x is float) and (z is int or z is float):
			var saved_point:=Vector2(x,z)
			if saved_point.is_finite() and plan.clear(saved_point):
				position=saved_point
		if book.card.intro:
			_resume()
	if mode=="intro":
		_open("intro")
		_choice("enter","Во двор")
		_choice("leave","В меню",2)
		_emit("voice","zone_gate")


func _resume() -> void:
	var scene:=str(_store.get("mode","walk"))
	var id:=str(_store.get("spot",""))
	var pending:=str(_store.get("page",""))
	if id in TASKS:
		spot=id
	_face()
	var details:Dictionary=_store.get("activity",{}) if _store.get("activity",{}) is Dictionary else {}
	var task:=str(_store.get("task",""))
	var saved_names:Variant=_store.get("tell",[])
	if saved_names is Array:
		for who:Variant in saved_names:
			if who is String and who in book.contacts and not tell.has(who):
				tell.append(who)
	if scene in ["closing","result"] and book.released():
		_result()
		return
	if pending=="bun" and book.done("tray") and book.card.bun=="":
		_bun()
		return
	if book.card.crown=="playing" and task!="crown":
		task="crown"
		details.clear()
	if task=="crown" and book.card.crown=="playing" or task=="stamp" and not tell.is_empty() and not book.snitch() or task in Record.WORK and not book.done(task):
		_start(task,details,false)
		if action.rating>=0:
			_finished()
		else:
			pause(true)
		return
	if pending=="points" and book.card.crown in ["won","lost"]:
		_crown_result()
		return
	_walk()


func snapshot() -> Dictionary:
	var out:=book.checkpoint()
	var active_task:=mode in ACTIVE or mode=="talk" and page in ["rating","sign"]
	var screen:={"spot":spot,"page":page,"mode":mode,"x":position.x,"z":position.y,"tell":tell.duplicate()}
	if action and active_task:
		screen.task=action.kind
		screen.activity=action.snapshot()
	out.screen=screen
	return out


func _emit(event:String,value:String="") -> void:
	events.push_back({"event":event,"value":value})


func _save() -> void:
	book.card.steps=int(book.card.steps)+1
	_emit("save")


func _open(state:String,panel:String="") -> void:
	mode=state
	page=panel
	buttons.clear()
	focus=0
	step_time=.0
	title=""
	words=""
	voice=""
	_emit("screen",state)
	if state!="walk" and state!="tray":
		path.clear()
		going=""
		speed=Vector2.ZERO


func _talk(id:String,heading:String,body:String,clip:String="") -> void:
	_open("talk",id)
	title=heading
	words=body
	voice=clip
	_emit("voice",clip)
	_face()


func _choice(id:String,label:String,tone:int=0) -> void:
	buttons.push_back({"id":id,"label":label,"tone":tone})


func _walk() -> void:
	_open("walk")
	near=proximity()
	action=null
	tell.clear()
	_emit("hush")


func proximity() -> String:
	if mode!="walk":
		return ""
	var closest:=""
	var distance:=INF
	for id:String in locations():
		var d:=position.distance_squared_to(Plan.approach(id))
		if d<distance and Plan.near(position,id):
			closest=id
			distance=d
	return closest


func locations() -> Array:
	var all:=TASKS.duplicate()
	if book.card.post and book.card.amends=="" and not book.snitch():
		for id:String in Plan.JETS:
			if id not in book.card.boats:
				all.append(id)
	return all


func next() -> String:
	if going!="":
		return going
	if book.snitch() or book.released():
		return "gate"
	if book.card.bun=="kept":
		return "beat"
	if book.card.post and book.card.boats.size()==3 and book.card.amends=="":
		return "post"
	for id:String in Record.WORK:
		if not book.done(id):
			return id
	return "gate"


# The 90 Hz body alternates one and two ticks on a 60 Hz screen. Render
# the last segment continuously so a planted shoe and the camera follow
# the same position even when the frame rate and tick rate differ.
func view_position() -> Vector2:
	if mode in ["walk","tray"] and not paused:
		return position-speed*clampf(FLOOR-_moderate,.0,FLOOR)
	return position


func target() -> Vector2:
	if mode=="tray" and action and action.bowls<3:
		return Plan.STOPS[action.bowls]
	return Plan.approach(next())


func _face() -> void:
	if spot in Plan.ACTORS:
		var v:=Plan.actor(spot)-position
		yaw=atan2(-v.x,-v.y)
	elif spot in Plan.LETTER_VIEW:
		var view:Vector2=Plan.LETTER_VIEW[spot]
		yaw=atan2(-view.x,-view.y)-.281


func _personal() -> void:
	if spot not in book.memories or spot in book.card.answers or book.snitch():
		return
	var note:Dictionary=book.memories[spot]
	_choice("heard","Про меня  ·  "+str(note.place),2)


func _answer_note(honest:bool) -> void:
	if not spot in book.memories or spot in book.card.answers:
		return
	var text:="Вот что, Зуев. Все ошибаются. Труднее прийти и сказать человеку об этом."
	if not honest:
		text="А ты смешной. В гости бы тебя позвал. Если б из гостей домой ты уходил налегке."
	book.card.answers[spot]="open" if honest else "joke"
	_talk("replied","Слышали про тебя",text)
	_choice("continue_talk","Вернуться к делу")
	_save()


func _address(id:String) -> void:
	if not id in locations():
		return
	spot=id
	book.card.anchor=spot
	person=0
	path.clear()
	going=""
	_face()
	if spot in Plan.JETS:
		book.card.boats.append(spot)
		_emit("cue","letter")
		_talk("found","Кораблик  %d / 3"%book.card.boats.size(),Story.note(book.card.boats.size()-1))
		_choice("back","Оставить у себя")
		_save()
	elif id=="gate":
		_gate()
	elif book.snitch():
		_talk("short","Больше не свои",Story.aside(book,id))
		_choice("back","Пойти к воротам")
	elif id=="post":
		_post()
	elif id=="beat" and book.card.bun=="kept":
		_talk("bread","Делим пополам","От Нины? Да я же сказал, что сыт. Ладно, держи ложку, сейчас устроим тебе концерт.")
		book.share_bun()
		if not book.done(id):
			_choice("again","Что за концерт?")
		_choice("back","Потом загляну")
		_emit("cue","pair")
		_save()
	elif book.done(id):
		_talk("short","После смены",Story.aside(book,id))
		if id=="table" and book.can_bet():
			_choice("bet","Сыграть за авторитет",1)
		_choice("back","Увидимся")
	else:
		_work_offer(id)
	if id in TASKS and buttons.size()<4:
		_personal()


func _work_offer(id:String) -> void:
	var clip:String=Story.VOICES[id]
	var side:String=Story.LINE[clip]+" "+Story.INSTRUCTION[id]
	_talk("offer",Story.WORK[id],side,clip)
	_choice("start","Начнём")
	_choice("back","Зайду позже",2)


func _gate() -> void:
	if book.snitch():
		_talk("out","Досрочно","Ты указал в объяснении %s. Вышел раньше на %s. Отношения на воле этим не закончились."%[book.guest_names(book.card.told),Record.hours(book.card.credit)],"zone_done")
		_choice("free","Забрать вещи")
		_choice("back","Ещё круг по двору",2)
	elif book.released():
		var notice:="Характеристику напишут те, кому помог. Собирай вещи."
		if book.can_bet():
			notice="Шайба зовёт сыграть за авторитет. Выйдешь сейчас — стол останется за ним."
		elif book.card.crown=="lost":
			notice="Даже проигранное слово не продлевает срок. В Броде узнают, кто теперь хозяин стола."
		_talk("out","Срок окончен",notice)
		_choice("free","Выйти на волю")
		_choice("back","Остаться во дворе",2)
		_choice("deal","Сдать знакомых",1)
	else:
		_talk("terms","До выхода %d из 3"%book.marks(),"Три разных дела — и ты свободен. Можно по-другому. Знаешь, кто ещё замешан? За объяснение с именами я срежу срок.")
		_choice("back","Я лучше поработаю")
		_choice("deal","Посмотреть дело",1)


func _post() -> void:
	if book.card.amends!="":
		_talk("short","Письмо отправлено",Story.aside(book,"post"))
		_choice("back","Спасибо, Захарыч")
	elif not book.card.post:
		_talk("post","Бумажная флотилия","Ветер унёс письмо Вите. Митя успел сложить три кораблика. Найдёшь все — отправлю твоё извинение в город. Уважение +2.","zone_post")
		_choice("seek","Верну письмо")
		_choice("back","В другой раз",2)
	elif book.card.boats.size()<3:
		_talk("post_again","Нашёл %d из 3"%book.card.boats.size(),Story.aside(book,"post"))
		_choice("map","Посмотреть двор")
		_choice("back","Продолжу поиск")
	else:
		_contacts(false)


func _contacts(deal:bool) -> void:
	selected=book.contacts[person]
	var who:=book.name_of(selected)
	if deal:
		var line:="Папка из Брода. "+("Свидетель" if selected in book.bystanders else "В списке") +" — "+who+". "+("Выбери одно имя или назови всех. " if book.contacts.size()>1 else "")
		line+="В городе это запомнят. Уважение и друзья во дворе пропадут."
		_talk("deal","Объяснение  %d / %d"%[person+1,book.contacts.size()],line,"zone_deal" if person==0 else "")
		_choice("single","Указать  ·  "+who,1)
		if book.contacts.size()>1:
			_choice("everyone","Сдать всех  ·  %d"%book.contacts.size(),1)
	else:
		var body:="Письмо вернул. За это один конверт на волю. Напишем по-честному? «Я тебя подставил. Прости. Зуев»."
		_talk("write","Кому написать  %d / %d"%[person+1,book.contacts.size()],body)
		_choice("send","Написать  ·  "+who)
	if book.contacts.size()>1:
		_choice("switch","Следующее имя",2)
	_choice("back","Закрыть папку" if deal else "Позже",2)


func _offer_sign(everyone:bool) -> void:
	tell=book.contacts.duplicate() if everyone else [selected]
	var credit:=Record.hours(book.reduction(tell.size(),3))
	_talk("stamp",Story.WORK.stamp,"%s. До %s скостят. "%[book.guest_names(tell),credit]+Story.INSTRUCTION.stamp)
	_choice("seal","Ставить печати")
	_choice("back","Я передумал",2)


func _offer_bet() -> void:
	_talk("bet",Story.WORK.crown,"Партия до пяти. Победишь — весь двор за тобой. Проиграешь — лишишься уважения. Без реванша.","zone_bet")
	_choice("back","Ставка велика",2)
	_choice("risk","Ставлю своё слово",1)


func _bun() -> void:
	spot="tray"
	_talk("bun","Булка с корицей",Story.LINE.zone_extra,"zone_extra")
	_choice("share","Отнесу Вите  ·  уважение +1")
	_choice("eat","Съем сам  ·  теннис проще",2)


func _start(task:String,prior:Dictionary={},store:bool=true) -> void:
	if not task in ACTIVE:
		return
	if task=="crown":
		spot="table"
		book.card.crown="playing"
	elif task=="stamp":
		spot="gate"
	else:
		spot=task
	_open(task)
	action=Games.new()
	var grade:=book.level(task)
	if task in ["table","crown"] and book.card.bun=="eaten":
		grade=maxi(-2,grade-1)
	action.begin(task,grade,int(book.card.tries.get(task,0)),prior)
	if task=="tray" and prior.is_empty():
		position=Plan.AT.tray
		yaw=-PI*.46
		gaze=.0
	speed=Vector2.ZERO
	_emit("hush")
	_emit("cue","rustle")
	if store:
		_save()


func _crown_result() -> void:
	var won:bool=book.card.crown=="won"
	var clip:="zone_top" if won else "zone_lost"
	_talk("points",book.title(),Story.LINE[clip],clip)
	_choice("back","Пойти во двор")


func _finished() -> void:
	var task:=action.kind
	var score:=action.rating
	if task=="crown":
		book.gamble(score>=2)
		_crown_result()
	elif task=="stamp" and score>0:
		var credit:=Record.hours(book.reduction(tell.size(),score))
		_talk("sign","Подписать объяснение?","%s Сократят на %s. Вызовут тех, кого ты указал — %s. После подписи не отменить."%[action.summary(),credit,book.guest_names(tell)])
		_choice("back","Порвать лист",2)
		_choice("sign","Подписать и сдать",1)
		if score<3:
			_choice("retry","Новый бланк",2)
	elif task=="stamp":
		_talk("rating","Не приняли","Печать должна попасть на линию в цветном поле. Этот лист я верну.")
		_choice("retry","Ещё один бланк")
		_choice("back","Порвать лист",2)
	else:
		var quote:String=Story.RESULT[task][score]
		var clip:=""
		if task=="tray" and score<=1:
			clip="zone_miss"
		elif task=="pairs" and score>=2:
			clip="zone_pair"
		elif task=="beat" and score>=2:
			clip="zone_hit"
		var change:=score if score>0 else -1
		_talk("rating",action.summary(),quote,clip)
		if score<=1:
			_choice("retry","Попробовать снова")
		_choice("take","Закрыть дело  ·  уважение %+d"%change,0 if score>=2 else 2)
		if score==2:
			_choice("retry","Улучшить",2)
	_emit("cue","pair" if score>=2 else "drop")
	_save()


func _accept() -> void:
	var task:=action.kind
	book.shift(task,action.rating)
	if task=="tray" and action.rating>=2:
		_bun()
	else:
		_walk()
		var notice:="Дело закрыто   ·   %d из 3"%mini(3,book.marks())
		if book.can_bet():
			notice="Шайба зовёт сыграть за авторитет"
		elif book.released():
			notice="Вера ждёт у ворот"
		_emit("toast",notice)
	_save()


func _leave() -> void:
	_emit("finish","left")


func _out() -> void:
	_open("closing")
	closing=.0
	if not book.snitch():
		_emit("voice","zone_free")
	_emit("cue","gate")
	_save()


func _result() -> void:
	_open("result")
	title=book.title()
	words=Story.ending(book)
	_choice("return","В Солнечный Брод")
	_emit("voice","zone_home")


func pause(on:bool) -> void:
	if on==paused or mode=="result":
		return
	paused=on
	if paused:
		_before_pause=focus
		focus=0
	else:
		focus=_before_pause
	_emit("paused","on" if paused else "off")


func menu() -> Array[Dictionary]:
	if paused:
		var items:Array[Dictionary]=[{"id":"resume","label":"Продолжить","tone":0}]
		if mode in ACTIVE and mode!="crown":
			items.append({"id":"abandon","label":"Отложить дело","tone":2})
		items.append({"id":"leave","label":"В меню" if book.practice else "Сохранить и в меню","tone":2})
		return items
	return buttons


func selection() -> String:
	var choices:=menu()
	return choices[clampi(focus,0,choices.size()-1)].id if not choices.is_empty() else ""


func show_map() -> void:
	_open("map")
	for id:String in locations():
		_choice("go_"+id,Plan.NAMES[id])
		if id==next():
			focus=buttons.size()-1
	_choice("back","Во двор",2)


func navigate(id:String) -> void:
	if id not in locations() or mode!="walk":
		return
	if Plan.near(position,id):
		_address(id)
		return
	path=plan.path(position,Plan.approach(id))
	if path.is_empty():
		return
	going=id


func command(code:String) -> void:
	if code=="" or _answer:
		return
	if code=="pause":
		if mode=="result":
			code="return"
		else:
			pause(not paused)
			return
	if code=="back" and paused:
		pause(false)
		return
	if code=="map" and not paused:
		if mode=="walk" or mode=="talk" and page=="post_again":
			show_map()
		elif mode=="map":
			_walk()
		return
	var choices:=menu()
	if not choices.is_empty():
		if code in ["up","down","left","right","next"]:
			focus=posmod(focus+(-1 if code in ["up","left"] else 1),choices.size())
			_emit("cue","select")
			return
		if code=="accept":
			code=selection()
		var found:=false
		for item:Dictionary in choices:
			if item.id==code:
				found=true
				break
		if not found:
			if code=="back":
				pause(true)
			return
	if code=="leave":
		_leave()
		_answer=true
		return
	if paused:
		if code=="resume":
			pause(false)
		elif code=="abandon":
			pause(false)
			book.tried(action.kind)
			_walk()
			_save()
		return
	if code=="back" and choices.is_empty():
		pause(true)
		return
	if mode=="closing" and code in ["accept","skip"]:
		_result()
		return
	if mode in ACTIVE:
		action.choose(code)
		_game_events()
		return
	if mode=="walk":
		if code=="accept":
			if near!="":
				_address(near)
			else:
				_emit("toast","Открой план двора и выбери, к кому идти")
		elif code.begins_with("go_"):
			navigate(code.trim_prefix("go_"))
		elif code=="center":
			gaze=.0
		return
	if code.begins_with("go_") and mode=="map":
		_walk()
		navigate(code.trim_prefix("go_"))
		return
	_emit("cue","select")
	match code:
		"enter":
			book.card.intro=true
			_walk()
			if book.card.minutes==2880:
				_emit("voice","zone_visit")
			_save()
		"back":
			_walk()
		"start":
			_start(spot)
		"heard":
			var note:Dictionary=book.memories[spot]
			_talk("personal",str(note.place),str(note.text))
			_choice("open","Есть такое. Исправлю.")
			_choice("joke","Слухи растут, а я худею.",2)
		"open","joke":
			_answer_note(code=="open")
		"continue_talk":
			_address(spot)
		"again":
			_work_offer(spot)
		"risk":
			_start("crown")
		"bet":
			_offer_bet()
		"take":
			_accept()
		"eat","share":
			book.card.bun="kept" if code=="share" else "eaten"
			_walk()
			if code=="eat":
				_emit("toast","Наелся  ·  проще играть в теннис")
			_save()
		"seek":
			book.card.post=true
			_walk()
			_emit("toast","Три кораблика на плане двора")
			_save()
		"send":
			book.post_letter(selected)
			_emit("cue","letter")
			_post()
			_save()
		"retry":
			book.tried(action.kind)
			_start(action.kind)
		"switch":
			person=posmod(person+1,book.contacts.size())
			_contacts(page=="deal")
		"deal":
			_contacts(true)
		"single","everyone":
			_offer_sign(code=="everyone")
		"seal":
			_start("stamp")
		"sign":
			book.inform(tell,action.rating)
			_gate()
			_save()
		"free":
			_out()
		"return":
			_emit("finish",book.result().outcome)
			_answer=true


func _game_events() -> void:
	if not action:
		return
	for id:String in action.events:
		if id=="save":
			_save()
		else:
			_emit("cue",id)
	action.events.clear()
	if action.rating>=0:
		_finished()


func turn(amount:float) -> void:
	if not paused and mode in ["walk","tray"]:
		gaze=wrapf(gaze+amount,-PI,PI)


func _walk_tick(dt:float,stick:Vector2,run:bool,steady:bool) -> void:
	var travel:=stick.rotated(-gaze).limit_length(1.)
	var carry:=mode=="tray"
	if travel.length_squared()>.015:
		path.clear()
		going=""
	var pace:=(1.71 if steady else 4.88 if run else 2.87) if carry else (5.37 if run else 3.33)
	if going!="":
		while not path.is_empty() and position.distance_to(path[0])<.086:
			path.pop_front()
		if path.is_empty() or position.distance_to(Plan.approach(going))<.194:
			_address(going)
			return
		pace=minf(4.16,position.distance_to(path[0])/dt)
		travel=position.direction_to(path[0])
		if not plan.line(position,path[0]) and Plan.near(position,going):
			_address(going)
			return
	var acceleration:=17.7
	if carry:
		acceleration=5.66 if steady else 20.8 if run else 10.35
	speed=speed.move_toward(travel*pace,acceleration*dt) if going=="" else travel*pace
	var moved:=plan.move(position,speed*dt)
	speed=(moved-position)/dt
	position=moved
	if going!="" and speed.length_squared()<.01:
		if Plan.near(position,going):
			_address(going)
		else:
			going=""
			path.clear()
		return
	if speed.length_squared()>.045:
		yaw=lerp_angle(yaw,atan2(-speed.x,-speed.y),1.-exp(-dt*11.57))
		_last_step+=speed.length()*dt
		if _last_step>.83:
			_last_step=.0
			_emit("cue","step")
	if carry:
		action.carry(dt,position,speed,steady)
	else:
		near=proximity()


func step(delta:float,stick:Vector2=Vector2.ZERO,run:bool=false,steady:bool=false) -> void:
	if paused or _answer or delta<=.0 or not is_finite(delta):
		return
	var dt:=minf(delta,.184)
	elapsed+=dt
	step_time+=dt
	if mode not in ["intro","result","closing"]:
		book.card.elapsed+=dt
	if mode=="closing":
		closing+=dt
		if closing>=5.1:
			_result()
		return
	if mode!="walk" and mode not in ACTIVE:
		return
	_moderate+=dt
	while _moderate>=FLOOR:
		_moderate-=FLOOR
		if mode in ["walk","tray"]:
			_walk_tick(FLOOR,stick,run,steady)
		if mode in ACTIVE:
			action.tick(FLOOR,stick.x)
			_game_events()
		if mode!="walk" and mode not in ACTIVE:
			_moderate=.0
			break


func report() -> Dictionary:
	var out:=book.result()
	out.state="paused" if paused else mode
	out.active=true
	out.mode=mode
	out.page=page
	out.paused=paused
	out.restored=book.restored
	out.ready=book.released()
	out.can_bet=book.can_bet()
	out.title=title
	out.position=[position.x,position.y]
	out.spot=spot
	out.near=near
	out.going=going
	out.next=next()
	out.target=[target().x,target().y]
	out.marks=book.marks()
	out.steps=book.card.steps
	out.bun=book.card.bun
	out.boats=book.card.boats.duplicate()
	out.accepted=book.card.post
	out.controls=menu().map(func(cmd:Dictionary)->String: return cmd.id)
	out.selection=selection()
	out.caption=words
	out.status=book.title()
	if action:
		out.activity=action.snapshot()
		out.activity.type=action.kind
		out.activity.rating=action.rating
		out.activity.clock=action.clock
		match action.kind:
			"table","crown":
				out.activity.serve=action.game.serve
				out.activity.paddle=action.game.player
				out.activity.ball=[action.game.ball.x,action.game.ball.y,action.game.ball.z]
				out.activity.smash=action.game.ready_to_hit()
			"stamp":
				out.activity.x=action.stamp_x
				out.activity.target=action.stamp_spot
				out.activity.tolerance=action.stamp_w
			"beat":
				out.activity.beat=action.beat
				out.activity.window=action.limit
			"pairs":
				out.activity.peek=action.peek
				out.activity.flip=action.flip
				out.activity.selection=action.index
				out.activity.view=[]
				for i in 8:
					out.activity.view.append(action.socks[i] if action.peek>0 or i in action.picked or i in action.paired else -1)
	return out

