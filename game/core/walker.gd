extends CharacterBody3D

const WALK_SPEED := 3.75
const RUN_SPEED := 6.25
const ROTATION_SPEED := 2.15

var visual: Node3D
var heading := 0.0
var pitch := -0.20
var seated := false


func _ready() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.69
	capsule.radius = 0.30
	var collider := CollisionShape3D.new()
	collider.shape = capsule
	collider.position.y = capsule.height * 0.5
	add_child(collider)
	floor_snap_length = 0.28
	floor_max_angle = deg_to_rad(48.0)
	collision_layer = 2
	collision_mask = 1


func walk(delta: float) -> void:
	heading += (Input.get_action_strength("look_left") - Input.get_action_strength("look_right")) * ROTATION_SPEED * delta
	var direction := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var travel := Vector3(direction.x, 0, direction.y).rotated(Vector3.UP, heading)
	var pace := RUN_SPEED if Input.is_action_pressed("run") else WALK_SPEED
	var goal := travel * pace
	var acceleration := 28.0 * delta
	velocity.x = move_toward(velocity.x, goal.x, acceleration)
	velocity.z = move_toward(velocity.z, goal.z, acceleration)
	if not is_on_floor():
		velocity.y -= 16.0 * delta
	else:
		velocity.y = -0.1
	move_and_slide()
	if travel.length_squared() > 0.01:
		var angle := atan2(-travel.x, -travel.z)
		visual.rotation.y = lerp_angle(visual.rotation.y, angle, minf(1.0, delta * 16.0))
	visual.call("pose", Vector2(velocity.x, velocity.z).length(), seated, delta)


func aim(delta: Vector2) -> void:
	heading -= delta.x * 0.003
	pitch = clampf(pitch - delta.y * 0.0025, -0.67, 0.20)


func stop() -> void:
	velocity = Vector3.ZERO
