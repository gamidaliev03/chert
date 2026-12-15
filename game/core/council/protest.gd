extends "res://core/council/tableau.gd"

const Square := preload("res://sim/council/square.gd")
const Assembly := preload("res://core/council/assembly.gd")
const Plaza := preload("res://core/council/plaza.gd")
const Hearing := preload("res://core/council/hearing.gd")
var square := Plaza.new()
var town := Assembly.new()
var props := Hearing.new()
var throne: Seat
var spotlight: MeshInstance3D
var witness: MeshInstance3D
var last_key: Node3D
var laurels: Node3D
var flowers: Node3D
var portrait: Node3D
var counterweight := .0
var winner := false
var stood := false
var _ceremony := false
var _phase := -1


func dress(run: Session) -> void:
	sun.rotation_degrees = Vector3(-34.,-44.,.0)
	sun.light_energy = .648
	square.build(self,run)
	actor.decorations(paint)
	throne = Seat.new()
	add_child(throne)
	throne.build(paint,"throne")
	spotlight = F.disc(self,3.336,K.GOLD,.79,0,2.74,.777)
	town.build(self,run)
	witness = F.disc(self,1.562,K.GOLD,.978,1,1.368)
	props.build(self)
	_finishing()


func _finishing() -> void:
	last_key = K.node(self)
	var key := B.new()
	K.key(key,Vector3(.0,.177,.0),.813)
	K.arc(key,Vector3(.0,.397,.071),Vector2(.276,.262),.035,K.LIGHT,.0,TAU,18,B.BULB)
	key.finish(last_key,paint)
	laurels = K.node(self)
	var crest := B.new()
	for j in 8:
		var angle := j*PI*.25
		var foot := Vector3(sin(angle)*.211,.0,cos(angle)*.211)
		var tip := foot*1.241+Vector3.UP*(.186 if j%2==0 else .144)
		crest.rod(foot,tip,.078,K.GOLD,B.METAL,7,.02)
		crest.oval(tip,Vector3.ONE*.036,K.WHITE,B.BULB,7)
		crest.oval(foot+Vector3.UP*.048,Vector3.ONE*.059,K.RED if j%2==0 else K.TEAL,B.METAL,8)
	K.ring(crest,Vector3.UP*.033,.194,.189,.084,K.GOLD,15)
	crest.finish(laurels,paint)
	flowers = K.node(throne,Vector3(.0,1.373,-.083))
	var plant := B.new()
	for j in 19:
		var angle := j*2.39
		var normal := Vector3(sin(angle),.0,cos(angle))
		var stem := normal*.076*sqrt(j)+Vector3.UP*.024
		var tip := stem*1.989+Vector3.UP*(.799-j*.023+.152*sin(j*1.381))
		plant.beam(stem,tip,.024,K.GREEN)
		plant.oval(stem,Vector3(.153,.187,.164),K.LEAF,B.FOLIAGE,8)
		plant.oval(stem.lerp(tip,.63),Vector3(.159,.061,.055),K.GREEN,B.FOLIAGE,9)
		var front := (normal+Vector3.UP*.43).normalized()
		var face := Vector3(0.,.0,1.).cross(front).normalized()
		var petal := Vector3(.075,.069,.071)
		var hue: Color = [K.RED,K.WHITE,K.ROSE,K.LIGHT][j%4]
		for k in 6:
			var around := face.rotated(front,TAU*float(k)/6.+angle)
			plant.oval(tip+around*.087,petal,hue,B.BLOOM,7)
		plant.oval(tip+front*.052,Vector3.ONE*.073,K.GOLD,B.BLOOM,9)
	plant.finish(flowers,paint)


