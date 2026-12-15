extends SceneTree

const Main := preload("res://core/main.tscn")
const Catch := preload("res://core/street_fruit.gd")
const Hand := preload("res://characters/street_reach.gd")
const Parking := preload("res://core/street_parking.gd")
const Records := preload("res://sim/street_witnesses.gd")
const STAGE := Vector3(200., 14., -900.)
const DT := 1. / 60.
const OWNER := "brod.026"
const LISTENER := "brod.028"
const HIDDEN := "brod.030"
const CATCHER := "brod.032"


class MemorySlot extends "res://core/slot.gd":
	var snapshot := {}

	func load_latest() -> Dictionary:
		return snapshot.duplicate(true)

	func write(data: Dictionary) -> bool:
		snapshot = JSON.parse_string(JSON.stringify(data))
		return true


var game
var street
var story
var reactions
var failures := 0
var deliveries := []
var floor_body: StaticBody3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = Main.instantiate()
	game.slot = MemorySlot.new()
	root.add_child(game)
	game.get_window().focus_exited.disconnect(game._focus_lost)
	seed(274)
	game._begin(true)
	game.set_process(false)
	game.set_physics_process(false)
	story = game.friday
	street = story.street_people
	reactions = street.reactions
	await story._change_room("home", false)
	if game.mode == "modal":
		game._close()
	story.absolute_minute = 680.
	story.intro_shown = true
	game.minutes = 680.
	game.visit_was_inside = false
	game.player.visual.rotation.y = PI
	game.player.global_position = STAGE
	game.player.velocity = Vector3.ZERO
	game.camera.global_position = STAGE + Vector3(2., 2., -4.)
	game.camera.look_at(STAGE + Vector3.UP)
	game.traffic.set_physics_process(false)
	floor_body = _block(STAGE + Vector3.DOWN * .113, Vector3(34., .20, 34.))
	await physics_frame
	await physics_frame
	await _perception()
	await _parking()
	await _vehicle(false)
	await _vehicle(true)
	await _rider()
	await _play_ball()
	await _interrupt()
	_check(Records.valid(game.dinner.state.street_witnesses), "Состояние свидетелей после всего прогона")
	game.sound.ambience(false)
	for audio: AudioStreamPlayer in game.sound.groups.values():
		audio.stop()
	game.queue_free()
	await process_frame
	await process_frame
	if failures == 0:
		print("Улица · видимость, звук, преследование, память, машина, самокат, перехват, подбор, передача и прерывание.")
	quit(int(failures > 0))


