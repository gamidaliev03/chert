extends "turn.gd"
## A cue point is a physical groove. Dropping the stylus brings in a
## second 33 rpm platter; a linked pitch fader doubles as a slip control.
const CENTERS:=[Vector2(-.389,.01),Vector2(.389,.01)]
const RADIUS:=.248
const RADII:=[.227,.188,.148,.11]
const TRACKS:=[
	["Танцы у бассейна","funk","disco",108],
	["Медленнее моря","soul","bossa",92],
	["Буги у причала","swing","funk",112],
	["Лес шуршит","supper","soul",98],
	["Антенна над крышей","blues","soul",90]
]
const SPIN:=3.49
const LOCK:=.448
var side:=0
var slot:=0
var mode:=""
var series:=0
var cursor:=0
var target:=2
var hand:=.0
var motor:=1.
var clocks:=[.0,.0]
var alt:=""
var cross:=.0
var phase_error:=.0
var brake:=.0
var matched:=0
var true_hits:=0
var attempts:=0
var target_since:=.0
var drop:=.0
var grade:=.0
var old_phase:=.0
var swing:=.0
var _rpm:=.0
var _touching:=false
var _previous:=.0
var _slip:=.0
var _repeat:=.0
var _seen:=[]
var _wait:=.0
var _discrepancy:=.0
var _rolled:=.0


func preview() -> void:
	slot=variant
	if variant==0 and book.venue=="leisure_yar_smola":
		slot=3
	elif variant==0 and book.venue=="leisure_vyselki_yashik":
		slot=4
	heading=TRACKS[slot][0]
	theme=TRACKS[slot][1]
	alt=TRACKS[slot][2]
	bpm=TRACKS[slot][3]
	badge="33 об/мин"
	mode=""
	cross=.0
	motor=1.
	instruction="Положи иглу на светлую дорожку"
	book.music(theme,bpm)


func begin() -> void:
	matched=0
	true_hits=0
	attempts=0
	grade=.0
	series=0
	_seen.clear()
	clocks=[.0,.0]
	cross=.0
	side=1
	hand=.0
	_rolled=.0
	book.music(theme,bpm,true)
	book.emit("second",alt)
	_move()


func _move() -> void:
	mode="seek"
	target_since=time
	cursor=0
	hand=.0
	drop=.0
	_repeat=.0
	_touching=false
	_discrepancy=book.rng.randf_range(1.09,2.708)*(1 if series%2 else -1)
	target=book.rng.randi_range(1,3)
	while target in _seen:
		target=(target%3)+1
	_seen.append(target)
	phase_error=.0
	_rpm=.0
	brake=.0
	motor=1.
	progress=series/3.
	badge="%d из 3"%(series+1)
	heading="Опусти иглу"
	instruction="Светится нужная дорожка"
	if series==0:
		say("Коснись дорожки или двигай стрелками",false,2.16)


func _choose(direction:int) -> void:
	var before:=cursor
	cursor=clampi(cursor+direction,0,RADII.size()-1)
	if before!=cursor:
		book.cue("tick",.91+.114*cursor)
	_repeat=.36


func _touch_plate() -> void:
	phase_error=wrapf(clocks[side]-clocks[1-side],-PI,PI)


func _cue() -> void:
	if cursor!=target:
		attempts+=1
		book.cue("scratch",1.08,.72)
		say("Рядом! Найди золотое кольцо",true,1.1)
		return
	hand=cursor
	drop=.0
	mode="drop"
	heading="Две метки"
	instruction="Соедини метки стрелками"
	book.cue("tap")
	flash=.0


func _listen() -> void:
	mode="mix"
	target_since=time
	clocks[side]=clocks[1-side]+_discrepancy
	_touch_plate()
	_rpm=book.rng.randf_range(.116,.359)*(1 if series%2==0 else -1)
	heading="Сведи пластинки"
	instruction="Выровняй стрелками и сведи в зелёном"


func _mark() -> void:
	var diff:=absf(phase_error)
	if diff>LOCK:
		attempts+=1
		book.cue("scratch",.819,.74)
		say("Метки ещё врозь",true,.77)
		return
	matched+=1
	var perfect_hit:=diff<=.161
	get_point(perfect_hit)
	if perfect_hit:
		true_hits+=1
	grade+=1.-.19*diff/LOCK
	book.cue("chime",1.+series*.09,.868)
	say("Как одна!" if perfect_hit else "Переход",false,.8)
	_swap()


func _swap() -> void:
	mode="blend"
	target_since=time
	motor=1.
	_touching=false
	_slip=.0
	old_phase=phase_error


