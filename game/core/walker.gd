extends CharacterBody3D

const WALK_SPEED := 3.75
const RUN_SPEED := 6.25
const CROUCH_SPEED := 1.70

var visual: Node3D
var heading := 0.0
var pitch := -0.20
var intoxication := 0.0
var injured := false
var stride_phase := 0.0
var seated := false
var crouched := false
var capsule := CapsuleShape3D.new()
var collider := CollisionShape3D.new()


func _ready() -> void:
	capsule.height = 1.69
	capsule.radius = 0.30
	collider.shape = capsule
	collider.position.y = capsule.height * 0.5
	add_child(collider)
	floor_snap_length = 0.28
	floor_max_angle = deg_to_rad(48.0)
	collision_layer = 2
	collision_mask = 1 | 4 | 8


func walk(delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var travel := Vector3(direction.x, 0, direction.y).rotated(Vector3.UP, heading)
	var pace := RUN_SPEED if Input.is_action_pressed("run") else WALK_SPEED
	if crouched:
		pace = CROUCH_SPEED
	var unsteady := smoothstep(.12, .90, intoxication)
	if travel.length_squared() > .001:
		stride_phase = fmod(stride_phase + delta * (4.1 if crouched else 5.3), TAU)
		travel = travel.rotated(Vector3.UP, sin(stride_phase) * unsteady * .14)
	pace *= (1.0 - unsteady * .34) * (.70 if injured else 1.0)
	var goal := travel * pace
	var acceleration := 28.0 * delta
	velocity.x = move_toward(velocity.x, goal.x, acceleration)
	velocity.z = move_toward(velocity.z, goal.z, acceleration)
	if not is_on_floor():
		velocity.y -= 16.0 * delta
	elif not crouched and Input.is_action_just_pressed("jump"):
		velocity.y = 5.08 * (1.0 - .2 * unsteady)
	else:
		velocity.y = -0.1
	move_and_slide()
	if travel.length_squared() > 0.01:
		var angle := atan2(-travel.x, -travel.z)
		visual.rotation.y = lerp_angle(visual.rotation.y, angle, minf(1.0, delta * 16.0))
	visual.rotation.z = sin(stride_phase) * unsteady * .09
	visual.call("pose", Vector2(velocity.x, velocity.z).length(), seated, delta)


func aim(delta: Vector2) -> void:
	heading -= delta.x * 0.003
	pitch = clampf(pitch - delta.y * 0.0025, -0.67, 0.20)


func set_crouched(enabled: bool) -> void:
	if crouched == enabled:
		return
	if not enabled and is_inside_tree():
		var up := PhysicsRayQueryParameters3D.create(position + Vector3.UP * 1.04, position + Vector3.UP * 1.71, 1)
		if not get_world_3d().direct_space_state.intersect_ray(up).is_empty():
			return
	crouched = enabled
	capsule.height = 1.08 if crouched else 1.69
	collider.position.y = capsule.height * 0.5
	if is_instance_valid(visual):
		visual.scale.y = 0.71 if crouched else 1.0


func stop() -> void:
	velocity = Vector3.ZERO
