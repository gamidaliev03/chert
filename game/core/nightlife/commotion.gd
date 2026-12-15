extends "rhythm.gd"
## Slapstick stage show, bank shots with soft tokens, or a tray rescue.
## Cushion and tray positions are also used for hand IK and first contact.
const Event:=preload("aftermath.gd")
const CATCH:="catch"
const AVOID:="avoid"
const BANK:="bank"
const DISC:="disc"
const X:=1.19
const GUEST:=2.93
const START:=.656
const CONTACT:=GUEST-.416
const RAIL:=1.687
const SAVE:=Vector3(.0,1.266,CONTACT)
const STEP:=1./120.
const THROW:="pillow"
const BOUNCE:="garland"
const PATTERNS:=[
	["pillow","pillow","garland","pillow","garland","pillow","pillow","garland","pillow"],
	["pillow","garland","pillow","pillow","pillow","garland","pillow","garland","pillow"],
	["pillow","pillow","garland","pillow","pillow","garland","garland","pillow","pillow"]
]
var mode:=""
var segment:=""
var lane:=1
var aim:=1
var remaining:=3
var index:=0
var saves:=0
var parries:=0
var jumps:=0
var missed_prop:=0
var charge:=.0
var leap:=.0
var vy:=.0
var vx:=.0
var x:=.0
var drift:=.0
var guard_x:=2.978
var start_x:=.0
var strikes:=[]
var knock:=.0
var counter:=.0
var cooldown:=.0
var projectile:=Vector3.ZERO
var spin:=.0
var air:=.0
var launch:=.0
var to:=Vector3.ZERO
var passed:=false
var reflected:=false
var ended:=false
var fall:=.0
var spark:=.0
var utensils:Array[Dictionary]=[]
var _t:=.0
var _left:=.0
var catches:=0
var _return_origin:=Vector3.ZERO
var _hand_down:=false
var _pointer:=Vector2.ZERO
var _moment:=.0
var game:=""
var pace:=.0
var rail:=-1.
var arc_hit:=false
var was_caught:=false
var host_comment:=""
var secondary_score:=0
var _flavor:=0


func open() -> void:
	var data:Array=Event.ROSTER[id]
	game=data[0]
	theme=data[6]
	pace=data[7]
	_flavor=book.flavour()
	bpm=137 if game==Event.SHOW else 116 if game==Event.TRAY else 126
	phase="play"
	mode="pop"
	badge="Хлопушка!"
	heading="Бумажный переполох"
	instruction="Поймай посуду, пока летит!"
	_make_rounds()
	book.music(theme,bpm,true)
	book.cue("pop",.64,1.1)
	book.cue("cheer",1.084,.841)
	book.cue("swish",.655,.96)
	book.cue("paper",1.,.86)
	book.cue("spring",1.242,.714)
	Event.launch(book.disturbance,id,book.witnesses,book.host,book.host_id)
	host_comment=book.disturbance.host_line
	book.history.append({"activity":id,"event":"confetti","line":"Звезда взорвалась бумажным дождём.","score":0,"minutes":0,"outcome":"played","details":{"confetti":true,"witnesses":book.witnesses.duplicate(),"variant":game}})
	if book.history.size()>12:
		book.history.pop_front()
	_launch_dishes()


func _make_rounds() -> void:
	var pattern:Array=PATTERNS[book.rng.randi_range(0,PATTERNS.size()-1)]
	if game==Event.SHOW:
		strikes=pattern.duplicate()
	elif game==Event.TRAY:
		for i in pattern.size():
			strikes.append(AVOID if i>=2 and pattern[i]==BOUNCE else CATCH)
	else:
		for i in pattern.size():
			strikes.append(BANK if i>2 and (pattern[i]==BOUNCE or i==8 or (i+_flavor)%3==1) else DISC)


func _launch_dishes() -> void:
	for i in 6:
		var side:=1. if i>=3 else -1.
		var j:=i%3
		var z:=1.898+.127*(j-1)
		var origin:=Vector3(side*(2.358+.104*(j-1)),.821+j*.019,z)
		var velocity:=Vector3(-side*(.967+book.rng.randf()*.793),book.rng.randf_range(2.623,4.712),book.rng.randf_range(-.42,.759))
		if j<2:
			var seconds:=.835+.292*j+.184*float(side>0.)
			var target:=SAVE+Vector3.RIGHT*(side*X+book.rng.randf_range(-.176,.176))
			velocity=(target-origin)/seconds+Vector3.UP*4.905*seconds
		utensils.append({"p":origin,"v":velocity,"az":.0,"spin":side*(3.27+book.rng.randf()*5.621),
			"fallen":.0,"fragile":j!=2,"gone":false,"saved":false,"color":j,"seat":int(i/3)+1})


