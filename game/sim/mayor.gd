extends RefCounted

const Ledger = preload("res://sim/ledger.gd")
const Reputation = preload("res://sim/reputation.gd")
const Freight := preload("res://sim/factory_freight.gd")

const SETTLEMENT := "bereg"
const MAYOR := "mayor_kunis"
const ACTIVE_SECONDS := 50 * 60 * 60
const DISTRIBUTOR := "kunis_distribution"
const PAYROLL_ACCOUNT := "kunis_payroll"
const HONEST_FEE := 12000
const BREWERIES := {
	"old_brewery": {"name": "Западная пивоварня", "goods": "Бутылочное пиво",
		"worker": "bereg.195", "wage": 4400, "stock": 60},
	"pier_brewery": {"name": "Восточная пивоварня", "goods": "Пивные бочки",
		"worker": "bereg.196", "wage": 3600, "stock": 48},
	"rail_brewery": {"name":"Завод у товарной станции", "goods":"Светлое в банках", "worker":"brod.196", "wage":3200, "stock":72},
	"pass_brewery": {"name":"Варка на перевале", "goods":"Солодовая партия", "worker":"plyos.196", "wage":2900, "stock":42},
	"river_brewery": {"name":"Речной розлив", "goods":"Тёмное в бутылках", "worker":"yar.196", "wage":3100, "stock":54},
}
const FACTORY_GATES := {"brewery_west":"old_brewery", "brewery_east":"pier_brewery",
	"brewery_brod":"rail_brewery", "brewery_plyos":"pass_brewery", "brewery_yar":"river_brewery"}
const STOCK := {
	"beer": {"name": "Пиво «Пузырчатый конь»", "price": 180},
	"wine": {"name": "Местное вино «Береговое»", "price": 310},
	"cigarettes": {"name": "Пачка сигарет", "price": 230},
}

var registered_outlets := {}
var shared: Dictionary
var state: Dictionary
var ledger: Ledger
var reputation: Reputation
var freight: Freight

func _init(data: Dictionary) -> void:
	shared = data
	state = shared.get_or_add("mayor", {
		"active_seconds": 0.0, "breweries": {},
		"monopoly": true, "deal": "", "deal_accepted_at": 0, "handed_over": [],
		"honored_at": -1, "betrayed": false, "purchases": [],
	})
	ledger = Ledger.new(shared)
	reputation = Reputation.new(shared)
	freight = Freight.new(shared)
	ledger.state.wallets.get_or_add(DISTRIBUTOR, 65000)
	if state.get("deal", "") == "accepted" and not state.has("contract_factories"):
		state.contract_factories = ["old_brewery", "pier_brewery"]
	state.get_or_add("stock", {})
	state.get_or_add("production_day",floori(float(_minute()-360)/1440.0))
	state.get_or_add("owner_crates",{})
	state.get_or_add("notes", {})
	state.get_or_add("payroll", {})
	state.get_or_add("payroll_history", [])
	state.get_or_add("announcement", {})
	state.get_or_add("office_holder", "hero" if state.betrayed else MAYOR)
	if state.betrayed:
		state.get_or_add("stock_owner","hero")
	for id: String in BREWERIES:
		state.stock.get_or_add(id, BREWERIES[id].stock)
		if state.breweries.has(id):
			state.breweries[id].get_or_add("worker", BREWERIES[id].worker)
		if id in state.handed_over:
			state.notes.get_or_add(id, _note(id, int(state.deal_accepted_at)))

	if state.betrayed and state.payroll.get("status","") == "stolen":
		_register_wage_claims()

func advance(delta_seconds: float, active: bool = true) -> void:
	if active and delta_seconds > 0.0 and is_finite(delta_seconds):
		state.active_seconds += delta_seconds

func produce(minute: int) -> void:
	var day := floori(float(minute-360)/1440.0)
	var days := day-int(state.production_day)
	if days <= 0:
		return
	state.production_day=day
	for factory: String in BREWERIES:
		var target: int = BREWERIES[factory].stock
		state.stock[factory]=mini(target*2,int(state.stock[factory])+days*12)

func claim_stock(factory: String) -> bool:
	if state.get("stock_owner","") != "hero" or not BREWERIES.has(factory) or int(state.stock[factory]) < 6:
		return false
	if not state.owner_crates.is_empty():
		return false
	state.stock[factory] -= 6
	state.owner_crates={"from":factory,"units":6,"at":_minute()}
	return true

func sell_crate(site: String) -> bool:
	if site not in Freight.RECEIVERS or int(state.owner_crates.get("units",0)) != 6:
		return false
	var factory := str(state.owner_crates.from)
	if not ledger.transfer(site,"hero",540,"brewery_owner_crate"):
		return false
	for i in 6:
		freight.return_one(site,factory)
	state.owner_crates={}
	return true

func visit_brewery(id: String) -> bool:
	if not BREWERIES.has(id) or state.breweries.has(id):
		return false
	state.breweries[id] = {
		"at": _minute(), "operator": DISTRIBUTOR, "goods": BREWERIES[id].goods,
		"worker": BREWERIES[id].worker,
	}
	return true

