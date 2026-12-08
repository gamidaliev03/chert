extends SceneTree

const Phone = preload("res://sim/phone_calls.gd")
const Ledger = preload("res://sim/ledger.gd")
const Dinner = preload("res://sim/dinner.gd")

var failures: int

func _initialize() -> void:
	_queue()
	_search()
	_dinner_payment()
	if failures == 0:
		print("Phone calls: contact registry, independent reminders, queue, search leads and restaurant repayment passed.")
	quit(failures)

func _check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)

func _queue() -> void:
	var data: Dictionary = {}
	var ledger := Ledger.new(data)
	var lida := ledger.issue("lida", "hero", "neighbor", 700, 0, {"site": "do_poluchki"})
	var timur := ledger.issue("timur", "hero", "neighbor", 500, 0)
	var phone := Phone.new(data)
	phone.advance(1)
	_check(phone.contacts().size() == 2, "Real debts add matching contacts at creation")
	_check(data.npc_phone_contacts.lida.has("hero"), "Both sides receive each other's identity reference")
	phone.advance(2820)
	_check(phone.notifications().size() == 2 and phone.active().reminder, "Each obligation sends a pre-deadline notification and reminder call")
	phone.advance(2880)
	_check(phone.active().obligation == lida and phone.queued().size() == 1, "One call rings while second waits")
	_check(phone.registry()[0].misses == 0, "Ignoring a reminder does not start a search or defer the deadline call")
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(data))
	phone = Phone.new(snapshot)
	phone.advance(2881)
	_check(phone.active().obligation == lida, "Active call survives reload")
	var first := phone.answer()
	_check(first.result == "answered" and first.obligation == lida, "Answer applies to the first creditor")
	_check(phone.active().obligation == timur and phone.queued().is_empty(), "Second call only rings when first ends")
	var second := phone.reject()
	_check(second.next_call == 2926, "Reject sets a shorter independent retry")
	_check(phone.active().is_empty() and phone.history().size() == 3, "Outcome history keeps the reminder and both actions")
	phone.advance(2926)
	_check(phone.active().obligation == timur, "A different lender's reply does not postpone this one")
	var second_quarter := phone.answer("quarter")
	_check(second_quarter.balance == 375 and phone.ledger.amount_due(lida, 2926) == 700, "Quarter payment affects its own contract")
	_check(phone.notifications().size() == 2, "Repeated scans do not duplicate reminders")

func _search() -> void:
	var data: Dictionary = {}
	var ledger := Ledger.new(data)
	var loan := ledger.issue("timur", "hero", "neighbor", 500, 0)
	var phone := Phone.new(data)
	phone.advance(2880)
	phone.advance(2892)
	_check(phone.history().back().result == "ignored", "Letting call ring out is logged as ignore")
	phone.advance(2982)
	_check(phone.active().obligation == loan, "Second due call sounds")
	phone.ignore()
	_check(phone.searches()[0].phase == "no_lead" and phone.searches()[0].place == "", "Creditor has no magic address after missed calls")
	phone.remember_where("timur", "brod_market", "sanya", "last_seen")
	phone.advance(2983)
	_check(phone.searches()[0].phase == "en_route" and phone.searches()[0].source == "sanya", "Creditor acts on a recorded last sighting")
	phone.advance(3008)
	_check(phone.searches()[0].phase == "checking", "Creditor searches the known site")
	phone.advance(3043)
	_check(phone.searches()[0].phase == "lost", "Expired search falls cold without discovering the player")
	phone.remember_where("timur", "garden_house", "timur", "home")
	phone.advance(3044)
	_check(phone.searches()[0].place == "garden_house" and phone.searches()[0].phase == "en_route", "New source can change the semantic destination")
	phone.remember_where("timur", "brod", "timur", "last_seen", [1.85, 0.04, 186.5])
	var saved: Dictionary = JSON.parse_string(JSON.stringify(data))
	phone = Phone.new(saved)
	phone.advance(3045)
	_check(phone.searches()[0].get("at", []) == [1.85, 0.04, 186.5], "An exact street sighting survives reload alongside a known home address")

func _dinner_payment() -> void:
	var dinner := Dinner.new()
	dinner.state.minute = 600
	dinner.apply("visit")
	dinner.apply("seat")
	dinner.apply("order", "cutlet")
	dinner.apply("serve")
	dinner.apply("leave", "refused")
	var phone := Phone.new(dinner.state)
	phone.advance(601)
	_check(phone.registry()[0].amount == 480 and phone.registry()[0].kind == "restaurant", "Open dinner debt appears immediately")
	phone.advance(3480)
	_check(phone.active().creditor == "lida" and phone.active().amount == 480, "Restaurant calls about its actual debt")
	var quarter := phone.answer("quarter")
	_check(int(quarter.balance) == 360 and int(dinner.state.debt) == 360, "Phone partial payment updates restaurant state")
	_check(dinner.apply("repay"), "Remaining 360 can be paid at the venue")
	phone.advance(3481)
	_check(phone.registry()[0].amount == 0 and phone.contacts().size() == 1, "Closed debt leaves contact and history")
