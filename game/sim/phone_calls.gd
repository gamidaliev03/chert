extends RefCounted

const Ledger = preload("res://sim/ledger.gd")
const Dinner = preload("res://sim/dinner.gd")

const REMINDER_MINUTES := 60
const RING_MINUTES := 12
const SEARCH_MISSES := 2
const NAMES := {
	"lida": "Лида", "sanya": "Санёк", "timur": "Тимур", "mikhailych": "Михалыч",
	"valentina": "Валентина", "mfo": "БыстроГрош у Борьки", "bank": "Золотой Телец",
	"driver_kostya": "Костик", "rita": "Рита Шестакова", "lekha": "Лёха", "olya": "Оля", "petrovich": "Петрович", "tolya": "Толя с подстанции", "brod_dispatch": "Диспетчерская подстанции",
}
const DISPLAY := {
	"home": "Домашний адрес", "last_seen": "Последнее известное место",
}

var ledger: Ledger
var shared: Dictionary
var state: Dictionary

func _init(data: Dictionary) -> void:
	shared = data
	ledger = Ledger.new(shared)
	state = shared.get_or_add("phone_calls", {
		"minute": int(shared.get("minute", 0)), "serial": 0, "contacts": {},
		"debts": {}, "notices": [], "history": [], "queue": [], "ringing": {}, "leads": {},
	})

func advance(absolute_minute: int) -> void:
	if absolute_minute < int(state.minute):
		return
	state.minute = absolute_minute
	_synchronize()
	var ringing: Dictionary = state.ringing
	if not ringing.is_empty() and int(state.debts[ringing.obligation].amount) == 0:
		_complete("paid")
	elif not ringing.is_empty() and absolute_minute >= int(ringing.expires):
		_complete("ignored", int(ringing.expires))
	state.queue = state.queue.filter(func(waiting: Dictionary) -> bool:
		var debt: Dictionary = state.debts[waiting.obligation]
		return int(debt.amount) > 0 and (not waiting.get("reminder", false)
			or absolute_minute + RING_MINUTES <= int(debt.due)))
	for id in state.debts:
		var debt: Dictionary = state.debts[id]
		if int(debt.amount) == 0:
			continue
		if not debt.warned and absolute_minute >= int(debt.due) - REMINDER_MINUTES:
			debt.warned = true
			state.notices.append({
				"kind": "deadline", "obligation": id, "creditor": debt.creditor,
				"amount": int(debt.amount), "due": int(debt.due), "created_at": absolute_minute,
			})
			if absolute_minute + RING_MINUTES <= int(debt.due):
				_enqueue(debt, true)
		if absolute_minute >= int(debt.call_at):
			_enqueue(debt)
		_update_search(debt)
	_promote()

func active() -> Dictionary:
	if state.ringing.is_empty():
		return {}
	var call: Dictionary = state.ringing.duplicate()
	var debt: Dictionary = state.debts[call.obligation]
	call.amount = int(debt.amount)
	call.due = int(debt.due)
	call.name = _name(str(call.creditor))
	return call

func answer(choice: String = "listen") -> Dictionary:
	if state.ringing.is_empty() or choice not in ["listen", "tunnel", "promise", "quarter"]:
		return {}
	var call := active()
	var debt: Dictionary = state.debts[call.obligation]
	var result := "answered"
	var defer: int = 360
	match choice:
		"tunnel":
			if debt.delayed:
				return {}
			debt.delayed = true
			var roll := RandomNumberGenerator.new()
			roll.seed = int(shared.get("population_seed", 2451)) + str(debt.id).hash()
			var convinced := roll.randi_range(0, 1) == 1
			result = "deferred" if convinced else "no_delay"
			defer = 240 if convinced else 60
		"promise":
			if debt.delayed:
				return {}
			debt.delayed = true
			var relation: Dictionary = shared.get("relations", {}).get(debt.creditor, {})
			var trusted: bool = int(relation.get("trust", 0)) >= 10 and not shared.get("personal_distrust", {}).has(debt.creditor)
			result = "deferred" if trusted else "no_delay"
			defer = 240 if trusted else 60
		"quarter":
			var payment := ceili(float(debt.amount) / 4.0)
			if not _partial_payment(debt, payment):
				return {}
			result = "part_paid"
	_complete(result, -1, defer)
	_promote()
	call.result = result
	call.balance = int(debt.amount)
	call.next_call = int(debt.call_at)
	return call

func reject() -> Dictionary:
	return _dismiss("rejected")

func ignore() -> Dictionary:
	return _dismiss("ignored")

func contacts() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for contact in state.contacts.values():
		result.append(contact.duplicate(true))
	return result

