extends RefCounted

const Population = preload("res://sim/population.gd")
const MAYOR_SETTLEMENT := "bereg"
const REQUIRED_ACTS := 2
const REFUSAL_SCORE := 3
const CIRCLES := ["commerce", "neighbors", "gathering"]
const WEIGHTS := {
	"walkout": 3, "broken_promise": 3, "unreturned_item": 3, "unpaid_tab": 3,
	"paid": 0, "repaid": 0,
}
const COMMON_PLACES := [
	["yard", "Двор", false],
	["taxi_stand", "Стоянка такси", true],
	["toilet", "Общественный туалет", true],
	["shelter", "Лесная палатка", false],
]
const SHARED_SITES := [
	["shop", "Продуктовая лавка", true],
	["canteen", "Столовая", true],
	["workshop", "Мастерская", true],
]
const NAMED_SITES := {
	"brod": [["do_poluchki", "До получки", true], ["market", "Городской рынок", true], ["garage", "Гаражи на Садовой", true]],
	"yar": [["pier_cafe", "Пирсовая закусочная", true], ["fish_market", "Рыбный рынок", true], ["sawmill", "Лесопилка", true]],
	"plyos": [["guesthouse", "Лыжная гостиница", true], ["banya", "Баня на перевале", true], ["depot", "Автовокзал", true]],
	"tumannyi_log": [["parts", "Рынок запчастей", true], ["garages", "Гаражный ряд", true], ["canal_cafe", "Кафе у канала", true]],
	"bereg": [["hotel", "Гостиница у моря", true], ["club", "Клуб на набережной", true], ["food_court", "Фудкорт", true],
		["mayor_office", "Мэрия Куниса", false], ["old_brewery", "Старая варка", true], ["pier_brewery", "Пивоварня у пирса", true]],
}

var data: Dictionary
var state: Dictionary
var locations: Dictionary = {}

func _init(shared: Dictionary) -> void:
	state = shared
	data = state.get_or_add("reputation", {})
	data.get_or_add("reports", [])
	data.get_or_add("decisions", {})
	data.get_or_add("refusals", {})
	data.get_or_add("circles", {})
	data.get_or_add("qualified", {})
	data.get_or_add("final", {})
	if not data.final.is_empty():
		data.final.get_or_add("evaded_capture", _evaded_capture())
	data.get_or_add("authored_sites", {})
	for row in Population.ATLAS:
		locations[row[0]] = {"name": row[1], "x": row[2], "z": row[3]}

func sites_in(settlement: String) -> Array:
	if not locations.has(settlement):
		return []
	return (NAMED_SITES.get(settlement, SHARED_SITES) + COMMON_PLACES + data.authored_sites.get(settlement, {}).values()).duplicate(true)


func register_site(settlement: String, id: String, title: String) -> void:
	if locations.has(settlement) and not id.is_empty() and not title.is_empty():
		var places: Dictionary = data.authored_sites.get_or_add(settlement, {})
		places.get_or_add(id, [id, title, true])

func record(settlement: String, site: String, observer: String, kind: String, incident: String,
		source: String = "witness", origin: String = "", channel: String = "", cause: String = "") -> bool:
	if _site_info(settlement, site).is_empty() or observer.is_empty() or incident.is_empty() or not WEIGHTS.has(kind):
		return false
	if source not in ["witness", "rumor"] or (source == "rumor" and (origin.is_empty() or origin == observer)):
		return false
	var origin_report: Dictionary = {}
	var place := _site_key(settlement, site)
	for report in data.reports:
		if report.incident != incident or report.kind != kind:
			continue
		if report.place == place and report.observer == observer and report.source == source:
			return false
		if report.observer == origin:
			origin_report = report
	if source == "rumor" and origin_report.is_empty():
		return false
	data.reports.append({
		"place": place, "observer": observer, "source": source,
		"origin": origin if source == "rumor" else observer,
		"kind": kind, "incident": incident, "minute": _minute(), "day": int(state.get("day", 1)),
		"channel": channel if not channel.is_empty() else ("conversation" if source == "rumor" else "present"),
		"cause": origin_report.get("cause", cause),
	})
	_qualify(settlement)
	return true

