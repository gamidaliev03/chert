extends "turn.gd"
## A shared late-night outing. The sauna game runs in the timber
## sitting room. Nobody in this cast changes out of their clothes.
const TEMPS:=[.42,.68,.34]
const DISHES:=[Vector3(-.821,.787,-.277),Vector3(.0,.787,-.277),Vector3(.821,.787,-.277)]
const START:=Vector3(.0,.897,.474)
const CUSHIONS:=[Vector3(-1.102,.437,.634),Vector3(-.552,.437,.772),Vector3(.0,.437,.824),Vector3(.552,.437,.772),Vector3(1.102,.437,.634)]
const THINGS:=["Ключи","Билет","Сумка","Очки","Будильник"]
const OWNER:=[true,true,true,false,false]
const SPA:=["Банный оркестр","Мятный пар","Бодрая смена"]
const TEA:=["Бублик к чаю","Кольца с маком","Последняя сушка"]
const BEDS:=["До первого автобуса","Багаж у окна","Пять минут до рейса"]
var mode:=""
var stage:=0
var target:=0
var guest:=""
var warmth:=.245
var breeze:=.0
var pressure:=.0
var comfort:=.0
var goal:=.414
var margin:=.116
var course:=0
var good:=0
var use_ladle:=.0
var use_fan:=.0
var steam:=.0
var misses:=0
var remaining:=.0
var limit:=.0
var level:=.0
var tray_group:=[]
var bagel:=START
var trajectory:=Vector3.ZERO
var target_mark:=Vector3.ZERO
var flight:=.0
var aim:=.0
var launch:=.0
var steer:=.0
var caught:=[0,0,0]
var bounce:=.0
var seat_x:=[.0,.0,.0]
var lifted:=[.0,.0,.0,.0,.0]
var objects:=[]
var selected:=2
var found:=0
var found_at:=[false,false,false,false,false]
var bed_time:=.0
var reveal_left:=.0
var confused:=false
var sleep:=1.
var hoped:=0
var wrong:=-1
var yaw:=.0
var _wait:=.0
var _total:=0
var _at:=.0
var _nudged:=.0
var _focus:=-1
var _sign:=1.
var _napped:=false


func preview() -> void:
	status=""
	match id:
		"sauna":
			heading=SPA[variant]
			instruction="Удержи стрелку в зелёном"
			badge=artist
			theme="supper" if variant!=1 else "bossa"
			bpm=108 if variant!=1 else 90
		"lounge":
			heading=TEA[variant]
			instruction="Брось бублик на блюдце с огоньком"
			badge="У самовара"
			theme="bossa" if variant==0 else "supper"
			bpm=90 if variant==0 else 108
		"sleepover":
			heading=BEDS[variant]
			instruction="Найди три вещи под подушками"
			badge="Счёт  %d ₽"%book.company.tab if book.company.tab else "Утро"
			theme="bossa"
			bpm=81
	book.music(theme,bpm)


func begin() -> void:
	good=0
	misses=0
	guest=""
	course=0
	stage=0
	_wait=.0
	_at=.0
	_total=0
	tray_group.clear()
	match id:
		"sauna":
			warmth=.232
			pressure=.0
			use_fan=.0
			use_ladle=.0
			steam=.0
			limit=5.667-.18*variant
			_goal()
		"lounge":
			aim=.0
			_nudged=.0
			caught=[0,0,0]
			limit=7.
			_cups()
		"sleepover":
			_start_morning()


func _who(index:int) -> String:
	return book.company.first_name(posmod(index,3))


func _goal() -> void:
	mode="steam"
	var first_person:=posmod(variant+course,3)
	guest=_who(first_person)
	target=first_person
	goal=clampf(TEMPS[target]+book.rng.randf_range(-.055,.055),.284,.776)
	margin=(.137 if book.company.assistance else .112)-.007*variant
	comfort=.0
	remaining=limit
	heading=guest
	badge="Заход  %d / 3"%(course+1)
	instruction="Ковш греет, веник остужает"
	say("%s  ·  %s"%[guest,"Погорячее!" if goal>.588 else "Полегче!" if goal<.381 else "В самый раз бы!"],false,1.31)


