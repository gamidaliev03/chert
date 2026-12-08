extends RefCounted

const Calls := preload("res://sim/taxi_calls.gd")
const SEDAN := preload("res://vehicles/sedan.glb")
const LAMP := preload("res://props/taxi_lamp.glb")
const STOPS := {
	"brod_station": "Автостанция", "brod_sadovaya": "Садовая",
	"brod_market": "Рынок", "brod_pier": "Южная набережная",
}
const SEAT := Vector3(-0.37, 0.62, 0.52)

var world
var game
var calls: Calls
var car: Node3D
var points := PackedVector3Array()
var lengths := PackedFloat32Array()
var displayed_order := -1
var duration := 1.0
var driver: Node3D


func _init(region: Node) -> void:
	world = region
	game = region.game
	calls = Calls.new(game.dinner.state)


func panel() -> void:
	var current := calls.current()
	var rows := [["Назад в Чёртофон", game._phone]]
	var detail := "Такси Костика работает в черте Солнечного Брода."
	if current.get("phase") == "booked":
		detail = "Водитель ждёт у точки «%s». Заказ до «%s» оплачен." % [STOPS[current.origin], STOPS[current.requested]]
		if at_pickup():
			rows.push_front(["Сесть в такси", board])
	elif current.get("phase") == "riding":
		detail = "Поездка до «%s». Стоимость %d ₽." % [STOPS[current.requested], int(current.price)]
	elif world.friday.room.is_empty() and not game.driving and not world.in_transit():
		var pickup := _nearest_stop()
		if not pickup.is_empty():
			detail = "Подача у точки «%s». Поездка стоит %d ₽." % [STOPS[pickup], Calls.FARE]
			for id: String in STOPS:
				if id != pickup and _route(pickup, id).size() > 1:
					rows.insert(rows.size() - 1, ["До точки «%s»" % STOPS[id], _book.bind(pickup, id)])
	game._open("phone_taxi", "ЧЁРТОФОН", "Вызвать такси", detail, rows)


func _book(origin: String, destination: String) -> void:
	var available := []
	for id: String in STOPS:
		if id != origin:
			available.append({"id": id, "outbound": _route(origin, id).size() > 1,
				"return_route": _route(id, origin).size() > 1})
	if calls.buy(origin, destination, STOPS, available).is_empty():
		game.hud.message("Не удалось оформить поездку. Проверь баланс.")
		return
	game._close()
	game.sound.effect("terminal")
	game.hud.message("Такси ждёт у точки «%s»." % STOPS[origin])
	update()
	game._save()


func marker() -> Dictionary:
	var current := calls.current()
	if current.get("phase") == "booked":
		return {"name": "Такси · %s" % STOPS[current.origin], "at": _position(current.origin)}
	return {}


func at_pickup() -> bool:
	var current := calls.current()
	return current.get("phase") == "booked" and game.player.position.distance_to(_position(current.origin)) < 4.4


func riding() -> bool:
	return calls.current().get("phase") == "riding"


func board() -> void:
	var current := calls.current()
	if not world.friday.room.is_empty() or game.driving or world.in_transit() or not at_pickup():
		return
	if calls.ride(current.origin).is_empty():
		return
	displayed_order = -1
	game._close()
	game.sound.effect("door")
	update()
	game._save()


func update() -> void:
	var current := calls.current()
	if current.is_empty():
		_remove_car()
		return
	if current.get("phase") != "riding" and game.player.position.distance_to(_position(current.origin)) > 82.0:
		_remove_car()
		return
	if not is_instance_valid(car):
		_make_car()
	if not riding():
		car.position = _position(current.origin)
		return
	if displayed_order != int(current.id):
		_set_route(current)
	if points.size() < 2:
		return
	var covered := lengths[-1] * _progress(current)
	var index := 1
	while index < lengths.size() - 1 and lengths[index] < covered:
		index += 1
	var from := points[index - 1]
	var to := points[index]
	var direction := to - from
	var trail := maxf(0.001, lengths[index] - lengths[index - 1])
	car.position = from.lerp(to, clampf((covered - lengths[index - 1]) / trail, 0.0, 1.0))
	if direction.length_squared() > 0.001:
		car.rotation.y = atan2(-direction.x, -direction.z)
	game.player.global_position = car.to_global(SEAT)
	game.player.stop()
	game.player.visual.hide()


