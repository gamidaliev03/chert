extends "turn.gd"
## A tabletop wager in points. Padded cups balance on a sprung beam.
## A wobble is a result of the character's comic act, never a recipe or
## an instruction to drink. A deliberate spill is available at any time.
const ORIGIN:=Vector3(.0,1.078,.068)
const RELEASE:=1.895
const HEIGHT:=.187
const WIDTH:=.429
const TABLE:=.747
const EDGE:=1.127
const TILT:=.229
const STEP:=1./120.
const CHAINS:=["Пенный баланс","На честном слове","Звонкий поднос"]
const TRICKS:=["Качели у стойки","Лимонные башни","Пенная корона","Южный ветер","Фокус с пятачком"]
const MOODS:=["Спорим, не упадёт?","А в центр поставишь?","Стойка ходит ходуном!","Ловко!","Пена на потолке!"]
var mode:=""
var current:=-1
var cups:Array[Dictionary]=[]
var heights:=[0,0,0,0,0]
var tilt:=.0
var speed:=.0
var lever:=.0
var meter:=.0
var wobble:=.0
var trouble:=0
var rally:=0
var misses:=0
var secured:=0
var served:=0
var target:=2
var rack:=0
var limit:=7
var bonus:=0
var throw_x:=.0
var swing_rate:=.0
var arrow:=1.
var scatter:=.0
var steam:=.0
var clock_left:=.0
var balance_until:=.0
var meter_alarm:=.0
var annoyed:=false
var host_word:=""
var first_points:=0
var _left:=.0
var _t:=.0
var _at:=.0
var _turn:=.0
var _drive:=.0
var _tap:=.0
var _sting:=.0
var _season:=0


func preview() -> void:
	heading=CHAINS[variant]
	_season=book.flavour()
	instruction="Опусти кружку на светлый круг"
	badge=TRICKS[_season]
	status=""
	theme=["blues","bossa","swing"][variant]
	bpm=[94,97,116][variant]
	book.music(theme,bpm)
	throw_x=.0
	target=2
	phase="ready"
	mode=""
	cups.clear()
	heights=[0,0,0,0,0]
	tilt=.0
	host_word=MOODS[0]
	wobble=book.bar.wobble


func begin() -> void:
	preview()
	phase="play"
	book.bar.played=true
	book.bar.witnesses=book.witnesses.duplicate()
	_t=.0
	_at=.0
	_left=.0
	_sting=.0
	_tap=.0
	_turn=.0
	speed=.0
	lever=.0
	annoyed=false
	current=-1
	secured=0
	served=0
	limit=7+variant
	rally=0
	first_points=book.bar.rally
	trouble=book.bar.trouble
	misses=0
	bonus=0
	scatter=.0
	steam=.0
	clock_left=.0
	balance_until=.0
	meter_alarm=.0
	_next()


func slot(x:int) -> Vector3:
	return ORIGIN+Vector3((x-2.)*WIDTH,.047,.0).rotated(Vector3.BACK,tilt)


func _next() -> void:
	if served>=limit or misses>=3:
		_finish(false)
		return
	mode="target"
	current=-1
	var choices:=[]
	for j in 5:
		if heights[j]<2:
			choices.append(j)
	if choices.is_empty():
		_finish(false)
		return
	if served==0:
		target=2
	elif served==1:
		target=3 if book.rng.randi()%2 else 1
	else:
		target=choices[book.rng.randi_range(0,choices.size()-1)]
	arrow=1. if (served+_season)%2 else -1.
	throw_x=-arrow*.94
	swing_rate=.729+.066*served+.256*variant+.041*_season
	clock_left=5.263-.315*variant
	_at=_t
	badge="%d / %d  ·  %d очк."%[served+1,limit,rally]
	host_word=MOODS[1] if target==2 else "Левее!" if target<2 else "Правее!"
	heading=CHAINS[variant]
	instruction="Опусти на круг, стрелками держи равновесие"
	book.cue("lever",.947,.637)


func _let_go(expired:=false) -> void:
	if mode!="target" or _t<_at+.048:
		return
	mode="drop"
	current=cups.size()
	var p:=Vector3(throw_x,RELEASE,ORIGIN.z)
	var v:=Vector3(arrow*swing_rate*.076,-.125,.0)
	cups.append({"state":"drop","expired":expired,"p":p,"v":v,"angle":.0,"spin":.0,"seat":-1,"n":0,"splash":.0})
	served+=1
	_at=_t
	book.cue("drop",.955,.73)


