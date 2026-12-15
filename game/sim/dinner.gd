extends RefCounted

const Ledger = preload("res://sim/ledger.gd")
const Reputation = preload("res://sim/reputation.gd")
const VENUE := "do_poluchki"
const SETTLEMENT := "brod"
const FIRST_BILL := "brod/dinner/first"
const PARTICIPANTS := ["hero", "lida", "sanya", "timur"]
const TEA_PRICE := 90

var menu: Array[Dictionary] = [
	{"id": "soup", "name": "Уха", "price": 350},
	{"id": "cutlet", "name": "Котлета с пюре", "price": 480},
	{"id": "tea", "name": "Чай", "price": TEA_PRICE},
	{"id": "bottle", "name": "Бутылка на компанию", "price": 620},
]

var state: Dictionary = {
	"day": 1,
	"cash": 3000,
	"card": 97000,
	"meal": "none",
	"item": "",
	"items": [],
	"total": 0,
	"payer": "hero",
	"agreed": false,
	"outcome": "",
	"debt": 0,
	"tea_debt": 0,
	"creditor": "",
	"sanya_cash": 2400,
	"restaurant_cash": 0,
	"seated": false,
	"inside": false,
	"visits": 0,
	"jacket": "sanya",
	"jacket_day": 0,
	"sanya_at_bus": false,
	"follows_bus": false,
	"events": [],
	"memories": {"lida": [], "sanya": [], "timur": []},
	"transfers": [],
	"relations": {
		"lida": {"trust": 0, "resentment": 0, "fear": 0, "obligation": 0},
		"sanya": {"trust": 20, "resentment": 0, "fear": 0, "obligation": 0},
		"timur": {"trust": 6, "resentment": 0, "fear": 0, "obligation": 0},
	},
}

func apply(action: String, detail: String = "") -> bool:
	match action:
		"visit":
			if state.inside:
				return false
			state.inside = true
			state.visits += 1
			return true
		"seat":
			if state.meal != "none":
				return false
			state.seated = true
			state.meal = "seated"
			_remember("seated", ["sanya", "timur"])
			return true
		"order":
			return _order(detail)
		"serve":
			if state.meal != "ordered":
				return false
			state.meal = "served"
			_remember("served", ["lida", "sanya", "timur"], {"amount": state.total})
			return true
		"eat":
			if state.meal != "served" or not state.seated:
				return false
			state.meal = "eaten"
			_remember("ate", ["sanya", "timur"])
			return true
		"pay":
			return _pay()
		"ask_sanya":
			return _ask_sanya()
		"ask_credit":
			if not state.inside:
				return false
			state.credit_result = Reputation.new(state).request_credit(SETTLEMENT, VENUE, "lida")
			return true
		"tea_cash", "tea_tab", "tea_repay":
			return _tea(action)
		"take_jacket":
			return _take_jacket()
		"head_for_bus":
			return _head_for_bus()
		"catch_sanya":
			if not state.get("sanya_at_bus", false) or state.inside or state.seated:
				return false
			if state.get("follows_bus", false):
				return false
			state.follows_bus = true
			_remember("caught_at_bus", ["sanya"])
			return true
		"return_jacket":
			return _return_jacket()
		"leave":
			return _leave(detail)
		"next_day":
			if state.seated or state.inside:
				return false
			state.day += 1
			state.sanya_at_bus = false
			return true
		"repay":
			return _repay(-1 if detail.is_empty() else int(detail))
	return false

func has_event(who: String, kind: String) -> bool:
	for memory in state.memories.get(who, []):
		var event: Dictionary = state.events[int(memory.event_id) - 1]
		if event.kind == kind:
			return true
	return false

func line(who: String) -> String:
	match who:
		"lida":
			return _lida_line()
		"sanya":
			return _sanya_line()
		"timur":
			if has_event(who, "entrusted_jacket"):
				return "Санёк крикнул про десерт, сунул тебе куртку и сорвался к остановке. Кассу я не видел."
			if has_event(who, "agreed"):
				return "Я слышал, как вы с Саньком договорились. До кассы я уже не дошёл."
			if has_event(who, "ordered"):
				return "Заказ помню. Я у окна сидел. Кассу оттуда не видно."
			return "Чай бери сейчас. У них после девяти только кипяток."
	return ""

func credit_line() -> String:
	var result: Dictionary = state.get("credit_result", {})
	if result.get("reason") == "seen":
		return "В долг больше не дам. Я сама видела, как ты ушёл, пока счёт был открыт."
	if result.get("reason") == "rumor":
		return "Сегодня сначала оплата. Про открытые счета мне уже рассказывали."
	if result.get("reason") in ["decision", "settlement"]:
		return "Тебя предупредили? Сначала полный расчёт, потом заказ."
	return "Запишу на тебя. Расчёт у кассы."

func _order(id: String) -> bool:
	if state.meal not in ["seated", "ordered"]:
		return false
	for entry in menu:
		if entry.id != id:
			continue
		state.items.append(entry.duplicate())
		state.item = id
		state.total += entry.price
		state.meal = "ordered"
		_remember("ordered", ["lida", "sanya", "timur"], {
			"item": id, "amount": entry.price, "expected_payer": "hero",
		})
		return true
	return false

