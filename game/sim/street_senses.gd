extends RefCounted

# A sound can attract a resident outside the visual cone. A glance, even
# an angry one, does not imply they identified the person who made it.
const Sight := preload("res://sim/perception.gd")
const INCIDENTS := {
	"car_theft": {"heard": 13.0, "size": 1.15, "priority": 5, "linger": 3.5},
	"theft": {"heard": 2.8, "size": .81, "priority": 5, "linger": 3.1},
	"crash": {"heard": 25., "size": 1.23, "priority": 4, "linger": 2.7},
	"horn": {"heard": 23., "size": 1., "priority": 2, "linger": 1.5},
	"throw": {"heard": 3.8, "size": .9, "priority": 2, "linger": 1.34},
	"trick": {"heard": 5.2, "size": 1.06, "priority": 2, "linger": 1.93},
	"clatter": {"heard": 8.3, "size": .9, "priority": 2, "linger": 1.62},
	"spill": {"heard": 7.5, "size": .92, "priority": 3, "linger": 2.45},
	"help": {"heard": 4., "size": .86, "priority": 3, "linger": 1.83},
	"return": {"heard": 4., "size": .9, "priority": 5, "linger": 2.3},
	"prank": {"heard": 10., "size": 1., "priority": 3, "linger": 2.35}
}
const URGENT := ["theft", "car_theft", "crash"]


static func daylight(minute: float, rain: bool) -> float:
	var now := fposmod(minute, 1440.)
	var sun := smoothstep(332., 443., now) * (1. - smoothstep(1120., 1260., now))
	return sun * (.8 if rain else 1.)


static func vision(offset: Vector3, gaze: Vector3, light: float, size: float, crouched: bool) -> bool:
	var range_scale := lerpf(.51, 1., light)
	var reach := Sight.DAY_DISTANCE * range_scale * size * (.74 if crouched else 1.0)
	if offset.length_squared() > reach * reach or absf(offset.y) > 3.5:
		return false
	offset.y = 0.
	gaze.y = 0.
	if offset.length_squared() < .35:
		return true
	# Close movement can be caught at the edge of the visual field. Large
	# moving objects also draw attention sooner, especially across a street.
	var threshold := .02 if offset.length_squared() < 2.8 * 2.8 else (.35 if size > 1. else .56)
	return gaze.normalized().dot(offset.normalized()) >= threshold


static func recognized(actor_at: Vector3, hero: Vector3, facing: Vector3, familiar: bool, light: float) -> bool:
	var offset := actor_at - hero
	offset.y = 0.
	var distance := Sight.FAMILIAR_FACE * lerpf(.56, 1., light)
	if familiar:
		# Those who know him can also recognise his clothes and his gait.
		distance *= 1.54
		return offset.length_squared() <= distance * distance
	return offset.length_squared() <= distance * distance and (
		offset.length_squared() < 2.6 * 2.6 or facing.dot(offset.normalized()) >= .24)


static func resolve(id: String, profile: Dictionary, owner: String, distrust: bool) -> float:
	# Keep a recognisable temperament between trips. Age affects pace, not
	# whether a person cares about something being taken from a neighbour.
	if id == owner or profile.get("patrol", false):
		return 1.
	var initiative := float((id + ".initiative").hash() % 97) / 97.
	if owner in profile.get("acquaintances", []):
		initiative += .38
	if profile.get("job", "") in ["рынок", "медпункт", "мастерская", "продуктовый"]:
		initiative += .1
	if distrust:
		initiative += .14
	return clampf(initiative, .0, .98)


static func response(kind: String, distance: float, initiative: float, age: int, personal: bool, phone: bool) -> String:
	match kind:
		"car_theft", "theft":
			if initiative > .76 and distance < 10. and (age < 67 or personal):
				return "follow"
			if phone and (initiative > .2 or age >= 67):
				return "call"
			return "protest" if initiative > .32 else "alert"
		"crash":
			if distance < 4.6:
				return "recoil"
			return "call" if phone else ("alert" if initiative > .51 else "watch")
		"spill":
			if distance < 1.75 and not personal:
				return "recoil"
			return "inspect" if initiative > .52 else "warn"
		"throw":
			return "brace" if distance < 2.2 else "watch"
		"trick":
			if phone:
				return "film"
			return "applaud" if age < 54 or initiative > .4 else "nod"
		"clatter":
			return "recoil" if distance < 2.65 else ("amused" if initiative < .31 and age < 48 else "watch")
		"horn":
			return "recoil" if distance < 4.3 else "watch"
		"help", "return":
			return "thank" if personal or initiative > .37 else "nod"
		"prank":
			if personal or initiative > .72:
				return "protest"
			return "amused" if age < 36 and initiative < .38 else "recoil"
	return "watch"


static func recollection(kind: String, indirect: bool, personal: bool, initiative: float) -> String:
	if kind in ["catch", "return", "help"]:
		return "thank" if not indirect else "nod"
	if indirect:
		return "suspect"
	if kind in ["car_theft", "theft"] and (personal or initiative > .65):
		return "protest"
	if kind in ["crash", "near_miss"]:
		return "warn"
	return "suspect" if initiative > .45 else "shy"