func registry() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for debt in state.debts.values():
		var view: Dictionary = debt.duplicate(true)
		view.name = _name(str(debt.creditor))
		var contract: Dictionary = ledger.state.contracts.get(debt.id, {})
		view.meeting = contract.get("meeting", contract.get("site", ""))
		# Older taxi contracts stored the creditor as the venue; the trip still records the actual stop.
		if view.meeting == "driver_kostya":
			for trip: Dictionary in shared.get("taxi_calls", {}).get("history", []):
				if trip.get("contract", "") == debt.id:
					view.meeting = trip.actual
					break
		if debt.kind == "restaurant":
			view.meeting = _dinner_event(str(debt.creditor)).get("where", "do_poluchki")
		view.overdue = int(debt.amount) > 0 and int(state.minute) > int(debt.due)
		result.append(view)
	return result

func notifications() -> Array:
	return state.notices.duplicate(true)

func history() -> Array:
	return state.history.duplicate(true)

func searches() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for debt in state.debts.values():
		if not debt.search.is_empty() and int(debt.amount) > 0:
			found.append(debt.search.duplicate(true))
	return found

func remember_where(creditor: String, place: String, source: String, kind: String = "last_seen", position: Array = []) -> bool:
	if creditor.is_empty() or place.is_empty() or source.is_empty() or not DISPLAY.has(kind):
		return false
	var sighting := {"place": place, "source": source, "kind": kind, "seen_at": int(state.minute)}
	if position.size() == 3:
		sighting.at = position.duplicate()
	var previous: Dictionary = state.leads.get(creditor, {})
	if previous.get("kind") == "home" and kind != "home":
		previous.latest = sighting
	else:
		state.leads[creditor] = sighting
	return true

func queued() -> Array:
	return state.queue.duplicate(true)

func _dismiss(result: String) -> Dictionary:
	var call := active()
	if call.is_empty():
		return {}
	_complete(result)
	var debt: Dictionary = state.debts[call.obligation]
	_update_search(debt)
	_promote()
	call.result = result
	call.next_call = int(debt.call_at)
	return call

func _partial_payment(debt: Dictionary, payment: int) -> bool:
	if payment < 1:
		return false
	if debt.kind == "contract":
		if ledger.repay(str(debt.id), "hero", payment, int(state.minute)) <= 0:
			return false
		debt.amount = ledger.amount_due(str(debt.id), int(state.minute))
		return true
	var dinner := Dinner.new()
	dinner.state = shared
	if not dinner.apply("repay", str(payment)):
		return false
	debt.amount = int(shared.get("debt", 0))
	return true

func _synchronize() -> void:
	var present: Dictionary = {}
	for contract in ledger.state.contracts.values():
		var borrower: String = contract.borrower
		if borrower != "hero" and contract.guarantor != "hero":
			continue
		var id: String = contract.id
		var creditor: String = contract.lender
		var amount := ledger.amount_due(id, int(state.minute))
		present[id] = true
		_sync_debt(id, creditor, amount, int(contract.due), "contract", int(contract.issued))
		var site: String = contract.get("site", "")
		if not site.is_empty() and not state.leads.has(creditor):
			state.leads[creditor] = {"place": site, "source": creditor, "kind": "last_seen", "seen_at": int(contract.issued)}
		if borrower != "hero":
			_contact(borrower, int(contract.issued))
	var dinner_amount := int(shared.get("debt", 0))
	var dinner_creditor: String = shared.get("creditor", "")
	if dinner_amount > 0 and not dinner_creditor.is_empty():
		var event := _dinner_event(dinner_creditor)
		var issued := int(state.minute)
		if not event.is_empty():
			issued = int(event.minute)
			if issued < 1440 and int(event.day) > 1:
				issued += (int(event.day) - 1) * 1440
		var dinner_id := "meal-%s-%d" % [dinner_creditor, int(event.get("id", 0))]
		var existing: Dictionary = state.debts.get(dinner_id, {})
		var due := int(existing.get("due", issued + 2880))
		present[dinner_id] = true
		_sync_debt(dinner_id, dinner_creditor, dinner_amount, due, "restaurant", issued)
		if not event.is_empty() and not state.leads.has(dinner_creditor):
			state.leads[dinner_creditor] = {"place": event.where, "source": dinner_creditor, "kind": "last_seen", "seen_at": issued}
	for id in state.debts:
		if not present.has(id):
			state.debts[id].amount = 0

