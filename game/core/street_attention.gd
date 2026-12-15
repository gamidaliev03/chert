extends RefCounted

const Reach := preload("res://core/interaction_reach.gd")
const Sight := preload("res://sim/perception.gd")
const Destinations := preload("res://sim/street_destinations.gd")
const CHAT := {
	"market": ["Нет, я за вами!", "Тебе с луком или без?", "Мелочь есть? Все с крупными."],
	"fair": ["Погоди, нас с колеса видно!", "А мне вату давай пополам.", "Вон они, в жёлтой кабинке!"],
	"quay": ["Тихо! У самого берега ходит.", "Какой улов?", "Смотри, вон там, у камышей."],
	"park": ["Давай ещё раз, я снимаю!", "Мягче на колени!", "Чисто! Ты это видел?"],
	"station": ["Этот уже полный?", "За хлебом ещё успею?", "Мне на следующей выходить."],
	"stop": ["Место у окна оставь!", "Уже ушёл? Ну дела.", "Да я пешком быстрее дойду."],
	"evening": ["Вот эту мы вчера пели!", "Ближе к сцене идём?", "Нет, музыку и здесь слышно."],
	"hill": ["Смотри, наш дом видно!", "Два лимонада, пожалуйста.", "Ты прямо у башни встань."],
	"crossing": ["Держи кепку, тут дует!", "Смотри, какая высота!", "У башни встречаемся?"],
	"plaza": ["Тут раньше танцевали!", "Два круга и домой.", "У меня ещё минутка есть."],
}


static func remark(item: Dictionary, minute: int) -> String:
	var key := str(item.get("beat", ""))
	var hour := posmod(minute, 1440)
	var lines: Array = CHAT.get(key, [])
	if lines.is_empty():
		lines = ["Как самочувствие?", "И вам доброго утра!", "Уже на ногах?"] if hour < 660 else ["Минутку, я с тобой!", "Меня тоже позвали!", "Ещё увидимся."]
	if (hour < 330 or hour >= 1330) and key != "evening":
		lines = ["Тихо, люди спят.", "Последний ещё будет?", "Я провожу до поворота."]
	return lines[posmod(str(item.id).hash() + minute / 35, lines.size())]


static func pastime(actor: Node3D, item: Dictionary, minute: float, speed: float, dt: float) -> void:
	if actor.has_meta("look_at_point"):
		actor.remove_meta("look_at_point")
	if speed > .11 or actor.get_meta("rain", false):
		if actor.has_meta("street_action"):
			actor.remove_meta("street_action")
		return
	var beat := str(item.get("beat", ""))
	var activity := ""
	var aim := Vector3.ZERO
	var at := actor.global_position
	match beat:
		"park":
			activity = "cheer"
			aim = Vector3(59.,at.y,189.) - at
		"fair":
			activity = "photo" if actor.get("_prop_kind") == "phone" else "shade"
			aim = Vector3(61.61,11.21,220.68) - at
		"quay", "promenade", "hill", "north", "island", "pier", "crossing":
			activity = "photo" if actor.get("_prop_kind") == "phone" else "shade"
			aim = Vector3.FORWARD if beat == "quay" else Vector3.BACK
			if beat == "crossing":
				aim = Vector3.LEFT if at.x < -45. else Vector3.RIGHT
		"evening", "club":
			var hour := fposmod(minute,1440.)
			if (hour < 180. or hour >= 1010.) and actor.get("_prop_kind") == "":
				activity = "dance"
	var bright := fposmod(minute,1440.) >= 406. and fposmod(minute,1440.) < 1170.
	if activity == "shade" and not bright:
		activity = ""
	if not aim.is_zero_approx():
		actor.rotation.y = rotate_toward(actor.rotation.y, atan2(-aim.x, -aim.z), dt * 2.6)
	if activity != str(actor.get_meta("street_action", "")):
		actor.set_meta("street_action", activity)


