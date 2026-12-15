extends RefCounted

const Campaign = preload("res://sim/campaign.gd")
const Population = preload("res://sim/population.gd")

const FULL_MINUTES := 10080
const SATIETY_GAIN := {"meal": 2880, "sandwich": 720}
const GROUP := ["sanya", "rita", "lekha", "driver_kostya"]
const NAMES := {
	"sanya": "Александр Куликов", "rita": "Рита Шестакова",
	"lekha": "Алексей Белов", "driver_kostya": "Константин Фомин",
}
const ITEMS := {
	"magnet": {"name": "Магнит с ярмарочной звездой", "owner": "fairground", "place": "fairground"},
	"bag": {"name": "Сумка Лёхи", "owner": "lekha", "place": "food_court"},
	"jacket": {"name": "Демисезонная куртка", "owner": "store", "place": "store", "buy": 640, "sell": 1430, "window": "clothing"},
	"sweater": {"name": "Свитер", "owner": "store", "place": "store", "buy": 480, "sell": 990, "window": "clothing"},
	"groceries": {"name": "Целая упаковка продуктов", "owner": "store", "place": "store", "buy": 340, "sell": 780, "window": "groceries"},
	"tea": {"name": "Запечатанный чай", "owner": "store", "place": "store", "buy": 170, "sell": 450, "window": "groceries"},
}
const RITA_SAVINGS := 2600
const WALLETS := {"delivery": 12000, "pawnshop": 12000, "receiving": 9000}
const STORE_WITNESS := "brod.195"

var campaign: Campaign
var population: Population
var state: Dictionary
var last_line: String

func has_transport() -> bool:
	return not state.vehicle.is_empty() or bool(campaign.state.get("owns_sputnik",false)) or bool(campaign.state.get("issued_van",false))


func _init(story: Campaign, people: Population) -> void:
	campaign = story
	population = people
	state = campaign.state.get_or_add("first_week", {
		"fed_since": -1, "food_minutes": FULL_MINUTES, "food_sample": -1,
		"met": {}, "trust": {}, "favor_id": "", "favor_done": false, "bag_deposit": 0, "bag_revoked": false,
		"vehicle": "", "keys_revoked": false, "items": {}, "promised_shares": {},
		"earnings": 0, "incident": "", "statements": [], "summoned": {},
		"creditor_addresses": {}, "creditor_contacts": {}, "meeting": {}, "meeting_history": [],
	})
	for id in ITEMS:
		var item: Dictionary = ITEMS[id]
		state.items.get_or_add(id, {"name": item.name, "owner": item.owner, "holder": item.owner,
			"place": item.place, "status": "available", "history": []})
	for wallet in WALLETS:
		campaign.ledger.state.wallets.get_or_add(wallet, WALLETS[wallet])

	_restore_rita_savings()

func _restore_rita_savings() -> void:
	if state.get("rita_savings_recorded", false):
		return
	var ledger := campaign.ledger
	if not ledger.state.wallets.has("rita"):
		ledger.state.wallets.rita = RITA_SAVINGS
	else:
		# Legacy share payments could create her wallet from zero. Reconstruct its opening balance.
		var net := int(ledger.state.get("statement_archive",{}).get("rita",0))
		for entry: Dictionary in ledger.state.transfers:
			if entry.to == "rita":
				net += int(entry.amount)
			elif entry.from == "rita":
				net -= int(entry.amount)
		if net == ledger.balance("rita") and net > 0:
			ledger.state.wallets.rita += RITA_SAVINGS
	state.rita_savings_recorded = true

