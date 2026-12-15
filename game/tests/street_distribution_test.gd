extends SceneTree

# Sample the real map and cast with an in-memory slot. Set CHERT_STREET_REPORT
# to an absolute path to regenerate tools/chert/street_life.md.
const Main := preload("res://core/main.tscn")
const Survey := preload("res://world/north/survey.gd")
const Destinations := preload("res://sim/street_destinations.gd")
const SAMPLES := [480, 720, 1410, 3600]
const WALK := [
	["Выход из дома", Vector2(-6.87, 208.65), -1.47],
	["Садовая", Vector2(2.42, 204.), .0],
	["Подстанция скорой", Vector2(2.42, 151.), .0],
	["Вход на рынок", Vector2(19.2, 63.9), -1.57],
	["Дом быта", Vector2(.5, 94.), .0],
	["Река у кафе", Vector2(-.5, -11.6), -1.57],
	["Скейт-парк", Vector2(46., 203.), .0],
	["Парк аттракционов", Vector2(44.5, 242.3), .0],
	["Солнечный мост", Vector2(-45., -69.), .0],
	["Лимонадная", Vector2(-134., -104.), -1.57],
	["Смотровая Заречья", Vector2(-100., -98.), -1.57],
	["Часовая площадь", Vector2(-86., -104.), 1.57],
	["Круглая площадь", "brod_plaza", -1.57],
	["Артельный двор", "brod_cooperative", -1.57],
	["Литейные мастерские", "brod_foundry", -1.57],
]
const AWAY := [
	["Причал Брода", "brod_pier", -.75],
	["Южная набережная", "south_promenade", -.75],
	["Ночная сцена Куниса", "kunis_night", -.75],
	["Причал Адвокатуры", "advokatura_pier", -.75],
	["Адвокатура", "island_office", -.75],
	["Двор у болот", "marsh_yard", -.75],
]


class MemorySlot extends "res://core/slot.gd":
	func load_latest() -> Dictionary:
		return {}

	func write(_data: Dictionary) -> bool:
		return true


var game
var story
var world
var street
var checks := 0
var failures := 0
var regulars := {}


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
	game.traffic.set_physics_process(false)
	story = game.friday
	world = story.landscape
	street = story.street_people
	await story._change_room("home", false)
	if game.mode == "modal":
		game._close()
	story.started = true
	story.intro_shown = true
	game.visit_was_inside = false
	var report := "# Кто выходит на улицы\n\n"
	report += "Каждая пара чисел показывает, сколько прохожих появилось вокруг игрока и сколько из них оказалось в пределах 18 м. "
	report += "Например, **28 / 16** означает 28 активных жителей, из которых 16 стоят или идут вблизи. "
	report += "Все персонажи взяты из 3D-сцены. Для каждой точки и каждого времени улица заселяется заново. "
	report += "Персонажи внутри зданий, водители, продавцы за прилавками и участники отдельных сюжетных сцен в подсчёт не входят.\n\n"
	var quarters := _heading("Прогулка по Солнечному Броду", "Место", "Координаты X, Z")
	for row: Array in WALK:
		quarters += await _spot(row)
	story.campaign.progress.intro = "passed"
	story.campaign.progress.employed = false
	story._start_region()
	var cities := _heading("У городских станций", "Город и ориентир", "Жителей")
	var villages := _heading("У сельских остановок", "Посёлок и ориентир", "Жителей")
	for id: String in story.population.records:
		var town: Dictionary = story.population.records[id]
		var stop: Vector3 = world.stop(id + "_station")
		var data := await _visit(town.name, stop, .6, 18 if town.city else 4)
		var line := "| %s · %s | %d | %s |\n" % [town.name, town.landmark, town.residents.size(), data]
		if town.city:
			cities += line
		else:
			villages += line
	var routes := _heading("За пределами центра", "Место", "Координаты X, Z")
	for row: Array in AWAY:
		routes += await _spot(row)
	report += cities + "\n" + villages + "\n" + quarters + "\n" + routes + "\n"
	report += "## Кого удалось встретить\n\n"
	report += "Ниже приведены жители с индивидуальным маршрутом и репликой. В последнем столбце указана одна из точек замера, в окрестностях которой действительно появился этот человек.\n\n"
	report += "| Житель | Работа | Время на маршруте | Ближайшая точка |\n|---|---|---|---|\n"
	for id: String in Destinations.REGULARS:
		if not regulars.has(id):
			continue
		var profile: Dictionary = story.population.current_profile(id)
		var route: Array = Destinations.REGULARS[id]
		report += "| %s | %s | %s–%s | %s |\n" % [profile.name, profile.job, _time(route[2]), _time(route[3]), regulars[id].place]
	report += "\n## Как повторить замер\n\n"
	report += "Тест [street_distribution_test.gd](../../game/tests/street_distribution_test.gd) загружает карту и проверяет %d снимка улиц. " % checks
	report += "Он работает с отдельным сохранением в памяти. Камера, движение игрока, погода, события и занятость героев могут изменить состав встречных в обычной игре. "
	report += "Пятничный и воскресный замеры в Броде используют карту пролога. Остальные точки доступны при открытии региона.\n\n"
	report += "Команды из корня репозитория для Godot 4.5.1 с предварительно импортированными ресурсами\n\n"
	report += "```sh\nCHERT_STREET_REPORT=\"$PWD/tools/chert/street_life.md\" \\\n  godot --headless --path game --fixed-fps 60 --script res://tests/street_distribution_test.gd\n```\n"
	var target := OS.get_environment("CHERT_STREET_REPORT")
	if not target.is_empty() and failures == 0:
		var file := FileAccess.open(target, FileAccess.WRITE)
		if file == null:
			push_error("Не удалось записать таблицу замеров в %s" % target)
			failures += 1
		else:
			file.store_string(report)
			file.close()
	game.sound.ambience(false)
	for audio: AudioStreamPlayer in game.sound.groups.values():
		audio.stop()
	game.queue_free()
	await process_frame
	await process_frame
	print("STREET_DISTRIBUTION snapshots=%d regulars=%d failures=%d" % [checks, regulars.size(), failures])
	quit(int(failures > 0))