func _pour(up:bool) -> void:
	if _wait>.0:
		return
	_wait=.289
	if up:
		use_ladle=.617
		pressure+=.611
		steam=1.
		book.cue("splash",1.21,.712)
		book.cue("hiss",.746,.827)
	else:
		use_fan=.597
		pressure-=.562
		breeze=1.
		book.cue("swish",.862)


func _heat(dt:float,held:Dictionary) -> void:
	if held.has("accept") or held.has("up"):
		_pour(true)
	elif held.has("secondary") or held.has("down"):
		_pour(false)
	pressure*=exp(-dt*3.742)
	var draft:=.037*sin(time*1.692+variant*.74)-.044+variant*.011
	warmth=clampf(warmth+(pressure+draft)*dt,.0,1.)
	use_ladle=maxf(.0,use_ladle-dt)
	use_fan=maxf(.0,use_fan-dt)
	steam=move_toward(steam,.0,dt*.464)
	breeze=maxf(.0,breeze-dt*1.521)
	remaining=maxf(.0,remaining-dt)
	if absf(goal-warmth)<=margin:
		comfort+=dt
		if comfort>=2.31:
			book.cue("yes",.798+.091*course,.784)
			say("%s  ·  Спасибо!"%guest,false,.866)
			get_point(comfort<=2.33 and remaining>limit*.43)
			good+=1
			_next_heat()
			return
	if remaining<=.0:
		misses+=1
		streak=0
		book.cue("no",1.31,.767)
		_next_heat()
	progress=(course+clampf(comfort/2.31,.0,1.))/3.


func _next_heat() -> void:
	course+=1
	if course<3:
		_goal()
	else:
		var ok:=good>=2
		var text:="Три довольных лица. Чай заваривают в самый раз." if good==3 else "Двое за добавку! Третья голосует за компот." if ok else "Веники сушатся. Компания ушла за чаем."
		heading=SPA[variant]
		finish("won" if ok else "lost",roundi(100.*good/3.),"sauna",text,12,
			{"comfort":good,"helped_friend":good==3,"tea":true})


func cup(i:int) -> Vector3:
	var offset:=sin(time*1.473+i*2.693)*(.018+.026*variant)
	return DISHES[i]+Vector3(offset,.0,.0)


func _cups() -> void:
	mode="aim"
	flight=.0
	aim=clampf(aim,-1.,1.)
	var last:=target
	target=book.rng.randi_range(0,2)
	if last==target and course>0:
		target=posmod(target+1,3)
	guest=_who(target)
	heading="Чай для %s"%_dative(guest)
	badge="Бублик  %d / %d"%[course+1,int(limit)]
	instruction="Направь и брось на светлое блюдце"
	bagel=START
	aim=book.rng.randf_range(-.718,.718)
	_sign=1. if aim<.0 else -1.
	_nudged=.0
	_at=time


func _dative(first:String) -> String:
	if first=="Майя":
		return "Майи"
	if first.ends_with("а"):
		return first.substr(0,first.length()-1)+("и" if first.left(-1).right(1) in ["г","к","х","ж","ч","ш","щ"] else "ы")
	if first.ends_with("я"):
		return first.substr(0,first.length()-1)+"и"
	return first


func _send() -> void:
	if mode!="aim":
		return
	mode="flight"
	flight=.0
	launch=.593+absf(aim)*.099
	target_mark=Vector3(aim,.795,-.277)
	trajectory=(target_mark-START)/launch+Vector3.UP*launch*4.905
	book.cue("swish",1.353,.884)
	instruction="Бублик летит!"


