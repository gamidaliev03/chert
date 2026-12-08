extends SceneTree

const Travel = preload("res://core/regional_transport.gd")
const Regions = preload("res://world/regions.gd")
const Walker = preload("res://core/walker.gd")
const Dinner = preload("res://sim/dinner.gd")

class Clock:
	extends RefCounted
	var absolute_minute := 411.0

class RegionRuntime:
	extends RefCounted
	var friday := Clock.new()
	var regions := Regions.new()

class TextSink:
	extends RefCounted
	func message(_line: String) -> void:
		pass

	func effect(_clip: String) -> void:
		pass

class Game:
	extends Node3D
	var player := Walker.new()
	var dinner := Dinner.new()
	var sound := TextSink.new()
	var hud := TextSink.new()
	var rows: Array
	var saves: int

	func _ready() -> void:
		player.visual = Node3D.new()
		player.add_child(player.visual)
		add_child(player)

	func _open(_id: String, _kicker: String, _title: String, _body: String, choices: Array) -> void:
		rows = choices

	func _close() -> void:
		pass

	func _save() -> void:
		saves += 1

var failures: int

func _initialize() -> void:
	call_deferred("_exercise")

func _exercise() -> void:
	var game := Game.new()
	var world := RegionRuntime.new()
	root.add_child(game)
	game.add_child(world.regions)
	await physics_frame
	var travel := Travel.new(world, game)
	var start := world.regions.stop("brod_sadovaya")
	game.player.global_position = start
	_check(travel.panel("brod_sadovaya"), "Real city bus stop opens the timetable")
	_check(_choose(game, "Набережная Солнечного Брода"), "Ticket to mainland pier can be purchased")
	_check(_choose(game, "Дождаться посадки"), "Waits to right boarding window")
	_check(is_instance_valid(travel.vehicle), "Minibus visibly arrives at boarding window")
	var sticker := travel.vehicle.find_child("StickerAnchor", true, false)
	_check(sticker != null and sticker.get_child_count() >= 1, "Advertisement attaches to the model anchor")
	_check(_choose(game, "Сесть на рейс"), "Board the actual minibus at current stop")
	_check(travel.riding() and not game.player.visual.visible, "One physical passenger is seated")
	_check(game.player.global_position.is_equal_approx(travel.seat.global_position), "Player has the vehicle seat position")
	world.friday.absolute_minute = 431.0
	travel.advance()
	_check(game.player.global_position.distance_to(start) > 8.0, "Minibus moves along a real route leg")
	var save: Dictionary = JSON.parse_string(JSON.stringify(game.dinner.state))
	travel.dispose()
	game.dinner.state = save
	travel = Travel.new(world, game)
	travel.advance()
	_check(travel.riding() and is_instance_valid(travel.vehicle), "Onboard state creates the same vehicle after reload")
	world.friday.absolute_minute = 439.0
	travel.advance()
	var pier := world.regions.stop("brod_pier")
	world.regions.follow(pier, true)
	await physics_frame
	await physics_frame
	_check(travel.leave() and not travel.riding(), "Bus unloads at clear, collidable ground")
	_check(game.player.visual.visible and game.player.global_position.distance_to(pier) < 6.0, "Player returns to walking at the station")
	_check(travel.panel("brod_pier") and _choose(game, "Остров адвокатуры"), "Ferry ticket uses the physical mainland pier")
	_check(_choose(game, "Дождаться посадки") and _choose(game, "Сесть на рейс"), "Ferry boarding occurs at the terminal")
	_check(travel.vehicle.name == "RegionalFerry" and travel.seat.name == "ForedeckSeat", "Ferry uses its own hull and deck")
	world.friday.absolute_minute = 674.0
	travel.advance()
	_check(game.player.global_position.distance_to(pier) > 25.0, "Ferry follows its mooring route")
	world.friday.absolute_minute = 688.0
	travel.advance()
	world.regions.follow(world.regions.stop("advokatura_pier"), true)
	await physics_frame
	await physics_frame
	_check(travel.leave() and not travel.riding(), "Ferry unloads onto island ground")
	_check(travel.tickets.state.entitlements.has("hero"), "A completed outbound ferry grants return")
	travel.dispose()
	await _exercise_rail(world, game)
	game.queue_free()
	await process_frame
	if failures == 0:
		print("Regional transport: 3D bus and ferry, commuter rail round trip, save and safe exits passed.")
	quit(failures)

func _exercise_rail(world: RegionRuntime, game: Game) -> void:
	var from := "brod_rail_station"
	var to := "zavodskoe_rail_station"
	var west := world.regions.stop(from)
	var east := world.regions.stop(to)
	var travel := Travel.new(world, game)
	var starting_balance := travel.tickets.ledger.balance("hero")
	world.friday.absolute_minute = 800.0
	world.regions.follow(west, true)
	game.player.global_position = west
	await physics_frame
	_check(travel.panel(from) and _choose(game, "Заводское"), "Platform timetable sells the rail ticket")
	_check(_choose(game, "Дождаться посадки") and _choose(game, "Сесть на рейс"), "Player boards at the departure platform")
	_check(travel.vehicle_kind == "train" and travel.seat.name == "TrainSeat", "Rail service uses the electric railcar and its seat")
	_check(travel.tickets.ledger.balance("hero") == starting_balance - 75, "Single fare charged for the outbound leg")
	_check(not travel.leave(), "Cannot climb onto the tracks while in transit")
	world.friday.absolute_minute = 824.0
	travel.advance()
	var middle := travel.vehicle.global_position
	var direction := -travel.vehicle.global_basis.z
	_check(middle.distance_to(west) > 300.0 and middle.distance_to(east) > 300.0, "Outbound railcar follows the intercity line")
	var save: Dictionary = JSON.parse_string(JSON.stringify(game.dinner.state))
	travel.dispose()
	game.dinner.state = save
	travel = Travel.new(world, game)
	travel.advance()
	_check(travel.riding() and travel.vehicle.global_position.is_equal_approx(middle), "Reload restores the exact train position without a second payment")
	world.friday.absolute_minute = 838.0
	travel.advance()
	world.regions.follow(east, true)
	await physics_frame
	await physics_frame
	_check(travel.leave() and world.regions.nearest_stop(game.player.global_position, 3.0) == to,
		"Player disembarks onto the Zavodskoe platform and can use it again")
	_check(travel.panel(to) and _choose(game, "Солнечный Брод"), "Zavodskoe sells a return ticket")
	_check(_choose(game, "Дождаться посадки") and _choose(game, "Сесть на рейс"), "Player boards the return train")
	world.friday.absolute_minute = 863.0
	travel.advance()
	_check(travel.vehicle.global_position.distance_to(middle) < 0.1 and (-travel.vehicle.global_basis.z).dot(direction) < -0.95,
		"Return train traverses the same curve in reverse")
	world.friday.absolute_minute = 877.0
	travel.advance()
	world.regions.follow(west, true)
	await physics_frame
	await physics_frame
	_check(travel.leave() and world.regions.nearest_stop(game.player.global_position, 3.0) == from,
		"Return train unloads at its original platform")
	_check(travel.tickets.arrived_at("hero", to, "train") and travel.tickets.arrived_at("hero", from, "train"),
		"Both completed physical legs are saved as rail journeys")
	_check(travel.tickets.ledger.balance("hero") == starting_balance - 150, "Round trip charges two fares, even after reload")
	travel.dispose()

func _choose(game: Game, prefix: String) -> bool:
	for row in game.rows:
		if str(row[0]).begins_with(prefix):
			row[1].call()
			return true
	return false

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
