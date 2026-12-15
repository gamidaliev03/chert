extends "res://tests/serial_play_test.gd"

func _run() -> void:
	game=Main.instantiate()
	game.slot=MemorySlot.new()
	game.sound.free()
	game.sound=SilentSound.new()
	root.add_child(game)
	game.get_window().focus_exited.disconnect(game._focus_lost)
	game._begin(true)
	game.set_process(false)
	game.set_physics_process(false)
	story=game.friday
	await story._change_room("home",false)
	game._close()
	var name_before:String=game.dinner.state.run_id
	var clerk=story.campaign
	var damage:=1850
	var accident:String=clerk.ledger.issue("workshop","hero","repair",damage,681,{"site":"workshop"})
	_check(not accident.is_empty(),"Выдан счёт за ремонт")
	game.infamy.act("ride/roma","ride","roma","Не отдал машину")
	story.started=true
	story.absolute_minute=Campaign.FIRST_DEADLINE+3
	story._step_clock()
	_check(clerk.progress.has("overtime") and clerk.progress.intro=="active" and clerk.progress.ending=="","Дедлайн прошёл, игрок на той же улице")
	_check(clerk.state.run_id==name_before and game.infamy.claims().has("roma") and clerk.ledger.amount_due(accident,1925)>=damage,"Сохранены знакомые и неоплаченный счёт")
	story.absolute_minute+=300
	story._step_clock()
	_check(clerk.progress.intro=="active" and game.mode=="play" and story._backup_available(),"Можно продолжать без таймера")
	game._save()
	var data:Dictionary=game.slot.load_latest()
	game.saved=data
	game._resume()
	story=game.friday
	_check(story.campaign.progress.has("overtime") and story.started and not story.intro_shown,"Доступно после загрузки")
	var line:Callable
	for row:Array in story.phone_rows():
		if str(row[0]).begins_with("Диспетчер"):
			line=row[1]
	if line.is_valid():
		line.call()
		_check(game.panel=="chief","Связь с диспетчером")
		story._take_receipt()
		_check(story._ready_for_saturday(),"Толя принял смену, остались все условия для второй главы")
		story.absolute_minute+=2.
		story._step_clock()
		_check(game.mode=="modal" and game.panel=="intro_result" and story.campaign.progress.intro=="passed","Пришло голосовое")
		story._continue_week()
		_check(game.mode=="play" and story.region!=null and story.region.serial!=null,"На карте задание с катером")
		_check(story.campaign.ledger.amount_due(accident,int(story.absolute_minute))>=damage and game.infamy.claims().has("roma"),"Переход не списал долги")
		_check(story.week.satiety()>.91,"Вторая глава без лишнего списания сытости")
	else:
		_check(false,"Диспетчер доступен")
	game.queue_free()
	await process_frame
	await process_frame
	if not failures:
		print("Просроченная смена · ремонт, житель, память, загрузка, долг Толе и начало истории с катером")
	quit(failures)