func _dishes(dt:float) -> void:
	for dish:Dictionary in utensils:
		if dish.gone:
			dish.fallen+=dt
			continue
		dish.v.y-=9.81*dt
		dish.p+=dish.v*dt
		dish.az+=dish.spin*dt
		if dish.fragile and dish.v.y<.0 and absf(dish.p.y-SAVE.y)<.138 and counter>.0 and absf(dish.p.x-x)<.376 and absf(dish.p.z-CONTACT)<.281:
			dish.gone=true
			dish.saved=true
			catches+=1
			book.disturbance.saved=catches
			book.cue("tip")
			say("Поймал!",false,.867)
			continue
		if dish.p.y<.052:
			dish.p.y=.052
			if dish.fragile:
				dish.gone=true
				Event.damage(book.disturbance,dish.color==0,dish.seat)
				book.cue("cup",.854+dish.color*.39,.919)
				book.cue("clack",.734+absf(dish.p.x)*.08,.58)
			elif dish.v.y< -1.16:
				dish.v.y*=-.394
				dish.v.x*=.54
				dish.spin*=.53
				book.cue("rubber",.629,.674)
			else:
				dish.gone=true
				dish.fallen=.0


func _move(by:int) -> void:
	var next_lane:=clampi(lane+by,0,2)
	if next_lane!=lane:
		lane=next_lane
		book.cue("swish",1.313,.417)


func _jump() -> void:
	if leap>.028 or vy>.0:
		return
	vy=3.864-.168*book.intoxication
	book.cue("jump",.812,.79)


func _bounce() -> void:
	if cooldown>.0:
		return
	cooldown=.446 if mode=="pop" or game==Event.TRAY else .538
	counter=.342 if game==Event.TRAY else .326
	book.cue("swish",1.217,.616)


func action(key:String) -> void:
	if key in ["secondary","exit","third"]:
		_escape(key=="third")
		book.emit("leave")
		return
	if ended:
		return
	match key:
		"left": _move(-1)
		"right": _move(1)
		"up":
			if game==Event.SHOW:
				_jump()
			else:
				_bounce()
		"accept":
			if segment==BOUNCE:
				_jump()
			else:
				_bounce()
		"down": _bounce()


func command(key:String) -> void:
	if phase=="result":
		if key in ["accept","secondary","back","exit"]:
			book.emit("leave")
		return
	action(key)


func point(p:Vector2,drag:bool,release:bool) -> void:
	if release:
		_hand_down=false
		return
	if not drag:
		_hand_down=true
		_pointer=p
		lane=clampi(roundi(p.x/X)+1,0,2)
	elif _hand_down:
		if p.y<_pointer.y-.302:
			if game==Event.SHOW:
				_jump()
			else:
				_bounce()
			_hand_down=false
		else:
			lane=clampi(roundi(p.x/X)+1,0,2)


func _contact() -> Vector3:
	var center:=Vector3((aim-1)*X,SAVE.y,CONTACT)
	if segment==BOUNCE:
		center.y=.206
	elif segment==CATCH:
		center.y+=float({"wine":.347,"vinyl":.292,"dinner":.164,"sleepover":.096,
			"bar":.184,"sauna":.271,"lounge":.291}.get(id,.169))
	elif segment in [DISC,BANK]:
		center.z-=.405 if id=="billiards" else .349 if id=="slots" else .245
	else:
		center.z-=.353 if id=="cinema" else .282
	return center


