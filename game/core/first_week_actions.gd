extends RefCounted

const FirstWeek = preload("res://sim/first_week.gd")
const Shop := preload("res://core/first_week_shop.gd")

var director
var game
var feedback := ""
var shop: Shop

func _init(story_director, running_game) -> void:
	director = story_director
	game = running_game


func set_shop(world) -> void:
	shop = Shop.new(world)

func panel(point: String) -> bool:
	var week: FirstWeek = director.week
	if week == null or week.campaign.progress.intro != "passed":
		return false
	var rows: Array = []
	var heading: String
	var body: String
	match point:
		"taxi_stand":
			heading = "Диспетчерская"
			body = "Костя сверяет путёвку. За короткий рейс обещают 700 ₽."
			_people(rows, point, ["driver_kostya", "sanya"])
			if director.has_method("start_taxi_shift"):
				rows.append(["Взять короткий рейс  ·  700 ₽", _start_activity.bind("start_taxi_shift")])
			if week.state.vehicle.is_empty():
				if week.state.met.has("driver_kostya") and not week.state.keys_revoked:
					rows.append(["Попросить Костю дать ключи", _run.bind(point, "take_car", "borrow")])
				rows.append(["Взять машину напрокат  ·  500 ₽", _run.bind(point, "take_car", "lease")])
		"food_court":
			heading = "Стол у лестницы"
			body = "Рита ищет, кто отнесёт обед сторожу. Лёха держит сумку под столом."
			_people(rows, point, ["rita", "lekha", "sanya"])
			rows.append(["Съесть горячий обед  ·  220 ₽", _run.bind(point, "buy_lunch", "")])
			if week.campaign.ledger.balance("hero") < 220:
				rows.append(["Попросить тарелку с раздачи", _run.bind(point, "free_lunch", "")])
			if week.state.met.has_all(FirstWeek.GROUP) and week.state.items.magnet.holder == "hero":
				body = "Лёха узнаёт облупившуюся звезду. «Это с ярмарки. Ты где её откопал?»"
				if not week.state.favor_done and director.has_method("start_company_favor"):
					rows.append(["Пойти на разгрузку с компанией", _start_activity.bind("start_company_favor")])
			if week.state.favor_done and not week.state.promised_shares.has("favor"):
				rows.append(["Разделить 1 200 ₽ поровну", _run.bind(point, "company_share", "fair")])
				rows.append(["Оставить себе долю Риты", _run.bind(point, "company_share", "keep_rita_share")])
			_bag_choices(rows)
			if week.state.promised_shares.get("favor") == "fair" and _rita_debt().is_empty():
				rows.append(["Занять у Риты 500 ₽", _borrow_from_rita])
			if director.has_method("crew_offer") and director.crew_offer():
				rows.append(["Позвать Лёху в мастерские", director.invite_crew_partner])
			if week.can_use_groceries():
				rows.append(["Отдать продукты Рите", _run.bind(point, "give_groceries", "rita")])
		"fairground":
			var seller_present: bool = director.get("conflict") != null and director.conflict.props_on_sale()
			var denied: String = director.conflict.prop_refusal() if seller_present else ""
			if seller_present and denied.is_empty():
				if int(director.conflict.state.get("charges", 0)) == 0:
					rows.append(["Сценический травмат «Гастролёр» · 3 хлопка · 240 ₽", director.conflict.buy_prop.bind("stage_popper")])
				if not director.conflict.state.get("bar", false):
					rows.append(["Театральная арматура · 160 ₽", director.conflict.buy_prop.bind("stage_bar")])
			heading = "Павильон старого аттракциона"
			body = "У батареи лежит списанный реквизит. Из-под брезента видна облупившаяся звезда."
			if week.state.items.magnet.holder == "fairground":
				rows.append(["Поднять тяжёлый магнит", _run.bind(point, "take_magnet", "")])
			else:
				body = "Брезент сложен. Реквизит с ярмарочной звездой уже у тебя."
			if seller_present:
				body += "\n"+("Продавец сценического реквизита ждёт у зелёной вывески." if denied.is_empty() else denied)
		"store":
			heading = "Прилавок"
			body = "За одежду и закрытые упаковки на соседней улице платят по отдельности."
			if week.groceries_at_checkout():
				body = "Запечатанный пакет лежит в твоей сумке. Касса у жёлтой разметки."
				if shop.inside(game.player.global_position):
					rows.append(["Оплатить продукты · %d ₽" % FirstWeek.ITEMS.groceries.buy, _groceries.bind("buy_goods")])
					rows.append(["Вернуть пакет на полку", _groceries.bind("put_back_groceries")])
			elif week.state.items.bag.holder != "hero" or not week.has_transport():
				body = "Лёха договаривался о партии. Сначала подготовь сумку и машину."
			else:
				for id in FirstWeek.ITEMS:
					var item: Dictionary = FirstWeek.ITEMS[id]
					if id == "groceries" and week.can_take_groceries():
						if shop.staffed() and shop.inside(game.player.global_position):
							rows.append(["Положить пакет продуктов в сумку", _groceries.bind("take_groceries")])
						elif not shop.staffed():
							body += "\nПродавец приносит пакеты с 08:00 до 20:00."
					elif id != "groceries" and item.has("buy") and week.state.items[id].holder == "store":
						rows.append(["%s  ·  %d ₽" % [item.name, int(item.buy)], _run.bind(point, "buy_goods", id)])
			if week.state.has("groceries_seen"):
				body += "\nПродавец помнит, как ты ушёл с пакетом без чека."
		"clothing", "groceries":
			heading = "Оценщик одежды" if point == "clothing" else "Приёмка упаковок"
			body = "В окне сверяют вещи и сдвигают квитанцию под стекло."
			for id in FirstWeek.ITEMS:
				var item: Dictionary = FirstWeek.ITEMS[id]
				if item.get("window") == point and week.state.items[id].holder == "hero" and (id != "groceries" or week.can_use_groceries()):
					rows.append(["%s  ·  +%d ₽" % [item.name, int(item.sell)], _run.bind(point, "sell_goods", id)])
			if point == "groceries" and week.can_use_groceries():
				rows.append(["Открыть продукты и перекусить", _run.bind(point, "eat_groceries", "")])
		"pawnshop":
			heading = "Расчёт у ломбарда"
			body = "В одном окне принимают одежду, в другом — целые упаковки. На крыльце ждёт компания."
			if director.has_method("pawn_earrings_available") and director.pawn_earrings_available():
				rows.append(["Показать шкатулку или квитанцию", director.pawn_earrings])
			if int(week.state.earnings) >= 1400 and not week.state.promised_shares.has("trip"):
				rows.append(["Отдать условленные доли  ·  400 ₽", _run.bind(point, "company_settlement", "fair")])
				rows.append(["Оставить себе 200 ₽ Риты", _run.bind(point, "company_settlement", "keep_rita_share")])
			if week.state.favor_done and week.state.incident == "" and week.state.promised_shares.has("trip"):
				rows.append(["Ответить хозяину пропавшего груза", _run.bind(point, "absent_cargo", "")])
		"precinct":
			heading = "Дежурный Юрий Лаврин"
			body = "Дежурный открывает журнал и придвигает стул."
			if week.state.incident != "" and week.state.statements.is_empty():
				body = "«Кто ещё был с тобой? Если можешь, назови по именам»."
				rows.append(["Назвать всех знакомых участников", _statement.bind("name_everyone")])
				rows.append(["Рассказать только, что делал сам", _statement.bind("own_role")])
				rows.append(["Промолчать", _statement.bind("silent")])
			elif not week.state.statements.is_empty():
				body = "«Объяснение записали. По другим участникам будем разговаривать отдельно»."
		"apartment_creditors":
			var meeting := week.creditor_plan(int(week.campaign.state.get("minute", 0)))
			if meeting.is_empty():
				return false
			heading = "Под козырьком"
			body = "«Ты за четвергом пришёл? А я ещё за прошлой средой»."
			_meeting_choices(rows, meeting)
		_:
			return false
	if not feedback.is_empty():
		body += "\n" + feedback
	feedback = ""
	rows.append(["Уйти", game._close])
	game._open("week_" + point, "ПЕРВАЯ НЕДЕЛЯ", heading, body, rows)
	return true

