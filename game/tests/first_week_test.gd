extends SceneTree

const Campaign = preload("res://sim/campaign.gd")
const Population = preload("res://sim/population.gd")
const Week = preload("res://sim/first_week.gd")

var failures: int

func _initialize() -> void:
	_rita_savings()
	_hunger()
	_company_and_statements()
	_meeting()
	if failures == 0:
		print("First week: timed hunger, company/ownership/testimonies and independent creditors passed.")
	quit(failures)

func _check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)

func _week() -> Week:
	var campaign := Campaign.new({})
	campaign.apply("leave_job", "kick")
	campaign.ledger.issue("lida", "hero", "neighbor", 500, Campaign.FIRST_MORNING)
	campaign.record_distrust("lida", "Был открытый счёт", "lida")
	campaign.advance(Campaign.FIRST_DEADLINE)
	return Week.new(campaign, Population.new(campaign.state))

func _load(week: Week) -> Week:
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(week.campaign.state))
	return Week.new(Campaign.new(snapshot), Population.new(snapshot))

func _hunger() -> void:
	var week := _week()
	var day_two := Campaign.FIRST_DEADLINE
	week.advance(day_two)
	_check(week.satiety() == 1.0, "Starts first playable week fed")
	week.campaign.advance(day_two + 6 * 1440)
	week.advance(day_two + 6 * 1440)
	_check(week.state.food_minutes == 1440 and not week.meal_warning().is_empty(), "Six days leaves a day's hunger warning")
	var loaded := _load(week)
	loaded.advance(day_two + 10079)
	_check(loaded.state.food_minutes == 1 and loaded.stamina_recovery() == 1.0, "No hunger penalty before 168 hours")
	loaded.advance(day_two + 10080)
	_check(loaded.satiety() == 0.0 and loaded.stamina_recovery() < 1.0, "Satiety empties on exact deadline across restore")
	loaded.campaign.advance(day_two + 10080)
	_check(loaded.eat("sandwich") and loaded.state.food_minutes == 720, "Sandwich restores half a day")
	_check(loaded.eat("meal") and loaded.state.food_minutes == 3600, "Hot lunch replenishes two days")