func leave() -> void:
	var current := calls.current()
	if not riding() or _progress(current) < 1.0:
		game.hud.message("Машина на ходу. Высадка по прибытии.")
		return
	var end: Vector3 = _position(current.actual)
	var space: PhysicsDirectSpaceState3D = game.player.get_world_3d().direct_space_state
	var floor_point := Vector3.INF
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.68
	capsule.radius = 0.29
	for offset in [car.basis.x * 2.1, -car.basis.x * 2.1, Vector3.ZERO, car.basis.z * 2.5]:
		var at: Vector3 = end + offset
		var surface := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.5, at - Vector3.UP * 2.0, 1))
		if surface.is_empty() or surface.normal.y < 0.72:
			continue
		var probe := PhysicsShapeQueryParameters3D.new()
		probe.shape = capsule
		probe.collision_mask = 1
		probe.transform.origin = surface.position + Vector3.UP * 0.90
		if space.intersect_shape(probe, 1).is_empty():
			floor_point = surface.position + Vector3.UP * 0.06
			break
	if not floor_point.is_finite():
		game.hud.message("Дверь пока не открыть. Нажми F ещё раз.")
		return
	var result := calls.resolution(current.actual)
	game.player.global_position = floor_point
	game.player.visual.show()
	game.player.stop()
	game.sound.effect("door")
	_remove_car()
	game._save()
	if result.diverted:
		game.sound.speak("taxi_kostya_detour")
		game.hud.message("Костик · «А это, по-твоему, не остановка? Всё, мне пора». Высадка: %s." % STOPS[result.actual])
	else:
		game.sound.speak("taxi_kostya_arrive")
		game.hud.message("Костик · «Приехали. Дверью только не хлопай». %s." % STOPS[result.actual])


func arrived() -> bool:
	return riding() and _progress(calls.current()) >= 1.0


func dispose() -> void:
	_remove_car()


func _make_car() -> void:
	car = SEDAN.instantiate() as Node3D
	car.name = "TaxiKostya"
	var lamp := LAMP.instantiate() as Node3D
	lamp.position = Vector3(0, 1.38, -0.04)
	car.add_child(lamp)
	var sign := Label3D.new()
	sign.text = "ТАКСИ"
	sign.font_size = 34
	sign.modulate = Color("#ffd570")
	sign.outline_size = 5
	sign.position = Vector3(0, 1.52, 0.0)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	car.add_child(sign)
	world.add_child(car)
	driver = game._actor("mikhail", car, Vector3(0.37, 0.47, -0.26), 0.0)
	driver.call("pose", 0.0, true, 0.0)


func _remove_car() -> void:
	if is_instance_valid(car):
		car.hide()
		car.queue_free()
	car = null
	driver = null
	displayed_order = -1


func _set_route(current: Dictionary) -> void:
	displayed_order = int(current.id)
	points = _route(current.origin, current.actual)
	lengths = PackedFloat32Array([0.0])
	for index in range(1, points.size()):
		lengths.append(lengths[-1] + points[index - 1].distance_to(points[index]))
	duration = maxf(8.0, lengths[-1] / 5.5)


func _progress(current: Dictionary) -> float:
	return clampf((world.friday.absolute_minute - float(current.boarded_at)) / duration, 0.0, 1.0)


func _nearest_stop() -> String:
	var best := 320.0
	var selected := ""
	for id: String in STOPS:
		var distance: float = game.player.position.distance_to(_position(id))
		if distance < best:
			selected = id
			best = distance
	return selected


func _position(id: String) -> Vector3:
	return world.regions.stop(id)


func _route(from: String, to: String) -> PackedVector3Array:
	var direct: PackedVector3Array = world.regions.route(from, to)
	if direct.size() > 1:
		return direct
	var shorter := PackedVector3Array()
	for middle: String in STOPS:
		if middle in [from, to]:
			continue
		var first: PackedVector3Array = world.regions.route(from, middle).duplicate()
		var second: PackedVector3Array = world.regions.route(middle, to)
		if first.size() < 2 or second.size() < 2:
			continue
		first.append_array(second)
		if shorter.is_empty() or _length(first) < _length(shorter):
			shorter = first
	return shorter


func _length(path: PackedVector3Array) -> float:
	var distance := 0.0
	for index in range(1, path.size()):
		distance += path[index - 1].distance_to(path[index])
	return distance
