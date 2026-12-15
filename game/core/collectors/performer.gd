extends "res://characters/street_skin.gd"

const Outfit := preload("res://core/collectors/uniform.gd")
const Person := preload("res://core/collectors/delegate.gd")
const Chase := preload("res://core/collectors/run.gd")
var number := 0
var _yaw := .0
var _last_move := ""


func cast(index: int, paint: Material) -> void:
	number = index
	setup(Chase.CAST[index][2])
	Outfit.add_costume(self,index,paint)
	set_person_solid(false)
	_yaw = -PI*.5 if index==0 else PI*.5
	rotation.y = _yaw
	pose(.0,false,.01)


func palm(side: int) -> Vector3:
	var s := -1. if side==0 else 1.
	return _elbows[side].to_global(Vector3(.011*s,-.284,-.035))


func sole(which: int) -> Vector3:
	return _feet[which].to_global(Vector3(.0,-.042,-.127))


func waist() -> Vector3:
	return _chest.to_global(Vector3(.0,.25,-.04))


func _arms_in(weight: float, high: float) -> void:
	for i in 2:
		var side := -1. if i==0 else 1.
		var up := Vector3(.57+.26*high,.16*side,.12*side)
		var bend := Vector3(1.16+.54*high,.36*side,-.24*side)
		_arms[i].rotation = _arms[i].rotation.lerp(up,weight)
		_elbows[i].rotation = _elbows[i].rotation.lerp(bend,weight)


func _crouch_by(n: float) -> void:
	_hips.position.y -= .112*n
	_chest.rotation.x -= .18*n
	for i in 2:
		_legs[i].rotation.x += n*.493
		_knees[i].rotation.x -= n*.968
		_feet[i].rotation.x += n*.475


func _gesture_arm(index: int, f: float, both := false) -> void:
	# Wind-up and follow-through have different lengths. Animation peaks
	# on the same beat as contact in the ground simulation.
	var side := -1. if index==0 else 1.
	var wind := sin(PI*clampf(f/.35,.0,1.))
	var drive := smoothstep(.13,.42,f)*(1.-smoothstep(.48,.94,f))
	_chest.rotation.x += .092*wind-.27*drive
	_hips.position.z -= .115*drive
	_chest.rotation.y += (.0 if both else side)*(.54*drive-.34*wind)
	_hips.rotation.y += (.0 if both else side)*(.18*drive-.11*wind)
	_crouch_by(wind*.51+drive*.14)
	for i in 2:
		var s := -1. if i==0 else 1.
		if i==index or both:
			_arms[i].rotation = Vector3(.59-.62*wind+1.3*drive,-s*(.41*drive+.42*wind),s*(.18+.61*wind))
			_elbows[i].rotation = Vector3(1.31+.41*wind-1.20*drive,s*.31,-s*(.32+.015*wind))
		else:
			_arms[i].rotation.x -= .81*drive
			_arms[i].rotation.z += s*.41*drive
			_elbows[i].rotation.x = 1.16+.49*wind+.32*drive
	_legs[index].rotation.x += .30*drive
	_knees[index].rotation.x -= .22*drive
	_legs[1-index].rotation.x -= .28*drive


func _dance(f: float, whirl: bool) -> void:
	var raise := smoothstep(.035,.322,f)*(1.-smoothstep(.58,.98,f))
	var extension := smoothstep(.26,.506,f)*(1.-smoothstep(.55,.85,f))
	var angle := smoothstep(.15,.47,f)*.73+smoothstep(.47,.88,f)*.27
	_chest.rotation.z += .19*raise
	_chest.rotation.x += .24*raise
	_hips.position.x -= .056*raise
	_hips.rotation.y += .22*raise
	_hips.position.y -= .054*raise
	_legs[0].rotation.x += .33*raise
	_knees[0].rotation.x -= .66*raise
	_feet[0].rotation.x += .33*raise
	_legs[1].rotation = Vector3(1.55*raise+.28*extension,.18*raise,.12*raise)
	_knees[1].rotation.x = -1.62*raise+1.49*extension
	_feet[1].rotation.x = -.36*raise
	for i in 2:
		var side := -1. if i==0 else 1.
		_arms[i].rotation.x += (.91 if i==0 else -.31)*raise
		_arms[i].rotation.z += side*(1.12 if whirl else .53)*raise
		_elbows[i].rotation.x += (.38 if whirl else .27)*raise
	if whirl:
		rotation.y += TAU*angle
		_chest.rotation.y += .15*raise


func _fall(f: float) -> void:
	var settle := smoothstep(.13,.72,f)
	var pop := sin(PI*clampf(f/.73,.0,1.))
	_hips.position.y = lerpf(_hips.position.y,.131,settle)
	_hips.position.z = lerpf(_hips.position.z,.083,settle)
	_chest.rotation.x = .67*pop+.19*settle
	_chest.rotation.z += .083*sin(_elapsed*2.51)*settle
	_head.rotation.x -= .4*pop
	_head.rotation.z += .19*settle
	for i in 2:
		var side := -1. if i==0 else 1.
		var fold := smoothstep(.06,.58,f)
		_legs[i].rotation = Vector3(1.62*fold,side*.23,0.)
		_knees[i].rotation.x = -.13*fold
		_feet[i].rotation.x = -.17*fold
		_arms[i].rotation = Vector3(-.39*settle,.0,side*(.32+1.74*pop))
		_elbows[i].rotation.x = .48*pop+.39*settle


