extends SceneTree

const Notices := preload("res://core/resident_notices.gd")
const Population := preload("res://sim/population.gd")
const NOTICE := "notice/brod"
const ADDRESSES := {
	"brod": [
		{"id": "workshop_demo", "name": "Мастерская", "family": "craft", "start": 480, "end": 1140, "days": [], "seasons": []},
		{"id": "shop_demo", "name": "Лавка", "family": "trade", "start": 480, "end": 1140, "days": [], "seasons": []},
		{"id": "market_demo", "name": "Рынок", "family": "food", "start": 480, "end": 1140, "days": [], "seasons": []},
	],
	"yar": [
		{"id": "workshop_yar", "name": "Мастерская у воды", "family": "water", "start": 480, "end": 1140, "days": [6.0], "seasons": []},
		{"id": "shop_yar", "name": "Двор у кухни", "family": "food", "start": 480, "end": 1140, "days": [6.0], "seasons": []},
	],
}

var failures := 0


func _initialize() -> void:
	_stable_day_and_budget()
	_sale_routes()
	_return_and_overdue()
	_delivery_and_new_day()
	if failures == 0:
		print("Resident notices: deterministic offers, budget escrow, sale split, cargo, timeout, memory and next trading day passed.")
	quit(failures)


func _model(data: Dictionary = {"population_seed": 2451}) -> Notices.DailyRules:
	var state := data.duplicate(true)
	return Notices.DailyRules.new(state, Population.new(state), ADDRESSES)


func _make(mode: String) -> Dictionary:
	for date in range(4):
		var model := _model()
		var at := date * 1440 + 510
		model.advance(at)
		var job: Dictionary = model.board.postings[NOTICE]
		if job.mode == mode:
			model.ledger.state.wallets[job.owner] = 1800
			model.ledger.state.wallets[job.recipient] = 1800
			return {"model": model, "job": job, "at": at}
	return {}


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)


func _reload(model: Notices.DailyRules) -> Notices.DailyRules:
	return _model(JSON.parse_string(JSON.stringify(model.ledger.state)))


func _stable_day_and_budget() -> void:
	var test := _make("sale")
	var model: Notices.DailyRules = test.model
	var at := int(test.at)
	var job: Dictionary = test.job
	var loaded := _reload(model)
	loaded.advance(at)
	var restored: Dictionary = loaded.board.postings[NOTICE]
	_check(job.token == restored.token and job.subject == restored.subject and int(job.reward) == int(restored.reward),
		"Unaccepted offer survives reload without a new roll")
	_check(job.owner != job.recipient and job.from.id != job.to.id, "Two physical addresses and two independent residents")
	model.ledger.state.wallets[job.owner] = 1
	_check(not model.act(NOTICE, "offer", "accept", at) and job.phase == "offer", "Unavailable budget blocks acceptance")
	_check(model.ledger.state.transfers.is_empty() and not job.has("cargo"), "Failed reserve leaves ledger and holder intact")
	var saturday := _model()
	saturday.advance(1950)
	_check(saturday.board.postings.has("notice/yar"), "Saturday market is open")
	saturday.advance(3390)
	_check(not saturday.board.postings.has("notice/yar"), "Sunday closure removes stale listing")
	saturday.advance(12030)
	_check(saturday.board.postings.has("notice/yar"), "Next trading Saturday issues a fresh listing")


