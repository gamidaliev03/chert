extends CharacterBody3D

const Friends:=preload("res://vehicles/friends/catalog.gd")
const SEDAN := preload("res://vehicles/sedan.glb")
const START := Vector3(8, 0, 13)
const STEP := 1.0 / 60.0
const MAX_FRAME := 0.10
const WORLD_MASK := 1
const VEHICLE_LAYER := 4
const OBSTACLES := WORLD_MASK | VEHICLE_LAYER
const PROFILES := {
	"sedan": {
		"forward": 17.0, "reverse": 5.6, "accel": 5.7, "brake": 10.6, "coast": 2.5,
		"wheelbase": 2.287, "track": 1.62, "wheel_radius": 0.289, "steer": 0.58,
		"hull": Vector3(1.62, 1.03, 3.66), "hull_center": Vector3(0, 0.793, 0),
		"bumper_clearance": 0.17,
		"step": 0.23, "spring": 80.0, "damping": 13.0, "roll": 0.15,
	},
	"ambulance": {
		"forward": 14.5, "reverse": 4.6, "accel": 4.2, "brake": 8.9, "coast": 2.2,
		"wheelbase": 2.87, "track": 1.83, "wheel_radius": 0.326, "steer": 0.52,
		"hull": Vector3(1.99, 1.61, 4.69), "hull_center": Vector3(0, 1.10, 0),
		"bumper_clearance": 0.23,
		"step": 0.28, "spring": 63.0, "damping": 11.0, "roll": 0.19,
	},
}

var friend_id:=""
var charm:Node3D
var merging:=false
var rush_time:=.0
var rush_power:=.0
var speed := 0.0
var collision_speed := 0.0
var street_hits:Dictionary={}
var hit_side:=Vector3.ZERO
var hit_normal:=Vector3.UP
var traffic_stun:=.0
var service_brake:=false
var impact_driver := ""
var braking := false
var wetness := 0.0
var profile := "sedan"
var grounded_wheels := 0

var _spec: Dictionary = PROFILES.sedan
var wear := 0
var improved_brakes := false
var _scuffs: MeshInstance3D
var _model: Node3D
var _hull: CollisionShape3D
var _stop_lamps: Node3D
var _wheels: Array[Node3D] = []
var _wheel_mesh_positions: Array[Vector3] = []
var _wheel_offsets: Array[Vector3] = []
var _wheel_spin := 0.0
var _steering := 0.0
var _vertical_speed := 0.0
var _travel_direction := Vector3.FORWARD
var _last_position := START
var _safe_position := START
var _safe_yaw := PI
var handbrake := false
var _gear_wait := 0.0
var _body_load := 0.0
var impact_point := Vector3.ZERO
var _accumulator := 0.0


func _ready() -> void:
	position = START
	collision_layer = VEHICLE_LAYER
	collision_mask = OBSTACLES
	_hull = CollisionShape3D.new()
	add_child(_hull)
	var scene:PackedScene=preload("res://vehicles/ambulance.glb") if profile=="ambulance" else SEDAN
	if Friends.DRIVERS.has(friend_id):
		scene=Friends.DRIVERS[friend_id][5]
	_model=scene.instantiate() as Node3D
	_model.name = "Coachwork"
	add_child(_model)
	if Friends.DRIVERS.has(friend_id):
		Friends.dress(self)
	_make_stop_lamps()
	_make_scuffs()
	for id in ["Wheel_LF", "Wheel_RF", "Wheel_LR", "Wheel_RR"]:
		var wheel := _model.find_child(id, true, false) as Node3D
		_wheels.append(wheel)
		_wheel_mesh_positions.append(wheel.position if wheel != null else Vector3.ZERO)
	set_profile(profile)
	face_destination()


func drive(delta: float) -> void:
	handbrake = InputMap.has_action("jump") and Input.is_action_pressed("jump")
	var throttle:=Input.get_axis("move_back", "move_forward")
	var steering:=Input.get_axis("move_left", "move_right")
	if merging:
		if absf(steering)>.05 or throttle<-.01 or handbrake:
			merging=false
		elif is_inside_tree():
			steering=_pull_out()
	traffic_stun=maxf(.0,traffic_stun-delta)
	if service_brake or traffic_stun>.0:
		throttle=.0
		handbrake=true
	step_controls(delta, throttle, steering)


