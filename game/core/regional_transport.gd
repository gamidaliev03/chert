extends RefCounted

const Transport = preload("res://sim/transport.gd")
const Population = preload("res://sim/population.gd")
const Routine := preload("res://sim/routine.gd")
const WATER_PRICE := 60
const SANDWICH_PRICE := 130
const BUS = preload("res://vehicles/minibus.glb")
const TRAIN = preload("res://vehicles/railcar.glb")
const STICKER = preload("res://world/textures/brewery-horse.webp")

const HERO := "hero"
const LABELS := {
	"brod_station": "Автостанция Солнечного Брода",
	"brod_sadovaya": "Садовая",
	"brod_market": "Городской рынок",
	"brod_pier": "Набережная Солнечного Брода",
	"advokatura_pier": "Остров адвокатуры",
	"brod_rail_station": "Солнечный Брод · Платформа",
	"zavodskoe_rail_station": "Заводское · Платформа",
}

var world
var game
var lost_effects
var tickets: Transport
var vehicle: Node3D
var seat: Node3D
var vehicle_kind := ""
var displayed_phase := ""
var route_key := ""
var route_points := PackedVector3Array()
var route_distances := PackedFloat32Array()

func _init(open_world, running_game, belongings = null) -> void:
	lost_effects = belongings
	world = open_world
	game = running_game
	tickets = Transport.new(game.dinner.state)

func panel(stop_id: String) -> bool:
	var stop: Vector3 = world.regions.stop(stop_id)
	if riding() or not stop.is_finite() or _flat_distance(game.player.global_position, stop) > 6.0:
		return false
	var rows: Array = []
	var now := _minute()
	var status := tickets.stage(HERO, now)
	var body := "Выбери направление. Билет действует на указанный рейс."
	if not status.is_empty() and status.trip.from == stop_id:
		var trip: Dictionary = status.trip
		body = "Билет до %s. Отправление в %s. Прибытие в %s." % [
			_label(trip.to), _clock(int(trip.depart)), _clock(int(trip.arrive)),
		]
		if trip.has("sponsor"):
			body += " Место согласовано с проходной."
		if trip.has("parcels"):
			body += " Почтовая сумка в багажнике. Водитель сдаст её у остановки."
		match str(status.phase):
			"boarding":
				rows.append(["Сесть на рейс", _board.bind(stop_id)])
			"waiting":
				rows.append(["Дождаться посадки", _wait_at_stop.bind(stop_id)])
			"missed":
				rows.append(["Поменять билет на следующий рейс", _buy.bind(stop_id, trip.to)])
	elif status.is_empty():
		var preferred := ""
		if world.has_method("travel_goal"):
			preferred = str(world.travel_goal(stop_id))
		for trip in tickets.trips(stop_id, now):
			if _complete_route(trip):
				var price := tickets.fare(HERO, trip)
				var depart := _clock(int(trip.depart))
				if floori(int(trip.depart) / 1440.0) > floori(now / 1440.0):
					depart = "завтра " + depart
				var label := "%s  ·  %s" % [_label(str(trip.to)), depart]
				var row: Array
				if trip.kind == "bus" and not tickets.seat_invitation(HERO, stop_id, str(trip.to)).is_empty():
					row = [label + " · место от проходной", _buy.bind(stop_id, trip.to, true)]
				elif price > tickets.ledger.balance(HERO):
					row = [label + " · везти почту за билет", _mail.bind(stop_id, trip.to)]
				else:
					row = [label + " · %d ₽" % price, _buy.bind(stop_id, trip.to)]
				if preferred == trip.to:
					row[0] = "◆ " + str(row[0])
					rows.push_front(row)
					body = "По пути к цели · " + _label(preferred)
				else:
					rows.append(row)
		if rows.is_empty():
			body = "Ближайших рейсов здесь пока нет."
	else:
		body = "У тебя билет с остановки «%s»." % _label(status.trip.from)
	if not status.is_empty():
		var refund := int(status.trip.get("paid", 0))
		rows.append(["Сдать билет" + (" · вернуть %d ₽" % refund if refund > 0 else ""), _cancel.bind(stop_id)])
	if world.friday.has_method("drink_water"):
		rows.append(["Дорожный буфет  ·  вода и еда", _buffet.bind(stop_id, "")])
	if world.get("taxi") != null and world.taxi.STOPS.has(stop_id):
		rows.append(["Такси Костика  ·  %d ₽" % world.taxi.Calls.FARE, world.taxi.panel])
	rows.append(["Отойти", game._close])
	var kicker := "ЭЛЕКТРИЧКА" if stop_id.ends_with("_rail_station") else "РАСПИСАНИЕ"
	game._open("regional_travel", kicker, _label(stop_id), body, rows)
	return true

