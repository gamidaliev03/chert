extends RefCounted

# Ownership of the very same visible mesh is borrowed until release.
# Its normal integrator must stay paused between offer() and the callback.
const Motion := preload("res://core/street_motion.gd")
const Reach := preload("res://characters/street_reach.gd")
const MAX_RANGE := 11.5
const FLOOR_RADIUS := .076
const STEP := 1. / 40.
var street
var pending := {}


func _init(source) -> void:
	street = source


func advance(dt: float) -> void:
	if pending.is_empty():
		return
	for id: String in pending.keys():
		pending[id] -= dt
		if pending[id] <= .0:
			pending.erase(id)


func offer(node: Node3D, velocity: Vector3, callback: Callable, gravity: float, busy: Dictionary) -> Dictionary:
	if not is_instance_valid(node) or node.is_queued_for_deletion() or not node.is_inside_tree():
		return {}
	if not callback.is_valid() or not velocity.is_finite() or not is_finite(gravity) or gravity <= .0:
		return {}
	if node.get_meta("purpose", "fruit") != "fruit" or not str(node.get_meta("returned_by", "")).is_empty():
		return {}
	var weight := float(node.get_meta("weight", .22))
	if not is_finite(weight) or weight < 0. or weight > 2.6 or velocity.length_squared() > 18. * 18.:
		return {}
	var start := node.global_position
	if not start.is_finite() or not _here(start):
		return {}
	var best := {}
	var score := INF
	# Prefer a reachable interception. A loose apple on the ground needs
	# a different approach, with two planted feet and time to crouch.
	for id: String in street.actors:
		if busy.get(id, {}).get("priority", 0) >= 4 or pending.has(id):
			continue
		var actor: CharacterBody3D = street.actors[id].actor
		if not is_instance_valid(actor) or not actor.is_visible_in_tree() or actor.is_queued_for_deletion():
			continue
		var offset := start - actor.global_position
		if offset.length_squared() > 5.65 * 5.65 or actor._prop_kind == "parcel" or actor._sheltered:
			continue
		if street.friday.conflict.covers(id):
			continue
		var flat := Vector3(offset.x, .0, offset.z)
		if flat.length_squared() > 1.7 and flat.normalized().dot(-actor.global_basis.z) < -.02:
			continue
		var plan := {}
		if velocity.length_squared() > .45:
			plan = _intercept(actor, start, velocity, gravity)
		if plan.is_empty() and absf(offset.y) < .46 and velocity.length_squared() < 2.65 * 2.65 and absf(velocity.y) < 1.45:
			plan = _pickup(actor, start, velocity, flat)
		if plan.is_empty() or float(plan.rank) >= score:
			continue
		if not _clear(actor, actor.eye_target(), start + Vector3.UP * .036):
			continue
		best = plan
		score = plan.rank
		best.id = id
		best.actor = actor
	if best.is_empty():
		return {}
	best.merge({"node": node, "from": start, "velocity": velocity, "gravity": gravity, "callback": callback,
		"released": false, "caught": false, "time": .0, "phase": "walk" if best.low else "take",
		"heavy": clampf(weight / 1.6, .0, 1.), "aim": start, "contact": Vector3.ZERO, "handed": false})
	node.set_meta("handed", false)
	node.set_meta("returned_by", "")
	return best


func _here(at: Vector3) -> bool:
	var game = street.game
	return (street.friday.room.is_empty() and not game.visit_was_inside and not game.driving
		and is_instance_valid(game.player) and game.player.is_visible_in_tree() and not game.player.seated
		and game.player.global_position.distance_squared_to(at) <= MAX_RANGE * MAX_RANGE)


func _pickup(actor, start: Vector3, velocity: Vector3, flat: Vector3) -> Dictionary:
	if flat.length_squared() > 2.95 * 2.95:
		return {}
	var roll := Vector3(velocity.x, .0, velocity.z) * .13
	var resting := start + roll
	var floor_pos := Motion.floor_at(actor, Vector3(resting.x, actor.global_position.y, resting.z))
	if not floor_pos.is_finite() or absf(floor_pos.y - resting.y) > .32:
		return {}
	resting.y = floor_pos.y + clampf(start.y - floor_pos.y, .055, .115)
	if not _clear(actor, start, resting):
		return {}
	var heading := (flat + roll).normalized()
	if heading.is_zero_approx():
		heading = -actor.global_basis.z
	var requested: Vector3 = resting - heading * .397 - actor.global_position
	var feet := Motion.accessible(actor, requested)
	if not feet.is_finite():
		return {}
	var range_m: float = actor.global_position.distance_to(feet)
	return {"low": true, "rank": .75 + range_m, "feet": feet, "meet": resting, "duration": .48}


