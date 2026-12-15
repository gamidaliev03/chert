extends RefCounted

## One ticket per real service. "running" stores a checkout checkpoint,
## not a second liability. Reloading it repeats neither work nor the charge.
const Rules := preload("res://sim/unpaid/settlement.gd")
const Infamy := preload("res://sim/infamy.gd")
const Reputation := preload("res://sim/reputation.gd")
const Wire := preload("res://sim/street_wire.gd")
const OUTCOMES := ["returned", "caught", "escaped", "stopped", "deferred"]
var fame: Infamy
var state: Dictionary
var ledger
var index: Dictionary


func _init(standing: Infamy) -> void:
	fame = standing
	state = fame.state
	ledger = fame.ledger
	index = fame.book.story.get_or_add("unpaid", {})


func contract(lane: String) -> Dictionary:
	var id := str(index.get(lane, ""))
	var bill: Dictionary = state.contracts.get(id, {})
	if bill.get("borrower") != "hero" or bill.get("id") != id or not bill.get("walkout") is Dictionary:
		return {}
	var work: Dictionary = bill.walkout
	if work.get("result") not in OUTCOMES + ["running"]:
		return {}
	if lane == "running" and work.result != "running":
		return {}
	if work.get("service") == "taxi":
		if lane == "garage" or bill.get("lender") != Rules.CAB or bill.get("kind") != "tab":
			return {}
	elif work.get("service") in ["repair","brakes"]:
		if lane == "taxi" or not work.get("vehicle") is String:
			return {}
		if bill.get("lender") != Rules.SHOP and (bill.get("kind") != "repair" or bill.get("car") != work.vehicle):
			return {}
	else:
		return {}
	return bill


func outstanding(lane: String) -> int:
	var bill := contract(lane)
	if bill.is_empty() or bill.get("closed","") != "":
		return 0
	return ledger.amount_due(bill.id, fame.now())


func ready(lane: String) -> bool:
	return lane in ["taxi", "garage"] and outstanding(lane) == 0 and contract("running").is_empty()


func _register(id: String, service: String, vehicle: String) -> String:
	var lane := "taxi" if service == "taxi" else "garage"
	var bill: Dictionary = state.contracts[id]
	bill.walkout = {"service":service, "vehicle":vehicle, "result":"running",
		"price":ledger.amount_due(id, fame.now()), "minute":fame.now()}
	index[lane] = id
	index.running = id
	return id


func start_taxi(trip: Dictionary, yaw: float) -> String:
	if not ready("taxi") or trip.get("driver") != Rules.CAB or not is_finite(yaw):
		return ""
	if trip.get("phase") != "complete" or not trip.get("at_arrival", false) or trip.get("story", false):
		return ""
	var id := str(trip.get("contract", ""))
	var bill: Dictionary = state.contracts.get(id, {})
	if bill.get("kind") != "tab" or bill.get("borrower") != "hero" or bill.get("lender") != Rules.CAB:
		return ""
	if bill.has("walkout") or bill.get("meeting","") != trip.get("actual") or bill.closed != "":
		return ""
	if int(trip.get("price", 0)) != ledger.amount_due(id, fame.now()):
		return ""
	var rides: Array = state.get("taxi_calls", {}).get("history", [])
	if rides.is_empty() or rides.back().get("contract") != id:
		return ""
	_register(id, "taxi", "")
	bill.walkout.yaw = yaw
	return id


func start_work(vehicle: String, service: String, price: int, existing := "") -> String:
	if not ready("garage") or vehicle.is_empty() or service not in ["repair","brakes"] or price <= 0:
		return ""
	if service == "brakes" and vehicle != "private":
		return ""
	var id := existing
	if not id.is_empty():
		# A dent in a borrowed car has already generated its owner's invoice.
		# Taking the keys without paying does not produce a second invoice.
		var old: Dictionary = state.contracts.get(id, {})
		if old.get("kind") != "repair" or old.get("car") != vehicle or old.get("borrower") != "hero":
			return ""
		if service != "repair" or old.has("walkout") or old.closed != "" or ledger.amount_due(id, fame.now()) != price:
			return ""
		var damaged: Dictionary = fame.car(vehicle)
		if damaged.get("bill") != id:
			return ""
		damaged.condition = 0
	else:
		id = ledger.issue(Rules.SHOP, "hero", "tab", price, fame.now(), {"site":Rules.SHOP})
		if id.is_empty():
			return ""
		state.get_or_add("npc_phone_names", {})[Rules.SHOP] = "Бродский авторемонт"
	state.contracts[id].meeting = Rules.GARAGE
	return _register(id, service, vehicle)


