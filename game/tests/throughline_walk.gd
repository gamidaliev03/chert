extends "res://tests/serial_walk.gd"

# Opt-in: add -- surprise / together / alone / picnic / skim to the command.
# Start from the real title and follow the route as shown on the HUD, including
# the prologue, optional choices, travel, checkpoints and return from the finale.
const TRIPS := {
	"surprise": ["linen", "garage", "flowers"],
	"together": ["depot", "fish", "music"],
	"alone": ["island", "music", "depot"],
	"picnic": ["flowers", "linen", "island"],
	"skim": ["fish", "garage", "linen"]
}
var ending := "surprise"
var loads := 0


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		ending = args[0]
	if not TRIPS.has(ending):
		_check(false, "Нет маршрута " + ending)
		quit(failures)
		return
	game = Main.instantiate()
	game.slot = MemorySlot.new()
	game.sound.free()
	game.sound = SilentSound.new()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	story = game.friday
	if await _start_friday():
		await _run_episode()
	game.queue_free()
	await process_frame
	await process_frame
	quit(failures)


func _choose(caption: String) -> bool:
	var all := []
	for i in game.hud.choices.size():
		var label := str(game.hud.choices[i].text)
		all.append(label)
		if caption in label:
			_press(i)
			return true
	_check(false, "%s · нет «%s» в %s" % [game.panel, caption, str(all)])
	return false


func _start_friday() -> bool:
	if not _choose("Новая игра"):
		return false
	_check(game.mode == "opening", "Вступление")
	var skip := InputEventKey.new()
	skip.keycode = KEY_SPACE
	skip.pressed = true
	game._unhandled_input(skip)
	_check(game.mode == "play" and story.room == "home", "Начало в квартире")
	for place in ["leave_room", "door_office", "chief"]:
		if not await _approach(place):
			return false
	var club := ending in ["alone", "skim"]
	if club:
		_choose("по-тихому")
	elif ending == "picnic":
		_choose("Пнуть начальника")
	else:
		_choose("бензин в долг")
		_choose("На выход")
	if not await _approach("leave_room"):
		return false
	if club:
		for place in ["door_club", "olya"]:
			if not await _approach(place):
				return false
		if not _choose("сделку") or not _choose("Баннер" if ending == "skim" else "у окна") or not _choose("Пора идти"):
			return false
		if not await _approach("leave_room"):
			return false
	if not await _approach("door_home"):
		return false
	if not _choose("Позвать маму") or not _choose("Заедет Лёха" if club else "Заберу сам"):
		return false
	if not _choose("Выспаться") or not _choose("Разыскать Санька"):
		return false
	world = story.region
	serial = world.serial
	_check(story.campaign.progress.intro == "passed" and serial.rules.data.phase == "invite", "Первые три условия")
	if not await _approach("leave_room"):
		return false
	return failures == 0


func _approach(expected: String) -> bool:
	var count := 0
	game._refresh_context()
	for action in MOTION:
		Input.action_press(action)
	while game.mode == "play" and game.context != expected and count < 3600:
		await physics_frame
		count += 1
		frames += 1
		if frames % 3 == 1:
			story.advance(STEP * 3)
		game._update_marker()
		game._physics_process(STEP)
	for action in MOTION:
		Input.action_release(action)
	if game.context != expected:
		_check(false, "%s · %s · %s · цель %s → %s · здесь %s" % [expected, story.room, game.player.position, game.focus_guide, game.radar_target, game.context])
		return false
	print("✓ %s · %d" % [expected, count])
	_input_action("act")
	for i in 24:
		if game.mode != "transit":
			return true
		await physics_frame
	_check(false, "Не закончился переход " + expected)
	return false