func action(key:String) -> void:
	if mode=="seek":
		if key=="accept":
			_cue()
		elif key in ["right","up","left","down"]:
			_choose(1 if key in ["right","up"] else -1)
	elif mode=="mix":
		if key=="accept":
			_mark()
		elif key in ["left","right"]:
			clocks[side]+=.176 if key=="right" else -.176
			_touch_plate()
		elif key=="secondary":
			_rpm*=-1.
			_slip=-.694
			book.cue("scratch",.796)


func point(p:Vector2,drag:bool,release:bool) -> void:
	if release:
		_touching=false
		return
	var local:Vector2=p-CENTERS[side]
	var dist:=local.length()
	if dist>RADIUS+.025 or dist<.051:
		return
	if mode=="seek" and not drag:
		var nearest:=1.
		for i in RADII.size():
			var d:=absf(dist-RADII[i])
			if d<nearest:
				cursor=i
				nearest=d
		book.cue("tick")
		return
	if mode!="mix":
		return
	var angle:=atan2(local.x,local.y)
	if _touching and drag:
		var diff:=wrapf(angle-_previous,-PI,PI)
		clocks[side]+=diff
		_rolled+=absf(diff)
		_slip=clampf(diff*2.04,-.672,.742)
		_touch_plate()
		if _rolled>.827:
			_rolled=.0
			book.cue("scratch",1.+.31*_slip,.619)
	_previous=angle
	_touching=true


func idle(dt:float) -> void:
	for i in 2:
		clocks[i]=fposmod(clocks[i]+dt*SPIN*.36,TAU)


func sync() -> float:
	return clampf(1.-absf(phase_error)/LOCK,.0,1.)


func tick(dt:float,move:Vector2,keys:Dictionary) -> void:
	_wait=maxf(.0,_wait-dt)
	_slip=move_toward(_slip,.0,dt*2.6)
	for i in 2:
		clocks[i]+=dt*SPIN
	if mode in ["seek","drop"]:
		clocks[side]=lerp_angle(clocks[side],clocks[1-side]+_discrepancy,1.-exp(-dt*9.29))
	match mode:
		"seek":
			_repeat=maxf(.0,_repeat-dt)
			var axis:=move.x-move.y
			if _repeat<=.0 and absf(axis)>.525:
				_choose(int(signf(axis)))
			hand=lerpf(hand,cursor,1.-exp(-dt*14.8))
		"drop":
			drop=minf(1.,drop+dt*2.733)
			if drop>=1.:
				_listen()
		"mix":
			var direction:=move.x
			if keys.has("secondary"):
				direction=-.911
			brake=lerpf(brake,direction,1.-exp(-14.8*dt))
			var rate:=_rpm+brake*(1.783 if absf(phase_error)<.75 else 3.241)
			clocks[side]+=rate*dt
			_touch_plate()
			motor=clampf(1.+rate*.14+_slip,.394,1.619)
			if time-target_since>=10.:
				streak=0
				say("Игла прошла метку",true,1.04)
				book.cue("no")
				_swap()
			elif _wait<=.0 and absf(phase_error)<.12:
				book.cue("tick",1.145,.476)
				_wait=.69
		"blend":
			var amount:=smoothstep(.0,1.185,time-target_since)
			phase_error=old_phase*(1.-amount)
			clocks[side]=clocks[1-side]+phase_error
			cross=amount if side==1 else 1.-amount
			progress=(series+amount)/3.
			if amount>=1.:
				series+=1
				if series>=3:
					var points:=clampi(roundi(grade*100./3.)-attempts*2,0,100)
					var line:="Три перехода! Диджей подвинул тебе наушники." if matched==3 else "Переходы  ·  %d из 3"%matched
					heading=TRACKS[slot][0]
					finish("won" if matched>=2 else "lost",points,"vinyl",line,6,
						{"matched":matched,"clean":true_hits,"track":heading})
					book.emit("second","")
					book.music(theme,bpm)
				else:
					side=1-side
					_move()


func actions() -> Array:
	if phase!="play":
		return [button("left",""),button("accept","За пульт" if phase=="ready" else "Сыграть ещё",true),button("right","")]
	if mode=="seek":
		return [button("left","К краю"),button("accept","Игла",true),button("right","К центру")]
	if mode=="mix":
		return [button("left","Назад"),button("accept","Свести",true),button("right","Вперёд"),button("secondary","Скретч")]
	return []


func report() -> Dictionary:
	var data:=super.report()
	data.merge({"side":side,"groove":target,"needle":cursor,"phase_error":phase_error,"mode":mode,
		"matched":matched,"attempts":attempts,"grade":grade,"cross":cross})
	return data

