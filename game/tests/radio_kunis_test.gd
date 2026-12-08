extends SceneTree
const Programme = preload("res://audio/radio_kunis/programme.gd")
const Ledger = preload("res://sim/ledger.gd")
const Phone = preload("res://sim/phone_calls.gd")
var faults := 0

func check(ok: bool, claim: String) -> void:
	if not ok:
		push_error(claim)
		faults += 1

func heard(shared: Dictionary) -> int:
	var station := Programme.new()
	var count := 0
	for i in range(Programme.STATION.data.rotation_ids.size() * 2):
		if station.next(shared).clip == "debt_greeting":
			count += 1
	return count

func _initialize() -> void:
	var test := {"minute": 480}
	var ledger := Ledger.new(test)
	var id := ledger.issue("timur", "hero", "neighbor", 700, 480)
	var phone := Phone.new(test)
	phone.advance(480)
	check(heard(test) == 0, "A loan still within term is private")
	test.minute = int(ledger.state.contracts[id].due) + 1
	phone.advance(test.minute)
	var paid: Dictionary = test.duplicate(true)
	Ledger.new(paid).repay(id, "hero", 700, paid.minute)
	check(heard(paid) == 0, "A repaid debt is never read on air")
	check(heard(test) == 1, "A principled lender requests a greeting exactly once")
	var reloaded: Dictionary = JSON.parse_string(JSON.stringify(test))
	check(heard(reloaded) == 0, "Loading does not rebroadcast the greeting")
	check(heard({}) == 0, "Normal listeners hear ordinary programming")
	print("KUNIS: ordinary shows, due date, payment, public greeting and reload; failures = ", faults)
	quit(faults)
