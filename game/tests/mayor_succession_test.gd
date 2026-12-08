extends SceneTree

const Mayor := preload("res://sim/mayor.gd")
const Population := preload("res://sim/population.gd")
const Runtime := preload("res://core/kunis_succession.gd")

class TestHud:
	var notice: String
	func message(text: String) -> void:
		notice = text

class TestGame:
	var hud := TestHud.new()
	var panel: String
	var title: String
	var body: String
	var rows: Array
	var saves := 0
	func _open(id: String, _kicker: String, heading: String, text: String, actions: Array) -> void:
		panel = id
		title = heading
		body = text
		rows = actions
	func _close() -> void:
		panel = ""
	func _save() -> void:
		saves += 1

class TestGuard:
	func on_shift() -> bool:
		return false

class TestWorld:
	var mayor_street := TestGuard.new()
	var mayor: Mayor
	var friday: Dictionary
	var game := TestGame.new()
	func _init(shared: Dictionary) -> void:
		mayor = Mayor.new(shared)
		friday = {"population": Population.new(shared), "absolute_minute": int(shared.get("minute", 0))}
	func _mayor_action(choice: String) -> void:
		Runtime.action(self, choice)

var failures := 0


func _initialize() -> void:
	_trade_stock()
	_city_hall()
	_legacy_migration()
	if failures == 0:
		print("Кунис: пять бригад, 50 часов, пять накладных, раздельный запас, зарплаты, объявление, сохранение и 19/20.")
	quit(failures)


func _trade_stock() -> void:
	var office := Mayor.new({})
	var east := int(office.brewery_report("pier_brewery").stock)
	var west := int(office.brewery_report("old_brewery").stock)
	for bottle in west:
		_check(office.buy_regulated("old_brewery", "beer"), "Запад отпускает только свой остаток")
	var funds := office.ledger.balance("hero")
	_check(not office.buy_regulated("old_brewery", "beer") and office.ledger.balance("hero") == funds, "Пустой склад не принимает деньги")
	_check(int(office.brewery_report("pier_brewery").stock) == east, "Продажи на западе не списали восток")
	office.register_outlet("tower", ["beer"])
	_check(office.buy_regulated("tower", "beer") and int(office.brewery_report("pier_brewery").stock) == east - 1, "Точка города получает пиво со второго склада")
	_check(office.state.purchases.back().brewery == "pier_brewery", "В покупке назван источник пива")
	office = Mayor.new(_copy(office.shared))
	_check(int(office.brewery_report("old_brewery").stock) == 0, "После загрузки пустой склад остался пустым")


