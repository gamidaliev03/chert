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
var coyote := 0.0
var buffer := 0.0
var jumping := false
var mouse_speed := 1.0
var ground_wetness := 0.0
const SLIDE_TIME := .73
const SLIDE_COOLDOWN := 1.14
var slide_remaining := 0.0
var slide_weight := 0.0
var slide_recharge := 0.0
var slide_count := 0
var slide_momentum := Vector3.ZERO
var queued_stand := false
var camera_lower := 0.0
var precise_stop := 1.0
var flow_bonus := .0
var stride_scale := 1.
var carrying_set := false
var lift_skill := 0
var step_rise := 0.0
var input_guide := Vector3.ZERO
var previous_pace := 0.0
var landing := 0.0
const STEP_LIMIT := .245
const MIN_STEP := .026
const JUMP_TIME := .135
const EDGE_TIME := .106


func _ready() -> void:
	capsule.height = 1.69
	capsule.radius = 0.30
	collider.shape = capsule
	collider.position.y = capsule.height * 0.5
	add_child(collider)
	floor_snap_length = 0.31
	floor_constant_speed = true
	floor_stop_on_slope = true
	safe_margin = .003
	floor_max_angle = deg_to_rad(48.0)
	collision_layer = 2
	collision_mask = 1 | 4 | 8


func duck() -> void:
	if carrying_set:
		return
	if slide_remaining>0:
		_end_slide()
		return
	var speed := Vector3(velocity.x,0,velocity.z)
	if not crouched and slide_recharge<=0 and not injured and is_on_floor() and speed.length()>=4.85:
		slide_momentum=speed.normalized()*minf(8.12,speed.length()+1.84)
		slide_remaining=SLIDE_TIME
		slide_recharge=SLIDE_COOLDOWN
		slide_count+=1
		set_crouched(true)
		return
	set_crouched(not crouched)


func _end_slide() -> void:
	slide_remaining=0
	set_crouched(false)
	queued_stand=crouched


func walk(delta: float) -> void:
	slide_recharge=move_toward(slide_recharge,0,delta)
	if queued_stand and slide_remaining<=0.0:
		set_crouched(false)
		queued_stand=crouched
	if slide_remaining>0.0:
		slide_remaining-=delta
		if slide_remaining<=0.0 or Input.is_action_just_pressed("jump") or not is_on_floor() or (is_on_wall() and get_wall_normal().dot(slide_momentum)< -2.5):
			_end_slide()
	slide_weight = move_toward(slide_weight,1.0 if slide_remaining>.105 else .0,delta*(10.0 if slide_remaining>0.0 else 11.8))
	camera_lower = lerpf(camera_lower,(.39 if crouched else .0)+slide_weight*.13,1.0-exp(-delta*12))

	var direction := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var travel := Vector3(direction.x, 0, direction.y).rotated(Vector3.UP, heading)
	if travel.is_zero_approx() and not input_guide.is_zero_approx():
		travel = input_guide.limit_length(1.0)
	var pace := RUN_SPEED*stride_scale+flow_bonus if Input.is_action_pressed("run") else WALK_SPEED
	if crouched:
		pace = CROUCH_SPEED
	var unsteady := smoothstep(.12,.90,intoxication)
	if travel.length_squared() > .001:
		stride_phase = fmod(stride_phase + delta * (4.1 if crouched else 5.3), TAU)
		travel = travel.rotated(Vector3.UP, sin(stride_phase) * unsteady * .14)
	pace *= (1.0 - unsteady * .34) * (.70 if injured else 1.0)
	if carrying_set:
		pace*=.605+.039*lift_skill
		buffer=.0
	var grounded := is_on_floor()
	var planar := Vector3(velocity.x,0.0,velocity.z)
	var braking := travel.is_zero_approx() or planar.dot(travel)<0.0
	var response := (42.0 if braking else (31.0 if pace <= WALK_SPEED else 25.0)) if grounded else (9.0 if braking else 15.0)
	response *= lerpf(1.0,.74,ground_wetness)
	if carrying_set:
		response*=.49+.038*lift_skill
	if slide_remaining>0.0:
		var grip := lerpf(1.0,.72,ground_wetness)
		var decel := (15.3 if braking and not travel.is_zero_approx() else (7.6 if travel.is_zero_approx() else 5.25))*grip
		var speed := move_toward(slide_momentum.length(),.0,delta*decel)
		var steer := slide_momentum.normalized()
		if not travel.is_zero_approx() and travel.dot(steer)>-.4:
			steer=steer.move_toward(travel.normalized(),delta*1.85*grip).normalized()
		slide_momentum=steer*speed
		planar=slide_momentum
		travel=steer
		if speed<1.4:
			_end_slide()
	else:
		planar = planar.move_toward(travel * pace * precise_stop, response * delta)
	precise_stop=1.0
	velocity.x = planar.x
	velocity.z = planar.z
	landing = move_toward(landing, 0, delta*4.0)
	if not carrying_set and not crouched and Input.is_action_just_pressed("jump"):
		buffer = JUMP_TIME
	else:
		buffer = maxf(0.0,buffer-delta)
	if grounded:
		coyote = EDGE_TIME
		jumping = false
	else:
		coyote = maxf(0.0,coyote-delta)
	if buffer>0 and coyote>0 and not jumping and not crouched:
		velocity.y = 5.85 * (1.0 - .20*unsteady)
		buffer = 0.0
		coyote = 0.0
		jumping = true
	elif grounded:
		velocity.y = -.11
		if not planar.is_zero_approx() and is_on_wall():
			_step_up(planar*delta)
	else:
		var pull := 16.7 if velocity.y > 0 else 21.5
		if jumping and velocity.y>1.1 and not Input.is_action_pressed("jump"):
			pull *= 1.65
		velocity.y = maxf(velocity.y-pull*delta,-28.0)
	var vertical := velocity.y
	move_and_slide()
	if not grounded and is_on_floor() and vertical < -1.0:
		landing = clampf(-vertical / 7.0,.0,1.0)
	if is_on_ceiling() and velocity.y>0:
		velocity.y = 0
	# Ease the visible root after a small step. Collision always stays on the tread.
	step_rise = move_toward(step_rise,0.0,2.5*delta)
	visual.position.y = -step_rise
	var turn := 0.0
	if travel.length_squared() > 0.01:
		var angle := atan2(-travel.x,-travel.z)
		var before := visual.rotation.y
		var diff := angle_difference(before,angle)
		var rotation_step := clampf(diff*(1.0-exp(-delta*23.0)),-delta*20.0,delta*20.0)
		visual.rotation.y += rotation_step
		turn = clampf(rotation_step / maxf(.001,6.0*delta),-1,1)
	visual.rotation.z = sin(stride_phase)*unsteady*.09
	var actual := Vector2(get_real_velocity().x,get_real_velocity().z).length()
	var change := clampf((actual-previous_pace)/maxf(.001,delta*30),-1,1)
	previous_pace = actual
	if visual.has_method("slide_pose"):
		visual.call("slide_pose",slide_weight)
	if visual.has_method("locomotion"):
		visual.call("locomotion", velocity.y,is_on_floor(),turn,change)
	visual.call("pose", minf(RUN_SPEED,actual), seated,delta)


