extends RefCounted

## Local pursuit in the same metres and physics space as Walker. The guide
## points are the last strides the pursuer could see or hear, not waypoints
## authored into the streets. Sweeps and foot contacts still decide motion.
const SOLID := 1 | 4
var actor
var hero
var travelled := .0
var sight := true
var fatigue := .0
var lost := .0
var reach := .0
var pace := .0
var _trail: Array[Vector3] = []
var _last := Vector3.ZERO
var _gaze := Vector3.ZERO
var _way := Vector3.ZERO
var _refresh := .0
var _side := 1.
var _along := Vector3.ZERO
var _corner := .0
var _velocity := Vector3.ZERO
var _effort := .0
var _top := 5.6
var _catch := false
var _time := .0
var _solid: PhysicsDirectSpaceState3D


func setup(body, walker, taxi: bool, repeat: bool) -> void:
	actor = body
	hero = walker
	actor.set_person_solid(true)
	actor.get_node("PersonCapsule").position.y = .80
	actor.floor_constant_speed = true
	actor.floor_stop_on_slope = true
	actor.floor_max_angle = deg_to_rad(48.)
	actor.floor_snap_length = .305
	actor.safe_margin = .003
	actor.velocity = Vector3.ZERO
	_solid = actor.get_world_3d().direct_space_state
	_last = hero.global_position
	_way = _last
	_gaze = _last + Vector3.UP * 1.37
	_top = (5.82 if taxi else 5.54) + (.24 if repeat else .0)
	_side = -1. if actor.global_position.x < hero.global_position.x else 1.


func _clear(a: Vector3, b: Vector3) -> bool:
	if a.distance_squared_to(b) < .003:
		return true
	var ray := PhysicsRayQueryParameters3D.create(a, b, SOLID)
	ray.hit_from_inside = true
	return _solid.intersect_ray(ray).is_empty()


func _open(start: Vector3, target: Vector3) -> bool:
	var line := target - start
	line.y = .0
	var side := Vector3(line.z, 0., -line.x).normalized() * .24
	for offset: Vector3 in [Vector3.UP * .69, Vector3.UP * .65 + side, Vector3.UP * .65 - side]:
		if not _clear(start + offset, target + offset):
			return false
	return true


func round_car(cab: Node3D) -> void:
	var at: Vector3 = actor.global_position
	var from := cab.to_local(at)
	var exit := cab.to_local(hero.global_position)
	if signf(from.x) == signf(exit.x):
		return
	# Pick a usable end of the parked car. Never go through the body or
	# the now closed door, even when the passenger is standing still.
	var best := -INF
	for end: int in [1, -1]:
		var a := cab.to_global(Vector3(signf(from.x) * 1.48, .0, end * 2.48))
		var b := cab.to_global(Vector3(signf(exit.x) * 1.48, .0, end * 2.48))
		var score := -at.distance_to(a) - b.distance_to(hero.global_position)
		if _open(at, a):
			score += 16.
		if _open(a, b):
			score += 10.
		if _open(b, hero.global_position):
			score += 3.
		if score > best:
			best = score
			_trail.assign([a,b,hero.global_position])


func _guide(at: Vector3, point: Vector3, v: Vector3, gap: float) -> Vector3:
	var path := _last
	if sight:
		# Running toward the next step cuts the inside of a bend. If the
		# prediction crosses a fence or a car, follow the actual footprints.
		var lead := point + v * clampf((gap - .9) * .064, .0, .34) * (1. - fatigue * .44)
		lead.y = point.y
		if _open(at, lead):
			_trail.clear()
			return lead
		if _open(at, point):
			_trail.clear()
			return point
	for i in range(_trail.size() - 1, -1, -1):
		if at.distance_squared_to(_trail[i]) < .21:
			_trail = _trail.slice(i + 1)
			break
		if _open(at, _trail[i]):
			_trail = _trail.slice(i)
			break
	if not _trail.is_empty():
		path = _trail.front()
	return path


func _steer(at: Vector3, toward: Vector3) -> Vector3:
	if toward.is_zero_approx():
		return toward
	var head := at + Vector3.UP * .77
	var span := .53 + pace * .107
	var sightline := head + toward * span
	var side := Vector3(-toward.z, .0, toward.x) * .22
	var hit: Dictionary
	for offset: Vector3 in [Vector3.ZERO, side, -side]:
		var ray := PhysicsRayQueryParameters3D.create(head + offset, sightline + offset, SOLID)
		ray.hit_from_inside = true
		hit = _solid.intersect_ray(ray)
		if not hit.is_empty():
			break
	if hit.is_empty():
		if _corner > _time and _along.dot(toward) < .32 and _open(at, at + _along * span):
			return _along
		return toward
	# Stick with one side of a fence until past its end. Turning back
	# toward the last footstep every frame causes shuffling in place.
	var normal: Vector3 = hit.normal
	if absf(normal.y) < .52 and not normal.is_zero_approx():
		var tangent := Vector3(-normal.z, .0, normal.x).normalized()
		var choice := tangent.dot(toward)
		if _corner + .50 > _time and absf(_along.dot(tangent)) > .46:
			choice = _along.dot(tangent)
		elif absf(choice) < .16:
			choice = _side
		if choice < .0:
			tangent = -tangent
		for axis: Vector3 in [tangent, -tangent]:
			if _open(at, at + axis * (span + .13)):
				_along = axis
				_corner = _time + .13
				return axis
	for offset: float in [.52, -.52, .96, -.96, 1.37, -1.37, 1.72, -1.72, 2.04, -2.04]:
		var turn := toward.rotated(Vector3.UP, offset * _side)
		if _open(at, at + turn * (span + .13)):
			if offset < .0:
				_side = -_side
			return turn
	return toward