func _place(c:Dictionary,local:Vector3) -> void:
	var which:=clampi(roundi(local.x/WIDTH)+2,0,4)
	var distance:=absf(local.x-(which-2.)*WIDTH)
	var height:=.047+float(heights[which])*HEIGHT
	if local.y>height:
		return
	var level:=int(heights[which])
	if c.expired or level>=2 or distance>(.191 if book.company.assistance else .176)-variant*.005:
		var side:=signf(local.x+.019)
		_miss(c,Vector3(side*.62,1.318,.479),side*3.665)
		_recover(.613)
		return
	rack=which
	c.state="beam"
	c.seat=which
	c.n=level
	heights[which]+=1
	c.angle=tilt
	c.p=slot(which)+Vector3.UP.rotated(Vector3.BACK,tilt)*level*HEIGHT
	secured+=1
	speed-=local.x*(.822+.227*variant)
	wobble=minf(1.,wobble+.047+.018*level)
	steam=.419
	var clean:=which==target
	var points:=10+(15 if clean else 0)+level*5+mini(15,streak*2)
	get_point(clean)
	bonus=points
	rally+=points
	_commit()
	host_word=MOODS[3] if clean else "Стоит!"
	say("%s   +%d"%["В яблочко!" if clean else "Удержал",points],false,.947)
	book.cue("cup",.864+.093*level,.825)
	if clean:
		book.cue("chime",1.074,.626)
	_recover(.691)


func _recover(seconds:float) -> void:
	mode="balance"
	_at=_t
	balance_until=_t+seconds
	progress=float(served)/limit
	instruction="Удержи поднос"
	badge="%d / %d  ·  %d очк."%[served,limit,rally]


func _miss(c:Dictionary,v:Vector3,w:float) -> void:
	if c.state=="beam":
		heights[c.seat]=maxi(0,heights[c.seat]-1)
		secured=maxi(0,secured-1)
	c.state="roll"
	c.v=v
	c.spin=w
	c.splash=.447
	steam=.471
	misses+=1
	trouble=maxi(trouble,2 if misses>=3 else 1)
	wobble=minf(1.,wobble+.067)
	streak=0
	book.cue("splash",.96,.818)
	book.cue("rubber",.787,.745)
	say("Пена летит!",true,.74)
	host_word=MOODS[2]
	_commit()


func _fall_off() -> void:
	if _sting>.0:
		return
	_sting=.621
	var side:=signf(-tilt)
	var choice:Dictionary={}
	var extreme:=-.1
	for c:Dictionary in cups:
		if c.state!="beam":
			continue
		var rank:float=(c.p.x*side)+.067*c.n
		if rank>extreme:
			choice=c
			extreme=rank
	if choice:
		_miss(choice,Vector3(1.363*side,1.441,.421),side*5.331)
		speed=-.371*speed+side*.54
		if mode=="balance":
			balance_until=_t+.514


func _spill() -> void:
	if annoyed:
		return
	annoyed=true
	mode="spill"
	_at=_t
	trouble=3
	wobble=minf(1.,wobble+.267)
	var start:=cups.size()
	if start<3:
		for i in range(start,3):
			cups.append({"state":"beam","p":slot(int(i)+1),"v":Vector3.ZERO,"angle":tilt,"spin":.0,"seat":i+1,"n":0,"splash":.0})
	for c:Dictionary in cups:
		if c.state in ["beam","drop"]:
			var side:=signf(c.p.x+.019)
			_miss(c,Vector3(side*book.rng.randf_range(.653,1.844),book.rng.randf_range(1.966,3.726),book.rng.randf_range(-.798,.776)),side*8.628)
	host_word=MOODS[4]
	scatter=1.
	speed=1.494
	heading="С ног на голову!"
	instruction="Пенный переполох"
	book.cue("spring",.743)
	book.cue("pop",.762)
	book.emit("bump")
	_commit()


func _cup_step(c:Dictionary,dt:float) -> void:
	c.splash=maxf(.0,c.splash-dt)
	match c.state:
		"beam":
			c.p=slot(c.seat)+Vector3.UP.rotated(Vector3.BACK,tilt)*c.n*HEIGHT
			c.angle=tilt
		"drop":
			c.v.y-=9.81*dt
			c.p+=c.v*dt
			if mode=="drop":
				var local:=Vector3(c.p-ORIGIN).rotated(Vector3.BACK,-tilt)
				_place(c,local)
		"roll":
			c.v.y-=9.81*dt
			c.p+=c.v*dt
			c.angle+=c.spin*dt
			var desk:=absf(c.p.x)<1.479 and absf(c.p.z)<.646
			var ground:=(TABLE if desk else .0)+.084
			if c.p.y<ground:
				c.p.y=ground
				if c.v.y< -1.:
					c.v.y*=-.366
					c.v.x*=.619
					c.v.z*=.631
					c.spin*=.55
					book.cue("rubber",1.027,.482)
				else:
					c.state="rest"
					c.angle=PI*.5*signf(c.spin)
					c.v=Vector3.ZERO


