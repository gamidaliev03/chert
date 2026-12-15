extends SceneTree

# Runs the real game and its UI callbacks. No files, no pre-completed missions,
# no changes to wallets or reputation outside the regular simulation.
class MemorySlot extends "res://core/slot.gd":
	var checkpoint := {}

	func load_latest() -> Dictionary:
		return checkpoint.duplicate(true)

	func write(data: Dictionary) -> bool:
		checkpoint = JSON.parse_string(JSON.stringify(data))
		revision += 1
		return true

class SilentSound extends "res://audio/sound.gd":
	func _play(_player: AudioStreamPlayer, _id: String, _level: float, _report := true) -> void:
		pass

const Main := preload("res://core/main.tscn")
const Campaign := preload("res://sim/campaign.gd")
const Trial := preload("res://core/serial_trial.gd")
const Reach := preload("res://core/interaction_reach.gd")

var failures := 0
var game
var story
var world
var serial
var _sites := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = Main.instantiate()
	game.slot = MemorySlot.new()
	game.sound.free()
	game.sound = SilentSound.new()
	root.add_child(game)
	game._begin(true)
	game.set_process(false)
	game.set_physics_process(false)
	story = game.friday
	story.started = true
	story.room = ""
	story.intro_shown = true
	story.campaign.advance(535)
	story.campaign.apply("leave_job", "kick")
	story.campaign.record_distrust("ambulance_chief", "Пересменка", "ambulance_chief")
	story._charge_shift_fuel()
	story.campaign.state.friday_promises = {"boss": "kick", "mother": "help"}
	story.absolute_minute = Campaign.FIRST_DEADLINE
	story._step_clock()
	if story.campaign.progress.intro != "passed":
		_check(false, "Friday did not pass " + str(story.campaign.intro_requirements()))
	else:
		story._start_region()
		world = story.region
		serial = world.serial
		await _run_episode()
	var count := _sites.size()
	game.queue_free()
	await process_frame
	await process_frame
	if failures == 0:
		print("За мой счёт · проверено адресов на сцене — %d" % count)
	quit(failures)


func _run_episode() -> void:
	for id in ["promise", "list", "play_crane", "rush"]:
		if not await _act(id):
			return
	_check(serial.prop() == "parcel", "Курьер держит коробку")
	_check(world.state.task.kind == "favor", "Поручение Лёхи зарегистрировано")
	await _visit()
	world._run_task()
	serial.update(.1)
	if serial.rules.data.phase != "split":
		_check(false, "Лавка не приняла коробку")
		return
	for id in ["fair", "borrow_car"]:
		if not await _act(id):
			return
	for i in 3:
		await _visit()
		serial.update(.1)
		_check(int(serial.rules.data.flags.posted) == i + 1, "Афиша %d" % i)
	for id in ["drivers", "own_role", "truth"]:
		if not await _act(id):
			return
	for id in ["linen", "fish", "depot"]:
		_choose_route(id)
		for choice in {"linen": ["linen_take", "towel", "linen_help"], "fish": ["play_fish"], "depot": ["play_print"]}[id]:
			if not await _act(choice):
				return
	serial.journal()
	serial._archive()
	serial._relations()
	serial._accounts()
	game._close()
	for id in ["front", "escort"]:
		if not await _act(id):
			return
	while serial.rules.data.phase == "reckoning":
		var verb: String = serial.rules.menu().rows[0][0]
		if not await _act(verb):
			return
	for id in ["pay", "pay", "surprise", "horn"]:
		if not await _act(id):
			return
	_check(game.mode == "serial_cut", "Камера у катера")
	if game.mode != "serial_cut":
		return
	serial.shot._process(1.0)
	serial.skip_cut()
	_check(game.panel == "serial_final", "Эпилог после гудка")
	_check(serial.epilogue().id == "surprise", "Эпилог с мамой")
	_check(serial.rules.data.history.size() == 15, "Пятнадцать глав")
	game.saved = game.slot.load_latest()
	game._resume()
	await process_frame
	await physics_frame
	world = story.region
	serial = world.serial
	_check(serial.epilogue().id == "surprise", "Эпилог сохранён")
	_check(not world.regions.banquet_point("desk").is_equal_approx(Vector3.ZERO), "Причал после загрузки")
	var recorded := JSON.stringify(game.dinner.state)
	var revision := int(game.slot.revision)
	serial.alternative()
	_press(0)
	_press(1)
	_check(game.panel == "serial_alt_alone", "Представить другой тост")
	_press(1)
	_press(game.hud.choices.size() - 2)
	_press(1)
	_check(game.panel == "serial_alt_skim", "Представить пикник с премией")
	_press(2)
	_check(game.panel == "serial_journal" and game.slot.revision == revision, "Партия не перезаписана")
	_check(recorded == JSON.stringify(game.dinner.state), "Просмотр не меняет мир и отношения")
	for id in ["flowers", "music", "garage", "island"]:
		serial.journal()
		serial._routes()
		_choose_route(id)
		for choice in {"flowers": ["flowers_take", "flowers_deliver"], "music": ["music_take", "play_music"],
				"garage": ["garage_search", "garage_pick", "garage_honest"], "island": ["island_walk"]}[id]:
			if not await _act(choice):
				return
	_check(serial.rules.data.cases.size() == 7, "Все семь региональных дел")
	_check(serial.rules.data.history.size() == 15, "Завершённый сюжет не перезаписан")


