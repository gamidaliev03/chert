extends SceneTree

const Venues := preload("res://sim/venues.gd")
const Rep := preload("res://sim/reputation.gd")

const CATALOG := [
	{"id": "club", "settlement": "brod", "name": "Полночь", "open": "18:00", "close": "04:00",
	 "staff": ["olya", "security"], "shift_minutes": 360,
	 "menu": [{"id": "show", "name": "Билет", "price": 390, "variation": 15, "minutes": 4}]},
	{"id": "market", "settlement": "brod", "name": "Рынок", "open": "07:00", "close": "20:00",
	 "staff": ["nina"], "menu": [{"id": "fish", "name": "Лещ", "price": 215, "variation": 4}]},
]

func _initialize() -> void:
	var state := {"cash": 500, "card": 0}
	var trade := Venues.new(state, CATALOG)
	assert(trade.is_open("club", 50) and trade.is_open("club", 1150))
	assert(not trade.is_open("club", 241) and not trade.is_open("market", 1350))
	assert(trade.description("club", 50).staff == "security")
	var quote := trade.quote("club", "show", 1440 + 238)
	assert(quote.price == trade.quote("club", "show", 1439).price)
	assert(trade.buy("club", "show", int(quote.price) + 1, 1440 + 238).is_empty())
	var id := trade.buy("club", "show", int(quote.price), 1440 + 238)
	assert(not id.is_empty())
	var copied: Dictionary = JSON.parse_string(JSON.stringify(state))
	var restored := Venues.new(copied, CATALOG)
	assert(restored.quote("club", "show", 1440 + 238).price == quote.price)
	assert(not restored.is_open("club", 1440 + 242))
	assert(restored.collect(id, 1440 + 242).name == "Билет")
	assert(restored.collect(id, 1440 + 245).is_empty())
	assert(restored.description("market", 430).staff == "nina")
	var parsed_schedule: Array = JSON.parse_string(JSON.stringify(CATALOG))
	parsed_schedule[1].days = [6.0]
	assert(Venues.new({}, parsed_schedule).is_open("market", 1440 + 430))
	assert(not Venues.new({}, parsed_schedule).is_open("market", 430))
	var tab := trade.buy("market", "fish", int(trade.quote("market", "fish", 435).price), 435, true)
	assert(not tab.is_empty())
	var deferred := trade.collect(tab, 435)
	assert(trade.ledger.balance("hero") == 500 - int(quote.price))
	assert(trade.ledger.amount_due(deferred.contract, 436) == int(deferred.price))
	assert(trade.buy("market", "fish", int(deferred.price), 436, true).is_empty())
	var rep := Rep.new(state)
	rep.register_site("brod", "market_test", "Рыбные ряды")
	assert(rep.record("brod", "market_test", "nina", "unpaid_tab", deferred.contract))
	assert(not rep.request_credit("brod", "market_test", "nina").allowed)
	assert(rep.site_status("brod", "market_test") == "red" and rep.count() == 0)
	print("Торговые смены и цены: полночь, закрытие, оплата и загрузка проверены.")
	quit(0)