func riding() -> bool:
	return tickets.state.riders.has(HERO)


func passenger_action() -> void:
	if not riding():
		return
	var status := tickets.stage(HERO, _time())
	if status.phase == "arrived":
		leave()
		return
	var trip: Dictionary = status.trip
	var route := str(trip.id)
	var minutes := maxi(0, int(trip.arrive) - _minute())
	var line := "Выйти нужно на остановке «%s». По расписанию прибытие в %s, ещё %d мин." % [
		_label(trip.to), _clock(int(trip.arrive)), minutes]
	var story: Dictionary = game.dinner.state.get("serial", {})
	if story.get("phase") == "reckoning" and story.get("flags", {}).get("escort") == "escort":
		line += "\nМама придерживает крышку. «Спи, Тёма. Я на поворотах тебя подержу»."
	elif trip.kind == "train":
		line += "\nЗа стенкой кто-то выигрывает партию в домино. Судя по звуку, кулаком."
	elif trip.kind == "ferry":
		line += "\nВода шуршит о борт. На скамейке нацарапано «Укачало даже буквы»."
	else:
		line += "\n«У конечной разбужу, — обещает водитель. — Только ты тоже не проспи»."
	line += "\n\nВремя в пути пройдёт как обычно."
	var rows := [["Дремать до прибытия", _arrive.bind(route)]]
	if world.friday.has_method("drink_water"):
		rows.append(["Вода и еда в пути", _buffet.bind(str(trip.from), route)])
	if trip.kind=="bus" and game.get("cabin")!=null and game.cabin.blocker()=="":
		rows.append(["В салон · пять попутчиков",game.cabin.scheduled.bind(route)])
	rows.append(["Остаться у окна", game._close])
	game._open("regional_passenger", "В ПУТИ", _label(trip.to), line, rows)


func _arrive(route: String) -> void:
	if not riding() or str(tickets.state.riders.hero.id) != route:
		return
	var target := int(tickets.state.riders.hero.arrive)
	if target <= _time():
		return
	game._close()
	world.friday.absolute_minute = float(target)
	# Keep the rider on the seat. The normal clock step still processes
	# hunger, accrued interest and deadlines before the player disembarks.
	if world.friday.has_method("_step_clock"):
		world.friday._step_clock()
	advance()
	world.regions.follow(game.player.global_position, true)
	if game.has_method("_follow_camera"):
		game.reset_camera = true


func _at_counter(stop_id: String, route: String) -> bool:
	if not route.is_empty():
		return riding() and str(tickets.state.riders.hero.id) == route
	return not riding() and _flat_distance(game.player.global_position, world.regions.stop(stop_id)) < 6.


