extends SceneTree

const Routine := preload("res://sim/routine.gd")
const Ledger := preload("res://sim/ledger.gd")

var failed := false


func _initialize() -> void:
	_boundaries()
	_check_again()
	_once()
	_separate_sources()
	_bearing()
	if not failed:
		print("Быт и приставы: 5 сценариев прошли.")
	quit(1 if failed else 0)


func _boundaries() -> void:
	for balance in [999999, 1000000, 1000001]:
		var state := {"debt": balance}
		var routine := Routine.new(state)
		routine.advance(480)
		_check(routine.body.visit.is_empty() == (balance <= 1000000), "Неверный порог для %d ₽" % balance)


func _check_again() -> void:
	var state := {"debt": 1000001}
	var routine := Routine.new(state)
	routine.advance(480)
	var copy: Dictionary = JSON.parse_string(JSON.stringify(state))
	var restored := Routine.new(copy)
	_check(int(restored.body.visit.until) == 1200, "В сохранении пропал конец окна")
	copy.debt = 1000000
	var result := restored.home_arrival(1082)
	_check(result.get("status") == "cancelled" and result.get("enforced") == 0, "Сумму надо проверить заново")


func _once() -> void:
	var state := {"debt": 1000000, "cash": 0, "card": 0}
	var ledger := Ledger.new(state)
	var id := ledger.issue("mfo", "hero", "mfo", 2000, 0)
	state.cash = 850
	var routine := Routine.new(state)
	routine.advance(2160)
	_check(routine.home_arrival(2519).is_empty(), "Взыскание до начала окна")
	var result := routine.home_arrival(2520)
	_check(result.get("status") == "caught" and result.get("enforced") == 850, "Не прошло частичное взыскание")
	var after: int = ledger.amount_due(id, 2520)
	_check(routine.home_arrival(2521).is_empty() and ledger.amount_due(id, 2521) == after, "Повторное взыскание")


func _separate_sources() -> void:
	var routine := Routine.new({"minute": 0})
	routine.advance(1800)
	_check(routine.refuses_credit(), "При сильном запахе заём должен быть закрыт")
	routine.apply("shower")
	_check(float(routine.body.skin) == 0.0 and float(routine.body.mouth) > 70.0, "Душ не должен чистить зубы")
	routine.apply("brush")
	routine.apply("clothes")
	_check(not routine.refuses_credit(), "Уход за собой должен восстановить доступ к займу")


func _bearing() -> void:
	var shared := {"minute": 480}
	var routine := Routine.new(shared)
	routine.apply("wine")
	routine.apply("wine")
	_check(routine.bearing() == "Шатает" and routine.refuses_credit(), "Два бокала меняют походку и реакцию")
	routine.apply("shower")
	routine.apply("brush")
	_check(routine.body.intoxication == 68, "Душ и зубы не убирают опьянение")
	routine = Routine.new(JSON.parse_string(JSON.stringify(shared)))
	routine.advance(700)
	_check(routine.body.intoxication == 0 and routine.body.alcohol > 0, "После загрузки трезвеет раньше, чем проходит перегар")
	routine.apply("smoke")
	_check(routine.body.intoxication == 0 and routine.body.mouth >= 20, "Табак меняет запах, не походку")


func _check(condition: bool, issue: String) -> void:
	if not condition:
		failed = true
		push_error(issue)
