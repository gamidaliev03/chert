extends "res://tests/unpaid_street_test.gd"

const Route := preload("res://core/unpaid/cab_route.gd")


func _routes() -> void:
	var roads := 0
	for departure: String in world.taxi.STOPS:
		for destination: String in world.taxi.STOPS:
			if departure == destination:
				continue
			var points := Route.build(world.regions,departure,destination)
			var route := departure + " → " + destination
			_check(points.size() > 2,route)
			if points.size() < 2:
				continue
			var span := .0
			var worst := .0
			for i in range(1,points.size()):
				span += points[i-1].distance_to(points[i])
				if i > 1:
					var before := points[i-2].direction_to(points[i-1])
					var after := points[i-1].direction_to(points[i])
					worst = maxf(worst,before.angle_to(after))
			_check(points[0].distance_to(world.taxi._position(departure)) < .03, "Actual pickup " + route)
			_check(points[-1].distance_to(world.taxi._position(destination)) < .03, "Actual landing " + route)
			_check(worst < deg_to_rad(38.), "No sudden reversals " + route)
			_check(span < 1.24 * points[0].distance_to(points[-1]) + 18., "No needless trip to another stop " + route)
			roads += 1
	print("Street routes ",roads)


func _old_trip() -> void:
	# A pre-episode order 19.34 m into the old station → Sadovaya →
	# market route must keep its physical position and one real fare.
	var from := "brod_station"
	var to := "brod_market"
	var meter = world.taxi
	game.player.position = meter._position(from) + Vector3.LEFT * 2.1
	world.regions.follow(game.player.position, true)
	await _ticks(4)
	meter._book(from,to,true)
	meter.board()
	var order: Dictionary = meter.calls.state.order
	order.erase("direct_lane")
	order.traffic_meters = 19.34
	game._save()
	await _reload()
	meter = world.taxi
	meter.update()
	_check(meter.lengths[-1] > 210. and absf(meter._covered - 19.34) < .1, "Resume existing route without warping")
	var following := false
	for i in 4800:
		# Traffic has its own physics tick. Wait in real time in a queue,
		# otherwise use the same accelerated clock as the other trip tests.
		story.absolute_minute += .8/60. if following else .37
		meter.update()
		if meter.arrived():
			break
		following = meter._pace < 5.48
		if following or i%5 == 0:
			await physics_frame
	story._step_clock()
	world.regions.follow(game.player.position,true)
	await _ticks(4)
	var parked: Vector3 = meter.car.global_position
	print("Old cab ", meter._covered, " / ", meter.lengths[-1], " at ",parked, " phase ",meter.calls.current().phase)
	if not meter.arrived():
		print("Traffic ",game.traffic.report())
		_check(false,"Old cab reached checkout")
		return
	meter.leave()
	if not _choose("Выскочить"):
		return
	await _ticks(3)
	var amount: int = game.infamy.ledger.balance("hero")
	await _reload()
	_check(world.taxi.car.global_position.distance_to(parked) < .02, "Keep legacy kerb under the opening doors")
	await _dash("returned")
	_check(game.infamy.ledger.balance("hero") == amount - FARE, "Payment on the old route exactly once")


func _run_episode() -> void:
	game.get_window().focus_exited.disconnect(game._focus_lost)
	game._close()
	_pool = game.motor_pool
	game.dinner.state.population_seed = 543
	game._save()
	await _reload()
	for action: String in ["brush","clothes","shower"]:
		story.hygiene.apply(action)
	_routes()
	if failures:
		return
	await _old_trip()
	if failures:
		return
	await _taxi("brod_market","brod_pier")
	if not _choose("Выскочить"):
		return
	await _dash("escaped")
	var ticket := Accounts.new(game.infamy).contract("taxi")
	story._pay_debt(ticket.id, FARE)
	await _taxi("brod_pier","brod_station")
	if _choose("Выскочить"):
		await _dash("caught")
	print("UNPAID_ROUTES ",failures)
