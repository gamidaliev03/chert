extends "res://tests/serial_play_test.gd"

const STEP:=1./60.

func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	seed(int(args[0]) if args.size() else 757)
	game=Main.instantiate()
	game.slot=MemorySlot.new()
	game.sound.free()
	game.sound=SilentSound.new()
	root.add_child(game)
	game.get_window().focus_exited.disconnect(game._focus_lost)
	game.hurry=true
	await game._launch(false,true)
	game.set_process(false)
	game.set_physics_process(false)
	story=game.friday
	var vehicle=game.motor_pool.vehicles.cherry
	var spawn=vehicle.position
	var hero=game.player.position
	_check(game.mode=="play" and game.context=="car","С улицы доступен подход к машине")
	for n in 123:
		await physics_frame
		game._physics_process(STEP)
		story.advance(STEP)
	_check(game.player.position.distance_to(hero)<.15,"Прохожие не сдвинули точку входа")
	_check(vehicle.to_local(game.player.position).x< -1.38,"Чистое место рядом с дверью")
	_check(game.friday.street_people.actors.size()>5,"На улице есть люди")
	game._enter_car()
	for n in 65:
		if game.mode!="seat_change":
			break
		game.keys.transition(STEP)
		await physics_frame
	_check(game.driving and game.car==vehicle,"Сел без преград")
	Input.action_press("move_forward")
	for t in 153:
		await physics_frame
		game._physics_process(STEP)
		story.advance(STEP)
		if game.road.live() or game.player.position.distance_to(spawn)>11.:
			break
	Input.action_release("move_forward")
	var trip:=float(game.player.position.distance_to(spawn))
	_check(trip>9.8 and game.infamy.car("cherry").missing,"Можно плавно отъехать, пройдено "+str(trip))
	_check(not game.road.live(),"Ни один пешеход не на пути выезда "+str(game.road.report()))
	_check(game.car.wear==0,"Кузов цел")
	_check(not game.player.visible and game.mode=="play","Один водитель")
	_check(game.infamy.claims().has("sanya"),"Владелец помнит")
	_check(not game.infamy.book.learned.has("wheels"),"Без бесплатного навыка")
	game.blackbook.enter()
	game.blackbook._select(1)
	game.blackbook._run()
	game.blackbook.leave()
	game.saved=game.slot.load_latest()
	game.hurry=true
	game._resume()
	await physics_frame
	_check(game.driving and game.infamy.grade("wheels")==1 and game.car.position.distance_to(spawn)>9.8,"После загрузки та же машина и умение")
	_check(abs(game.car.speed)<.01,"Нейтраль при загрузке")
	print("Садовая  ·  ",story.population.people.size()," жителей, свободный выезд ",snappedf(trip,.01)," м  ·  ошибок ",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(int(failures>0))

