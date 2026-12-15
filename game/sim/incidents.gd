extends RefCounted

const Clock := preload("res://sim/world_clock.gd")
const DEFAULT_SEED := 2451
const REPORT_PERCENT := 20
const CONVICTION_PERCENT := 80
const DETENTION_MINUTES := 120
const FATAL_SEARCH_MINUTES := 480
const RECOVERY_MINUTES := 90
const ASSISTED_RECOVERY_MINUTES := 18
const UNCONSCIOUS_HP := 20
const SENTENCE_SECONDS := int(2 * Clock.REAL_SECONDS_PER_DAY)
const SENTENCE_GAME_MINUTES := 2 * 1440
const DISPATCH := "station_dispatch"
const PLEDGE_HOLD_MINUTES := 60
const EARRINGS_ID := "valentina_earrings"
const EARRINGS_OWNER := "valentina"
const PLEDGE_LOCATION := "station_bail"
const KNOWN_FIELDS := ["site", "appearance", "identity", "action"]

var state: Dictionary
var data: Dictionary


func _init(shared: Dictionary) -> void:
	state = shared
	data = state.get_or_add("incidents", {})
	var seed := int(data.get("seed", state.get("population_seed", state.get("seed", DEFAULT_SEED))))
	data["seed"] = str(seed)
	data.get_or_add("events", {})
	data.get_or_add("cases", {})
	data.get_or_add("detentions", {})
	data.get_or_add("pledges", {})
	data.get_or_add("active", "")
	data.get_or_add("ever_detained", false)
	data.get_or_add("encounters", {})
	data.get_or_add("casualties", {})
	data.get_or_add("prison", {})
	data.get_or_add("death", {})
	_index_events()


static func incident_id(encounter_id: String, victim: String) -> String:
	return JSON.stringify([encounter_id, victim])


func finish_fight(victim: String, encounter_id: String, witnesses: Array,
		description: Variant, minute: int) -> Dictionary:
	return _finish_incident("fight", victim, encounter_id, witnesses, description, minute)


func fall_unconscious(victim: String, encounter_id: String, hp: int, minute: int) -> bool:
	if victim.is_empty() or encounter_id.is_empty() or minute < 0 or hp < 0 or hp >= UNCONSCIOUS_HP:
		return false
	if _unavailable(victim) or data.events.has(incident_id(encounter_id, victim)):
		return false
	data.casualties[victim] = {
		"encounter": encounter_id, "status": "unconscious", "hp": hp, "minute": minute,
		"recovery_at": minute + RECOVERY_MINUTES, "assisted": false,
	}
	return true


func casualty(victim: String) -> Dictionary:
	var record: Dictionary = data.casualties.get(victim, {})
	return record.duplicate(true)


func unavailable(victim: String) -> bool:
	return _unavailable(victim)


func request_help(victim: String, encounter_id: String, minute: int) -> bool:
	var record: Dictionary = data.casualties.get(victim, {})
	if record.is_empty() or record.encounter != encounter_id or record.status != "unconscious":
		return false
	if record.assisted or minute < int(record.minute) or minute >= int(record.recovery_at):
		return false
	record.assisted = true
	record.recovery_at = mini(int(record.recovery_at), minute + ASSISTED_RECOVERY_MINUTES)
	return true


func finish_fatal(victim: String, encounter_id: String, witnesses: Array,
		description: Variant, minute: int) -> Dictionary:
	var prior: Dictionary = data.events.get(incident_id(encounter_id, victim), {})
	if not prior.is_empty():
		return prior.duplicate(true) if prior.kind == "fatal" else {}
	var record: Dictionary = data.casualties.get(victim, {})
	if record.is_empty() or record.encounter != encounter_id or record.status != "unconscious":
		return {}
	if minute < int(record.minute) or minute >= int(record.recovery_at) or record.assisted:
		return {}
	var event := _finish_incident("fatal", victim, encounter_id, witnesses, description, minute)
	if not event.is_empty():
		record.status = "deceased"
		record.deceased_at = minute
	return event


