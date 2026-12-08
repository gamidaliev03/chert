extends SceneTree

const Main := preload("res://core/main.tscn")
const Slot := preload("res://core/slot.gd")
const Population := preload("res://sim/population.gd")
const Contacts := preload("res://sim/intercity_contacts.gd")
const Jobs := preload("res://sim/city_employment.gd")
const Transport := preload("res://sim/transport.gd")

class MemorySlot extends Slot:
	var record: Dictionary
	func load_latest() -> Dictionary:
		return record
	func write(data: Dictionary) -> bool:
		record = JSON.parse_string(JSON.stringify(data))
		revision += 1
		return true

var failed := 0
var game
var story


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rumor_reaches_only_contacts()
	await _visit_and_ride()
	if failed == 0:
		print("Межгород: Солнечный Брод → Яр, оплаченный наряд, знакомство, рекомендация, одно согласованное место, слух и ключи.")
	quit(failed)


func _rumor_reaches_only_contacts() -> void:
	var state := {}
	var people := Population.new(state)
	var jobs := Jobs.new(state)
	var contacts := Contacts.new(state, people)
	var witness := "brod.089"
	var master := "brod.200"
	var recipient := "yar.200"
	var other := "yar.193"
	contacts.introduce(master, "employer_brod", 475)
	_check(not contacts.can_request("brod"), "Одного приветствия мало, чтобы попросить рекомендацию по работе")
	for stage in ["take", "pickup", "drop", "pay"]:
		_check(jobs.advance("brod", stage, 480), "Доказательство — существующий оплаченный наряд")
	people.observe("unpaid_tab", "do_poluchki", 510, [witness], {"amount": 400})
	_check("раньше не встречались" in contacts.visit_line(recipient, true, 520), "В Яру не знают историю после простого события в Броде")
	contacts.exchange(witness, master, "brod_station", 560)
	_check(people.met_between(witness, master) and contacts.heard_trouble(master, 560), "История перешла участнику встречи на остановке")
	var turned_down := contacts.recommend("brod", 620)
	_check(not turned_down.is_empty() and not turned_down.endorsed, "Мастер отказал в поручительстве после разговора")
	_check(people.met_between(master, recipient), "Между мастерами провели рабочий звонок")
	_check("Лично мы ещё не знакомы" in contacts.visit_line(recipient, true, 621) and "неоплаченный счёт" in contacts.visit_line(recipient, true, 621), "Первый визит в Яр после звонка отличается от чистого знакомства")
	_check(not contacts.heard_trouble(other, 621), "Слух не выдан каждому жителю другого города")
	_check(Transport.new(state).seat_invitation("hero", "brod_station", "yar_station").is_empty(), "Отказанная рекомендация не даёт место")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(state))
	var reconstructed := Contacts.new(saved, Population.new(saved))
	_check(reconstructed.heard_trouble(recipient, 630) and not reconstructed.heard_trouble(other, 630), "После загрузки источники знания в Яру остаются разными")


