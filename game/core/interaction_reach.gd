extends RefCounted

# Both anchors are measured at floor level. A door handle or counter at the
# target can touch the ray endpoint without counting as an intervening wall.
static func clear(space: World3D, feet: Vector3, target: Vector3) -> bool:
	var start := feet + Vector3.UP * 1.12
	var end := (target + Vector3.UP * 1.12).move_toward(start, 0.12)
	if start.distance_squared_to(end) < 0.0001:
		return true
	var query := PhysicsRayQueryParameters3D.create(start, end, 1)
	query.hit_from_inside = true
	return space.direct_space_state.intersect_ray(query).is_empty()