func inform_circle(settlement: String, circle: String, resident: String, incident: String,
		channel: String = "conversation") -> bool:
	if not locations.has(settlement) or circle not in CIRCLES or resident.is_empty():
		return false
	var known: Dictionary = {}
	for report in data.reports:
		if report.observer == resident and report.incident == incident and int(WEIGHTS[report.kind]) > 0:
			if str(report.place).begins_with(settlement + "/"):
				known = report
				break
	if known.is_empty():
		return false
	var settlement_circles: Dictionary = data.circles.get_or_add(settlement, {})
	var history: Dictionary = settlement_circles.get_or_add(incident, {})
	if history.has(circle):
		return false
	for testimony in history.values():
		if testimony.resident == resident:
			return false
	history[circle] = {
		"resident": resident, "incident": incident, "channel": known.get("channel", channel),
		"from": known.origin, "source": known.source, "minute": _minute(),
	}
	_qualify(settlement)
	return true

func decide(settlement: String, site: String, provider: String) -> bool:
	if _site_info(settlement, site).is_empty() or provider.is_empty():
		return false
	var place := _site_key(settlement, site)
	if data.decisions.has(place):
		return false
	var metrics := _metrics(place, provider)
	if int(metrics.score) < REFUSAL_SCORE:
		return false
	var basis: Dictionary = metrics.basis
	data.decisions[place] = {
		"provider": provider, "incident": basis.incident, "kind": basis.kind,
		"source": basis.source, "origin": basis.origin, "minute": _minute(),
		"cause": basis.get("cause", ""), "revealed": false,
	}
	return true

func reveal(settlement: String, site: String, observer: String, channel: String) -> bool:
	var place := _site_key(settlement, site)
	if observer.is_empty() or channel not in ["refusal", "warning", "reliable_message"]:
		return false
	if not data.decisions.has(place) or data.decisions[place].revealed:
		return false
	data.decisions[place].revealed = true
	data.decisions[place].reveal_channel = channel
	data.decisions[place].revealed_by = observer
	return true

func request_credit(settlement: String, site: String, provider: String, recognized: bool = false) -> Dictionary:
	var info := _site_info(settlement, site)
	if info.is_empty() or provider.is_empty():
		return {"allowed": false, "score": 0, "status": "unknown", "reason": "unknown_site", "recorded": false}
	var place := _site_key(settlement, site)
	var metrics := _metrics(place, provider)
	decide(settlement, site, provider)
	var decision: Dictionary = data.decisions.get(place, {})
	if decision.is_empty() and data.qualified.has(settlement) and (recognized or not metrics.basis.is_empty()):
		decision = {
			"provider": provider, "incident": data.qualified[settlement].story,
			"source": "settlement", "origin": provider, "minute": _minute(), "revealed": false,
			"cause": "Местные договорились обслуживать знакомых с этой историей по предоплате.",
		}
		data.decisions[place] = decision
	var refused: bool = not decision.is_empty()
	var recorded: bool = refused and not data.refusals.has(place)
	var context: Dictionary = {}
	if refused:
		reveal(settlement, site, provider, "refusal")
		context = {"settlement": settlement, "site": site, "provider": provider, "minute": _minute()}
		if recorded:
			data.refusals[place] = context.duplicate()
		if bool(info[2]):
			_qualify(settlement, context)
	var reason := "eligible"
	if refused:
		match decision.source:
			"witness":
				reason = "seen" if decision.provider == provider else "decision"
			"rumor":
				reason = "rumor"
			_:
				reason = "settlement"
	return {
		"allowed": not refused, "score": metrics.score, "status": site_status(settlement, site),
		"reason": reason, "recorded": recorded, "cause": decision.get("cause", ""),
	}

func site_status(settlement: String, site: String) -> String:
	if _site_info(settlement, site).is_empty():
		return "unknown"
	var decision: Dictionary = data.decisions.get(_site_key(settlement, site), {})
	return "red" if decision.get("revealed", false) else "neutral"

func map() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for settlement in locations:
		var locations_sites: Array[Dictionary] = []
		var red_sites: int = 0
		var details := _criteria(settlement)
		for row in sites_in(settlement):
			var key := _site_key(settlement, str(row[0]))
			var status := site_status(settlement, str(row[0]))
			var decision: Dictionary = data.decisions.get(key, {})
			locations_sites.append({
				"id": row[0], "name": row[1], "status": status,
				"cause": decision.get("cause", "") if status == "red" else "",
				"provider": decision.get("revealed_by", decision.get("provider", "")) if status == "red" else "",
				"incident": decision.get("incident", "") if status == "red" else "",
			})
			if status == "red":
				red_sites += 1
		var location: Dictionary = locations[settlement]
		result.append({
			"id": settlement, "name": location.name, "x": location.x, "z": location.z,
			"status": "red" if data.qualified.has(settlement) else ("warning" if red_sites > 0 else "neutral"),
			"red_sites": red_sites, "sites": locations_sites, "required_sites": 1,
			"acts": details.acts.size(), "required_acts": REQUIRED_ACTS, "circles": details.circles,
			"refused": not details.refusal.is_empty(),
			"special_pending": settlement == MAYOR_SETTLEMENT and not _mayor_condition(),
		})
	return result