func advance(minute: int) -> void:
	if campaign.progress.intro != "passed":
		return
	if int(state.fed_since) < 0:
		state.fed_since = mini(minute, int(campaign.progress.get("signed_at",Campaign.FIRST_DEADLINE)))
		state.food_sample = state.fed_since
	var elapsed := maxi(0, minute - int(state.food_sample))
	state.food_minutes = maxi(0, int(state.food_minutes) - elapsed)
	state.food_sample = maxi(minute, int(state.food_sample))
	if state.met.size() >= 2 and not campaign.progress.missions.has("m03"):
		campaign.complete_mission("m03", "met_company")
	if state.favor_done and not campaign.progress.missions.has("m04"):
		campaign.complete_mission("m04", "shared_work")
	if state.items.bag.holder == "hero" and has_transport() and not campaign.progress.missions.has("m05"):
		campaign.complete_mission("m05", "got_resources")
	if not state.statements.is_empty() and not campaign.progress.missions.has("m06"):
		var statement: Dictionary = state.statements[0]
		var outcome := "shifted_cost" if statement.mode == "name_everyone" else "statement"
		campaign.complete_mission("m06", outcome)

func satiety() -> float:
	return float(state.food_minutes) / FULL_MINUTES

func meal_warning() -> String:
	var food_minutes: int = int(state.food_minutes)
	if food_minutes == 0:
		return "Живот пуст. Силы возвращаются медленнее."
	if food_minutes <= 1440:
		return "Живот урчит. Съешь что-нибудь до завтра."
	return ""

func stamina_recovery() -> float:
	return 0.55 if int(state.food_minutes) == 0 else 1.0

func eat(food: String) -> bool:
	if campaign.progress.intro != "passed" or not SATIETY_GAIN.has(food):
		return false
	advance(_now())
	state.food_minutes = mini(FULL_MINUTES, int(state.food_minutes) + int(SATIETY_GAIN[food]))
	return true

func items() -> Dictionary:
	return state.items.duplicate(true)

func act(place: String, verb: String, detail: String = "") -> bool:
	if campaign.progress.intro != "passed" or campaign.progress.ending != "":
		return false
	last_line = ""
	match verb:
		"taxi_shift":
			return place == "taxi_stand" and campaign.finish_shift("taxi", detail)
		"meet":
			return _meet(place, detail)
		"buy_lunch":
			if place != "food_court" or not campaign.ledger.transfer("hero", "food_court", 220, "hot_lunch"):
				return false
			last_line = "Горячий обед съеден. Живот затих."
			return eat("meal")
		"free_lunch":
			if place != "food_court" or campaign.ledger.balance("hero") >= 220 or int(state.get("free_meal_day", 0)) == int(campaign.state.day):
				return false
			state.free_meal_day = int(campaign.state.day)
			last_line = "Сторож принёс тарелку с раздачи."
			return eat("meal")
		"take_magnet":
			if place != "fairground" or state.items.magnet.holder != "fairground":
				return false
			_move_item("magnet", "hero", "hero", "inventory", "salvaged")
			last_line = "Магнит тяжёлый, на корпусе облупилась звезда."
			return true
		"company_favor":
			return _favor(place, detail)
		"company_share":
			return place == "food_court" and _share_favor(detail)
		"bag_request":
			return _bag_request(place, detail)
		"bag_return":
			return place == "food_court" and _return_bag()
		"take_car":
			return _car(place, detail)
		"buy_goods":
			return place == "store" and _buy_goods(detail)
		"take_groceries":
			if not can_take_groceries() or place != "store":
				return false
			_move_item("groceries", "store", "hero", "store", "awaiting_checkout")
			last_line = "Запечатанный пакет в сумке. Его можно оплатить у кассы или положить обратно."
			return true
		"put_back_groceries":
			if place != "store" or not groceries_at_checkout():
				return false
			_move_item("groceries", "store", "store", "store", "put_back")
			return true
		"leave_with_groceries":
			return place == "store" and _leave_with_groceries(detail)
		"sell_goods":
			return _sell_goods(place, detail)
		"eat_groceries":
			if not can_use_groceries() or not eat("sandwich"):
				return false
			_move_item("groceries", "hero", "", "", "consumed")
			return true
		"give_groceries":
			if place != "food_court" or detail not in GROUP or not can_use_groceries():
				return false
			_move_item("groceries", detail, detail, place, "shared")
			_change_trust(detail, 4)
			return true
		"company_settlement":
			return place == "pawnshop" and _settle_trip(detail)
		"store_incident":
			return place == "store" and _file_incident("shop_incident")
		"absent_cargo":
			return place == "pawnshop" and _file_incident("missing_cargo")
	return false