func _pull_out() -> float:
	# One initial steering curve out of a parking bay. Steering by hand,
	# going backwards or touching the brake immediately gives up the wheel.
	# No change in speed, position or traction. All traffic remains solid.
	if not Friends.DRIVERS.has(friend_id):
		merging=false
		return .0
	var south:=friend_id in ["plum","touring","delivery"]
	var lane:=7.10 if south else 11.68
	var along:=1. if south else -1.
	var start:Vector3=Friends.DRIVERS[friend_id][3]
	var dist:float=position.distance_to(start)
	if dist>39. or collision_speed>1. or (absf(position.x-lane)<.31 and absf(global_basis.z.x)<.018 and dist>6.):
		merging=false
		return .0
	var lead:=clampf(4.6+speed*.126,4.65,7.)
	var dest:=Vector3(lane,position.y,position.z+along*lead)
	if friend_id=="delivery" and dist<4.7:
		return .0
	if friend_id=="taxi":
		dest.z=minf(53.76,dest.z)
	if friend_id=="mint" and dist<4.:
		dest.x=10.13
	var direction:=to_local(dest)
	var gain:=atan(2.*float(_spec.wheelbase)*direction.x/maxf(direction.length_squared(),1.))
	var limit:=float(_spec.steer)*lerpf(1.,.42,clampf(absf(speed)/float(_spec.forward),.0,1.))
	return clampf(gain/limit,-1.,1.)


func drive_region(delta: float) -> void:
	drive(delta)


func step_controls(delta: float, throttle: float, steering: float) -> void:
	if not is_inside_tree() or not is_finite(delta) or delta <= 0.0:
		return
	if global_position.distance_squared_to(_last_position) > 1.0:
		reset_motion()
	collision_speed = 0.0
	impact_driver = ""
	street_hits.clear()
	_accumulator += minf(delta, MAX_FRAME)
	while _accumulator + 0.000001 >= STEP:
		_accumulator = maxf(0.0, _accumulator - STEP)
		_tick(clampf(throttle, -1.0, 1.0), clampf(steering, -1.0, 1.0))
	_last_position = global_position


func set_wetness(amount: float) -> void:
	if is_finite(amount):
		wetness = clampf(amount, 0.0, 1.0)


func set_profile(id: String) -> bool:
	if not PROFILES.has(id):
		return false
	profile = id
	_spec = PROFILES[id]
	if Friends.DRIVERS.has(friend_id):
		Friends.tune(self)
	var half_track := float(_spec.track) * 0.5
	var half_base := float(_spec.wheelbase) * 0.5
	if is_instance_valid(_hull):
		# The axles bound the flat underbody. The overhangs rise to the bumpers
		# so the nose clears an uphill road beyond the front axle.
		var half_hull: Vector3 = _spec.hull * 0.5
		var bumper_y := -half_hull.y + float(_spec.bumper_clearance)
		var points := PackedVector3Array()
		for side in [-1.0, 1.0]:
			for end in [-1.0, 1.0]:
				points.append(Vector3(half_track * side, -half_hull.y, half_base * end))
				points.append(Vector3(half_hull.x * side, bumper_y, half_hull.z * end))
				points.append(Vector3(half_hull.x * side, half_hull.y, half_hull.z * end))
		var bounds := ConvexPolygonShape3D.new()
		bounds.points = points
		_hull.shape = bounds
		_hull.transform = Transform3D(Basis.IDENTITY,_spec.hull_center)
	_wheel_offsets = [
		Vector3(-half_track, 0, -half_base), Vector3(half_track, 0, -half_base),
		Vector3(-half_track, 0, half_base), Vector3(half_track, 0, half_base),
	]
	speed = clampf(speed, -float(_spec.reverse), float(_spec.forward))
	return true


func reset_motion() -> void:
	street_hits.clear()
	traffic_stun=.0
	service_brake=false
	merging=false
	rush_time=.0
	rush_power=.0
	if charm:
		charm.rotation=Vector3.ZERO
	if is_instance_valid(_hull):
		_hull.transform=Transform3D(Basis.IDENTITY,_spec.hull_center)
	if is_instance_valid(_model):
		_model.rotation=Vector3.ZERO
	speed = 0.0
	velocity = Vector3.ZERO
	_vertical_speed = 0.0
	_steering = 0.0
	_gear_wait = 0.0
	handbrake = false
	_body_load = 0
	braking = false
	if is_instance_valid(_stop_lamps):
		_stop_lamps.hide()
	collision_speed = 0.0
	impact_driver = ""
	_accumulator = 0.0
	_travel_direction = -global_basis.z.normalized()
	_last_position = global_position
	_safe_position = global_position
	_safe_yaw = rotation.y


