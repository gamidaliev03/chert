extends "res://characters/street_skin.gd"

const Wardrobe := preload("res://characters/wardrobe.gd")
const Plan := preload("res://core/neighbors/plan.gd")
const Kit := preload("res://world/neighbors/kit.gd")
var shadow: Node3D
var item: Node3D
var owner_id := ""
var flat := -1
var _yaw := .0
var _weight := .0
var _seed := 0
var _woman := false
var _mug: Node3D
var _familiar := false
var _lean := .0


func _base(palette: Dictionary) -> void:
	set_person_solid(false)
	shadow = Node3D.new()
	shadow.name = "Contact"
	add_child(shadow)
	var b := Kit.new()
	b.cast(Vector3(.0,.036,.033),1.29,1.087,.431)
	b.cast(Vector3(.0,.039,.014),.754,.547,.518)
	b.done(shadow,palette.coat,"Ground",palette.shadow)
	item = Node3D.new()
	item.name = "InHands"
	add_child(item)


func hero(palette: Dictionary) -> void:
	name = "Player"
	owner_id = "hero"
	setup(owner_id)
	_base(palette)
	pose(.0,false,.0)


func tenant(face: Dictionary,palette: Dictionary) -> void:
	flat = face.flat
	owner_id = face.id
	_seed = face.seed
	_woman = face.woman
	name = "Neighbor%d"%flat
	set_meta("resident_id",face.id)
	var look := Wardrobe.look(face)
	setup(str(look.model))
	if look.has("height"):
		proportions(look.height,look.width,look.build)
	personality(face.id,face.age)
	batch_street_rig(look)
	_base(palette)
	if not face.real and face.woman and face.age>46:
		_rollers(palette.coat)
	if not face.real and (_seed%3 or face.woman):
		_mug = Node3D.new()
		add_child(_mug)
		var b := Kit.new()
		b.mug(Vector3(.0,-.057,.0),Kit.CREAM,1.15)
		for x in 6:
			var v := Vector3(cos(x*TAU/6.),.0,sin(x*TAU/6.))
			b.oval(v*.068+Vector3.UP*.023*sin(x*2.26),Vector3.ONE*.015,Kit.TOMATO,Kit.SOLID,6)
		b.done(_mug,palette.coat,"Tea")
	pose(.0,false,.01)


func _rollers(coat: Material) -> void:
	var b := Kit.new()
	for i in 9:
		var angle := -1.65+.436*i
		var v := Vector3(cos(angle),.0,sin(angle))
		var p := v*.131+Vector3.UP*(.237+.023*cos(angle*3.))
		var across := v.cross(Vector3.UP)*.042
		b.rod(p-across,p+across,.033,Color("#ea5675"),Kit.SOLID,8)
		b.rod(p-across*.65,p+across*.65,.037,Color("#914c39"),Kit.SOLID,8)
	b.done(_head,coat,"Rollers")


func _sync() -> void:
	if _skeleton:
		_sync_pose()


func _arm_to(i: int,aim: Vector3,pole: Vector3) -> void:
	# Solve the shoulder/elbow chain in chest coordinates. Both hands
	# follow the rotating prop; the arms never scale with the reach.
	var joint := _arms[i]
	var elbow := _elbows[i]
	var parent_node := joint.get_parent_node_3d()
	var target_world := to_global(aim)
	var target := parent_node.to_local(target_world)-joint.position
	var s := -1. if i==0 else 1.
	var wrist := Vector3(.011*s,-.284,-.035)
	var upper := elbow.position.length()
	var fore := wrist.length()
	var length := clampf(target.length(),absf(upper-fore)+.001,upper+fore-.001)
	if target.length_squared()<.00001:
		return
	var axis := target.normalized()
	var hinge := (pole-axis*pole.dot(axis)).normalized()
	var along := (length*length+upper*upper-fore*fore)/(2.*length)
	var vector := axis*along+hinge*sqrt(maxf(.0,upper*upper-along*along))
	joint.quaternion = Quaternion(elbow.position.normalized(),vector.normalized())
	var delta := joint.to_local(target_world)-elbow.position
	if delta.length_squared()>.00001:
		elbow.quaternion = Quaternion(wrist.normalized(),delta.normalized())


func _squat(amount: float) -> void:
	_hips.position.y -= .137*amount
	_chest.rotation.x -= .196*amount
	for i in 2:
		_legs[i].rotation.x += .54*amount
		_knees[i].rotation.x -= 1.089*amount
		_feet[i].rotation.x += .55*amount


func _carry(run,kind: String,dt: float) -> void:
	var heavy := kind=="tv"
	var bowl := kind in ["leak","cat"]
	var paper := kind=="post"
	var turn := .0
	var pitch := .0
	var rock := .0
	if run.cargo:
		var v: Vector2 = run.cargo.tilt
		turn = v.dot(Vector2(cos(_yaw),-sin(_yaw)))
		pitch = v.dot(Vector2(-sin(_yaw),-cos(_yaw)))
		rock = run.cargo.stumble/.53
	var step := cos(run.gait*PI)*clampf(run.velocity.length()*.47,.0,1.)
	_weight = move_toward(_weight,1. if heavy else .0,dt*3.6)
	var bend := .14*_weight+.64*rock
	if run.state=="lift":
		bend += .72*sin(PI*clampf((run.age-.208)/.905,.0,1.))
	_squat(bend)
	_chest.rotation.x += .175*_weight-.108*rock
	_chest.rotation.z += .092*_weight*step+.092*turn
	_head.rotation.x -= .119+.111*_weight+.173*rock
	if heavy:
		item.position = Vector3(.033*step,.919-.116*bend+.019*sin(run.gait*TAU),-.418)
	elif bowl:
		item.position = Vector3(.0,1.019,-.441)
	elif paper:
		item.position = Vector3(.08,1.099,-.405)
	else:
		item.position = Vector3(.0,1.053,-.411)
	item.rotation = Vector3(.047*pitch,.04*step,-.089*turn-.034*step)
	for i in 2:
		var side := -1. if i==0 else 1.
		var p := Vector3(.121*side,.059,-.03)
		if heavy:
			p = Vector3(.354*side,.082,.107)
		elif bowl:
			p = Vector3((.284 if kind=="leak" else .157)*side,.072,.017)
		elif paper:
			p = Vector3(.109*side,.017,.031)
		var goal := item.transform*p
		_arm_to(i,goal,Vector3(side,-.751,.696))