func _buffet(stop_id: String, route: String) -> void:
	if not _at_counter(stop_id, route):
		return
	var rows := []
	var money := tickets.ledger.balance(HERO)
	var water := float(world.friday.hygiene.body.water) / Routine.FULL_WATER
	var meal := float(world.friday.week.satiety())
	var line := "Запас воды %d%%. Сытость %d%%. У тебя %d ₽." % [roundi(water * 100), roundi(meal * 100), money]
	if water < .995 and money >= WATER_PRICE:
		rows.append(["Выпить минералку · %d ₽" % WATER_PRICE, _serve.bind(stop_id, route, "water")])
	elif water < .15 and money < WATER_PRICE:
		line += "\n«Прибереги мелочь на дорогу. Возьми у нас стакан»."
		rows.append(["Попросить воды из кулера", _serve.bind(stop_id, route, "cup")])
	if meal < .995 and money >= SANDWICH_PRICE:
		rows.append(["Съесть бутерброд · %d ₽" % SANDWICH_PRICE, _serve.bind(stop_id, route, "sandwich")])
	if rows.is_empty():
		line += "\nТы сыт и пить пока не хочется." if water >= .995 and meal >= .995 else "\nМинералка стоит %d ₽. Бутерброд — %d ₽. Не хватает денег." % [WATER_PRICE, SANDWICH_PRICE]
	rows.append(["К расписанию", panel.bind(stop_id)] if route.is_empty() else ["К своему месту", passenger_action])
	game._open("regional_buffet", "БУФЕТ", _label(stop_id) if route.is_empty() else "У окна", line, rows)


func _serve(stop_id: String, route: String, item: String) -> void:
	if not _at_counter(stop_id, route):
		return
	var water := float(world.friday.hygiene.body.water) / Routine.FULL_WATER
	var cost := WATER_PRICE
	if item == "sandwich":
		if world.friday.week.satiety() >= .995:
			return
		cost = SANDWICH_PRICE
	elif item == "cup":
		if water >= .15 or tickets.ledger.balance(HERO) >= WATER_PRICE:
			return
		cost = 0
	elif item != "water" or water >= .995:
		return
	if cost > 0 and not tickets.ledger.transfer(HERO, "buffet_" + stop_id, cost, "travel_" + item):
		return
	if item == "sandwich":
		world.friday.week.eat(item)
	else:
		world.friday.hygiene.hydrate()
	game.sound.effect("plate")
	game._save()
	_buffet(stop_id, route)


func rail_camera() -> Node3D:
	return vehicle if vehicle_kind == "train" and riding() else null

func advance() -> void:
	var status := tickets.stage(HERO, _time())
	var phase: String = status.get("phase", "")
	if phase not in ["boarding", "boarded", "riding", "arrived"]:
		_remove_vehicle()
		displayed_phase = phase
		return
	var trip: Dictionary = status.trip
	var kind: String = trip.kind
	if not is_instance_valid(vehicle) or kind != vehicle_kind:
		_make_vehicle(kind)
	if kind == "bus" and is_instance_valid(game.get("traffic")):
		game.traffic.claim_ticket_bus(vehicle, str(trip.route))
	if kind == "bus" and lost_effects != null:
		lost_effects.hook_bus(seat, str(trip.route))
	_place_vehicle(status)
	if riding():
		game.player.global_position = seat.global_position
		game.player.stop()
		if is_instance_valid(game.player.visual):
			game.player.visual.hide()
	if phase == "arrived" and displayed_phase != "arrived":
		game.hud.message("Прибыли. F — выйти у остановки.")
		game._save()
	displayed_phase = phase

func leave() -> bool:
	if not riding():
		return false
	var status := tickets.stage(HERO, _time())
	if status.phase != "arrived":
		game.hud.message("Выход на остановке «%s»." % _label(status.trip.to))
		return false
	var stop_id: String = status.stop
	var stop: Vector3 = world.regions.stop(stop_id)
	if not stop.is_finite():
		return false
	world.regions.follow(stop, true)
	var outside := _clear_exit(stop)
	if not outside.is_finite() or not tickets.disembark(HERO, stop_id, _minute(), true):
		game.hud.message("Выход загорожен. Попробуй выйти ещё раз.")
		return false
	game.player.global_position = outside
	game.player.stop()
	if is_instance_valid(game.player.visual):
		game.player.visual.show()
	_remove_vehicle()
	displayed_phase = ""
	game.hud.message(_label(stop_id))
	game._save()
	return true

