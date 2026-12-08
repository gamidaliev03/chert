extends SceneTree

const Errands := preload("res://sim/regional_errands.gd")
const Population := preload("res://sim/population.gd")
const BATH := "lipki_bath_key"
const MORNING := 540
const TOMORROW := 1440 + MORNING

var failures := 0


func _initialize() -> void:
	_bath_settlement()
	_bath_default()
	_baskets()
	_double_booking()
	_different_screen()
	_sign_again()
	_catalog()
	if failures == 0:
		print("Поручения: пять районов, два счёта за автобус, исправление ошибки на весах, место показа, подпись на накладной и последствия после загрузки.")
	quit(failures)


func _bath_settlement() -> void:
	var shared := {"population_seed": 2451, "cash": 2500, "card": 0}
	var errands := Errands.new(shared, Population.new(shared))
	var owner_start := errands.ledger.balance("lipki.011")
	_check(not errands.act(BATH, "offer", "pledge", 420), "Нельзя получить ключ до открытия")
	_check(not errands.act(BATH, "pickup", "take", MORNING), "Нельзя брать чужой ключ без залога")
	_do(errands, BATH, "pledge", MORNING)
	var terms: Dictionary = errands.data.jobs[BATH].terms.duplicate(true)
	_check(errands.ledger.balance("hero") == 2500 - terms.bond, "Залог действительно снят")
	_check(not errands.act(BATH, "offer", "pledge", MORNING), "Повторный ввод не берёт залог ещё раз")
	var restored: Dictionary = JSON.parse_string(JSON.stringify(shared))
	errands = Errands.new(restored, Population.new(restored))
	_check(errands.data.tracked == BATH and errands.data.jobs[BATH].terms == terms, "Дело и договорённые суммы переживают загрузку")
	_do(errands, BATH, "take", MORNING + 1)
	_do(errands, BATH, "lock", MORNING + 2)
	_do(errands, BATH, "return_key", MORNING + 4)
	_check(errands.ledger.balance("hero") == 2500 + terms.pay, "Вернулись залог и оплата")
	_check(errands.ledger.balance("lipki.011") == owner_start - terms.pay, "Расчёт сошёлся и у хозяина")
	_check(not errands.advance(1439) and errands.view(BATH, 1439).phase == "resolved", "Последствие связано со сменой дня")
	_check(errands.advance(TOMORROW) and not errands.advance(TOMORROW + 1), "Утренняя отметка в памяти появляется один раз")
	_check(errands.view(BATH, TOMORROW).phase == "offer", "После честного возврата открывается новый день")
	_do(errands, BATH, "pledge", TOMORROW + 1)
	_check(errands.data.jobs[BATH].terms.bond < 220, "Знакомому хозяин берёт меньший залог")


func _bath_default() -> void:
	var shared := {"population_seed": 5241, "cash": 2500, "card": 0}
	var errands := Errands.new(shared, Population.new(shared))
	for verb in ["pledge", "take", "hire_out", "keep_cut"]:
		_do(errands, BATH, verb, MORNING)
	var terms: Dictionary = errands.data.jobs[BATH].terms
	_check(errands.ledger.balance("hero") == 2500 - terms.bond + terms.advance, "Компания платит герою, залог остаётся хозяину")
	_check(not str(errands.journal(MORNING).back().detail).contains("Полотенец пять"), "Завтрашняя речь хозяина не видна до смены дня")
	_check(errands.advance(TOMORROW), "Хозяин утром узнал о расчёте")
	_check(errands.view(BATH, TOMORROW).phase == "followup", "Новое поручение закрыто до возмещения")
	_check(shared.region_memories.get("lipki.011", []).size() == 2, "Хозяин хранит разговор и результат утренней сверки")
	_do(errands, BATH, "make_good", TOMORROW)
	_check(errands.ledger.balance("hero") == 2500 - terms.bond + terms.advance - terms.restitution, "Возмещение отразилось в кошельке")
	_check(errands.view(BATH, TOMORROW).is_empty(), "После возмещения новый ключ не выдают в тот же день")


