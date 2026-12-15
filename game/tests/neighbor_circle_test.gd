extends SceneTree

const Campaign := preload("res://sim/campaign.gd")
const Population := preload("res://sim/population.gd")
const Circle := preload("res://sim/neighbor_circle.gd")
var failures := 0


func _initialize() -> void:
	_hearsay()
	_envelope("delivered")
	_envelope("short")
	_envelope("kept")
	_envelope("expired")
	_envelope("returned")
	_loan(false)
	_loan(true)
	_receipt()
	if failures == 0:
		print("Соседи · источники слухов, 4 исхода, сверка кошельков, возврат, случай недоступного получателя и просрочка после загрузки.")
	quit(int(failures > 0))


func _make(data := {}) -> Circle:
	var people := Population.new(data)
	var run := Campaign.new(data)
	run.progress.intro = "passed"
	return Circle.new(people, run)


func _load(circle: Circle) -> Circle:
	return _make(JSON.parse_string(JSON.stringify(circle.shared)))


func _check(condition: bool, what: String) -> void:
	if not condition:
		push_error(what)
		failures += 1


func _hearsay() -> void:
	var circle := _make()
	var people := circle.people
	var a := "brod.026"
	var b := "brod.079"
	var c := "brod.142"
	var d := "brod.041"
	var fact := people.observe("party_trick", "food_court", 580, [a],
		{"line":"Артём расплатился обещанием.", "person":a, "chapter":3})
	_check(circle.fact(a, 579).is_empty(), "Будущее событие попало в реплику")
	_check(not people.share(a, c, 580, fact), "Посторонний услышал слух на расстоянии")
	_check(circle.exchange(a, b, "brod", 600), "Не учтена встреча на улице")
	_check(circle.fact(b, 601).source == a and not circle.fact(b, 601).direct, "Утерян источник")
	_check(not circle.exchange(a, b, "brod", 602), "Повторный разговор размножил память")
	_check(circle.fact(c, 602).is_empty(), "О событии знает весь город")
	people.observe("party_favor", "club", 605, [a], {"line":"Артём оплатил билеты."})
	_check(not people.share(a, b, 606), "Не выдержан перерыв между разговорами")
	_check(circle.exchange(b, c, "brod", 710), "Не передано повторное свидетельство")
	circle = _load(circle)
	_check(is_equal_approx(float(circle.fact(c, 715).confidence), .49), "Утеряна степень доверия к слуху")
	_check(circle.fact(c, 580 + 4320).is_empty(), "Слух протух, но его ещё цитируют")
	circle.people.record_meeting(c, d, "brod", 581 + 4320)
	_check(not circle.people.share(c, d, 581 + 4320, fact), "Срок слуха продлился при пересказе")
	_check(circle.people.state.region_events.size() == 2, "Пересказ превратился в отдельный поступок")


func _receipt() -> void:
	var circle := _make()
	var id := "brod.026"
	circle.introduce(id, "brod", 480)
	var bill := circle.bill(id, 480)
	var initial := circle.trust(id)
	_check(int(bill.tea) + int(bill.bread) + int(bill.change) == 500, "Сумма чека не сошлась")
	_check(circle.help(id, false, "brod", 480, "change", int(bill.change) + 20), "Не записан неверный ответ")
	circle = _load(circle)
	_check(circle.bill(id, 500) == bill and not circle.help(id, false, "brod", 500, "change", bill.change),
		"Загрузка разрешила пересчитать чек второй раз")
	_check(circle.trust(id) == initial and circle.fact(id, 501).event.kind == "street_miscalculation",
		"За неверный ответ дали доверие")
	var tomorrow := circle.bill(id, 1920)
	_check(circle.help(id, false, "brod", 1920, "change", tomorrow.change) and circle.trust(id) == initial + 3,
		"Правильная помощь на следующий день не изменила доверие")


