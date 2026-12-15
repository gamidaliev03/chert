extends "res://tests/serial_play_test.gd"
const Tune:=preload("res://core/pawn/tune.gd")
const Sheet:=preload("res://sim/door_accounts.gd")
const Vice:=preload("res://sim/infamy.gd")
const HOUSE:="garden_00"
const DT:=1./60.


func _press(code:int) -> void:
	var key:=InputEventKey.new()
	key.physical_keycode=code
	key.keycode=code
	key.pressed=true
	game._unhandled_input(key)
	key.pressed=false
	game._unhandled_input(key)


func _run_episode() -> void:
	game._close()
	game.get_window().focus_exited.disconnect(game._focus_lost)
	game.visit_was_inside=false
	game.porch._bind()
	var sheet=game.porch.account
	var ledger=game.infamy.ledger
	var cargo:={"id":HOUSE,"address":"Садовая, 12","tv_event":{"owner":"porch.garden_00.04","owner_name":"Яша",
		"id":HOUSE+"/4","address":"Садовая, 12","seen":[],"model":2,"condition":87},"loot":{"kind":"tv","condition":87,"model":2}}
	sheet.begin(HOUSE)
	sheet.finish(cargo)
	var cash:int=ledger.balance("hero")
	var reserved:int=ledger.balance("pawnshop")
	game._update_props()
	game.player.position=game.porch.SHOP
	await physics_frame
	game.porch.step(.2)
	game._refresh_context()
	if game.porch.action!="pawn":
		_check(false,"Приёмка у первой витрины "+str(game.porch.report()))
		return
	_press(KEY_N)
	if game.mode!="pawn":
		_check(false,"У окна — игровая настройка")
		return
	var host=game.episodes.host
	_check(host.active() and host.shop.camera.current and not game.hud.visible,"Собственный свет и камера")
	game.episodes.focus_lost()
	_check(host.tune.pause,"Потеря фокуса")
	_press(KEY_2)
	_check(game.mode=="play" and game.hud.visible and game.camera.current,"Отказ у прилавка")
	_check(not sheet.held().is_empty() and ledger.balance("hero")==cash,"Телевизор и деньги сохранились")
	_press(KEY_E)
	if game.mode!="pawn":
		_check(false,"Возврат к прилавку через E")
		return
	host=game.episodes.host
	for tick in 720:
		var tune:Tune=host.tune
		if tune.state=="offer":
			break
		var goal:float=tune.target()
		# Move a contact point from wheel to wheel as the marks drift.
		var drag:=InputEventScreenTouch.new()
		drag.index=9
		drag.position=host.meter.target.position+Vector2(host.meter.target.size.x*goal,25.)
		drag.pressed=true
		game._unhandled_input(drag)
		game.episodes.step(DT)
		if tick in [10,181]:
			await process_frame
	if host.tune.state!="offer":
		_check(false,"Три канала за одно посещение "+str(host.report()))
		return
	var offer:int=host.tune.wage
	var terms:Dictionary=sheet.counter_terms()
	_check(offer>3000 and offer<=int(terms.cap),"Цена зависит от состояния и настройки")
	_press(KEY_E)
	for frame in 83:
		game.episodes.step(DT)
	_check(game.mode=="play" and game.hud.visible and not game.episodes.active(),"После передачи вернулись на улицу")
	_check(ledger.balance("hero")==cash+offer and sheet.held().is_empty(),"Одна выплата и пустые руки")
	_check(sheet.sell(game.episodes.last).is_empty() and ledger.balance("hero")==cash+offer,"Чек нельзя применить повторно")
	_check(ledger.balance("pawnshop")==reserved and game.infamy.claims().has("porch.garden_00.04"),"В другом окне остались деньги на сюжет, хозяин помнит")
	var after:=Sheet.new(Vice.new(game.slot.checkpoint.dinner))
	_check(after.file.history[0].location=="garden_00/4" and after.file.history[0].cash==offer,"Сохранились владелец и сумма")
	for fps:int in [30,60,120]:
		for j:int in 7:
			terms.seed=j*13
			var tune:=Tune.new(terms)
			for i in 14*fps:
				tune.wheel=signf(tune.target()-tune.dial) if absf(tune.dial-tune.target())>.03 else .0
				if tune.state=="offer":
					tune.hit()
				tune.tick(1./float(fps))
				if not tune.live:
					break
			_check(tune.result.get("sold",false) and tune.stations==3,"Клавиши %d Гц вариант %d"%[fps,j])
	print("Киоск • отказ, касание, 21 настройка, точный расчёт ",offer," ₽, память владельца")

