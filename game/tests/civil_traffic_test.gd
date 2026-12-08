extends SceneTree

const Traffic := preload("res://core/civil_traffic.gd")
const Regions := preload("res://world/regions.gd")
const Population := preload("res://sim/population.gd")
const Walker := preload("res://core/walker.gd")
const Car := preload("res://core/car.gd")
const Dinner := preload("res://sim/dinner.gd")
const Outings := preload("res://sim/resident_outings.gd")


class Story:
	extends RefCounted
	var landscape := Regions.new()
	var population: Population
	var room := ""
	var region: Node
	var active := true
	var street_people: Node
	var absolute_minute := 480.


class Session:
	extends Node3D
	var mode := "play"
	var visit_was_inside := false
	var minutes := 480.
	var dinner := Dinner.new()
	var friday := Story.new()
	var player := Walker.new()
	var car := Car.new()
	var traffic := Traffic.new()

	func _ready() -> void:
		friday.population = Population.new(dinner.state)
		friday.landscape.configure(friday.population)
		add_child(friday.landscape)
		add_child(player)
		add_child(car)
		add_child(traffic)
		player.position = Vector3(0, .05, 205)
		traffic.reset(self)
		traffic.set_physics_process(false)


var game: Session
var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, reason: String) -> void:
	if not ok:
		push_error(reason)
		failures += 1


func advance(count: int) -> void:
	for i in count:
		await physics_frame
		game.friday.absolute_minute += 1.6 / 60.
		game.traffic._physics_process(1. / 60.)


func run() -> void:
	game = Session.new()
	root.add_child(game)
	await advance(3)
	check(
		game.traffic.fleet.has("brod.196") and game.traffic.fleet.has("brod.197"),
		"Two separate jobs must be visible on the starting street before the prologue ends"
	)
	if not game.traffic.fleet.has("brod.196"):
		quit(1)
		return
	var run: Dictionary = game.traffic.fleet["brod.196"]
	var vehicle: Node3D = run.body
	var initial := vehicle.position
	check(
		initial.distance_to(game.player.position) > 32.,
		"Keep initial spawns out of the player's personal space"
	)
	await advance(75)
	check(vehicle.position.distance_to(initial) > 4., "Wheels must travel along the lane")
	game.player.position = vehicle.position - vehicle.basis.z * 14.
	await advance(240)
	check(
		run.speed < .5 and vehicle.position.distance_to(game.player.position) > 2.,
		"The car must stop in front of the walker"
	)
	var stopped := vehicle.position
	game.player.position.x -= 5.
	await advance(104)
	check(
		vehicle.position.distance_to(stopped) > 1.,
		"The car must proceed when the pedestrian clears the lane"
	)
	game.car.position = vehicle.position - vehicle.basis.z * 14.
	game.car.rotation.y = vehicle.rotation.y
	game.car.reset_motion()
	await advance(230)
	check(
		run.speed < .55 and vehicle.position.distance_to(game.car.position) > 3.7,
		"Do not drive through a parked vehicle"
	)
	for id: String in game.traffic.fleet:
		check(
			(
				game.friday.population.at(490, id).activity == "driving"
				and Outings.at(game.friday.population.people[id], 490).is_empty()
			),
			"Driver cannot also be on foot: " + id
		)
	var passenger_bus := Node3D.new()
	game.add_child(passenger_bus)
	game.traffic.claim_ticket_bus(passenger_bus, "brod_loop")
	game.traffic.claim_ticket_bus(passenger_bus, "brod_loop")
	check(
		passenger_bus.get_child_count() == 1 and not game.traffic.fleet.has("brod.198"),
		"Boarding the scheduled bus hands off the one resident and one bus"
	)
	game.friday.absolute_minute = 550.
	game.player.position = game.friday.landscape.stop("lipki_station")
	game.friday.landscape.follow(game.player.position, true)
	await advance(40)
	check(
		game.traffic.fleet.has("lipki.050") or game.traffic.fleet.has("lipki.051"),
		"Village traffic uses the actual suburban road"
	)
	game.friday.room = "home"
	await advance(2)
	check(game.traffic.fleet.is_empty(), "Unobserved street cars release their bodies")
	print("Civilian traffic checks: ", failures, " failed")
	game.queue_free()
	for i in 4:
		await process_frame
	quit(1 if failures else 0)