func _city_hall() -> void:
	var world := TestWorld.new({"minute": 2000})
	var office := world.mayor
	var funds := office.ledger.balance("hero")
	var treasury := office.ledger.balance(Mayor.DISTRIBUTOR)
	Runtime.brewery(world, "brewery_west")
	_check(world.game.panel == "brewery" and "Западная" in world.game.title, "Ворота открыли панель западной бригады")
	office.advance(Mayor.ACTIVE_SECONDS - 1)
	office.advance(320.0, false)
	Runtime.panel(world)
	_check(not _has_choice(world, "Принять сделку"), "Одна встреча и неполное активное время не дают поручение")
	Runtime.brewery(world, "brewery_east")
	for gate in ["brewery_brod", "brewery_plyos", "brewery_yar"]:
		Runtime.brewery(world, gate)
	Runtime.panel(world)
	_check(not _has_choice(world, "Принять сделку"), "Двое знакомых не заменяют 50 часов")
	office.advance(1.0)
	Runtime.panel(world)
	_check(_choose(world, "Принять сделку"), "Кнопка поручения появилась на ровно 50 активных часах")
	_check(office.ledger.balance(Mayor.PAYROLL_ACCOUNT) == office.payroll_total() and office.ledger.balance(Mayor.DISTRIBUTOR) == treasury - office.payroll_total(), "Фонд переведён со счёта конторы")
	_check(not office.accept_deal() and office.ledger.balance(Mayor.PAYROLL_ACCOUNT) == office.payroll_total(), "Повторное принятие не удваивает фонд")
	Runtime.brewery(world, "brewery_west")
	Runtime.panel(world)
	_check(not _has_choice(world, "Выполнить обещание") and not office.resolve("honor"), "С одной накладной нельзя получить расчёт")
	Runtime.brewery(world, "brewery_east")
	for gate in ["brewery_brod", "brewery_plyos", "brewery_yar"]:
		Runtime.brewery(world, gate)
	var west := office.brewery_report("old_brewery")
	var east := office.brewery_report("pier_brewery")
	_check(west.note.number != east.note.number and west.note.beer != east.note.beer and west.note.worker != east.note.worker, "Две накладные имеют отдельные номера, работников и количество")
	Runtime.panel(world)
	_check(not _has_choice(world, "Сдать бумаги") and not office.resolve("betray"), "Без местной истории собрания по подставе нет")
	_check(_choose(world, "Выполнить обещание"), "Срабатывает честный расчёт из окна мэрии")
	_check(office.ledger.balance(west.worker) == 4400 and office.ledger.balance(east.worker) == 3600, "Рабочим выплатили индивидуальные суммы")
	_check(office.ledger.balance("hero") == funds + 12000 and office.ledger.balance(Mayor.PAYROLL_ACCOUNT) == 0, "Сохранён прежний гонорар, фонд погашен")
	_check(not office.resolve("honor") and office.state.payroll_history.size() == 1, "Прямой повтор расчёта отклоняется")
	world.game.rows.clear()
	world = TestWorld.new(_copy(office.shared))
	office = world.mayor
	office.shared.minute = 4879
	_check(not office.accept_deal(), "Честный исход ждёт полные двое суток")
	office.shared.minute = 4880
	world.friday.absolute_minute = 4880
	Runtime.panel(world)
	_check(_choose(world, "Принять сделку"), "Старое окно повторной сделки сохранено")
	Runtime.brewery(world, "brewery_west")
	Runtime.brewery(world, "brewery_east")
	for gate in ["brewery_brod", "brewery_plyos", "brewery_yar"]:
		Runtime.brewery(world, gate)
	_local_evidence(office)
	for town: String in office.reputation.locations:
		if town != Mayor.SETTLEMENT:
			office.reputation.data.qualified[town] = {}
	Runtime.panel(world)
	_check(_choose(world, "Сдать бумаги"), "Кнопка сознательной подставы доступна после местных условий")
	_check(office.ledger.balance("hero") == funds + 12000 + office.payroll_total() and office.ledger.balance(Mayor.PAYROLL_ACCOUNT) == 0, "Присвоены точные суммы пяти ведомостей")
	_check(office.ledger.balance(west.worker) == 4400 and office.ledger.balance(east.worker) == 3600, "Вторая зарплата рабочим не пришла")
	_check(office.state.payroll.workers[west.worker].paid == 0 and office.state.payroll.workers[east.worker].due == 3600, "У бригад разные невыплаченные требования")
	_check(world.game.title == "Кабинет мэра · Артём Зуев" and "банкротств" in world.game.hud.notice, "После публичного заявления герой занимает кабинет")
	_check(office.state.office_holder == "hero" and office.state.announcement.reported_payroll == 0 and office.state.announcement.unpaid == office.payroll_total(), "В протоколе собрания заявление и фактическая недостача раздельны")
	_check(office.reputation.count() == 19 and not office.reputation.won(), "Мэрия при 19/20 не запускает титры")
	_check(_remembers(office, west.worker, "kunis_salary_missing") and _remembers(office, "bereg.197", "kunis_bankruptcy_announced"), "Рабочий помнит свой долг, горожанин слышал объявление")
	_check(not _remembers(office, "bereg.197", "kunis_salary_missing"), "Горожанину не приписано знание бухгалтерии")
	var original_debts: int = office.shared.contracts.size()
	_check(original_debts == 5 and office.ledger.liability(4880) == office.payroll_total(),"Пять работников стали отдельными кредиторами")
	var loaded := TestWorld.new(_copy(office.shared))
	_check(loaded.mayor.shared.contracts.size() == original_debts,"Загрузка не добавляет повторные требования по зарплате")
	var stock_before := int(loaded.mayor.state.stock.old_brewery)
	_check(loaded.mayor.claim_stock("old_brewery") and not loaded.mayor.claim_stock("pier_brewery"),"Собственник забрал только один реальный ящик")
	_check(int(loaded.mayor.state.stock.old_brewery)==stock_before-6,"Ящик списан со своего завода")
	loaded.mayor.shared.wallets.mall_bereg=2000
	_check(loaded.mayor.sell_crate("mall_bereg") and not loaded.mayor.sell_crate("mall_bereg") and loaded.mayor.freight.available("mall_bereg")==6,"Приёмка получила исходные шесть бутылок и перевела деньги однажды")
	Runtime.brewery(loaded, "brewery_east")
	_check("Где наши 3600 ₽" in loaded.game.body and not loaded.mayor.resolve("betray"), "После загрузки работник помнит сумму, повторной выдачи денег нет")
	Runtime.panel(loaded)
	_check("Артём Зуев" in loaded.game.title and loaded.game.saves == 1, "Кабинет доступен после загрузки при продолжающейся игре")
	loaded.mayor.reputation.request_credit(Mayor.SETTLEMENT, "hotel", "clerk")
	_check(loaded.mayor.reputation.count() == 20 and loaded.mayor.reputation.won(), "Двадцатая метка появляется через личный отказ после собрания")
	world.game.rows.clear()
	loaded.game.rows.clear()


