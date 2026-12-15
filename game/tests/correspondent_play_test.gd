extends "res://tests/serial_play_test.gd"

## Optional in-scene regression. Exercise both publishable outcomes in
## every settlement, through public controls and the regular in-memory slot.
## godot --headless --path game --fixed-fps 60 --script res://tests/correspondent_play_test.gd
const Guide := preload("res://tests/serial_assignment_test.gd")
const Report := preload("res://core/correspondent/report.gd")
const Assignment := preload("res://sim/serial_assignment.gd")

var _frames := 0
var _editions := 0
var _max_reach := {}
var _gestures := 0


func _run_episode() -> void:
	await super._run_episode()
	if failures:
		return
	var options := OS.get_cmdline_user_args()
	var camera: Camera3D = root.get_camera_3d()
	var rewards := 0
	for key: String in Assignment.EDITIONS:
		if not options.is_empty() and key not in options:
			continue
		serial.select_town(key)
		if not await _act("take"):
			return
		await _visit()
		var street := camera.global_transform
		var angle := camera.fov
		var light := camera.environment
		game._act()
		if game.panel != "serial_talk":
			_check(false, "Ожидалось поручение " + key)
			return
		var before: Vector3 = game.player.position
		var address: Vector3 = serial.nav.waypoint(str(serial._scene().site))
		var cash := int(serial.rules.cash())
		var saved := int(game.slot.revision)
		var stamp := str(serial.rules.stamp())
		var old_mask := camera.cull_mask
		var transform := camera.global_transform
		var touch := _editions % 2 == 1
		var first := _editions % 2
		_press(0)
		await process_frame
		var screen := serial.assignment_view as Report
		if not screen or game.mode != "correspondent":
			_check(false, "Нет управляемой сцены " + key + " · " + game.mode)
			return
		_check(screen.stage.root.get_world_3d() == game.get_world_3d(), "Предметы находятся в мире города")
		_check(screen.stage.root.global_position.distance_to(address) < .1, "Место назначения " + key)
		_check(screen.stage.view.world_3d != game.get_world_3d(), "Лицо редактора снято отдельно")
		_check(screen.stage.actors.size() >= 2 and is_instance_valid(screen.location.editor), "Жители на месте")
		_check(root.get_camera_3d()==camera and camera.cull_mask!=old_mask,"Сохранена уличная камера")
		_check(camera.fov > 30. and camera.fov < 90., "Перспективная камера")
		if _editions < 4:
			_event(screen, "back",true,touch)
			_check(game.panel=="serial_talk" and serial.rules.stamp()==stamp, "Отмена")
			_check(old_mask==camera.cull_mask and camera.global_transform.is_equal_approx(transform),"Камера после отмены")
			_check(saved==int(game.slot.revision), "Закрытие не записывает номер")
			_press(0)
			await process_frame
			screen = serial.assignment_view as Report
		screen.set_process(false)
		_event(screen,"left",true,touch)
		screen._process(.02)
		var old_time := screen.run.elapsed
		screen.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
		screen._process(.2)
		_check(screen.run.elapsed==old_time and screen._held.is_empty(), "Пауза при потере фокуса")
		_event(screen,"action",true,touch)
		_event(screen,"action",false,touch)
		screen._again()
		for branch: int in [1-first,first]:
			if not _perform(screen,branch,touch):
				return
			_check(saved==int(game.slot.revision) and cash==serial.rules.cash(), "Никаких наград до сдачи")
			if branch != first:
				_event(screen, "left",true,touch)
				_event(screen, "left",false,touch)
				_check(screen.run.elapsed==0. and screen.run.result<0, "Новый дубль")
		_event(screen,"action",true,touch)
		screen._leave(true)
		_check(game.mode == "play", "Возврат на улицу " + key)
		_check(camera.global_transform.is_equal_approx(street) and camera.cull_mask==old_mask, "Оптика восстановлена")
		_check(camera.environment==light and camera.fov==angle, "Экспозиция восстановлена")
		_check(game.player.position==before, "Герой вернулся в прежнюю точку")
		_check(serial.rules.cash()==cash + Assignment.BONUS, "Один бонус за два дубля")
		rewards += Assignment.BONUS
		await process_frame
		_check(not is_instance_valid(screen), "Убрана сцена " + key)
		var job: Dictionary = serial.tour.data.jobs[key]
		_check(job.phase=="return" and job.dispatch.crooked==bool(first), "Запись редакции " + key)
		if first:
			if not await _act("keep") or not await _act("credit"):
				return
			_check(not job.debt.is_empty(), "Осталась расписка за вещь")
		else:
			if not await _act("return"):
				return
			_check(serial.rules.cash()==cash+Assignment.BONUS+serial.tour.REWARD, "Гонорар выдан")
			rewards += serial.tour.REWARD
		game._close()
		_editions += 1
		print("✓ ",key," · дублей 2 · ", "касание" if touch else "клавиатура")
		if failures:
			return
	game.saved = game.slot.load_latest()
	game._resume()
	await process_frame
	await physics_frame
	story = game.friday
	serial = story.region.serial
	for key: String in serial.tour.data.jobs:
		if not options.is_empty() and key not in options:
			continue
		var report: Dictionary = serial.tour.data.jobs[key].dispatch
		_check(not report.quote.is_empty() and report.elapsed>0.,"Результат загружен " + key)
	print("Выезды · %d городов · %d дублей · %d кадров · %d событий ввода · выплаты %d ₽" % [_editions,_editions*2,_frames,_gestures,rewards])
	print("Расстояние от кисти до предмета ", _max_reach)