func register_outlet(site: String, goods: Array) -> void:
	if site.is_empty():
		return
	var available := []
	for item in goods:
		if STOCK.has(item) and not available.has(item):
			available.append(item)
	if not available.is_empty():
		registered_outlets[site] = available

func buy_regulated(site: String, id: String) -> bool:
	if not STOCK.has(id):
		return false
	var outlets := BREWERIES.keys() + ["municipal_kiosk"]
	if not state.monopoly:
		outlets.append("market")
	if registered_outlets.has(site):
		if id not in registered_outlets[site]:
			return false
	elif site not in outlets or (id != "beer" and site in BREWERIES) or (id == "wine" and site != "market"):
		return false
	var delivered := id == "beer" and site == "liquor_shop"
	var source := _beer_source(site) if id == "beer" and not delivered else ""
	if id == "beer":
		if delivered and freight.available(site) <= 0:
			return false
		if not delivered and source.is_empty():
			return false
	var seller := DISTRIBUTOR if state.monopoly else "kunis_" + site
	if not ledger.transfer("hero", seller, int(STOCK[id].price), "kunis_" + id):
		return false
	if delivered:
		source = freight.take_one(site)
	elif not source.is_empty():
		state.stock[source] -= 1
	state.purchases.append({"item": id, "site": site, "from": seller, "brewery": source, "at": _minute()})
	return true

func has_invitation() -> bool:
	var run: Dictionary = shared.get("serial", {})
	return not str(run.get("ending", "")).is_empty() and run.get("history", []).size() >= 15


func offer() -> Dictionary:
	var invitation := has_invitation()
	var ready_time: bool = invitation or float(state.active_seconds) >= ACTIVE_SECONDS
	var toured: bool = state.breweries.size() == BREWERIES.size()
	var reopened: bool = state.deal == "honored" and _minute() - int(state.honored_at) >= 2880
	var phase := "waiting"
	var text := "В городе пиво, вино и сигареты развозят через одну муниципальную контору."
	if state.betrayed:
		phase = "betrayed"
		text = "Контора лишилась права на поставки. Городской совет передал тебе ключи от кабинета. Пивоварни отпускают свои остатки через местных поставщиков."
	elif state.deal == "accepted":
		phase = "accepted"
		text = "У мэра договоры с заводами. Пусть на каждой проходной тебе подпишут накладную с остатком и суммой зарплаты. Затем возвращайся для расчёта."
	elif ready_time and toured and (state.deal.is_empty() or reopened):
		phase = "open"
		text = "Мэр предлагает доверить тебе поставки заводской сети. Прибыль поделите при закрытии."
	elif state.deal == "honored":
		phase = "honored"
		text = "Мэр принял бумаги. Следующее собрание через два дня."
	return {
		"phase": phase, "line": text, "active_seconds": float(state.active_seconds),
		"needed_seconds": 0.0 if invitation else maxf(0.0, ACTIVE_SECONDS - float(state.active_seconds)),
		"invitation": invitation,
		"visited": state.breweries.keys(), "filed": state.handed_over.duplicate(),
		"local_ready": reputation.local_requirements_met(SETTLEMENT), "monopoly": state.monopoly,
		"treasury": ledger.balance(DISTRIBUTOR), "fund": ledger.balance(PAYROLL_ACCOUNT),
		"shortfall": payroll_shortfall(),
	}


func payroll_shortfall() -> int:
	if state.payroll.get("status", "") == "reserved":
		return 0
	return maxi(0, payroll_total() - ledger.balance(DISTRIBUTOR))


func contribute_wages() -> bool:
	# Several honest rounds may drain the distributor. Never draw an
	# advance implicitly, nor let a repeated press overpay the balance.
	if str(offer().phase) not in ["open", "accepted"]:
		return false
	var gap := payroll_shortfall()
	return gap > 0 and ledger.transfer("hero", DISTRIBUTOR, gap, "kunis_payroll_contribution")


func accept_deal() -> bool:
	if offer().phase != "open":
		return false
	state.contract_factories = BREWERIES.keys()
	if not _reserve_payroll():
		return false
	state.deal = "accepted"
	state.deal_accepted_at = _minute()
	state.handed_over.clear()
	state.notes.clear()
	return true

func verify_brewery(id: String) -> bool:
	if state.deal != "accepted" or not state.breweries.has(id) or id not in contract_sites() or state.handed_over.has(id):
		return false
	state.handed_over.append(id)
	state.notes[id] = _note(id, _minute())
	return true