func _sale_routes() -> void:
	var test := _make("sale")
	var model: Notices.DailyRules = test.model
	var job: Dictionary = test.job
	var at := int(test.at)
	var cash := model.ledger.balance("hero")
	_check(model.act(NOTICE, "offer", "accept", at), "Owner reserves the fee")
	_check(job.cargo.holder == "hero" and model.cargo() == "parcel" and model.ledger.balance("hero") == cash,
		"Courier receives a physical parcel and no upfront cash")
	_check(not model.act(NOTICE, "offer", "accept", at + 1), "A stale accept cannot reserve money twice")
	var without_sale_cash := _reload(model)
	without_sale_cash.ledger.state.wallets[job.recipient] = int(job.value) - 1
	_check(not without_sale_cash.act(NOTICE, "deliver", "deliver", at + 32), "Buyer cannot pay beyond their wallet")
	var refused: Dictionary = without_sale_cash.board.postings[NOTICE]
	_check(refused.cargo.holder == "hero" and refused.phase == "deliver" and without_sale_cash.ledger.balance("hero") == cash,
		"Unpaid sale leaves the cargo with the courier")
	_check(model.act(NOTICE, "deliver", "deliver", at + 32), "Receiver funds actual proceeds")
	_check(job.cargo.holder == job.recipient and model.cargo() == "receipt" and model.ledger.balance("hero") == cash,
		"Receiver owns the item and receipt is held separately from spendable cash")
	for option in ["handover", "keep"]:
		var after := _reload(model)
		var entry: Dictionary = after.board.postings[NOTICE]
		_check(after.act(NOTICE, "settle", option, at + 57), "Independent outcome " + option)
		var expected := int(entry.value) if option == "keep" else int(entry.reward)
		_check(after.ledger.balance("hero") == cash + expected, "Exact payout on " + option)
		_check(not after.act(NOTICE, "settle", option, at + 58) and after.ledger.balance("hero") == cash + expected,
			"Repeated click and resumed stale phase cannot create a payout")
		_check(entry.proceeds.holder == ("hero" if option == "keep" else entry.owner), "Proceeds holder persists")
		var owner_memories: Array = after.population.state.region_memories[entry.owner]
		var recipient_memories: Array = after.population.state.region_memories[entry.recipient]
		_check(owner_memories.size() == 2 and recipient_memories.size() == 1, "Each resident remembers only the exchange they witnessed")
		_check(_reload(after).board.postings[NOTICE].outcome == entry.outcome, "Outcome persists on reload")


func _return_and_overdue() -> void:
	var test := _make("return")
	var model: Notices.DailyRules = test.model
	var at := int(test.at)
	var job: Dictionary = test.job
	var cash := model.ledger.balance("hero")
	_check(model.act(NOTICE, "offer", "accept", at) and model.cargo() == "keys", "Return job issues a key")
	_check(model.act(NOTICE, "deliver", "deliver", at + 25) and job.cargo.holder == "hero", "Receiver signs and gives back the key")
	_check(model.act(NOTICE, "return", "return", at + 50) and model.ledger.balance("hero") == cash + int(job.reward),
		"Returning checked keys pays once")
	test = _make("return")
	model = test.model
	job = test.job
	at = int(test.at)
	_check(model.act(NOTICE, "offer", "accept", at), "Fixture job can be accepted")
	var deadline := int(job.due)
	model.advance(deadline)
	_check(job.overdue and job.phase == "return" and model.cargo() == "keys", "Deadline releases the reward and leaves the key with its holder")
	_check(model.act(NOTICE, "return", "return", deadline + 1) and model.ledger.balance("hero") == cash,
		"Late return is possible without a payout")


func _delivery_and_new_day() -> void:
	var test := _make("delivery")
	var model: Notices.DailyRules = test.model
	var at := int(test.at)
	var completed: Dictionary = test.job
	_check(model.act(NOTICE, "offer", "accept", at) and model.act(NOTICE, "deliver", "deliver", at + 28),
		"Honest delivery finishes with an actual handover")
	_check(model.ledger.balance("hero") == 100000 + int(completed.reward), "Delivery pays the reserved reward once")
	model.advance(at + 290)
	_check(model.board.postings[NOTICE].token == completed.token and model.board.postings[NOTICE].phase == "resolved",
		"Completed job cannot be repeated on the same trading day")
	model.advance(at + 1440)
	var next: Dictionary = model.board.postings[NOTICE]
	_check(next.token != completed.token and next.mode != completed.mode and next.phase == "offer",
		"Next trading day has new terms and another job")