func advance_cases(minute: int) -> bool:
	var changed := false
	for record: Dictionary in data.casualties.values():
		if record.status == "unconscious" and minute >= int(record.recovery_at):
			record.status = "recovered"
			record.hp = UNCONSCIOUS_HP
			changed = true
	for entry: Dictionary in data.cases.values():
		if entry.get("kind", "fight") == "fatal" and entry.status == "open" and minute >= int(entry.search_until):
			entry.status = "evaded"
			entry.search = "inactive"
			entry.activity_minute = minute
			changed = true
	return changed


func _unavailable(victim: String) -> bool:
	return str(data.casualties.get(victim, {}).get("status", "")) in ["unconscious", "deceased"]


func _finish_incident(kind: String, victim: String, encounter_id: String, witnesses: Array,
		description: Variant, minute: int) -> Dictionary:
	if victim.is_empty() or encounter_id.is_empty() or minute < 0:
		return {}
	var key := incident_id(encounter_id, victim)
	var saved: Dictionary = data.events.get(key, {})
	if not saved.is_empty():
		return saved.duplicate(true)
	var victim_details := _known_fields(description)
	var observations := {victim: victim_details} if kind == "fight" else {DISPATCH: {}}
	if kind == "fatal" and victim_details.has("site"):
		observations[DISPATCH].site = victim_details.site
	for witness in witnesses:
		var observer := ""
		var details: Dictionary = {}
		if witness is String:
			observer = witness
		elif witness is Dictionary:
			observer = str(witness.get("id", ""))
			details = _known_fields(witness.get("description", witness))
		if observer.is_empty() or observer in [victim, "hero"] or observations.has(observer):
			continue
		if victim_details.has("site") and not details.has("site"):
			details.site = victim_details.site
		observations[observer] = details

	var roll := _roll([int(data.seed), victim, encounter_id]) if kind == "fight" else -1
	var completed := {
		"id": key, "encounter": encounter_id, "kind": kind, "victim": victim, "minute": minute,
		"roll": roll, "will_report": kind == "fatal" or roll < REPORT_PERCENT,
		"observations": observations, "calls": {},
	}
	data.events[key] = completed
	_index_event(encounter_id, victim, key)
	return completed.duplicate(true)


func memory(encounter_id: String, observer: String) -> Dictionary:
	encounter_id = _case_id(encounter_id)
	var event: Dictionary = data.events.get(encounter_id, {})
	var observations: Dictionary = event.get("observations", {})
	if not observations.has(observer):
		return {}
	return {
		"id": encounter_id, "encounter": event.encounter, "kind": event.kind, "minute": int(event.minute),
		"role": "victim" if event.victim == observer else "witness",
		"description": observations[observer].duplicate(true),
	}


func call_police(encounter_id: String, source: String, minute: int) -> bool:
	encounter_id = _case_id(encounter_id)
	var event: Dictionary = data.events.get(encounter_id, {})
	if not _may_report(event, source, minute) or event.calls.has(source):
		return false
	event.calls[source] = {"id": encounter_id, "source": source, "minute": minute,
		"description": event.observations[source].duplicate(true)}
	return true


func file_statement(encounter_id: String, source: String, minute: int) -> bool:
	encounter_id = _case_id(encounter_id)
	var event: Dictionary = data.events.get(encounter_id, {})
	if not _may_report(event, source, minute):
		return false
	var entry: Dictionary = data.cases.get_or_add(encounter_id, {
		"id": encounter_id, "encounter": event.encounter, "victim": event.victim, "kind": event.kind,
		"opened": minute, "activity_minute": minute,
		"status": "open", "search": "pending", "statements": {}, "sighting": {},
		"known": {}, "suspect": "", "search_until": minute + FATAL_SEARCH_MINUTES,
	})
	if entry.statements.has(source) or minute < int(entry.activity_minute) or entry.status in ["evaded", "sentenced", "acquitted"]:
		return false
	entry.statements[source] = {"id": encounter_id, "source": source, "minute": minute,
		"description": event.observations[source].duplicate(true)}
	entry.activity_minute = minute
	_update_search(entry)
	return true


