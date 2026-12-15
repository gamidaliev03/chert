extends RefCounted

## "Мне только спросить". Both counters feed one settlement path. The
## campaign pauses for the dash but the actual street, traffic and feet stay.
const Accounts := preload("res://sim/unpaid/accounts.gd")
const Stage := preload("res://core/unpaid/street.gd")
const Overlay := preload("res://core/unpaid/ticket.gd")
var game
var street: Stage
var dash: Overlay
var _end := Callable()
var _layer: CanvasLayer
var _prior := {}
var _ticket := ""
var paused := false


func _init(owner) -> void:
	game = owner


func available(lane: String) -> bool:
	if game.infamy == null or not game.friday.active or not is_instance_valid(game.friday.region):
		return false
	if game.episodes.active() or game.driving or game.player.seated or game.visit_was_inside or not game.friday.room.is_empty():
		return false
	if game.friday.conflict.active() or game.road.live() or game.porch.carried() or game.street_games.active():
		return false
	# The tray needs its own footstep and balance updates. Suspending
	# those during a run would register the dash as a lift in a vehicle.
	var rounds = game.get("nights")
	if rounds != null and rounds.walk.active():
		return false
	return Accounts.new(game.infamy).ready(lane)


func _row(lane: String, desk: Accounts, back: String) -> Array:
	var amount := desk.outstanding(lane)
	var now := mini(amount, desk.ledger.balance("hero"))
	var text := "Погасить %d ₽" % amount
	if now > 0 and now < amount:
		text = "Внести %d ₽ из %d ₽" % [now, amount]
	return [text, _pay.bind(lane, str(desk.contract(lane).id), back)]


func refused(lane: String, rows: Array = []) -> bool:
	if game.infamy == null:
		return false
	var desk := Accounts.new(game.infamy)
	var left := desk.outstanding(lane)
	if left <= 0:
		return false
	if game.episodes.active():
		return true
	if desk.refuse(lane):
		game._save()
	if lane == "taxi":
		rows.push_front(_row(lane, desk, "taxi"))
	else:
		game._open("motor_debt", "БРОДСКИЙ АВТОРЕМОНТ", "Знакомая походка",
			"«Давай сначала за прошлую работу. Вон твоя бумажка на гвоздике. Осталось %d ₽»." % left, [
				_row(lane, desk, "garage"), ["Отойти от кассы", game._close],
			])
	return true


func _pay(lane: String, id: String, back: String) -> void:
	if game.episodes.active() or game.infamy == null:
		return
	var desk := Accounts.new(game.infamy)
	var paid := desk.pay(lane, id)
	if paid <= 0:
		game.hud.message("На счёте нет денег." if desk.ledger.balance("hero") == 0 else "Этот счёт уже закрыт.")
		return
	game.friday.phone.advance(int(game.friday.absolute_minute))
	game._save()
	game.sound.effect("terminal")
	var left := desk.outstanding(lane)
	if back == "garage":
		game.motor_pool.panel(game, "Получено %d ₽. Заказ закрыт." % paid)
	elif back == "taxi":
		game.friday.region.taxi.panel()
	else:
		game._close()
	var detail := "Осталось %d ₽." % left if left > 0 else "Счёт закрыт."
	game.hud.message("Переведено %d ₽. %s" % [paid, detail])


func work(id: String, action: String, price: int, old: String) -> String:
	return Accounts.new(game.infamy).start_work(id, action, price, old)


func cab(result: Dictionary, yaw: float) -> bool:
	if Accounts.new(game.infamy).start_taxi(result, yaw).is_empty():
		return false
	begin()
	return true


func begin() -> void:
	var desk := Accounts.new(game.infamy)
	var bill := desk.contract("running")
	if bill.is_empty():
		return
	var taxi: bool = bill.walkout.service == "taxi"
	var who := Accounts.Rules.CAB if taxi else Accounts.Rules.MECHANIC
	var point: Vector3 = game.player.global_position
	if taxi:
		var parked = game.friday.region.taxi.car
		if is_instance_valid(parked):
			var origin: Vector3 = parked.global_position
			bill.walkout.parked = [origin.x,origin.y,origin.z,parked.rotation.x]
	var now := int(game.friday.absolute_minute)
	game.friday.phone.advance(now)
	game.friday.phone.remember_where(str(bill.lender), str(bill.meeting), who, "last_seen", [point.x, point.y, point.z])
	var people = game.friday.street_people
	var seen: Array = people.react("prank", point, {"owner":who, "loudness":1.35})
	desk.remember(seen, point)
	game._close()
	game._save()
	resume()


func resume() -> void:
	if game.episodes.active() or game.infamy == null:
		return
	var desk := Accounts.new(game.infamy)
	var bill := desk.contract("running")
	if bill.is_empty():
		return
	# The contract was created before saving. A reload starts at that
	# doorstep, with those witnesses, even if it was a diverted taxi ride.
	var id := str(bill.id)
	if desk.outstanding("running") == 0 or not game.episodes.open("unpaid", _settle.bind(id), bill):
		# An unavailable doorway or a shop that closed during reload cannot
		# count as a capture or authorize a transfer on the player's behalf.
		_settle({"outcome":"deferred"}, id)


