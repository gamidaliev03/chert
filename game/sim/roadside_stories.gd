extends RefCounted

const START := 420
const CLOSE := 1200
const REWARD := {"gauge": 240, "lunch": 180}
const TITLES := {"lipki": "Липкинский съезд", "yar": "Поворот перед Яром"}
const PRICES := 100

var population
var campaign
var state: Dictionary


func _init(story) -> void:
	population = story.population
	campaign = story.campaign
	state = campaign.state.get_or_add(
		"roadside_stories", {"current": {}, "history": [], "tracking": false}
	)


static func reservation(shared: Dictionary, id: String, minute: int) -> String:
	var entry: Dictionary = shared.get("roadside_stories", {}).get("current", {})
	if entry.is_empty() or not entry.present or int(entry.day) != floori(minute / 1440.0):
		return ""
	if id in entry.people and posmod(minute, 1440) >= START and posmod(minute, 1440) < CLOSE:
		return "roadside_" + str(entry.place)
	return ""


func plan(minute: int) -> Dictionary:
	var day := floori(minute / 1440.0)
	var place := "lipki" if posmod(day, 4) in [0, 3] else "yar"
	return {"day": day, "place": place, "kind": "gauge" if posmod(day, 2) == 0 else "lunch"}


func tick(minute: int) -> void:
	var entry: Dictionary = state.current
	if entry.is_empty():
		return
	if entry.stage in ["promised", "collected"] and minute >= int(entry.deadline):
		var escrow = entry.get("escrow", "")
		if not str(escrow).is_empty():
			campaign.ledger.transfer(
				escrow, entry.payer, int(entry.reward), "roadside_return_reserve"
			)
		entry.stage = "broken"
		state.tracking = false
		_note("roadside_broken", minute)
		campaign.record_distrust(
			entry.people[0], "Пообещал вернуться к дороге и пропал.", str(entry.key)
		)
	if int(entry.day) != floori(minute / 1440.0):
		if entry.stage in ["waiting", "met"]:
			entry.stage = "passed"
		state.history.append(entry.duplicate(true))
		state.current = {}
		state.tracking = false


func activate(minute: int) -> Dictionary:
	tick(minute)
	if not state.current.is_empty():
		return state.current
	var clock := posmod(minute, 1440)
	if clock < START or clock >= CLOSE:
		return {}
	var entry := plan(minute)
	entry.key = "road-%s-%d" % [entry.place, entry.day]
	entry.people = ["galya"] if entry.kind == "gauge" else _locals(entry.place)
	if entry.people.is_empty():
		return {}
	entry.stage = "waiting"
	entry.present = true
	entry.deadline = 0
	entry.reading = 8 + posmod(population.seed + int(entry.day) * 7, 19)
	entry.reward = REWARD[entry.kind]
	entry.met = false
	entry.appeared = false
	state.current = entry
	return entry


func _locals(place: String) -> Array:
	var matches: Array = []
	for id: String in population.records[place].residents:
		var person: Dictionary = population.people[id]
		if (
			not id.begins_with(place + ".")
			or person.has("employer")
			or population.venue_duties.has(id)
			or person.has("road_duty")
		):
			continue
		if int(person.age) < 21 or int(person.age) > 61:
			continue
		if str(person.name).get_slice(" ", 0) not in population.MALE:
			continue
		if int(person.wallet) < REWARD.lunch:
			continue
		matches.append(id)
		if matches.size() == 2:
			return matches
	return []


func meet(minute: int) -> bool:
	var entry: Dictionary = state.current
	if entry.is_empty() or entry.met or entry.stage != "waiting":
		return false
	entry.met = true
	entry.stage = "met"
	for id: String in entry.people:
		campaign.apply("meet", id)
	_note("roadside_met", minute)
	return true


func promise(minute: int) -> bool:
	var entry: Dictionary = state.current
	if entry.is_empty() or entry.stage != "met":
		return false
	var day_end := int(entry.day) * 1440 + CLOSE
	if day_end - minute < 35:
		return false
	var payer: String = "jobs" if entry.kind == "gauge" else entry.people[0]
	if payer != "jobs":
		campaign.ledger.state.wallets.get_or_add(payer, int(population.people[payer].wallet))
	var escrow: String = "escrow_" + str(entry.key)
	if not campaign.ledger.transfer(payer, escrow, int(entry.reward), "roadside_reserve"):
		return false
	entry.payer = payer
	entry.escrow = escrow
	entry.deadline = mini(minute + 160, day_end)
	entry.stage = "promised"
	state.tracking = true
	_note("roadside_promised", minute)
	return true


func collect(minute: int) -> bool:
	tick(minute)
	var entry: Dictionary = state.current
	if entry.is_empty() or entry.stage != "promised":
		return false
	entry.stage = "collected"
	_note("roadside_read_gauge" if entry.kind == "gauge" else "roadside_found_lunch", minute)
	return true


func settle(minute: int) -> bool:
	tick(minute)
	var entry: Dictionary = state.current
	if entry.is_empty() or entry.stage != "collected":
		return false
	# Earlier local previews paid at handover and did not reserve the fee.
	var source: String = entry.get("escrow", "jobs" if entry.kind == "gauge" else entry.people[0])
	if not entry.has("escrow") and source != "jobs":
		campaign.ledger.state.wallets.get_or_add(source, int(population.people[source].wallet))
	if not campaign.ledger.transfer(source, "hero", int(entry.reward), str(entry.key)):
		return false
	entry.stage = "done"
	state.tracking = false
	_note("roadside_kept_word", minute)
	return true


func pay(minute: int) -> bool:
	var entry: Dictionary = state.current
	if entry.is_empty() or entry.kind != "lunch" or entry.stage != "met":
		return false
	var id: String = entry.people[0]
	campaign.ledger.state.wallets.get_or_add(id, int(population.people[id].wallet))
	if not campaign.ledger.transfer("hero", id, PRICES, str(entry.key)):
		return false
	entry.stage = "paid"
	state.tracking = false
	_note("roadside_bus_fare", minute)
	return true


func argued(person: String, minute: int) -> void:
	var entry: Dictionary = state.current
	if entry.get("kind", "") != "lunch" or entry.stage != "met" or person not in entry.people:
		return
	entry.argued_person = person
	entry.stage = "argued"
	state.tracking = false
	_note("roadside_argument", minute)


func decline(minute: int) -> void:
	if state.current.get("stage", "") != "met":
		return
	state.current.stage = "declined"
	state.tracking = false
	_note("roadside_declined", minute)


func _note(token: String, minute: int) -> void:
	var entry: Dictionary = state.current
	if token in ["roadside_kept_word", "roadside_broken"]:
		for id: String in entry.people:
			var memory: Dictionary = campaign.state.get_or_add("street_contacts", {}).get_or_add(
				id, {"met": minute, "visits": 1, "last_help": -1}
			)
			memory.roadside_word = "done" if token == "roadside_kept_word" else "broken"
	population.observe(
		token, "roadside_" + str(entry.place), minute, entry.people, {"encounter": entry.key}
	)
