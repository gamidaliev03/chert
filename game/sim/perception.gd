extends RefCounted

const DAY_DISTANCE := 14.0
const FAMILIAR_FACE := 6.0
const HALF_ANGLE := PI / 4.0
const LOOK_TIME := 0.28


static func evaluate(eyes: Vector3, forward: Vector3, target: Vector3, face: Vector3,
		light: float, clear: bool, crouched: bool, searching := false, seconds := 1.0) -> String:
	if not clear:
		return "hidden"
	var offset := target - eyes
	offset.y = 0.0
	var distance := offset.length()
	if distance <= 0.01:
		return "hidden"
	var within_angle := cos(HALF_ANGLE + (0.18 if searching else 0.0))
	if forward.normalized().dot(offset / distance) < within_angle:
		return "hidden"
	var range_scale := lerpf(0.51, 1.0, clampf(light, 0.0, 1.0))
	var noticed_range := DAY_DISTANCE * range_scale * (0.74 if crouched else 1.0)
	if searching:
		noticed_range *= 1.23
	if distance > noticed_range:
		return "hidden"
	var face_to_watcher := face.normalized().dot(-offset / distance)
	if distance <= FAMILIAR_FACE * range_scale and face_to_watcher >= 0.24 and seconds >= LOOK_TIME:
		return "recognized"
	return "noticed"
