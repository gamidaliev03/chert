extends RefCounted

const Calls := preload("res://sim/taxi_calls.gd")
const SEDAN := preload("res://vehicles/friends/taxi.glb")
const STOPS := {
	"brod_station": "Автостанция", "brod_sadovaya": "Садовая",
	"brod_market": "Рынок", "brod_pier": "Южная набережная",
}
const Route := preload("res://core/unpaid/cab_route.gd")
const ShiftCar := preload("res://core/unpaid/shift_car.gd")

var world
var game
var calls: Calls
var car: Node3D
var points := PackedVector3Array()
var lengths := PackedFloat32Array()
var displayed_order := -1
var duration := 1.0
var driver: Node3D
var _wheels: Array[Node3D] = []
var _sign: Label3D
var _covered := 0.0
var _traffic_clock := 0.0
var _pace := .0


func _init(region: Node) -> void:
	world = region
	game = region.game
	calls = Calls.new(game.dinner.state)


func panel() -> void:
	var current := calls.current()
	var rows := [["Назад в Чёртофон", game._phone]]
	var detail := "Такси Костика работает в черте Солнечного Брода."
	if current.get("phase") == "booked":
		var payment := "Расчёт по прибытии." if current.get("at_arrival", false) else "Заказ оплачен."
		detail = "Водитель ждёт у точки «%s». Едем до «%s». %s" % [STOPS[current.origin], STOPS[current.requested], payment]
		if at_pickup():
			rows.push_front(["Сесть в такси", board])
	elif current.get("phase") == "riding":
		detail = "Поездка до «%s». Стоимость %d ₽." % [STOPS[current.requested], int(current.price)]
	elif world.friday.room.is_empty() and not game.driving and not world.in_transit():
		var pickup := _nearest_stop()
		if not pickup.is_empty():
			detail = "Подача у точки «%s». Поездка стоит %d ₽. Выбери, когда платить." % [STOPS[pickup], Calls.FARE]
			for id: String in STOPS:
				if id != pickup and _route(pickup, id).size() > 1:
					rows.insert(rows.size() - 1, ["До точки «%s» · оплатить сейчас" % STOPS[id], _book.bind(pickup, id)])
			if not calls.has_unpaid_ride() and not world.friday.hygiene.refuses_credit():
				rows.insert(rows.size() - 1, ["Выбрать маршрут · расчёт при высадке", _book_later.bind(pickup)])
			elif game.episodes.scenes.unpaid.refused("taxi", rows):
				detail = "Костик · «После того забега только предоплата. Закроешь прошлый счёт — поговорим»."
			elif calls.has_unpaid_ride():
				detail = "Сначала верни Костику долг через Чёртофон. По предоплате можно ехать и сейчас."
			else:
				detail = "Костик · «За тобой салон проветривать до вечера. Только предоплата, %d ₽. Приведёшь себя в порядок — дождусь расчёта у двери»." % Calls.FARE
	game._open("phone_taxi", "ЧЁРТОФОН", "Вызвать такси", detail, rows)


func _book_later(origin: String) -> void:
	var rows: Array = []
	for id: String in STOPS:
		if id != origin and _route(origin, id).size() > 1:
			rows.append(["До точки «%s»" % STOPS[id], _book.bind(origin, id, true)])
	rows.append(["Назад", panel])
	game._open("phone_taxi_later", "ЧЁРТОФОН", "Расчёт по прибытии", "Костик подождёт до высадки. Можно заплатить, оставить номер или сбежать пешком. Долг за поездку останется.", rows)