func _step_up(motion: Vector3) -> void:
	# First check headroom, then the whole capsule over a curb and finally its landing.
	# Never treat another pedestrian or the side of a vehicle as a stair.
	if get_wall_normal().dot(motion.normalized()) > -.32:
		return
	var lifted := global_transform
	if test_move(lifted, Vector3.UP*STEP_LIMIT):
		return
	lifted.origin.y += STEP_LIMIT
	var above := motion.normalized() * maxf(motion.length(),.058)
	if test_move(lifted,above):
		return
	lifted.origin += above
	var contact := KinematicCollision3D.new()
	if not test_move(lifted,Vector3.DOWN*(STEP_LIMIT+.02),contact):
		return
	if contact.get_normal().y < .70 or not (contact.get_collider() is StaticBody3D):
		return
	var rise := STEP_LIMIT + contact.get_travel().y
	if rise < MIN_STEP or rise > STEP_LIMIT:
		return
	position.y += rise+.001
	step_rise = minf(STEP_LIMIT,step_rise+rise)


func aim(delta: Vector2) -> void:
	heading = wrapf(heading - delta.x * 0.003 * mouse_speed,-PI,PI)
	pitch = clampf(pitch - delta.y * 0.0025 * mouse_speed, -0.82, 0.33)


func set_crouched(enabled: bool) -> void:
	if crouched == enabled:
		return
	if not enabled and is_inside_tree():
		var head := SphereShape3D.new()
		head.radius = capsule.radius*.99
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = head
		query.transform = Transform3D(Basis.IDENTITY, global_position+Vector3.UP*.78)
		query.motion = Vector3.UP*.615
		query.collision_mask = collision_mask
		query.exclude = [get_rid()]
		var clearance := get_world_3d().direct_space_state.cast_motion(query)
		if not clearance.is_empty() and clearance[0] < .999:
			return
	crouched = enabled
	capsule.height = 1.08 if crouched else 1.69
	collider.position.y = capsule.height * 0.5
	if is_instance_valid(visual):
		if visual.has_method("crouch"):
			visual.call("crouch", crouched)


func stop() -> void:
	if slide_remaining>0.0:
		_end_slide()
	slide_weight=0.0
	slide_momentum=Vector3.ZERO
	slide_recharge=0.0
	if is_instance_valid(visual) and visual.has_method("slide_pose"):
		visual.call("slide_pose",.0)
	velocity = Vector3.ZERO
	input_guide = Vector3.ZERO
	coyote = 0
	buffer = 0
	previous_pace = 0
	step_rise = 0
	if is_instance_valid(visual):
		visual.position.y = 0