# Keep a person in conversation for a moment without freezing their next walk.
static func pauses(actor: Node3D, player: Node3D, id: String, minute: float, patrol: bool, delta: float) -> bool:
	var until := float(actor.get_meta("look_until", -1.0))
	var offset := player.global_position - actor.global_position
	offset.y = 0.0
	var sprint := (player as CharacterBody3D).velocity.length_squared() > 18.5
	if sprint:
		return false
	if minute < float(actor.get_meta("greet_until", -1.0)) and offset.length_squared() > 7.8:
		var target: Vector3 = actor.get_meta("greet_position", actor.global_position)
		actor.set_meta("look_at_point", target + Vector3.UP * 1.57)
		actor.set_meta("street_action", "")
		var toward := target - actor.global_position
		actor.rotation.y = rotate_toward(actor.rotation.y, atan2(-toward.x,-toward.z), delta * 3.64)
		actor.call("locomotion", 0, true, 0, 0)
		actor.call("walk_at", 0.0, offset.length_squared(), delta)
		return true
	if minute < until and offset.length_squared() < 36.0:
		actor.set_meta("look_at_point", player.global_position + Vector3.UP * (1.16 if player.crouched else 1.58))
		actor.set_meta("street_action", "")
		actor.rotation.y = rotate_toward(actor.rotation.y, atan2(-offset.x,-offset.z), delta * 3.35)
		actor.call("locomotion", 0, true, 0, .0)
		var speed:=float(actor.get_meta("check_speed",0.))
		if speed>.0:
			actor.remove_meta("check_speed")
		actor.call("walk_at", speed, offset.length_squared(), delta)
		return true
	if minute < float(actor.get_meta("check_face_at", -1.0)) or offset.length_squared() > 25.0:
		return false
	actor.set_meta("check_face_at", minute + .23)
	var known := bool(actor.get_meta("familiar", false))
	if not patrol and not known and id != "brod.026" and not Destinations.REGULARS.has(id) and posmod(id.hash() + floori(minute / 120.0), 4) != 0:
		return false
	var close := offset.length_squared() < 2.35 * 2.35
	var forward := (-actor.global_basis.z).normalized()
	if forward.dot(offset.normalized()) < (.06 if close or id == "brod.026" else .58):
		return false
	if not Reach.clear(actor.get_world_3d(), actor.global_position, player.global_position):
		return false
	var face: Vector3 = -player.visual.global_basis.z
	var tag := Sight.evaluate(actor.global_position, forward, player.global_position, face,
		1.0, true, player.crouched, false, 1.0)
	actor.set_meta("look_until", minute + (2.5 if patrol else 1.65 if known else 1.26))
	actor.set_meta("check_face_at", minute + 26.0)
	if not known or tag == "recognized":
		actor.set_meta("glance", true)
	return true


static func yield_space(actor: CharacterBody3D, player: CharacterBody3D, target: Vector3, delta: float) -> Vector3:
	# Sidestep an approaching runner, then drift back to the original line.
	# A neighbour still stops when the player approaches at walking speed.
	var shift: Vector3 = actor.get_meta("yield_shift", Vector3.ZERO)
	var desired := Vector3.ZERO
	var pace := player.velocity
	pace.y = 0.0
	var offset := target - player.global_position
	offset.y = 0.0
	if pace.length_squared() > 18.5 and offset.length_squared() < 23.0:
		var travel := pace.normalized()
		var along := travel.dot(offset)
		var right := travel.cross(Vector3.UP)
		var across := right.dot(offset)
		if along > -.54 and absf(across) < .97:
			desired = right * ((.95 if across >= .0 else -.95) - across)
			if actor.test_move(actor.global_transform, desired):
				desired = Vector3.ZERO
	if desired.is_zero_approx() and shift.is_zero_approx():
		return target
	shift = shift.move_toward(desired, delta * (1.22 if desired.is_zero_approx() else 2.92))
	if shift.is_zero_approx():
		actor.remove_meta("yield_shift")
	else:
		actor.set_meta("yield_shift", shift)
	return target + shift


static func greet(first: Node3D, second: Node3D, minute: int) -> void:
	if (minute < float(first.get_meta("next_greeting", -1))
		or minute < float(second.get_meta("next_greeting", -1))):
		return
	for resident: Node3D in [first, second]:
		var other := first if resident == second else second
		resident.set_meta("greet_until", minute + 2.08)
		resident.set_meta("next_greeting", minute + 18.0)
		resident.set_meta("greet_position", other.global_position)
		resident.call("gesture", "wave" if resident == first else "nod")
		resident.call("speaking", 1.68, "kind")