func dispose() -> void:
	# OpenWorld can exit while Main itself is freeing its children.
	# Never detach a sibling synchronously during that traversal.
	_remove_vehicle(false)
	if is_instance_valid(game.player) and is_instance_valid(game.player.visual):
		game.player.visual.show()

func _buy(from: String, to: String, invited := false) -> void:
	var trip := tickets.next_trip(from, to, _minute())
	if trip.is_empty() or not _complete_route(trip) or not tickets.buy(HERO, from, to, _minute(), invited):
		game.hud.message("Билет не выдали. Проверь деньги и рейс.")
	else:
		game.sound.effect("terminal")
		game._save()
	panel(from)


func _cancel(stop_id: String) -> void:
	if not tickets.cancel(HERO):
		game.hud.message("Этот билет уже погашен.")
		return
	advance()
	game._save()
	panel(stop_id)


func _mail(from: String, to: String) -> void:
	var trip := tickets.next_trip(from, to, _minute())
	if trip.is_empty() or not _complete_route(trip) or not tickets.take_mail(HERO, from, to, _minute()):
		game.hud.message("На этот рейс почта уже ушла.")
		return
	game.sound.effect("terminal")
	game._save()
	panel(from)

func _wait_at_stop(stop_id: String) -> void:
	var status := tickets.stage(HERO, _time())
	if status.get("phase") != "waiting" or status.get("stop") != stop_id:
		return
	var point: Vector3 = world.regions.stop(stop_id)
	if not point.is_finite() or _flat_distance(game.player.global_position, point) > 6.0:
		return
	world.friday.absolute_minute = maxf(_time(), float(status.trip.depart) - Transport.BOARDING_MINUTES + 1.0)
	if world.friday.has_method("_step_clock"):
		world.friday._step_clock()
	advance()
	game._save()
	panel(stop_id)

func _board(stop_id: String) -> void:
	var stop: Vector3 = world.regions.stop(stop_id)
	var status := tickets.stage(HERO, _time())
	if not stop.is_finite() or _flat_distance(game.player.global_position, stop) > 6.0:
		return
	if status.get("phase") != "boarding" or not _complete_route(status.trip):
		game.hud.message("Посадка на этот рейс сейчас закрыта.")
		return
	if tickets.board(HERO, stop_id, _minute()):
		advance()
		game._close()
		game.sound.effect("door")
		game.hud.message("До «%s». F — доехать до остановки." % _label(status.trip.to))
		game._save()

func _make_vehicle(kind: String) -> void:
	_remove_vehicle()
	vehicle_kind = kind
	if kind == "bus":
		vehicle = BUS.instantiate() as Node3D
		var anchor := vehicle.find_child("StickerAnchor", true, false) as Node3D
		if is_instance_valid(anchor):
			var sticker := MeshInstance3D.new()
			var quad := QuadMesh.new()
			quad.size = Vector2(1.47, 0.278)
			sticker.mesh = quad
			var material := StandardMaterial3D.new()
			material.albedo_texture = STICKER
			material.roughness = 0.92
			sticker.material_override = material
			sticker.position.z = 0.003
			anchor.add_child(sticker)
		seat = vehicle.find_child("Seat_01", true, false) as Node3D
	elif kind == "train":
		vehicle = TRAIN.instantiate() as Node3D
		seat = vehicle.find_child("TrainSeat", true, false) as Node3D
	else:
		vehicle = _ferry()
		seat = vehicle.get_node("ForedeckSeat")
	if not is_instance_valid(seat):
		seat = Node3D.new()
		seat.position.y = 0.9
		vehicle.add_child(seat)
	game.add_child(vehicle)