func _perform(view: Report, side: int, touch: bool) -> bool:
	var held := ""
	var action := false
	var run := view.run
	var gap := .0
	for frame in 760:
		if run.result >= 0:
			break
		var motion := Guide.drive(run, side)
		var direction := "left" if motion.x<-.1 else ("right" if motion.x>.1 else "")
		if direction != held:
			if not held.is_empty():
				_event(view,held,false,touch)
			if not direction.is_empty():
				_event(view,direction,true,touch)
			held = direction
		if action != (motion.y>.5):
			action = motion.y>.5
			_event(view,"action",action,touch)
		view._process(1./30.)
		_frames += 1
		for i in view.hands._grips.size():
			var handle := view.hands._grips[i].to_global(view.hands._local[i])
			var joint: Node3D = view.hands._elbows[i]
			var palm := joint.to_global(Vector3(.011*(1. if i else -1.),-.284,-.035))
			gap = maxf(gap, handle.distance_to(palm))
		if run.mode==Assignment.RIVER:
			for i in 2:
				var hand := -1. if i==0 else 1.
				var handle := view.stage.wheels[i].to_global(Vector3(-hand*.3,.212,.0))
				var palm := view.stage.elbows[i].to_global(Vector3(.011*hand,-.284,-.035))
				gap = maxf(gap,handle.distance_to(palm))
	_check(gap<.012,"Кисти держат предметы " +run.id+" "+str(gap))
	_max_reach[run.mode] = maxf(_max_reach.get(run.mode,.0),gap)
	if not held.is_empty():
		_event(view,held,false,touch)
	if action:
		_event(view,"action",false,touch)
	view._process(.35)
	var ok := run.result == side
	_check(ok,"Управление " + str(view.report()))
	return ok


func _event(view: Report, button: String, pressed: bool, touch: bool) -> void:
	_gestures += 1
	if touch:
		var tap := InputEventScreenTouch.new()
		tap.index = 1 if button=="action" else 0
		tap.position = view._zones[button].get_center()*view._unit
		tap.pressed = pressed
		view._input(tap)
	else:
		var key := InputEventKey.new()
		key.keycode = {"back":KEY_ESCAPE, "left":KEY_A,"right":KEY_D,"action":KEY_SPACE}[button]
		key.physical_keycode=key.keycode
		key.pressed = pressed
		view._input(key)
