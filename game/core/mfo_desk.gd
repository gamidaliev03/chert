extends RefCounted

const Counter := preload("res://world/mfo_counter.gd")
const Ledger := preload("res://sim/ledger.gd")
const Reach := preload("res://core/interaction_reach.gd")
const PREFIX := "retail/plyos/mfo_"
const SPOTS := {"desk": Counter.DESK, "shelf": Counter.SHELF, "drop": Counter.DROP}
const PROMPTS := {
	"desk": "К Борьке за стойку", "shelf": "К коробкам с делами", "drop": "Ящик исходящей почты"
}


class Hours:
	extends RefCounted

	func is_open(_venue: String, minute: int) -> bool:
		return posmod(minute, 1440) >= 420 and posmod(minute, 1440) < 1020


var shop
var desk_actor: Node3D
var clerk := ""
var greeted := false
var calendar := Hours.new()


func _init(trade) -> void:
	shop = weakref(trade)
	for loan: Dictionary in trade.story.campaign.ledger.state.contracts.values():
		if loan.lender == "mfo" and str(loan.get("site", "")).is_empty():
			loan.site = Counter.SITE
	var population = trade.story.population
	for id: String in population.records.plyos.residents:
		var p: Dictionary = population.people[id]
		if (
			not id.begins_with("plyos.")
			or id.ends_with(".049")
			or p.has("employer")
			or p.has("road_duty")
			or population.venue_duties.has(id)
		):
			continue
		var first := str(p.name).get_slice(" ", 0)
		if int(p.age) < 25 or int(p.age) > 63 or first not in population.MALE:
			continue
		if clerk.is_empty() or first == "Борис":
			clerk = id
		if first == "Борис":
			break
	if not clerk.is_empty():
		var chosen: Dictionary = population.people[clerk]
		var surname: String = str(chosen.name).get_slice(" ", 1)
		population.assign_venue_host(
			clerk,
			Counter.SITE,
			"Борис " + surname,
			"Принимает посетителей в «БыстроГроше»",
			calendar
		)


func _shop():
	return shop.get_ref()


func _now() -> int:
	return int(_shop().story.absolute_minute)


func _book():
	return _shop().story.campaign.ledger


func sync_actor() -> void:
	var trade = _shop()
	if trade.active_town != "plyos" or not calendar.is_open("", _now()) or clerk.is_empty():
		clear()
		return
	if not is_instance_valid(desk_actor):
		trade.story.street_people.withdraw([clerk])
		desk_actor = trade.story.street_people.create_resident(trade.story.population.people[clerk])
		desk_actor.reparent(trade.region.regions, false)
		desk_actor.position = trade.region.regions.site("trade_plyos") + Counter.BORIS
		desk_actor.rotation.y = PI
		desk_actor.call("hold", "receipt")
	desk_actor.call("pose", 0.0, false, .15)


func clear() -> void:
	greeted = false
	if is_instance_valid(desk_actor):
		desk_actor.hide()
		desk_actor.queue_free()
	desk_actor = null


func spot() -> String:
	var trade = _shop()
	if trade.active_town != "plyos":
		return ""
	var centre: Vector3 = trade.region.regions.site("trade_plyos")
	var at: Vector3 = trade.game.player.position
	var near := .97 * .97
	var place := ""
	for key: String in SPOTS:
		var pt := centre + Vector3(SPOTS[key])
		var d := at.distance_squared_to(pt)
		if d < near and Reach.clear(trade.game.get_world_3d(), at, pt):
			place = PREFIX + key
			near = d
	return place


func prompt(id: String) -> String:
	return "E   ·   " + str(PROMPTS[id.trim_prefix(PREFIX)])


func _valid(key: String) -> bool:
	return spot() == PREFIX + key and calendar.is_open("", _now())


func _loans(open_only := true) -> Array:
	var result := []
	for item: Dictionary in _book().state.contracts.values():
		if (
			item.lender == "mfo"
			and item.borrower == "hero"
			and (not open_only or item.closed == "")
		):
			result.append(item)
	return result


func _show(page: String, title: String, text: String, rows: Array) -> void:
	rows.append(["Отойти", _shop().game._close])
	_shop().game._open(page, Counter.TITLE, title, text, rows)


