extends SceneTree

const Dinner = preload("res://sim/dinner.gd")

var failures: int

func _initialize() -> void:
	_self_payment()
	_agreed_payment()
	_walkout(false)
	_walkout(true)
	_cancel_before_serving()
	_split_payment()
	_jacket_follow()
	_jacket_stay()
	_tea()
	if failures == 0:
		print("Dinner: 9 checks passed (4 outcomes, cancellation, split payment, jacket/bus, tea).")
	quit(failures)

func _check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)

func _served() -> RefCounted:
	var dinner := Dinner.new()
	_check(dinner.apply("visit"), "Entrance registers a visit")
	_check(not dinner.apply("order", "soup"), "Cannot order before seating")
	_check(dinner.apply("seat"), "Seat can be reserved and occupied")
	_check(not dinner.apply("seat"), "Seat cannot be occupied twice")
	_check(not dinner.apply("order", "unknown"), "Invalid menu item is rejected")
	_check(dinner.apply("order", "soup"), "Soup added to the bill")
	_check(dinner.apply("order", "cutlet"), "Cutlet added to the bill")
	_check(dinner.state.total == 830, "Bill includes each item")
	_check(dinner.apply("serve"), "Order delivered")
	_check(dinner.apply("eat"), "Meal eaten")
	_check(not dinner.apply("next_day"), "Cannot sleep at the table")
	return dinner

func _reload_overnight(dinner: RefCounted) -> RefCounted:
	_check(dinner.apply("next_day"), "Day advances outside the restaurant")
	var loaded := Dinner.new()
	loaded.state = JSON.parse_string(JSON.stringify(dinner.state))
	_check(loaded.state.day == 2, "Day survives JSON save")
	_check(loaded.apply("visit"), "Guest returns through the entrance")
	_check(loaded.state.visits == 2, "Second visit has its own count")
	return loaded

func _self_payment() -> void:
	var dinner: RefCounted = _served()
	_check(dinner.apply("pay"), "Hero pays")
	_check(not dinner.apply("pay"), "Already paid bill cannot be charged again")
	_check(dinner.apply("leave"), "Guest leaves")
	dinner = _reload_overnight(dinner)
	_check(dinner.state.outcome == "self" and dinner.state.debt == 0, "Paid outcome has no debt")
	_check(dinner.state.cash == 2170 and dinner.state.card == 97000, "Paid outcome debits hero cash once")
	_check(dinner.state.restaurant_cash == 830, "Restaurant has the actual payment")
	_check(dinner.has_event("lida", "paid") and dinner.has_event("sanya", "paid"), "Cashier and friend remember hero's payment")
	_check(not dinner.has_event("timur", "paid") and dinner.has_event("timur", "ordered"), "Timur saw the order only")
	_check("сами рассчитались" in dinner.line("lida"), "Lida greets paying guest accordingly")

func _agreed_payment() -> void:
	var dinner: RefCounted = _served()
	_check(dinner.apply("ask_sanya"), "Friend agrees")
	_check(not dinner.apply("ask_sanya"), "Agreement cannot be duplicated")
	_check(dinner.apply("leave"), "Departure triggers settlement")
	dinner = _reload_overnight(dinner)
	_check(dinner.state.outcome == "agreed", "Has agreed outcome")
	_check(dinner.state.cash == 3000 and dinner.state.sanya_cash == 1570, "Agreed payment debits friend")
	_check(dinner.state.transfers.size() == 1, "Exactly one transfer after agreed payment")
	_check(dinner.state.debt == 0, "Agreed treat does not create a debt")
	_check(dinner.has_event("timur", "agreed") and not dinner.has_event("timur", "paid"), "Timur heard the agreement from his seat")
	_check("договорились" in dinner.line("sanya"), "Friend remembers the terms")

func _walkout(unseen: bool) -> void:
	var dinner: RefCounted = _served()
	_check(dinner.apply("leave", "unseen_refused" if unseen else ""), "Walkout resolves")
	_check(not dinner.apply("leave"), "Repeated leave is harmless")
	dinner = _reload_overnight(dinner)
	_check(dinner.state.outcome == "walkout" and dinner.state.debt == 830, "Walkout creates a debt of the right amount")
	_check(dinner.state.cash == 3000 and dinner.state.card == 97000, "Walkout has no hero payment")
	_check(dinner.has_event("lida", "left") != unseen, "Sight determines Lida's departure memory")
	_check(not dinner.has_event("timur", "owed"), "Timur does not infer a debt from a meal")
	if unseen:
		_check(dinner.state.restaurant_cash == 0, "Uncovered bill does not create cash")
		_check("У компании" in dinner.line("lida"), "Without a witness the cashier asks about the group")
	else:
		_check(dinner.state.restaurant_cash == 830 and dinner.state.creditor == "sanya", "Friend covered the bill and is owed")
		_check("пододвинули" in dinner.line("sanya"), "Friend recalls unexpected payment")
	_check(dinner.apply("repay"), "Hero can settle the debt next day")
	_check(not dinner.apply("repay") and dinner.state.debt == 0, "Debt paid once")
	_check(dinner.state.cash == 2170 and dinner.state.restaurant_cash == 830, "Repayment preserves transfers and cash")