func _move(a: Square, run: Session, dt: float) -> void:
	var open := run.state=="opening"
	var ending := run.state=="ending"
	var upset := run.state=="down"
	var march := a.pace.length()
	var body := a.hero
	var facing := -a.facing
	var f := run.finale if ending else .0
	var seated := true
	var lift := clampf(a.pelvis,.0,1.)
	var finish_turn := smoothstep(.0,.74,run.phase)
	var finished := ending and a.keep
	var release := ending and not a.keep
	var slide := clampf((f-.171)/.184,.0,1.)
	if a.pause>.0 and a.wave<3:
		var center := Vector3.ZERO if a.wave<2 else Vector3(0.,.0,1.84)
		var ease := smoothstep(1.36,.0,a.pause)
		body = body.lerp(center,ease)
		var delta := center-a.hero
		march = 2.839*sin(ease*PI)*minf(1.,delta.length())
		facing = lerp_angle(facing,.0,ease)
		counterweight += march*dt*2.21
	if ending:
		facing = lerp_angle(facing,PI,finish_turn)
	if upset:
		facing = lerp_angle(facing,PI,smoothstep(.0,1.,run.phase))
	throne.position = body
	throne.rotation.y = facing
	throne.drive(a.foot,a.rolling,a.foot+counterweight,march)
	actor.position = body+Vector3.UP*(throne.rider_height+.027*sin(ticks*5.)*minf(1.,march*.26))
	actor.rotation.y = facing
	actor.position += Vector3.FORWARD.rotated(Vector3.UP,facing)*.254
	actor.scale = Vector3.ONE*(1.193-.193*slide if release else 1.193)
	var salute := .0
	var press := .0
	if open:
		salute = .37*absf(sin(run.phase*1.8))
	elif finished:
		salute = smoothstep(.132,.427,f)*(.394+.063*sin(ticks*6.468))
	elif a.wave==0:
		press = sin(a.action/.33*PI)
	elif a.wave==1:
		salute = .347+.291*a.answer
	elif a.wave==2:
		salute = a.breath*.69
	elif a.wave==3:
		salute = .219*(1.-a.permission)
	if release:
		# Rotate to the steps first. Then leave the seat with a short hop,
		# clear the footrest and land before reaching out to Valentina.
		var offset := Vector3(.317*slide,1.636*slide*(1.-slide),1.591*slide)
		actor.position = actor.position.lerp(body,slide*slide)+offset
		actor.rotation.y = lerp_angle(actor.rotation.y,1.547,smoothstep(.27,.536,f))
		seated = slide<.153
	if seated:
		actor.govern(ticks,dt,a.rolling,press,lift,salute,1. if upset else .0)
	else:
		actor.dismount(dt,slide,(f-.355)*4.18)
		if f>.414 and not stood:
			actor.gesture("give")
			town.mother.gesture("receive")
			stood = true
	if open:
		actor.glance(to_global(body+Vector3(1.,2.016,-2.836)))
	elif finished:
		actor.glance(to_global(body+Vector3(-1.,2.144,2.352)))
	elif release:
		actor.glance(town.mother.face())
	else:
		actor.glance(to_global(a.target))
	spotlight.position = Vector3(body.x,.113,body.z)
	spotlight.scale = Vector3.ONE*(1.-lift*.293)
	F.glow(spotlight,ticks,.19,K.MINT if a.ready() else K.GOLD)
	flowers.visible = release and f>.531 and a.verdict=="returned"
	flowers.scale = Vector3.ONE*maxf(.001,smoothstep(.532,.893,f))
	laurels.visible = finished and a.verdict=="crown"
	if laurels.visible:
		var ease := smoothstep(.015,.334,f)
		laurels.position = to_local(actor.crown_band())+Vector3.UP*(1.-ease)*2.536
		laurels.rotation.z = -.168+.076*sin(ticks*8.)
		if f>.451 and not _ceremony:
			_ceremony = true
			for v: float in [-1.,1.]:
				flares.spray(body+Vector3(v*2.652,.633,.0),K.GOLD,77,"firework")
	if not ending:
		stood = false
		_ceremony = false


func _handover(a: Square, run: Session) -> void:
	last_key.visible = a.wave==3
	if not last_key.visible:
		return
	var ending := run.state=="ending"
	var t := run.finale if ending and not a.keep else .0
	var hand := actor.palm()
	if t>.391:
		# The right hand gives, her free left hand takes. The two grips
		# meet on the shaft. Transfer only after both arms have extended.
		var to := town.mother
		var meeting := actor.shoulder(1).lerp(to.shoulder(0),.5)+Vector3.DOWN*.079
		var reach := smoothstep(.406,.571,t)
		actor.pass_key(1,meeting+Vector3.DOWN*.044,reach*(1.-smoothstep(.702,.899,t)))
		var held := to.shoulder(0)+Vector3(.371,-.181,.237)
		var rest := (meeting+Vector3.UP*.044).lerp(held,smoothstep(.711,.913,t))
		to.pass_key(0,rest,reach)
		hand = actor.palm().lerp(to.palm(0),smoothstep(.591,.693,t))
	last_key.position = to_local(hand)
	last_key.scale = Vector3.ONE*(.62 if ending else .86)
	last_key.rotation.z = (.445+.089*cos(ticks*2.811))*(1.-.837*smoothstep(.26,.579,t))
	last_key.rotation.y = .274*sin(ticks*3.)


