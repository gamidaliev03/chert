extends RefCounted

const Population := preload("res://sim/population.gd")
const DESTINATIONS := {"brod": "yar", "yar": "plyos", "plyos": "tumannyi_log", "tumannyi_log": "bereg", "bereg": "brod"}
const TROUBLE := {
	"walkout": "про счёт, который ты оставил на столе",
	"unpaid_tab": "про неоплаченный счёт",
	"broken_promise": "про обещание вернуться, которое ты не сдержал",
	"unreturned_item": "про чужую вещь, которую ты не вернул",
	"short_share": "про чужую долю, которую ты оставил себе",
}
const LOCAL_LINES := {
	"brod": "До Садовой по тротуару вдоль скорой, там под колёса не полезешь.",
	"yar": "У рыбацкого моста по настилу держись середины, край после ледохода гуляет.",
	"plyos": "На перевале в горку не режь, автобус там и в сухую погоду буксует.",
	"tumannyi_log": "Узкоколейку слышно с рынка. Если гудит, жди у насыпи, не перебегай.",
	"bereg": "За пивом к пирсу проще по набережной, ночью у ворот очередь из машин.",
	"lipki": "До огородов иди за баню. По старым доскам через канаву только по одному.",
	"zavodskoe": "К платформе по путям не срезай, у депо есть настил.",
}

var people: Population
var state: Dictionary
var street: Dictionary
var shared: Dictionary


func _init(data: Dictionary, residents: Population) -> void:
	shared = data
	people = residents
	street = shared.get_or_add("street_contacts", {})
	state = shared.get_or_add("intercity_contacts", {"referrals": {}})


func introduce(id: String, at: String, minute: int) -> bool:
	if not people.people.has(id):
		return false
	var contact: Dictionary = street.get_or_add(id, {})
	contact.get_or_add("visits", 0)
	contact.get_or_add("last_help", -1)
	contact.visits = int(contact.visits) + 1
	if contact.has("met"):
		return false
	contact.met = minute
	contact.first_place = at
	people.observe("street_introduction", at, minute, [id], {"visitor": "hero"})
	return true


func recommendation_from(town: String) -> String:
	return str(DESTINATIONS.get(town, ""))


func can_request(town: String) -> bool:
	var target := recommendation_from(town)
	if target.is_empty() or state.referrals.has(town):
		return false
	var completed: Dictionary = shared.get("city_employment", {}).get("completed", {})
	return int(completed.get(town, -1)) >= 0 and street.get(town + ".200", {}).has("met")


func recommend(town: String, minute: int) -> Dictionary:
	if not can_request(town):
		return {}
	var destination := recommendation_from(town)
	var from := town + ".200"
	var to := destination + ".200"
	var place := "employer_" + town
	people.record_meeting(from, to, place, minute, "work_call")
	var account := _report(from, minute)
	var endorsed := account.is_empty()
	if not endorsed:
		people.share(from, to, minute, int(account.event.id))
	var introduction := {"from": from, "to": to, "origin": town, "destination": destination,
		"minute": minute, "endorsed": endorsed, "seat_used": false}
	state.referrals[town] = introduction
	people.observe("job_recommendation" if endorsed else "job_reference_declined", place, minute, [from, to],
		{"speaker": from, "contact": to, "visitor": "hero"})
	return introduction.duplicate()


func received(id: String) -> Dictionary:
	for entry: Dictionary in state.referrals.values():
		if str(entry.to) == id and entry.endorsed:
			return entry.duplicate()
	return {}


func visit_line(id: String, first: bool, minute: int) -> String:
	var news := _report(id, minute, true)
	if not news.is_empty():
		var source := str(people.current_profile(str(news.source)).get("name", "Знакомый"))
		var introduction := "Лично мы ещё не знакомы." if first else "Узнаю тебя."
		return "%s Мне уже рассказали %s. Вот кто рассказал — %s. В долг пока не дам." % [
			introduction, str(TROUBLE[news.event.kind]), source,
		]
	var referred := received(id)
	if not referred.is_empty() and first:
		var source := str(people.current_profile(str(referred.from)).get("name", "Мастер из соседнего города"))
		return "Мы ещё не встречались. Знаю о тебе по рекомендации. Звонили с другой проходной. Вот имя, %s." % source
	return "А, знакомое лицо. Здорово!" if not first else "Здорово. Мы, кажется, раньше не встречались."


func local_line(town: String) -> String:
	if LOCAL_LINES.has(town):
		return str(LOCAL_LINES[town])
	var location: Dictionary = people.records.get(town, {})
	return "У нас ориентир — %s." % str(location.landmark) if location.has("landmark") else ""


func heard_trouble(id: String, minute: int) -> bool:
	return not _report(id, minute, true).is_empty()


func exchange(first: String, second: String, place: String, minute: int) -> bool:
	var changed := people.record_meeting(first, second, place, minute)
	for pair in [[first, second], [second, first]]:
		var news := _report(pair[0], minute)
		if not news.is_empty() and people.share(pair[0], pair[1], minute, int(news.event.id)):
			changed = true
	return changed


func _report(id: String, minute: int, rumor_only := false) -> Dictionary:
	var memories: Array = shared.region_memories.get(id, [])
	var events: Array = shared.region_events
	for index in range(memories.size() - 1, -1, -1):
		var entry: Dictionary = memories[index]
		var event_index := int(entry.event) - 1
		if (event_index < 0 or event_index >= events.size() or minute - int(entry.minute) >= 4320
			or float(entry.confidence) <= 0.4 or (rumor_only and str(entry.source) == id)):
			continue
		var event: Dictionary = events[event_index]
		if TROUBLE.has(event.kind):
			return {"event": event, "source": entry.source}
	return {}