func _remove_vehicle(detach:=true) -> void:
	if is_instance_valid(vehicle):
		vehicle.hide()
		if detach and is_instance_valid(vehicle.get_parent()):
			vehicle.get_parent().remove_child(vehicle)
		vehicle.queue_free()
	vehicle = null
	seat = null
	vehicle_kind = ""
	route_key = ""

func _place_vehicle(status: Dictionary) -> void:
	var trip: Dictionary = status.trip
	var route: Dictionary = tickets.routes[trip.route]
	var from: String = status.get("segment_from", "")
	var to: String = status.get("segment_to", "")
	var progress: float = float(status.get("progress", 0))
	if from.is_empty() or to.is_empty():
		var stop: String = status.stop
		if stop == trip.to and status.phase == "arrived":
			from = route.stops[int(trip.destination) - 1]
			to = stop
			progress = 1.0
		else:
			var index: int = route.stops.find(stop)
			if stop == trip.from:
				index = int(trip.origin)
			from = stop
			to = route.stops[index + 1]
			progress = 0.0
	_set_segment(from, to, trip.kind)
	if route_points.size() < 2:
		return
	var distance := progress * route_distances[-1]
	var low := 0
	var high := route_distances.size() - 1
	while high - low > 1:
		var middle := (low + high) >> 1
		if route_distances[middle] < distance:
			low = middle
		else:
			high = middle
	var segment := maxf(0.01, route_distances[high] - route_distances[low])
	var at := route_points[low].lerp(route_points[high], clampf((distance - route_distances[low]) / segment, 0.0, 1.0))
	var direction := route_points[high] - route_points[low]
	if direction.length_squared() > 0.0001:
		if trip.kind == "train":
			vehicle.global_basis = Basis.looking_at(direction, Vector3.UP)
		else:
			vehicle.rotation.y = atan2(-direction.x, -direction.z)
	if trip.kind == "train":
		at.y += 0.125
	vehicle.global_position = at

func _set_segment(from: String, to: String, kind: String) -> void:
	var key := kind + "/" + from + "/" + to
	if key == route_key:
		return
	route_key = key
	route_points = _route_leg(from, to, kind).duplicate()
	route_distances = PackedFloat32Array()
	if route_points.size() < 2:
		return
	if kind == "ferry":
		_dock_end(from, true)
		_dock_end(to, false)
	route_distances.append(0.0)
	for index in range(1, route_points.size()):
		route_distances.append(route_distances[-1] + route_points[index - 1].distance_to(route_points[index]))

func _dock_end(stop: String, first: bool) -> void:
	var pier: Vector3 = world.regions.stop(stop)
	var point: Vector3 = route_points[0] if first else route_points[-1]
	var away := Vector3(point.x - pier.x, 0.0, point.z - pier.z).normalized()
	var alongside := Vector3(pier.x, point.y, pier.z) + away * 6.0
	# The stops are on the quay. Each hull berths in the dredged channel beside
	# the passenger pontoon, clear of the shore and the small launch.
	if stop == "brod_pier":
		alongside = Vector3(pier.x + 10.5, point.y, pier.z + 19.0)
	elif stop == "advokatura_pier":
		alongside = Vector3(pier.x - 8.5, point.y, pier.z + 18.0)
	if first:
		route_points.insert(0, alongside)
	else:
		route_points.append(alongside)

func _complete_route(trip: Dictionary) -> bool:
	var route: Dictionary = tickets.routes[trip.route]
	for index in range(int(trip.origin), int(trip.destination)):
		var leg := _route_leg(route.stops[index], route.stops[index + 1], trip.kind)
		if leg.size() < 2:
			return false
	return true

func _route_leg(from: String, to: String, kind: String) -> PackedVector3Array:
	if kind == "train":
		return world.regions.rail_route(from, to)
	return world.regions.route(from, to)