func face_destination() -> void:
	rotation.y = PI if position.z <= 100.0 else 0.0
	reset_motion()


func save_state() -> Dictionary:
	return {
		"position": _packed(position), "yaw": rotation.y, "speed": speed, "vertical_speed": _vertical_speed,
		"steering": _steering, "wheel_spin": _wheel_spin, "wetness": wetness, "profile": profile,
		"body_load": _body_load, "gear_wait": _gear_wait, "braking": braking, "accumulator": _accumulator,
		"travel": _packed(_travel_direction), "safe_position": _packed(_safe_position), "safe_yaw": _safe_yaw,
		"body_tilt": _packed(_model.rotation) if is_instance_valid(_model) else [0.0, 0.0, 0.0],
	}


func restore_state(snapshot: Dictionary) -> void:
	if snapshot.is_empty():
		return
	set_profile(str(snapshot.get("profile", "sedan")))
	position = _unpack(snapshot.get("position"), position)
	rotation.y = _finite(snapshot.get("yaw"), rotation.y)
	reset_motion()
	speed = clampf(_finite(snapshot.get("speed"), 0.0), -float(_spec.reverse), float(_spec.forward))
	_vertical_speed = clampf(_finite(snapshot.get("vertical_speed"), 0.0), -25.0, 12.0)
	_steering = clampf(_finite(snapshot.get("steering"), 0.0), -float(_spec.steer), float(_spec.steer))
	_gear_wait = clampf(_finite(snapshot.get("gear_wait"), 0.0), 0.0, 0.18)
	_accumulator = clampf(_finite(snapshot.get("accumulator"), 0.0), 0.0, STEP)
	_wheel_spin = fposmod(_finite(snapshot.get("wheel_spin"), 0.0), TAU)
	set_wetness(_finite(snapshot.get("wetness"), 0.0))
	_body_load = clampf(_finite(snapshot.get("body_load"),0.0),-1,1)
	braking = bool(snapshot.get("braking", false))
	if is_instance_valid(_stop_lamps):
		_stop_lamps.visible = braking
	var travel := _unpack(snapshot.get("travel"), _travel_direction)
	travel.y = 0.0
	if travel.length_squared() > 0.01:
		_travel_direction = travel.normalized()
	_safe_position = _unpack(snapshot.get("safe_position"), global_position)
	_safe_yaw = _finite(snapshot.get("safe_yaw"), rotation.y)
	if is_instance_valid(_model):
		_model.rotation = _unpack(snapshot.get("body_tilt"), Vector3.ZERO)


func passenger_seat() -> Transform3D:
	var offset := Vector3(.43, .18, -.23) if profile == "sedan" else Vector3(.49, .48, -.93)
	return global_transform * Transform3D(Basis.IDENTITY, offset)


func safe_exit_point(passenger := false, occupied := Vector3.INF) -> Vector3:
	if not is_inside_tree():
		return Vector3.INF
	var space := get_world_3d().direct_space_state
	var clearance := CapsuleShape3D.new()
	clearance.radius = 0.30
	clearance.height = 1.69
	var right := global_basis.x.normalized()
	var side_distance := (_spec.hull as Vector3).x * 0.5 + clearance.radius + 0.24
	var sides := [1.0, -1.0] if passenger else [-1.0, 1.0]
	for side in sides:
		for near_door in [0.16, -0.43, 0.65]:
			var next: Vector3 = global_position + right * side_distance * float(side) + global_basis.z * float(near_door)
			var ray := PhysicsRayQueryParameters3D.create(next + Vector3.UP * 1.1, next - Vector3.UP * 1.3, WORLD_MASK)
			var floor := space.intersect_ray(ray)
			if floor.is_empty() or floor.normal.y < 0.61:
				continue
			var exit: Vector3 = floor.position + Vector3.UP * 0.055
			if occupied.is_finite() and exit.distance_squared_to(occupied) < .49:
				continue
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = clearance
			query.transform = Transform3D(Basis.IDENTITY, exit + Vector3.UP * clearance.height * 0.5)
			query.collision_mask = OBSTACLES | 8
			if space.intersect_shape(query, 1).is_empty():
				return exit
	return Vector3.INF