func panel(id: String) -> bool:
	if spot() != id:
		return false
	var key := id.trim_prefix(PREFIX)
	if not calendar.is_open("", _now()):
		_show(
			"mfo_closed",
			"Приём окончен",
			"Приём и выемка исходящих ежедневно с 07:00 до 17:00.",
			[]
		)
	elif key == "desk":
		if not greeted:
			_shop().game.sound.speak("mfo_boris")
			greeted = true
		_menu()
	else:
		_station(key)
	return true


func _menu(page := 0) -> void:
	var loans := _loans()
	var rows := [["Условия и новый договор", _rates]]
	for i in range(page * 3, mini(page * 3 + 3, loans.size())):
		var c: Dictionary = loans[i]
		rows.append(
			[
				(
					"Договор №%s · %d ₽"
					% [str(c.id).get_slice("-", 1), _book().amount_due(c.id, _now())]
				),
				_account.bind(c.id)
			]
		)
	if page > 0:
		rows.append(["Предыдущие договоры", _menu.bind(page - 1)])
	if (page + 1) * 3 < loans.size():
		rows.append(["Следующие договоры", _menu.bind(page + 1)])
	var intro := "Борис кладёт на стол карандаш, привязанный к дыроколу. «Дырокол тоже привязан. Это мы после прошлой инвентаризации»."
	if not loans.is_empty():
		intro += " Действующих договоров: %d." % loans.size()
	_show("mfo_desk", "Стойка в ломбарде", intro, rows)


func _rates() -> void:
	var rules: Dictionary = Ledger.CREDIT.mfo
	var rows := []
	for amount in [rules.minimum, 4000, 7000, rules.maximum]:
		rows.append(["Рассчитать %d ₽" % amount, _offer.bind(amount)])
	_show(
		"mfo_rates",
		"Условия БыстроГроша",
		(
			"Наличными от %d до %d ₽ на 24 игровых часа. При выдаче комиссии нет. Каждые полные сутки начисляется 50%% от остатка основной суммы. Частичная оплата сначала гасит проценты. От 3 000 ₽ остатка можно остановить начисления и закрыть договор двумя поручениями."
			% [rules.minimum, rules.maximum]
		),
		rows
	)


func _offer(amount: int) -> void:
	var now := _now()
	var text := (
		"На руки %d ₽. Срок — %s. До первых полных суток к возврату %d ₽. Через сутки без платежей — %d ₽. При подписании обменяетесь номерами."
		% [
			amount,
			_shop().story._deadline(now + int(Ledger.CREDIT.mfo.term)),
			amount,
			amount + floori(amount * .5)
		]
	)
	_show(
		"mfo_offer",
		"Договор на %d ₽" % amount,
		text,
		[
			[
				"Подписать и получить наличные",
				_issue.bind(amount, int(_book().state.contract_serial))
			],
			["Выбрать другую сумму", _rates]
		]
	)


func _issue(amount: int, serial: int) -> void:
	if (
		not _valid("desk")
		or _shop().game.panel != "mfo_offer"
		or _book().state.contract_serial != serial
	):
		return
	var credit=_book().credit
	if not credit.document().is_empty():
		_show("mfo_result","Борька отодвинул бланк","Паспорт в залоге. Забери его в «"+str(credit.document().name)+"».",[["К стойке",_menu]])
		return
	var id: String = _book().issue("mfo", "hero", "mfo", amount, _now(), {"site": Counter.SITE})
	if id.is_empty():
		_show(
			"mfo_result",
			"Деньги не выданы",
			"В кассе не хватает наличных на выбранную сумму.",
			[["К стойке", _menu]]
		)
		return
	_record("mfo_signed", id)
	_shop().game.sound.speak("mfo_signed")
	_account(id, "Получено %d ₽ наличными. Контакт Борьки сохранён в Чёртофоне." % amount)


func _record(event: String, id: String) -> void:
	var trade = _shop()
	trade.story.phone.advance(_now())
	if not clerk.is_empty():
		trade.story.population.observe(event, Counter.SITE, _now(), [clerk], {"contract": id})
	trade.game.sound.effect("terminal")
	trade.game._save()