func atlas_title() -> String:
	return "Чёртовость %d%%  ·  %d/%d поселений" % [roundi(100.0 * count() / locations.size()), count(), locations.size()]


func atlas_marks() -> Dictionary:
	var marks := {}
	for entry: Dictionary in map():
		marks[entry.id] = entry.status
	return marks


func local_requirements_met(settlement: String) -> bool:
	var details := _criteria(settlement)
	return details.acts.size() >= REQUIRED_ACTS and not details.refusal.is_empty() and not details.story.is_empty()

func count() -> int:
	return data.qualified.size()

func won() -> bool:
	return not data.final.is_empty()

func win_scene() -> Dictionary:
	return data.final.duplicate()

func denied_greeting(settlement: String, resident: String) -> bool:
	if not data.qualified.has(settlement):
		return false
	var story: String = data.qualified[settlement].story
	for report in data.reports:
		if report.observer == resident and report.incident == story and str(report.place).begins_with(settlement + "/"):
			return true
	return false

func _qualify(settlement: String, active_refusal: Dictionary = {}) -> void:
	if data.qualified.has(settlement):
		return
	if settlement == MAYOR_SETTLEMENT and not _mayor_condition():
		return
	var details := _criteria(settlement)
	if details.acts.size() < REQUIRED_ACTS or details.refusal.is_empty() or details.story.is_empty():
		return
	var last_settlement: bool = count() == locations.size() - 1
	if last_settlement and active_refusal.is_empty():
		return
	data.qualified[settlement] = {
		"acts": details.acts, "story": details.story,
		"refusal": active_refusal if not active_refusal.is_empty() else details.refusal, "minute": _minute(),
	}
	if last_settlement:
		data.final = active_refusal.duplicate()
		data.final.evaded_capture = _evaded_capture()

func _evaded_capture() -> bool:
	return not bool(state.get("incidents", {}).get("ever_detained", false)) and not bool(state.get("campaign", {}).get("caught", false))

func _mayor_condition() -> bool:
	return bool(state.get("mayor", {}).get("betrayed", false))

func _criteria(settlement: String) -> Dictionary:
	var acts: Dictionary = {}
	var used_incidents: Dictionary = {}
	var local_incidents: Dictionary = {}
	for report in data.reports:
		if report.source != "witness" or int(WEIGHTS[report.kind]) <= 0 or not str(report.place).begins_with(settlement + "/"):
			continue
		local_incidents[report.incident] = true
		if not used_incidents.has(report.incident) and not acts.has(report.kind):
			acts[report.kind] = report.incident
			used_incidents[report.incident] = true
	var refusal: Dictionary = {}
	for row in sites_in(settlement):
		var place := _site_key(settlement, str(row[0]))
		if bool(row[2]) and data.refusals.has(place):
			refusal = data.refusals[place]
			break
	var story := ""
	var fullest: Dictionary = {}
	var groups: Dictionary = data.circles.get(settlement, {})
	for incident in groups:
		var circle_reports: Dictionary = groups[incident]
		if circle_reports.size() > fullest.size():
			fullest = circle_reports
		if circle_reports.size() == CIRCLES.size() and local_incidents.has(incident):
			story = incident
			break
	return {"acts": acts, "refusal": refusal, "story": story, "circles": fullest.duplicate(true)}

func _site_key(settlement: String, site: String) -> String:
	return settlement + "/" + site

func _site_info(settlement: String, site: String) -> Array:
	for row in sites_in(settlement):
		if row[0] == site:
			return row
	return []

func _metrics(place: String, provider: String) -> Dictionary:
	var incidents: Dictionary = {}
	var basis: Dictionary = {}
	for report in data.reports:
		if report.place != place or report.observer != provider:
			continue
		var weight: int = int(WEIGHTS[report.kind])
		if weight <= 0:
			continue
		if report.source == "rumor":
			weight = 1
		if weight > int(incidents.get(report.incident, 0)):
			incidents[report.incident] = weight
			basis = report
	var score: int = 0
	for value in incidents.values():
		score += int(value)
	return {"score": score, "basis": basis}

func _minute() -> int:
	return int(state.get("minute", 0))
