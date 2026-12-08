extends RefCounted

const SITE := "kiosk_lipki"
const TITLE := "Шаурма «У поворота»"
const TILL := "kiosk_lipki_till"
const SUPPLIER := "kiosk_lipki_supplier"
const PURCHASE := 14000
const PORTIONS := 6
const CRATE := 420
const PRICE := 210
const WAGE := 360
const SLOT := 30
const WORK_END := 22

var campaign
var population
var ledger
var state: Dictionary


func _init(story) -> void:
	campaign = story.campaign
	ledger = campaign.ledger
	population = story.population
	state = campaign.state.get_or_add("rural_kiosk", {})
	if state.is_empty():
		var people: Array[String] = []
		for id: String in population.records.lipki.residents:
			var p: Dictionary = population.people[id]
			if (
				id.begins_with("lipki.")
				and id != "lipki.049"
				and int(p.age) >= 23
				and int(p.age) <= 62
				and not (population.venue_duties.has(id) or p.has("employer") or p.has("road_duty"))
			):
				people.append(id)
		assert(people.size() >= 4)
		state.merge(
			{
				"owned": false,
				"seller": people[0],
				"worker": people[1],
				"customers": people.slice(2, mini(people.size(), 15)),
				"stock": 6,
				"wrapped": false,
				"shift": {},
				"receipts": {},
				"prepared_day": -1,
				"gross": 0,
				"supplies": 0,
				"wages": 0,
				"drawn": 0,
				"last_hire": -1
			}
		)
	campaign.reputation.register_site("lipki", SITE, TITLE)


static func day(minute: int) -> int:
	return floori(minute / 1440.0)


static func weekend(minute: int) -> bool:
	return posmod(day(minute) + 4, 7) >= 5


static func opens(minute: int) -> int:
	return day(minute) * 1440 + (720 if weekend(minute) else 540)


static func closes(minute: int) -> int:
	return day(minute) * 1440 + (1260 if weekend(minute) else 1140)


static func supplier_open(minute: int) -> bool:
	var clock := posmod(minute, 1440)
	return clock >= (600 if weekend(minute) else 420) and clock < (960 if weekend(minute) else 900)


static func guest(s: Dictionary, minute: int) -> Dictionary:
	if s.is_empty() or minute < opens(minute) or minute >= closes(minute):
		return {}
	var t := minute - opens(minute)
	var slot := floori(t / float(SLOT))
	var phase := posmod(t, SLOT)
	if phase > WORK_END:
		return {}
	var roster: Array = s.customers
	var id: String = roster[posmod(day(minute) * 7 + slot, roster.size())]
	var start := opens(minute) + slot * SLOT
	return {"id": id, "key": str(start), "start": start, "phase": phase}


static func worker_at(s: Dictionary, minute: int) -> bool:
	var shift: Dictionary = s.get("shift", {})
	if shift.is_empty():
		return false
	if shift.status == "hired" and minute >= int(shift.start) and minute < int(shift.ends):
		return true
	var local := posmod(minute, 1440)
	return (
		shift.status in ["owed", "cheated"]
		and day(minute) > day(int(shift.start))
		and local >= 720
		and local < 780
	)


static func reservation(shared: Dictionary, id: String, minute: int) -> String:
	var s: Dictionary = shared.get("rural_kiosk", {})
	if s.is_empty():
		return ""
	if not s.owned and id == s.seller and minute >= opens(minute) and minute < closes(minute):
		return SITE
	if id == s.worker and worker_at(s, minute):
		return SITE
	return SITE if guest(s, minute).get("id", "") == id else ""


func _wallet(id: String) -> void:
	ledger.state.wallets.get_or_add(id, int(population.people[id].wallet))


func _memory(kind: String, who: String, now: int, extra: Dictionary = {}) -> void:
	population.observe(kind, SITE, now, [who], extra)


func tick(now: int) -> bool:
	var changed := false
	if not state.owned:
		if int(state.prepared_day) != day(now) and now >= opens(now):
			if state.stock < PORTIONS:
				_wallet(state.seller)
				if ledger.transfer(state.seller, SUPPLIER, CRATE, "kiosk_old_stock"):
					state.stock += PORTIONS
			state.prepared_day = day(now)
			changed = true
		var customer := guest(state, now)
		if not customer.is_empty() and customer.phase >= 8 and _sell(customer, now):
			changed = true
		return changed
	var shift: Dictionary = state.shift
	if shift.is_empty():
		return false
	var contract: Dictionary = ledger.state.contracts[shift.contract]
	if not contract.closed.is_empty() and shift.status in ["owed", "cheated"]:
		shift.status = "paid"
		return true
	if shift.status != "hired":
		return false
	var until := mini(now, int(shift.ends) - 1)
	while int(shift.next) <= until:
		var visit := guest(state, int(shift.next))
		if not visit.is_empty():
			_sell(visit, int(shift.next))
		shift.next = int(shift.next) + SLOT
		changed = true
	if now >= int(shift.ends):
		shift.status = "paid" if not contract.closed.is_empty() else "owed"
		changed = true
	return changed


