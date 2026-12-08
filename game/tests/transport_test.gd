extends SceneTree

const Transport = preload("res://sim/transport.gd")

var failures: int

func _initialize() -> void:
	_bus()
	_ferry()
	_work_for_passage()
	_rebook()
	_village_connections()
	if failures == 0:
		print("Transport: 5 scenarios passed.")
	quit(failures)

func _check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)

func _bus() -> void:
	var data: Dictionary = {}
	var transport := Transport.new(data)
	var offered := transport.next_trip("brod_sadovaya", "brod_pier", 411)
	_check(offered.depart == 427 and offered.arrive == 439, "Stops use segment offsets")
	_check(transport.buy("hero", "brod_sadovaya", "brod_pier", 411), "Bus fare can be purchased")
	_check(transport.ledger.balance("hero") == 99965, "Bus fare debited once")
	_check(not transport.board("hero", "brod_sadovaya", 419), "Booking window enforced")
	_check(not transport.board("hero", "brod_market", 423), "Can't board at wrong stop")
	_check(transport.board("hero", "brod_sadovaya", 423), "Passenger boards during window")
	_check(not transport.board("hero", "brod_sadovaya", 423), "Passenger can't board twice")
	_check(not transport.buy("hero", "brod_sadovaya", "brod_pier", 423), "Passenger cannot also be waiting")
	var loaded := Transport.new(JSON.parse_string(JSON.stringify(data)))
	_check(loaded.stage("hero", 429).segment_to == "brod_market", "Ride restores its current segment after reload")
	_check(loaded.stage("hero", 433).stop == "brod_market", "Intermediate stop has time for passengers")
	_check(not loaded.disembark("hero", "brod_pier", 438), "Cannot exit until arrival")
	_check(not loaded.disembark("hero", "brod_pier", 439, false), "Blocked egress keeps passenger on board")
	_check(loaded.stage("hero", 440).phase == "arrived", "Arrival preserves passenger position")
	_check(loaded.disembark("hero", "brod_pier", 443), "Exit at physical destination allowed")
	_check(loaded.stage("hero", 443).is_empty(), "A person is no longer on board after exit")

func _ferry() -> void:
	var transport := Transport.new({})
	_check(transport.buy("hero", "brod_pier", "advokatura_pier", 1345), "Last ferry ticket can be bought")
	_check(transport.board("hero", "brod_pier", 1346), "Last ferry can be boarded")
	_check(transport.disembark("hero", "advokatura_pier", 1378), "Last sailing reaches island")
	var offer := transport.next_trip("advokatura_pier", "brod_pier", 1378)
	_check(offer.depart == 1404 and offer.arrive == 1432, "Same day return is available after the last outbound sailing")
	_check(transport.fare("hero", offer) == 0, "Outbound ferry ticket includes return")
	_check(transport.buy("hero", "advokatura_pier", "brod_pier", 1380), "Return can be booked")
	_check(transport.board("hero", "advokatura_pier", 1400), "Return can be boarded")
	_check(transport.disembark("hero", "brod_pier", 1432), "Return to origin completes")
	_check(transport.ledger.balance("hero") == 99820, "Return makes no second charge")

func _work_for_passage() -> void:
	var transport := Transport.new({"cash": 0, "card": 0})
	_check(not transport.buy("hero", "brod_pier", "advokatura_pier", 500), "Purchasing requires funds")
	_check(transport.offer_work("hero", "brod_pier", 500) == ["mail", "supply"], "Two specific crates are assigned")
	_check(transport.deliver_crate("hero", "brod_pier", "mail", 500), "One crate can be delivered")
	_check(not transport.deliver_crate("hero", "brod_pier", "mail", 501), "One crate cannot count twice")
	_check(not transport.board("hero", "brod_pier", 502), "One crate does not grant passage")
	_check(transport.deliver_crate("hero", "brod_pier", "supply", 502), "Second crate earns passage")
	_check(transport.board("hero", "brod_pier", 660), "Earned ticket is usable from the origin")
	_check(transport.ledger.balance("hero") == 0, "No fee for transferred crates")

func _rebook() -> void:
	var transport := Transport.new({})
	transport.buy("hero", "brod_sadovaya", "brod_pier", 411)
	_check(transport.stage("hero", 428).phase == "missed", "Missed ticket can be recognized")
	_check(transport.buy("hero", "brod_sadovaya", "brod_pier", 428), "Can exchange onto next bus")
	_check(transport.stage("hero", 428).trip.depart == 457, "Rebooking changes the journey")
	_check(transport.ledger.state.transfers.size() == 1, "Exchanging does not charge a second fare")

func _village_connections() -> void:
	var transport := Transport.new({})
	for city in Transport.VILLAGE_LOOPS:
		for village in Transport.VILLAGE_LOOPS[city]:
			var outward := transport.next_trip(city + "_station", village + "_station", 480)
			var inward := transport.next_trip(village + "_station", city + "_station", int(outward.arrive))
			_check(not outward.is_empty() and not inward.is_empty(), "Every village has a reversible scheduled service")