func _heading(section: String, first: String, second: String) -> String:
	return "## %s\n\n| %s | %s | Пт 08:00 | Пт 12:00 | Пт 23:30 | Вс 12:00 |\n|---|---:|---:|---:|---:|---:|\n" % [section, first, second]


func _time(minute: int) -> String:
	return "%02d:%02d" % [floori(minute / 60.), minute % 60]


func _spot(row: Array) -> String:
	var at: Vector3
	if row[1] is Vector2:
		var p: Vector2 = row[1]
		var height := Survey.walk_height(world, p.x, p.y) if p.y < -40. else Survey.earth(world, p.x, p.y)
		at = Vector3(p.x, height + .05, p.y)
	else:
		at = world.stop(row[1])
		if not at.is_finite():
			at = world.site(row[1])
	var data := await _visit(row[0], at, row[2], 3)
	return "| %s | %.1f, %.1f | %s |\n" % [row[0], at.x, at.z, data]


func _visit(place: String, at: Vector3, yaw: float, minimum: int) -> String:
	if not at.is_finite():
		push_error("Не найдена точка %s" % place)
		failures += 1
		return ""
	world.follow(at, true)
	game.player.global_position = at
	game.player.heading = yaw
	game.player.pitch = -.19
	game.player.visual.rotation.y = yaw
	game.reset_camera = true
	game._follow_camera(1. / 60.)
	await physics_frame
	await physics_frame
	street.area = ""
	street.routes = {}
	var cells := PackedStringArray()
	for minute: int in SAMPLES:
		street.clear_people()
		street.reconsider = .0
		street._initial_arrival = true
		story.absolute_minute = minute
		game.minutes = minute % 1440
		street.advance(1. / 60., world)
		if place == "Садовая" and minute == 480:
			_sadovaya()
		var identities := {}
		var close := 0
		for id: String in street.actors:
			var person: Node3D = street.actors[id].actor
			var meters := person.global_position.distance_to(at)
			if (not person.is_visible_in_tree() or person.is_queued_for_deletion() or not person.global_position.is_finite()
				or person.get_meta("resident_id", "") != id or not story.population.people.has(id)
				or identities.has(person.get_instance_id()) or meters < .87 or meters > street.DISTANCE + .2):
				push_error("Неверное размещение %s у точки %s" % [id, place])
				failures += 1
			identities[person.get_instance_id()] = true
			if meters <= 18.:
				close += 1
			if Destinations.REGULARS.has(id) and meters < float(regulars.get(id, {}).get("distance", INF)):
				regulars[id] = {"distance": meters, "place": place}
		var count := identities.size()
		if count < minimum and minute in [720, 3600]:
			push_error("Мало людей у точки %s в %d, встречено %d" % [place, minute, count])
			failures += 1
		if count > street._local_budget():
			push_error("Превышено число персонажей у точки %s" % place)
			failures += 1
		checks += 1
		cells.append("%d / %d" % [count, close])
		await process_frame
	print("STREET ", place, " · ", " · ".join(cells))
	return " | ".join(cells)


func _sadovaya() -> void:
	# The neighbour's original route crosses the first car. Check the
	# shoulder margin on the detour and keep the direct run to work clear.
	if not street.routes.has(30):
		push_error("Нет утреннего маршрута соседки")
		failures += 1
		return
	var path: Curve3D = street.routes[30].path
	for sample in 73:
		var t := float(sample) * .18
		var at: Vector3 = street.parking.correct(path, t, path.sample_baked(t))
		if absf(at.x - 2.42) < .61 or street.Parking.occupied(street, at):
			push_error("Утренний маршрут перекрыт у позиции %s" % at)
			failures += 1
			return
