extends RefCounted

const Ledger = preload("res://sim/ledger.gd")
const Reputation = preload("res://sim/reputation.gd")

const SETTLEMENT := "bereg"
const MAYOR := "mayor_kunis"
const ACTIVE_SECONDS := 50 * 60 * 60
const BREWERIES := {
	"old_brewery": {"name": "Старая варка", "goods": "Бутылочное пиво"},
	"pier_brewery": {"name": "Пивоварня у пирса", "goods": "Пивные бочки"},
}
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

func _init(data: Dictionary) -> void:
	shared = data
	state = shared.get_or_add("mayor", {
		"active_seconds": 0.0, "breweries": {},
		"monopoly": true, "deal": "", "deal_accepted_at": 0, "handed_over": [],
		"honored_at": -1, "betrayed": false, "purchases": [],
	})
	ledger = Ledger.new(shared)
	reputation = Reputation.new(shared)
	ledger.state.wallets.get_or_add("kunis_distribution", 35000)

func advance(delta_seconds: float, active: bool = true) -> void:
	if active and delta_seconds > 0.0 and is_finite(delta_seconds):
		state.active_seconds += delta_seconds

func visit_brewery(id: String) -> bool:
	if not BREWERIES.has(id) or state.breweries.has(id):
		return false
	state.breweries[id] = {
		"at": _minute(), "operator": "kunis_distribution", "goods": BREWERIES[id].goods,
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
	var outlets := ["old_brewery", "pier_brewery", "municipal_kiosk"]
	if not state.monopoly:
		outlets.append("market")
	if registered_outlets.has(site):
		if id not in registered_outlets[site]:
			return false
	elif site not in outlets or (id != "beer" and site in BREWERIES) or (id == "wine" and site != "market"):
		return false
	var seller := "kunis_distribution" if state.monopoly else "kunis_" + site
	if not ledger.transfer("hero", seller, int(STOCK[id].price), "kunis_" + id):
		return false
	state.purchases.append({"item": id, "site": site, "from": seller, "at": _minute()})
	return true

func offer() -> Dictionary:
	var ready_time: bool = float(state.active_seconds) >= ACTIVE_SECONDS
	var toured: bool = state.breweries.size() == BREWERIES.size()
	var reopened: bool = state.deal == "honored" and _minute() - int(state.honored_at) >= 2880
	var phase := "waiting"
	var text := "В городе пиво, вино и сигареты развозят через одну муниципальную контору."
	if state.betrayed:
		phase = "betrayed"
		text = "Обе пивоварни торгуют сами. У мэра с тобой разговор только через секретаря."
	elif state.deal == "accepted":
		phase = "accepted"
		text = "У мэра соглашения на обе пивоварни. Сверь бумаги на местах, прежде чем вернуться."
	elif ready_time and toured and (state.deal.is_empty() or reopened):
		phase = "open"
		text = "Мэр предлагает доверить тебе поставки обеих пивоварен. Прибыль поделите при закрытии."
	elif state.deal == "honored":
		phase = "honored"
		text = "Мэр принял бумаги. Следующее собрание через два дня."
	return {
		"phase": phase, "line": text, "active_seconds": float(state.active_seconds),
		"needed_seconds": maxf(0.0, ACTIVE_SECONDS - float(state.active_seconds)),
		"visited": state.breweries.keys(), "filed": state.handed_over.duplicate(),
		"local_ready": reputation.local_requirements_met(SETTLEMENT), "monopoly": state.monopoly,
	}

func accept_deal() -> bool:
	if offer().phase != "open":
		return false
	state.deal = "accepted"
	state.deal_accepted_at = _minute()
	state.handed_over.clear()
	return true

func verify_brewery(id: String) -> bool:
	if state.deal != "accepted" or not state.breweries.has(id) or state.handed_over.has(id):
		return false
	state.handed_over.append(id)
	return true

func resolve(outcome: String) -> bool:
	if state.deal != "accepted" or state.handed_over.size() != BREWERIES.size():
		return false
	match outcome:
		"honor":
			if not ledger.transfer("kunis_distribution", "hero", 12000, "brewery_agreement"):
				return false
			state.deal = "honored"
			state.honored_at = _minute()
			return true
		"betray":
			if not reputation.local_requirements_met(SETTLEMENT):
				return false
			state.deal = "betrayed"
			state.betrayed = true
			state.monopoly = false
			var cause := "Мэр передал тебе договоры обеих пивоварен. Ты отдал их городскому собранию, и поставщики вышли из его конторы."
			reputation.record(SETTLEMENT, "mayor_office", MAYOR, "broken_promise", "breweries_final_deal", "witness", "", "assembly", cause)
			reputation.decide(SETTLEMENT, "mayor_office", MAYOR)
			reputation.reveal(SETTLEMENT, "mayor_office", MAYOR, "warning")
			return true
	return false

func _minute() -> int:
	return int(shared.get("minute", 0))
