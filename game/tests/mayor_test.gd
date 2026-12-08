extends SceneTree

const Mayor = preload("res://sim/mayor.gd")

var failures: int

func _initialize() -> void:
	var data: Dictionary = {}
	var mayor := Mayor.new(data)
	_check(not mayor.buy_regulated("market", "beer"), "Market cannot undercut the initial monopoly")
	_check(mayor.buy_regulated("municipal_kiosk", "cigarettes"), "Monopoly retailer can sell cigarettes")
	_check(mayor.buy_regulated("old_brewery", "beer") and not mayor.buy_regulated("old_brewery", "cigarettes"), "Brewery serves its own stock")
	for brewery in Mayor.BREWERIES:
		_check(mayor.visit_brewery(brewery), "Distinct physical brewery visit")
		_check(not mayor.visit_brewery(brewery), "One address cannot count twice")
	mayor.advance(60 * 60 * 100, false)
	mayor.advance(Mayor.ACTIVE_SECONDS - 1)
	_check(not mayor.accept_deal(), "Inactive time cannot unlock the deal")
	mayor = Mayor.new(JSON.parse_string(JSON.stringify(data)))
	mayor.advance(1)
	_check(mayor.accept_deal(), "Deal opens after fifty active hours and a save")
	_check(not mayor.resolve("honor"), "Need to collect both brewery records first")
	for brewery in Mayor.BREWERIES:
		_check(mayor.verify_brewery(brewery), "Both brewery records are individually confirmed")
	_check(not mayor.resolve("betray"), "Final betrayal waits for local reputational prerequisites")
	_local_evidence(mayor)
	_check(mayor.reputation.local_requirements_met(Mayor.SETTLEMENT), "Normal local conditions are met")
	_check(not mayor.reputation.data.qualified.has(Mayor.SETTLEMENT), "The city does not close until the mayor's scene")
	_check(mayor.resolve("honor"), "Honest agreement remains a side path")
	mayor.shared.minute = 2880
	_check(mayor.accept_deal(), "Honest choice does not lock later opportunity")
	for brewery in Mayor.BREWERIES:
		mayor.verify_brewery(brewery)
	_check(mayor.resolve("betray"), "Final betrayal is deliberate")
	_check(mayor.reputation.data.qualified.has(Mayor.SETTLEMENT), "Explicit betrayal completes this city's extra condition")
	_check(not mayor.reputation.won(), "One region alone never wins")
	_check(mayor.buy_regulated("market", "beer"), "Stock can be sold at market after the monopoly changes")
	_check(mayor.reputation.site_status(Mayor.SETTLEMENT, "mayor_office") == "red", "Mayor publicly refuses trust")
	if failures == 0:
		print("Kunis: monopoly, five breweries, active-hours unlock, alternate outcome, local closure passed.")
	quit(failures)

func _local_evidence(mayor: Mayor) -> void:
	var city := Mayor.SETTLEMENT
	var rep := mayor.reputation
	rep.record(city, "hotel", "clerk", "unpaid_tab", "kunis-tab")
	rep.inform_circle(city, "commerce", "clerk", "kunis-tab")
	rep.record(city, "yard", "neighbor", "unpaid_tab", "kunis-tab", "rumor", "clerk")
	rep.inform_circle(city, "neighbors", "neighbor", "kunis-tab")
	rep.record(city, "taxi_stand", "driver", "broken_promise", "kunis-taxi")
	rep.record(city, "taxi_stand", "driver", "unpaid_tab", "kunis-tab", "rumor", "neighbor")
	rep.inform_circle(city, "gathering", "driver", "kunis-tab")
	rep.request_credit(city, "hotel", "clerk")

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