func _choose_route(id: String) -> void:
	serial._select_preview(id)
	_press(0)
	_check(serial.rules.data.selected == id and game.mode == "play", "Назначить маршрут " + id)


func _visit() -> void:
	var scene: Dictionary = serial._scene()
	var site := str(scene.site)
	var anchor: Vector3 = serial.nav.waypoint(site)
	if not anchor.is_finite():
		_check(false, "Нет адреса " + site)
		return
	world.regions.follow(anchor, true)
	await physics_frame
	await physics_frame
	var pos := Vector3.INF
	for i in 4:
		for j in 8:
			var sample := anchor + Vector3(0.0, 0.0, i * .67).rotated(Vector3.UP, TAU * j / 8.0)
			var where: Vector3 = serial.cast._floor(sample, Vector3.INF)
			if where.is_finite() and serial.cast._free(where) and Reach.clear(game.get_world_3d(), where, anchor):
				pos = where
				break
		if pos.is_finite():
			break
	if not pos.is_finite():
		_check(false, "Нет доступного подхода к " + site + " " + str(anchor))
		pos = anchor
	_sites[site] = pos
	game.player.global_position = pos
	game.player.stop()
	serial.cast.update(.16, scene)
	await physics_frame
	if not scene.people.is_empty() and site != "store":
		for id: String in scene.people:
			_check(serial.cast.cast.has(id) or serial.cast._occupied(id), "На точке нужен " + id)
			_check(story.population.people.has(id), "Нет жителя " + id)
	game._refresh_context()


func _act(id: String) -> bool:
	if game.panel != "serial_talk":
		await _visit()
		if not str(game.context).begins_with("serial/"):
			_check(false, "Ожидался разговор %s, найдено %s у %s" % [id, game.context, game.player.global_position])
			return false
		game._act()
	if game.panel != "serial_talk":
		_check(false, "Не открылся разговор " + id)
		return false
	var menu: Dictionary = serial.tour.menu() if serial._scene().get("tour", false) else serial.rules.menu()
	var options: Array = menu.rows
	var index := -1
	for i in options.size():
		if options[i][0] == id:
			index = i
			break
	if index < 0:
		_check(false, "Нет выбора " + id + " " + str(options))
		return false
	var key: String = serial.rules.stamp()
	_press(index)
	if id.begins_with("play_"):
		if not _submit():
			return false
	var ok: bool = serial.rules.stamp() != key
	_check(ok, "Ничего не изменилось после " + id + " " + serial.rules.last_line)
	return ok


func _submit() -> bool:
	var panel: Trial
	for child in game.hud.current_group.get_children():
		if child is Trial:
			panel = child
	if panel == null:
		_check(false, "Мини-игра не открылась")
		return false
	match str(panel.mode):
		"crane":
			panel.clock = .88
			_press(0)
			panel._process(.5)
		"fish":
			panel.clock = .5
			_press(0)
			panel._process(.5)
			panel._process(.5)
			_press(0)
		"print":
			_press(panel.correct)
		"music":
			for i in 3:
				panel.clock = Trial.NOTES[i]
				_press(0)
	if not panel.solved:
		_check(false, "Кнопки испытания " + panel.mode)
		return false
	panel._process(.8)
	return true


func _press(index: int) -> void:
	if index >= game.hud.choices.size():
		_check(false, "Нет кнопки %d" % index)
		return
	game.hud.choices[index].pressed.emit()


func _check(ok: bool, where: String) -> void:
	if not ok:
		failures += 1
		push_error(where)

