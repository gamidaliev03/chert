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
	await station_queue()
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


func station_queue() -> void:
	game.player.position = Vector3(7.1, .05, 161.5)
	game.friday.landscape.follow(game.player.position, true)
	await advance(2)
	for id: String in game.traffic.fleet.keys():
		game.traffic._remove(id, false)
	game.traffic._check = 1000.0
	var leader := line_fixture("brod.196", 142.0)
	var follower := line_fixture("brod.197", 128.0)
	var min_gap := INF
	for _frame in 330:
		await advance(1)
		var gap: float = leader.body.position.z - follower.body.position.z
		gap -= (leader.body.length_m + follower.body.length_m) * .5
		min_gap = minf(min_gap, gap)
	check(
		leader.speed < .12 and follower.speed < .12 and follower.halt == "queue",
		"The driver and follower stop one after another when a pedestrian blocks Sadovaya"
	)
	check(min_gap >= .65 and min_gap < 2.0, "A physical gap remains between the two stopped coaches")
	var halted: float = follower.body.position.z
	game.player.position.x = 1.0
	await advance(204)
	var resumed: float = follower.body.position.z - halted
	check(resumed > 6.0, "The queue moves again after the crossing clears")
	print("Sadovaya queue: minimum bumper gap %.2f m, follower advanced %.2f m in 3.4 s" % [min_gap, resumed])

	var camera := Camera3D.new()
	game.add_child(camera)
	camera.position = Vector3(7.1, 3.4, 128.0)
	camera.look_at(leader.body.position + Vector3.UP, Vector3.UP)
	camera.make_current()
	check(game.traffic._visible_from_camera(leader.body.position), "The visible vehicle is in frame")
	game.traffic._select(game.player.position, 1081.0)
	check(game.traffic.fleet.has("brod.196"), "End of shift keeps a visible driver present")
	camera.look_at(camera.position + Vector3.FORWARD, Vector3.UP)
	game.traffic._select(game.player.position, 1081.0)
	check(not game.traffic.fleet.has("brod.196"), "An off-shift driver can leave after a blind turn")
	camera.queue_free()


func line_fixture(id: String, z: float) -> Dictionary:
	var duty: Dictionary = Traffic.Duties.RUNS[id]
	var curve := Traffic.Routes.make(game.friday.landscape, duty.line)
	var road_car := Traffic.Vehicle.new()
	road_car.build(id, duty, false)
	game.traffic.add_child(road_car)
	var item := {
		"body": road_car, "curve": curve, "at": curve.get_closest_offset(Vector3(7.1, .055, z)),
		"leg": duty.line, "speed": duty.pace, "sensor": 0.0, "clearance": 36.0,
		"halt": "", "hold": 0.0, "stop": -1, "calls": PackedFloat32Array(),
	}
	game.traffic.fleet[id] = item
	game.traffic._place(item, item.at)
	return item