func _resume_checkpoint() -> void:
	var cash: int = serial.rules.cash()
	var stamp: String = serial.rules.stamp()
	var count: int = serial.rules.data.history.size()
	var ticket: Dictionary = world.transport.tickets.stage("hero", story.absolute_minute)
	if game.mode == "passage":
		var escape := InputEventKey.new()
		escape.keycode = KEY_ESCAPE
		escape.pressed = true
		serial.action_view._input(escape)
	elif game.mode == "modal":
		_input_action("pause")
	_input_action("pause")
	if not _choose("В главное меню") or not _choose("Продолжить"):
		return
	await process_frame
	await physics_frame
	world = story.region
	serial = world.serial
	_check(game.mode == "play" and serial.rules.stamp() == stamp, "Сцена после загрузки · " + stamp)
	_check(serial.rules.cash() == cash and serial.rules.data.history.size() == count, "Кошелёк и главы")
	var resumed: Dictionary = world.transport.tickets.stage("hero", story.absolute_minute)
	_check(ticket.get("phase", "") == resumed.get("phase", ""), "Билет пассажира")
	loads += 1
	print("✓ Загрузка · %s · %d ₽" % [stamp, cash])


# The pilot and road trips use the normal O control while on foot. An overdue
# Friday loan otherwise opens a separate collection scene during long journeys.
func _go(verb: String) -> bool:
	var pay := InputMap.has_action("pay_now")
	var before: int = serial.rules.cash()
	if pay:
		Input.action_press("pay_now")
	var reached := await super._go(verb)
	if not reached:
		print("Режим ",game.mode," · патруль ",game.patrol.report())
	if pay:
		Input.action_release("pay_now")
		if serial.rules.cash()<before:
			print("✓ Расчёт по дороге · %d ₽" % (before-serial.rules.cash()))
	return reached


func _run_episode() -> void:
	var honest := ending in ["surprise", "together", "picnic"]
	for verb in ["promise" if honest else "collect", "list" if honest else "borrow",
		"play_crane" if honest else "sweep", "rush" if honest else "usual", "deliver",
		"fair" if honest else "keep_rita_share", "walk", "posters", "posters", "posters",
		"drivers" if honest else "pocket", "own_role" if honest else "name_everyone", "truth" if honest else "hide"]:
		if not await _step(verb):
			return
		if verb == "rush" or verb == "usual":
			await _resume_checkpoint()
	for id: String in TRIPS[ending]:
		if game.panel != "serial_routes":
			_input_action("journal")
			if not _choose("Дела в крае"):
				return
		if not _choose(serial.rules.Story.ROUTES[id][0]) or not _choose("Проложить маршрут"):
			return
		for verb: String in (Cases.CLEAN if honest else Cases.PROVOKE)[id]:
			if verb == "island_walk":
				verb = "island_stamp" if honest else "island_sale"
			if not await _step(verb):
				return
			if verb in ["flowers_take", "garage_pick", "towel"]:
				await _resume_checkpoint()
	for verb in ["front" if honest else "reverse", "escort" if honest else "ditch"]:
		if not await _step(verb):
			return
	var answers := 0
	while serial.rules.data.phase == "reckoning":
		answers += 1
		if answers > 15:
			_check(false, "Повторяется вопрос за столом")
			return
		var rows: Array = serial.rules.menu().rows
		var verb: String = rows[0][0] if honest else rows.back()[0]
		if not await _step(verb):
			return
	await _resume_checkpoint()
	for verb in ["pay", "stay", ending] if ending in ["skim", "picnic"] else ["pay", "pay", "alone", "change", ending, "horn"]:
		if not await _step(verb):
			return
		if verb == "pay" and serial.rules.data.phase == "cashier":
			await _resume_checkpoint()
	_check(game.mode == "serial_cut", "Последняя сцена")
	if game.mode != "serial_cut":
		return
	await create_timer(6.2).timeout
	_check(game.panel == "serial_final" and serial.epilogue().id == ending, "Ожидаемый исход · " + ending)
	if not _choose("Остаться"):
		return
	await _resume_checkpoint()
	_check(serial.epilogue().id == ending and serial.rules.data.history.size() == 15, "Финал после загрузки")
	_check(serial.rules.fund() == 0 and story.hygiene.body.hp > 0, "Касса закрыта и герой жив")
	_input_action("journal")
	if not _choose("Вспомнить финал") or not _choose("Дальше"):
		return
	_check(game.panel == "serial_paper", "Доступны выпуски газеты")
	print("%s · кадры %d · рейсы %d · загрузки %d · вопросы %d · %d ₽ · долг %d ₽" % [
		ending, frames, rides, loads, answers, serial.rules.cash(), serial.epilogue().debt])