func _prepare() -> void:
	if remaining<=0 or index>=strikes.size():
		mode="fall"
		ended=true
		fall=.0
		instruction=""
		return
	segment=strikes[index]
	mode="windup"
	aim=lane
	passed=false
	reflected=false
	was_caught=false
	air=.0
	arc_hit=false
	var stage:=1+floori(index/3.)
	charge=1.01-.118*(stage-1)+.053*book.intoxication
	launch=.939-.073*(stage-1)
	rail=1. if book.rng.randi()%2 else -1.
	if game==Event.SHOW:
		if segment==BOUNCE:
			instruction="Надувная дуга! Перепрыгни"
		else:
			instruction="Шаг в сторону или отбей подушкой"
		heading=["Охрана идёт","Мягкий переполох","Последний танец"][stage-1]
		launch-=.05+pace*.377
	elif game==Event.TRAY:
		if segment==CATCH:
			aim=posmod((lane+book.rng.randi_range(1,2)) if index%3!=1 else book.rng.randi_range(0,2),3)
			instruction="Стань под круг и подними поднос"
		else:
			instruction="Дыра в подушке! Отойди вбок"
		heading=["Не урони!",Event.ROSTER[id][8],"Последний поднос"][stage-1]
		charge-=.213
		launch+=.114-pace*.564
	else:
		aim=posmod(lane+book.rng.randi_range(0,2),3)
		instruction="С отскоком от борта!" if segment==BANK else "Отбей фишку в свете кольца"
		if id=="billiards" and segment!=BANK:
			instruction="Подставь подушку под восьмёрку"
		heading=["Первая подача",Event.ROSTER[id][8],"На два борта"][stage-1]
		charge-=.223
		launch+=.242*float(segment==BANK)-pace*.543
	to=_contact()
	badge="Раунд  %d / 3"%stage
	book.cue("rim",.897+.075*stage,.741)


func _throw() -> void:
	mode="air"
	start_x=guard_x
	air=.0
	if segment!=BOUNCE:
		book.cue("swish",.877)
	else:
		book.cue("hiss",.863)
	_project()


func _project() -> void:
	var t:=air/launch
	if reflected or was_caught:
		var k:=clampf((air-_moment)/.485,.0,1.)
		if was_caught:
			projectile=Vector3(x,to.y+.036*absf(sin(PI*k)),CONTACT)
			spin=.0
			return
		var destination:=Vector3(guard_x,1.329,START)
		projectile=_return_origin.lerp(destination,k)
		projectile.y+=1.66*k*(1.-k)
		spin=4.*PI*k
		return
	if segment==BOUNCE:
		projectile=Vector3(.0,.207+.042*absf(sin(air*11.)),lerpf(START,CONTACT,t))
		spin=-projectile.z/.207
		return
	var at:=lerpf(start_x,to.x,t)
	var y:=lerpf(1.367,to.y,t)
	if segment==BANK:
		# Mirror the goal in the rail and reflect the travelled distance at
		# impact. The same branch draws the path and evaluates contact.
		var virtual_x:=rail*RAIL*2.-to.x
		var dx:=lerpf(start_x,virtual_x,t)
		at=rail*(RAIL-absf(RAIL-dx*rail))
		if dx*rail>=RAIL and not arc_hit:
			arc_hit=true
			book.cue("rubber",1.292,.834)
	if game==Event.RETURN:
		y+=.164*absf(sin(t*PI*(3. if segment==BANK else 2.)))
	else:
		y+=(3.727 if game==Event.TRAY else 2.18)*launch*launch*t*(1.-t)
	if t>1.:
		y-=5.61*launch*launch*(t-1.)*(t-1.)
	projectile=Vector3(at,maxf(.183,y),lerpf(START,to.z,t))
	spin=t*PI*(2.49 if game==Event.RETURN else 2. if segment==CATCH else 1.24)


func _resolve() -> void:
	passed=true
	var within:=absf(x-projectile.x)<(.511 if game==Event.RETURN else .502)
	var through:=false
	var deflected:=within and counter>.0 and leap<.217
	if segment==BOUNCE:
		through=leap>.314
		if through:
			jumps+=1
			say("Прыжок!",false,.632)
	elif segment==AVOID:
		through=not within
		if through:
			say("Мимо!",false,.615)
	elif segment==CATCH:
		through=deflected
		if through:
			was_caught=true
			secondary_score+=1
			_moment=air
			book.cue("tip",1.128,.903)
			say("На подносе!",false,.63)
	elif deflected:
		reflected=true
		_moment=air
		_return_origin=projectile
		parries+=1
		through=true
		book.cue("spring",1.318)
		say("Отбито!",false,.639)
	elif game==Event.SHOW:
		through=not within
		if through:
			say("Мимо!",false,.61)
	if through:
		if not reflected:
			book.cue("tick",1.058,.687)
		get_point(reflected or segment==BOUNCE or was_caught)
		saves+=1
		spark=.379
	else:
		remaining-=1
		missed_prop+=1
		knock=.551 if within or segment==BOUNCE else .193
		streak=0
		book.cue("bump",.884)
		book.cue("spring",.87,.73)
		book.emit("bump")
		say("Сел в пуф!" if within else "Ускользнуло!",true,.61)
	progress=(index+1.)/strikes.size()


