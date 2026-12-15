extends RefCounted

# Distances are in metres, times in real seconds. The same floor and collision
# check is used for a short dash, retrieving a dropped apple and giving way.
const Reach := preload("res://core/interaction_reach.gd")
const SHOULDER := .43
const MAX_RISE := .36
const MAX_FALL := .53


static func floor_at(actor: Node3D, point: Vector3) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * MAX_RISE, point - Vector3.UP * MAX_FALL, 1)
	var hit := actor.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or hit.normal.y < .71:
		return Vector3.INF
	return hit.position + Vector3.UP * .013


static func accessible(actor: CharacterBody3D, offset: Vector3) -> Vector3:
	# Do not step off an elevated pavement, into the river, or over the
	# edge of a terrace just because the target is visible across it.
	var start := actor.global_position
	offset.y = .0
	var steps := maxi(1, ceili(offset.length() / .7))
	var dest := start
	for i in range(1, steps + 1):
		var at := start + offset * (float(i) / steps)
		at.y = dest.y
		dest = floor_at(actor, at)
		if not dest.is_finite():
			return Vector3.INF
	var transform := actor.global_transform
	transform.origin.y += .025
	if actor.test_move(transform, dest - start):
		return Vector3.INF
	return dest


static func avoid(actor: CharacterBody3D, desired: Vector3) -> Vector3:
	var out := accessible(actor, desired)
	if out.is_finite():
		return out
	# A pavement with a wall at the shoulder or a group of neighbours may
	# still have a free diagonal. Never swap to the far side through traffic.
	for angle: float in [.61, -.61, 1.04, -1.04]:
		out = accessible(actor, desired.rotated(Vector3.UP, angle))
		if out.is_finite():
			return out
	out = accessible(actor, desired * .46)
	return out if out.is_finite() else actor.global_position


static func scan(game, watchers: Dictionary, react: Callable) -> void:
	var hero: Vector3 = game.player.global_position
	if game.driving and is_instance_valid(game.car):
		var spec: Vector3 = game.car._spec.hull
		var motion: Vector3 = game.car.velocity
		if motion.length_squared() < 1.:
			motion = -game.car.global_basis.z * game.car.speed
		_approach(watchers, react, game.car, motion, spec.x * .5, spec.z * .5, "car")
	elif game.scooter.active:
		if game.scooter.get("basket"):
			_approach(watchers, react, game.player, game.player.velocity, .40, .96, "cart")
		else:
			_approach(watchers, react, game.player, game.player.velocity, .285, .64, "scooter")
	# A passing taxi must not create a grievance against the player. Civil
	# traffic already brakes for walkers so it only needs a short forecast.
	for run: Dictionary in game.traffic.fleet.values():
		var body: Node3D = run.body
		if not is_instance_valid(body) or not body.is_visible_in_tree() or body.global_position.distance_squared_to(hero) > 42. * 42.:
			continue
		_approach(watchers, react, body, -body.global_basis.z * run.speed, body.half_width, body.length_m * .5, "traffic")


static func _approach(watchers: Dictionary, react: Callable, source: Node3D, motion: Vector3,
		half_width: float, front: float, vehicle: String) -> void:
	motion.y = .0
	var speed := motion.length()
	if speed < (2.45 if vehicle == "scooter" else 1.35):
		return
	var origin := source.global_position
	var forward := motion / speed
	var side := forward.cross(Vector3.UP)
	var horizon := .84 if vehicle == "traffic" else (.365 if vehicle=="cart" else 1.15)
	var length := front + speed * horizon
	var radius := length * length + 25.
	for id: String in watchers:
		if not is_instance_valid(watchers[id]):
			continue
		var actor: Node3D = watchers[id]
		if not actor.is_visible_in_tree():
			continue
		var delta := actor.global_position - origin
		if absf(delta.y) > 1.55 or delta.length_squared() > radius:
			continue
		var ahead := forward.dot(delta)
		if ahead < -.35 or ahead > length:
			continue
		var lateral := side.dot(delta)
		var arrival := maxf(.0, (ahead - front) / speed)
		var width := half_width + SHOULDER
		# A person walking towards the kerb needs to check their stride
		# before stepping into the lane, even if currently outside it.
		var cross_speed := side.dot(-actor.global_basis.z) * float(actor.get_meta("speed", .0))
		var crossing := lateral + cross_speed * minf(arrival, .67)
		var danger := absf(lateral) < width + .13 or (absf(crossing) < width and absf(lateral) < width + 1.36)
		if not danger:
			if vehicle == "traffic" or absf(lateral) > width + 3.1 or arrival > .63 or speed < 5.2:
				continue
		if not Reach.clear(actor.get_world_3d(), actor.global_position, origin):
			continue
		var away := Vector3.ZERO
		if danger:
			var margin := .45 if vehicle == "scooter" else .68
			var sign_side := signf(lateral) if absf(lateral) > .1 else (-1. if id.hash() % 2 else 1.)
			away = side * sign_side * maxf(.0, width + margin - absf(lateral))
		react.call(id, actor, source, vehicle, danger, away, arrival, speed)
