extends SceneTree

const TaxiCalls = preload("res://sim/taxi_calls.gd")
const KNOWN := ["brod_station", "brod_market"]
const STOPS := [
	{"id": "brod_market", "outbound": true, "return_route": true},
	{"id": "sad_station", "outbound": true, "return_route": true},
	{"id": "kosa_station", "outbound": true, "return_route": false},
	{"id": "ghost_station", "outbound": false, "return_route": true},
]

var failures: int

func _initialize() -> void:
	_frequency()
	_unavailable()
	_at_arrival()
	if failures == 0:
		print("Taxi calls: known stops, fixed fare, one-in-ten safe detours, story exclusion and save passed.")
	quit(failures)

func _frequency() -> void:
	var taxi := TaxiCalls.new({"population_seed": 711})
	var diverted := 0
	var previous := false
	for i in range(50):
		if i % 2 == 0:
			var story := _trip(taxi, TaxiCalls.CHARACTER_DRIVER, true)
			_check(not story.diverted, "Story fares never divert")
			var other := _trip(taxi, "driver_anna", false)
			_check(not other.diverted, "Other drivers follow requested stops")
		var order := taxi.buy("brod_station", "brod_market", KNOWN, STOPS)
		_check(not order.is_empty() and not order.has("actual"), "Booked trip hides possible detour from the player")
		_check(taxi.buy("brod_station", "brod_market", KNOWN, STOPS).is_empty(), "Can't order or pay for the same active ride twice")
		_check(taxi.ride("brod_market").is_empty(), "Cannot board at the wrong venue")
		var loaded := TaxiCalls.new(JSON.parse_string(JSON.stringify(taxi.shared)))
		var journey := taxi.ride("brod_station")
		var loaded_journey := loaded.ride("brod_station")
		_check(journey.actual == loaded_journey.actual, "Booked outcome is stable after reload")
		var boarding: Dictionary = JSON.parse_string(JSON.stringify(loaded.shared))
		taxi = TaxiCalls.new(boarding)
		_check(taxi.current().actual == journey.actual, "Onboard route is stable after reload")
		if journey.diverted:
			diverted += 1
			_check(not previous and journey.actual == "sad_station", "Only the safe reverse-connected stop can replace the requested one")
			_check(taxi.resolution("brod_market").is_empty(), "Trip doesn't resolve at the nominal stop when rerouted")
		previous = journey.diverted
		var result := taxi.resolution(journey.actual)
		_check(not result.is_empty() and taxi.resolution(journey.actual).is_empty(), "Physical arrival settles the ride exactly once")
		if (i + 1) % 10 == 0:
			_check(diverted == int((i + 1) / 10.0), "One diversion per block of ten eligible fares")
	_check(taxi.history().size() == 100, "Every story, ordinary and diverted trip has its own record")
	_check(taxi.ledger.balance("hero") == 100000 - 100 * TaxiCalls.FARE, "Every ticket takes the same fixed fare once")
	_check(taxi.history().back().driver == TaxiCalls.CHARACTER_DRIVER and int(taxi.history().back().price) == TaxiCalls.FARE, "History records driver and price")

func _unavailable() -> void:
	var taxi := TaxiCalls.new({})
	_check(taxi.buy("brod_station", "sad_station", KNOWN, STOPS).is_empty(), "Undiscovered destination cannot be ordered by phone")
	_check(taxi.buy("brod_station", "brod_market", KNOWN,
		[{"id": "brod_market", "outbound": true, "return_route": false}]).is_empty(), "A missing return route cannot strand the player")
	_check(taxi.ledger.balance("hero") == 100000, "Rejected quotes never debit money")
	for i in range(11):
		var safe_destination_only := [STOPS[0]]
		taxi.buy("brod_station", "brod_market", KNOWN, safe_destination_only)
		_check(taxi.ride("brod_station").actual == "brod_market", "Without alternate safe destinations the driver stays on route")
		taxi.resolution("brod_market")
	_check(taxi.state.eligible == 0, "Routes without alternatives do not consume the diversion slot")


func _at_arrival() -> void:
	var taxi := TaxiCalls.new({"minute": 440})
	var driver := TaxiCalls.CHARACTER_DRIVER
	var order := taxi.buy("brod_station", "brod_market", KNOWN, [STOPS[0]], driver, false, true)
	_check(not order.is_empty() and taxi.ledger.balance("hero") == 100000, "Deferred ride doesn't charge the booking")
	taxi.ride("brod_station")
	var ride := taxi.resolution("brod_market", true)
	var loaded := TaxiCalls.new(JSON.parse_string(JSON.stringify(taxi.shared)))
	_check(loaded.ledger.amount_due(str(ride.contract), 440) == TaxiCalls.FARE, "Fare is one real phone debt after reload")
	_check(loaded.has_unpaid_ride() and loaded.buy("brod_station", "brod_market", KNOWN, [STOPS[0]], driver, false, true).is_empty(), "The same driver won't extend a second unpaid fare")
	var phone := preload("res://sim/phone_calls.gd").new(loaded.shared)
	phone.advance(440)
	var debt: Dictionary = phone.registry()[0]
	_check(debt.name == "Костик" and debt.meeting == "brod_market", "Driver's display name and real alighting stop are registered")
	loaded.ledger.state.contracts[ride.contract].erase("meeting")
	_check(phone.registry()[0].meeting == "brod_market", "Legacy taxi contract recovers its own drop-off point")
	loaded.ledger.repay(str(ride.contract), "hero", TaxiCalls.FARE, 500)
	_check(not loaded.has_unpaid_ride() and loaded.ledger.balance("hero") == 100000 - TaxiCalls.FARE, "Repayment settles exactly one fare")

func _trip(taxi: TaxiCalls, driver: String, story: bool) -> Dictionary:
	taxi.buy("brod_station", "brod_market", KNOWN, STOPS, driver, story)
	var trip := taxi.ride("brod_station")
	return taxi.resolution(trip.actual)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