func police_statement(mode: String) -> bool:
	if state.incident == "" or not state.statements.is_empty() or mode not in ["name_everyone", "silent", "own_role"]:
		return false
	var names: Array[String] = []
	if mode == "name_everyone":
		for person in GROUP:
			if state.met.has(person):
				names.append(person)
	var detail: String = "Коробки обсуждали за столом фудкорта."
	state.statements.append({
		"id": "first_statement", "source": "hero", "officer": "officer_lavrin",
		"mode": mode, "named": names, "detail": detail if not names.is_empty() else "",
		"minute": _now(), "checks": [],
	})
	return true

func verify_statement(source: String, subject: String, supports: bool) -> bool:
	if source == "hero" or state.statements.is_empty() or not population.people.has(source):
		return false
	var statement: Dictionary = state.statements[0]
	if subject not in statement.named:
		return false
	for check in statement.checks:
		if check.source == source and check.subject == subject:
			return false
	statement.checks.append({"source": source, "subject": subject, "supports": supports, "minute": _now()})
	return true

func summon(person: String, repeat_detail: bool) -> bool:
	if state.statements.is_empty() or state.summoned.has(person):
		return false
	var statement: Dictionary = state.statements[0]
	if person not in statement.named:
		return false
	state.summoned[person] = {"day": int(campaign.state.day), "heard_detail": repeat_detail}
	if not repeat_detail:
		return true
	population.observe("named_at_police", "dezhurnaya", _now(), [person],
		{"source": "officer_lavrin", "statement": "first_statement", "detail": statement.detail})
	_change_trust(person, -22)
	if person == "lekha":
		state.bag_revoked = true
		if state.items.bag.holder == "hero":
			_move_item("bag", "lekha", "lekha", "food_court", "recalled")
	if person == "driver_kostya":
		state.keys_revoked = true
		if state.vehicle == "borrowed":
			state.vehicle = ""
	return true

func remember_address(creditor: String) -> void:
	if not creditor.is_empty():
		state.creditor_addresses[creditor] = true

func introduce_creditors(first: String, second: String, channel: String) -> bool:
	if first == second or first.is_empty() or second.is_empty() or channel.is_empty():
		return false
	state.creditor_contacts[_pair(first, second)] = {"channel": channel, "minute": _now()}
	return true

func creditor_plan(minute: int) -> Dictionary:
	if not state.meeting.is_empty():
		if minute <= int(state.meeting.until):
			return state.meeting.duplicate(true)
		state.meeting_history.append(state.meeting.duplicate(true))
		state.meeting.clear()
	var local_time := posmod(minute, 1440)
	if local_time < 1200 or local_time >= 1390:
		return {}
	var overdue: Array[Dictionary] = []
	for contract in campaign.ledger.state.contracts.values():
		if contract.borrower == "hero" and contract.closed == "" and int(contract.due) < minute:
			overdue.append(contract)
	for first in overdue:
		if not state.creditor_addresses.has(first.lender):
			continue
		for second in overdue:
			if first.lender == second.lender or not _creditors_connected(first.lender, second.lender):
				continue
			var key := _pair(first.id, second.id)
			if _meeting_exists(key):
				continue
			state.meeting = {
				"key": key, "site": "apartment", "first": first.id, "second": second.id,
				"first_lender": first.lender, "second_lender": second.lender,
				"start": minute, "until": mini(minute + 90, minute - local_time + 1440),
				"first_arrival": minute, "second_arrival": minute + 15, "settled": [],
			}
			return state.meeting.duplicate(true)
	return {}

func pay_creditor(id: String, amount: int) -> bool:
	var meeting := creditor_plan(_now())
	if meeting.is_empty() or id not in [meeting.first, meeting.second]:
		return false
	if id == meeting.second and _now() < int(meeting.second_arrival):
		return false
	var paid := campaign.ledger.repay(id, "hero", amount, _now())
	if paid > 0:
		state.meeting.settled.append({"contract": id, "paid": paid, "minute": _now()})
	return paid > 0

