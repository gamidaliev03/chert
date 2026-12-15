extends RefCounted

## The tray and the crane have reachable hand controls. A two-link solve
## updates after the walk cycle so feet and arms can move independently.
const Actor := preload("res://characters/street_skin.gd")
const Stage := preload("res://core/serial_field_stage.gd")
const Assignment := preload("res://sim/serial_assignment.gd")
const B := preload("res://world/brod/urban_mesh.gd")
const SKIN := Color("#e9b581")
const RUBBER := Color("#18313c")
const STEEL := Color("#b4cace")
const RED := Color("#e54e42")
const LEMON := Color("#ffca58")
var stage: Stage
var actor: Actor
var mount: Node3D
var joystick: Node3D
var button: Node3D
var _lean := 0.
var _push := 0.
var _turn := 0.
var _done := false
var _arms := []
var _elbows := []
var _grips: Array[Node3D] = []
var _local: Array[Vector3] = []


func build(scene: Stage, _people: Array) -> void:
	stage = scene
	var run := stage.run
	match run.mode:
		Assignment.TRAY:
			mount = stage._node(stage.rig, Vector3(.0,.0,-1.078))
			actor = _hero(mount, PI)
			var tray := B.new()
			for side: float in [-1., 1.]:
				var x := -side*.303
				tray.rod(Vector3(x,.615,-.61), Vector3(x,.976,-.772),.035, STEEL,B.METAL)
				tray.rod(Vector3(x-.127,.98,-.772), Vector3(x+.127,.98,-.772),.041,RUBBER,B.METAL)
				_grips.append(stage.body)
				_local.append(Vector3(x,.98,-.772))
			tray.finish(stage.body, stage.paint)
		Assignment.MAGNET:
			mount = stage._node(stage.root, Vector3(-6.37,.0,1.46))
			actor = _hero(mount, PI)
			var desk := B.new()
			desk.box(Vector3(.0,.49,.54),Vector3(.91,.96,.52),B.METAL,Stage.TEAL)
			desk.box(Vector3(.0,.96,.54),Vector3(1.13,.08,.66),B.METAL,LEMON)
			for i in 5:
				desk.box(Vector3(i*.12-.25,.66,.813),Vector3(.061,.163,.035),B.METAL,RUBBER)
			desk.finish(mount,stage.paint)
			joystick = stage._node(mount,Vector3(.266,1.,.424))
			var handle := B.new()
			handle.rod(Vector3.ZERO,Vector3(0,.202,0),.024,STEEL,B.METAL)
			handle.oval(Vector3(0,.196,0),Vector3(.116,.112,.116),RUBBER,B.METAL,9)
			handle.finish(joystick, stage.paint)
			button = stage._node(mount,Vector3(-.264,1.,.471))
			var switch := B.new()
			switch.rod(Vector3.ZERO,Vector3(0,.089,0),.088,RED,B.BULB,12)
			switch.finish(button,stage.paint)
			_grips.assign([joystick,button])
			_local.assign([Vector3(0,.19,0),Vector3(0,.102,0)])
		Assignment.ROAD:
			actor = stage.hero
			if not actor:
				return
			mount = stage._node(actor,Vector3(0.,1.11,-.355))
			mount.rotation.x = -.46
			var wheel := B.new()
			wheel.rod(Vector3(0.,0.,-.20),Vector3.ZERO,.045,STEEL,B.METAL)
			for i in 20:
				var angle := TAU*i/20.
				var a := Vector3(cos(angle),sin(angle),0.)*.207
				var b := Vector3(cos(angle+TAU/20.),sin(angle+TAU/20.),0.)*.207
				wheel.rod(a,b,.025,RUBBER,B.METAL,6)
				if i in [1,9,15]:
					wheel.rod(Vector3.ZERO,a,.021,STEEL,B.METAL,6)
			wheel.finish(mount,stage.paint)
			_grips.assign([mount,mount])
			_local.assign([Vector3(-.198,.058,0.),Vector3(.198,.058,0.)])
		_:
			# The coxswain and oars already have their own IK in Stage.
			return
	for suffix: String in ["L","R"]:
		_arms.append(actor.find_child("Shoulder"+suffix+"_hero", true, false))
		_elbows.append(actor.find_child("Elbow"+suffix+"_hero", true, false))