func _sync_debt(id: String, creditor: String, amount: int, due: int, kind: String, issued: int) -> void:
	_contact(creditor, issued)
	var books: Dictionary = shared.get_or_add("npc_phone_contacts", {})
	var book: Dictionary = books.get_or_add(creditor, {})
	book.get_or_add("hero", {"known_since": issued, "source": id})
	var tracked: Dictionary = state.debts.get_or_add(id, {
		"id": id, "creditor": creditor, "due": due, "call_at": due, "kind": kind,
		"issued": issued, "amount": amount, "warned": false, "misses": 0,
		"attempts": 0, "delayed": false, "search": {},
	})
	if int(tracked.due) != due:
		tracked.call_at = maxi(due, int(tracked.call_at))
		tracked.due = due
	tracked.amount = amount
	if amount <= 0:
		tracked.search = {}

func _dinner_event(creditor: String) -> Dictionary:
	var events: Array = shared.get("events", [])
	for index in range(events.size() - 1, -1, -1):
		var event: Dictionary = events[index]
		if event.kind == "owed" and event.details.creditor == creditor:
			return event
	return {}

func _contact(person: String, minute: int) -> void:
	var contact: Dictionary = state.contacts.get_or_add(person, {"id": person, "known_since": minute})
	contact.name = _name(person)

func _name(person: String) -> String:
	if shared.get("npc_phone_names", {}).has(person):
		return str(shared.npc_phone_names[person])
	for town: Dictionary in shared.get("reputation", {}).get("authored_sites", {}).values():
		if town.has(person):
			return str(town[person][1])
	return str(NAMES.get(person, person))

func _enqueue(debt: Dictionary, reminder := false) -> void:
	if state.ringing.get("obligation") == debt.id:
		return
	for waiting in state.queue:
		if waiting.obligation == debt.id:
			return
	state.serial += 1
	state.queue.append({"id": int(state.serial), "obligation": debt.id, "creditor": debt.creditor,
		"queued_at": int(state.minute), "reminder": reminder})

func _promote() -> void:
	if not state.ringing.is_empty():
		return
	while not state.queue.is_empty():
		var call: Dictionary = state.queue.pop_front()
		var debt: Dictionary = state.debts[call.obligation]
		if int(debt.amount) <= 0:
			continue
		var reminder: bool = call.get("reminder", false)
		if reminder and int(state.minute) + RING_MINUTES > int(debt.due):
			continue
		call.rings_at = int(state.minute)
		call.expires = int(state.minute) + RING_MINUTES
		state.ringing = call
		if not reminder:
			debt.attempts += 1
		return

func _complete(result: String, when: int = -1, override_delay: int = -1) -> void:
	var call := active()
	var at := int(state.minute) if when < 0 else when
	var debt: Dictionary = state.debts[call.obligation]
	if not call.get("reminder", false):
		var delay := 360 if override_delay < 0 else override_delay
		match result:
			"rejected":
				delay = 45
			"ignored":
				delay = 90
		if result in ["rejected", "ignored"]:
			debt.misses += 1
		else:
			debt.misses = 0
			debt.search = {}
		debt.call_at = at + delay
	call.result = result
	call.closed_at = at
	state.history.append(call)
	state.ringing = {}

func _update_search(debt: Dictionary) -> void:
	if int(debt.misses) < SEARCH_MISSES or int(debt.amount) <= 0:
		return
	var search: Dictionary = debt.search
	var registered: Dictionary = state.leads.get(debt.creditor, {})
	var recent: Dictionary = registered.get("latest", {})
	var lead: Dictionary = recent if not recent.is_empty() and int(state.minute) - int(recent.seen_at) <= 180 else registered
	if lead.is_empty() or (lead.get("kind") == "last_seen" and int(state.minute) - int(lead.seen_at) > 4320):
		if search.is_empty():
			debt.search = {"phase": "no_lead", "place": "", "creditor": debt.creditor, "obligation": debt.id}
		return
	var updated := int(lead.seen_at) > int(search.get("lead_at", -1))
	var same_minute := int(lead.seen_at) == int(search.get("lead_at", -1))
	var new_position: bool = lead.place != search.get("place", "") or lead.get("at", []) != search.get("at", [])
	if search.is_empty() or search.phase == "no_lead" or updated or (same_minute and new_position):
		search = {"phase": "en_route", "place": lead.place, "source": lead.source, "kind": lead.kind,
			"creditor": debt.creditor, "obligation": debt.id, "started": int(state.minute), "lead_at": int(lead.seen_at)}
		if lead.has("at"):
			search.at = lead.at.duplicate()
		debt.search = search
	var elapsed := int(state.minute) - int(search.started)
	if elapsed >= 60:
		search.phase = "lost"
	elif elapsed >= 25:
		search.phase = "checking"