func resolve(outcome: String) -> bool:
	if state.deal != "accepted" or (float(state.active_seconds) < ACTIVE_SECONDS and not has_invitation()):
		return false
	if not state.notes.has_all(contract_sites()) or outcome not in ["honor", "waive", "betray"]:
		return false
	if outcome == "betray" and not reputation.local_requirements_met(SETTLEMENT):
		return false
	var needed := HONEST_FEE if outcome == "honor" else 0
	if state.payroll.get("status", "") != "reserved":
		needed += payroll_total()
	if outcome == "waive" and ledger.balance(DISTRIBUTOR) >= needed + HONEST_FEE:
		return false
	if ledger.balance(DISTRIBUTOR) < needed or not _reserve_payroll():
		return false
	if ledger.balance(PAYROLL_ACCOUNT) < payroll_total():
		return false
	match outcome:
		"honor", "waive":
			for id: String in contract_sites():
				ledger.transfer(PAYROLL_ACCOUNT, str(BREWERIES[id].worker), int(BREWERIES[id].wage), "kunis_salary_" + id)
			state.payroll.fee = HONEST_FEE if outcome == "honor" else 0
			if outcome == "honor":
				ledger.transfer(DISTRIBUTOR, "hero", HONEST_FEE, "brewery_agreement")
			_close_payroll("paid")
			state.deal = "honored"
			state.honored_at = _minute()
			return true
		"betray":
			ledger.transfer(PAYROLL_ACCOUNT, "hero", payroll_total(), "kunis_payroll_taken")
			_close_payroll("stolen")
			_register_wage_claims()
			state.deal = "betrayed"
			state.betrayed = true
			state.monopoly = false
			state.office_holder = "hero"
			state.stock_owner = "hero"
			state.announcement = {"minute": _minute(), "claim": "bankruptcy", "reported_payroll": 0,
				"unpaid": payroll_total(), "beer_at_announcement": state.stock.duplicate(), "location": "mayor_office"}
			var cause := "Ты забрал зарплаты рабочих пивоваренной сети и на собрании объявил банкротство конторы. У рабочих остались подписанные накладные."
			reputation.record(SETTLEMENT, "mayor_office", MAYOR, "broken_promise", "breweries_final_deal", "witness", "", "assembly", cause)
			reputation.decide(SETTLEMENT, "mayor_office", MAYOR)
			reputation.reveal(SETTLEMENT, "mayor_office", MAYOR, "warning")
			return true
	return false


func contract_sites() -> Array:
	return state.get("contract_factories", BREWERIES.keys())


func payroll_total() -> int:
	var sum := 0
	for id: String in contract_sites():
		sum += int(BREWERIES[id].wage)
	return sum


func brewery_report(id: String) -> Dictionary:
	if not BREWERIES.has(id):
		return {}
	var entry: Dictionary = BREWERIES[id]
	return {"worker": entry.worker, "wage": entry.wage, "goods": entry.goods,
		"stock": int(state.stock[id]), "note": state.notes.get(id, {}).duplicate(),
		"pay": str(state.payroll.get("status", ""))}


func _beer_source(site: String) -> String:
	if BREWERIES.has(site):
		return site if int(state.stock[site]) > 0 else ""
	for id: String in BREWERIES:
		if int(state.stock[id]) > 0:
			return id
	return ""


func _note(id: String, minute: int) -> Dictionary:
	var brewery: Dictionary = BREWERIES[id]
	return {"number": "%s-%d" % [{"old_brewery":"З", "pier_brewery":"В", "rail_brewery":"Б", "pass_brewery":"П", "river_brewery":"Я"}.get(id, "Н"), int(state.deal_accepted_at)],
		"site": id, "worker": brewery.worker, "beer": int(state.stock[id]), "wage": int(brewery.wage), "minute": minute}


func _reserve_payroll() -> bool:
	if state.payroll.get("status", "") == "reserved":
		return true
	if not ledger.transfer(DISTRIBUTOR, PAYROLL_ACCOUNT, payroll_total(), "kunis_payroll_reserved"):
		return false
	state.payroll = {"status": "reserved", "amount": payroll_total(), "at": _minute()}
	return true


func _close_payroll(result: String) -> void:
	var list := {}
	for id: String in contract_sites():
		var worker: Dictionary = BREWERIES[id]
		list[worker.worker] = {"brewery": id, "due": int(worker.wage), "paid": int(worker.wage) if result == "paid" else 0}
	state.payroll.status = result
	state.payroll.closed = _minute()
	state.payroll.workers = list
	state.payroll.notes = state.notes.duplicate(true)
	state.payroll_history.append(state.payroll.duplicate(true))

func _register_wage_claims() -> void:
	# Only workers named on this particular signed payroll have a claim.
	for employee: String in state.payroll.workers:
		var row: Dictionary = state.payroll.workers[employee]
		if not str(row.get("contract","")).is_empty():
			continue
		var left := int(row.due)-int(row.paid)
		if left <= 0:
			continue
		var issued := int(state.payroll.get("closed",_minute()))
		var contract := ledger.issue(employee,"hero","tab",left,issued,{"site":employee})
		if not contract.is_empty():
			row.contract=contract
			var gate := str(FACTORY_GATES.find_key(row.brewery))
			var deal: Dictionary=ledger.state.contracts[contract]
			deal.site=gate
			deal.meeting=gate
			deal.purpose="unpaid_brewery_wages"

func _minute() -> int:
	return int(shared.get("minute", 0))