func _pay() -> bool:
	if state.meal not in ["served", "eaten"]:
		return false
	if not Ledger.new(state).transfer("hero", VENUE, int(state.total), "dinner"):
		return false
	state.meal = "paid"
	state.outcome = "self"
	state.agreed = false
	state.relations.lida.trust += 5
	state.relations.sanya.trust += 5
	_remember("paid", ["lida", "sanya"], {"payer": "hero", "amount": state.total})
	return true

func _ask_sanya() -> bool:
	if state.agreed or state.meal not in ["served", "eaten"] or state.get("sanya_at_bus", false):
		return false
	if int(state.sanya_cash) < int(state.total) or int(state.relations.sanya.trust) < 0:
		_remember("refused", ["sanya", "timur"], {"amount": state.total})
		return false
	state.agreed = true
	_remember("agreed", ["sanya", "timur"], {"payer": "sanya", "amount": state.total})
	return true

func _take_jacket() -> bool:
	if int(state.get("jacket_day", 0)) > 0 or not _head_for_bus():
		return false
	state.jacket = "hero"
	state.jacket_day = state.day
	_remember("entrusted_jacket", ["sanya", "timur"], {"owner": "sanya", "holder": "hero"})
	return true

func _head_for_bus() -> bool:
	if state.meal not in ["served", "eaten", "paid"] or not state.seated or has_event("sanya", "dessert_offer"):
		return false
	state.sanya_at_bus = true
	_remember("dessert_offer", ["lida", "sanya", "timur"], {"payer": "sanya"})
	return true

func _return_jacket() -> bool:
	if state.get("jacket", "sanya") != "hero":
		return false
	if state.get("sanya_at_bus", false) and not state.get("follows_bus", false):
		return false
	state.jacket = "sanya"
	state.relations.sanya.trust += 3
	_remember("returned_jacket", ["sanya"], {"owner": "sanya", "holder": "sanya"})
	return true

func _leave(observation: String) -> bool:
	var was_present: bool = state.inside or state.seated
	state.inside = false
	state.seated = false
	match state.meal:
		"none", "paid", "sanya_paid", "left_unpaid":
			return was_present
		"seated", "ordered":
			_remember("cancelled", ["lida", "sanya", "timur"], {"amount": state.total})
			state.meal = "none"
			state.total = 0
			state.item = ""
			state.items.clear()
			return true
	var overheard: bool = observation not in ["unseen", "unseen_refused"]
	if overheard:
		_remember("left", ["lida"], {"amount": state.total})
	var refused: bool = observation in ["refused", "unseen_refused"]
	# If Sanya agreed before stepping out, he leaves the money with Lida.
	if state.get("sanya_at_bus", false) and not state.agreed:
		refused = true
	var agreed: bool = state.agreed and not refused
	state.outcome = "agreed" if agreed else "walkout"
	if overheard and not agreed:
		var reputation := Reputation.new(state)
		var cause := "Лида видела, как ты вышел при открытом счёте на %d ₽." % int(state.total)
		reputation.record(SETTLEMENT, VENUE, "lida", "walkout", FIRST_BILL, "witness", "", "present", cause)
		reputation.inform_circle(SETTLEMENT, "commerce", "lida", FIRST_BILL)
		reputation.decide(SETTLEMENT, VENUE, "lida")
	if not refused and Ledger.new(state).transfer("sanya", VENUE, int(state.total), "dinner"):
		state.payer = "sanya"
		state.meal = "sanya_paid"
		_remember("paid", ["lida", "sanya"], {"payer": "sanya", "amount": state.total})
		if not agreed:
			_create_debt("sanya")
			state.relations.sanya.trust -= 12
			state.relations.sanya.resentment += 15
			var distrust: Dictionary = state.get_or_add("personal_distrust", {})
			distrust["sanya"] = {"reason": "Оставил Санька на чужом счёте.", "source": "sanya", "minute": state.get("minute", 0)}
	else:
		state.meal = "left_unpaid"
		_create_debt("lida")
		if overheard:
			state.relations.lida.trust -= 12
			state.relations.lida.resentment += 15
	return true

func _create_debt(creditor: String) -> void:
	state.debt = state.total
	state.creditor = creditor
	state.relations[creditor].obligation = state.total
	_remember("owed", [creditor], {"creditor": creditor, "amount": state.debt})

func _tea(action: String) -> bool:
	if not state.inside or int(state.day) < 2:
		return false
	var tab := int(state.get("tea_debt", 0))
	var amount := tab if action == "tea_repay" else TEA_PRICE
	if action == "tea_tab":
		if tab > 0 or not state.get("credit_result", {}).get("allowed", false):
			return false
		state.tea_debt = amount
	else:
		# Older saves may contain several cups. Repay the saved balance
		# exactly once and leave the original dinner bill alone.
		var reason := "tea_repaid" if action == "tea_repay" else "tea_at_counter"
		if amount <= 0 or not Ledger.new(state).transfer("hero", VENUE, amount, reason):
			return false
		if action == "tea_repay":
			state.tea_debt = 0
	_remember(action, ["lida"], {"amount": amount})
	return true


