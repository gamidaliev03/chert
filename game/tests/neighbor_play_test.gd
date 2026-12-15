extends SceneTree

const Main := preload("res://core/main.tscn")
const Outings := preload("res://sim/resident_outings.gd")
const Circle := preload("res://sim/neighbor_circle.gd")


class MemorySlot extends "res://core/slot.gd":
	var snapshot := {}

	func load_latest() -> Dictionary:
		return snapshot.duplicate(true)

	func write(data: Dictionary) -> bool:
		snapshot = JSON.parse_string(JSON.stringify(data))
		revision += 1
		return true


var game
var story
var street
var region
var circle: Circle
var failures := 0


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
	circle = street.circle
	await _morning()
	if game.mode == "modal":
		game._close()
	story.campaign.progress.intro = "passed"
	story.campaign.progress.employed = false
	story._start_region()
	region = story.region
	await _envelope()
	await _supper()
	await _mayor()
	game.sound.ambience(false)
	for audio: AudioStreamPlayer in game.sound.groups.values():
		audio.stop()
	game.queue_free()
	await process_frame
	await create_timer(.45).timeout
	if failures == 0:
		print("Садовая · встреча, помощь, молва, телефон, адрес, передача, недостача, расчёт и мэрия.")
	quit(int(failures > 0))


func _morning() -> void:
	await story._change_room("home", false)
	if game.mode == "modal":
		game._close()
	story.absolute_minute = 480
	story.started = true
	story.intro_shown = true
	game.minutes = 480
	game.player.position = Vector3(2.42, story.landscape.height_at(2.42, 208.65) + .05, 208.65)
	game.player.heading = .0
	game.player.visual.rotation.y = .0
	game.reset_camera = true
	game._follow_camera(.0167)
	story.landscape.follow(game.player.position, true)
	await physics_frame
	await physics_frame
	street.advance(.0167, story.landscape)
	var on_street := 0
	for id: String in Outings.MORNING:
		if street.actors.has(id):
			var person: Node3D = street.actors[id].actor
			if person.global_position.distance_squared_to(game.player.position) < 32 * 32:
				on_street += 1
			_check(absf(person.global_position.x - 2.42) > .55, "Утренний маршрут загораживает правую полосу тротуара")
	if not _check(on_street >= 4 and street.actors.has("brod.026"), "Первые прохожие отсутствуют на Садовой"):
		return
	var actor: Node3D = street.actors["brod.026"].actor
	game.player.global_position = actor.global_position + Vector3.BACK * 1.38
	game.camera.global_position = game.player.global_position + Vector3(0, 1.5, .81)
	game.camera.look_at(actor.global_position + Vector3.UP * 1.3)
	var near: String = street.near()
	if not _check(near == "resident:brod.026" and street.talk(near), "Прямой разговор на расстоянии шага"):
		return
	_check(circle.met("brod.026"), "О знакомстве нет записи")
	_check(_choose("Спросить, чем живёт") and _choose("что здесь за район") and _choose("Назад к разговору"),
		"От рассказа о районе нельзя вернуться к разговору")
	var change := int(circle.bill("brod.026", 480).change)
	_check(_choose("Сверить сдачу") and _choose("Сдача · %d ₽" % change), "Нет возможности помочь соседу с чеком")
	_check(_choose("Продолжить разговор") and _choose("Что обо мне говорят?"), "Личная помощь осталась без отклика")
	_check(_choose("Расскажи об этом") and _choose("Назад к разговору"), "Нельзя передать новость знакомому")
	_check(not _has("Дать телефон") and not _has("Помочь с проездом") and not _has("Сверить сдачу"),
		"Одна просьба принесла доверие дважды")
	_check(_choose("До встречи"), "Нельзя закончить разговор")
	game._phone()
	_check(_choose("Соседи и обещания") and _choose(str(story.population.current_profile("brod.026").name)),
		"Нет записи в телефоне после разговора")
	_check(_choose("К знакомым") and _choose("В телефон"), "Нельзя выйти из карточки")
	game._close()
	street.reserve_serial(["brod.026"])
	_check(not street.actors.has("brod.026") and not actor.visible, "Сценический персонаж остался на улице")
	street.reserve_serial([])