func _knock(run) -> void:
	var age: float = run.age-run._approach
	var amount := .0
	for hit: float in [.0,.211,.458]:
		if hit>.25 and not run._thunder:
			continue
		amount = maxf(amount,1.-smoothstep(.0,.148,absf(age-hit)))
	var drive := amount*(1. if run._thunder else .747)
	_chest.rotation.x -= .198*drive
	_chest.rotation.y -= .19*drive
	_hips.position.z -= .061*drive
	_head.rotation.x += .213*drive
	_arm_to(1,Vector3(.106,1.331+.023*amount,-.323-.329*amount),Vector3(1.,-.21,.68))


func move_player(run,dt: float) -> void:
	var target: float = atan2(-run.facing.x,-run.facing.y)
	_yaw = lerp_angle(_yaw,target,1.-exp(-dt*(11.12 if run.heavy() else 22.)))
	if dt<=.0:
		_yaw = target
	rotation.y = _yaw
	position = run.position
	var walking: bool = run.animation=="walk" or run.animation=="stairs"
	var speed: float = run.velocity.length() if walking else .0
	if walking and run.state in ["knock","approach","pick_ready","receive"]:
		speed = 2.717
	pose(speed,false,dt)
	shadow.visible = run.state!="steps"
	var kind: String = run.carrying()
	if run.favor and run.favor.kind in ["post","leak"]:
		kind = run.favor.kind
	if not kind.is_empty():
		_carry(run,kind,dt)
	elif run.state=="lift" or run.animation=="receive":
		var reach: float = smoothstep(.07,.575,run.age) if run.state=="lift" else .61
		_squat(.845*reach)
		for i in 2:
			var sign_ := -1. if i==0 else 1.
			_arm_to(i,Vector3(sign_*.263,.893,-.427),Vector3(sign_,-.565,.7))
	elif run.state=="knock" and run.age-run._approach>-.164:
		_knock(run)
	elif run.favor:
		var f: float = smoothstep(.29,.0,run.favor.tap_age)
		var i: int = run.favor.lane%2
		var sign_ := 1. if i else -1.
		_chest.rotation.z += .082*sin(run.age*7.269)
		_arm_to(i,Vector3(sign_*.181,1.237-.195*f,-.274-.224*f),Vector3(sign_,-.3,.53))
	if run.state=="steps":
		var foot := sin(run.gait*PI)
		for i in 2:
			var h := maxf(.0,foot*(1 if i==0 else -1))
			_legs[i].rotation.x += .293*h
			_knees[i].rotation.x -= .478*h
			_feet[i].rotation.x += .242*h
	_sync()


func live(run,dt: float) -> void:
	if flat<0 or run.home.data(flat).away:
		hide()
		return
	var f: float = smoothstep(.225,.88,run.swing[flat])
	visible = f>.0 and flat/2==run.level and run.state!="steps"
	if not visible:
		return
	var hand := Plan.side(flat)
	var entry := Plan.mirror(Plan.GUEST,hand)
	var area := smoothstep(2.274,4.16,run.feet.x*hand)
	var peek := 1.-area if run.feet.x*hand>.0 else .0
	var closer := Vector2(4.846*hand,1.842)
	var p := entry.lerp(closer,peek*f)
	p.y -= .16*(1.-f)
	var facing: Vector2 = p.direction_to(run.feet)
	facing.y = maxf(.327,facing.y)
	position = Plan.world(p,run.level)
	var desired := atan2(-facing.x,-facing.y)
	_yaw = desired if f<.17 or dt<=.0 else lerp_angle(_yaw,desired,1.-exp(-8.743*dt))
	rotation.y = _yaw
	pose(1.14 if f<.932 else .0,false,dt)
	_squat(.035+.041*sin(run.elapsed*2.814+flat))
	if _mug:
		_mug.position = Vector3(-.139,1.109+.048*sin(run.elapsed*1.66+flat),-.369)
		_arm_to(0,_mug.position+Vector3(-.052,.029,.004),Vector3(-1.,-.81,.452))
	var mood: bool = run.home.noise(flat)>0 or (run.caught and owner_id in run.saw)
	var t := sin(run.elapsed*4.39+flat)
	if mood:
		_head.rotation.y += .176*t
		_arm_to(1,Vector3(.116+.045*t,1.436,-.339),Vector3(1.,-.482,.66))
	elif run.current==flat and f<.998:
		_arm_to(1,Vector3(.224+.088*t,1.488,-.258),Vector3(1.,-.63,.445))
	if run.favor and run.favor.kind=="disc":
		_hips.rotation.z += .105*sin(run.elapsed*7.274)
		_arms[1].rotation.z += .596+.48*cos(run.elapsed*7.274)
	_sync()