func buy(now: int) -> bool:
	if state.owned or now < opens(now) or now >= closes(now):
		return false
	_wallet(state.seller)
	if not ledger.transfer("hero", state.seller, PURCHASE, "kiosk_concession"):
		return false
	var old: int = ledger.balance(TILL)
	if old > 0:
		ledger.transfer(TILL, state.seller, old, "kiosk_previous_till")
	state.owned = true
	_memory("kiosk_bought", state.seller, now)
	return true


func restock(now: int) -> bool:
	if not state.owned or not supplier_open(now):
		return false
	if not ledger.transfer("hero", SUPPLIER, CRATE, "kiosk_ingredients"):
		return false
	state.stock += PORTIONS
	state.supplies += CRATE
	return true


func wrap_order(now: int) -> bool:
	if (
		not state.owned
		or now < opens(now)
		or now >= closes(now)
		or state.stock <= 0
		or state.get("wrapped", false)
	):
		return false
	state.stock -= 1
	state.wrapped = true
	return true


func snack(now: int) -> bool:
	if state.owned:
		if not state.get("wrapped", false):
			return false
		state.wrapped = false
		return true
	if now < opens(now) or now >= closes(now) or state.stock <= 0:
		return false
	if not ledger.transfer("hero", TILL, PRICE, "kiosk_own_meal"):
		return false
	state.stock -= 1
	return true


func _sell(visit: Dictionary, now: int) -> bool:
	if (state.stock <= 0 and not state.get("wrapped", false)) or state.receipts.has(visit.key):
		return false
	_wallet(visit.id)
	if not ledger.transfer(visit.id, TILL, PRICE, "kiosk_sale_" + str(visit.key)):
		return false
	if state.get("wrapped", false):
		state.wrapped = false
	else:
		state.stock -= 1
	if state.owned:
		state.gross += PRICE
	state.receipts[visit.key] = {"customer": visit.id, "at": now}
	_memory("kiosk_customer", visit.id, now)
	return true


func serve(now: int) -> bool:
	var visit := guest(state, now)
	return (
		state.owned
		and state.get("wrapped", false)
		and not visit.is_empty()
		and int(visit.phase) >= 3
		and _sell(visit, now)
	)


func withdraw(now: int) -> int:
	if not state.owned:
		return 0
	var amount: int = ledger.balance(TILL)
	if not ledger.transfer(TILL, "hero", amount, "kiosk_draw"):
		return 0
	state.drawn += amount
	return amount


func hire(now: int) -> bool:
	tick(now)
	if (
		not state.owned
		or now < opens(now)
		or closes(now) - now < 35
		or int(state.last_hire) == day(now)
	):
		return false
	if not state.shift.is_empty() and state.shift.status != "paid":
		return false
	if campaign.progress.distrust.has(state.worker):
		return false
	_wallet(state.worker)
	ledger.state.get_or_add("npc_phone_names", {})[state.worker] = (
		population.people[state.worker].name
	)
	var id: String = ledger.issue(state.worker, "hero", "tab", WAGE, now, {"site": state.worker})
	if id.is_empty():
		return false
	var loan: Dictionary = ledger.state.contracts[id]
	loan.due = closes(now)
	# A wage on account has no initial transfer. The counter is its meeting address.
	loan.meeting = SITE
	var next := opens(now) + floori((now - opens(now)) / float(SLOT)) * SLOT + 8
	if next < now:
		next += SLOT
	state.shift = {
		"start": now, "ends": closes(now), "contract": id, "status": "hired", "next": next
	}
	state.last_hire = day(now)
	_memory("kiosk_hired", state.worker, now, {"contract": id})
	return true


func pay(now: int, from_till: bool) -> bool:
	tick(now)
	var shift: Dictionary = state.shift
	if shift.is_empty() or shift.status == "paid":
		return false
	var id: String = shift.contract
	var owed: int = ledger.amount_due(id, now)
	if owed <= 0:
		return false
	if ledger.repay(id, TILL if from_till else "hero", owed, now) != owed:
		return false
	state.wages += owed
	if shift.status != "hired" or now >= int(shift.ends):
		shift.status = "paid"
	_memory("kiosk_wage_paid", state.worker, now, {"contract": id})
	return true


func withhold(now: int) -> bool:
	tick(now)
	var shift: Dictionary = state.shift
	if shift.is_empty() or shift.status not in ["hired", "owed"] or now < int(shift.start) + 10:
		return false
	if ledger.amount_due(shift.contract, now) <= 0:
		return false
	shift.status = "cheated"
	var shared: Dictionary = ledger.state.get_or_add("street_contacts", {})
	var memory: Dictionary = shared.get_or_add(
		state.worker, {"met": now, "visits": 0, "last_help": -1}
	)
	memory.kiosk_wage = shift.contract
	campaign.apply("meet", state.worker)
	campaign.record_distrust(state.worker, "Удержал сменные деньги в киоске.", shift.contract)
	campaign.reputation.record("lipki", SITE, state.worker, "unpaid_tab", shift.contract)
	campaign.reputation.decide("lipki", SITE, state.worker)
	_memory("kiosk_wage_withheld", state.worker, now, {"contract": shift.contract})
	return true