func _hero(base: Node3D, yaw: float) -> Actor:
	var hero := Actor.new()
	base.add_child(hero)
	hero.setup("hero")
	hero.set_person_solid(false)
	hero.rotation.y = yaw
	hero.pose(.0, false, .0)
	return hero


func reset() -> void:
	_lean = 0.
	_turn = 0.
	_push = 0.
	_done = false


func update(dt: float, _clock: float, axis: float, done: float, reduced: bool) -> void:
	var run := stage.run
	var follow := 1.-exp(-dt*13.)
	_lean = lerpf(_lean, axis, follow)
	_turn = lerpf(_turn, clampf(run.speed*.088+_lean*.52, -1., 1.), follow)
	_push = lerpf(_push,1. if run.brake or run.stage=="down" else 0.,follow)
	if not _done and done > .0:
		_done = true
		for person in stage.actors:
			person.gesture("wave" if run.result == 0 else "receive")
	if not actor:
		return
	match run.mode:
		Assignment.TRAY:
			actor.pose(minf(absf(run.speed)*.47,2.85), false, dt)
			actor.rotation.y = PI - (.0 if reduced else .12*_turn)
			actor.position.y = -.10 * run.bump
		Assignment.MAGNET:
			actor.pose(.0,false,dt)
			joystick.rotation.z = -.55*_lean
			button.position.y = 1.-.065*_push
		Assignment.ROAD:
			mount.rotation.z = -.61*_turn
	for i in _grips.size():
		_reach(i,_grips[i].to_global(_local[i]))


func _reach(index: int, handle: Vector3) -> void:
	reach(actor, index, _arms[index], _elbows[index], handle)


static func reach(figure: Node3D, index: int, shoulder: Node3D, elbow: Node3D, handle: Vector3) -> void:
	if not shoulder or not elbow:
		return
	# Solve in the chest's local frame. Characters have different height and
	# build. Repeatedly rotating a world basis under a stretched parent can
	# introduce shear, which then compounds as scale on each animation frame.
	var chest := shoulder.get_parent_node_3d()
	var side := 1. if index else -1.
	var palm := Vector3(.011*side,-.284,-.035)
	var upper := chest.to_local(elbow.global_position) - shoulder.position
	var forearm := chest.global_basis.inverse() * elbow.global_basis * palm
	var gap := chest.to_local(handle) - shoulder.position
	if gap.length_squared() <= .0001 or upper.length_squared() <= .0001:
		return
	var direction := gap.normalized()
	var length := clampf(gap.length(),.05,upper.length()+forearm.length()-.001)
	var along := (upper.length_squared()-forearm.length_squared()+length*length)*.5 / length
	var pole := chest.global_basis.inverse() * figure.global_basis * Vector3(side*.45,-1.,.45)
	var bend := pole.slide(direction).normalized()
	if bend.is_zero_approx():
		bend = Vector3.RIGHT.slide(direction).normalized()
	var goal := direction*along + sqrt(maxf(.0, upper.length_squared()-along*along))*bend
	_rotate(shoulder,upper,goal)
	var lower := elbow.basis * palm
	var target := elbow.get_parent_node_3d().to_local(handle) - elbow.position
	_rotate(elbow,lower,target)


static func _rotate(joint: Node3D, start: Vector3, finish: Vector3) -> void:
	if start.length_squared() < .0001 or finish.length_squared() < .0001:
		return
	var change := Quaternion(start.normalized(),finish.normalized())
	joint.quaternion = (change * joint.quaternion).normalized()