func _tick(throttle: float, steering: float) -> void:
	var grip := lerpf(1.0, 0.61, wetness)
	var previous_speed := speed
	if handbrake:
		braking = true
		speed = move_toward(speed,0.0, STEP*float(_spec.brake)*grip*1.42)
		_gear_wait = .13
	else:
		_update_power(throttle, grip)
	_body_load = lerpf(_body_load,clampf((speed-previous_speed)/(STEP*12),-1,1),.23)
	if rush_time>.0:
		rush_time=maxf(.0,rush_time-STEP)
		if handbrake or braking:
			rush_time=.0
		elif throttle>.0 and speed>1.1:
			speed=move_toward(speed,float(_spec.forward)+rush_power,STEP*17.)
	if charm:
		charm.rotation.x=lerp_angle(charm.rotation.x,_body_load*.56,STEP*9.)
		charm.rotation.z=lerp_angle(charm.rotation.z,_steering*1.38,STEP*7.8)
	var steer_limit := float(_spec.steer) * lerpf(1.0, 0.42, clampf(absf(speed) / float(_spec.forward), 0.0, 1.0))
	_steering = move_toward(_steering, steering * steer_limit, 2.0 * STEP)
	var turning := -tan(_steering) * speed * grip / float(_spec.wheelbase)
	if handbrake:
		turning *= 1.32
	var new_yaw := rotation.y + turning * STEP
	if absf(turning) < 0.0001 or _yaw_clear(new_yaw):
		rotation.y = new_yaw
	else:
		collision_speed = maxf(collision_speed, absf(speed) * 0.35)
		speed *= 0.82
		turning = 0.0
	var forward := -global_basis.z.normalized()
	var tracking := 1.0 - exp(-lerpf(22.0, 5.4, wetness) * STEP)
	if handbrake:
		tracking *= .29
	_travel_direction = forward if absf(speed) < 0.08 else _travel_direction.lerp(forward, tracking).normalized()
	var horizontal := _travel_direction * speed * STEP
	var initial := global_position
	var support := _contacts(initial + horizontal, global_basis)
	grounded_wheels = support.count
	# Separate grade from spring travel. The chassis follows the terrain plane
	# and the suspension handles the residual heave. This keeps a long van
	# from hanging on its rear axle on a compound downhill grade.
	var grade:=.0
	if grounded_wheels >= 2:
		var n:Vector3=support.up
		var local_motion:=global_basis.inverse()*horizontal
		grade=-n.dot(local_motion)/n.y
		set_road_plane(n)
		var deflection: float = support.height - initial.y - grade
		_vertical_speed += deflection * float(_spec.spring) * STEP
		_vertical_speed *= exp(-float(_spec.damping) * STEP)
	else:
		_vertical_speed = maxf(-25.0, _vertical_speed - 16.0 * STEP)
	var motion := horizontal + Vector3.UP * (_vertical_speed * STEP + grade)
	var collision := move_and_collide(motion, false, 0.012)
	if collision != null:
		_respond(collision, horizontal)
	var moved := global_position - initial
	velocity = moved / STEP
	if horizontal.length_squared() > 0.000004:
		var actual_speed := absf(velocity.dot(_travel_direction))
		if actual_speed < absf(speed) * 0.72:
			speed = signf(speed) * actual_speed
	_wheel_spin = fposmod(_wheel_spin - moved.dot(forward) / float(_spec.wheel_radius), TAU)
	_animate(support, turning)
	if grounded_wheels == 4 and collision == null:
		_safe_position = global_position
		_safe_yaw = rotation.y
	elif global_position.y < _safe_position.y - 17.0:
		global_position = _safe_position
		rotation.y = _safe_yaw
		reset_motion()


func _update_power(throttle: float, grip: float) -> void:
	braking = absf(speed) > 0.08 and throttle * speed < 0.0
	_gear_wait = maxf(0.0, _gear_wait - STEP)
	if braking:
		speed = move_toward(speed, 0.0, float(_spec.brake) * (1.25 if improved_brakes else 1.0) * grip * absf(throttle) * STEP)
		if absf(speed) < 0.08:
			speed = 0.0
			_gear_wait = 0.12
	elif absf(throttle) > 0.01 and _gear_wait <= 0.0:
		var limit := float(_spec.forward) if throttle > 0.0 else float(_spec.reverse)
		speed = move_toward(speed, throttle * limit, float(_spec.accel) * (1.0-wear*.004) * grip * absf(throttle) * STEP)
	else:
		speed = move_toward(speed, 0.0, float(_spec.coast) * STEP)