func taxi_finished(receipt: String) -> bool:
	return _complete_trip("taxi_stand", "taxi_shift", receipt)

func favor_finished(receipt: String) -> bool:
	return _complete_trip("food_court", "company_favor", receipt)


func _complete_trip(point: String, verb: String, receipt: String) -> bool:
	if not director.week.act(point, verb, receipt):
		return false
	game._save()
	return true

func forwarded_summons(person: String, repeat_detail: bool) -> bool:
	if not director.week.summon(person, repeat_detail):
		return false
	game._save()
	return true

func _people(rows: Array, point: String, people: Array) -> void:
	for person in people:
		if not director.week.state.met.has(person):
			rows.append(["Представиться  ·  %s" % FirstWeek.NAMES[person], _run.bind(point, "meet", person)])

func _bag_choices(rows: Array) -> void:
	var week: FirstWeek = director.week
	if week.state.items.bag.holder == "hero":
		rows.append(["Вернуть сумку Лёхе", _run.bind("food_court", "bag_return", "")])
	elif week.state.promised_shares.has("favor") and not week.state.bag_revoked:
		if int(week.state.trust.get("rita", 0)) < 0:
			rows.append(["Оставить залог за сумку  ·  500 ₽", _run.bind("food_court", "bag_request", "deposit")])
			rows.append(["Предложить Лёхе ехать вместе", _run.bind("food_court", "bag_request", "company")])
		else:
			rows.append(["Попросить сумку до вечера", _run.bind("food_court", "bag_request", "")])