func _book(origin: String, destination: String, at_arrival := false) -> void:
	if at_arrival and world.friday.hygiene.refuses_credit():
		panel()
		return
	var available := []
	for id: String in STOPS:
		if id != origin:
			available.append({"id": id, "outbound": _route(origin, id).size() > 1,
				"return_route": _route(id, origin).size() > 1})
	if calls.buy(origin, destination, STOPS, available, Calls.CHARACTER_DRIVER, false, at_arrival).is_empty():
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
	calls.state.order.direct_lane = true
	calls.state.order.traffic_meters = .0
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
	_sign.visible = not riding()
	if not riding():
		car.position = _position(current.origin)
		car.rotation.y = PI if current.origin == "brod_station" else .0
		return
	var first := displayed_order != int(current.id)
	if first:
		_set_route(current)
	if points.size() < 2:
		return
	var now: float=world.friday.absolute_minute
	var dt_clock := maxf(.0, now - _traffic_clock)
	_traffic_clock=now
	var room := maxf(.0,lengths[-1] - _covered)
	if dt_clock > .0 and is_instance_valid(game.get("traffic")) and _covered > .0:
		room = minf(room,game.traffic.taxi_gap(car.position,-car.global_basis.z.normalized()))
	# Ease away from a parked position, then brake into the space left
	# before a real traffic queue or the passenger's stop.
	var highway := smoothstep(235.,304.,car.position.z) * (1. - smoothstep(1482.,1520.,car.position.z))
	var cruising := minf(lerpf(lengths[-1] / duration,11.92,highway), sqrt(room * 10.))
	_pace = move_toward(_pace, cruising, dt_clock * (6.4 if cruising < _pace else 3.72))
	var step_m := minf(room, dt_clock * _pace)
	_covered=minf(lengths[-1],_covered+step_m)
	calls.state.order.traffic_meters=_covered
	var covered := _covered
	for wheel in _wheels:
		wheel.rotation.x = -covered / .289
	var index := clampi(lengths.bsearch(covered),1,lengths.size()-1)
	var from := points[index - 1]
	var to := points[index]
	var trail := maxf(0.001, lengths[index] - lengths[index - 1])
	var alpha := clampf((covered - lengths[index - 1]) / trail, .0, 1.)
	car.position = from.lerp(to, alpha)
	var before := to - points[maxi(0,index-2)]
	var after := points[mini(index+1,points.size()-1)] - from
	var direction := before.normalized().lerp(after.normalized(),alpha)
	var was := car.rotation.y
	if direction.length_squared() > 0.001:
		car.rotation.y = atan2(-direction.x, -direction.z)
		car.rotation.x = atan2(direction.y, Vector2(direction.x,direction.z).length())
	if first:
		game.player.heading = car.rotation.y
		game.player.pitch = -.272
	else:
		game.player.heading += angle_difference(was, car.rotation.y)
	game.player.global_position = car.to_global(ShiftCar.PASSENGER)
	game.player.stop()
	var actor = game.player.visual
	if first:
		actor.hold("")
		actor.crouch(false)
		actor.show()
	var dt := .34 if first else minf(.08,game.get_process_delta_time())
	actor.rotation = car.rotation
	actor.pose(.0, true, dt)
	driver.call("pose", .0, true, dt)


func leave() -> void:
	if not arrived():
		game.hud.message("Машина на ходу. Высадка по прибытии.")
		return
	var current := calls.current()
	if current.get("at_arrival", false):
		var rows := [
			["Оплатить %d ₽" % int(current.price), _settle_exit.bind(false)],
			["Оставить номер и заплатить завтра", _settle_exit.bind(true)],
		]
		if not current.get("story", false) and game.episodes.scenes.unpaid.available("taxi"):
			rows.append(["Выскочить и сбежать · долг %d ₽" % int(current.price), _settle_exit.bind(true, true)])
		rows.append(["Остаться в машине", game._close])
		game._open("taxi_checkout", "ТАКСИ", "Высадка · " + str(STOPS[current.actual]),
			"Костик поставил машину на ручник и ждёт %d ₽." % int(current.price), rows)
		return
	_settle_exit(false)