func _legacy_migration() -> void:
	var data := {"minute": 5000, "mayor": {"active_seconds": Mayor.ACTIVE_SECONDS, "breweries": {
		"old_brewery": {"at": 20}, "pier_brewery": {"at": 21},
	}, "monopoly": true, "deal": "accepted", "deal_accepted_at": 4400,
		"handed_over": ["old_brewery", "pier_brewery"], "honored_at": -1, "betrayed": false, "purchases": []}}
	var office := Mayor.new(data)
	_check(office.state.notes.size() == 2 and office.ledger.state.transfers.is_empty(), "Обе подтверждённые накладные старого слота восстановлены без перевода при загрузке")
	_check(office.resolve("honor") and office.ledger.balance("hero") == 112000, "Старый принятый контракт закрывается на тех же условиях для героя")
	var transfers: int = office.ledger.state.transfers.size()
	office = Mayor.new(_copy(data))
	_check(not office.resolve("honor") and office.ledger.state.transfers.size() == transfers, "После перезагрузки расчёт выполнен единожды")


func _local_evidence(office: Mayor) -> void:
	var rep := office.reputation
	var city := Mayor.SETTLEMENT
	rep.record(city, "hotel", "clerk", "unpaid_tab", "kunis-tab")
	rep.inform_circle(city, "commerce", "clerk", "kunis-tab")
	rep.record(city, "yard", "neighbor", "unpaid_tab", "kunis-tab", "rumor", "clerk")
	rep.inform_circle(city, "neighbors", "neighbor", "kunis-tab")
	rep.record(city, "taxi_stand", "driver", "broken_promise", "kunis-taxi")
	rep.record(city, "taxi_stand", "driver", "unpaid_tab", "kunis-tab", "rumor", "neighbor")
	rep.inform_circle(city, "gathering", "driver", "kunis-tab")
	rep.request_credit(city, "hotel", "clerk")


func _remembers(office: Mayor, person: String, kind: String) -> bool:
	for entry: Dictionary in office.shared.region_memories.get(person, []):
		if office.shared.region_events[int(entry.event) - 1].kind == kind:
			return true
	return false


func _has_choice(world: TestWorld, label: String) -> bool:
	return world.game.rows.any(func(row: Array) -> bool: return label in str(row[0]))


func _choose(world: TestWorld, label: String) -> bool:
	for row: Array in world.game.rows:
		if label in str(row[0]):
			row[1].call()
			return true
	return false


func _copy(data: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(data))


func _check(condition: bool, text: String) -> void:
	if not condition:
		failures += 1
		push_error(text)