func _envelope(choice: String) -> void:
	var circle := _make()
	var offer := {}
	var owner := ""
	var now := 2010
	for id: String in circle.people.records.brod.residents:
		if not id.begins_with("brod."):
			continue
		circle.introduce(id, "brod", now)
		_check(circle.offer(id, now).is_empty(), "Незнакомцу доверили конверт")
		_check(circle.help(id, false, "brod", now), "Первая помощь недоступна")
		_check(not circle.help(id, true, "brod", now), "За одну помощь начислено доверие дважды")
		offer = circle.offer(id, now)
		if not offer.is_empty():
			owner = id
			break
	if offer.is_empty():
		_check(false, "Ни у кого не оказалось дела для Артёма")
		return
	var contact := str(offer.recipient)
	var amount := int(offer.amount)
	var hero := circle.campaign.ledger.balance("hero")
	var sender := circle.campaign.ledger.balance(owner)
	var receiver := int(circle.people.people[contact].wallet)
	_check(circle.people.people[owner].home_id != offer.home, "Приглашение за соседнюю дверь той же квартиры")
	_check(circle.people.at(offer.due - 5, contact).activity == "home", "Нет реального окна для доставки")
	if choice == "returned":
		var cases: Dictionary = circle.shared.get_or_add("incidents", {}).get_or_add("casualties", {})
		cases[contact] = {"status":"unconscious"}
		_check(not circle.accept(owner, contact, now), "Выдали конверт для получателя без сознания")
		cases[contact].status = "recovered"
	_check(not circle.accept(owner, owner, now), "Подмена получателя")
	_check(circle.accept(owner, contact, now), "Не принят конверт")
	_check(not circle.accept(owner, contact, now), "Двойной аванс")
	_check(circle.campaign.ledger.balance("hero") == hero + amount + int(offer.fee), "Не сошёлся размер аванса")
	circle = _load(circle)
	var arrival := int(offer.due) - 5
	_check(not circle.deliver(owner, "delivered", arrival), "Принял чужой житель")
	if choice == "returned":
		_check(not circle.refund(contact, arrival), "Подмена обычной доставки возвратом по телефону")
		var closed := _load(circle)
		_check(closed.deliver(contact, "short", arrival), "Не удалось отдать часть денег")
		var part := closed.quote(offer, "short")
		closed.shared.incidents.casualties[contact].status = "deceased"
		_check(closed.refund(contact, arrival) and closed.repair_for(contact).is_empty(),
			"Нельзя закрыть остаток после смерти получателя")
		_check(closed.campaign.ledger.balance(owner) == sender - part - int(offer.fee),
			"Отправителю вернули чужую часть")
		circle.shared.incidents.casualties[contact].status = "deceased"
		_check(not circle.deliver(contact, "delivered", arrival), "Умерший принял деньги")
		_check(circle.refund(contact, arrival) and not circle.refund(contact, arrival), "Возврат принят несколько раз")
		circle = _load(circle)
		_check(circle.state.active.is_empty() and circle.campaign.ledger.balance("hero") == hero
			and circle.campaign.ledger.balance(owner) == sender, "После возврата не сошлись остатки")
		return
	if choice == "expired":
		_check(not circle.check_clock(int(offer.due)), "Потеряна последняя минута")
		_check(circle.check_clock(int(offer.due) + 1), "Пропущен крайний срок")
		_check(not circle.check_clock(int(offer.due) + 2), "Штраф начислен дважды")
		arrival = int(offer.due) + 2
	else:
		if choice == "delivered":
			var stored := int(circle.shared.cash)
			var card := int(circle.shared.card)
			circle.shared.cash = 0
			circle.shared.card = 0
			_check(not circle.deliver(contact, choice, arrival) and not circle.state.active.is_empty(), "Доставка без денег")
			circle.shared.cash = stored
			circle.shared.card = card
		_check(circle.deliver(contact, choice, arrival), "Не закрыт конверт с исходом " + choice)
	_check(not circle.deliver(contact, choice, arrival), "Одна и та же доставка засчитана дважды")
	circle = _load(circle)
	_check(circle.state.history[owner].outcome == choice, "Не сохранился исход " + choice)
	_check(circle.offer(owner, arrival).is_empty(), "Повторное получение того же конверта")
	_check(not circle.campaign.reputation.won(), "Один двор завершил всю кампанию")
	if choice == "delivered":
		_check(circle.trust(owner) >= 12, "Помощь не влияет на ночлег")
		_check(circle.campaign.reputation.data.reports.is_empty(), "Честный поступок посчитали обманом")
		_check(circle.repair_for(contact).is_empty(), "После полной оплаты требуют ещё")
	else:
		_check(circle.angry(owner) and circle.angry(contact), "При обмане потеряна память двух участников")
		_check(circle.campaign.reputation.data.reports.size() == 1, "Один обман размножил свидетельства")
		_check(circle.repair(contact, arrival + 1), "Нельзя возместить ущерб")
		_check(not circle.repair(contact, arrival + 2), "Повторная компенсация")
		_check(circle.fact(owner, arrival + 2).event.kind == "neighbor_repaired", "Не учтён поздний расчёт")
		_check(circle.campaign.progress.distrust.has(owner), "Расчёт стёр историю")
	var ledger := circle.campaign.ledger
	_check(ledger.balance("hero") == hero + int(offer.fee), "Итог у героя")
	_check(ledger.balance(owner) == sender - amount - int(offer.fee), "Итог у заказчика")
	_check(ledger.balance(contact) == receiver + amount, "Итог у адресата")


func _loan(late: bool) -> void:
	var circle := _make()
	var contract := ""
	var lender := ""
	var now := 1380
	for id: String in circle.people.records.yar.residents:
		circle.introduce(id, "yar", now)
		circle.help(id, false, "yar", now)
		contract = circle.issue(id, 500, "yar", now)
		if not contract.is_empty():
			lender = id
			break
	if contract.is_empty():
		_check(false, "Нет доступного займа")
		return
	var debt: Dictionary = circle.shared.contracts[contract]
	_check(debt.meeting == circle.people.people[lender].home_id, "Кредитор не оставил адрес")
	_check(circle.issue(lender, 500, "yar", now).is_empty(), "Займ продублирован")
	_check(int(debt.due) == now + 2880, "Срок не совпадает с обещанием")
	circle = _load(circle)
	var time := int(debt.due) + 1 if late else now + 5
	if late:
		_check(circle.check_clock(time), "Просрочка потерялась")
		_check(not circle.check_clock(time), "За одну просрочку наказали дважды")
	_check(circle.campaign.ledger.repay(contract, "hero", 500, time) == 500, "Нельзя вернуть долг напрямую")
	_check(circle.check_clock(time), "Не отследили платёж через другую систему")
	_check(not circle.check_clock(time), "Двойное закрытие долга")
	_check((circle.trust(lender) < 3) == late, "Досрочное и позднее погашение не различаются")