func perform(person: Person, run: Chase, dt: float) -> void:
	var mine := number==0
	var large := number==Chase.DIRECTOR
	var f := person.progress()
	var kind := person.move
	var pace := minf(6.3,person.speed)
	var target_yaw := atan2(-person.face.x,-person.face.y)
	if kind=="plop":
		target_yaw = lerp_angle(target_yaw,PI,.63*smoothstep(.12,.68,f))
	if run.state=="printing":
		if mine:
			target_yaw = lerp_angle(-.63,PI-.16,smoothstep(1.12,2.62,run.age))
		elif large:
			target_yaw = lerp_angle(-1.41,PI+.37,smoothstep(1.23,2.84,run.age))
	_yaw = lerp_angle(_yaw,target_yaw,1.-exp(-dt*(34. if kind in Chase.CHAIN else 17.)))
	if _last_move=="" or dt<=.0:
		_yaw = target_yaw
	rotation.y = _yaw
	position = person.location()
	if kind!=_last_move:
		if kind in ["stumble","plop"]:
			silent_reaction(.61,"worried")
		elif kind in ["prepare","fuss","alert"]:
			silent_reaction(.69,"angry")
		_last_move = kind
	locomotion(person.vy,person.grounded(),.0,.0)
	pose(pace,false,dt)
	var story := run.state in ["arrival","director","printing"]
	if not story and run.state not in ["passage","carry"] and kind!="plop":
		_arms_in((1.-smoothstep(1.26,4.,pace))*.69,.09)
	if large:
		for i in 2:
			var side := -1. if i==0 else 1.
			_arms[i].rotation.z += .23*side
			_elbows[i].rotation.z -= .13*side
	match kind:
		"left","right","shove":
			_gesture_arm(0 if kind=="left" else 1,f,kind=="shove" and not large)
		"kick","dance":
			_dance(f,kind=="dance")
		"guard","cover":
			var up := 1. if kind=="cover" else person.block
			_arms_in(up,1.)
			_crouch_by(.56*up)
			_head.rotation.x -= .17*up
		"stumble":
			var back := sin(PI*pow(f,.67))
			_chest.rotation.x += .48*back
			_head.rotation.z -= .12*back
			for i in 2:
				var side := -1. if i==0 else 1.
				_arms[i].rotation.x -= .72*back
				_arms[i].rotation.z += side*1.04*back
				_elbows[i].rotation.x *= 1.-back*.9
		"plop":
			_fall(f)
		"dash":
			var tuck := sin(PI*f)
			_chest.rotation.x -= .32*tuck
			_chest.rotation.z += .137*tuck
			_arms[0].rotation.x -= .7*tuck
			_arms[1].rotation.x += .51*tuck
			_hips.position.y -= .058*tuck
		"alert","prepare":
			var pull := smoothstep(.0,.56,f)
			_crouch_by(.71*pull)
			_chest.rotation.z -= .11*pull
			_head.rotation.x += .24*pull
			_arms[1].rotation.x -= pull*.86
			_arms[1].rotation.z += pull*.61
			_elbows[1].rotation.x += .44*pull
			_legs[0].rotation.x += .16*pull
			_legs[1].rotation.x -= .16*pull
		"barge":
			_chest.rotation.x += .23
			_arms[1].rotation.z += 1.16
			_elbows[1].rotation.z += .46
			_head.rotation.z -= .17
		"fuss":
			_crouch_by(smoothstep(.0,.65,f))
			_arms[1].rotation.z += .73*sin(PI*f)
		"leap":
			_arms[1].rotation.z += 1.47
			_chest.rotation.x += .16
		"bang":
			_crouch_by(1.-f)
		"ask","announce","submit":
			var value := smoothstep(.0,.24,f)*(1.-smoothstep(.72,1.,f))
			_arms[1].rotation.x += (1.38 if kind=="submit" else .64)*value
			_arms[1].rotation.z += (.12 if kind=="submit" else .74)*value
			_elbows[1].rotation.x += .61*value
			_chest.rotation.y += .18*value
			_head.rotation.z += .13*value
		"recover":
			_chest.rotation.x -= .17*sin(PI*f)
			_arms[1].rotation.z += .38*sin(PI*f)
	if person.pain>.0 and kind!="plop":
		var flash := sin((1.-clampf(person.pain/.26,.0,1.))*PI)
		_chest.rotation.x += .084*flash
	if (mine and run.grip) or (large and run.state in ["fight","director"] and person.hp>0):
		var hand := 1 if mine else 0
		var sign_side := 1. if mine else -1.
		_arms[hand].rotation = Vector3(.07+.26*_stride.arm,.0,sign_side*(.261 if mine else .314))
		_elbows[hand].rotation = Vector3(.262,.115*sign_side,-sign_side*.108)
	if _skeleton:
		_sync_pose()
