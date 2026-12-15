extends "res://tests/serial_play_test.gd"

## Real 3D, the campaign's keyboard/touch handlers, physics ticks, focus
## changes and save/reload. The memory-only slot keeps all user saves out.
const Accounts := preload("res://sim/unpaid/accounts.gd")
const Archive := preload("res://core/portable.gd")
const FARE := 320
var _pool


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _choose(prefix: String) -> bool:
	var choices := []
	for b in game.hud.choices:
		choices.append(b.text)
		if prefix in b.text:
			b.pressed.emit()
			return true
	_check(false, "Missing row %s in %s" % [prefix, choices])
	return false


func _reload() -> void:
	game.set_process(false)
	game.saved = game.slot.load_latest()
	game._resume()
	story = game.friday
	world = story.region
	serial = world.serial
	await _ticks(4)


func _taxi(start: String, end: String, later := true) -> bool:
	game._close()
	var taxi = world.taxi
	var stop: Vector3 = taxi._position(start)
	game.player.position = stop + Vector3.RIGHT * 2.1
	world.regions.follow(stop, true)
	await _ticks(3)
	taxi._book(start, end, later)
	if not taxi.at_pickup():
		_check(false, "Taxi not at pickup")
		return false
	taxi.board()
	var actual: String = taxi.calls.current().actual
	var segments := ceili(taxi.duration * 3.) + 3200
	for i in segments:
		var was: float = taxi._covered
		story.absolute_minute += .37
		taxi.update()
		if taxi.arrived():
			break
		if i%7 == 0 or is_equal_approx(taxi._covered,was):
			await physics_frame
	print("ride ",start," to ",end," actual ",actual," progress ",taxi._covered,"/",taxi.lengths[-1]," now ",taxi.car.global_position)
	if not taxi.arrived():
		print("traffic ",game.traffic.report())
	game.minutes = fposmod(story.absolute_minute, 1440.)
	story._step_clock()
	world.regions.follow(game.player.position, true)
	story.street_people.advance(.18,world.regions)
	await _ticks(4)
	_check(taxi.arrived() and is_instance_valid(taxi.driver), "Cabbie drove the actual route")
	_check(taxi.car.global_position.distance_to(taxi._position(actual)) < .35 and taxi.car.global_position.distance_to(world.regions.stop(actual)) < 4.4,"Car at true stop")
	taxi.leave()
	if later:
		_check(game.panel == "taxi_checkout","Checkout modal")
	return taxi.arrived() if later else not taxi.riding()


func _garage(id: String) -> int:
	game._close()
	var gate: Vector3 = world.regions.site("employer_brod")
	game.player.stop()
	game.player.global_position = gate + Vector3(.0,.22,.45)
	world.regions.follow(gate,true)
	await _ticks(4)
	var car = _pool.vehicles[id]
	var spot := gate + Vector3(-2., .0, 5.55)
	var ray := PhysicsRayQueryParameters3D.create(spot+Vector3.UP*12.,spot-Vector3.UP*12.,1)
	var floor_hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(ray)
	car.global_position = floor_hit.position + Vector3.UP*.067
	car.rotation.y = PI*.5
	car.reset_motion()
	car.set_road_plane(car.basis.inverse() * floor_hit.normal, true)
	game.car = car
	game.motor_pool.impact(game,6.6)
	world.employer_jobs.update()
	story.street_people.advance(.16,world.regions)
	await _ticks(3)
	var cost: int = game.infamy.garage_bill(id)
	if cost < 0:
		cost = int(_pool.condition(game,id).damage)*28+180
	_check(world.employer_jobs.nearest() == "employer_brod","Accessible shop gate")
	_check(_pool._parked(game,gate) == id,"Right vehicle at counter")
	_pool.panel(game)
	return cost


func _action(key: String) -> void:
	var event := InputEventAction.new()
	event.action = key
	event.pressed = true
	game._unhandled_input(event)


