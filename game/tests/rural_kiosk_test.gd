extends SceneTree

const Business := preload("res://sim/rural_kiosk.gd")
const Campaign := preload("res://sim/campaign.gd")
const Population := preload("res://sim/population.gd")
const Phone := preload("res://sim/phone_calls.gd")


class Fixture:
	extends RefCounted
	var campaign
	var population

	func _init(shared):
		campaign = Campaign.new(shared)
		population = Population.new(shared)


var failures := 0


func check(got: bool, label: String):
	print("PASS " if got else "FAIL ", label)
	if not got:
		failures += 1


func _initialize():
	var shared := {}
	var host := Fixture.new(shared)
	var kiosk := Business.new(host)
	var ledger = host.campaign.ledger
	var original: int = ledger.balance("hero")
	check(
		not kiosk.buy(400) and kiosk.buy(602) and not kiosk.buy(602),
		"Only one purchase during opening hours"
	)
	check(
		ledger.balance("hero") == original - Business.PURCHASE,
		"Business paid for with player's money"
	)
	check(kiosk.restock(605) and kiosk.state.stock == 12, "Paid stock delivery")
	check(
		not kiosk.restock(1050) and not kiosk.serve(605), "Wholesale hours and physical preparation"
	)
	check(
		kiosk.wrap_order(605) and not kiosk.wrap_order(606),
		"A single portion actually leaves stock"
	)
	var visit: Dictionary = Business.guest(kiosk.state, 606)
	var initial_wallet: int = host.population.people[visit.id].wallet
	check(
		kiosk.serve(606) and not kiosk.serve(606) and kiosk.state.stock == 11,
		"One serving per customer"
	)
	check(
		ledger.balance(visit.id) == initial_wallet - 210 and ledger.balance(Business.TILL) == 210,
		"Named resident paid from personal wallet"
	)
	check(
		kiosk.withdraw(608) == 210 and kiosk.withdraw(608) == 0, "Only till income can be withdrawn"
	)
	check(kiosk.hire(612) and not kiosk.hire(613), "Single named employee and shift")
	var id: String = kiosk.state.shift.contract
	var worker: String = kiosk.state.worker
	check(
		shared.contracts[id].lender == worker and shared.contracts[id].due == 1140,
		"Existing ledger owns wage and deadline"
	)
	var phone := Phone.new(shared)
	phone.advance(614)
	check(
		(
			phone.state.contacts[worker].name == host.population.people[worker].name
			and shared.npc_phone_contacts[worker].has("hero")
		),
		"Wage exchanged actual employee numbers"
	)
	kiosk.tick(673)
	check(
		ledger.balance(Business.TILL) == 420 and kiosk.state.stock == 9,
		"Shift serves two named visitors without owner"
	)
	shared = JSON.parse_string(JSON.stringify(shared))
	host = Fixture.new(shared)
	kiosk = Business.new(host)
	ledger = host.campaign.ledger
	kiosk.tick(673)
	check(
		kiosk.state.stock == 9 and ledger.balance(Business.TILL) == 420,
		"A reloaded shift cannot pay the same receipt again"
	)
	check(kiosk.withhold(674) and not kiosk.withhold(675), "Wage can be withheld once")
	check(
		(
			kiosk.state.shift.status == "cheated"
			and ledger.amount_due(id, 675) == 360
			and host.campaign.progress.distrust.has(worker)
		),
		"Refusing leaves one real debt and distrust"
	)
	check(
		(
			Business.worker_at(kiosk.state, 1440 + 740)
			and host.population.at(1440 + 740, worker).place == Business.SITE
		),
		"On Saturday the same person returns to the kiosk"
	)
	check(
		kiosk.pay(1440 + 740, true) and ledger.balance(Business.TILL) == 60,
		"Later cash payment settles wage from the till"
	)
	check(
		not kiosk.hire(1440 + 790) and shared.street_contacts[worker].kiosk_wage == id,
		"After payment worker still remembers and declines a new shift"
	)
	check(
		Business.opens(1440) == 2160 and not Business.supplier_open(1440 + 990),
		"Weekend service and supplier have different hours"
	)
	print("RURAL KIOSK ", failures)
	quit(failures)
