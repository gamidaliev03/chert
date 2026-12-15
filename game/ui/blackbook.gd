extends Control

## A frozen frame of the street stays behind the notebook. It has no scene
## of its own and never advances the world clock or the chase.
const Fate:=preload("res://sim/infamy.gd")
const Cast:=preload("res://ui/faces.gd")
const SKETCHES:=[
	preload("res://art/brod/sprint.png"),preload("res://art/brod/drive.png"),
	preload("res://art/brod/trolley.png"),preload("res://art/brod/skim.png")
]
const YARD_ART:=[SKETCHES[2],SKETCHES[1],preload("res://art/brod/wheels.png"),preload("res://art/brod/landing.png")]
const BASE:=Vector2(1240.,704.)
const BOARD:=Color("#0e252e")
const SOFT:=Color("#14363f")
const DEEP:=Color("#0a1c25")
const CREAM:=Color("#fff5d8")
const LOW:=Color("#aecccf")
const SKY:=Color("#78d5ff")
const ACID:=Color("#6eebba")
const GOLD:=Color("#ffcb45")
const RED:=Color("#ff7359")
const Day:=preload("res://sim/yard_day.gd")
const TABS:=["Навыки","Счета","Знакомые","Двор"]
const TITLES:=["Делать ноги","Дать газу","Не растрясти","Свои люди"]
const TAGS:=["Разгон","Рывок","Хватка","Чаевые"]
const HINTS:=["Скорость бега","Восстановление рывка","Отдача на кочках","К зарплате и призам"]
const LABELS:={"hero":"Артём","sanya":"Санёк","rita":"Рита","olya":"Оля","lekha":"Лёха","timur":"Тимур","driver_kostya":"Костя","valentina":"Мама","mikhailych":"Михалыч","zhenya":"Женя","petrovich":"Петрович","lida":"Лида","officer_lavrin":"Лаврин","mayor":"Мэр","ambulance_chief":"Старший смены","bank":"Банк","mfo":"До зарплаты","town_hall":"Мэрия","tolya":"Толя","do_poluchki":"До получки","club":"Клуб","brod_dispatch":"Диспетчерская","zone_mitya":"Митя","zone_nina":"Нина","zone_klavisha":"Клавиша","zone_shayba":"Шайба","zone_ilya":"Илья"}
const TYPES:={"mfo":"Займ","bank":"Кредит","neighbor":"Занял у знакомого","repair":"Ремонт","business":"Дело","tab":"Счёт"}
var game
var rep:Fate
var paper
var bold:Font
var thin:Font
var tab:=0
var selected:=0
var view:=0
var notes:=[]
var people:=[]
var confirm:=""
var slots:={}
var styles:={}
var thumbs:={}
var report:={}
var message:=""
var animation:=.0
var last_tap:=-1
var grace:=.0
var opened:=false
var _remap:=Transform2D.IDENTITY


func setup(hub) -> void:
	game=hub
	z_index=87
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bold=game.hud.primary_font
	thin=game.hud.TYPEFACE
	resized.connect(queue_redraw)
	for i in Cast.IDS.size():
		thumbs[Cast.IDS[i]]=Cast.portrait(i)
	hide()
	set_process(false)


func enter(which:=0) -> void:
	if game.mode!="play" or not game.friday.active or game.road.live() or game.street_games.active():
		return
	rep=game.infamy
	paper=rep.ledger.credit
	rep.crest()
	game.mode="blackbook"
	game.input_buffer=.0
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	game.hud.hud.hide()
	if not game.driving and not game.scooter.active:
		game.player.stop()
	game.sound.wheels(.0,false)
	game.sound.cue("choose",-17.)
	game.sound.transport_speed(0.,false)
	opened=true
	grace=.15
	show()
	_select_page(which)
	set_process(true)
	game._publish_qa()


func leave() -> void:
	if not opened:
		return
	opened=false
	hide()
	set_process(false)
	game.hud.hud.show()
	game.sound.cue("choose",-21.)
	game._close()
	game._publish_qa()


func _process(dt:float) -> void:
	if not visible:
		return
	grace=maxf(.0,grace-dt)
	if animation>0.:
		animation=maxf(0.,animation-dt)
		queue_redraw()