func _account(id: String, notice := "") -> void:
	var c: Dictionary = _book().state.contracts[id]
	var due: int = _book().amount_due(id, _now())
	var rows := []
	var text := (
		"%sОсновная сумма %d ₽, проценты %d ₽. Остаток %d ₽. Срок — %s."
		% [
			(notice + "\n") if not notice.is_empty() else "",
			c.principal,
			c.interest,
			due,
			_shop().story._deadline(c.due)
		]
	)
	if due > 0:
		if due > 500:
			rows.append(["Внести 500 ₽", _pay.bind(id, 500, due)])
		rows.append(["Погасить %d ₽" % due, _pay.bind(id, due, due)])
		if not c.restructured and due >= 3000:
			rows.append(["Условия двух поручений", _service_offer.bind(id)])
		elif c.restructured:
			text += " Начисления остановлены."
			if "inventory" not in c.services:
				text += " Сверь опись трёх коробок на полке слева."
			if "delivery" not in c.services:
				if c.get("mfo_envelope", false):
					text += " Опусти конверт в бордовый ящик на фасаде, слева от входа."
				else:
					rows.append(["Забрать конверт для исходящей почты", _take.bind(id)])
	else:
		text += " Договор закрыт."
	rows.append(["К стойке", _menu])
	_show("mfo_account", "Договор №" + id.get_slice("-", 1), text, rows)


func _pay(id: String, amount: int, previous_due: int) -> void:
	if (
		not _valid("desk")
		or _shop().game.panel != "mfo_account"
		or _book().amount_due(id, _now()) != previous_due
	):
		return
	var value: int = _book().repay(id, "hero", amount, _now())
	if value > 0:
		_record("mfo_payment", id)
	_account(id, "Квитанция на %d ₽." % value if value > 0 else "На платёж не хватает денег.")


func _service_offer(id: String) -> void:
	_show(
		"mfo_service_offer",
		"Две услуги вместо денег",
		"После подписи проценты перестают расти. Сверь опись коробок и отнеси конверт в ящик исходящей почты снаружи. Только за обе услуги закрывается весь остаток.",
		[["Подписать соглашение", _agree.bind(id)], ["Вернуться к договору", _account.bind(id)]]
	)


func _agree(id: String) -> void:
	if (
		_valid("desk")
		and _shop().game.panel == "mfo_service_offer"
		and _book().promise_services(id, _now())
	):
		_record("mfo_services", id)
		_account(id, "Борис поставил дату и подложил копирку.")


func _take(id: String) -> void:
	var contract: Dictionary = _book().state.contracts[id]
	if (
		not _valid("desk")
		or not contract.restructured
		or contract.closed != ""
		or contract.get("mfo_envelope", false)
		or "delivery" in contract.services
	):
		return
	contract.mfo_envelope = true
	_record("mfo_envelope", id)
	_account(id, "Получен конверт с пометкой «Исходящие». Ящик висит на фасаде слева от входа.")


func _station(key: String, page := 0) -> void:
	var rows := []
	var service := "inventory" if key == "shelf" else "delivery"
	var available := []
	for c: Dictionary in _loans():
		if (
			c.restructured
			and not service in c.services
			and (service != "delivery" or c.get("mfo_envelope", false))
		):
			available.append(c.id)
	for i in range(page * 3, mini(page * 3 + 3, available.size())):
		var id: String = available[i]
		rows.append(
			[
				(
					("Сверить коробки" if service == "inventory" else "Опустить конверт")
					+ " · №"
					+ id.get_slice("-", 1)
				),
				_finish_service.bind(id, key, service)
			]
		)
	if page > 0:
		rows.append(["Назад", _station.bind(key, page - 1)])
	if (page + 1) * 3 < available.size():
		rows.append(["Далее", _station.bind(key, page + 1)])
	_show(
		"mfo_task",
		"Полка описи" if key == "shelf" else "Исходящая почта",
		(
			"В описи три короба: «Подшито», «Ещё нет» и «Уже было». На полке все три."
			if key == "shelf"
			else "Бордовый ящик с прорезью для конвертов. На нём след от переклеенной надписи «Входящие»."
		),
		rows
	)


func _finish_service(id: String, key: String, service: String) -> void:
	if not _valid(key) or _shop().game.panel != "mfo_task":
		return
	var c: Dictionary = _book().state.contracts[id]
	if service == "delivery" and not c.get("mfo_envelope", false):
		return
	if not _book().complete_service(id, service, _now()):
		return
	if service == "delivery":
		c.mfo_envelope = false
	_record("mfo_" + service, id)
	if c.closed == "services":
		_shop().game.sound.speak("mfo_services")
	var text := (
		"Пришло голосовое от Борьки. Обе отметки получены. Договор закрыт услугами, остаток 0 ₽."
		if c.closed == "services"
		else "В договоре одна отметка из двух."
	)
	_show("mfo_task_receipt", "Отметка получена", text, [])