func case_record(encounter_id: String) -> Dictionary:
	encounter_id = _case_id(encounter_id)
	var entry: Dictionary = data.cases.get(encounter_id, {})
	return entry.duplicate(true)


func search_status(encounter_id: String) -> String:
	encounter_id = _case_id(encounter_id)
	var entry: Dictionary = data.cases.get(encounter_id, {})
	if not entry.is_empty():
		return entry.search
	var event: Dictionary = data.events.get(encounter_id, {})
	var calls: Dictionary = event.get("calls", {})
	return "awaiting_statement" if not calls.is_empty() else "inactive"


# The scene calls this after an officer physically identifies the target.
func identify(encounter_id: String, officer: String, suspect: String, minute: int) -> bool:
	encounter_id = _case_id(encounter_id)
	var entry: Dictionary = data.cases.get(encounter_id, {})
	if entry.is_empty() or entry.status != "open" or entry.search not in ["area", "description", "named"]:
		return false
	if entry.get("kind", "fight") == "fatal" and (entry.search == "area" or minute >= int(entry.search_until)):
		return false
	if officer.is_empty() or suspect.is_empty() or suspect == entry.victim or minute < int(entry.activity_minute):
		return false
	var named: Array = entry.known.identity
	if not named.is_empty() and suspect not in named:
		return false
	entry.sighting = {"officer": officer, "suspect": suspect, "minute": minute}
	entry.suspect = suspect
	entry.search = "identified"
	entry.activity_minute = minute
	return true


func begin_detention(encounter_id: String, officer: String, suspect: String, minute: int) -> bool:
	encounter_id = _case_id(encounter_id)
	var entry: Dictionary = data.cases.get(encounter_id, {})
	if entry.is_empty() or entry.status != "open" or entry.search != "identified" or data.active != "" or not data.prison.is_empty():
		return false
	if officer != entry.sighting.officer or suspect != entry.sighting.suspect or minute < int(entry.activity_minute):
		return false
	data.detentions[encounter_id] = {
		"id": encounter_id, "suspect": suspect, "officer": officer, "state": "held", "since": minute,
		"until": minute + DETENTION_MINUTES, "consent": {}, "release": {},
	}
	entry.status = "detained"
	entry.search = "inactive"
	entry.activity_minute = minute
	data.active = encounter_id
	if suspect == "hero":
		data.ever_detained = true
	return true


func detention_record(encounter_id: String) -> Dictionary:
	encounter_id = _case_id(encounter_id)
	var entry: Dictionary = data.detentions.get(encounter_id, {})
	return entry.duplicate(true)


func request_bail_consent(encounter_id: String, owner: String, item_id: String, agreed: bool, minute: int) -> bool:
	encounter_id = _case_id(encounter_id)
	var detention := _active_detention(encounter_id, minute)
	if detention.is_empty() or is_fatal_case(encounter_id) or detention.suspect != "hero" or not detention.consent.is_empty():
		return false
	if owner != EARRINGS_OWNER or item_id != EARRINGS_ID:
		return false
	detention.consent = {"owner": owner, "item_id": item_id, "agreed": agreed, "minute": minute}
	return true


func bail_status(encounter_id: String, item_id: String, minute: int) -> String:
	encounter_id = _case_id(encounter_id)
	var detention := _active_detention(encounter_id, minute)
	if detention.is_empty() or is_fatal_case(encounter_id) or detention.suspect != "hero":
		return "inactive"
	if item_id != EARRINGS_ID:
		return "invalid_item"
	if detention.consent.is_empty() or minute < int(detention.consent.minute):
		return "need_consent"
	if not detention.consent.agreed:
		return "refused"
	var inventory := _earrings_inventory()
	if inventory.is_empty():
		return "missing"
	if inventory.earrings == "pawnshop":
		return "pawned"
	if inventory.earrings not in ["apartment", "hero"]:
		return "unavailable"
	return "ready"