func _teatime(dt:float,axis:Vector2) -> void:
	if mode=="aim":
		if absf(axis.x)>.065:
			aim=clampf(aim+1.99*axis.x*dt,-1.097,1.097)
			_nudged=time+.553
		elif time>_nudged:
			var speed:=.651+.17*variant+.105*course
			aim+=_sign*dt*speed
			if absf(aim)>1.:
				_sign*=-1.
				aim=clampf(aim,-1.,1.)
		target_mark=Vector3(aim,.826,-.277)
		if time-_at>5.71:
			_send()
	elif mode=="flight":
		flight=minf(launch,flight+dt)
		bagel=START+trajectory*flight+Vector3.DOWN*4.905*flight*flight
		if flight>=launch:
			mode="settle"
			_at=time
			var d:=absf(cup(target).x-bagel.x)
			hoped=int(d<(.182 if book.company.assistance else .148))
			if hoped:
				get_point(d<.069)
				good+=1
				caught[target]+=1
				say("Прямо на блюдце!",false,.67)
				book.cue("tip")
			else:
				misses+=1
				streak=0
				say("Укатился к соседям",true,.68)
				book.cue("rubber",.811,.711)
			progress=(course+1.)/limit
	elif mode=="settle":
		var t:=time-_at
		bounce=t
		if not hoped:
			bagel.y=.784+.152*absf(sin(11.*t))*(1.-clampf(t/.62,.0,1.))
			bagel.z+=dt*.642
		if t>.749:
			course+=1
			if course<int(limit):
				_cups()
				return
			var ok:=good>=4
			var line:="Бублики и чай на всех. До автобуса ещё есть время." if ok else "Сушки на полу, зато у всех по кружке."
			heading=TEA[variant]
			finish("won" if ok else "lost",roundi(100.*good/limit),"lounge",line,6,{"delivered":good,"helped_friend":good>=6})


func _start_morning() -> void:
	found=0
	confused=false
	_total=3
	selected=2
	_objects()
	sleep=1.
	limit=(18. if book.company.assistance else 14.)-variant*1.529
	remaining=limit
	_at=time
	mode="wake"
	book.music("film",117,true)
	book.cue("bell",1.449,.895)
	heading="Подъём!"
	instruction="Смотри под подушки"
	badge="К автобусу"
	_focus=-1
	wrong=-1
	_napped=true


func _objects() -> void:
	objects=[]
	for i in range(5):
		objects.insert(book.rng.randi_range(0,objects.size()),i)
	lifted=[.0,.0,.0,.0,.0]
	found_at=[false,false,false,false,false]


func _look() -> void:
	if mode!="search" or found_at[selected]:
		return
	mode="inspect"
	_at=time
	_focus=selected
	book.cue("swish",1.241,.798)
	if objects[_focus]>2:
		confused=true
		wrong=_focus


func _morning(dt:float) -> void:
	var t:=time-_at
	match mode:
		"wake":
			sleep=1.-smoothstep(.133,1.335,t)
			for i in 5:
				lifted[i]=smoothstep(.611+.073*i,1.235+.077*i,t)
			if t>1.477:
				book.cue("spring",.799,.762)
				_at=time
				mode="peek"
				heading="Запомни вещи"
				instruction="Ключи, билет и сумка"
		"peek":
			reveal_left=(3.341 if book.company.assistance else 2.574)-t
			for i in 5:
				lifted[i]=smoothstep(.0,.456,reveal_left-.051*i)
			if reveal_left<=.0:
				mode="search"
				heading="Под какой подушкой?"
				_at=time
				instruction="Ключи, билет и сумка"
				_hint()
		"search":
			remaining=maxf(.0,remaining-dt)
			if remaining<=.0:
				_finish_morning()
		"inspect":
			var which:=_focus
			lifted[which]=smoothstep(.0,.261,t)
			if int(objects[which])>=3:
				lifted[which]*=1.-smoothstep(.516,.763,t)
			if t>=.818:
				mode="search"
				_at=time
				if int(objects[which])<3:
					found+=1
					found_at[which]=true
					say("%s  ·  в карман!"%THINGS[objects[which]],false,1.06)
					book.cue("tip",1.+.046*found)
					if found>=3:
						_finish_morning()
						return
				else:
					misses+=1
					remaining=maxf(.0,remaining-1.917)
					say("Чужие очки!" if objects[which]==3 else "Снова будильник!",true,1.183)
					book.cue("bell",1.16,.785)
				_hint()
	if phase=="play" and mode in ["inspect","search"]:
		progress=remaining/limit
		badge="%d / 3   ·   %d с"%[found,ceili(remaining)]