func _settle_exit(defer: bool, run := false) -> void:
	var current := calls.current()
	if run and (not defer or not current.get("at_arrival",false) or current.get("story",false) or not game.episodes.scenes.unpaid.available("taxi")):
		return
	if not riding() or _progress(current) < 1.0:
		game.hud.message("Машина на ходу. Высадка по прибытии.")
		return
	var end: Vector3 = car.global_position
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
		probe.collision_mask = 1 | 4 | 8
		probe.transform.origin = surface.position + Vector3.UP * 0.90
		if space.intersect_shape(probe, 1).is_empty():
			floor_point = surface.position + Vector3.UP * 0.06
			break
	if not floor_point.is_finite():
		game.hud.message("Дверь пока не открыть. Нажми F ещё раз.")
		return
	var result := calls.resolution(current.actual, defer)
	if result.is_empty():
		game.hud.message("Костик не получил оплату. Можно оставить номер.")
		return
	if defer and not run:
		world.friday.phone.advance(int(world.friday.absolute_minute))
		world.friday.phone.remember_where(str(result.driver), str(result.actual), str(result.driver))
		world.friday.population.observe("taxi_credit", str(result.actual), int(world.friday.absolute_minute), [str(result.driver)],
			{"fare": result.price, "contract": result.contract})
	game.player.global_position = floor_point
	game.player.visual.show()
	game.player.visual.rotation = Vector3(.0, car.rotation.y, .0)
	game.player.visual.crouch(game.player.crouched)
	game.player.stop()
	game._update_props()
	if run and game.episodes.scenes.unpaid.cab(result, car.rotation.y):
		return
	game.sound.effect("door")
	_remove_car()
	game._close()
	game._save()
	if defer:
		game.hud.message("Костик сохранил номер. В Чёртофоне долг %d ₽ до завтра." % int(result.price))
	elif result.diverted:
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
	ShiftCar.dress(car)
	for key: String in ["Wheel_LF","Wheel_RF","Wheel_LR","Wheel_RR"]:
		_wheels.append(car.find_child(key, true, false))
	var sign := Label3D.new()
	_sign = sign
	sign.text = "ТАКСИ"
	sign.font_size = 34
	sign.modulate = Color("#ffd570")
	sign.outline_size = 5
	sign.position = Vector3(0, 1.84, 0.0)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	car.add_child(sign)
	world.add_child(car)
	car.set_meta("driver_id",Calls.CHARACTER_DRIVER)
	var vehicle_body:=StaticBody3D.new()
	vehicle_body.set_meta("driver_id",Calls.CHARACTER_DRIVER)
	vehicle_body.collision_layer=4
	vehicle_body.collision_mask=0
	var shape:=CollisionShape3D.new()
	var hull:=BoxShape3D.new()
	hull.size=Vector3(1.66,1.15,3.78)
	shape.shape=hull
	shape.position.y=.79
	vehicle_body.add_child(shape)
	car.add_child(vehicle_body)
	var cast = world.friday.street_people
	cast.withdraw([Calls.CHARACTER_DRIVER])
	driver = cast.create_resident(world.friday.population.people[Calls.CHARACTER_DRIVER])
	driver.call("set_person_solid", false)
	driver.call("hold", "")
	driver.reparent(car, false)
	driver.position = ShiftCar.DRIVER
	driver.call("pose", 0., true, .36)


func _remove_car() -> void:
	_wheels.clear()
	if is_instance_valid(car):
		car.hide()
		car.queue_free()
	car = null
	driver = null
	displayed_order = -1


func _set_route(current: Dictionary) -> void:
	displayed_order = int(current.id)
	# Preserve distance along routes already in progress in older saves.
	var directed: bool = current.get("direct_lane", not current.has("traffic_meters"))
	calls.state.order.direct_lane = directed
	points.clear()
	if directed:
		points = Route.build(world.regions,current.origin,current.actual)
	if points.size() < 2:
		points = _route(current.origin, current.actual).duplicate()
		for i in range(1,points.size()-1):
			var p:=points[i]
			if p.x<4.2 or p.x>14.2 or p.z<28. or p.z>230.:continue
			var axis: Vector3=(points[i+1]-points[i-1]).normalized()
			var fade:=smoothstep(.6,.97,absf(axis.z))*smoothstep(4.2,8.,p.x)*(1.-smoothstep(11.,14.2,p.x))
			p.x-=signf(axis.z)*1.85*fade
			points[i]=p
	lengths = PackedFloat32Array([0.0])
	for index in range(1, points.size()):
		lengths.append(lengths[-1] + points[index - 1].distance_to(points[index]))
	duration = maxf(8.0, lengths[-1] / 5.5)
	_traffic_clock=world.friday.absolute_minute
	var old_save:=maxf(0.,_traffic_clock-float(current.boarded_at))*lengths[-1]/duration
	_covered=clampf(float(current.get("traffic_meters",old_save)),0.,lengths[-1])
	_pace = .0 if _covered < .01 else lengths[-1]/duration


func _progress(current: Dictionary) -> float:
	if displayed_order==int(current.get("id",-2)) and not lengths.is_empty():
		return clampf(_covered/maxf(.001,lengths[-1]),0.,1.)
	return 0.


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
	return Route.bay(world.regions,id)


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
