extends SceneTree

const Campaign := preload("res://sim/campaign.gd")
const Missions := preload("res://sim/regional_missions.gd")
const Population := preload("res://sim/population.gd")
const Transport := preload("res://sim/transport.gd")
const Phone := preload("res://sim/phone_calls.gd")
var failures := 0


func _initialize() -> void:
	for paid in [true, false]:
		var data := {"minute": 2300, "population_seed": 2451}
		var story := Campaign.new(data)
		story.progress.intro = "passed"
		var people := Population.new(data)
		var jobs := Missions.new(story, Transport.new(data), people)
		var mum := story.ledger.balance("valentina")
		var hero := story.ledger.balance("hero")
		check(jobs.act("family","accept_family"), "mother signed")
		check(not jobs.act("family","accept_family"), "duplicate application")
		var id := str(jobs.state.family_contract)
		var loan: Dictionary = data.contracts[id]
		check(loan.borrower == "valentina" and loan.guarantor == "hero", "named parties")
		check(story.ledger.balance("hero") == hero + 20000 and story.ledger.balance("valentina") == mum, "proceeds")
		var phone := Phone.new(data)
		phone.advance(2300)
		check(phone.registry().any(func(d: Dictionary): return d.creditor == "bank" and d.amount == 23000), "real phone obligation")
		if paid:
			check(jobs.act("apartment","repair_washer"), "repair")
			check(not jobs.act("apartment","repair_washer"), "repeat repair")
			check(jobs.act("apartment","repay_family"), "repayment")
		var due := int(loan.due)
		jobs.advance_family(due)
		check(story.ledger.balance("valentina") == mum, "no early debit")
		jobs.advance_family(due + 1)
		var next_balance := mum if paid else mum - 2400
		check(story.ledger.balance("valentina") == next_balance, "mother's actual balance")
		var restored: Dictionary = JSON.parse_string(JSON.stringify(data))
		var restored_story := Campaign.new(restored)
		var current := Missions.new(restored_story, Transport.new(restored), Population.new(restored))
		current.advance_family(due+2)
		check(restored_story.ledger.balance("valentina") == next_balance, "no second debit after reload")
		if not paid:
			check(current.act("apartment", "refund_mother"), "refund in person")
			check(not current.act("apartment", "refund_mother"), "no repeat refund")
			check(restored_story.ledger.balance("valentina") == mum, "restored savings")
	print("FAMILY_LOAN failures ", failures)
	quit(int(failures > 0))


func check(ok: bool, title: String) -> void:
	if not ok:
		failures += 1
		push_error(title)