func _envelope() -> void:
	street.clear_people()
	story.absolute_minute = 1430
	game.minutes = 1430
	var owner := ""
	var home := ""
	# Use a resident with a real local acquaintance, never a test-only address.
	for id: String in circle.people.records.brod.residents:
		if not id.begins_with("brod."):
			continue
		home = str(circle.people.people[id].home_id)
		if not street.at_door(id, home):
			continue
		circle.introduce(id, home, 482)
		circle.help(id, false, "brod", 484)
		if not circle.offer(id, 1430).is_empty():
			owner = id
			break
	if not _check(not owner.is_empty(), "Нет предложений от жителей Брода"):
		return
	await _place(region.regions.home(home))
	region._knock(home, owner)
	if not _check(_choose("Спросить о планах") and _choose("Что за конверт?") and _choose("Взять конверт"),
		"Поручение недоступно у двери"):
		return
	var job: Dictionary = circle.state.active
	if not _check(not job.is_empty() and _choose("К получателю"), "Нет поручения после передачи конверта"):
		return
	_check(region.state.person_destination.home == job.home, "Указатель ведёт мимо дома")
	_check(game.slot.snapshot.dinner.neighbor_circle.active.recipient == job.recipient, "Адресат не дошёл до сохранения")
	street.directory()
	_check(_choose("Конверт") and _choose("Показать дорогу"), "Нельзя восстановить адрес из телефона")
	await _place(region.regions.home(job.home))
	region._knock(job.home)
	if not _check(_choose("Передать конверт") and _choose("Удержать") and _choose("До встречи"),
		"Сумму не сверили у двери"):
		return
	_check(circle.angry(owner) and circle.angry(job.recipient) and job.balance > 0, "Утаённая сумма не вызвала последствий")
	street.directory()
	_check(_choose("Вернуть недостачу") and _choose(str(circle.people.people[job.recipient].name)) and _choose("Показать дорогу"),
		"Недостача не указана в телефоне")
	region._knock(job.home)
	_check(_choose("Донести") and _choose("До встречи"), "Возмещение через дверь недоступно")
	_check(circle.repair_for(job.recipient).is_empty() and circle.angry(owner), "Расчёт должен убрать недостачу и сохранить недоверие")
	_check(not region.state.has("person_destination"), "Остался указатель после расчёта")


func _supper() -> void:
	if game.mode == "modal":
		game._close()
	var address := "lipki.home.001"
	await _place(region.regions.home(address))
	region._knock(address)
	if not _check(_choose("Помочь с покупками") and _choose("Попроситься на ночлег"),
		"Нет возможности помочь хозяевам перед ночлегом"):
		return
	var visit: Dictionary = region.state.get("guest_visit", {})
	if not _check(not visit.is_empty(), "После помощи хозяин отказал в ночлеге"):
		return
	region.home_resident.update(game, story, region.regions)
	var name := str(story.population.current_profile(visit.host).name)
	var actor: Node3D = region.home_resident.speaker(name)
	if not _check(is_instance_valid(actor) and actor.get_meta("seated", false), "В доме нет хозяина за столом"):
		return
	game.player.global_position = region.guest_house.to_global(Vector3(-.81, .13, -1.62))
	game.camera.global_position = game.player.global_position + Vector3(.63, 1.4, .42)
	game.camera.look_at(actor.global_position + Vector3.UP * 1.16)
	region._update_guest_visit()
	region.home_resident.animate(game, story, .017)
	_check(visit.entered and circle.met(visit.host), "Не учтено знакомство за ужином")
	var key: String = street.near()
	if _check(key == "resident:" + str(visit.host) and street.talk(key), "Хозяина за столом нельзя окликнуть"):
		_check(game.dialogue.actor == actor and game.dialogue.was_seated, "Камера не нашла сидящего хозяина")
		_check(game.panel == "neighbor" and _choose("Спросить, чем живёт") and _choose("Давно вы тут живёте?"),
			"Нет семейной истории за столом")
		game._close()
	region._end_guest_visit()
	region.home_resident.update(game, story, region.regions)
	_check(not actor.visible and region.home_resident.speaker(name) == null, "После ухода осталась копия хозяина")


func _mayor() -> void:
	if game.mode == "modal":
		game._close()
	var entry: Vector3 = region.point("kunis_hall")
	await _place(entry)
	region.mayor_street.update(.1)
	var mayor: Node3D = region.mayor_street.mayor_actor
	if not _check(is_instance_valid(mayor), "Мэрия осталась без мэра"):
		return
	var distance := entry.distance_to(mayor.global_position)
	_check(distance > 1.2 and distance < 2.2 and mayor.get_meta("resident_id") == "mayor_kunis",
		"Мэр загораживает вход или оказался слишком далеко")
	region.mayor.state.office_holder = "hero"
	region.mayor_street.update(.1)
	_check(not is_instance_valid(region.mayor_street.mayor_actor) and not mayor.visible,
		"Уволенный мэр не ушёл со ступеней")


func _place(at: Vector3) -> void:
	game.player.position = at + Vector3.UP * .08
	game.player.stop()
	region.regions.follow(at, true)
	await physics_frame
	await physics_frame


func _has(label: String) -> bool:
	return game.hud.choices.any(func(button: Button) -> bool: return label in button.text)


func _choose(label: String) -> bool:
	for button: Button in game.hud.choices:
		if label in button.text:
			button.pressed.emit()
			return true
	return false


func _check(condition: bool, label: String) -> bool:
	if not condition:
		failures += 1
		push_error(label)
	return condition
