extends SceneTree

const Rules := preload("res://sim/city_employment.gd")
var failures := 0


func check(result: bool, meaning: String) -> void:
	if not result:
		failures += 1
		push_error(meaning)


func _initialize() -> void:
	for town: String in Rules.DATA:
		var rules := Rules.new({})
		var start: int = Rules.DATA[town].start
		var end: int = Rules.DATA[town].end
		check(not rules.advance(town,"take",start-1),town+" opens at the stated minute")
		check(rules.advance(town,"take",start),town+" opening shift")
		check(not rules.advance(town,"drop",start),town+" needs the object")
		check(rules.advance(town,"pickup",start+1),town+" drawer to player")
		var restored := Rules.new(JSON.parse_string(JSON.stringify(rules.ledger.state)))
		check(restored.advance(town,"drop",start+2),town+" resumed carry")
		var before := restored.ledger.balance("hero")
		check(restored.advance(town,"pay",start+3),town+" sign for receipt")
		check(restored.ledger.balance("hero")==before+int(Rules.DATA[town].pay),town+" pay")
		check(not restored.advance(town,"pay",start+3) and not restored.advance(town,"take",start+3),town+" no duplicate pay")
		check(not restored.advance(town,"take",start+1440),town+" Saturday closed")
		check(restored.advance(town,"take",start+4320),town+" returning on Monday")
		check(restored.update(end+4320) and restored.state.order.is_empty(),town+" order expires at closing")
	print("City employers: five working weeks, order, saved goods and one payment per day; failures = ", failures)
	quit(failures)