func _short(id:String) -> String:
	if LABELS.has(id):
		return LABELS[id]
	var residents:Dictionary=game.friday.population.people
	if residents.has(id):
		return str(residents[id].get("name","Житель"))
	if game.friday.region!=null and game.friday.region.venues.records.has(id):
		return str(game.friday.region.venues.records[id].name)
	for c:Dictionary in game.dinner.state.contracts.values():
		if c.lender==id and c.get("label","")!="":
			return str(c.label)
	return "Житель двора" if id.contains("home") or id.contains("flat") or id.contains("door") else "Знакомый из города"


func _select_page(n:int) -> void:
	tab=posmod(n,TABS.size())
	selected=0
	view=0
	message=""
	confirm=""
	animation=.18
	_refresh()


func _refresh() -> void:
	rep.ledger.accrue(rep.now())
	report=paper.report(rep.now())
	notes.clear()
	people.clear()
	for c:Dictionary in game.dinner.state.contracts.values():
		if (c.get("borrower","")=="hero" or c.get("guarantor","")=="hero") and paper.due(c)>0:
			notes.append(c)
	notes.sort_custom(func(a,b): return int(a.due)<int(b.due))
	var claims:Dictionary=rep.claims()
	for who:String in rep.book.story.get("zone_history",{}).get("told",[]):
		claims[who]="Сдал моё имя в колонии."
	for who:String in claims:
		var opinion:Dictionary=paper.obligation(who)
		if opinion.is_empty():
			continue
		people.append({"id":who,"name":_short(who),"opinion":opinion,"why":str(claims[who])})
	people.sort_custom(func(a,b):return int(a.opinion.amount)>int(b.opinion.amount))
	selected=clampi(selected,0,maxi(0,_count()-1))
	view=clampi(view,maxi(0,selected-3),mini(selected,maxi(0,_count()-4)))
	queue_redraw()
	game._publish_qa()


func _count() -> int:
	return [4,notes.size(),people.size(),Day.KINDS.size()][tab]


func _select(n:int) -> void:
	if _count()<=0 or n<0 or n>=_count():
		return
	confirm=""
	selected=n
	view=clampi(view,maxi(0,selected-3),selected)
	message=""
	animation=.12
	game.sound.cue("choose",-20.)
	queue_redraw()
	game._publish_qa()


func _value(i:int,l:int) -> String:
	match i:
		0:return "+%d%%"%roundi(l*5.8)
		1:return "−%.2f с"%(.56*l) if l else "0 с"
		2:return "−%d%%"%(11*l) if l else "0%"
		_:return "+%d%%"%(10*l)


func _run() -> void:
	if _count()==0:
		return
	if tab==0:
		var ability:String=Fate.SKILLS[selected]
		if rep.buy(ability):
			game.sound.cue("earn",-13.)
			message="Уровень %d  ·  %s"%( [rep.grade(ability),TITLES[selected]] )
			game._rumble(.17,.12)
			animation=.43
			game._save()
		elif rep.grade(ability)<3:
			message="Не хватает очков" if rep.licensed()>rep.grade(ability) else "Ещё не открылось"
			game.sound.cue("choose",-19.)
	elif tab==1:
		var row:Dictionary=notes[selected]
		if _payable(row)<=0:
			message="Кошелёк пуст"
		elif confirm==row.id:
			var value:=_payable(row)
			var was_doc:bool=report.passport.get("contract","")==row.id
			confirm=""
			var paid:=rep.ledger.repay(row.id,"hero",value,rep.now())
			if paid:
				game.friday.phone.advance(rep.now())
				game.sound.cue("pay",-15.)
				animation=.41
				var took:bool=was_doc and paper.document().is_empty()
				message="Паспорт снова у тебя" if took else "Ушло  "+_money(paid)
				game._save()
		else:
			confirm=row.id
			message=""
			game.sound.cue("choose",-17.)
	elif tab==3:
		var key:String=Day.KINDS[selected]
		if game.dares.route.done(key):
			message="Снова после полуночи"
			queue_redraw()
			return
		leave()
		game.dares.start(key)
		return
	elif tab==2:
		var friend:Dictionary=people[selected]
		var id:=str(friend.opinion.contract)
		if id=="":
			return
		_select_page(1)
		for i in notes.size():
			if notes[i].id==id:
				_select(i)
				return
	_refresh()