func set_road_plane(up:Vector3,update_visual:=false) -> void:
	var plane:=Basis(Quaternion(Vector3.UP,up.normalized()))
	_hull.transform=Transform3D(plane,plane*(_spec.hull_center as Vector3))
	if update_visual:
		_model.basis=plane


func _yaw_clear(yaw: float) -> bool:
	var aligned := Basis(Vector3.UP, yaw)
	var check := PhysicsShapeQueryParameters3D.new()
	check.shape = _hull.shape
	check.transform = Transform3D(aligned*_hull.basis, global_position + aligned * _hull.position)
	check.collision_mask = collision_mask
	check.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(check, 1).is_empty()


func _contacts(at: Vector3, basis_yaw: Basis) -> Dictionary:
	var heights: Array[float] = []
	var ground_hits := 0
	var sum := 0.0
	var space := get_world_3d().direct_space_state
	# One central ray predicts where sloping ground should meet each wheel.
	# The extra reach is allowed on a gradient only, never for a vertical step.
	var central:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.57,at-Vector3.UP*.81,WORLD_MASK)
	var center:=space.intersect_ray(central)
	var normal:=Vector3.UP
	if not center.is_empty() and center.normal.y>.74:
		normal=center.normal
	for offset in _wheel_offsets:
		var axle:=basis_yaw*offset
		var slope:=-normal.dot(axle)/normal.y
		var wheel:=at+axle+Vector3.UP*slope
		var probe:=PhysicsRayQueryParameters3D.create(
			wheel+Vector3.UP*(float(_spec.step)+.025),wheel-Vector3.UP*.74,WORLD_MASK)
		probe.exclude = [get_rid()]
		var ground := space.intersect_ray(probe)
		if ground.is_empty() or ground.normal.y < 0.61:
			heights.append(INF)
		else:
			var height: float = ground.position.y
			heights.append(height)
			sum += height
			ground_hits += 1
	var average := sum / ground_hits if ground_hits > 0 else at.y
	var up:=basis_yaw.inverse()*normal
	if ground_hits==4:
		up=Vector3((heights[0]+heights[2]-heights[1]-heights[3])*.5/float(_spec.track),
			1.,(heights[0]+heights[1]-heights[2]-heights[3])*.5/float(_spec.wheelbase)).normalized()
	return {"count":ground_hits,"height":average,"corners":heights,"up":up}


func _respond(collision: KinematicCollision3D, horizontal: Vector3) -> void:
	var normal := collision.get_normal()
	if normal.y > 0.57:
		_vertical_speed = maxf(_vertical_speed, 0.0)
		if collision.get_remainder().length_squared() > 0.000001:
			move_and_collide(collision.get_remainder().slide(normal), false, 0.012)
		return
	var approach := maxf(0.0, -horizontal.normalized().dot(normal))
	var strength := absf(speed) * approach
	var touched:=collision.get_collider() as CollisionObject3D
	if is_instance_valid(touched) and touched.collision_layer & 8:
		var who:=str(touched.get_meta("resident_id",""))
		var previous:Dictionary=street_hits.get(who,{})
		if not who.is_empty() and (previous.is_empty() or float(previous.speed)<strength):
			street_hits[who]={"point":collision.get_position(),"person":touched,"speed":strength,
				"velocity":horizontal.normalized()*speed*signf(speed),"normal":normal}
		# A glancing contact loses the inward component; a hard contact
		# compresses the front springs and interrupts throttle briefly.
		if strength>=2.35:
			traffic_stun=.22
			_body_load=-1.
			rush_time=.0
			merging=false
		speed*=maxf(.0,1.-approach*1.36)
		if approach<.68:
			var tangent:=collision.get_remainder().slide(normal)
			tangent.y=.0
			if tangent.length_squared()>.000001:
				move_and_collide(tangent,false,.012)
		return
	if strength >= collision_speed:
		impact_point = collision.get_position()
		hit_side=to_local(impact_point)
		hit_normal=global_basis.inverse()*normal
		var struck := collision.get_collider()
		impact_driver = str(struck.get_meta("driver_id", "")) if is_instance_valid(struck) else ""
	collision_speed = maxf(collision_speed, strength)
	speed *= 1.0 - clampf(approach * 1.55, 0.35, 1.0)
	if approach < 0.65:
		var slide := collision.get_remainder().slide(normal)
		slide.y = 0.0
		if slide.length_squared() > 0.000001:
			move_and_collide(slide, false, 0.012)