func _step_up(motion: Vector3) -> void:
	if not actor.is_on_wall() or not actor.is_on_floor() or motion.length_squared() < .00004:
		return
	var top: Transform3D = actor.global_transform
	if actor.test_move(top, Vector3.UP * .24):
		return
	top.origin.y += .24
	var forward := motion.normalized() * maxf(.07, motion.length())
	if actor.test_move(top, forward):
		return
	top.origin += forward
	var hit := KinematicCollision3D.new()
	if not actor.test_move(top, Vector3.DOWN * .26, hit) or hit.get_normal().y < .72:
		return
	var rise := .24 + hit.get_travel().y
	if hit.get_collider() is StaticBody3D and rise > .029:
		actor.position.y += rise + .001


func _travel(dt: float, target: Vector3) -> void:
	var at: Vector3 = actor.global_position
	var old := pace
	_velocity = _velocity.move_toward(target, (24. if _velocity.dot(target) <= .0 else 16.5) * dt)
	actor.velocity.x = _velocity.x
	actor.velocity.z = _velocity.z
	actor.velocity.y = -.11 if actor.is_on_floor() else maxf(-23., actor.velocity.y - 19.2 * dt)
	_step_up(_velocity * dt)
	actor.move_and_slide()
	var motion: Vector3 = actor.global_position - at
	motion.y = .0
	travelled += motion.length()
	pace = minf(_top + .28, motion.length() / dt)
	if pace < _velocity.length() * .21 and actor.is_on_wall():
		_velocity = _velocity.slide(actor.get_wall_normal())
		_velocity.y = .0
		_refresh = .0
	var source: Vector3 = motion if motion.length_squared() > .00007 else (_last - at)
	var yaw: float = actor.rotation.y
	if source.length_squared() > .00001:
		var aim := atan2(-source.x,-source.z)
		actor.rotation.y = rotate_toward(yaw, aim, dt * (8.1 if pace > 1. else 5.55))
	var turn := angle_difference(yaw, actor.rotation.y) / maxf(.001, dt * 6.)
	actor.locomotion(actor.velocity.y, actor.is_on_floor(), clampf(turn, -1., 1.), clampf((pace-old)/(dt*24.), -1.,1.))
	actor.pose(pace, false, dt)


func advance(dt: float, released: bool) -> bool:
	_time += dt
	var point: Vector3 = hero.global_position
	var at: Vector3 = actor.global_position
	var v: Vector3 = hero.velocity
	v.y = .0
	var offset := point - at
	offset.y = .0
	var gap := offset.length()
	var faced: bool = gap < 2.81 or -actor.global_basis.z.dot(offset.normalized()) > -.21
	var shoulder := point + Vector3.UP * (.87 if hero.crouched else 1.33)
	sight = faced and _clear(at + Vector3.UP * 1.45, shoulder)
	lost = .0 if sight else lost + dt
	var heard: bool = gap < 6.4 and not hero.crouched and hero.is_on_floor() and v.length_squared() > 10.
	if sight or heard:
		if _last.distance_squared_to(point) > .51:
			_trail.append(_last)
			if _trail.size() > 18:
				_trail.pop_front()
			_last = point
		if sight:
			_gaze = _gaze.lerp(shoulder + v * .055, 1. - exp(-dt * 14.))
	elif lost > .38:
		var glance := sin(lost * 4.5) * smoothstep(.38, 1.5, lost)
		_gaze = _last + Vector3.UP * 1.36 + actor.global_basis.x * glance
	actor.set_meta("look_at_point", _gaze)
	_refresh -= dt
	if _refresh <= .0:
		_refresh = .083
		_way = _guide(at, point, v, gap)
	var delta := _way - at
	delta.y = .0
	var heading := _steer(at, delta.normalized())
	var turn := clampf(.5 - .5 * _velocity.normalized().dot(heading), .0, 1.)
	_effort = clampf(_effort + dt * (pace * .024 + .26 * turn - .056), .0, 1.)
	fatigue = smoothstep(.24, .92, _effort)
	# Ease off if the runner turns back to face the pursuer. A hand has to
	# reach the person in front of it; a close horizontal projection alone
	# is insufficient on the stairs, across a windscreen or over a fence.
	var approaching := v.dot(offset.normalized()) < -1.1
	var brake := smoothstep(.79, 2.1 if approaching else 1.34, gap)
	var close := sight and gap < 1.08 and absf(point.y - at.y) < .81 and _clear(at + Vector3.UP * .95, point + Vector3.UP * .93)
	var gain := .89 + .17 * smoothstep(1.9, 5.72, gap)
	var speed := _top * gain * (1. - fatigue * .19) * (1. - turn * .27)
	if lost > .9:
		speed *= .96 - .44 * smoothstep(.9, 2.3, lost)
	if delta.length_squared() < .082:
		speed = .0
	if sight:
		speed *= brake
	if not released:
		speed = .0
	var reach_goal := (1. - smoothstep(.96, 1.87, gap)) if sight and released else .0
	reach = move_toward(reach, reach_goal, dt * 6.4)
	if reach > .001:
		actor.set_meta("street_response", {"move":"halt", "time":_time, "weight":reach})
	elif actor.has_meta("street_response"):
		actor.remove_meta("street_response")
	_travel(dt, heading * speed)
	if close and released:
		if _catch:
			return true
		_catch = reach >= .55
	else:
		_catch = false
	return false


func coast(dt: float) -> void:
	_time += dt
	reach = move_toward(reach, .0, dt * 2.6)
	if actor.has_meta("street_response"):
		actor.set_meta("street_response", {"move":"halt","weight":reach,"time":_time})
	_travel(dt, Vector3.ZERO)
