extends RefCounted

const Reach := preload("res://core/interaction_reach.gd")

# Seconds of attention are short. On the same walk the resident then goes about their business.
static func pauses(actor: Node3D, player: Node3D, id: String, minute: float, patrol: bool, delta: float) -> bool:
	var until := float(actor.get_meta("look_until", -1.0))
	var offset := player.global_position - actor.global_position
	offset.y = 0.0
	if minute < until and offset.length_squared() < 36.0:
		actor.rotation.y = rotate_toward(actor.rotation.y, atan2(-offset.x,-offset.z), delta * 2.0)
		actor.call("walk_at", 0.0, offset.length_squared(), delta)
		return true
	if minute < float(actor.get_meta("check_face_at", -1.0)) or offset.length_squared() > 20.0:
		return false
	actor.set_meta("check_face_at", minute + .6)
	if not patrol and posmod(id.hash() + floori(minute / 120.0), 4) != 0:
		return false
	if (-actor.global_basis.z).normalized().dot(offset.normalized()) < .66:
		return false
	if not Reach.clear(actor.get_world_3d(), actor.global_position, player.global_position):
		return false
	actor.set_meta("look_until", minute + (3.0 if patrol else 1.45))
	actor.set_meta("check_face_at", minute + 27.0)
	return true