func _animate(support: Dictionary, turning: float) -> void:
	var corners: Array = support.corners
	var height: float = support.height
	var front := (_height(corners[0], height) + _height(corners[1], height)) * 0.5
	var rear := (_height(corners[2], height) + _height(corners[3], height)) * 0.5
	var left := (_height(corners[0], height) + _height(corners[2], height)) * 0.5
	var right := (_height(corners[1], height) + _height(corners[3], height)) * 0.5
	var pitch := clampf(atan2(front - rear, float(_spec.wheelbase)), -0.38, 0.38)
	pitch += .048 * _body_load
	var bank := clampf(turning * absf(speed) * 0.023, -float(_spec.roll), float(_spec.roll))
	var roll := clampf(atan2(right - left, float(_spec.track)) + bank, -0.42, 0.42)
	_model.rotation.x = lerp_angle(_model.rotation.x, pitch, 0.17)
	_model.rotation.z = lerp_angle(_model.rotation.z, roll, 0.17)
	_stop_lamps.visible = braking
	for index in range(_wheels.size()):
		var wheel := _wheels[index]
		if wheel == null:
			continue
		var rest := _wheel_mesh_positions[index]
		var inclined:=(_model.basis*_wheel_offsets[index]).y
		var suspension:=_height(corners[index],height)-global_position.y-inclined
		wheel.position.y=rest.y+clampf(suspension,-.16,.16)
		var steer := -_steering if index < 2 else 0.0
		wheel.basis = Basis(Vector3.UP, steer) * Basis(Vector3.RIGHT, _wheel_spin)


func set_condition(damage: int, better_brakes: bool) -> void:
	wear = clampi(damage,0,100)
	improved_brakes = better_brakes
	if is_instance_valid(_scuffs):
		_scuffs.visible = wear >= 8
		_scuffs.scale.x = clampf(float(wear)/38,.45,1.4)


func paint_private() -> void:
	for mesh: MeshInstance3D in _model.find_children("*","MeshInstance3D",true,false):
		for i in mesh.get_surface_override_material_count():
			var old := mesh.get_active_material(i) as StandardMaterial3D
			if old != null and old.resource_name in ["Эмаль","Фаски эмали","Капот","Матовая крыша"]:
				var paint := old.duplicate() as StandardMaterial3D
				paint.albedo_color = Color("#497197")
				mesh.set_surface_override_material(i,paint)


func _make_scuffs() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#5b4c40")
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.set_material(mat)
	var rear := 2.382 if profile == "ambulance" else 1.898
	for i in 4:
		var left := Vector3(-.42+i*.12,.51+i*.015,rear)
		for at in [left,left+Vector3(.20,.023,0),left+Vector3(.31,.078,0)]:
			surface.set_normal(Vector3.BACK)
			surface.add_vertex(at)
	_scuffs = MeshInstance3D.new()
	_scuffs.mesh = surface.commit()
	_model.add_child(_scuffs)
	_scuffs.hide()


func _make_stop_lamps() -> void:
	_stop_lamps = Node3D.new()
	_stop_lamps.name = "StopLamps"
	_model.add_child(_stop_lamps)
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.256, 0.083)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#d44b33")
	material.emission_enabled = true
	material.emission = Color("#de4028")
	material.emission_energy_multiplier = 1.48
	for side in [-1.0, 1.0]:
		var lamp := MeshInstance3D.new()
		lamp.mesh = mesh
		lamp.material_override = material
		lamp.position = Vector3(side*.77,.91,2.325) if profile=="ambulance" else Vector3(side*.546,.655,1.864)
		_stop_lamps.add_child(lamp)
	_stop_lamps.hide()


func _height(value: float, fallback: float) -> float:
	return value if is_finite(value) else fallback


func _finite(value: Variant, fallback: float) -> float:
	if value is int or value is float:
		return float(value) if is_finite(float(value)) else fallback
	return fallback


func _packed(vector: Vector3) -> Array:
	return [vector.x, vector.y, vector.z]


func _unpack(data: Variant, fallback: Vector3) -> Vector3:
	if data is Array and data.size() == 3:
		return Vector3(_finite(data[0], fallback.x), _finite(data[1], fallback.y), _finite(data[2], fallback.z))
	return fallback
