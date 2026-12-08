extends RefCounted

const Ledger := preload("res://sim/ledger.gd")
const BAILIFF_THRESHOLD := 1000000
const DAY := 1440
const FULL_WATER := 2880.0
const VISIT_START := 18 * 60
const VISIT_DURATION := 120

var state: Dictionary
var body: Dictionary
var ledger: Ledger


func _init(shared: Dictionary) -> void:
	state = shared
	ledger = Ledger.new(state)
	body = state.get_or_add("routine", {
		"skin": 0.0, "clothes": 0.0, "mouth": 0.0, "alcohol": 0.0,
		"minute": int(state.get("minute", 480)), "visit": {}, "visits": [],
	})

	body.get_or_add("intoxication", float(body.alcohol) * .65)
	body.get_or_add("water", FULL_WATER)
	body.get_or_add("hp", 100.0)
	body.get_or_add("vital_minute", -1)


func advance_vitals(minute: int, food_before: float, exertion: float) -> void:
	if int(body.vital_minute) < 0:
		body.vital_minute = minute
		return
	var elapsed := maxi(0, minute - int(body.vital_minute))
	if elapsed == 0:
		return
	body.vital_minute = minute
	var burn := 1.0 + 0.35 * clampf(exertion, 0.0, 1.0)
	var dry := maxf(0.0, elapsed - float(body.water) / burn)
	var hungry := maxf(0.0, elapsed - food_before)
	body.water = maxf(0.0, float(body.water) - burn * elapsed)
	hurt(dry / 18.0 + hungry / 36.0)


func hurt(points: float) -> void:
	body.hp = clampf(float(body.hp) - maxf(points, 0.0), 0.0, 100.0)


func hydrate() -> void:
	body.water = minf(FULL_WATER, float(body.water) + 960.0)


func stabilize() -> void:
	body.hp = 65.0
	body.water = maxf(float(body.water), 1440.0)


func advance(minute: int, exertion := 0.0) -> void:
	var elapsed := maxf(float(minute - int(body.minute)), 0.0)
	if elapsed > 0.0:
		body.minute = minute
		body.skin = minf(100.0, float(body.skin) + elapsed * (0.044 + clampf(exertion, 0.0, 1.0) * 0.06))
		body.clothes = minf(100.0, float(body.clothes) + elapsed * 0.028)
		body.mouth = minf(100.0, float(body.mouth) + elapsed * 0.063)
		body.alcohol = maxf(0.0, float(body.alcohol) - elapsed * 0.18)
		body.intoxication = maxf(0.0, float(body.intoxication) - elapsed * .34)
	var visit: Dictionary = body.visit
	if not visit.is_empty() and not visit.get("checked", false) and minute >= int(visit.until):
		visit.checked = true
		visit.status = "missed"
		body.visits.append(visit.duplicate())
	if ledger.liability(minute) <= BAILIFF_THRESHOLD or not _can_schedule(minute):
		return
	var from := floori(float(minute) / DAY) * DAY + VISIT_START
	if minute >= from:
		from += DAY
	body.visit = {"from": from, "until": from + VISIT_DURATION, "checked": false, "status": "scheduled"}


func apply(action: String) -> bool:
	match action:
		"shower":
			body.skin = 0.0
		"clothes":
			body.clothes = 0.0
		"brush":
			body.mouth = 0.0
		"drink", "beer", "wine":
			body.alcohol = minf(100.0, float(body.alcohol) + (26.0 if action == "beer" else 35.0))
			body.intoxication = minf(100.0, float(body.intoxication) + (21.0 if action == "beer" else 34.0))
		"smoke":
			body.mouth = minf(100.0, float(body.mouth) + 20.0)
			body.clothes = minf(100.0, float(body.clothes) + 8.0)
		_:
			return false
	return true


func bearing() -> String:
	if float(body.intoxication) >= 60.0:
		return "Шатает"
	if float(body.intoxication) >= 15.0:
		return "Навеселе"
	if float(body.hp) < 30.0:
		return "Тяжело идти"
	if scent() >= 68.0:
		return "Резкий запах"
	if maxf(float(body.skin), float(body.clothes)) < 18.0 and float(body.mouth) < 18.0:
		return "Опрятен"
	return "На ногах"


func scent() -> float:
	return maxf(maxf(float(body.skin) * 0.75 + float(body.clothes) * 0.25, float(body.mouth)), float(body.alcohol))


func refuses_credit() -> bool:
	return scent() >= 68.0


func social_line(text: String, short: String) -> String:
	return short if scent() >= 48.0 else text


func phone_line() -> String:
	var body_line := "Пот %d%% · Одежда %d%% · Дыхание %d%% · Перегар %d%%" % [
		int(body.skin), int(body.clothes), int(body.mouth), int(body.alcohol),
	]
	body_line += "\n%s · Опьянение %d%%" % [bearing(), roundi(float(body.intoxication))]
	var visit: Dictionary = body.visit
	if not visit.is_empty() and not visit.get("checked", false):
		body_line += "\nВизит приставов · день %d, 18:00–20:00." % (int(visit.from) / DAY + 1)
	return body_line


func home_arrival(minute: int) -> Dictionary:
	advance(minute)
	var visit: Dictionary = body.visit
	if visit.is_empty() or visit.checked or minute < int(visit.from) or minute >= int(visit.until):
		return {}
	var total := ledger.liability(minute)
	visit.checked = true
	visit.debt_at_door = total
	visit.status = "caught" if total > BAILIFF_THRESHOLD else "cancelled"
	visit.enforced = 0
	if visit.status == "caught":
		visit.enforced = _collect(mini(total - BAILIFF_THRESHOLD, ledger.balance("hero")), minute)
	body.visits.append(visit.duplicate())
	return visit.duplicate()


func _can_schedule(minute: int) -> bool:
	var visit: Dictionary = body.visit
	if visit.is_empty():
		return true
	return bool(visit.checked) and minute >= int(visit.until) + 2 * DAY


func _collect(budget: int, minute: int) -> int:
	var collected := 0
	for contract: Dictionary in state.contracts.values():
		if contract.borrower != "hero" or minute <= int(contract.due):
			continue
		collected += ledger.repay(str(contract.id), "hero", budget - collected, minute)
		if collected >= budget:
			break
	return collected