func _advance(dt:float) -> void:
	_t+=dt
	_sting=maxf(.0,_sting-dt)
	_tap=maxf(.0,_tap-dt)
	steam=maxf(.0,steam-dt)
	scatter=maxf(.0,scatter-dt*.562)
	var side:=clampf(_drive+(_turn if _tap>.0 else .0),-1.,1.)
	lever=move_toward(lever,side,dt*8.516)
	var load:=.0
	for j in 5:
		load+=float(heights[j])*(j-2.)*WIDTH
	var shove:=(sin(_t*3.16)+.258*sin(_t*6.15))*(.22+.79*wobble)
	var torque:=-4.869*lever-load*(2.126+.36*variant)+shove
	speed+=(torque-23.24*tilt-5.837*speed)*dt
	tilt+=speed*dt
	if absf(tilt)>TILT:
		tilt=clampf(tilt,-TILT,TILT)
		if mode!="spill":
			_fall_off()
		speed*=-.343
	meter=tilt/TILT
	meter_alarm=maxf(.0,meter_alarm-dt)
	if absf(meter)>.73 and meter_alarm<=.0:
		meter_alarm=.67
		book.cue("bell",.73,.468)
	if mode=="target":
		throw_x+=arrow*swing_rate*dt
		if absf(throw_x)>.976:
			throw_x=clampf(throw_x,-.976,.976)
			arrow*=-1.
			book.cue("tick",1.073,.497)
		clock_left-=dt
		if clock_left<=.0:
			_let_go(true)
	for c:Dictionary in cups:
		_cup_step(c,dt)
	if mode=="balance" and _t>=balance_until:
		_next()
	elif mode=="spill" and _t-_at>=1.896:
		_finish(false)


func _commit() -> void:
	book.bar.wobble=wobble
	book.bar.rally=first_points+rally
	book.bar.trouble=trouble
	book.intoxication=wobble


func _finish(quiet:bool) -> void:
	if phase!="play":
		return
	_commit()
	var success:=secured>=limit-2 and not annoyed
	var line:="«Всё, я до дома». Артём подхватил куртку." if quiet else "Поднос выдержал! %s хлопает в ладоши."%book.host if success else "Вот это номер. Усы из пены у всех!" if annoyed else "Поклонился и поймал последнюю кружку."
	mode="end"
	heading="К выходу" if quiet else "Спор выигран" if success else "Пенная вечеринка" if annoyed else "Поднос победил"
	badge="%d очк.  ·  %d / %d"%[rally,secured,limit]
	finish("played" if quiet else "won" if success else "lost",clampi(roundi(secured*88./limit)+perfect*2,0,100),
		"foam" if annoyed else "bar",line,maxi(1,served+1),
		{"rally":rally,"held":secured,"drops":misses,"wobble":wobble,"trouble":trouble,"prank":annoyed,"witnesses":book.witnesses.duplicate()})


func tick(dt:float,motion:Vector2,_held:Dictionary) -> void:
	_drive=motion.x
	_left+=dt
	while _left>=STEP and phase=="play":
		_advance(STEP)
		_left-=STEP


func idle(dt:float) -> void:
	if phase=="ready":
		throw_x=.914*sin(clock*2.173)
		tilt=.049*sin(clock*2.374)
		meter=tilt/TILT
	elif phase=="result":
		for c:Dictionary in cups:
			if c.state=="roll":
				_cup_step(c,minf(.034,dt))
		scatter=maxf(.0,scatter-dt*1.117)
		steam=maxf(.0,steam-dt)


func action(key:String) -> void:
	if key=="secondary":
		_finish(not annoyed)
		book.emit("leave")
	elif key=="third":
		_spill()
	elif key in ["left","right"]:
		_turn=1. if key=="right" else -1.
		_tap=.144
	elif key=="accept":
		_let_go()


func point(p:Vector2,drag:bool,release:bool) -> void:
	if phase!="play" or release:
		return
	if absf(p.x)<.91 and not drag:
		_let_go()
	elif absf(p.x)<2.:
		_turn=signf(p.x)
		_tap=.282


func command(key:String) -> void:
	if phase=="result":
		if key=="secondary":
			book.emit("leave")
		elif key=="third":
			book.emit("confetti")
		else:
			super.command(key)
	else:
		super.command(key)


func separate() -> bool:
	if phase=="play":
		_finish(not annoyed)
	return true


func actions() -> Array:
	if phase=="ready":
		return [button("left",""),button("accept","Поспорить",true),button("right","")]
	if phase=="result":
		return [button("accept","Ещё спор"),button("third","Хлопушка"),button("secondary","Домой",true)]
	if mode=="spill":
		return [button("secondary","На выход")]
	var options:=[button("left","")]
	if mode=="target":
		options.append(button("accept","Опустить",true))
	options.append(button("right",""))
	options.append(button("third","Сбить!"))
	options.append(button("secondary","Тихо уйти"))
	return options


func report() -> Dictionary:
	var data:=super.report()
	data.merge({"mode":mode,"rally":rally,"trouble":trouble,"wobble":wobble,"target":target,"held":secured,
		"drops":misses,"cup":throw_x,"tray":meter,"served":served,"limit":limit,"prank":annoyed})
	return data