func resolve_meeting(outcome: String, supported: String = "") -> bool:
	var meeting := creditor_plan(_now())
	if meeting.is_empty() or outcome not in ["talked", "left", "separated"]:
		return false
	if outcome == "separated":
		if _now() < int(meeting.second_arrival) or supported not in [meeting.first_lender, meeting.second_lender]:
			return false
		_change_trust(supported, 6)
		var other: String = meeting.second_lender if supported == meeting.first_lender else meeting.first_lender
		_change_trust(other, -5)
		population.observe("separated_creditors", "apartment", _now(), [supported, other],
			{"supported": supported, "contracts": [meeting.first, meeting.second]})
	meeting.outcome = outcome
	state.meeting_history.append(meeting)
	state.meeting.clear()
	return true

func _meet(place: String, person: String) -> bool:
	if place not in ["taxi_stand", "food_court"] or person not in GROUP or state.met.has(person):
		return false
	state.met[person] = _now()
	state.trust.get_or_add(person, 8)
	campaign.apply("meet", person)
	last_line = "%s знает твоё имя." % NAMES[person]
	return true

func _favor(place: String, receipt: String) -> bool:
	if place != "food_court" or receipt.is_empty() or state.favor_done or not state.met.has_all(GROUP):
		return false
	if state.items.magnet.holder != "hero":
		return false
	state.favor_id = receipt
	state.favor_done = true
	last_line = "В фудкорте договорились разделить оплату за разгрузку."
	return true

func _share_favor(mode: String) -> bool:
	if not state.favor_done or state.promised_shares.has("favor") or mode not in ["fair", "keep_rita_share"]:
		return false
	var ledger := campaign.ledger
	if ledger.balance("delivery") < 1200:
		return false
	ledger.transfer("delivery", "lekha", 400, "loading_share")
	if mode == "fair":
		ledger.transfer("delivery", "rita", 400, "loading_share")
		ledger.transfer("delivery", "hero", 400, "loading_share")
		_change_trust("rita", 5)
	else:
		ledger.transfer("delivery", "hero", 800, "loading_share")
		_change_trust("rita", -15)
		population.observe("short_share", "food_court", _now(), ["rita", "lekha"], {"amount": 400})
	state.promised_shares.favor = mode
	return true

func _bag_request(place: String, mode: String) -> bool:
	if place != "food_court" or not state.promised_shares.has("favor") or state.bag_revoked or state.items.bag.holder != "lekha":
		return false
	if int(state.trust.get("rita", 0)) < 0:
		match mode:
			"deposit":
				if not campaign.ledger.transfer("hero", "lekha", 500, "bag_deposit"):
					return false
				state.bag_deposit = 500
			"company":
				state.lekha_companion = true
			_:
				return false
	_move_item("bag", "lekha", "hero", "inventory", "borrowed")
	campaign.use_resource("lekha", "bag")
	last_line = "Лёха отдаёт сумку до расчёта в ломбарде."
	return true

func _return_bag() -> bool:
	if state.items.bag.holder != "hero":
		return false
	if int(state.bag_deposit) > 0:
		if not campaign.ledger.transfer("lekha", "hero", int(state.bag_deposit), "return_bag_deposit"):
			return false
		state.bag_deposit = 0
	_move_item("bag", "lekha", "lekha", "food_court", "returned")
	state.lekha_companion = false
	return true

func _car(place: String, option: String) -> bool:
	if place != "taxi_stand" or not state.vehicle.is_empty():
		return false
	match option:
		"borrow":
			if not state.met.has("driver_kostya") or state.keys_revoked:
				return false
			campaign.use_resource("driver_kostya", "car")
			state.vehicle = "borrowed"
			return true
		"lease":
			if not campaign.ledger.transfer("hero", "car_rental", 500, "car_lease"):
				return false
			state.vehicle = "leased"
			return true
	return false

