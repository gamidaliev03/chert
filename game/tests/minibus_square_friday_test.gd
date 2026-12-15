extends "res://tests/minibus_square_test.gd"

## The address must exist before the OpenWorld region is enabled.
func _run()->void:
	game=Main.instantiate()
	game.slot=MemorySlot.new()
	game.sound.free()
	game.sound=SilentSound.new()
	root.add_child(game)
	game._begin(true)
	game.set_process(false)
	game.set_physics_process(false)
	story=game.friday
	ride=game.episodes.scenes.minibus
	door=game.cabin.meeting
	await physics_frame
	await physics_frame
	_check(story.region==null and story.room=="home","Начало пятницы")
	if _bus("tea") and await _at_clock():
		_check(story.region==null and story.room.is_empty(),"Площадь до субботы")
		var issued:Dictionary=door.card().duplicate()
		for key:String in ["seat","serial"]:
			door.card().erase(key)
		if await _reload("tea"):
			_check(door.at_stop() and door.person.id==issued.id and door.person.serial==issued.serial,"Старый пригласительный")
			if await _finish("tea"):
				_tap(KEY_H)
				_check(game.trips.ids[1]=="office" and game.trips.ids[8]=="quay","Работа и площадь по-прежнему на месте")
				_tap(KEY_2)
				_check(game.trips.last_stop=="office" and game.mode=="play","Возвращение в сюжет")
	print("У часов до выхода на смену · гостей ",guest_count,", событий ",gestures,", кадров ",frames,", ошибок ",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(failures)