func release_with_earrings(encounter_id: String, item_id: String, minute: int) -> bool:
	encounter_id = _case_id(encounter_id)
	if bail_status(encounter_id, item_id, minute) != "ready" or data.pledges.has(encounter_id):
		return false
	var inventory := _earrings_inventory()
	data.pledges[encounter_id] = {
		"id": item_id, "owner": EARRINGS_OWNER, "from": inventory.earrings,
		"holder": PLEDGE_LOCATION, "minute": minute, "return_after": minute + PLEDGE_HOLD_MINUTES,
	}
	inventory.earrings = PLEDGE_LOCATION
	_release(encounter_id, "earrings", minute)
	return true


func return_earrings(encounter_id: String, owner: String, item_id: String, minute: int) -> bool:
	encounter_id = _case_id(encounter_id)
	var pledge: Dictionary = data.pledges.get(encounter_id, {})
	var inventory := _earrings_inventory()
	if pledge.is_empty() or inventory.is_empty() or inventory.earrings != PLEDGE_LOCATION:
		return false
	if pledge.holder != PLEDGE_LOCATION or owner != pledge.owner or item_id != pledge.id or minute < int(pledge.return_after):
		return false
	pledge.holder = owner
	pledge.returned = minute
	inventory.earrings = "apartment"
	return true


func is_fatal_case(encounter_id: String) -> bool:
	return data.cases.get(_case_id(encounter_id), {}).get("kind", "fight") == "fatal"


func sentence_remaining(now := -1) -> int:
	if data.prison.is_empty():
		return 0
	return maxi(0, int(data.prison.release_unix) - _real_now(now))


func end_life(minute: int, cause: String) -> bool:
	if not data.death.is_empty() or not data.prison.is_empty() or minute < 0 or cause.is_empty():
		return false
	data.death = {"minute": minute, "cause": cause}
	return true


# The playable term and the offline countdown are alternative ways to
# serve this same case. Only gameplay can shorten the in-world sentence.
func play_term(minute:int,credit:int) -> bool:
	if data.prison.is_empty():
		return false
	var record:Dictionary=data.prison
	var file:=str(record.case)
	var entry:Dictionary=data.cases.get(file,{})
	if entry.get("status","")!="sentenced" or file!=str(data.active):
		return false
	var early:=clampi(credit,0,SENTENCE_GAME_MINUTES-1)
	record.game_until=maxi(minute+1,int(record.game_until)-early)
	entry.sentence.credit=early
	entry.sentence.game_until=record.game_until
	entry.sentence.played=true
	return advance(minute,0,int(record.release_unix))


func advance(minute: int, qualified_settlements := 0, now := -1) -> bool:
	if not data.prison.is_empty():
		if sentence_remaining(now) > 0:
			return false
		var served: Dictionary = data.prison
		var served_case: String = served.case
		var served_minute := maxi(minute, int(served.game_until))
		_release(served_case, "served", served_minute)
		var entry: Dictionary = data.cases[served_case]
		entry.status = "served"
		entry.sentence.served_minute = served_minute
		data.prison = {}
		return true
	var encounter_id: String = data.active
	if encounter_id.is_empty():
		return false
	var detention: Dictionary = data.detentions[encounter_id]
	if minute < int(detention.until):
		return false
	var due := int(detention.until)
	if is_fatal_case(encounter_id):
		_try_fatal_case(encounter_id, due, qualified_settlements, _real_now(now))
	else:
		_release(encounter_id, "time", due)
	return true


func _try_fatal_case(encounter_id: String, minute: int, qualified_settlements: int, now: int) -> void:
	var entry: Dictionary = data.cases[encounter_id]
	var detention: Dictionary = data.detentions[encounter_id]
	var roll := _roll([int(data.seed), "trial", entry.encounter, entry.victim])
	var convicted := roll < CONVICTION_PERCENT
	var prison: bool = convicted and detention.suspect == "hero"
	entry.trial = {"minute": minute, "roll": roll, "verdict": "convicted" if convicted else "acquitted",
		"qualified_settlements": qualified_settlements, "prison": prison}
	if not prison:
		_release(encounter_id, "trial", minute)
	entry.status = "sentenced" if convicted else "acquitted"
	if prison:
		detention.state = "sentenced"
		entry.activity_minute = minute
		entry.sentence = {"since_unix": now, "release_unix": now + SENTENCE_SECONDS,
			"game_until": minute + SENTENCE_GAME_MINUTES}
		data.prison = entry.sentence.duplicate()
		data.prison.case = encounter_id


