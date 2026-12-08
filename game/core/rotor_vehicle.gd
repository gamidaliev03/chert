extends CharacterBody3D

const MODEL := preload("res://vehicles/mayak.glb")
const Atlas := preload("res://world/region_atlas.gd")
const SEA := -.44
const CRUISE := 26.0
const CEILING := 195.0

var speed := 0.0
var climb := 0.0
var _heading_rate := 0.0
var _model: Node3D
var _main_rotor: Node3D
var _tail_rotor: Node3D
var _spin := 0.0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 4
	safe_margin = .025
	var cabin := BoxShape3D.new()
	cabin.size = Vector3(1.66, 2.14, 3.08)
	_attach(cabin, Vector3(0, 1.09, -.08))
	var boom := BoxShape3D.new()
	boom.size = Vector3(.46, .75, 2.52)
	_attach(boom, Vector3(0, 1.45, 2.48))
	var rotor := CylinderShape3D.new()
	rotor.radius = 2.94
	rotor.height = .074
	_attach(rotor, Vector3(0, 2.58, -.08))
	_model = MODEL.instantiate()
	add_child(_model)
	_main_rotor = _model.find_child("MainRotor", true, false)
	_tail_rotor = _model.find_child("TailRotor", true, false)


func _attach(shape: Shape3D, at: Vector3) -> void:
	var holder := CollisionShape3D.new()
	holder.shape = shape
	holder.position = at
	add_child(holder)


func pilot_step(delta: float, demand: Vector3, terrain_height: float) -> void:
	var grounded := on_ground()
	var desired_climb := demand.y * (6.5 if demand.y >= 0.0 else 4.5)
	var height := global_position.y - maxf(terrain_height, SEA)
	if (height > CEILING and desired_climb > 0.0) or (terrain_height < SEA and height < 1.6 and desired_climb < 0.0):
		desired_climb = 0.0
	climb = move_toward(climb, desired_climb, delta * 8.0)
	var lifting := not grounded or climb > .24
	var command_speed := demand.z * (CRUISE if demand.z >= 0.0 else 7.4) if lifting else 0.0
	speed = move_toward(speed, command_speed, delta * (6.0 if not is_zero_approx(demand.z) else 9.4))
	_heading_rate = move_toward(_heading_rate, demand.x * 1.15 if lifting else 0.0, delta * 4.0)
	rotate_y(_heading_rate * delta)
	var forward := -global_basis.z
	var motion := (forward * speed + Vector3.UP * climb) * delta
	var destination := global_position + motion
	if destination.x < Atlas.MINIMUM.x or destination.x > Atlas.MAXIMUM.x:
		motion.x = 0.0
	if destination.z < Atlas.MINIMUM.y or destination.z > Atlas.MAXIMUM.y:
		motion.z = 0.0
	var collision := move_and_collide(motion)
	if collision != null:
		var normal := collision.get_normal()
		if normal.y > .62 and climb < 0.0:
			climb = 0.0
			speed = move_toward(speed, 0.0, delta * 16.0)
		elif normal.y < -.4 and climb > 0.0:
			climb = 0.0
		else:
			speed = 0.0
	var bank := clampf(_heading_rate * absf(speed) * .012, -.28, .28)
	_model.rotation.z = lerpf(_model.rotation.z, bank, 1.0 - exp(-delta * 7.0))
	_model.rotation.x = lerpf(_model.rotation.x, clampf(-speed * .008, -.19, .13), 1.0 - exp(-delta * 7.0))


func animate(delta: float, running: bool) -> void:
	_spin = move_toward(_spin, 31.0 if running else 0.0, delta * (30.0 if running else 16.0))
	if is_instance_valid(_main_rotor):
		_main_rotor.rotate_y(_spin * delta)
	if is_instance_valid(_tail_rotor):
		_tail_rotor.rotate_x(_spin * delta * 1.8)


func on_ground() -> bool:
	var ray := PhysicsRayQueryParameters3D.create(
		global_position + Vector3.UP * .13, global_position + Vector3.DOWN * .19, 1)
	var support := get_world_3d().direct_space_state.intersect_ray(ray)
	return not support.is_empty() and support.normal.y > .67 and support.position.y >= SEA - .01


func stable() -> bool:
	return absf(speed) < 1.05 and absf(climb) < .55 and on_ground()


func safe_exit() -> Vector3:
	var shape := CapsuleShape3D.new()
	shape.radius = .30
	shape.height = 1.69
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = collision_mask
	var space := get_world_3d().direct_space_state
	for side: float in [1.0, -1.0]:
		var at := global_position + global_basis.x * side * 1.64
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * .8, at + Vector3.DOWN * .83, 1)
		var floor := space.intersect_ray(ray)
		if floor.is_empty() or floor.normal.y < .63 or floor.position.y < SEA:
			continue
		var feet: Vector3 = floor.position + Vector3.UP * .04
		query.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * .87)
		if space.intersect_shape(query, 1).is_empty():
			return feet
	return Vector3.INF


func snapshot() -> Dictionary:
	var at := global_position
	return {"at": [at.x, at.y, at.z], "yaw": rotation.y, "speed": speed, "climb": climb}


func restore(record: Dictionary, parking: Vector3) -> void:
	global_position = parking
	var values: Array = record.get("at", [])
	if values.size() == 3:
		var at := Vector3(float(values[0]), float(values[1]), float(values[2]))
		var bounds := Rect2(Atlas.MINIMUM, Atlas.MAXIMUM - Atlas.MINIMUM)
		if at.is_finite() and at.y >= SEA and bounds.grow(.01).has_point(Vector2(at.x, at.z)):
			global_position = at
	rotation.y = float(record.get("yaw", 0.0))
	speed = clampf(float(record.get("speed", 0.0)), -7.4, CRUISE)
	climb = clampf(float(record.get("climb", 0.0)), -4.5, 6.5)