func _cancel_before_serving() -> void:
	var dinner := Dinner.new()
	_check(dinner.apply("visit"), "Visit for cancellation")
	_check(dinner.apply("seat") and dinner.apply("order", "soup"), "Order pending")
	_check(dinner.apply("leave"), "Cancelled on departure before serving")
	_check(dinner.state.total == 0 and dinner.state.debt == 0, "No balance for unserved order")
	_check(not dinner.apply("serve"), "Cancelled order cannot be served")
	_check(dinner.apply("visit") and dinner.apply("seat"), "Cancelled seat can be reserved again")

func _split_payment() -> void:
	var dinner: RefCounted = _served()
	dinner.state.cash = 50
	dinner.state.card = 770
	_check(not dinner.apply("pay"), "Insufficient funds leave balances and bill unchanged")
	_check(dinner.state.cash == 50 and dinner.state.card == 770 and dinner.state.meal == "eaten", "Transfer is atomic")
	dinner.state.card = 1000
	_check(dinner.apply("pay"), "Cash and card can settle one bill together")
	_check(dinner.state.cash == 0 and dinner.state.card == 220, "The remainder comes from the card")
	_check(dinner.state.transfers.size() == 1, "Cash and card settle the same bill")

func _jacket_follow() -> void:
	var dinner: RefCounted = _served()
	_check(dinner.apply("take_jacket"), "Sanya hands over his jacket and leaves for the bus")
	_check(not dinner.apply("catch_sanya"), "Can't reach Sanya from the table")
	_check(dinner.apply("pay"), "Guest can settle before following")
	_check(dinner.apply("leave") and dinner.apply("catch_sanya"), "Guest follows on foot")
	_check("Успел" in dinner.line("sanya"), "Meeting at the bus stop gets its own line")
	_check(dinner.apply("return_jacket") and not dinner.apply("return_jacket"), "Jacket is handed back once")
	dinner = _reload_overnight(dinner)
	_check(dinner.state.follows_bus and dinner.state.jacket == "sanya", "Jacket ownership survives save")
	_check(dinner.state.debt == 0 and dinner.state.transfers.size() == 1, "Following adds no debt to a paid meal")

func _jacket_stay() -> void:
	var dinner: RefCounted = _served()
	_check(dinner.apply("take_jacket"), "Jacket is physically held by the hero")
	_check("Про десерт он крикнул" in dinner.line("lida"), "Lida remembers the dessert offer and outstanding meal")
	_check(not dinner.apply("ask_sanya"), "Sanya cannot agree while out of reach")
	_check(dinner.apply("leave"), "Can leave later without following Sanya")
	dinner = _reload_overnight(dinner)
	_check(dinner.state.jacket == "hero" and not dinner.state.follows_bus, "Jacket persists independently of the bus stop")
	_check(dinner.state.creditor == "lida" and dinner.state.restaurant_cash == 0, "Absent friend doesn't pay an unexpected bill")
	_check("остался в зале" in dinner.line("sanya"), "Next-day line recognizes the player stayed")
	_check(dinner.apply("return_jacket"), "Can return the jacket on the next visit")


func _tea() -> void:
	var dinner: RefCounted = _served()
	_check(not dinner.apply("tea_tab") and not dinner.apply("tea_cash"), "No second-day order on Friday")
	_check(dinner.apply("pay") and dinner.apply("leave"), "Dinner paid before asking for tea")
	dinner = _reload_overnight(dinner)
	_check(not dinner.apply("tea_tab"), "Credit requires permission from Lida")
	_check(dinner.apply("ask_credit") and dinner.apply("tea_tab"), "Tea added to Lida's notebook")
	_check(not dinner.apply("tea_tab") and dinner.state.tea_debt == 90, "Cannot charge an open tea tab twice")
	_check(dinner.state.cash == 2170 and dinner.state.restaurant_cash == 830, "A note does not create cash")
	dinner.state = JSON.parse_string(JSON.stringify(dinner.state))
	_check(dinner.apply("tea_repay") and not dinner.apply("tea_repay"), "Tea paid exactly once after reload")
	_check(dinner.state.cash == 2080 and dinner.state.restaurant_cash == 920, "Tea paid to the venue")
	_check(dinner.has_event("lida", "tea_repay") and not dinner.has_event("sanya", "tea_repay"),
		"Only the cashier witnessed the payment")
	dinner.state.tea_debt = 270
	dinner.state.cash = 30
	dinner.state.card = 200
	_check(not dinner.apply("tea_repay") and dinner.state.tea_debt == 270, "Insufficient funds leave the old tab open")
	dinner.state.card = 300
	_check(dinner.apply("tea_repay") and dinner.state.cash == 0 and dinner.state.card == 60
		and dinner.state.restaurant_cash == 1190, "Settle an old three-cup balance across cash and card")
	dinner = _served()
	_check(dinner.apply("leave", "refused"), "Unpaid meal witnessed by Lida")
	dinner = _reload_overnight(dinner)
	_check(dinner.apply("ask_credit") and not dinner.apply("tea_tab"), "No tea on credit after a witnessed walkout")
	_check(dinner.apply("tea_cash") and dinner.state.debt == 830 and dinner.state.restaurant_cash == 90,
		"Paying for tea does not settle the meal")
