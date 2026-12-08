extends SceneTree

const Campaign = preload("res://sim/campaign.gd")
const Ledger = preload("res://sim/ledger.gd")

var failures: int

func _initialize() -> void:
	_first_morning()
	_mfo_charges()
	_lawyer_guarantees()
	_work_ending()
	_departure(true)
	_departure(false)
	_settled_ending()
	if failures == 0:
		print("Campaign and ledger: 7 scenarios passed.")
	quit(failures)

func _check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)

func _first_morning() -> void:
	var employed := Campaign.new({})
	employed.advance(Campaign.FIRST_DEADLINE)
	_check(employed.progress.ending == "month_employee", "Keeping the job and money gives intro failure")
	_check("уйти со смены скорой" in employed.intro_line(), "Intro explains unfulfilled conditions")
	var still_employed := Campaign.new({})
	still_employed.apply("break_shift")
	still_employed.ledger.issue("lida", "hero", "neighbor", 500, 900)
	still_employed.record_distrust("lida", "Не вернул ключ", "lida")
	still_employed.advance(Campaign.FIRST_DEADLINE)
	_check(still_employed.progress.employed and still_employed.progress.intro == "failed", "Disrupting a shift while still employed cannot pass the prologue")
	var dismissed := Campaign.new({})
	dismissed.advance(660)
	_check(not dismissed.apply("talk_boss"), "Cannot get dismissed before second missed call")
	dismissed.advance(900)
	_check(dismissed.apply("talk_boss"), "Two missed calls and a talk enables dismissal")
	_check(dismissed.progress.job_decision.source == "ambulance_chief", "Firing retains the decision source")
	_check(not dismissed.intro_requirements().obligation, "Job loss does not simulate a debt")
	dismissed.ledger.issue("lida", "hero", "neighbor", 500, 900)
	_check(dismissed.record_distrust("lida", "Не вернул ключ", "lida"), "Independent durable decision recorded")
	_check(dismissed.intro_requirements().values().count(true) == 3, "All three steps are evaluated separately")
	dismissed.advance(Campaign.FIRST_DEADLINE - 1)
	_check(dismissed.progress.intro == "active", "Nothing ends before next morning")
	dismissed.advance(Campaign.FIRST_DEADLINE)
	_check(dismissed.progress.intro == "passed", "A real obligation, distrust and job loss pass")
	_check(dismissed.state.day == 2 and dismissed.ledger.balance("hero") == 100500, "Unspent starting money carries into day two")
	var spent := Campaign.new({})
	_check(spent.apply("leave_job", "kick") and spent.progress.job_decision.outcome == "kick", "Kicked driver stores that specific outcome")
	spent.apply("treat_guests", "do_poluchki")
	spent.advance(Campaign.FIRST_DEADLINE)
	_check(spent.progress.intro == "failed", "Being broke cannot substitute for an obligation or distrust")

func _mfo_charges() -> void:
	var ledger := Ledger.new({})
	var id := ledger.issue("mfo", "hero", "mfo", 4000, 0)
	_check(ledger.amount_due(id, 1439) == 4000, "No interest before full day")
	_check(ledger.amount_due(id, 1440) == 6000, "First full day adds fifty percent")
	_check(ledger.repay(id, "hero", 3000, 1440) == 3000, "Partial repayment succeeds")
	_check(ledger.amount_due(id, 1440) == 3000, "Interest paid first")
	ledger = Ledger.new(JSON.parse_string(JSON.stringify(ledger.state)))
	_check(ledger.amount_due(id, 2880) == 4500, "Interest restarts from remaining principal")
	_check(ledger.amount_due(id, 2880) == 4500, "Same timestamp cannot charge twice")
	_check(ledger.promise_services(id, 2880), "Eligible MFO contract is restructured")
	_check(ledger.amount_due(id, 7200) == 4500, "Restructuring freezes charges")
	_check(ledger.complete_service(id, "inventory", 7200), "First specific service accepted")
	_check(not ledger.complete_service(id, "inventory", 7200), "One service cannot count twice")
	_check(ledger.complete_service(id, "delivery", 7210), "Second specific service accepted")
	_check(ledger.amount_due(id, 7210) == 0, "Restructuring terms fulfilled")