func _buy_goods(id: String) -> bool:
	if not ITEMS.has(id) or not ITEMS[id].has("buy"):
		return false
	if state.items[id].holder != "store" and not (id == "groceries" and groceries_at_checkout()):
		return false
	if not has_transport() or state.items.bag.holder != "hero":
		return false
	var price := int(ITEMS[id].buy)
	if not campaign.ledger.transfer("hero", "store", price, "purchase_%s" % id):
		return false
	_move_item(id, "hero", "hero", "inventory", "bought")
	state.earnings -= price
	return true


func can_take_groceries() -> bool:
	return state.items.groceries.holder == "store" and state.items.bag.holder == "hero" and has_transport()


func groceries_at_checkout() -> bool:
	return state.items.groceries.holder == "hero" and state.items.groceries.status == "awaiting_checkout"


func can_use_groceries() -> bool:
	return state.items.groceries.holder == "hero" and not groceries_at_checkout()


func _leave_with_groceries(witness: String) -> bool:
	if not groceries_at_checkout():
		return false
	_move_item("groceries", "store", "hero", "inventory", "taken_unpaid")
	if witness == STORE_WITNESS and population.people.has(witness):
		var event := population.observe("shop_unpaid_goods", "store", _now(), [witness], {"item": "groceries", "price": int(ITEMS.groceries.buy)})
		state.groceries_seen = {"by": witness, "event": event}
		last_line = "Продавец заметил пакет. Оплата в кассу не поступила."
	else:
		last_line = "Пакет остался в сумке. Чека нет."
	return true


func _sell_goods(place: String, id: String) -> bool:
	if not ITEMS.has(id) or not ITEMS[id].has("sell") or state.items[id].holder != "hero":
		return false
	var can_transfer: bool = state.items[id].owner == "hero" or (id == "groceries" and state.items[id].status == "taken_unpaid")
	if place != ITEMS[id].window or not can_transfer or not has_transport():
		return false
	var recipient := "pawnshop" if place == "clothing" else "receiving"
	var price := int(ITEMS[id].sell)
	if not campaign.ledger.transfer(recipient, "hero", price, "resale_%s" % id):
		return false
	_move_item(id, recipient, recipient, place, "sold")
	state.earnings += price
	return true

func _settle_trip(outcome: String) -> bool:
	if state.promised_shares.has("trip") or int(state.earnings) < 1400 or outcome not in ["fair", "keep_rita_share"]:
		return false
	var payout: int = 400 if outcome == "fair" else 200
	if campaign.ledger.balance("hero") < payout:
		return false
	campaign.ledger.transfer("hero", "lekha", 200, "trip_share")
	if outcome == "fair":
		campaign.ledger.transfer("hero", "rita", 200, "trip_share")
		_change_trust("rita", 4)
	else:
		_change_trust("rita", -14)
		population.observe("short_share", "pawnshop", _now(), ["rita", "lekha"], {"amount": 200})
	_change_trust("lekha", 4)
	state.promised_shares.trip = outcome
	return true

func _file_incident(reason: String) -> bool:
	if state.incident != "" or not state.favor_done:
		return false
	state.incident = reason
	population.observe(reason, "brod", _now(), ["officer_lavrin"])
	return true

func _move_item(id: String, owner: String, holder: String, place: String, status: String) -> void:
	var item: Dictionary = state.items[id]
	item.history.append({
		"owner_before": item.owner, "holder_before": item.holder, "owner_after": owner,
		"holder_after": holder, "place": place, "event": status, "minute": _now(),
	})
	item.owner = owner
	item.holder = holder
	item.place = place
	item.status = status

func _change_trust(person: String, change: int) -> void:
	state.trust[person] = int(state.trust.get(person, 0)) + change

func _creditors_connected(first: String, second: String) -> bool:
	if state.creditor_contacts.has(_pair(first, second)):
		return true
	return population.people.get(first, {}).get("acquaintances", []).has(second) or population.people.get(second, {}).get("acquaintances", []).has(first)

func _meeting_exists(key: String) -> bool:
	for meeting in state.meeting_history:
		if meeting.key == key:
			return true
	return false

func _pair(first: String, second: String) -> String:
	return "%s/%s" % [first, second] if first < second else "%s/%s" % [second, first]

func _now() -> int:
	return int(campaign.state.get("minute", 0))
