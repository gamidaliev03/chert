extends RefCounted

const Freight := preload("res://sim/factory_freight.gd")
const Routes := preload("res://world/factory_routes.gd")
const Truck := preload("res://vehicles/traffic/freight_truck.gd")
const Reach := preload("res://core/interaction_reach.gd")
const PREFIX := "freight:"
const PAD := 5.4
const SIGHT := 145.0
const CRUISE := 21.0

var world
var game
var story
var rules: Freight
var routes := {}
var trucks := {}
var lengths := {}
var sensors := {}
var _hull := BoxShape3D.new()


func _init(district) -> void:
	world = district
	game = world.game
	story = world.friday
	rules = world.mayor.freight
	_hull.size = Vector3(Truck.WIDTH - .06, 1.16, .16)
	for gate: String in Freight.ORDERS:
		var path := Routes.plan(world.regions, gate)
		if path.get_baked_length() > PAD * 2.0 + 12.0:
			routes[gate] = path
			lengths[gate] = path.get_baked_length() - PAD * 2.0
	if riding():
		var gate := str(rules.book.passenger)
		_visual(gate, float(rules.book.active[gate].distance))
		_seat_passenger(gate)


func riding() -> bool:
	var gate := str(rules.book.passenger)
	return story.room.is_empty() and routes.has(gate) and rules.book.active.has(gate)


func vehicle() -> Node3D:
	return trucks.get(str(rules.book.passenger))


func update(delta: float) -> void:
	var hero: Vector3 = game.player.global_position
	var minute := int(story.absolute_minute)
	rules.brew(minute, world.mayor.BREWERIES)
	if not story.room.is_empty() and not str(rules.book.passenger).is_empty():
		rules.book.passenger = ""
		game.player.show()
	for gate: String in routes:
		var origin := _pose(gate, 0.0).origin
		if not rules.book.active.has(gate) and rules.can_dispatch(gate, minute):
			if trucks.has(gate) and trucks[gate].global_position.distance_squared_to(origin) > 8.0 * 8.0:
				if _seen(trucks[gate].global_position):
					continue
				_drop(gate)
			if hero.distance_squared_to(origin) > 32.0 * 32.0 and posmod(minute, 1440) >= int(Freight.ORDERS[gate].minute):
				rules.dispatch(gate, lengths[gate], minute)
		var job: Dictionary = rules.book.active.get(gate, {})
		var along := float(job.get("distance", 0.0))
		var pose := _pose(gate, along)
		var near: bool = story.room.is_empty() and pose.origin.distance_squared_to(hero) < SIGHT * SIGHT
		var present: bool = near or gate == str(rules.book.passenger)
		if job.is_empty() and not rules.can_dispatch(gate, minute):
			if trucks.has(gate) and not _seen(trucks[gate].global_position):
				_drop(gate)
			continue
		if present:
			_visual(gate, along)
			story.street_people.withdraw([Freight.ORDERS[gate].driver])
		elif trucks.has(gate):
			var truck: Truck = trucks[gate]
			if not _seen(truck.global_position):
				_drop(gate)
		if job.is_empty():
			continue
		if int(job.arrived) >= 0:
			if minute - int(job.arrived) >= 12 and gate != str(rules.book.passenger):
				_receive(gate)
		else:
			_drive(gate, job, pose, delta, minute)
		if gate == str(rules.book.passenger):
			_seat_passenger(gate)


func park() -> void:
	for truck: Truck in trucks.values():
		truck.collision_layer = 0
		truck.hide()


func _drive(gate: String, job: Dictionary, pose: Transform3D, delta: float, minute: int) -> void:
	var remaining := float(job.length) - float(job.distance)
	var pace := minf(CRUISE, sqrt(maxf(0.0, 8.5 * remaining)))
	var clearance := remaining + .72
	if trucks.has(gate):
		var truck: Truck = trucks[gate]
		var sense: Dictionary = sensors.get_or_add(gate, {"wait": 0.0, "gap": 30.0})
		sense.wait -= delta
		if sense.wait <= 0.0:
			sense.wait = .13
			sense.gap = _clearance(truck, pose, float(job.speed), gate == str(rules.book.passenger))
		clearance = minf(clearance, float(sense.gap))
		pace = minf(pace, sqrt(maxf(0.0, 7.6 * (clearance - .68))))
	var speed := move_toward(float(job.speed), pace, delta * (5.6 if pace < float(job.speed) else 3.2))
	var distance := minf(remaining, minf(speed * delta, maxf(0.0, clearance - .64)))
	var docking := remaining <= .07 and clearance > .66
	if docking:
		distance = remaining
	if trucks.has(gate):
		var truck: Truck = trucks[gate]
		var sense: Dictionary = sensors[gate]
		sense.gap = maxf(0.0, float(sense.gap) - distance)
		truck.global_transform = _pose(gate, float(job.distance) + distance)
		truck.animate(distance, pace < float(job.speed) or pace < .5)
	rules.move(gate, distance, speed, minute)