func _lawyer_guarantees() -> void:
	var ledger := Ledger.new({})
	_check(ledger.issue("bank", "hero", "bank", 20000, 0).is_empty(), "Bank requires history or consent")
	for minute in [0, 10]:
		var loan := ledger.issue("lida", "hero", "neighbor", 500, minute)
		_check(ledger.repay(loan, "timur", 500, minute + 1) == 500, "Friend covers a payment from their wallet")
	_check(ledger.balance("timur") == 17000, "Two repayments debited the friend")
	var own := ledger.issue("bank", "hero", "bank", 20000, 20)
	var mfo := ledger.issue("mfo", "hero", "mfo", 2000, 20)
	var guaranteed := ledger.issue("bank", "hero", "bank", 20000, 20,
		{"guarantor": "valentina", "consent": true})
	var mother := ledger.issue("bank", "valentina", "bank", 20000, 20,
		{"guarantor": "hero", "consent": true})
	var private := ledger.issue("lida", "hero", "neighbor", 500, 20)
	var secured := ledger.issue("bank", "hero", "bank", 20000, 20, {"collateral": "moped"})
	_check(ledger.discharge_personal_bank(20) == [own], "Lawyer clears only personal unsecured bank loans")
	for id in [mfo, guaranteed, mother, private, secured]:
		_check(ledger.amount_due(id, 20) > 0, "Other obligations survive consultation")

func _passed_campaign() -> Campaign:
	var campaign := Campaign.new({})
	campaign.apply("leave_job")
	campaign.record_distrust("lida", "Не дождался обещанного", "lida")
	var loan := campaign.ledger.issue("lida", "hero", "neighbor", 500, Campaign.FIRST_MORNING)
	campaign.ledger.repay(loan, "hero", 500, Campaign.FIRST_MORNING)
	campaign.apply("treat_guests", "do_poluchki")
	campaign.advance(Campaign.FIRST_DEADLINE)
	return campaign

func _work_ending() -> void:
	var campaign := _passed_campaign()
	for index in range(4):
		campaign.advance(Campaign.FIRST_DEADLINE + index * 1440)
		_check(campaign.finish_shift("taxi", "shift-%d" % index), "Consecutive paid shift recorded")
		_check(not campaign.finish_shift("taxi", "shift-%d" % index), "Repeated shift receipt is harmless")
	_check(campaign.ending_title() == "Нормальный человек", "Four consecutive shifts in one profession trigger the ending")
	_check(campaign.ledger.balance("hero") == 2800, "Four shifts were paid")

func _regional_campaign() -> Campaign:
	var campaign := _passed_campaign()
	campaign.apply("meet", "sanya")
	campaign.apply("meet", "timur")
	campaign.apply("meet", "lida")
	_check(not campaign.complete_mission("m03", "deal"), "M03 requires an obligation")
	var loan := campaign.ledger.issue("lida", "hero", "neighbor", 500, Campaign.FIRST_DEADLINE)
	_check(campaign.complete_mission("m03", "deal"), "M03 opens with two contacts and a loan")
	campaign.ledger.repay(loan, "hero", 500, Campaign.FIRST_DEADLINE)
	for mission in ["m04", "m06", "m07", "m08", "m10"]:
		_check(campaign.complete_mission(mission, "deal"), "Mission follows its prerequisites")
	campaign.use_resource("sanya", "car")
	campaign.use_resource("lida", "dinner")
	campaign.use_resource("timur", "delivery")
	_check(not campaign.use_resource("timur", "delivery"), "One resource contributes reputation only once")
	return campaign

func _departure(clean: bool) -> void:
	var campaign := _regional_campaign()
	for fund in ["jobs", "bank"]:
		campaign.ledger.transfer(fund, "hero", 50000, "test_funds")
	_check(not campaign.can_board(), "Can't board before payment")
	_check(campaign.apply("dock_payment"), "Package accepts first half")
	_check(campaign.apply("dock_payment"), "Package accepts remaining half")
	_check(not campaign.apply("dock_payment"), "Paid package doesn't charge again")
	_check(campaign.apply("board"), "Paid package and reputation let hero board")
	if not clean:
		campaign.apply("captured")
	_check(campaign.apply("horn"), "Player triggers departure personally")
	_check(campaign.progress.sailed and campaign.ending_title() == "", "Departure has no victory title")

func _settled_ending() -> void:
	var campaign := _regional_campaign()
	_check(not campaign.apply("family_dinner"), "Family dinner needs own money")
	campaign.ledger.transfer("jobs", "hero", 25000, "test_funds")
	_check(campaign.apply("family_dinner"), "Family dinner available with no debts and funds")
	_check(campaign.progress.family_visited and campaign.ending_title() == "", "Family dinner has no victory title")
