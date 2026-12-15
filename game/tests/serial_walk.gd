extends "res://tests/serial_play_test.gd"

# Optional long-form QA. With --fixed-fps the engine still advances one real
# physics tick per frame. Start in the yard after Friday's prologue, then
# rely on the game's controls, hints, timetables, seats and disembarkation.
# godot --headless --fixed-fps 60 --path game --script res://tests/serial_walk.gd
# Append -- linen garage flowers, or -- island music depot, for other routes.
const Cases := preload("res://tests/serial_test.gd")
const Routine := preload("res://sim/routine.gd")
const MOTION := ["look_goal", "run", "move_forward"]
const STEP := 1.0 / 60.0
var frames := 0
var rides := 0


func _run_episode() -> void:
	var jobs := OS.get_cmdline_user_args()
	if jobs.is_empty():
		jobs = PackedStringArray(["depot", "fish", "music"])
	if jobs.size() != 3 or jobs[0] == jobs[1] or jobs[1] == jobs[2] or jobs[0] == jobs[2]:
		_check(false, "Выбери три разных маршрута")
		return
	for id in jobs:
		if not Cases.CLEAN.has(id):
			_check(false, "Нет маршрута " + id)
			return
	var start: Vector3 = story.rooms.door("home") + Vector3(2.7, .04, 1.55)
	game.player.global_position = start
	world.regions.follow(start, true)
	game.player.stop()
	await physics_frame
	await physics_frame
	for verb in ["promise", "list", "play_crane", "rush", "deliver", "fair", "walk",
		"posters", "posters", "posters", "drivers", "own_role", "truth"]:
		if not await _step(verb):
			return
	for id in jobs:
		_choose_route(id)
		for verb: String in Cases.CLEAN[id]:
			if not await _step("island_stamp" if verb == "island_walk" else verb):
				return
	for verb in ["front", "escort"]:
		if not await _step(verb):
			return
	while serial.rules.data.phase == "reckoning":
		if not await _step(serial.rules.menu().rows[0][0]):
			return
	for verb in ["pay", "pay", "surprise", "horn"]:
		if not await _step(verb):
			return
	_check(game.mode == "serial_cut", "Загудел катер")
	await create_timer(.95).timeout
	serial.skip_cut()
	_check(game.panel == "serial_final" and serial.epilogue().id == "surprise", "Финал прогулки")
	_check(story.hygiene.body.hp > 0, "На маршруте доступны вода и еда")
	_check(serial.rules.data.history.size() == 15 and rides > 2, "Подтверждены главы и реальные посадки")
	print("Физика · %d кадров, %d рейсов и 15 глав. %s." % [frames, rides, " · ".join(jobs)])


func _step(verb: String) -> bool:
	if game.panel == "serial_talk":
		return await _act(verb)
	for leg in 10:
		var hop: Dictionary = serial.nav.next_stop(serial._scene(), true)
		if hop.is_empty():
			if not await _go(verb):
				return false
			if verb in ["deliver", "posters"]:
				return true
			_input_action("act")
			if verb == "public":
				return true
			if game.panel != "serial_talk":
				_check(false, "Не тот разговор у " + verb + " · " + game.context)
				return false
			return await _act(verb)
		if not await _go("stop"):
			return false
		hop = serial.nav.next_stop(serial._scene(), true)
		if not await _ride(hop):
			return false
	_check(false, "Пересадки зациклились " + verb)
	return false


func _ride(hop: Dictionary) -> bool:
	_input_action("act")
	if game.panel != "regional_travel":
		_check(false, "Ожидалось расписание " + str(hop))
		return false
	_press(0)
	var transport = world.transport
	var ticket: Dictionary = transport.tickets.stage("hero", story.absolute_minute)
	if ticket.is_empty() or ticket.trip.to != hop.to:
		_check(false, "Не тот билет " + str(ticket))
		return false
	if ticket.phase == "waiting":
		_press(0)
	_press(0)
	if not transport.riding():
		_check(false, "Не сели на рейс " + str(hop))
		return false
	_input_action("transport")
	if game.panel != "regional_passenger":
		_check(false, "Панель пассажира")
		return false
	if story.hygiene.body.water < Routine.FULL_WATER * .53 or story.week.satiety() < .55:
		_press(1)
		if story.hygiene.body.water < Routine.FULL_WATER * .53:
			_press(0)
		if story.week.satiety() < .55:
			_press(game.hud.choices.size() - 2)
		_press(game.hud.choices.size() - 1)
	_press(0)
	await physics_frame
	await physics_frame
	_input_action("transport")
	if transport.riding():
		_check(false, "Не смогли выйти в " + str(ticket.trip.to))
		return false
	await physics_frame
	rides += 1
	print("%s → %s" % [hop.from, hop.to])
	return true


func _input_action(name: String) -> void:
	game._refresh_context()
	var event := InputEventAction.new()
	event.action = name
	event.pressed = true
	game._unhandled_input(event)


func _go(verb: String) -> bool:
	var previous: String = serial.rules.stamp()
	var reached := false
	var count := 0
	var last: Vector3 = game.player.position
	var still := 0
	var site := str(serial._scene().site)
	game._refresh_context()
	for action in MOTION:
		Input.action_press(action)
	while game.mode == "play" and count < 7800:
		await physics_frame
		count += 1
		frames += 1
		if frames % 3 == 1:
			story.advance(STEP * 3)
		game._update_marker()
		game._physics_process(STEP)
		if verb == "stop":
			var hop: Dictionary = serial.nav.next_stop(serial._scene(), true)
			reached = game.context == "stop" and world.location == hop.get("from", "")
		elif verb == "public":
			reached = game.context == site
		elif verb in ["deliver", "posters"]:
			reached = previous != serial.rules.stamp()
		else:
			reached = game.context.begins_with("serial/")
		if reached:
			break
		if count % 60 == 0:
			var pos: Vector3 = game.player.position
			still = still + 1 if last.distance_squared_to(pos) < .50 else 0
			if still >= 4:
				break
			last = pos
	for action in MOTION:
		Input.action_release(action)
	if reached:
		_sites[game.context if verb == "stop" else site] = game.player.position
		print("✓ %s · %d" % [verb, count])
	else:
		for j in game.player.get_slide_collision_count():
			var contact: KinematicCollision3D = game.player.get_slide_collision(j)
			print("Контакт · ",contact.get_collider().get_path()," · ",contact.get_position()," · ",contact.get_normal())
		_check(false, "%s · остановка %s · подсказка %s · цель %s · %s" % [
			verb, game.player.position, game.focus_guide, game.radar_target, game.context])
	return reached