func _intercept(actor, start: Vector3, velocity: Vector3, gravity: float) -> Dictionary:
	var shoulder: Vector3 = actor._arms[0].global_position
	var ideal := _body(actor, Vector3(-.19, 1.16, -.416))
	var answer := {}
	var score := INF
	var inverse: Transform3D = actor.global_transform.affine_inverse()
	var previous := start
	for step in range(1, 18):
		var t := STEP * step
		var point := arc(start, velocity, gravity, t)
		if point.y < actor.global_position.y + .48:
			break
		if point.distance_squared_to(shoulder) > .637 * .637:
			continue
		var local := inverse * point
		if local.z > -.075 or local.x > .265:
			continue
		var cost := point.distance_squared_to(ideal) + .1 * t
		if cost < score:
			score = cost
			answer = {"low": false, "rank": score, "feet": actor.global_position, "meet": point, "duration": t}
	if answer.is_empty():
		return {}
	for step in 3:
		var end := arc(start, velocity, gravity, float(answer.duration) * (step + 1.) / 3.)
		if not _clear(actor, previous, end):
			return {}
		previous = end
	return answer


static func _body(actor, offset: Vector3) -> Vector3:
	return actor._hips.get_parent_node_3d().to_global(offset)


static func arc(start: Vector3, velocity: Vector3, gravity: float, t: float) -> Vector3:
	return start + velocity * t - Vector3.UP * (.5 * gravity * t * t)


static func _clear(actor: Node3D, start: Vector3, end: Vector3) -> bool:
	if start.distance_squared_to(end) < .0001:
		return true
	var ray := PhysicsRayQueryParameters3D.create(start, end, 1 | 4)
	ray.hit_from_inside = true
	return actor.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func prepare(state: Dictionary, dt: float) -> bool:
	var plan: Dictionary = state.delivery
	var actor: CharacterBody3D = state.actor
	if plan.released and plan.phase != "finish":
		return false
	if not plan.released and (not is_instance_valid(plan.node) or not plan.node.is_inside_tree() or plan.node.is_queued_for_deletion()):
		return false
	if not _here(actor.global_position) or actor._sheltered or actor._prop_kind == "parcel":
		return false
	var hero: Vector3 = street.game.player.global_position
	var handoff := hero + Vector3.UP * (.84 if street.game.player.crouched else 1.15)
	plan.time += dt
	var t := float(plan.time)
	state.speed = .0
	state.dest = actor.global_position
	state.focus = handoff + Vector3.UP * .28
	state.yaw_offset = .0
	var ready := _body(actor, Vector3(-.231, 1.115, -.426))
	var gesture := {"move": "gather", "target": ready, "weight": 1., "bend": .0, "wind": .0, "cast": .0}
	match plan.phase:
		"walk":
			if t > 2.4:
				return false
			var duration := .26
			var u := 1. - pow(1. - clampf(t / duration, .0, 1.), 2.)
			plan.node.global_position = plan.from.lerp(plan.meet, u)
			state.focus = plan.meet
			state.dest = plan.feet
			state.speed = 2.24 - .36 * float(plan.heavy)
			gesture.weight = 0.
			if actor.global_position.distance_squared_to(plan.feet) < .043 * .043 and t >= duration:
				_next(plan, "take")
		"take":
			var u := clampf(t / float(plan.duration), .0, 1.)
			gesture.weight = smoothstep(.0, .85, u)
			gesture.target = plan.meet
			if plan.low:
				gesture.bend = smoothstep(.0, .93, u)
				state.yaw_offset = -.29
				plan.node.global_position = plan.meet
			else:
				plan.node.global_position = arc(plan.from, plan.velocity, plan.gravity, minf(t, plan.duration))
				state.yaw_offset = -.27
			state.focus = plan.node.global_position
		"rise":
			var duration := (.46 if plan.low else .21) + .08 * float(plan.heavy)
			var u := smoothstep(.0, duration, t)
			gesture.target = plan.contact.lerp(ready, u)
			if plan.low:
				gesture.bend = 1. - u
			else:
				gesture.target += actor.global_basis.z * (.14 * sin(PI * u))
			state.focus = plan.contact.lerp(state.focus, u)
			state.yaw_offset = -.27 * (1. - u)
			if t >= duration:
				_next(plan, "hold")
		"hold":
			var face: Vector3 = hero - actor.global_position
			face.y = .0
			if t > .27 and (face.normalized().dot(-actor.global_basis.z) > .92 or t > .93):
				if not _clear(actor, actor.eye_target(), handoff):
					return false
				plan.handed = face.length() < 1.37
				_next(plan, "return")
		"return", "finish":
			var finish: bool = plan.phase == "finish"
			if plan.handed:
				var offer_point := _body(actor, Vector3(-.12, 1.055, -.64))
				gesture.target = ready.lerp(offer_point, 1. if finish else smoothstep(.0, .28, t))
				gesture.cast = .41
			else:
				var charge := .198 + float(plan.heavy) * .066
				var up := 1. if finish else smoothstep(.0, charge, t)
				var cast := 1. if finish else smoothstep(charge, charge + .19, t)
				var behind := _body(actor, Vector3(-.392, 1.429, .17))
				var ahead := _body(actor, Vector3(-.164, 1.418, -.618))
				gesture.target = ready.lerp(behind, up).lerp(ahead, cast)
				gesture.target.y += sin(PI * cast) * .28
				gesture.wind = up * (1. - cast)
				gesture.cast = cast
			if finish:
				var rest := smoothstep(.0, .32, t)
				gesture.weight = 1. - rest
				if t > .32:
					return false
	actor.set_meta("street_response", gesture)
	return true


