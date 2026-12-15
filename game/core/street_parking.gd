extends RefCounted

# A parked vehicle can move after the paths have been surveyed. Keep the
# original schedule and bend just the occupied part of a pavement. When
# the car leaves, the very same people return to their original line.
const Reach := preload("res://core/interaction_reach.gd")
const Motion := preload("res://core/street_motion.gd")
const MARGIN := .394
const APPROACH := 2.15
var _vehicles := {}
var _paths: Dictionary
var _bends := {}
static var _body: CapsuleShape3D


func update(street, centre: Vector3) -> void:
	var parked := {}
	var game = street.game
	for car: CharacterBody3D in game.motor_pool.vehicles.values():
		if not car.is_visible_in_tree() or (game.driving and car == game.car):
			continue
		if car.global_position.distance_squared_to(centre) > 82. * 82.:
			continue
		parked[car] = car.global_transform
	if parked == _vehicles and is_same(_paths, street.routes):
		return
	_vehicles = parked
	_paths = street.routes
	_bends.clear()
	if parked.is_empty():
		return
	for lane: Dictionary in _paths.values():
		var path: Curve3D = lane.path
		for car: CharacterBody3D in parked:
			var bend := _detour(street, path, car)
			if not bend.is_empty():
				var list: Array = _bends.get_or_add(path, [])
				list.append(bend)


func correct(path: Curve3D, metres: float, nominal: Vector3) -> Vector3:
	if not _bends.has(path):
		return nominal
	for bend: Dictionary in _bends[path]:
		nominal = _offset(bend, metres, nominal)
	return nominal


static func _offset(bend: Dictionary, metres: float, point: Vector3) -> Vector3:
	var from_bumper := absf(metres - float(bend.along)) - float(bend.reach)
	if from_bumper >= APPROACH:
		return point
	var delta := float(bend.edge) - Vector3(bend.side).dot(point - Vector3(bend.centre))
	return point + Vector3(bend.side) * delta * (1. - smoothstep(.0, APPROACH, from_bumper))


static func _detour(street, path: Curve3D, car: CharacterBody3D) -> Dictionary:
	var centre := car.global_position
	var t := path.get_closest_offset(centre)
	var point := path.sample_baked(t)
	if point.distance_squared_to(centre) > 4. * 4. or absf(point.y - centre.y) > 1.52:
		return {}
	var along := path.sample_baked(t + .83) - path.sample_baked(t - .83)
	along.y = .0
	if along.is_zero_approx():
		return {}
	along = along.normalized()
	var side := along.cross(Vector3.UP)
	var hull: Vector3 = car._spec.hull * .5
	var right := car.global_basis.x
	var front := car.global_basis.z
	var width := absf(side.dot(right)) * hull.x + absf(side.dot(front)) * hull.z + MARGIN
	var reach := absf(along.dot(right)) * hull.x + absf(along.dot(front)) * hull.z + MARGIN
	var lateral := side.dot(point - centre)
	if absf(lateral) > width or absf(along.dot(point - centre)) > reach:
		return {}
	var where := t + along.dot(centre - point)
	var sign_side := -1. if lateral < .0 else 1.
	var bend := {"centre": centre, "along": where, "side": side, "edge": width * sign_side, "reach": reach}
	if _clear(street, path, bend):
		return bend
	bend.edge = -width * sign_side
	if _clear(street, path, bend):
		return bend
	return {}


static func _clear(street, path: Curve3D, bend: Dictionary) -> bool:
	var from := maxf(.0, float(bend.along) - float(bend.reach) - APPROACH)
	var to := minf(path.get_baked_length(), float(bend.along) + float(bend.reach) + APPROACH)
	var n := maxi(1, ceili((to - from) / .79))
	var last := Vector3.INF
	var space: World3D = street.get_world_3d()
	for i in n + 1:
		var t := lerpf(from, to, float(i) / n)
		var point := _offset(bend, t, path.sample_baked(t))
		var floor_pos := Motion.floor_at(street, point)
		if not floor_pos.is_finite() or absf(floor_pos.y - point.y) > .24:
			return false
		if last.is_finite():
			var shoulder := floor_pos.direction_to(last).cross(Vector3.UP) * .28
			if not Reach.clear(space, last + shoulder, floor_pos + shoulder) or not Reach.clear(space, last - shoulder, floor_pos - shoulder):
				return false
		last = floor_pos
	return true


static func occupied(street, point: Vector3) -> bool:
	# Also catches a bus, an occupied driver's seat or a car whose two
	# shoulders are too narrow for a safe detour. Only run this at spawn.
	if _body == null:
		_body = CapsuleShape3D.new()
		_body.radius = .305
		_body.height = 1.64
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _body
	query.transform = Transform3D(Basis.IDENTITY, point + Vector3.UP * .86)
	query.collision_mask = 4
	return not street.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()