func _repay(requested: int = -1) -> bool:
	var amount: int = int(state.debt) if requested < 0 else mini(requested, int(state.debt))
	var creditor: String = state.creditor
	if amount <= 0:
		return false
	var recipient := VENUE if creditor == "lida" else creditor
	if not Ledger.new(state).transfer("hero", recipient, amount, "dinner_debt"):
		return false
	state.debt -= amount
	state.relations[creditor].obligation = state.debt
	if int(state.debt) > 0:
		_remember("paid_part", [creditor], {"payer": "hero", "creditor": creditor, "amount": amount})
		return true
	state.creditor = ""
	state.relations[creditor].trust += 8
	if creditor == "lida":
		state.meal = "paid"
		Reputation.new(state).record(SETTLEMENT, VENUE, "lida", "repaid", FIRST_BILL)
	_remember("repaid", [creditor], {"payer": "hero", "creditor": creditor, "amount": amount})
	return true

func _remember(kind: String, observers: Array, details: Dictionary = {}) -> void:
	var event_id: int = state.events.size() + 1
	state.events.append({
		"id": event_id, "day": state.day, "minute": state.get("minute", 0),
		"kind": kind, "where": VENUE, "participants": PARTICIPANTS,
		"details": details,
	})
	for observer in observers:
		state.memories[observer].append({
			"event_id": event_id, "source": observer, "confidence": 1.0,
			"importance": 2 if kind in ["agreed", "owed", "paid", "repaid"] else 1,
		})

func _lida_line() -> String:
	var amount: int = int(state.total)
	var earlier: String = "вчера" if int(state.day) > 1 else "сегодня"
	if has_event("lida", "repaid"):
		return "Записала. Счёт закрыт. Чай налить?"
	if state.meal == "left_unpaid":
		var balance := int(state.debt)
		if has_event("lida", "left"):
			return "Видела, как вы ушли. У меня ваш счёт открыт. К оплате %d ₽." % balance
		return "У компании открыт счёт на %d ₽. Вы не знаете, кто остался за столом?" % balance
	if state.meal == "sanya_paid":
		if has_event("lida", "left"):
			return "Как вы вышли, Санёк оставил %d ₽. В кассе сошлось." % amount
		return "Санёк %s закрыл счёт на %d ₽. У кассы я видела только его." % [earlier, amount]
	if state.meal == "paid":
		return "Вы %s сами рассчитались. %d ₽, всё по чеку." % [earlier, amount]
	if state.meal in ["served", "eaten"]:
		if state.get("sanya_at_bus", false) and not state.agreed:
			return "Про десерт он крикнул. За ужин у меня открыт счёт на %d ₽. Вы с ним как решили?" % amount
		return "Ваш счёт на %d ₽. Рассчитаться можно здесь." % amount
	if state.meal == "ordered":
		return "Передала заказ на кухню. Как будет готов, принесу."
	return "Вам один чай или один чай и семь вилок, как той компании?"

func _sanya_line() -> String:
	var amount: int = int(state.total)
	var jacket_line: String = _jacket_line()
	if has_event("sanya", "repaid"):
		return "Дошли деньги. Теперь ровно." + jacket_line
	if state.outcome == "self":
		return ("Ты сам за всех отдал %d ₽. В следующий раз я угощаю." % amount) + jacket_line
	if state.outcome == "agreed":
		return ("Я отдал %d ₽, как мы и договорились. Держи ключи, если ещё нужны." % amount) + jacket_line
	if state.creditor == "sanya":
		return ("Ты вышел, а мне счёт пододвинули. Мои %d ₽ теперь у Лиды. Осталось вернуть %d ₽." % [amount, int(state.debt)]) + jacket_line
	if state.meal == "left_unpaid":
		return "Я бы прикрыл, но самому до получки. С Лидой тебе говорить." + jacket_line
	if state.agreed:
		return "Ладно, плачу я. Мне как раз мелочь карман тянет."
	if has_event("sanya", "refused"):
		return "Столько у меня сейчас нет. Давай каждый за себя."
	return "Садись. Тимур уже третий раз меню перевернул."

func _jacket_line() -> String:
	if has_event("sanya", "returned_jacket"):
		return " И куртку ты вернул. Спасибо."
	if state.get("follows_bus", false) and state.get("sanya_at_bus", false):
		if state.get("jacket", "sanya") == "hero":
			return " Успел! Куртка у тебя? Автобус вон уже трогается."
		return " Успел! Автобус вон уже трогается."
	if state.get("jacket", "sanya") == "hero" and int(state.day) > int(state.get("jacket_day", 0)):
		if state.get("follows_bus", false):
			return " Ты меня догнал у остановки, а куртка так у тебя и осталась."
		return " Ты вчера остался в зале. Куртка где? Там ключи в кармане."
	return ""