func _clearance(truck: Truck, pose: Transform3D, speed: float, aboard: bool) -> float:
	var forward := -pose.basis.z
	var start := pose.origin + forward * (Truck.LENGTH * .5) + Vector3.UP * 1.22
	var reach := 5.5 + speed * .35 + speed * speed / 8.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _hull
	query.collision_mask = 2 | 4
	query.transform = Transform3D(pose.basis, start)
	var excluded: Array[RID] = [truck.get_rid()]
	if aboard:
		excluded.append(game.player.get_rid())
	query.exclude = excluded
	var space := truck.get_world_3d().direct_space_state
	if not space.intersect_shape(query, 1).is_empty():
		return 0.0
	query.motion = forward * reach
	var fraction := space.cast_motion(query)
	var clearance := reach * float(fraction[0]) if fraction.size() > 0 else reach
	for row: Dictionary in story.street_people.actors.values():
		var pedestrian: Node3D = row.actor
		if not is_instance_valid(pedestrian):
			continue
		var offset := pedestrian.global_position + Vector3.UP * 1.0 - start
		var ahead := forward.dot(offset)
		if ahead >= -.2 and absf(offset.y) < 1.65 and absf(pose.basis.x.dot(offset)) < Truck.WIDTH * .5 + .42:
			clearance = minf(clearance, maxf(0.0, ahead - .5))
	return clearance


func _pose(gate: String, along: float) -> Transform3D:
	var curve: Curve3D = routes[gate]
	var at := clampf(along + PAD, PAD, curve.get_baked_length() - PAD)
	var direction := curve.sample_baked(at + .75) - curve.sample_baked(at - .75)
	return Transform3D(Basis.looking_at(direction.normalized(), Vector3.UP), curve.sample_baked(at))


func _visual(gate: String, along: float) -> void:
	if trucks.has(gate):
		return
	var id := str(Freight.ORDERS[gate].driver)
	var person: Dictionary = story.population.people[id]
	var truck := Truck.new()
	truck.name = gate + "_truck"
	truck.sync_to_physics = false
	world.regions.add_child(truck)
	truck.build(id, str(person.name).get_slice(" ", 0) in story.population.FEMALE)
	truck.global_transform = _pose(gate, along)
	trucks[gate] = truck


func _drop(gate: String) -> void:
	var truck: Truck = trucks[gate]
	truck.collision_layer = 0
	truck.hide()
	truck.queue_free()
	trucks.erase(gate)
	sensors.erase(gate)


func _seen(at: Vector3) -> bool:
	var camera: Camera3D = game.camera
	return at.distance_squared_to(camera.global_position) < 330.0 * 330.0 and camera.is_position_in_frustum(at + Vector3.UP * 1.6)


func spot() -> String:
	if riding():
		return PREFIX + "ride"
	if not story.room.is_empty() or game.driving:
		return ""
	var hero: Vector3 = game.player.global_position
	for gate: String in trucks:
		var body: Truck = trucks[gate]
		var offset := body.global_position - hero
		if offset.length_squared() > 5.0 * 5.0 or absf(offset.y) > 2.4:
			continue
		if not Reach.clear(game.get_world_3d(), hero, body.global_position):
			continue
		var job: Dictionary = rules.book.active.get(gate, {})
		if job.is_empty():
			if body.global_position.distance_squared_to(_pose(gate, 0.0).origin) < 1.0 and rules.can_dispatch(gate, int(story.absolute_minute)):
				return PREFIX + "dispatch/" + gate
		elif int(job.arrived) >= 0:
			return PREFIX + "receive/" + gate
	return ""


