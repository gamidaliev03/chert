extends RefCounted

const Mayor := preload("res://sim/mayor.gd")
const CITIZENS := ["bereg.197", "bereg.198"]


static func panel(world) -> void:
	var office: Mayor = world.mayor
	var result: Dictionary = office.offer()
	var rows: Array = []
	var text := str(result.line)
	var title := "Мэр Куниса"
	if result.phase in ["open", "accepted"] and int(result.shortfall) > 0:
		text += "\nВ конторе не хватает %d ₽ на зарплату. Можно дождаться выручки от продаж или доплатить самому. За такой рейс гонорара не будет." % int(result.shortfall)
		if office.ledger.balance("hero") >= int(result.shortfall):
			rows.append(["Внести свои %d ₽ на зарплаты" % int(result.shortfall), _contribute.bind(world)])
	match result.phase:
		"waiting":
			text += "\nЗнакомства на проходных · %d/%d." % [result.visited.size(), Mayor.BREWERIES.size()]
			if result.invitation:
				text += " В приёмной видели твои проводы. Принеси отметки всех пяти проходных."
			elif float(result.needed_seconds) > 0.0:
				text += " Мэр примет тебя после финала «За мой счёт» или через %.1f ч активной игры." % (float(result.needed_seconds) / 3600.0)
		"open":
			text += "\nНа счёте конторы %d ₽. После принятия %d ₽ отложат на зарплаты бригадам." % [
				int(result.treasury), office.payroll_total(),
			]
			if int(result.shortfall) == 0:
				rows.append(["Принять сделку", world._mayor_action.bind("accept")])
		"accepted":
			text += "\nПодписано накладных %d/%d. В фонде зарплаты %d ₽." % [result.filed.size(), office.contract_sites().size(), int(result.fund)]
			if result.filed.size() == office.contract_sites().size() and int(result.shortfall) == 0:
				var available := int(result.treasury) - maxi(0, office.payroll_total() - int(result.fund))
				if available >= Mayor.HONEST_FEE:
					rows.append(["Выполнить обещание и выдать зарплату", world._mayor_action.bind("honor")])
				else:
					rows.append(["Выдать зарплату без гонорара", world._mayor_action.bind("waive")])
				if result.local_ready:
					rows.append(["Сдать бумаги, забрать зарплаты и объявить банкротство", world._mayor_action.bind("betray")])
			if not result.local_ready:
				text += "\nДля выступления на собрании нужны два разных местных поступка, история в трёх кругах и личный отказ в услуге."
		"honored":
			if office.state.payroll.get("status") == "paid":
				text += "\nРабочие получили %d ₽ из фонда. Твой гонорар — %d ₽." % [office.payroll_total(), int(office.state.payroll.get("fee", Mayor.HONEST_FEE))]
		"betrayed":
			title = "Кабинет мэра · Артём Зуев"
			var debt := office.ledger.liability(int(world.friday.absolute_minute))
			text += "\nЛичные долги %d ₽. На улице тебя узнают рабочие и жители поселений, где ты потерял доверие." % debt
			if world.mayor_street.on_shift():
				text += "\nОхрана на смене ещё %d игровых минут." % (int(world.mayor_street.record.until)-int(world.friday.absolute_minute))
			else:
				rows.append(["Нанять охранника на восемь часов · 1 600 ₽",_hire.bind(world)])
			if not office.state.announcement.is_empty():
				text += "\nТы объявил собранию, что денег на зарплаты нет. Бригады требуют %d ₽ по своим накладным." % int(office.state.announcement.unpaid)
				text += "\n%s: «Теперь пиво возят мимо старой конторы. У кого на этой неделе забирать наш заказ?»" % _name(world, CITIZENS[0])
	rows.append(["Выйти из мэрии", world.game._close])
	world.game._open("mayor", "МЭРИЯ КУНИСА", title, text, rows)


static func _contribute(world) -> void:
	if world.mayor.contribute_wages():
		world.game._save()
		world.game.hud.message("Разницу внесли в кассу при свидетелях.")
	panel(world)


static func _hire(world) -> void:
	var ok: bool = world.mayor_street.hire()
	world.game._close()
	world.game.hud.message("Охранник встречает у проходной мэрии. Держись рядом." if ok else "Смена недоступна или не хватает денег.")
	world.game._save()