func _meeting_choices(rows: Array, meeting: Dictionary) -> void:
	var week: FirstWeek = director.week
	var minute := int(week.campaign.state.get("minute", 0))
	for id in [meeting.first, meeting.second]:
		if id == meeting.second and minute < int(meeting.second_arrival):
			continue
		var amount: int = week.campaign.ledger.amount_due(id, minute)
		if amount > 0:
			var contract: Dictionary = week.campaign.ledger.state.contracts[id]
			var lender: String = week.population.people.get(contract.lender, {}).get("name", contract.lender)
			var payment := mini(amount, 500)
			rows.append(["%s  ·  внести %d ₽" % [lender, payment], _pay_creditor.bind(id, payment)])
	rows.append(["Договориться без оплаты сейчас", _resolve.bind("talked", "")])
	if minute >= int(meeting.second_arrival):
		var first: String = week.population.people.get(meeting.first_lender, {}).get("name", meeting.first_lender)
		var second: String = week.population.people.get(meeting.second_lender, {}).get("name", meeting.second_lender)
		rows.append(["Успокоить спорящих и поддержать %s" % first, _resolve.bind("separated", meeting.first_lender)])
		rows.append(["Успокоить спорящих и поддержать %s" % second, _resolve.bind("separated", meeting.second_lender)])
	rows.append(["Уйти с крыльца", _resolve.bind("left", "")])

func _run(point: String, verb: String, detail: String) -> bool:
	var week: FirstWeek = director.week
	if week.act(point, verb, detail):
		feedback = week.last_line
		if verb == "take_car" and director.has_method("place_work_car"):
			director.place_work_car()
			feedback = "Костя отдал ключ. Машина стоит у дороги, рядом со стоянкой."
		if feedback.is_empty():
			feedback = "Готово."
		game._save()
		panel(point)
		return true
	feedback = "Пока договориться не вышло."
	panel(point)
	return false


func _groceries(verb: String) -> void:
	var week: FirstWeek = director.week
	if not shop.inside(game.player.global_position):
		return
	if week.act("store", verb, "groceries"):
		var line: String = week.last_line
		if verb == "buy_goods":
			line = "Продавец принял %d ₽ и выдал чек." % FirstWeek.ITEMS.groceries.buy
		elif verb == "put_back_groceries":
			line = "Пакет остался на прилавке."
		game._close()
		game.hud.message(line)
		game._save()
	else:
		feedback = "Не хватает денег или сумка уже у Лёхи."
		panel("store")


func _rita_debt() -> Dictionary:
	for contract: Dictionary in director.week.campaign.ledger.state.contracts.values():
		if contract.lender == "rita" and contract.borrower == "hero" and contract.closed == "":
			return contract
	return {}


func _borrow_from_rita() -> void:
	if director.hygiene.refuses_credit():
		feedback = "Рита отстранилась. «Поговорим после душа»."
	elif _rita_debt().is_empty():
		var ledger = director.week.campaign.ledger
		var now := int(director.absolute_minute)
		var id: String = ledger.issue("rita", "hero", "neighbor", 500, now, {"site": "food_court"})
		if not id.is_empty():
			director.phone.advance(now)
			director.population.observe("neighbor_lent", "food_court", now, ["rita"], {"contract": id})
			feedback = "Рита дала 500 ₽ и сохранила твой номер. Срок записан в Чёртофоне."
			game._save()
		else:
			feedback = "Рита пересчитала деньги. «Пятьсот сейчас не наберу»."
	panel("food_court")

func _statement(mode: String) -> void:
	if director.week.police_statement(mode):
		game._save()
	panel("precinct")

func _pay_creditor(id: String, amount: int) -> void:
	if director.week.pay_creditor(id, amount):
		game._save()
	panel("apartment_creditors")

func _resolve(outcome: String, person: String) -> void:
	if director.week.resolve_meeting(outcome, person):
		game._save()
	game._close()

func _start_activity(method: String) -> void:
	game._close()
	director.call(method)