func _block(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var solid := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	solid.shape = shape
	game.add_child(body)
	body.add_child(solid)
	body.global_position = at
	return body


func _reset() -> void:
	street.clear_people()
	street.routes = {}
	street.area = "brod"
	street._searched_at = STAGE
	street.reconsider = 120.
	street._talk_sample = 120.
	street._weather_tick = 120.
	game.player.global_position = STAGE
	game.player.velocity = Vector3.ZERO
	game.car.global_position = STAGE + Vector3.RIGHT * 12.
	game.car.velocity = Vector3.ZERO
	game.car.speed = .0
	game.driving = false
	game.scooter.active = false
	reactions._traffic = .0
	await physics_frame


func _walker(id: String, offset: Vector3, yaw := .0) -> CharacterBody3D:
	var actor: CharacterBody3D = street.create_resident(story.population.people[id])
	actor.hold("")
	actor.global_position = STAGE + offset
	actor.rotation.y = yaw
	actor.pose(.0, false, DT)
	street.release_walker(id, actor, actor.global_position + Vector3.RIGHT)
	street.actors[id].rate = .0
	return actor


func _frames(n: int) -> void:
	for frame in n:
		story.absolute_minute += DT * .8
		street.advance(DT, story.landscape)


func _perception() -> void:
	await _reset()
	var owner := _walker(OWNER, Vector3(0, 0, 4.8))
	var listener := _walker(LISTENER, Vector3(1.3, .0, -1.))
	var behind := _walker(HIDDEN, Vector3(4., .0, .0), PI / 2.)
	var wall := _block(STAGE + Vector3(2., 1., .0), Vector3(.17, 2.4, 1.8))
	await physics_frame
	var sight: Array = street.react("theft", STAGE, {"owner": OWNER, "item": "wallet"})
	_check(sight == [OWNER], "Видел только владелец. Получено %s" % [sight])
	_check(reactions.active.get(LISTENER, {}).get("action") == "listen", "Услышал за спиной")
	_check(not reactions.active.has(HIDDEN), "За стеной тихого звука не слышно")
	_check(reactions.memory.recall(LISTENER, 680).is_empty(), "За шумом не следует обвинение")
	_frames(41)
	_check(owner.get_meta("reacting", "") == "follow", "Хозяин пытается догнать")
	_check(owner.global_position.distance_to(STAGE) < 4.43, "Хозяин сдвинулся к герою")
	_check(listener.has_meta("look_at_point"), "На звук поворачивается голова")
	_frames(100)
	_check(owner.global_position.distance_to(STAGE) > 1.28, "Погоня не запирает героя")
	_check(reactions.memory.recall(OWNER, 682).get("known", false), "Сосед узнаёт виновника")
	var unknown: Array = street.react("unknown", STAGE)
	_check(unknown.is_empty(), "Незнакомые сигналы пропускаются")
	street.react("horn", STAGE)
	_check(reactions.active.get(HIDDEN, {}).get("action") == "listen", "За стеной слышно сигнал машины")
	_check(not reactions.memory.records.has(HIDDEN), "Никакого имени по одному гудку")
	reactions.clear()
	owner.rotation.y = .0
	_frames(24)
	_check(owner.get_meta("reacting", "") == "protest", "При встрече не забыл случившееся")
	street.react("return", STAGE, {"owner": OWNER})
	_frames(30)
	_check(owner.get_meta("reacting", "") == "thank", "Возврат меняет поведение")
	_check(reactions.memory.recall(OWNER, int(story.absolute_minute)).get("kind") == "return", "Зафиксирован возврат")
	behind.rotation.y = PI / 2.
	wall.queue_free()
	await physics_frame
	street.react("car_theft", STAGE, {"owner": HIDDEN, "culprit": "other"})
	_check(not reactions.memory.records.has(HIDDEN), "Чужой поступок не записан на Артёма")
	reactions.clear()
	owner.rotation.y = .0
	street.react("car_theft", STAGE, {"owner": OWNER})
	_frames(19)
	var taken: Node3D = street.take_actor(OWNER)
	_check(not reactions.active.has(OWNER) and not taken.has_meta("reacting"), "Передача управления конфликту")
	taken.queue_free()


func _vehicle(car: bool) -> void:
	await _reset()
	var start := Vector3(.045, .0, -7.25)
	var pedestrian := _walker("brod.039", start, PI)
	await physics_frame
	var speed := 9.4 if car else 7.9
	game.driving = car
	game.scooter.active = not car
	game.player.velocity = Vector3.FORWARD * speed
	if car:
		game.car.global_position = STAGE
		game.car.rotation = Vector3.ZERO
		game.car.speed = speed
		game.car.velocity = game.player.velocity
	_frames(12)
	_check(pedestrian.get_meta("reacting", "") == "dodge", "Уступает машине" if car else "Уступает самокату")
	var lateral := 0.
	var contact := INF
	for i in 76:
		game.player.global_position += game.player.velocity * DT
		if car:
			game.car.global_position = game.player.global_position
		_frames(1)
		var delta := pedestrian.global_position - Vector3(game.player.global_position)
		lateral = maxf(lateral, absf(delta.x))
		if absf(delta.z) < (1.83 if car else .58):
			contact = minf(contact, absf(delta.x))
	_check(contact > (1.09 if car else .55), "Свободный коридор %.2f м" % contact)
	_check(lateral < 2.62, "Уклонение без прыжка на соседнюю улицу")
	_check(reactions.memory.recall("brod.039", int(story.absolute_minute)).get("kind") == "near_miss", "Рискованный проезд запомнился")
	print("Транспорт ", "седан" if car else "самокат", " · расстояние до оси ", snappedf(contact, .01))


func _parking() -> void:
	await _reset()
	var path := Curve3D.new()
	path.add_point(STAGE + Vector3(0., .0, 6.))
	path.add_point(STAGE + Vector3(0., .0, -8.))
	street.routes[1] = {"path": path}
	game.car.global_position = STAGE + Vector3(.03, .02, -1.35)
	game.car.rotation.y = -.38
	await physics_frame
	street.parking.update(street, STAGE)
	var blocked := 0
	var collisions := 0
	for step in 140:
		var t := float(step) / 10.
		var nominal := path.sample_baked(t)
		var corrected: Vector3 = street.parking.correct(path, t, nominal)
		if Parking.occupied(street, nominal):
			blocked += 1
		if Parking.occupied(street, corrected):
			collisions += 1
	_check(blocked > 25 and collisions == 0, "Припаркованная машина обходится по тротуару")
	game.car.global_position += Vector3.RIGHT * 9.
	await physics_frame
	street.parking.update(street, STAGE)
	var straight := path.sample_baked(7.)
	_check(street.parking.correct(path, 7., straight) == straight, "После отъезда машины тротуар снова свободен")


func _rider() -> void:
	await _reset()
	var camera := _walker("brod.076", Vector3(-1., .0, 3.67))
	camera.hold("phone")
	var second := _walker("brod.081", Vector3(.93, .0, 3.99))
	var back := _walker("brod.083", Vector3(-1.77, .0, -2.))
	await physics_frame
	game.scooter.active = true
	game.scooter.just_landed = true
	game.scooter.spin_count += 1
	_frames(1)
	game.scooter.just_landed = false
	_frames(38)
	_check(camera.get_meta("reacting", "") == "film", "Зритель с телефоном снимает трюк")
	_check(second.get_meta("reacting", "") in ["applaud", "nod"], "Реакция получилась разной")
	_check(back.get_meta("reacting", "") == "listen", "Услышал приземление, но не видел прыжок")
	_check(not reactions.memory.records.has("brod.083"), "Шум от приземления не становится обвинением")
	reactions.clear()
	camera.rotation.y = .0
	game.scooter.hit_timeout = .37
	_frames(34)
	_check(reactions.active.get("brod.076", {}).get("kind") == "clatter", "Вместо трюка зацепил край")
	game.scooter.hit_timeout = .0
	street.withdraw(["brod.083"])
	await physics_frame
	game.player.velocity = Vector3.FORWARD * 6.1
	_frames(5)
	_check(not reactions.active.has("brod.083"), "Кэш опроса пережил удаление соседа")
	reactions.clear()
	game.driving = true
	game.scooter.active = false
	game.car.global_position = STAGE
	game.car.collision_speed = 5.65
	camera.rotation.y = .0
	_frames(44)
	_check(reactions.active.get("brod.076", {}).get("kind") == "crash", "Слышат удар автомобиля")
	_check(float(reactions.active.get("brod.076", {}).get("age", .0)) > .28, "Удар отмечается один раз")
	game.car.collision_speed = .0


func _fruit(at: Vector3) -> Node3D:
	var fruit := Node3D.new()
	game.add_child(fruit)
	fruit.global_position = at
	fruit.set_meta("purpose", "fruit")
	fruit.set_meta("weight", .23)
	return fruit


func _sent(node: Node3D, start: Vector3, velocity: Vector3) -> void:
	deliveries.append({"node": node, "start": start, "velocity": velocity, "id": node.get_meta("returned_by", ""), "handed": node.get_meta("handed", false)})


func _play_ball() -> void:
	await _reset()
	var actor := _walker(CATCHER, Vector3(.0, .0, 3.57))
	actor.hold("phone")
	await physics_frame
	var apple := _fruit(STAGE + Vector3(-.193, 1.04, .36))
	var motion := Vector3(.0, 2.84, 7.43)
	_check(street.offer_fruit(apple, motion, _sent), "Перехват в полёте")
	_check(street.offer_fruit(apple, motion, _sent), "Повторный запрос сохраняет перехват")
	var time_held := 0.
	var error := .0
	for frame in 139:
		_frames(1)
		var delivery: Dictionary = reactions.active.get(CATCHER, {}).get("delivery", {})
		if delivery.get("caught", false) and not delivery.get("released", false):
			error = maxf(error, apple.global_position.distance_to(Hand.palm(actor)))
			time_held += DT
	_check(time_held > .38 and error < .002, "Фрукт остаётся в ладони, %.2f с, ошибка %.4f м" % [time_held, error])
	_check(deliveries.size() == 1, "Единственный возврат после перехвата")
	if deliveries.size() != 1:
		return
	var first: Dictionary = deliveries[0]
	_check(first.id == CATCHER and first.node == apple and not first.handed, "Тот же предмет возвращён броском")
	var speed: Vector3 = first.velocity
	if speed.length_squared() > .01:
		var target := STAGE + Vector3.UP * 1.12
		var seconds := Vector2(target.x - first.start.x, target.z - first.start.z).length() / Vector2(speed.x, speed.z).length()
		var gap := Catch.arc(first.start, speed, 14., seconds).distance_to(target)
		_check(gap < .01, "Обратный бросок дошёл до рук")
		print("Передача · полёт ", snappedf(seconds, .01), " с, отклонение ", snappedf(gap, .0001), " м")
	else:
		_check(false, "Обратной скорости нет")
	_check(not street.offer_fruit(apple, speed, _sent), "Не отбирает собственную обратную передачу")
	_check(street.fruit_received(CATCHER) == 1 and street.fruit_received(CATCHER) == 1, "Подтверждение приёма без повтора")
	_check(not street.circle.met(CATCHER), "Первый бросок ещё не знакомство")
	_check(actor._prop_kind == "phone", "Вещь в правой руке сохранена")
	game.player.global_position = actor.global_position + Vector3(.22, .0, -1.03)
	actor.rotation.y = .0
	apple.set_meta("returned_by", "")
	apple.global_position = actor.global_position + Vector3(-.19, .087, -.52)
	_check(street.offer_fruit(apple, Vector3.ZERO, _sent), "Подбор у ног")
	var lowest := 4.
	for frame in 162:
		_frames(1)
		lowest = minf(lowest, float(actor._hips.position.y))
	_check(lowest < .56, "Согнулись колени")
	_check(deliveries.size() == 2 and deliveries[1].handed and deliveries[1].id == CATCHER, "Ближний возврат прямо в руки")
	_check(street.fruit_received(CATCHER) == 2 and street.circle.met(CATCHER), "Повторная передача знакомит")
	apple.queue_free()


func _interrupt() -> void:
	await _reset()
	deliveries.clear()
	var actor := _walker("brod.041", Vector3(.0, .0, 3.6))
	var apple := _fruit(STAGE + Vector3(.0, .077, 2.2))
	await physics_frame
	actor.hold("parcel")
	_check(not street.offer_fruit(apple, Vector3.ZERO, _sent), "Заняты обе руки")
	actor.hold("")
	apple.set_meta("purpose", "other")
	_check(not street.offer_fruit(apple, Vector3.ZERO, _sent), "Чужие типы объектов не перехватываются")
	apple.set_meta("purpose", "fruit")
	_check(street.offer_fruit(apple, Vector3.ZERO, _sent), "Пошёл к укатившемуся фрукту")
	_frames(32)
	_check(actor.global_position.z < STAGE.z + 3.25, "Подошёл пешком")
	street.withdraw(["brod.041"])
	street.clear_people()
	_check(deliveries.size() == 1 and deliveries[0].id == "" and deliveries[0].velocity.is_zero_approx(), "После исчезновения предмет остаётся на земле")
	_check(absf(apple.global_position.y - STAGE.y) < .15, "Уровень пола после отмены")
	apple.queue_free()


func _check(ok: bool, reason: String) -> void:
	if not ok:
		push_error(reason)
		failures += 1
