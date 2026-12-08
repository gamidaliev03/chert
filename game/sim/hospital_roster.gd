extends RefCounted

const STAFF := {
	"brod.192": ["дежурный врач", 480, 1200],
	"brod.194": ["дежурный фельдшер", 1200, 480],
	"brod.188": ["регистратура приёмного отделения", 480, 1200],
	"brod.193": ["ночная регистратура", 1200, 480],
}
const WAITING := {
	"brod.190": [540, 665, "За результатом для санатория. Номерок берегу ещё с утра."],
	"brod.191": [1010, 1130, "Меня на снимок позовут. Сказали сидеть тут, чтобы опять мимо не разминуться."],
}

static func duty(minute: int, person: String) -> String:
	var clock := posmod(minute, 1440)
	if STAFF.has(person):
		var hours: Array = STAFF[person]
		if (clock >= hours[1] and clock < hours[2]) if hours[1] < hours[2] else (clock >= hours[1] or clock < hours[2]):
			return "working"
	elif WAITING.has(person) and clock >= int(WAITING[person][0]) and clock < int(WAITING[person][1]):
		return "waiting_for_care"
	return ""

static func doctor(minute: int) -> String:
	return "brod.192" if duty(minute, "brod.192") == "working" else "brod.194"

static func registrar(minute: int) -> String:
	return "brod.188" if duty(minute, "brod.188") == "working" else "brod.193"
