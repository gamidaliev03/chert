extends SceneTree

const Accounts := preload("res://sim/unpaid/accounts.gd")
const Fame := preload("res://sim/infamy.gd")
const Calls := preload("res://sim/taxi_calls.gd")
const Phone := preload("res://sim/phone_calls.gd")
const Wire := preload("res://sim/street_wire.gd")
const STOPS := ["brod_market", "brod_pier"]
const ROUTE := [{"id":"brod_pier", "outbound":true, "return_route":true}]
var errors := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		push_error(what)


func _ticket(data: Dictionary, arrival := true, defer := true) -> Dictionary:
	var ride := Calls.new(data)
	_check(not ride.buy(STOPS[0], STOPS[1], STOPS, ROUTE, Calls.CHARACTER_DRIVER, false, arrival).is_empty(), "Taxi booked")
	_check(not ride.ride(STOPS[0]).is_empty(), "Taxi boarded")
	return ride.resolution(STOPS[1], defer)


func _initialize() -> void:
	var legacy := {"minute":581, "card":3166, "cash":56, "campaign":{"intro":"passed"}}
	var f := Fame.new(legacy)
	var desk := Accounts.new(f)
	_check(desk.ready("taxi") and desk.ready("garage"), "Legacy save needs no new fields")
	var paid := _ticket(legacy, false, false)
	_check(f.ledger.balance("hero") == 2902 and legacy.transfers.size() == 1, "Prepaid trip has a single transfer")
	_check(desk.start_taxi(paid, 0.).is_empty(), "Cannot escape from a prepaid trip")
	var ordinary := _ticket(legacy, true, false)
	_check(desk.start_taxi(ordinary, 0.).is_empty(), "Cannot escape after payment at arrival")
	var promised := _ticket(legacy)
	_check(f.ledger.repay(promised.contract, "hero", Calls.FARE, f.now()) == Calls.FARE, "An honest taxi tab remains payable")
	_check(not f.has("walkout/taxi") and f.ledger.balance("hero") == 2262, "The honest fare creates no incident")
	var booking := _ticket(legacy)
	var id := desk.start_taxi(booking, 1.25)
	_check(id == booking.contract and not id.is_empty(), "Uses the real fare contract")
	_check(desk.start_taxi(booking, 1.25).is_empty() and desk.start_work("private", "brakes", 2800).is_empty(), "Only one chase at a time")
	desk.remember(["rita", "rita", "hero", "driver_kostya", "lekha"], Vector3(15., 0., 63.))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(legacy))
	_check(Accounts.Rules.valid(saved), "Import accepts a real pending bill")
	var malformed := saved.duplicate(true)
	malformed.infamy.story.unpaid.running = "contract-000000"
	_check(not Accounts.Rules.valid(malformed), "Import rejects a broken pending ticket")
	malformed = saved.duplicate(true)
	malformed.contracts[id].walkout.yaw = "not-a-heading"
	_check(not Accounts.Rules.valid(malformed), "Import rejects a corrupted heading")
	malformed = saved.duplicate(true)
	malformed.contracts[id].walkout.parked = [2., 10., "street", 0.]
	_check(not Accounts.Rules.valid(malformed), "Import rejects an invalid taxi transform")
	f = Fame.new(saved)
	desk = Accounts.new(f)
	_check(desk.contract("running").id == id and desk.outstanding("running") == 320, "Checkout survives reload")
	var outcome := desk.resolve(id, "escaped")
	_check(outcome.balance == 320 and outcome.paid == 0 and f.ledger.balance("hero") == 2262, "Escape keeps a single debt and no fake sale")
	_check(desk.resolve(id, "caught").is_empty() and desk.start_taxi(booking, 0.).is_empty(), "Cannot run twice on an existing fare")
	_check(f.book.acts["walkout/taxi"].seen == ["rita","lekha"] and f.book.acts["walkout/taxi"].bill == id, "Direct witnesses and existing claim")
	_check(desk.refuse("taxi") and not desk.refuse("taxi"), "One refusal per site")
	saved.minute += 4
	_check(Wire.new(saved).reaction("rita","market",true).get("why") == "witness", "Direct memory circulates")
	var original_currency: int = f.book.currency
	_check(f.ledger.repay(id, "hero", 42, f.now()) == 42 and desk.outstanding("taxi") == 278, "Phone payment exact remainder")
	_check(not f.book.acts["walkout/taxi"].back and not desk.ready("taxi"), "Partial payment does not remove claim")
	_check(desk.pay("taxi", id) == 278 and desk.pay("taxi", id) == 0 and desk.ready("taxi"), "Clearing and retry")
	_check(f.book.acts["walkout/taxi"].back and not f.claims().has("driver_kostya"), "Cleared phone debt releases claim")
	var again := desk.start_taxi(_ticket(saved), -.6)
	_check(desk.pay("taxi", id) == 0 and again != id, "Stale checkout cannot settle a later trip")
	_check(desk.resolve(again,"caught").paid == 320 and f.book.currency == original_currency and f.book.acts["walkout/taxi"].back, "Caught after rebooking, no farming")
	var own := desk.start_work("private", "brakes", 2800)
	saved.fleet_repairs = {"private":{"work_order":own, "brakes":true}}
	_check(not own.is_empty() and desk.start_work("private", "brakes",2800).is_empty(), "Private service creates one bill")
	outcome = desk.resolve(own, "caught")
	_check(outcome.paid == 1622 and outcome.balance == 1178 and f.ledger.balance("hero") == 0, "Caught with insufficient funds, debt persists")
	_check(not saved.fleet_repairs.private.has("last_receipt") and not desk.ready("garage"), "No imaginary receipt")
	var phone := Phone.new(saved)
	phone.advance(f.now())
	var open := phone.registry().filter(func(entry:Dictionary): return entry.amount > 0)
	_check(open.size() == 1 and open[0].name == "Бродский авторемонт" and open[0].amount == 1178 and int(open[0].due) == f.now()+90, "Phone registry, contacts and earlier deadline")
	_check(desk.pay("garage", own) == 0 and desk.refuse("garage"), "Garage refuses more work")
	_check(f.ledger.transfer("jobs","hero",12000,"shift"), "Regular income")
	_check(f.ledger.repay(own, "hero", 1178, f.now()) == 1178, "External settlement")
	_check(saved.fleet_repairs.private.last_receipt.paid == 2800 and desk.ready("garage") and f.book.acts["walkout/garage"].back, "Single receipt on final payment")
	var price := f.crash("cherry", "sanya", 0, 7)
	var dent: String = f.car("cherry").bill
	var n: int = saved.contracts.size()
	_check(desk.start_work("mint", "repair", price, dent).is_empty(), "Do not cross invoices between vehicles")
	_check(desk.start_work("cherry", "repair", price, dent) == dent and saved.contracts.size() == n, "Friend's car uses the original bill")
	saved.fleet_repairs.cherry = {"work_order":dent, "damage":0}
	_check(desk.resolve(dent, "escaped").balance == price and f.liability() == price, "No double liability")
	var second := f.crash("cherry", "sanya", 0, 5)
	_check(f.garage_bill("cherry") == second and f.liability() == price+second and desk.outstanding("garage") == price, "Another dent stays separate")
	_check(desk.pay("garage", dent) == price and not f.book.acts["scratch/cherry"].back, "Payment of the previous repair cannot clear a later crash")
	_check(Fame.valid(f.book) and Accounts.Rules.valid(saved), "Infamy data remains valid")
	_check(desk.start_work("sedan", "brakes", 2800).is_empty(), "No private upgrades for borrowed cars")
	var backup := desk.start_work("sedan", "repair", 180)
	var cash: int = f.ledger.balance("hero")
	_check(desk.resolve(backup,"deferred").balance == 180 and f.ledger.balance("hero") == cash, "A closed doorway cannot force a charge")
	_check(desk.pay("garage", backup) == 180 and desk.ready("garage"), "Deferred bill accepts a real payment")
	print("UNPAID_ACCOUNTS ",errors)
	quit(errors)