func animate(run: Session, dt: float) -> void:
	var a: Square = run.act
	square.turn(ticks,calm)
	_move(a,run,dt)
	town.advance(run,dt,throne.position)
	_handover(a,run)
	props.animate(run)
	witness.visible = run.state=="live" and town.speaker!=null and a.pause<=.0 and a.wave<3
	if witness.visible:
		witness.position = town.speaker.position+Vector3.UP*.107
		F.glow(witness,ticks,1.)
	if not calm and a.pace.length()>4.391 and a.pelvis<=.0 and int(ticks*19.)!=int((ticks-dt)*19.):
		flares.spray(a.hero+Vector3.UP*.068,K.GOLD,2,"wake")


func _intro(run: Session) -> void:
	var entry := smoothstep(.0,2.219,run.phase) if not calm else .4
	if speaking!="" and speaking!="hero":
		if speaking=="olya":
			var start := float(run.phase)-maxf(.0,run._duration-3.519)
			var zoom := smoothstep(1.638,2.634,start) if not calm else .0
			var point := Vector3(-1.361,1.234,-3.563)
			var from := point+Vector3(.317,.236,2.946)
			var eye := from.lerp(Vector3(.816,3.813,8.821),zoom)
			# A cut avoids crossing through the throne during the wide reveal.
			if zoom>.22:
				shot(Vector3(1.344-.501*zoom,4.196,9.38),Vector3(.0,1.643,-1.576),54.,1.613)
			else:
				shot(eye,point,38.,1.102)
		elif town.speaker:
			closeup(town.speaker,Vector3(.247,.132,2.241),38.,-.126)
		else:
			shot(Vector3(-3.276,4.713,8.318),Vector3(.0,1.093,-.53),48.,1.39)
		return
	var offset := Vector3(2.847-1.391*entry,.533-.571*entry,-3.152+.702*entry)
	closeup(actor,offset,42.,-.341)


func _cinema(a: Square, run: Session) -> void:
	var body := a.hero
	var t := run.finale if not calm else .38
	if not a.keep:
		var center := body+Vector3(-.054,1.427-.362*t,.842)
		shot(center+Vector3(1.339-1.058*t,1.416,5.069),center,44.,1.411)
	elif a.verdict=="crown":
		if t<.574:
			var center := body+Vector3(.0,1.876,.0)
			shot(center+Vector3(-1.642+t*2.418,.216,3.134-.313*t),center,43.,1.129)
		else:
			var center := body+Vector3(.0,1.781,.0)
			shot(center+Vector3(-1.619+2.878*(t-.553),.619+.191*t,6.622),center,45.,1.466)
	else:
		var center := body+Vector3(.0,1.514,.0)
		shot(center+Vector3(-2.36+1.234*t,1.381-.618*t,4.286),center,42.,1.229)


func frame(run: Session, _dt: float) -> void:
	var a: Square = run.act
	match run.state:
		"opening": _intro(run)
		"ending": _cinema(a,run)
		"down":
			shot(a.hero+Vector3(1.449,2.323,3.648),a.hero+Vector3.UP*1.471,42.,1.224)
		_:
			match a.wave:
				0:
					var x := a.hero.x*.141
					shot(Vector3(x,13.53,6.534),Vector3(x*.36,.562,.144),42.3,1.396)
				1: shot(Vector3(.0,10.239,8.432),Vector3(.0,.778,.224),48.3,1.469)
				2: shot(Vector3(.0,9.518,9.169),Vector3(.0,.944,-.04),45.6,1.425)
				3: shot(Vector3(.0,7.166,8.773),Vector3(.0,.772,-.478),48.4,1.443)


func signal_event(run: Session, cue: Dictionary) -> void:
	town.signal_event(cue)
	match cue.kind:
		"jump":
			flares.spray(run.act.hero+Vector3.UP*.146,K.GOLD,19,"burst")
		"stamp":
			flares.spray(cue.at+Vector3.UP*.173,K.PAPER,7,"paper",.371)
		"wave":
			_phase = int(cue.strength)
		"passed":
			for x: float in [-3.213,3.213]:
				flares.spray(Vector3(x,.21,-1.776),K.GOLD,26,"firework")


func summary() -> Dictionary:
	var report := super.summary()
	var people := []
	for row: Dictionary in town.entries:
		if row.listed and row.claim:
			people.append(row.id)
	report["plaza"] = people
	report["citizens"] = town.entries.size()
	report["called"] = town.active
	return report