func _hint() -> void:
	if found>=3:
		return
	for i in 5:
		if objects[i]<3 and not found_at[i]:
			hoped=i
			return


func _finish_morning() -> void:
	var bus:=found==3 and remaining>.0
	var text:="Успел! Билет нашёлся в наволочке." if bus else "Автобус ушёл. Следующий — после завтрака."
	if book.company.tab>0:
		text="Под подушкой — счёт на %d ₽. "%book.company.tab+("Успел на автобус!" if bus else "Автобус ушёл.")
	elif confused and bus:
		text="Успел. Чужие очки вернул на диван."
	heading="Первый автобус"
	mode="morning"
	book.cue("chime" if bus else "no")
	finish("won" if bus else "lost",clampi(found*30+int(bus)*10-misses*5,0,100),"sleepover",text,8,
		{"caught_bus":bus,"found":found,"total":3,"mixup":confused,"tab":book.company.tab,"promise":book.company.promise})


func tick(dt:float,motion:Vector2,held:Dictionary) -> void:
	_wait=maxf(.0,_wait-dt)
	match id:
		"sauna": _heat(dt,held)
		"lounge": _teatime(dt,motion)
		"sleepover": _morning(dt)


func action(key:String) -> void:
	match id:
		"sauna":
			if key in ["up","accept","right"]:
				_pour(true)
			elif key in ["down","secondary","left"]:
				_pour(false)
		"lounge":
			if key=="accept":
				_send()
			elif mode=="aim" and key in ["left","right"]:
				aim=clampf(aim+(.063 if key=="right" else -.063),-1.084,1.084)
				_nudged=time+.55
		"sleepover":
			if key=="accept":
				if mode=="peek":
					_at=time-3.5
				elif mode=="search":
					_look()
			elif key in ["left","right"] and mode=="search":
				var dir:=1 if key=="right" else -1
				selected=posmod(selected+dir,5)
				while found_at[selected]:
					selected=posmod(selected+dir,5)
				book.cue("tick")


func command(key:String) -> void:
	if id=="sleepover" and phase=="result":
		if key=="accept":
			book.emit("leave")
		return
	super.command(key)


func point(p:Vector2,drag:bool,release:bool) -> void:
	if phase!="play" or release:
		return
	match id:
		"sauna":
			if not drag and p.length()<4.:
				_pour(p.x>.0)
		"lounge":
			if mode=="aim" and absf(p.x)<1.28:
				aim=clampf(p.x,-1.1,1.1)
				_nudged=time+.75
		"sleepover":
			if mode=="search" and not drag:
				for i in 5:
					var q:Vector3=CUSHIONS[i]
					if absf(p.x-q.x)<.263 and absf(p.y-q.z)<.536 and not found_at[i]:
						selected=i
						_look()
						break


func separate() -> bool:
	if id=="sleepover" and phase=="play":
		_finish_morning()
	return true


func actions() -> Array:
	if id=="sleepover" and phase=="result":
		return [button("accept","На остановку" if found==3 else "Выйти",true)]
	if phase!="play":
		if id=="sleepover":
			return [button("accept","Проснуться",true)]
		var go:="Поддать пару" if id=="sauna" else "К чаю"
		return [button("left",""),button("accept",go if phase=="ready" else "Ещё раз",true),button("right","")]
	match id:
		"sauna":return [button("secondary","Веник"),button("accept","Ковш",true)]
		"lounge":
			if mode=="aim":
				return [button("left",""),button("accept","Бросить",true),button("right","")]
		"sleepover":
			if mode=="search":
				return [button("left",""),button("accept","Поднять",true),button("right","")]
			if mode=="peek":
				return [button("accept","Запомнил",true)]
	return []


func report() -> Dictionary:
	var data:=super.report()
	data.merge({"mode":mode,"target":target,"guest":guest,"warmth":warmth,"goal":goal,
		"margin":margin,"remaining":remaining,"served":good,"comfort":comfort,"aim":aim,
		"found":found,"selected":selected,"wrong":wrong,"found_at":found_at.duplicate()})
	return data

