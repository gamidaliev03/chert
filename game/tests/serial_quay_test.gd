extends "res://tests/serial_play_test.gd"

const Pier := preload("res://core/serial_quay.gd")
const Solver := preload("res://tests/serial_toss_test.gd")
const Rules := preload("res://sim/serial_toss.gd")


func _run_episode() -> void:
	var desk = serial.quay
	var point := Pier.ORIGIN
	var before: int = story.campaign.ledger.balance("hero")
	serial.track_toss()
	_check(serial.fulldestination().at == point and serial.marker().has("to"), "К аттракциону дают рейс")
	game.player.global_position = point + Vector3(0, .014, -1.36)
	game.player.visual.rotation.y = PI
	game.player.heading = PI
	game.player.pitch = -.165
	game.reset_camera = true
	world.regions.follow(point, true)
	world.regions.set_hour(15.0)
	serial.update(.2)
	await physics_frame
	await physics_frame
	game._follow_camera(.1)
	game._refresh_context()
	_check(game.context == "serial/quay", "Точка для броска")
	if game.context != "serial/quay":
		return
	_sites.quay = point
	game._act()
	_press(0)
	_check(game.mode == "serial_toss", "Управление у бросков")
	if game.mode != "serial_toss":
		return
	desk.set_process(false)
	var press := InputEventAction.new()
	press.action = "jump"
	press.pressed = true
	var release := InputEventAction.new()
	release.action = "jump"
	release.pressed = false
	var escape := InputEventAction.new()
	escape.action = "pause"
	escape.pressed = true
	desk._input(press)
	desk._process(.23)
	desk._input(escape)
	_check(game.mode == "play" and game.camera.current and desk.run.book.rounds == 0, "Уйти во время замаха")
	game._refresh_context()
	game._act()
	_press(0)
	desk.set_process(false)
	for i in 3:
		var solution := Solver.aim(desk.run, i)
		desk.run.yaw = solution.yaw
		desk._input(press)
		desk._process(solution.charge)
		desk._input(release)
		for frame in 100:
			if desk.run.stage not in ["flight", "hit", "splash"]:
				break
			desk._process(.044)
		_check(desk.run.shots.size() == i + 1 and int(desk.run.shots.back()) == i, "Пойман круг %d" % i)
	_check(game.panel == "serial_throw" and desk.run.score == 8, "Результат аттракциона")
	_check(story.campaign.ledger.balance("hero") == before + Rules.STAKE, "Реальный разовый выигрыш")
	_check(game.slot.checkpoint.dinner.quay_contest.paid, "Премия сохранена")
	_press(1)
	_check(game.camera.current and game.hud.hud.visible, "Камера и управление вернулись")
	_check(game.mode == "play" and not serial.rules.data.get("quay_pin", false), "Вернуться к главе")
	print("Круговая порука · действия игрока, три броска, прерывание и выплата")

