extends Node3D

const SEDAN := preload("res://vehicles/sedan.glb")
const START := Vector3(8, 0, 13)
const STREET_END := 207.0

var speed := 0.0
var sign_z := 1.0
var wheels: Array[Node3D] = []
var collision_speed := 0.0


func _ready() -> void:
	position = START
	var body := SEDAN.instantiate() as Node3D
	add_child(body)
	for id in ["Wheel_LF", "Wheel_RF", "Wheel_LR", "Wheel_RR"]:
		var wheel := body.find_child(id, true, false) as Node3D
		if wheel != null:
			wheels.append(wheel)
	face_destination()


func drive(delta: float) -> void:
	var throttle := Input.get_axis("move_back", "move_forward")
	var target_speed := throttle * (12.0 if throttle > 0.0 else 7.0)
	speed = move_toward(speed, target_speed, (7.0 if throttle != 0 else 9.5) * delta)
	var steering := Input.get_axis("move_left", "move_right")
	position.x = clampf(position.x - sign_z * steering * delta * minf(absf(speed) * 0.42, 2.5), 6.7, 10.3)
	var next_z := position.z + sign_z * speed * delta
	var before := position.z
	position.z = clampf(next_z, START.z, STREET_END)
	var distance := (position.z - before) * sign_z
	for wheel in wheels:
		wheel.rotate_object_local(Vector3.RIGHT, -distance / 0.28)
	if next_z < START.z or next_z > STREET_END:
		speed = 0.0


func drive_region(delta: float) -> void:
	var throttle := Input.get_axis("move_back", "move_forward")
	var target := throttle * (18.0 if throttle > 0.0 else 7.0)
	speed = move_toward(speed, target, (8.0 if throttle != 0.0 else 10.0) * delta)
	var steering := Input.get_axis("move_right", "move_left")
	rotation.y += steering * clampf(speed / 4.5, -1.0, 1.0) * delta * 1.18
	var motion := -basis.z * (speed * delta)
	var at := position + motion
	var floor_ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.2, at - Vector3.UP * 2.1, 1)
	var ground := get_world_3d().direct_space_state.intersect_ray(floor_ray)
	var nose := position + Vector3.UP * 0.6
	var wall_ray := PhysicsRayQueryParameters3D.create(nose, nose + motion + motion.normalized() * 1.10, 1)
	var wall := get_world_3d().direct_space_state.intersect_ray(wall_ray)
	if ground.is_empty() or not wall.is_empty():
		collision_speed = absf(speed) if not wall.is_empty() else 0.0
		speed = 0.0
		return
	collision_speed = 0.0
	at.y = ground.position.y + 0.012
	position = at
	for wheel in wheels:
		wheel.rotate_object_local(Vector3.RIGHT, -speed * delta / 0.28)


func face_destination() -> void:
	sign_z = -1.0 if position.z > 100.0 else 1.0
	rotation.y = PI if sign_z > 0.0 else 0.0
