extends RefCounted

const Ledger = preload("res://sim/ledger.gd")

const FARE := 320
const CHARACTER_DRIVER := "driver_kostya"
const RIDE_BLOCK := 10

var shared: Dictionary
var ledger: Ledger
var state: Dictionary

func _init(data: Dictionary) -> void:
	shared = data
	ledger = Ledger.new(data)
	state = shared.get_or_add("taxi_calls", {
		"serial": 0, "eligible": 0, "slot": 0, "last_detour": -2,
		"order": {}, "history": [],
	})

func buy(origin: String, destination: String, known_stops: Variant, safe_stops: Array,
		driver: String = CHARACTER_DRIVER, story: bool = false, at_arrival: bool = false) -> Dictionary:
	if not state.order.is_empty() or origin.is_empty() or destination.is_empty() or driver.is_empty():
		return {}
	if origin == destination or not known_stops.has(origin) or not known_stops.has(destination):
		return {}
	var alternatives: Array[String] = []
	var destination_verified := false
	for place: Dictionary in safe_stops:
		var id: String = str(place.get("id", ""))
		if id.is_empty() or id == origin or not place.get("outbound", false) or not place.get("return_route", false):
			continue
		if id == destination:
			destination_verified = true
		elif not alternatives.has(id):
			alternatives.append(id)
	if not destination_verified:
		return {}
	var serial := int(state.serial) + 1
	if at_arrival and (story or has_unpaid_ride(driver)):
		return {}
	if not at_arrival and not ledger.transfer("hero", driver, FARE, "taxi_call_%d" % serial):
		return {}
	var actual := destination
	if driver == CHARACTER_DRIVER and not story and not alternatives.is_empty():
		alternatives.sort()
		actual = _choose_stop(destination, alternatives)
	state.serial = serial
	state.order = {
		"id": serial, "origin": origin, "requested": destination, "actual": actual,
		"driver": driver, "price": FARE, "story": story, "phase": "booked",
		"booked_at": _minute(), "diverted": actual != destination, "at_arrival": at_arrival,
	}
	return current()

func current() -> Dictionary:
	var result: Dictionary = state.order.duplicate()
	if result.get("phase") == "booked":
		result.erase("actual")
		result.erase("diverted")
	return result

func ride(at_stop: String) -> Dictionary:
	if state.order.get("phase") != "booked" or state.order.origin != at_stop:
		return {}
	state.order.phase = "riding"
	state.order.boarded_at = _minute()
	return state.order.duplicate()

func resolution(at_stop: String, defer := false) -> Dictionary:
	if state.order.get("phase") != "riding" or state.order.actual != at_stop:
		return {}
	var completed: Dictionary = state.order
	if completed.get("at_arrival", false):
		var driver := str(completed.driver)
		if defer:
			var contract := ledger.issue(driver, "hero", "tab", int(completed.price), _minute(), {"site": driver})
			if contract.is_empty():
				return {}
			completed.contract = contract
			ledger.state.contracts[contract].meeting = at_stop
		elif not ledger.transfer("hero", driver, int(completed.price), "taxi_call_%d" % int(completed.id)):
			return {}
	completed.phase = "complete"
	completed.finished_at = _minute()
	state.history.append(completed)
	state.order = {}
	return completed.duplicate()


func has_unpaid_ride(driver := CHARACTER_DRIVER) -> bool:
	for ride: Dictionary in state.history:
		if ride.driver == driver and ledger.amount_due(str(ride.get("contract", "")), _minute()) > 0:
			return true
	return false

func history() -> Array:
	return state.history.duplicate(true)

func _choose_stop(requested: String, alternatives: Array[String]) -> String:
	var previous: int = int(state.eligible)
	var index := previous + 1
	var position := posmod(index - 1, RIDE_BLOCK) + 1
	var block := floori(float(index - 1) / RIDE_BLOCK)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(shared.get("population_seed", 2451)) + block * 104729 + 1933
	if position == 1 or int(state.slot) < 1:
		var lower := 2 if int(state.last_detour) == previous else 1
		state.slot = rng.randi_range(lower, RIDE_BLOCK)
	state.eligible = index
	if position != int(state.slot):
		return requested
	state.last_detour = index
	rng.seed = int(shared.get("population_seed", 2451)) + index * 25717 + 379
	return alternatives[rng.randi_range(0, alternatives.size() - 1)]

func _minute() -> int:
	return int(shared.get("minute", 0))
