extends "res://tests/serial_play_test.gd"

const Guide := preload("res://tests/serial_assignment_test.gd")
const Field := preload("res://core/serial_field.gd")
const Assignment := preload("res://sim/serial_assignment.gd")


func _run_episode() -> void:
	await super._run_episode()
	if failures:
		return
	var old_camera: Camera3D = root.get_camera_3d()
	var towns := ["zavodskoe","kamyshi","gorki","bereg","torfyanoe","kosa","sad","lipki"]
	for i in towns.size():
		var touch := i >= 4
		var town: String = towns[i]
		serial.select_town(town)
		if not await _act("take"):
			return
		await _visit()
		game._act()
		if game.panel != "serial_talk":
			_check(false, "Нет сцены " + town)
			return
		var before: Vector3 = game.player.position
		var balance := int(serial.rules.cash())
		var key: String = serial.rules.stamp()
		var revision := int(game.slot.revision)
		_press(0)
		await process_frame
		var screen: Field = serial.assignment_view
		if not is_instance_valid(screen) or game.panel != "serial_field":
			_check(false, "Нет репортажа " + town)
			return
		_check(screen.stage.view.world_3d != game.get_world_3d(),"Собственный мир репортажа")
		_check(screen.stage.view.get_camera_3d()==screen.stage.eye and root.get_camera_3d()==old_camera,"Камера города не подменена")
		if i in [0,4]:
			_event(screen,"back",true,touch)
			_check(game.panel=="serial_talk" and key==serial.rules.stamp() and game.slot.revision==revision,"Отход до начала")
			_press(0)
			await process_frame
			screen=serial.assignment_view
		screen.set_process(false)
		if not _round(screen, int(touch), touch):
			return
		_check(game.slot.revision==revision and key==serial.rules.stamp() and serial.rules.cash()==balance,"Без публикации ничего не записано")
		if i in [0,4]:
			_event(screen,"left",true,touch)
			_event(screen,"left",false,touch)
			_check(screen.run.stage=="ready" and screen.run.elapsed==.0,"Повторить бесплатно")
			_check(screen.effects.scraps.is_empty(),"При повторе следы исчезают")
			if not _round(screen, int(touch),touch):
				return
		_event(screen,"action",true,touch)
		screen._leave(true)
		_check(serial.rules.cash()==balance+Assignment.BONUS,"Один гонорар при повторном нажатии")
		_check(game.mode=="play" and serial.tour.data.jobs[town].phase=="return","После репортажа на улицу")
		_check(game.player.position==before and root.get_camera_3d()==old_camera,"Та же улица и прежняя позиция")
		await process_frame
		_check(not is_instance_valid(screen),"Освобождены диорама и управление")
		if touch:
			if not await _act("keep") or not await _act("credit"):
				return
			_check(story.campaign.reputation.data.qualified.has(town),"После проделки засчитан отказ")
			game._close()
		elif not await _act("return"):
			return
		serial._edition(town,0)
		game._close()
		print("✓ ",town," · ","тач" if touch else "клавиатура")
		if failures:
			return
	game.saved=game.slot.load_latest()
	game._resume()
	await process_frame
	await physics_frame
	story=game.friday
	serial=story.region.serial
	for id: String in towns:
		var report: Dictionary = serial.tour.data.jobs[id].dispatch
		_check(str(report.quote)!="" and report.elapsed>.0,"После загрузки остался репортаж " + id)
	print("Двадцать поселений · восемь мини-сцен с вводом, выход, повторная попытка, публикация и восстановление")


func _round(screen: Field, side: int, touch: bool) -> bool:
	var held := ""
	var brake := false
	var gap := .0
	for frame in 660:
		if screen.run.result != -1:
			break
		var input := Guide.drive(screen.run,side)
		var direction := "left" if input.x<-.1 else ("right" if input.x>.1 else "")
		if held != direction:
			if held != "":
				_event(screen, held, false, touch)
			if direction != "":
				_event(screen, direction, true, touch)
			held = direction
		if brake != (input.y>.5):
			brake=input.y>.5
			_event(screen, "action", brake, touch)
		screen._process(1./30.)
		if screen.run.mode == Assignment.RIVER:
			for i in 2:
				var hand := -1. if i==0 else 1.
				var handle := screen.stage.wheels[i].to_global(Vector3(-hand*.3,.212,.0))
				var palm := screen.stage.elbows[i].to_global(Vector3(.011*hand,-.284,-.035))
				gap = maxf(gap,handle.distance_to(palm))
	_check(gap<.012,"Кисти гребца на рукоятках обоих вёсел · "+str(gap))
	if held != "":
		_event(screen,held,false,touch)
	if brake:
		_event(screen,"action",false,touch)
	screen._process(.35)
	if screen.effects.flecks:
		_check(screen.effects.flecks.visible_instance_count>0,"Очевидцы отметили успех")
		for _step in 9:
			screen._process(.24)
		_check(screen.effects.flecks.visible_instance_count==0,"После финала ретрансляция эффекта не зациклена")
	var correct := screen.run.result==side
	_check(correct, "Ввод не дошёл · " + str(screen.report()))
	return correct


func _event(screen: Field, id: String, down: bool, touch: bool) -> void:
	if touch:
		var event := InputEventScreenTouch.new()
		event.index = 1 if id=="action" else 0
		event.position = screen._zones[id].get_center()*screen._unit
		event.pressed = down
		screen._input(event)
	else:
		var event := InputEventKey.new()
		event.keycode = {"back":KEY_ESCAPE, "left":KEY_A, "right":KEY_D, "action":KEY_SPACE}[id]
		event.physical_keycode=event.keycode
		event.pressed=down
		screen._input(event)