static func action(world, choice: String) -> void:
	var office: Mayor = world.mayor
	var changed := office.accept_deal() if choice == "accept" else office.resolve(choice)
	if changed:
		if choice != "accept":
			_remember_outcome(world, choice)
		world.game.hud.message({"accept": "Мэр выдал договоры. На каждой проходной ждёт своя накладная.",
			"honor": "Бригады получили зарплату. Гонорар выплачен.",
			"waive": "Зарплаты выданы. Ты отказался от гонорара.",
			"betray": "Ты объявил о банкротстве на собрании. Ключи от мэрии теперь у тебя."}[choice])
		world.game._save()
	else:
		world.game.hud.message("Подписи, доверие или деньги конторы пока не позволяют закрыть сделку.")
	panel(world)


static func brewery(world, point: String, buy := false) -> void:
	var id := str(Mayor.FACTORY_GATES.get(point, ""))
	if id.is_empty():
		return
	var office: Mayor = world.mayor
	var minute := int(world.friday.absolute_minute)
	var report := office.brewery_report(id)
	var worker := str(report.worker)
	var people = world.friday.population
	if office.visit_brewery(id):
		people.observe("kunis_worker_met", point, minute, [worker], {"brewery": id})
	var signed := office.verify_brewery(id)
	if signed:
		report = office.brewery_report(id)
		people.observe("kunis_invoice_signed", point, minute, [worker], report.note)
	if buy:
		if office.buy_regulated(id, "beer"):
			world.friday.hygiene.apply("drink")
			world.game.hud.message("Рабочий провёл покупку по кассе.")
		else:
			world.game.hud.message("Касса не приняла оплату.")
		report = office.brewery_report(id)
	var text := "%s следит за отгрузкой. %s, в наличии %d ед." % [_name(world, worker), str(report.goods), int(report.stock)]
	if not report.note.is_empty():
		var note: Dictionary = report.note
		text += "\n«Накладная %s подписана. По ней %d ед. пива, за смену полагается %d ₽»." % [
			str(note.number), int(note.beer), int(note.wage),
		]
	match str(report.pay):
		"paid":
			text += "\n«Расчёт получили полностью. У этой партии своя ведомость»."
		"stolen":
			var claim: String=office.state.payroll.get("workers",{}).get(worker,{}).get("contract","")
			var balance := office.ledger.amount_due(claim,minute) if not claim.is_empty() else int(report.wage)
			text += "\n«Что за банкротство? Я подписывал бумаги, в фонде были деньги. Где наши %d ₽?»" % balance if balance>0 else "\n«Зарплату вернул. А как у тебя случилось банкротство — не забуду»."
	var rows: Array = []
	if office.state.get("stock_owner","") == "hero" and office.state.owner_crates.is_empty() and int(report.stock)>=6:
		rows.append(["Забрать ящик со своего склада · 6 бутылок",_claim_crate.bind(world,id)])
	if int(report.stock) > 0:
		rows.append(["Попробовать по кассе · %d ₽" % int(Mayor.STOCK.beer.price), brewery.bind(world, point, true)])
	rows.append(["Отойти от ворот", world.game._close])
	world.game._open("brewery", "ПУЗЫРЧАТЫЙ КОНЬ", str(Mayor.BREWERIES[id].name), text, rows)
	world.game._save()


static func _claim_crate(world, factory: String) -> void:
	var ok: bool = world.mayor.claim_stock(factory)
	world.game._close()
	world.game._update_props()
	world.game.hud.message("Ящик в руках. В приёмке ТРЦ за него дают 540 ₽." if ok else "Кладовщик не выдал ящик.")
	world.game._save()

static func _remember_outcome(world, choice: String) -> void:
	var office: Mayor = world.mayor
	var minute := int(world.friday.absolute_minute)
	var people = world.friday.population
	var kind := "kunis_salary_paid" if choice in ["honor", "waive"] else "kunis_salary_missing"
	for worker: String in office.state.payroll.workers:
		var statement: Dictionary = office.state.payroll.workers[worker]
		people.observe(kind, str(statement.brewery), minute, [worker], statement)
	if choice == "betray":
		people.observe("kunis_bankruptcy_announced", "mayor_office", minute, CITIZENS,
			{"claim": "bankruptcy", "speaker": "hero", "reported_payroll": 0})


static func _name(world, id: String) -> String:
	return str(world.friday.population.people.get(id, {}).get("name", "Дежурный у проходной"))