func _baskets() -> void:
	var errands := _new()
	var id := "yar_mushroom_ribbons"
	_do(errands, id, "take_order", MORNING)
	_check(not errands.act(id, "weigh", "moon", MORNING), "Пока не сверена накладная, выбора корзины нет")
	_do(errands, id, "inspect", MORNING)
	var terms: Dictionary = errands.data.jobs[id].terms
	var wrong := "moon" if terms.tag == "звезда" else "star"
	_do(errands, id, wrong, MORNING)
	_check(errands.view(id, MORNING).anchor == "town:berezovka:neighbors", "Ошибочную корзину меняют у другого жителя")
	_do(errands, id, "swap", MORNING)
	_do(errands, id, "deliver", MORNING)
	_check(errands.ledger.balance("hero") == 2500 + terms.pay, "Повар принял исправленный заказ и рассчитался")


func _double_booking() -> void:
	var errands := _new()
	var id := "plyos_two_guest_lists"
	var time := 700
	for verb in ["take_board", "promise_first", "promise_second", "pay_both"]:
		_do(errands, id, verb, time)
	var terms: Dictionary = errands.data.jobs[id].terms
	_check(errands.ledger.balance("hero") == 2500 + terms.first + terms.second - terms.extra, "Два аванса и оба рейса прошли через книгу")
	_check(errands.data.jobs[id].result == "double_honored", "Два списка не превратились в нарушение после оплаты")
	_check(errands.ledger.balance("vyselki.011") == 42000 - terms.first, "У первой группы платёж отражён отдельно")
	_check(errands.ledger.balance("vyselki.015") == 42000 - terms.second, "У второй группы платёж отражён отдельно")
	_check(errands.advance(TOMORROW) and errands.view(id, 1440 + time).phase == "offer", "После двух оплаченных рейсов дело повторяется в новый день")
	_do(errands, id, "take_board", 1440 + time)
	_check(errands.data.jobs[id].terms.group != terms.group, "Следующее предложение меняет группу на том же seed")


func _different_screen() -> void:
	var errands := _new()
	var id := "log_film_in_carriage"
	var time := 800
	for verb in ["take_float", "check_socket", "rent_cloth"]:
		_do(errands, id, verb, time)
	_check(errands.view(id, time).anchor == "stop:torfyanoe_station", "Покупка полотна переносит показ к белой стене")
	_do(errands, id, "start", time)
	var terms: Dictionary = errands.data.jobs[id].terms
	_check(errands.ledger.balance("hero") == 2500 + terms.advance - terms.cloth
		and errands.ledger.balance("torfyanoe.015") == terms.cloth, "Лавка получила плату за полотно из аванса")


func _sign_again() -> void:
	var errands := _new()
	var id := "kunis_fish_invoice"
	for verb in ["invoice", "check", "consent", "sign", "give"]:
		_do(errands, id, verb, MORNING)
	var job: Dictionary = errands.data.jobs[id]
	_check(errands.ledger.balance("hero") == 2500 + job.terms.side and job.result == "authorized", "Подписанная переадресация даёт платёж и закрывает старый заказ")
	_check(errands.advance(TOMORROW) and errands.view(id, TOMORROW).phase == "offer", "Владелец кухни узнал об отмене по накладной")


func _catalog() -> void:
	var errands := _new()
	var towns := []
	for id: String in errands.ids():
		var story: Dictionary = Errands.STORIES[id]
		towns.append(story.town)
		for name: String in story.steps:
			var step: Dictionary = story.steps[name]
			_check(errands.population.people.has(step.person), "%s/%s: житель в переписи" % [id, name])
			for action: Dictionary in step.actions:
				var next := str(action.get("next", "done"))
				_check(next == "done" or story.steps.has(next), "%s/%s: рабочий переход %s" % [id, name, next])
				if action.has("result"):
					_check(story.results.has(action.result), "%s/%s: определён исход" % [id, name])
	_check(towns == ["brod", "yar", "plyos", "tumannyi_log", "bereg"], "Все пять районов представлены отдельным делом")


func _new() -> Errands:
	var shared := {"population_seed": 2451, "cash": 2500, "card": 0}
	return Errands.new(shared, Population.new(shared))


func _do(errands: Errands, id: String, verb: String, minute: int) -> void:
	var phase := str(errands.view(id, minute).get("phase", ""))
	_check(errands.act(id, phase, verb, minute), "%s: %s в %s" % [id, verb, phase])


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