func _clear_exit(stop: Vector3) -> Vector3:
	var space: PhysicsDirectSpaceState3D = game.player.get_world_3d().direct_space_state
	var right := Vector3.RIGHT if not is_instance_valid(vehicle) else vehicle.global_basis.x
	var forward := Vector3.FORWARD if not is_instance_valid(vehicle) else -vehicle.global_basis.z
	var radius := 2.7 if vehicle_kind == "bus" else 4.2
	var offsets := [right * radius, -right * radius, forward * 4.0, -forward * 4.0,
		(right - forward) * radius, (forward - right) * radius]
	if vehicle_kind == "train":
		var along := Vector3(forward.x, 0.0, forward.z).normalized()
		var platform := stop - vehicle.global_position
		platform = Vector3(platform.x, 0.0, platform.z).normalized()
		offsets = [Vector3.ZERO, along * 1.5, -along * 1.5, platform * 0.65]
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.68
	capsule.radius = 0.29
	for offset in offsets:
		var at: Vector3 = stop + offset
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 3.0, at - Vector3.UP * 4.0, 1)
		var ground := space.intersect_ray(ray)
		if ground.is_empty() or ground.normal.y < 0.68:
			continue
		var exit: Vector3 = ground.position + Vector3.UP * 0.055
		var clearance := PhysicsShapeQueryParameters3D.new()
		clearance.shape = capsule
		clearance.transform = Transform3D(Basis.IDENTITY, exit + Vector3.UP * capsule.height * 0.5)
		clearance.collision_mask = 1
		if space.intersect_shape(clearance, 1).is_empty():
			return exit
	return Vector3.INF

func _ferry() -> Node3D:
	var boat := Node3D.new()
	boat.name = "RegionalFerry"
	_box(boat, Vector3(0, -0.36, 0.4), Vector3(6.7, 1.36, 14.1), Color("#36566c"))
	_box(boat, Vector3(0, 0.41, 0.0), Vector3(6.9, 0.20, 14.6), Color("#b1a99a"))
	_box(boat, Vector3(0, 1.61, 3.0), Vector3(4.48, 2.20, 4.9), Color("#d8d5c8"))
	_box(boat, Vector3(0, 2.94, 3.0), Vector3(5.05, 0.29, 5.32), Color("#36566c"))
	_box(boat, Vector3(0, 2.0, 0.50), Vector3(3.89, 0.62, 0.12), Color("#719097"))
	for side in [-1, 1]:
		var x: float = side * 3.26
		_box(boat, Vector3(x, 1.43, -1.4), Vector3(0.06, 0.08, 11.5), Color("#d1d2c0"))
		for z in [-6.9, -4.1, -1.3, 1.5, 4.1]:
			_box(boat, Vector3(x, 0.99, z), Vector3(0.075, 0.89, 0.08), Color("#bec8bf"))
	_box(boat, Vector3(-1.3, 0.88, -3.3), Vector3(2.53, 0.14, 0.49), Color("#a27851"))
	var passenger := Node3D.new()
	passenger.name = "ForedeckSeat"
	passenger.position = Vector3(-0.65, 0.51, -3.7)
	boat.add_child(passenger)
	return boat

func _box(parent: Node3D, at: Vector3, size: Vector3, tint: Color) -> void:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.83
	node.mesh = mesh
	node.material_override = material
	node.position = at
	parent.add_child(node)

func _label(stop: String) -> String:
	if LABELS.has(stop):
		return LABELS[stop]
	var id := stop.trim_suffix("_station")
	for row in Population.ATLAS:
		if row[0] == id:
			return str(row[1])
	return stop

func _clock(absolute: int) -> String:
	var minute := posmod(absolute, 1440)
	return "%02d:%02d" % [floori(float(minute) / 60.0), minute % 60]

func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))

func _time() -> float:
	return float(world.friday.absolute_minute)

func _minute() -> int:
	return floori(_time())
