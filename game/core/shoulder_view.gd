extends RefCounted

# The volume sweep remains authoritative for both the direct arm and every
# candidate. Reusing a side until the path opens keeps a post from alternating
# shoulders every time a foot crosses its centreline.
const MIN_ARM := 1.04
const RELEASE := 1.58
var _side := 0.0


func reset() -> void:
	_side = 0.0


func around(game, aim: Vector3, ideal: Vector3, direct: Vector3) -> Vector3:
	var reach := aim.distance_to(direct)
	if reach >= RELEASE or (_side == 0 and reach >= MIN_ARM):
		_side = 0
		return direct
	var arm := ideal - aim
	var back := Vector3(arm.x, 0, arm.z).normalized()
	if back.is_zero_approx():
		return direct
	var distance := clampf(arm.length(), 1.60, 3.10)
	# Crouching can leave only a few centimetres above the near plane.
	# Under a low canopy look straight down the passage before turning.
	if game.player.crouched or arm.y > .35:
		var level: Vector3 = game._camera_end(aim, aim + back * distance)
		if aim.distance_to(level) > 1.56 and not _through_vehicle(game, aim, level):
			_side = 0
			return level
	var best := direct
	var score := minf(reach, 2.05)
	var first := 1.0 if _side == 0 else _side
	var selected := .0
	# A shallow turn clears a post. The wide pair handles a wall behind
	# the head. Check low and high views to fit both a lintel and a ledge.
	for turn: float in [.63 * first, -.63 * first, 1.83 * first, -1.83 * first, 2.56 * first, -2.56 * first]:
		var offset := back.rotated(Vector3.UP, turn) * distance
		offset.y = clampf(arm.y, .12, 1.06) if absf(turn) < 1 else .34
		var candidate: Vector3 = game._camera_end(aim, aim + offset)
		var gap := aim.distance_to(candidate)
		var quality := minf(gap, 2.05) - absf(turn) * .15
		if signf(turn) == _side:
			quality += .17
		if quality <= score or gap < .77:
			continue
		if _through_vehicle(game, aim, candidate):
			continue
		score = quality
		best = candidate
		selected = signf(turn)
		if gap > 2.05 and absf(turn) < 1.9:
			break
	if score < 1.12:
		var high: Vector3 = game._camera_end(aim, aim + back * .27 + Vector3.UP * 2.05)
		if aim.distance_to(high) > score + .40 and not _through_vehicle(game, aim, high):
			best = high
	_side = selected
	return best


func _through_vehicle(game, aim: Vector3, end: Vector3) -> bool:
	if not game.friday.room.is_empty() or game.visit_was_inside:
		return false
	var ray := PhysicsRayQueryParameters3D.create(aim, end, 4)
	return not game.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