func prompt(id: String) -> String:
	var action := id.trim_prefix(PREFIX).get_slice("/", 0)
	match action:
		"ride":
			var job: Dictionary = rules.book.active[str(rules.book.passenger)]
			return "F / E · Выйти из кабины" if int(job.arrived) >= 0 else "Поставка в пути · %d м" % roundi(float(job.length) - float(job.distance))
		"dispatch":
			return "E · Водитель у погрузки"
		"receive":
			return "E · Принять поставку у грузовика"
	return ""


func interact(id: String) -> bool:
	if spot() != id:
		return false
	var action := id.trim_prefix(PREFIX).split("/")
	if action[0] == "ride":
		_leave_vehicle()
	elif action[0] == "dispatch":
		var gate := action[1]
		var driver := str(Freight.ORDERS[gate].driver)
		game._open("freight_waybill", "ОТГРУЗКА", str(story.population.people[driver].name), "Груз на площадке. Сначала склад выдаёт накладную, затем машина идёт к разгрузке.", [
			["Отправить груз и ехать пассажиром", _dispatch.bind(gate, true)],
			["Отправить груз, остаться на проходной", _dispatch.bind(gate, false)],
			["Отойти", game._close],
		])
	elif action[0] == "receive":
		_receive(action[1])
	return true


func marker() -> Dictionary:
	var gate := str(rules.book.get("tracked", ""))
	if not routes.has(gate) or not rules.book.active.has(gate):
		return {}
	return {"name": "Поставка «Пузырчатого коня»", "at": _pose(gate, lengths[gate]).origin}


func telemetry() -> Dictionary:
	var runs := {}
	for gate: String in rules.book.active:
		if routes.has(gate):
			var job: Dictionary = rules.book.active[gate]
			var at := _pose(gate, float(job.distance)).origin
			runs[gate] = {"at": [at.x, at.y, at.z], "distance": job.distance, "length": job.length,
				"speed": job.speed, "visible": trucks.has(gate), "arrived": job.arrived, "driver": job.driver, "to": job.to}
	return {"passenger": rules.book.passenger, "active": runs, "receipts": rules.book.receipts.size()}


func _dispatch(gate: String, passenger: bool) -> void:
	if not rules.dispatch(gate, lengths[gate], int(story.absolute_minute)):
		return
	rules.book.tracked = gate
	if passenger:
		rules.book.passenger = gate
		_seat_passenger(gate)
		game.reset_camera = true
	game._close()
	game._save()


func _seat_passenger(gate: String) -> void:
	if not trucks.has(gate):
		return
	var body: Truck = trucks[gate]
	game.player.global_position = body.to_global(Vector3(.53, .68, -2.0))
	game.player.heading = body.rotation.y
	game.player.hide()
	game.player.stop()


func _leave_vehicle() -> void:
	var gate := str(rules.book.passenger)
	if gate.is_empty() or int(rules.book.active[gate].arrived) < 0:
		return
	var body: Truck = trucks[gate]
	var floor_query := CapsuleShape3D.new()
	floor_query.height = 1.70
	floor_query.radius = .31
	var space := body.get_world_3d().direct_space_state
	for x in [2.0, -2.0, 2.65, -2.65]:
		var near := body.to_global(Vector3(float(x), .1, -2.4))
		var floor := space.intersect_ray(PhysicsRayQueryParameters3D.create(near + Vector3.UP * .96, near - Vector3.UP * 1.05, 1))
		if floor.is_empty() or floor.normal.y < .68:
			continue
		var gap := PhysicsShapeQueryParameters3D.new()
		gap.shape = floor_query
		gap.collision_mask = 1 | 4
		gap.transform.origin = floor.position + Vector3.UP * .89
		if not space.intersect_shape(gap, 1).is_empty():
			continue
		rules.book.passenger = ""
		game.player.global_position = floor.position + Vector3.UP * .03
		game.player.show()
		game.player.stop()
		game.reset_camera = true
		game._save()
		return
	game.hud.message("У двери тесно. Подожди, пока освободится место.")


func _receive(gate: String) -> void:
	var ticket: Dictionary = rules.receive(gate, int(story.absolute_minute))
	if ticket.is_empty():
		return
	story.population.observe("freight_received", str(ticket.to), int(story.absolute_minute), [str(ticket.driver)],
		{"waybill": ticket.id, "factory": ticket.factory, "quantity": ticket.quantity})
	if str(rules.book.get("tracked", "")) == gate:
		rules.book.erase("tracked")
		game.hud.message("По накладной принято %d упаковок. Остаток на складе обновился." % int(ticket.quantity))
	game._save()