func _company_and_statements() -> void:
	var week := _week()
	var initial := week.campaign.ledger.balance("hero")
	_check(week.act("taxi_stand", "taxi_shift", "first-ride"), "Taxi shift pays once")
	_check(week.campaign.ledger.balance("hero") - initial == 700, "Taxi shift pays 700")
	_check(week.act("fairground", "take_magnet"), "Magnet can be rescued before meeting the group")
	_check(not week.act("fairground", "take_magnet"), "Quest prop is unique")
	for person in ["rita", "lekha"]:
		_check(week.act("food_court", "meet", person), "Friend recognizes the hero after separate introductions")
	_check(not week.act("food_court", "company_favor", "load-a"), "An incomplete group cannot work this route")
	for person in ["sanya", "driver_kostya"]:
		_check(week.act("taxi_stand", "meet", person), "Other group members join individually")
	_check(week.act("food_court", "company_favor", "load-a"), "Company favor is registered")
	_check(week.act("food_court", "company_share", "keep_rita_share"), "Skimming Rita's share is an actual choice and transaction")
	_check(week.state.trust.rita < 0 and not week.act("food_court", "bag_request"), "Lekha withholds the bag when Rita was shorted")
	_check(week.act("food_court", "bag_request", "deposit"), "Deposit secures the bag with trust damaged")
	_check(week.items().bag.owner == "lekha" and week.items().bag.holder == "hero", "Owner and holder of the bag differ")
	_check(week.act("taxi_stand", "take_car", "borrow"), "Known driver lends keys")
	var before_trip := week.campaign.ledger.balance("hero")
	for id in ["jacket", "sweater", "groceries", "tea"]:
		_check(week.act("store", "buy_goods", id), "Each item transfers from the shop to player exactly once")
		_check(not week.act("store", "buy_goods", id), "A sold item cannot be bought twice")
		var window: String = Week.ITEMS[id].window
		_check(week.act(window, "sell_goods", id), "Correct lobby window accepts its item")
	_check(week.act("pawnshop", "company_settlement", "fair"), "Payout shares can be reconciled")
	_check(week.campaign.ledger.balance("hero") - before_trip == 1620, "Prepared company trip yields more than two taxi shifts")
	_check(week.act("pawnshop", "absent_cargo"), "If no store incident, company can still face a report at receiving")
	var silence := _load(week)
	var names := _load(week)
	var trust_before := int(week.state.trust.rita)
	_check(silence.police_statement("silent") and not silence.summon("rita", true), "Silence creates no named summons")
	_check(silence.state.trust.rita == trust_before, "Rita hears nothing in the silent outcome")
	_check(names.police_statement("name_everyone") and names.state.statements[0].named.size() == 4, "Statement remembers named people and source")
	_check(names.state.statements[0].checks.is_empty(), "Naming people does not verify the claim")
	_check(names.verify_statement("sanya", "rita", true), "A separate witness can be recorded")
	_check(names.state.trust.rita == trust_before, "Statements don't change NPC knowledge by themselves")
	_check(names.summon("rita", true) and int(names.state.trust.rita) < trust_before, "Telling Rita the detail changes her trust")
	_check(not names.state.bag_revoked, "Lekha is uninformed until he is called")
	_check(names.summon("lekha", true) and names.state.bag_revoked and names.items().bag.holder == "lekha", "Informed Lekha recalls the bag")
	_check(names.summon("driver_kostya", true) and names.state.keys_revoked, "Informed driver revokes the keys")

func _meeting() -> void:
	var week := _week()
	var first: String
	for contract in week.campaign.ledger.state.contracts.values():
		first = contract.id
	var second := week.campaign.ledger.issue("timur", "hero", "business", 5000, Campaign.FIRST_DEADLINE)
	var evening := 4 * 1440 + 1200
	week.campaign.advance(evening)
	week.remember_address("lida")
	_check(week.creditor_plan(evening).is_empty(), "Independent lenders don't coordinate automatically")
	_check(week.introduce_creditors("lida", "timur", "phone"), "A real communication channel can be recorded")
	var meeting := week.creditor_plan(evening)
	_check(meeting.first == first and meeting.second == second, "Known address and link schedule two separate contracts")
	var other_total := week.campaign.ledger.amount_due(second, evening)
	_check(not week.pay_creditor(second, 200), "Second lender has not arrived yet")
	_check(week.pay_creditor(first, 200) and week.campaign.ledger.amount_due(first, evening) == 300, "Partial payment affects only first contract")
	_check(week.campaign.ledger.amount_due(second, evening) == other_total, "The other promise remains intact")
	week.campaign.advance(evening + 15)
	_check(week.resolve_meeting("separated", "timur"), "Both witnesses remember intervention")
	_check(week.creditor_plan(evening + 15).is_empty(), "Completed meeting doesn't restart immediately")


func _rita_savings() -> void:
	var week := _week()
	var ledger := week.campaign.ledger
	_check(ledger.balance("rita") == Week.RITA_SAVINGS, "Rita starts with her own savings")
	ledger.state.wallets.erase("rita")
	week.state.erase("rita_savings_recorded")
	ledger.transfer("delivery", "rita", 400, "loading_share")
	var restored := _load(week)
	_check(restored.campaign.ledger.balance("rita") == 3000, "Legacy fair share is added to Rita's initial savings")
	var debt := restored.campaign.ledger.issue("rita", "hero", "neighbor", 500, Campaign.FIRST_DEADLINE)
	_check(not debt.is_empty() and _load(restored).campaign.ledger.balance("rita") == 2500, "Loan and migration survive reload without minting another balance")
