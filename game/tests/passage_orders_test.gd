extends "res://tests/passage_play_test.gd"

## With -- finale, take the purchases through the full physical story.
const Supply:=preload("res://sim/serial_supplies.gd")
const View:=preload("res://core/passage/play.gd")
const Celebration:=preload("res://core/passage/celebration.gd")
var before:=0
var hero_position:=Vector3.ZERO
var receipt_total:=0
var at_festival:=false


func _run_episode() -> void:
	await _visit()
	game._act()
	before=serial.rules.cash()
	hero_position=game.player.position
	var original:=str(serial.rules.stamp())
	var active:=serial.action_view as View
	_check(is_instance_valid(active),"Уличная сцена")
	if not active:
		return
	_check(active.can_shop and not active.shopping,"Отдельный необязательный магазин")
	_mistakes(active)
	if failures:
		return
	_train(active)
	if failures:
		return
	_check(game.player.position==hero_position and serial.rules.stamp()==original,"Проба не сместила героя")
	var finale:="finale" in OS.get_cmdline_user_args()
	var chosen:=["shawl","speakers","lights","streamers"] if finale else ["snacks","shawl","dessert","speakers","lights"]
	for product:String in chosen:
		var stamp:=str(serial.rules.stamp())
		var cash_before:=int(serial.rules.cash())
		var amount:=int(Supply.PRODUCTS[product][1])
		active=serial.action_view
		controls._tap(active,KEY_G)
		_check(active.shopping and active.plan.choices.size()==6,"Шесть покупок на выбор")
		if not controls.play(product,false):
			return
		receipt_total+=amount
		_check(serial.rules.cash()==cash_before-amount,"Оплата заказа "+product)
		_check(not Supply.order(serial.rules,stamp,product),"Устаревший чек "+product)
		_check(not Supply.order(serial.rules,serial.rules.stamp(),product),"Повторный заказ "+product)
		_check(serial.rules.fund()==0 and serial.rules.cash()==before-receipt_total,"Не затронута касса")
		_check(Supply.owned(serial.rules,product),"Вещь выдана")
		_check(game.mode=="passage" and not serial.action_view.shopping,"Возврат к обещанию")
	if failures:
		return
	_check(receipt_total==Supply.total(serial.rules),"Сумма чеков")
	active=serial.action_view
	controls._tap(active,KEY_G)
	controls._tap(active,KEY_6 if not finale else KEY_2)
	_check(active.plan.choices[active.pick].locked,"Заблокирована повторная или слишком дорогая покупка")
	controls._tap(active,KEY_E)
	_check(active.state=="choose" and before-receipt_total==serial.rules.cash(),"Счёт защищён")
	controls._tap(active,KEY_ESCAPE)
	controls._tap(active,KEY_TAB)
	_check(game.mode=="modal" and game.panel=="serial_talk" and game.hud.choices.size()>2,"Полный разговор и прочие дела")
	game._close()
	_check(game.player.position==hero_position,"Движения в пространстве не останутся после выхода")
	await _reload_orders()
	if failures:
		return
	if finale:
		await super._run_episode()
		_check(at_festival,"Аксессуары в сцене отплытия")
	else:
		await _workshop()
	var music:=Celebration.tune()
	_check(music.data.size()>100000 and music.get_length()>5.,"Длина вальса")
	print("Праздник · %d покупок · %d ₽ · остаток на старте %d ₽ · %d кадров" % [chosen.size(),receipt_total,before-receipt_total,controls.frames])


func _act(id: String) -> bool:
	if not await super._act(id):
		return false
	if id=="horn":
		var event:Celebration=serial.shot._festival
		_check(is_instance_valid(event.paper) and event.paper.multimesh.instance_count==Celebration.COUNT,"Бумажный дождь")
		_check(is_instance_valid(serial.gifts.rail) and is_instance_valid(serial.gifts.pier),"Флажки и огни на борту и пирсе")
		var mom:=serial.shot._guests.get("valentina") as Node3D
		_check(is_instance_valid(mom) and mom.has_meta("party_scarf"),"Мама в подарке сына")
		event.move(Vector3.ZERO,.87,.4)
		_check(event.paper.multimesh.get_instance_transform(0).origin.is_finite(),"Движение лент")
		at_festival=true
	return true


func _mistakes(view:View) -> void:
	view.set_process(false)
	var stamp:=str(serial.rules.stamp())
	var rev:=int(game.slot.revision)
	controls._tap(view,KEY_G)
	controls._tap(view,KEY_2)
	controls._key(view,KEY_E,true)
	view._process(.115)
	controls._tap(view,KEY_P)
	var stopped:=view.task.elapsed
	view._process(.13)
	_check(view.paused and view.task.elapsed==stopped and view.held.is_empty(),"Пауза снимает удержание")
	controls._tap(view,KEY_SPACE)
	controls._tap(view,KEY_R)
	_check(view.state=="run" and view.task.elapsed==0.,"Начать заново")
	controls._key(view,KEY_E,true)
	for i in 160:
		view._process(.025)
		if view.state=="finish":
			break
	_check(view.state=="finish","Подарок в руках")
	controls._tap(view,KEY_ESCAPE)
	_check(view.shopping and view.state=="choose","Возврат до оплаты")
	controls._tap(view,KEY_ESCAPE)
	_check(not view.shopping and view.state=="choose","Вернуться к эпизоду")
	_check(serial.rules.stamp()==stamp and int(game.slot.revision)==rev and serial.rules.cash()==before,"Отмена без списания и записи")


func _train(view: View) -> void:
	var rank:=int(game.infamy.book.currency)
	var wallet:=int(serial.rules.cash())
	var chapter:=int(serial.rules.chapter())
	var stamp:=str(serial.rules.stamp())
	controls._tap(view,KEY_T)
	controls._key(view,KEY_E,true)
	for i in 132:
		view._process(.025)
		if view.state=="score":
			break
	_check(view.state=="score" and view.record.best>0.,"Запись времени")
	_check(serial.rules.stamp()==stamp and serial.rules.chapter()==chapter,"Тренировка не продвигает сюжет")
	_check(wallet==serial.rules.cash() and rank==int(game.infamy.book.currency),"Тренировка не даёт денег и очков")
	controls._key(view,KEY_E,false)
	controls._tap(view,KEY_ESCAPE)


func _reload_orders() -> void:
	game.saved=game.slot.load_latest()
	game._resume()
	await process_frame
	await physics_frame
	world=story.region
	serial=world.serial
	_check(serial.rules.data.phase=="invite" and serial.rules.cash()==before-receipt_total,"После загрузки покупки не пропали")
	_check(Supply.total(serial.rules)==receipt_total and serial.rules.data.hands.promise.runs==1,"Список товаров и рекорды после загрузки")


func _workshop() -> void:
	serial.journal()
	_check(game.hud.choices.any(func(button): return "Тренировки" in button.text),"Ссылка в журнале")
	serial._workshop()
	_press(0)
	var view:=serial.action_view as View
	_check(view.review and not view.can_shop,"Повтор из журнала")
	view.set_process(false)
	_train(view)
	_check(serial.rules.data.hands.promise.runs==2,"Сохранено две попытки")
	controls._tap(view,KEY_ESCAPE)
	_check(game.panel=="serial_workshop","Возврат к рекордам")
	game._close()