func _visit_and_ride() -> void:
	var memory := MemorySlot.new()
	game = Main.instantiate()
	game.slot = memory
	root.add_child(game)
	game._begin(true)
	game.set_process(false)
	game.set_physics_process(false)
	story = game.friday
	story.absolute_minute = 480
	story.started = true
	story.room = ""
	story.intro_shown = true
	story.campaign.progress.intro = "passed"
	story.campaign.progress.employed = false
	story._start_region()
	var world = story.region
	var contacts: Contacts = story.street_people.contacts
	var tickets: Transport = world.transport.tickets
	_check(not game.motor_pool.enterable(game, game.car), "Без ключей герой не запускает заёмный седан")
	story.week.state.vehicle = "borrowed"
	_check(game.motor_pool.enterable(game, game.car), "Переданные ключи дают право управлять седаном")
	story.week.state.vehicle = ""
	await _site("employer_brod")
	_check(_choose("Взять поручение"), "У Бродского авторемонта можно взять существующий наряд")
	await _site("employer_brod_pickup")
	await _site("employer_brod_drop")
	await _site("employer_brod")
	_check(_choose("Получить оплату"), "Бродский мастер рассчитался за физические этапы")
	await _site("employer_brod")
	_check(_choose("Попросить рекомендацию"), "После расчёта есть кнопка конкретного знакомого")
	_check(game.panel == "work_recommendation" and str(story.population.current_profile("yar.200").name) in _body(),
		"У рекомендации есть имя местного мастера")
	_check(not contacts.street.has("yar.200"), "Рекомендация не подменяет личную встречу в Яру")
	game._close()
	var stop: Vector3 = world.regions.stop("brod_station")
	await _place(stop)
	var funds: int = story.campaign.ledger.balance("hero")
	var sponsor_funds: int = story.campaign.ledger.balance("jobs")
	_check(not tickets.buy("hero", "brod_station", "plyos_station", 480, true), "Чужой участок нельзя взять по приглашению")
	_check(world.transport.panel("brod_station") and _choose("место от проходной"), "Приглашение бронируется штатной кнопкой у остановки")
	var trip: Dictionary = tickets.state.tickets.get("hero", {})
	if not _check(trip.get("to") == "yar_station" and trip.get("sponsor") == "brod.200" and trip.get("paid") == 0, "Приглашён ровно один пассажир до Яра"):
		game.queue_free()
		return
	_check(story.campaign.ledger.balance("hero") == funds and story.campaign.ledger.balance("jobs") == sponsor_funds - int(trip.price), "Место оплатило предприятие")
	_check(tickets.seat_invitation("hero", "brod_station", "yar_station").is_empty(), "Приглашение нельзя использовать повторно")
	var restored := Transport.new(memory.record.dinner)
	_check(restored.state.tickets.hero.sponsor == "brod.200", "В сохранении место по-прежнему согласовано мастером")
	if _has_choice("Дождаться посадки"):
		_choose("Дождаться посадки")
	_check(_choose("Сесть на рейс") and world.transport.riding(), "Рекомендация даёт место в автобусе через штатную посадку")
	story.absolute_minute = float(trip.arrive)
	world.transport.advance()
	var arrival: Vector3 = world.regions.stop("yar_station")
	world.regions.follow(arrival, true)
	await physics_frame
	await physics_frame
	_check(world.transport.leave() and game.player.position.distance_to(arrival) < 8.0, "Физическая высадка на остановке Яра")
	_check(tickets.state.journeys.back().sponsor == "brod.200", "У рейса записано, кто разрешил место")
	await _site("employer_yar")
	_check("по рекомендации" in _body() and "рыбацкого моста" in _body(), "При первой личной встрече мастер Яра называет рекомендацию и местный ориентир")
	_check(contacts.street.has("yar.200"), "Посещение Яра создало первое личное знакомство")
	game.sound.ambience(false)
	for audio: AudioStreamPlayer in game.sound.groups.values():
		audio.stop()
	game.queue_free()
	await process_frame
	await create_timer(0.45).timeout


func _site(id: String) -> void:
	if game.mode != "play":
		game._close()
	await _place(story.region.regions.site(id))
	game._refresh_context()
	if _check(game.context == id, "Физическая точка %s, получена %s" % [id, game.context]):
		game._act()


func _place(at: Vector3) -> void:
	game.player.position = at + Vector3.UP * 0.08
	game.player.stop()
	story.region.regions.follow(at, true)
	await physics_frame
	await physics_frame


func _has_choice(fragment: String) -> bool:
	return game.hud.choices.any(func(button: Button) -> bool: return fragment in button.text)


func _body() -> String:
	var lines: Array[String] = []
	for child: Node in game.hud.current_group.get_children():
		if child is Label:
			lines.append(child.text)
	return "\n".join(lines)


func _choose(fragment: String) -> bool:
	for button: Button in game.hud.choices:
		if fragment in button.text:
			button.pressed.emit()
			return true
	return false


func _check(condition: bool, label: String) -> bool:
	if not condition:
		failed += 1
		push_error(label)
	return condition