static func _next(delivery: Dictionary, phase: String) -> void:
	delivery.phase = phase
	delivery.time = .0


func after(state: Dictionary) -> bool:
	var plan: Dictionary = state.delivery
	if plan.released:
		return true
	var actor: CharacterBody3D = state.actor
	var grip := Reach.palm(actor)
	if plan.phase == "take" and plan.time >= plan.duration:
		# A sudden obstruction can still spoil the catch. Do not teleport
		# either a hand or a loose item across the gap.
		if grip.distance_squared_to(plan.meet) > .168 * .168:
			return false
		plan.contact = grip
		plan.caught = true
		actor.silent_reaction(1.3, "kind")
		_next(plan, "rise")
	if plan.caught:
		plan.node.global_position = grip
	if plan.phase != "return":
		return true
	var duration := .28 if plan.handed else .388 + float(plan.heavy) * .066
	if plan.time < duration:
		return true
	var player = street.game.player
	var target: Vector3 = player.global_position + Vector3.UP * (.84 if player.crouched else 1.12)
	var distance := grip.distance_to(target)
	var handed: bool = distance < 1.03
	var velocity := Vector3.ZERO
	if not handed:
		var seconds := clampf(distance / 6.7, .4, 1.33)
		var delta: Vector3 = player.velocity
		delta.y = .0
		var lead := (delta * seconds).limit_length(2.8)
		velocity = _launch(actor, grip, target + lead, plan.gravity, seconds)
		if not velocity.is_finite():
			velocity = _launch(actor, grip, target + lead * .7, plan.gravity, seconds * .7)
		if not velocity.is_finite():
			return false
	elif not _clear(actor, grip, target):
		return false
	pending[plan.id] = 2.55
	plan.released = true
	_next(plan, "finish")
	_send(plan, grip, velocity, plan.id, handed)
	return true


static func _launch(actor: Node3D, grip: Vector3, target: Vector3, gravity: float, seconds: float) -> Vector3:
	var velocity := (target - grip) / seconds + Vector3.UP * (.5 * gravity * seconds)
	if velocity.length_squared() > 15. * 15.:
		return Vector3.INF
	var previous := grip
	for i in 6:
		var point := arc(grip, velocity, gravity, seconds * float(i + 1) / 6.)
		if not _clear(actor, previous, point):
			return Vector3.INF
		previous = point
	return velocity


func cancel(plan: Dictionary) -> void:
	if plan.released:
		return
	plan.released = true
	if not is_instance_valid(plan.node) or plan.node.is_queued_for_deletion():
		return
	var at: Vector3 = plan.node.global_position if plan.node.is_inside_tree() else plan.from
	if street.is_inside_tree():
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * .12, at - Vector3.UP * 2.4, 1)
		var hit: Dictionary = street.get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty():
			at = hit.position + Vector3.UP * FLOOR_RADIUS
	_send(plan, at, Vector3.ZERO, "", false)


static func _send(plan: Dictionary, at: Vector3, velocity: Vector3, id: String, handed: bool) -> void:
	var node: Node3D = plan.node
	if node.is_inside_tree():
		node.global_position = at
	node.set_meta("returned_by", id)
	node.set_meta("handed", handed)
	if plan.callback.is_valid():
		plan.callback.call(node, at, velocity)