func _settle(result: Dictionary, id: String) -> void:
	var desk := Accounts.new(game.infamy)
	var bill := desk.contract("running")
	game.friday.campaign.advance(int(game.friday.absolute_minute))
	var receipt := desk.resolve(id, str(result.outcome))
	if receipt.is_empty():
		game._close()
		return
	var taxi: bool = receipt.service == "taxi"
	var lane := "taxi" if taxi else "garage"
	var who := Accounts.Rules.CAB if taxi else Accounts.Rules.MECHANIC
	var now := int(game.friday.absolute_minute)
	game.friday.phone.advance(now)
	var at: Vector3 = game.player.global_position
	if receipt.outcome == "returned":
		game.friday.street_people.react("return", at, {"owner":who})
	var people := [who]
	people.append_array(bill.walkout.get("seen", []))
	game.friday.population.observe("service_" + str(receipt.outcome), str(bill.meeting), now, people, {"contract":id, "amount":receipt.balance})
	game.safe_feet = at
	game.reset_camera = true
	game._save()
	var headline := "Счёт вернулся"
	var quote := "«Можно было просто спросить, возьму ли перевод»."
	match receipt.outcome:
		"escaped":
			headline = "Оторвался"
			quote = "Костик прислал номер карты. «В следующий раз я тебя ещё и обратно пешком повезу»." if taxi else "Из мастерской пришло фото наряда. «Ключи у тебя. Второй экземпляр у нас»."
		"caught":
			headline = "Догнали"
			quote = "«Стой! Я тебя бесплатно уже до этого угла проводил»." if taxi else "«Мы ж тебе машину сделали. Чего тогда пешком?»"
		"stopped":
			headline = "Остался у кассы" if not taxi else "Остался у машины"
			quote = "«Вот и хорошо. Пока терминал не уснул»."
		"returned":
			headline = "Остановился сам"
		"deferred":
			headline = "Счёт в телефоне"
			quote = "«Ладно, запишу. Можно сразу на карту»."
	var amount := int(receipt.balance)
	var note := "Переведено %d ₽." % int(receipt.paid) if receipt.paid > 0 else "Деньги не списаны."
	var rows := [["Дальше", game._close]]
	if amount > 0:
		note += " Долг %d ₽. Срок — %s. Чёртофон → Кому должен." % [amount, game.friday._deadline(int(receipt.due))]
		if desk.ledger.balance("hero") > 0:
			rows.append(_row(lane, desk, "done"))
	elif receipt.paid > 0:
		note += " Счёт закрыт."
		game.sound.effect("terminal")
	game._open("unpaid_result", "МНЕ ТОЛЬКО СПРОСИТЬ", headline, quote + "\n\n" + note, rows)


func start(done: Callable, bill: Dictionary) -> void:
	_end = done
	_ticket = bill.id
	paused = false
	_prior = {"hud":game.hud.visible, "mouse":Input.mouse_mode, "distance":game.camera_distance, "fov":game.camera.fov}
	game.mode = "unpaid_open"
	game.panel = "unpaid"
	game.hud.clear_overlay()
	game.hud.hide()
	game.sound.hush()
	if is_instance_valid(game.tactile) and game.hud.touch:
		game.tactile._clear()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	street = Stage.new()
	game.add_child(street)
	if not street.setup(game, bill):
		stop()
		return
	_layer = CanvasLayer.new()
	_layer.name = "UnpaidTicket"
	_layer.layer = 118
	game.add_child(_layer)
	dash = Overlay.new()
	_layer.add_child(dash)
	dash.setup(game, street, int(bill.walkout.price))


func active() -> bool:
	return is_instance_valid(street) and not street.is_queued_for_deletion()


func stop(linger := false) -> void:
	_end = Callable()
	if not active():
		return
	if is_instance_valid(_layer):
		dash.release()
		_layer.hide()
		_layer.queue_free()
	_layer = null
	dash = null
	if linger:
		street.wait_at_counter()
	else:
		street.dispose()
		street.queue_free()
	street = null
	game.camera_distance = _prior.distance
	game.camera.fov = _prior.fov
	game.hud.visible = _prior.hud
	Input.mouse_mode = _prior.mouse
	game.mode = "play"
	game.panel = ""
	paused = false
	_ticket = ""


func _pause(value: bool) -> void:
	paused = value
	dash.release()
	street.held = value
	dash.paused = value
	game.mode = "unpaid_hold" if value else ("unpaid" if street.running else "unpaid_open")
	dash.queue_redraw()


func focus_lost() -> void:
	if active() and street.result.is_empty():
		_pause(true)


func input(event: InputEvent) -> void:
	if not active() or event.is_echo() or not street.result.is_empty():
		return
	var key := dash.read(event)
	if key == "pause":
		_pause(not paused)
	elif key == "pay":
		if paused:
			_pause(false)
		street.surrender()
	elif key == "crouch" and not paused and street.running:
		game.player.duck()


func step(delta: float) -> void:
	if not active() or paused:
		return
	street.draw_frame(minf(.1, delta))
	dash.queue_redraw()
	if not street.complete:
		return
	var target := _end
	var result := report()
	stop(target.is_valid())
	if target.is_valid():
		target.call(result)


func report() -> Dictionary:
	if not active():
		return {}
	return {"id":_ticket, "outcome":street.result, "taxi":street.taxi, "holding":paused,
		"running":street.running, "t":street.elapsed, "gap":street.gap, "away":street.away,
		"chaser":[street.actor.global_position.x, street.actor.global_position.y, street.actor.global_position.z],
		"pursuit":street.motion.travelled, "words":street.words, "seen":street.actor.is_visible_in_tree()}