func _step(dt:float) -> void:
	_t+=dt
	counter=maxf(.0,counter-dt)
	cooldown=maxf(.0,cooldown-dt)
	knock=maxf(.0,knock-dt)
	spark=maxf(.0,spark-dt)
	drift=book.intoxication*(sin(_t*4.318)*.151+.044*sin(_t*8.676))
	var desired:=(lane-1.)*X+drift
	var friction:=18.44-book.intoxication*2.29
	vx+=((desired-x)*126.-vx*friction)*dt
	x+=vx*dt
	vy-=9.81*dt
	leap=maxf(.0,leap+vy*dt)
	if leap<=.0:
		vy=.0
	if _t<3.64:
		_dishes(dt)
	if _t>.429:
		book.disturbance.recorded=true
	if _t>.747 and game!=Event.TRAY:
		book.disturbance.guard=true
	match mode:
		"pop":
			guard_x=lerpf(3.296,.0,smoothstep(.376,1.898,_t))
			if _t>=2.141:
				_prepare()
		"windup":
			charge-=dt
			guard_x=move_toward(guard_x,(aim-1.)*.441,dt*2.67)
			if charge<=.0:
				_throw()
		"air":
			air+=dt
			_project()
			if not passed and air>=launch:
				_resolve()
			if air>=launch+(.531 if reflected or was_caught else .372):
				index+=1
				_prepare()
		"fall":
			fall+=dt
			if fall>=1.073:
				_wrap_up(false)


func tick(dt:float,_move_axis:Vector2,_held:Dictionary) -> void:
	_left+=dt
	while phase=="play" and _left>=STEP:
		_step(STEP)
		_left-=STEP


func _escape(apology:=false) -> void:
	if phase!="play":
		return
	# Fired stage props keep falling even when the guest heads out early.
	for i in 180:
		_dishes(STEP)
	_wrap_up(true,apology)


func _wrap_up(escaped:bool,apology:=false) -> void:
	var success:=remaining>0 and not escaped
	Event.ending(book.disturbance,success,escaped,apology,catches,_flavor)
	host_comment=book.disturbance.host_line
	var text:="%s  «%s»"%[book.host,host_comment]
	heading="Извинения приняты" if apology else "Успел уйти" if escaped else "Обошлось!" if success else "Переполох"
	badge="Ущерб  %d ₽"%book.disturbance.damage if book.disturbance.damage else "Посуда цела"
	mode="end"
	var summary:=book.disturbance.duplicate(true)
	summary.merge({"caught":catches,"parries":parries,"jumps":jumps,"dodges":saves-parries-jumps-secondary_score,
		"missed":missed_prop,"rescued_props":secondary_score})
	finish("played" if escaped else "won" if success else "lost",roundi(100.*saves/strikes.size()),"disturbance",text,5,summary)


func separate() -> bool:
	_escape()
	return true


func actions() -> Array:
	if phase=="result":
		return [button("accept","Уйти",true)]
	var act:="Поймать" if mode=="pop" else "Прыжок" if segment==BOUNCE else "Поднос" if game==Event.TRAY else "Отбить"
	return [button("left",""),button("accept",act,true),button("right",""),
		button("third","Извиниться"),button("secondary","Уйти")]


func report() -> Dictionary:
	var data:={"activity":id,"phase":phase,"mode":mode,"time":time,"score":score,"variant":variant,
		"combo":streak,"line":response,"hp":remaining,"wave":index,"incoming":segment,"lane":lane,"aim":aim,
		"variant_game":game,"landing":charge+launch if mode=="windup" else launch-air,"counter":counter,"height":leap,
		"disturbance":book.disturbance.duplicate(true)}
	return data