func _payable(row:Dictionary) -> int:
	return mini(rep.ledger.balance("hero"),paper.due(row))


func _money(amount:int) -> String:
	return game.hud._rubles(amount)+" ₽"


func info() -> Dictionary:
	return {"tab":tab,"selected":selected,"confirm":confirm,"message":message,"bills":notes.size(),"contacts":people.size(),"points":rep.book.currency} if opened else {}


func _input(event:InputEvent) -> void:
	if not opened:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if not event.pressed or grace>.0:
			return
		if event is InputEventScreenTouch:
			if event.index!=0:
				return
			last_tap=Time.get_ticks_msec()
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN or event.button_index==MOUSE_BUTTON_WHEEL_UP:
			_select(clampi(selected+(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1),0,maxi(0,_count()-1)))
			return
		elif event.button_index!=MOUSE_BUTTON_LEFT or Time.get_ticks_msec()-last_tap<375:
			return
		var local:=_remap.affine_inverse()*Vector2(event.position)
		for key:String in slots:
			if slots[key].has_point(local):
				_trigger(key)
				break
		return
	if not event.is_pressed() or event.is_echo() or event is InputEventMouseMotion:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("book") or event.is_action_pressed("jump"):
		_trigger("exit")
	elif event.is_action_pressed("act") or event.is_action_pressed("ui_accept"):
		_trigger("use")
	elif event is InputEventKey and event.physical_keycode>=KEY_1 and event.physical_keycode<=KEY_4:
		_select(view+int(event.physical_keycode)-KEY_1)
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("move_left") or event.is_action_pressed("provoke"):
		_trigger("prev")
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("move_right") or event.is_action_pressed("run") or event.is_action_pressed("phone"):
		_trigger("next")
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("move_forward"):
		_trigger("up")
	elif event.is_action_pressed("ui_down") or event.is_action_pressed("move_back"):
		_trigger("down")


func _trigger(key:String) -> void:
	match key:
		"exit":
			if confirm!="":
				confirm=""
				queue_redraw()
			else:
				leave()
		"prev","next","p0","p1","p2","p3":
			_select_page((tab+(1 if key=="next" else -1)) if not key.begins_with("p") or key=="prev" else int(key[1]))
			game.sound.cue("choose",-17.)
		"use":_run()
		"up","down":
			if _count():
				_select(posmod(selected+(1 if key=="down" else -1),_count()))
		_:
			if key.begins_with("i"):
				_select(int(key.substr(1)))


func _frame(r:Rect2,bg:Color,curve:=13,edge:=Color.TRANSPARENT,width:=1) -> void:
	var id:=hash([bg,curve,edge,width])
	if not styles.has(id):
		var style:=StyleBoxFlat.new()
		style.bg_color=bg
		style.border_color=edge
		style.set_corner_radius_all(curve)
		style.set_border_width_all(width if edge.a>.001 else 0)
		style.anti_aliasing=true
		styles[id]=style
	draw_style_box(styles[id],r)


func _button(id:String,r:Rect2,body:String,bg:Color=SOFT,fg:Color=CREAM,px:=19) -> void:
	_frame(r,bg,12)
	_label(r.get_center().x,r.get_center().y+px*.34,body,px,fg,r.size.x-20.,.5)
	slots[id]=r


