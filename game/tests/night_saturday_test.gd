extends "res://tests/night_round_test.gd"


func _run() -> void:
	game=Main.instantiate()
	game.slot=MemorySlot.new()
	game.sound.free()
	game.sound=SilentSound.new()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game._begin(true)
	story=game.friday
	await story._change_room("home",false)
	game.player.position=game.motor_pool.YARD
	game._close()
	_key(KEY_H)
	_key(KEY_N)
	_check(game.panel=="afisha" and game.hud.choices.size()==2,"Утро · только реальные рейсы")
	game._close()
	_check(game.nights.poster.saturday(),"Суббота")
	_check(story.campaign.progress.intro=="passed" and story.region!=null,"Суббота открывает карту")
	_check(game.infamy.ledger.balance("hero")==100000,"Стартовые деньги целы")
	_check(not game.nights.poster.saturday(),"Уже прошли пересменку")
	_check(story.target(game.player.position)=="door_club","У дверей клуба")
	_key(KEY_H)
	_key(KEY_N)
	_check(game.panel=="afisha" and game.hud.choices.size()==7,"Поздние рейсы")
	_press(1)
	_check(game.panel=="afisha" and game.hud.choices.front().text.contains("Ехать сейчас"),"Казино работает при прибытии")
	_press(0)
	await physics_frame
	await physics_frame
	world=story.region
	world.venues.update()
	_check(story.target(game.player.position)=="kunis_night_mednyy_krug","Казино под руками")
	_key(KEY_H)
	_key(KEY_N)
	_press(0)
	var account=game.nights.bills
	var carry=game.nights.walk
	var row:={"town":"brod","venue":Account.CLUB,"owner":"olya","id":1}
	_check(carry.route(account,row),"Поднос")
	_key(KEY_H)
	_check(game.panel=="cake_ride","Водитель предупреждает")
	_press(0)
	_check(carry.active() and game.mode=="play","Иду дальше")
	_key(KEY_H)
	_press(1)
	_check(game.panel=="city_link" and not carry.active() and not account.book.finish.won,"Кончился спор")
	game._close()
	_check(carry.route(account,row),"Новая попытка")
	carry._finish("")
	_check(game.panel=="cake_delivery","Донёс")
	game._resume()
	_check(game.panel=="cake_delivery" and not game.nights.walk.active(),"После перезапуска выбор остаётся")
	_press(0)
	_check(game.mode=="play" and game.nights.bills.book.finish.choice=="gift","Торт к чаю")
	game._resume()
	_check(game.mode=="play" and game.nights.bills.book.finish.choice=="gift","Торт не задваивается")
	game.queue_free()
	await process_frame
	await process_frame
	print("Суббота · ",checks," проверок, ",failures," ошибок")
	quit(failures)
