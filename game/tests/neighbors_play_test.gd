extends "res://tests/serial_play_test.gd"

## MemorySlot and SilentSound from the campaign test keep all progress
## private. Act through the public input path and verify restoration.
const Neighbors := preload("res://core/neighbors/neighbors.gd")
var visit: Neighbors
var calls := 0
var outcome := {}


func _run_episode() -> void:
	visit = Neighbors.new(game)
	if game.get_window().focus_exited.is_connected(game._focus_lost):
		game.get_window().focus_exited.disconnect(game._focus_lost)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.player.set_process_input(false)
	game.player.set_process_unhandled_input(false)
	story.absolute_minute = 630.
	game.minutes = 630.
	var at := Vector3(-8.15,.0,208.195)
	game.player.position = at
	await physics_frame
	visit.street(.2)
	var context := visit.nearest(at)
	_check(context.get("id")=="garden_00","Садовая, 12")
	if context.is_empty():
		return
	var previous := root.get_camera_3d()
	var visible: bool = game.player.visible
	var wallet: int = game.infamy.ledger.balance("hero")
	context.pick = true
	visit.start(_finish_visit,context)
	_check(visit.active() and game.mode=="tenement","Открыть подъезд")
	if not visit.active():
		return
	visit.focus_lost()
	var time: float = visit.report().seconds
	_frames(121)
	_check(visit.paused and visit.report().seconds==time,"Пауза")
	visit.hold(false)
	_key(KEY_A,33)
	_key(KEY_W,15)
	_key(KEY_E,1)
	_frames(131)
	_check(visit.report().actors.size()==1 and visit.report().target=="enter","Ответ соседки")
	_key(KEY_E,1)
	_frames(54)
	_key(KEY_A,41)
	_key(KEY_W,17)
	_key(KEY_E,1)
	_frames(87)
	_check(visit.report().cargo=="jar","Помидоры взяты")
	_key(KEY_ESCAPE,1)
	_key(KEY_2,1)
	_check(not visit.active() and calls==1 and outcome.get("loot",{}).is_empty(),"Единственный итог")
	_check(root.get_camera_3d()==previous and game.player.visible==visible,"Камера и игрок")
	_check(game.infamy.ledger.balance("hero")==wallet,"Бюджет проводит вызывающий код")
	visit.stop()
	_check(calls==1,"Повторная остановка")
	await process_frame
	# A second trip verifies pre-existing resources, HUD and camera.
	visit.start(_finish_visit,context)
	if not visit.active():
		_check(false,"Повторный вход")
		return
	var report := visit.report()
	_check(report.residents[0].visits==1,"Соседка помнит первый визит")
	visit.stop()
	_check(not visit.active() and calls==1,"Закрытие без расчётов")
	visit = null
	await process_frame
	print("neighbors • public entry, pause, knock, carry and restore OK")


func _key(key:int,frames:int) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.pressed = true
	visit.input(ev)
	_frames(frames)
	ev.pressed = false
	visit.input(ev)


func _frames(count:int) -> void:
	for i in count:
		visit.step(1./60.)


func _finish_visit(result:Dictionary) -> void:
	outcome = result
	calls += 1