func _real_now(now: int) -> int:
	return now if now >= 0 else int(Time.get_unix_time_from_system())


func _roll(parts: Array) -> int:
	var digest := JSON.stringify(parts).sha256_text()
	return floori(float(digest.substr(0, 8).hex_to_int()) * (100.0 / 4294967296.0))


func _case_id(key: String) -> String:
	if data.events.has(key):
		return key
	var victims: Dictionary = data.encounters.get(key, {})
	return str(victims.values()[0]) if victims.size() == 1 else ""


func _index_event(encounter: String, victim: String, key: String) -> void:
	var victims: Dictionary = data.encounters.get_or_add(encounter, {})
	victims[victim] = key


func _index_events() -> void:
	for old_key in data.events.keys():
		var event: Dictionary = data.events[old_key]
		var encounter: String = event.get("encounter", old_key)
		var key := incident_id(encounter, event.victim)
		if key != old_key:
			event["id"] = key
			event["encounter"] = encounter
			data.events.erase(old_key)
			data.events[key] = event
			for call in event.calls.values():
				call["id"] = key
			_migrate_case(old_key, key, encounter)
		_index_event(encounter, event.victim, key)


func _migrate_case(old_key: String, key: String, encounter: String) -> void:
	for table in ["cases", "detentions", "pledges"]:
		var records: Dictionary = data[table]
		if not records.has(old_key):
			continue
		var entry: Dictionary = records[old_key]
		records.erase(old_key)
		records[key] = entry
		if table != "pledges":
			entry.id = key
		if table == "cases":
			entry.encounter = encounter
			for statement in entry.statements.values():
				statement["id"] = key
	if data.active == old_key:
		data.active = key


func _known_fields(description: Variant) -> Dictionary:
	if description is String:
		return {"appearance": description.strip_edges()} if not description.strip_edges().is_empty() else {}
	var result: Dictionary = {}
	if description is Dictionary:
		for field in KNOWN_FIELDS:
			var detail: Variant = description.get(field, "")
			if detail is String and not detail.strip_edges().is_empty():
				result[field] = detail.strip_edges()
	return result


func _may_report(event: Dictionary, source: String, minute: int) -> bool:
	return not event.is_empty() and minute >= int(event.minute) and event.observations.has(source) \
		and (event.victim != source or event.will_report)


func _update_search(entry: Dictionary) -> void:
	var details := {}
	for field in KNOWN_FIELDS:
		details[field] = []
	for statement in entry.statements.values():
		for field in statement.description:
			if statement.description[field] not in details[field]:
				details[field].append(statement.description[field])
	entry.known = details
	if entry.status != "open" or not entry.sighting.is_empty():
		return
	entry.suspect = str(details.identity[0]) if details.identity.size() == 1 else ""
	if entry.suspect != "":
		entry.search = "named"
	elif not details.appearance.is_empty():
		entry.search = "description"
	elif not details.site.is_empty():
		entry.search = "area"
	else:
		entry.search = "pending"


func _active_detention(encounter_id: String, minute: int) -> Dictionary:
	if encounter_id.is_empty() or data.active != encounter_id:
		return {}
	var detention: Dictionary = data.detentions[encounter_id]
	return detention if minute >= int(detention.since) and minute < int(detention.until) else {}


func _earrings_inventory() -> Dictionary:
	var inventory: Dictionary = state.get("regional_missions", {})
	if not inventory.has("earrings") or inventory.get("earrings_owner", EARRINGS_OWNER) != EARRINGS_OWNER:
		return {}
	if inventory.get("earrings_id", EARRINGS_ID) != EARRINGS_ID:
		return {}
	return inventory


func _release(encounter_id: String, mode: String, minute: int) -> void:
	var detention: Dictionary = data.detentions[encounter_id]
	detention.state = "released"
	detention.release = {"mode": mode, "minute": minute}
	var entry: Dictionary = data.cases[encounter_id]
	entry.status = "released"
	entry.activity_minute = minute
	data.active = ""