func _finger(index: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = down
	game._unhandled_input(event)


func _dash(expect: String, touch := false) -> Dictionary:
	if not game.episodes.active():
		_check(false, "Missing unpaid episode")
		return {}
	var race = game.episodes.host
	game.set_process(true)
	for i in 90:
		if not game.episodes.active() or race.street.ready_to_run:
			break
		await physics_frame
	if not game.episodes.active():
		_check(false, "Premature finish during intro")
		return {}
	var runner = race.street
	print("START ",runner.title," from ", game.player.position, " heading ",game.player.heading, " pursued from ",runner.actor.global_position)
	var begin: Vector3 = game.player.position
	var prior: Vector3 = runner.actor.global_position
	var moved := .0
	var slide := .0
	var airborne := false
	var stick: Vector2 = race.dash._home() + Vector2.UP * 91.
	if touch:
		_finger(3,stick,true)
	else:
		Input.action_press("move_forward")
		Input.action_press("run")
	for tick in 700:
		if not game.episodes.active():
			break
		var where: Vector3 = runner.actor.global_position
		var drift := prior.distance_to(where)
		moved += drift
		slide = maxf(slide,drift)
		prior = where
		if tick%60 == 0:
			print(tick, " player ",game.player.position," chase ",where," gap ",runner.gap," away ",runner.away," f ",runner.motion.fatigue)
		if tick == 26:
			game.episodes.focus_lost()
			var frozen: Vector3 = game.player.global_position
			var stamp: float = runner.elapsed
			await _ticks(8)
			_check(race.paused and game.player.global_position == frozen and runner.elapsed == stamp, "Pause holds both bodies")
			if touch:
				_finger(3,race.dash._resume().get_center(),true)
				_finger(3,stick,true)
			else:
				_action("pause")
		if tick == 37 and expect == "caught":
			Input.action_release("move_forward")
			Input.action_release("run")
		if tick == 33 and expect == "returned":
			Input.action_press("jump")
		if expect == "escaped" and tick == 469:
			Input.action_press("jump")
		if expect == "escaped" and tick == 480:
			airborne = not game.player.is_on_floor()
			Input.action_release("jump")
		if tick == 39 and expect == "returned":
			airborne = not game.player.is_on_floor()
			Input.action_release("jump")
			if touch:
				_finger(5,race.dash._tap().get_center(),true)
			else:
				_action("act")
		await physics_frame
	Input.action_release("move_forward")
	Input.action_release("run")
	Input.action_release("jump")
	game.set_process(false)
	var report: Dictionary = game.episodes.last
	print("RESULT ",report," travel ",moved," max step ",slide)
	_check(not game.episodes.active() and game.panel=="unpaid_result","Ends in real settlement")
	_check(report.get("outcome") == expect, "Expected %s" % expect)
	_check(game.player.visible and game.player.visual.visible and game.hud.visible, "Hero, game and HUD restored")
	_check(game.player.is_on_floor(), "No frozen airborne handover")
	_check(is_instance_valid(runner.actor) and runner.actor.is_visible_in_tree(),"Real speaker remains during the closing line")
	if expect == "returned":
		_check(airborne, "Payment requested mid-jump")
	_check(not Input.is_action_pressed("move_forward") and not Input.is_action_pressed("run"),"Finger lift after exit")
	_check(slide < .49,"Pursuer grounded, no warp")
	if expect == "escaped":
		_check(moved > 10. and begin.distance_to(game.player.global_position) >= 16., "Real displacement")
		_check(airborne and is_equal_approx(float(report.t),8.),"The last jump cannot extend the chase past a visible zero")
	game._close()
	await _ticks(3)
	_check(not is_instance_valid(runner), "No lingering stage")
	return report


func _run_episode() -> void:
	game.get_window().focus_exited.disconnect(game._focus_lost)
	_pool = game.motor_pool
	game.dinner.state.population_seed = 543
	game._save()
	await _reload()
	for action: String in ["brush","clothes","shower"]:
		story.hygiene.apply(action)
	var start: int = game.infamy.ledger.balance("hero")
	if not await _taxi("brod_station", "brod_market",false):
		return
	_check(game.infamy.ledger.balance("hero") == start - FARE, "Prepaid trip once")
	await _taxi("brod_market", "brod_sadovaya")
	if not _choose("Оплатить"):
		return
	_check(game.infamy.ledger.balance("hero") == start - 2 * FARE, "Ordinary arrival once")
	await _taxi("brod_sadovaya", "brod_market")
	if not _choose("Выскочить"):
		return
	await _ticks(12)
	var id: String = Accounts.new(game.infamy).contract("running").id
	var count: int = game.dinner.state.contracts.size()
	_check(not Archive.unpack(Archive.archive(game.slot.load_latest())).is_empty(), "Exportable checkout checkpoint")
	await _reload()
	_check(game.episodes.active() and game.episodes.key=="unpaid", "Resume on pavement")
	_check(game.dinner.state.contracts.size()==count and Accounts.new(game.infamy).contract("running").id == id, "Same fare after reload")
	await _dash("escaped",true)
	if failures:
		return
	_check(game.infamy.ledger.balance("hero") == start - 2*FARE and world.taxi.calls.has_unpaid_ride(),"Actor escaped, debt retained")
	await _reload()
	_check(not game.episodes.active(),"Finished chase does not repeat")
	world.taxi.panel()
	_check(_choose("Погасить"), "Cab refuses another tab and accepts repayment")
	_check(not world.taxi.calls.has_unpaid_ride() and game.infamy.ledger.balance("hero") == start - 3*FARE, "Taxi accepts after payment")
	await _taxi("brod_market","brod_station")
	if not _choose("Выскочить"):
		return
	await _dash("caught")
	_check(game.infamy.ledger.balance("hero") == start-4*FARE and not world.taxi.calls.has_unpaid_ride(), "Catch charges the driver fare")
	if failures:
		return
	var price: int = await _garage("sedan")
	if not _choose("Выправить кузов"):
		return
	_check(_pool.condition(game,"sedan").last_receipt.paid == price, "Receipt for actual work")
	_pool.vehicles.sedan.position = Vector3(1.,.04,203.)
	var before: int = game.infamy.ledger.balance("hero")
	price = await _garage("cherry")
	count = game.dinner.state.contracts.size()
	if not _choose("Выправить и сбежать"):
		return
	_check(_pool.vehicles.cherry.wear == 0 and not _pool.condition(game,"cherry").has("last_receipt"), "Repaired, no imaginary receipt")
	await _reload()
	_check(_pool.vehicles.cherry.wear == 0 and game.dinner.state.contracts.size()==count, "Reload keeps repair, single invoice")
	await _dash("escaped")
	_check(game.infamy.ledger.balance("hero") == before and game.infamy.garage_bill("cherry") == price, "Friend's bill retained")
	if failures:
		return
	story._pay_debt(game.infamy.car("cherry").bill, price)
	_check(game.infamy.garage_bill("cherry")==0 and game.infamy.book.acts["scratch/cherry"].back, "Phone settles the friend's repair")
	_pool.vehicles.cherry.position = Vector3(3.,.04,201.)
	price = await _garage("sedan")
	if not _choose("Выправить и сбежать"):
		return
	await _dash("returned",true)
	_check(_pool.condition(game,"sedan").last_receipt.paid == price,"Voluntary payment receipt")
	_check(game.infamy.ledger.balance("hero")==before-price-int(game.infamy.car("cherry").cost), "Exact ledger balance")
	if failures:
		return
	_pool.vehicles.sedan.position = Vector3(1.,.04,203.)
	await _garage("sedan")
	if not _choose("Купить синий"):
		return
	_check(game.dinner.state.owns_sputnik, "Garage still sells private car")
	_pool.vehicles.sedan.position = Vector3(1.,.04,203.)
	await _garage("private")
	before = game.infamy.ledger.balance("hero")
	if not _choose("Поставить колодки и сбежать"):
		return
	await _dash("caught")
	var private_car: Dictionary = _pool.condition(game, "private")
	_check(private_car.brakes and int(private_car.damage)>0, "Fitting pads leaves bodywork intact")
	_check(private_car.last_receipt.paid == _pool.BRAKES and game.infamy.ledger.balance("hero") == before - _pool.BRAKES, "Mechanic collected exact price")
	_check(Accounts.Rules.valid(game.dinner.state), "Ready for another import")
	print("UNPAID_STREET ",failures)