func remember(seen: Array, spot: Vector3) -> void:
	var bill := contract("running")
	if bill.is_empty() or bill.walkout.has("seen"):
		return
	var taxi: bool = bill.walkout.service == "taxi"
	var claimant := Rules.CAB if taxi else Rules.MECHANIC
	var witnesses := []
	for who: String in seen:
		if who not in ["", claimant, "hero"] and who.length() <= 120 and not witnesses.has(who):
			witnesses.append(who)
	bill.walkout.seen = witnesses
	bill.walkout.street = Wire.neighbourhood("brod", spot) if taxi else "brod_artel"


func _incident(bill: Dictionary, result: String) -> void:
	var data: Dictionary = bill.walkout
	var taxi: bool = data.service == "taxi"
	var who := Rules.CAB if taxi else Rules.MECHANIC
	var place := "taxi_stand" if taxi else "garage"
	var object := "за поездку" if taxi else "за работу мастера"
	var lead := "Сбежал, не заплатив" if result == "escaped" else "Пытался сбежать, не заплатив"
	var caption := "%s %s. Счёт на %d ₽." % [lead, object, int(data.price)]
	var key := "walkout/taxi" if taxi else "walkout/garage"
	# The driver remembers repeat business. It isn't an infinite source of
	# skill points, or a new group of witnesses for the previous event.
	if not fame.act(key, "taxi" if taxi else "stall", who, caption, data.get("seen", []), 0, place):
		if not fame.has(key):
			return
		var again: Dictionary = fame.book.acts[key]
		again.back = false
		again.when = fame.now()
		again.caption = caption
		again.seen = data.get("seen", [])
	var act: Dictionary = fame.book.acts[key]
	act.bill = bill.id
	act.street = data.get("street", "brod")
	act.service = data.service


func resolve(id: String, result: String) -> Dictionary:
	var bill := contract("running")
	if bill.is_empty() or bill.id != id or result not in OUTCOMES:
		return {}
	var data: Dictionary = bill.walkout
	var before := outstanding("running")
	if before == 0:
		result = "returned"
	if result in ["caught", "escaped"] or (result != "deferred" and before > ledger.balance("hero")):
		_incident(bill, result)
	# Commit the outcome before transferring. A duplicate button or a late
	# completion callback cannot take a second payment, even after reload.
	data.result = result
	index.erase("running")
	var paid := 0
	if result not in ["escaped", "deferred"] and before > 0:
		paid = ledger.repay(id, "hero", mini(before, ledger.balance("hero")), fame.now())
	var left: int = ledger.amount_due(id, fame.now())
	if result == "caught" and left > 0:
		bill.due = mini(int(bill.due), fame.now() + 90)
	return {"id":id, "service":data.service, "outcome":result, "paid":paid, "balance":left, "due":int(bill.due)}


func refuse(lane: String) -> bool:
	if outstanding(lane) == 0:
		return false
	var taxi := lane == "taxi"
	var decision := Reputation.new(state).request_credit("brod", "taxi_stand" if taxi else "garage", Rules.CAB if taxi else Rules.MECHANIC, true)
	return decision.get("recorded", false)


func pay(lane: String, expected: String) -> int:
	var bill := contract(lane)
	if bill.is_empty() or bill.id != expected or bill.walkout.result == "running":
		return 0
	return ledger.repay(expected, "hero", mini(outstanding(lane), ledger.balance("hero")), fame.now())