func _label(x:float,y:float,s:String,px:int,col:Color=CREAM,w:=0.,align:=.0,heavy:=true) -> void:
	var f:Font=bold if heavy else thin
	if w>0:
		while px>14 and f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:
			px-=1
		if f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:
			while s.length()>1 and f.get_string_size(s+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:
				s=s.substr(0,s.length()-1)
			s+="…"
	if align>0.:
		x-=align*f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	draw_string(f,Vector2(roundf(x),roundf(y)),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)


func _rows(x:float,y:float,why:String,w:float,px:=22,max_rows:=2) -> void:
	var count:=1
	var line:=""
	for word:String in why.replace("\n"," ").split(" ",false):
		var next:=line+" "+word if line!="" else word
		if thin.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w and line!="" and count<max_rows:
			_label(x,y,line,px,CREAM,w,0.,false)
			y+=px*1.28
			count+=1
			line=word
		else:
			line=next
	_label(x,y,line,px,CREAM,w,0.,false)


func _photo(pic:Texture2D,r:Rect2,focal:=Vector2(.5,.5)) -> void:
	var extent:=Vector2(pic.get_size())
	var crop:=minf(extent.x/r.size.x,extent.y/r.size.y)*r.size
	var origin:=(extent-crop)*focal
	draw_texture_rect_region(pic,r,Rect2(origin,crop))


func _draw() -> void:
	if not opened:
		return
	slots.clear()
	draw_rect(Rect2(Vector2.ZERO,size),Color("#061421be"))
	var k:=minf(size.x/BASE.x,size.y/BASE.y)
	_remap=Transform2D(Vector2.RIGHT*k,Vector2.DOWN*k,(size-BASE*k)*.5)
	draw_set_transform_matrix(_remap)
	_frame(Rect2(19,18,1202,673),Color("#020c14a5"),32)
	_frame(Rect2(19,11,1202,672),BOARD,32,Color("#24424f"),2)
	_frame(Rect2(45,34,66,58),GOLD,14)
	draw_polygon(PackedVector2Array([Vector2(50,32),Vector2(68,42),Vector2(56,54)]),PackedColorArray([RED]))
	draw_polygon(PackedVector2Array([Vector2(107,32),Vector2(89,42),Vector2(101,54)]),PackedColorArray([RED]))
	_label(78,75,str(rep.standing()).replace("-","−"),26,DEEP,56,.5)
	_label(130,52,"АРТЁМ  ЗУЕВ",15,ACID)
	_label(129,85,Fate.TITLES[rep.tier()],27,CREAM,262)
	for i in TABS.size():
		_button("p"+str(i),Rect2(379+i*130,36,121,55),TABS[i],ACID if i==tab else SOFT,DEEP if i==tab else CREAM,19)
	_label(1105,54,"НА РУКАХ И НА КАРТЕ",13,LOW,208,1.)
	_label(1105,83,_money(rep.ledger.balance("hero")),26,GOLD,208,1.)
	_button("exit",Rect2(1131,35,62,57),"×",DEEP,CREAM,31)
	draw_line(Vector2(47,114),Vector2(1193,114),Color("#32535c"),1.5)
	match tab:
		0:_skills()
		1:_bills()
		2:_contacts()
		3:_yard()
	if message!="":
		_label(53,650,message,21,ACID,528)
	else:
		var hints:="Выбери карточку, затем действие" if game.hud.touch else "A / D   вкладки      W / S   выбор      Esc   назад"
		if not game.hud.touch and not Input.get_connected_joypads().is_empty():
			hints="LB / RB   вкладки     A   выбрать     B   назад"
		_label(53,650,hints,18,LOW,308 if _count()>4 else 528,0.,false)
	if _count()>4:
		_button("up",Rect2(492,602,57,56),"↑",SOFT,GOLD,24)
		_button("down",Rect2(557,602,57,56),"↓",SOFT,GOLD,24)
		_label(480,637,"%d / %d"%[selected+1,_count()],16,LOW,85,1.)


func _action(body:String,allowed:=true,warning:=false) -> void:
	var nudge:=.0 if game.hud.reduced else 3.*sin(PI*clampf(animation/.43,.0,1.))
	var r:=Rect2(662.,597.-nudge,529.,63.)
	var caption:=body if game.hud.touch or not allowed else ("E     "+body)
	_button("use",r,caption,(RED if warning else GOLD) if allowed else SOFT,DEEP if allowed else LOW,23)
	if not allowed:
		slots.erase("use")


func _skills() -> void:
	_label(50,153,"НА ЧТО ПОТРАТИТЬ",16,LOW)
	_frame(Rect2(409,126,203,41),DEEP,10)
	_label(509,154,"Очки  ·  %d"%int(rep.book.currency),21,GOLD,182,.5)
	for i:int in 4:
		var r:=Rect2(47,180+i*104,569,94)
		var at:=r.position
		var pick:=selected==i
		var l:=rep.grade(Fate.SKILLS[i])
		_frame(r,SOFT if pick else DEEP,16,GOLD if pick else Color.TRANSPARENT,3)
		_photo(SKETCHES[i],Rect2(at+Vector2(10.,10.),Vector2(122,74)),Vector2(.81,.51))
		_label(196,at.y+39.,TITLES[i],25,GOLD if pick else CREAM,322)
		_label(196,at.y+69.,TAGS[i]+"   "+_value(i,l),19,LOW,294,0.,false)
		for j in 3:
			_frame(Rect2(516+j*27,at.y+37.,21,21),ACID if j<l else Color("#39535d"),6)
		slots["i"+str(i)]=r
	var id:String=Fate.SKILLS[selected]
	var current:=rep.grade(id)
	var full:=current>=3
	var locked:=not full and rep.licensed()<=current
	var price:=rep.price(id)
	var can:=not locked and not full and int(rep.book.currency)>=price
	_frame(Rect2(654,130,544,306),DEEP,12)
	_photo(SKETCHES[selected],Rect2(661,137,530,292),Vector2(.54,.45))
	_frame(Rect2(674,378,181,39),BOARD,10)
	_label(764,405,"Уровень  %d / 3"%current,20,CREAM,159,.5)
	_label(663,482,TITLES[selected],37,CREAM,521)
	var change:=_value(selected,current)
	if not full:
		change+="   →   "+_value(selected,current+1)
	_label(663,522,HINTS[selected],20,LOW,277,0.,false)
	_label(1188,522,change,21,ACID,237,1.)
	var line:String=["Уйдёшь от погони быстрее. Присядь на бегу, чтобы скользить.","На машине жми Shift. Тележка тоже быстрее разгоняется.","Прыгай через бордюры. Арбузы меньше трясёт при ударе.","Больше денег за смену и за улучшение рекорда."][selected]
	_rows(663,552,line,528,18,2)
	var offer:="Прокачать    ·    %d очк."%price
	if full:
		offer="Уже на максимуме"
	elif locked:
		offer="Откроется при −%d"%int(Fate.STEPS[current+1])
	elif not can:
		offer="Не хватает очков   ·   %d / %d"%[int(rep.book.currency),price]
	_action(offer,can)


func _account_header() -> void:
	_label(49,155,"КРЕДИТНАЯ ИСТОРИЯ",16,LOW)
	var good:=int(report.score)>=605
	var tone:=ACID if good else (GOLD if report.score>=425 else RED)
	_label(614,158,str(report.score)+"   "+report.title,23,tone,310,1.)
	_label(663,155,"ПАСПОРТ",16,LOW)
	var doc:Dictionary=report.passport
	_label(1193,158,"У тебя" if doc.is_empty() else "В залоге  ·  "+str(doc.name),22,ACID if doc.is_empty() else RED,397,1.)


func _empty(title:String,explanation:String,card:int) -> void:
	_frame(Rect2(47,189,568,382),DEEP,18)
	_photo(SKETCHES[card],Rect2(59,202,544,356),Vector2(.68,.48))
	_label(665,309,title,34,ACID,522)
	_rows(665,362,explanation,514,24,4)


func _bills() -> void:
	_account_header()
	if notes.is_empty():
		_empty("Никому не должен","Вовремя закрыто  %d. С опозданием  %d. Если оставить паспорт в залог, за новым кредитом придётся прийти после расчёта."%[report.timely,report.missed],1)
		return
	for i in range(view,mini(notes.size(),view+4)):
		var item:Dictionary=notes[i]
		var y:=180.+104.*(i-view)
		var box:=Rect2(47,y,569,94)
		var late:=rep.now()>int(item.due)
		_frame(box,SOFT if selected==i else DEEP,14,GOLD if selected==i else Color.TRANSPARENT,3)
		_label(67,y+39,_short(item.lender),22,CREAM,311)
		var stamp:String=game.friday._deadline(item.due)
		_label(67,y+70,"Просрочен  ·  "+stamp if late else "Вернуть  ·  "+stamp,18,RED if late else LOW,352,0.,false)
		_label(594,y+55,_money(paper.due(item)),25,GOLD,188,1.)
		slots["i"+str(i)]=box
	var note:Dictionary=notes[selected]
	_frame(Rect2(661,180,530,403),DEEP,20)
	var c:=int(note.due)-rep.now()
	var guarantor:bool=note.get("guarantor","")=="hero"
	var kind:String=TYPES.get(note.kind,"Счёт")
	if guarantor:
		kind="Поручительство  ·  "+_short(note.borrower)
	elif note.get("collateral","")=="passport":
		kind="Залог  ·  Паспорт"
	elif note.has("venue"):
		kind="За твой счёт платил "+_short(note.lender)
	_label(684,223,kind,23,ACID,478)
	_label(684,289,_money(paper.due(note)),49,CREAM,482)
	draw_line(Vector2(684,316),Vector2(1168,316),SOFT,2.)
	var info_rows:Array=[
		["Осталось от суммы",_money(note.principal)],
		["Проценты",_money(note.interest)],
		["Срок" if c>=0 else "Просрочка",("%d ч  %02d мин"%[absi(c)/60,absi(c)%60])],
		["Всего долгов",_money(report.liability)]
	]
	for i in 4:
		_label(684,356+i*43,info_rows[i][0],19,LOW,280,0.,false)
		_label(1166,356+i*43,info_rows[i][1],21,RED if i==2 and c<0 else CREAM,214,1.)
	var quote:=_payable(note)
	var sign:="Подтверди перевод" if confirm==note.id else ("На всё не хватит. Можно вернуть часть." if quote<paper.due(note) else "Деньги уйдут получателю.")
	_label(684,557,sign,19,GOLD if confirm!="" else LOW,484,0.,false)
	_action(("Перевести  " if confirm==note.id else "Вернуть  ")+_money(quote),quote>0,confirm==note.id)


func _contacts() -> void:
	_label(49,155,"ЗУБ НА ТЕБЯ  ·  "+str(people.size()),17,LOW)
	if people.is_empty():
		_empty("Пока тихо","Друзья и соседи помнят долги, обиды и то, на чьей машине ты уехал. Их можно снова встретить за рулём, у дома или на смене.",3)
		return
	var moods:={"confront":"Ищет встречи","refuse":"Не доверяет","cold":"В обиде","neutral":"Всё помнит","warm":"Помнит возврат"}
	for i in range(view,mini(people.size(),view+4)):
		var friend:Dictionary=people[i]
		var y:=180.+104.*(i-view)
		var box:=Rect2(47,y,569,94)
		var mood:=str(friend.opinion.reaction)
		var tone:=RED if mood=="confront" else (ACID if mood=="warm" else GOLD)
		_frame(box,SOFT if selected==i else DEEP,14,GOLD if selected==i else Color.TRANSPARENT,3)
		if thumbs.has(friend.id):
			draw_texture_rect(thumbs[friend.id],Rect2(59,y+11.,72,72),false)
		else:
			draw_circle(Vector2(96.,y+47.),31.,BOARD)
			_label(96,y+58.,str(friend.name).left(1),29,tone,48,.5)
		_label(151,y+39.,friend.name,23,CREAM,407)
		_label(151,y+70.,moods.get(mood,"Знакомый"),18,tone,250)
		if friend.opinion.amount:
			_label(594,y+69.,_money(friend.opinion.amount),19,GOLD,155,1.)
		slots["i"+str(i)]=box
	var current:Dictionary=people[selected]
	_frame(Rect2(661,180,530,403),DEEP,20)
	var opinion:Dictionary=current.opinion
	_label(691,228,current.name,32,CREAM,472)
	_label(691,265,moods.get(opinion.reaction,"Знакомый"),19,RED if opinion.offended else GOLD,471)
	draw_line(Vector2(691,290),Vector2(1162,290),SOFT,2.)
	_rows(691,330,current.why,465,23,4)
	var tip:="Тут деньгами не поможешь."
	if opinion.snitch:
		tip="Узнал, чья подпись стояла под протоколом."
	elif opinion.amount>0:
		tip="Верни долг, если хочешь, чтобы с тобой имели дело."
	elif opinion.forgiven:
		tip="Расчёт помнит. Обиды ещё остались."
	_rows(691,492,tip,465,19,3)
	_action("Перейти к долгу" if not str(opinion.contract).is_empty() else "Открытых счетов нет",not str(opinion.contract).is_empty())


func _yard() -> void:
	var tasks:Day=game.dares.route
	var run:=tasks.running()
	var wire=game.friday.street_people.wire
	var marks:Dictionary=tasks.logbook.marks
	var current:String=Day.KINDS[selected]
	var info:Array=Day.DEF[current]
	var chosen:Dictionary=tasks.logbook.jobs.get(current,{})
	var history:Dictionary=marks.get(current,{})
	var last:Dictionary=history.get("last",{})
	var done:=tasks.done(current)
	var active:bool=run.get("key","")==current
	_label(48,154,"ДЕЛА ДВОРА",20,ACID)
	var warning:="В клубы не пускают" if wire.infamous() else ("Лицо на виду" if wire.public_face() else "Всё по знакомству")
	if wire.probation()>0:
		warning="Под условкой   ·   %d ч"%ceili(wire.probation()/60.)
	_label(611,154,warning,18,RED if wire.infamous() else GOLD,380,1.)
	_label(663,154,"ВЕСТИ С УЛИЦЫ",18,LOW)
	_label(1187,154,"Всего историй   %d"%int(tasks.logbook.count),18,CREAM,294,1.)
	for i in Day.KINDS.size():
		var k:String=Day.KINDS[i]
		var row:Array=Day.DEF[k]
		var y:=180.+104.*i
		var r:=Rect2(47,y,569,94)
		var tint:=ACID if tasks.done(k) else (GOLD if k==run.get("key","") else CREAM)
		_frame(r,SOFT if selected==i else DEEP,15,GOLD if selected==i else Color.TRANSPARENT,3)
		_photo(YARD_ART[i],Rect2(56,y+8,105,78),Vector2(.5,.48))
		_label(177,y+39.,row[0],23,CREAM,365.)
		var note:="До завтра" if tasks.done(k) else "На карте" if k==run.get("key","") else "Пауза" if tasks.logbook.jobs.has(k) else str(row[1])
		_label(177,y+70.,note,18,tint,275)
		_label(591,y+70.,"✓" if tasks.done(k) else "№ %d"%(i+1),18,tint,85,1.)
		slots["i"+str(i)]=r
	_frame(Rect2(661,180,530,403),DEEP,20)
	_label(687,226,info[0],31,CREAM,476)
	_label(688,263,info[3],19,GOLD,477)
	_rows(688,302,str(info[2]),468,20,3)
	_frame(Rect2(682,385,489,72),SOFT,12)
	var detail:="За помощь   +%d ₽     •     Претензия   %d ₽"%[info[5],info[6]]
	if active:
		detail=game.dares.hint()
	elif done:
		detail="Снова после полуночи. Можно продолжить другие дела."
	elif not chosen.is_empty():
		detail="Остановился на шаге %d. Начинать сначала не придётся."%(int(chosen.phase)+1)
	_rows(698,414,detail,453,19,2)
	if last.is_empty() and not tasks.logbook.items.is_empty():
		last=tasks.logbook.items.back()
	if last.is_empty():
		_label(690,494,"ДОМОВОЙ ЧАТ",16,ACID)
		_rows(690,529,"Здесь соседи делятся новостями. Чужой счёт тоже запомнят.",466,18,2)
	else:
		var speaker:="Соседи" if not last.bad else (str(last.get("by","")) if not str(last.get("by","")).is_empty() else _short(last.owner))
		_label(689,494,speaker+"   ·   %02d:%02d"%[posmod(floori(float(last.when)/60.),24),posmod(int(last.when),60)],17,RED if last.bad else ACID,460)
		_rows(690,528,str(last.caption),461,18,2)
	_action("До завтра" if done else ("Снять метку" if active else "Продолжить" if not chosen.is_empty() else "Отметить на карте"),not done)
