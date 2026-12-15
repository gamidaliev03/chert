extends RefCounted

const Credit:=preload("res://sim/credit.gd")
var credit:Credit
const MINUTE_PER_DAY := 1440
const STATEMENT := 384
const RESTAURANT := "do_poluchki"
const CREDIT := {
	"repair": {"minimum": 1, "maximum": 190000, "term": 115, "fee": 0},
	"tab": {"minimum": 1, "maximum": 15000, "term": 1440, "fee": 0},
	"neighbor": {"minimum": 500, "maximum": 3000, "term": 2880, "fee": 0},
	"business": {"minimum": 5000, "maximum": 15000, "term": 2160, "fee": 10},
	"mfo": {"minimum": 2000, "maximum": 10000, "term": 1440, "fee": 0},
	"bank": {"minimum": 20000, "maximum": 50000, "term": 4320, "fee": 15},
}
const INITIAL_WALLETS := {
	"lida": 3500, "timur": 18000, "mikhailych": 3600,
	"valentina": 3000, "bank": 500000, "mfo": 40000,
	"club": 30000, "dock": 20000, "jobs": 300000,
}

var state: Dictionary

func _init(shared: Dictionary) -> void:
	state = shared
	state.get_or_add("cash", 3000)
	state.get_or_add("card", 97000)
	state.get_or_add("sanya_cash", 2400)
	state.get_or_add("restaurant_cash", 0)
	state.get_or_add("transfers", [])
	state.get_or_add("contracts", {})
	state.get_or_add("wallets", INITIAL_WALLETS.duplicate())
	state.get_or_add("contract_serial", 0)
	credit=Credit.new(state)

func balance(who: String) -> int:
	match who:
		"hero":
			return int(state.cash) + int(state.card)
		"sanya":
			return int(state.sanya_cash)
		RESTAURANT:
			return int(state.restaurant_cash)
	return int(state.wallets.get(who, 0))

func receipt() -> int:
	return int(state.transfers.back().get("id",state.transfers.size())) if not state.transfers.is_empty() else 0


func _archive() -> void:
	# Fold old statements, never outstanding loans. Receipt numbers must
	# remain unique even when the player keeps spending after the finale.
	if state.transfers.size()<=STATEMENT:
		return
	var sums:Dictionary=state.get_or_add("statement_archive",{"count":0,"income":0,"spent":0,"rita":0})
	var n:int=state.transfers.size()-STATEMENT
	for i in n:
		var row:Dictionary=state.transfers[i]
		sums.count=int(sums.count)+1
		var rubles:=int(row.amount)
		if row.from=="hero":
			sums.spent=int(sums.spent)+rubles
		elif row.to=="hero":
			sums.income=int(sums.income)+rubles
		if row.to=="rita":
			sums.rita=int(sums.rita)+rubles
		elif row.from=="rita":
			sums.rita=int(sums.rita)-rubles
	if n==1:
		state.transfers.pop_front()
	else:
		state.transfers=state.transfers.slice(n)


func transfer(from: String, to: String, amount: int, purpose: String, to_card: bool = false) -> bool:
	if from.is_empty() or to.is_empty() or from == to or amount <= 0 or balance(from) < amount:
		return false
	var cash_used := 0
	if from == "hero":
		cash_used = mini(int(state.cash), amount)
		state.cash -= cash_used
		state.card -= amount - cash_used
	else:
		_credit(from, -amount, false)
	_credit(to, amount, to_card)
	state.transfers.append({
		"id": receipt() + 1, "day": int(state.get("day", 1)),
		"minute": int(state.get("minute", 0)), "from": from, "to": to,
		"amount": amount, "purpose": purpose, "cash_used": cash_used, "to_card": to_card,
	})
	_archive()
	return true

# Keep prizes and tips separate. A replay can only pay the improvement in
# the base prize. Upgrading later does not entitle a player to another tip.
func tip(base:int,purpose:String,to_card:=false) -> int:
	var level:=clampi(int(state.get("infamy",{}).get("learned",{}).get("favors",0)),0,3)
	var amount:=10*floori(.01*base*level)
	if amount<=0 or not transfer("jobs","hero",amount,"tip/"+purpose,to_card):
		return 0
	state.infamy.story.tips=int(state.infamy.story.get("tips",0))+amount
	return amount


func issue(lender: String, borrower: String, kind: String, amount: int, minute: int,
		terms: Dictionary = {}) -> String:
	if not CREDIT.has(kind):
		return ""
	if kind in ["bank","mfo"] and (borrower=="hero" or terms.get("guarantor","")=="hero") and not credit.document().is_empty():
		return ""
	var rules: Dictionary = CREDIT[kind]
	if amount < int(rules.minimum) or amount > int(rules.maximum):
		return ""
	var guarantor: String = terms.get("guarantor", "")
	if not guarantor.is_empty() and (guarantor in [borrower, lender] or not terms.get("consent", false)):
		return ""
	if kind == "bank" and guarantor.is_empty() and not _can_borrow_unsecured(borrower):
		return ""
	if kind in ["tab","repair"]:
		if lender.is_empty() or borrower.is_empty() or lender == borrower or str(terms.get("site", "")) != lender:
			return ""
	elif not transfer(lender, borrower, amount, "contract_%s" % kind, kind == "bank"):
		return ""
	state.contract_serial += 1
	var id := "contract-%d" % int(state.contract_serial)
	state.contracts[id] = {
		"id": id, "lender": lender, "borrower": borrower, "guarantor": guarantor,
		"kind": kind, "principal": amount, "original": amount,
		"interest": floori(amount * float(rules.fee) / 100.0),
		"site": str(terms.get("site", "")),
		"issued": minute, "due": minute + int(rules.term), "accrued": minute,
		"collateral": str(terms.get("collateral", "")), "closed": "",
		"closed_at": -1, "settled_on_time": false, "restructured": false, "services": [],
	}
	return id

func accrue(minute: int) -> void:
	for contract in state.contracts.values():
		_accrue_contract(contract, minute)

func amount_due(id: String, minute: int) -> int:
	if not state.contracts.has(id):
		return 0
	var contract: Dictionary = state.contracts[id]
	_accrue_contract(contract, minute)
	return int(contract.principal) + int(contract.interest)

func repay(id: String, payer: String, amount: int, minute: int) -> int:
	var payment := mini(amount, amount_due(id, minute))
	if payment <= 0:
		return 0
	var contract: Dictionary = state.contracts[id]
	if not transfer(payer, str(contract.lender), payment, id):
		return 0
	_apply_payment(contract, payment, minute, "paid")
	return payment

func _apply_payment(contract: Dictionary, amount: int, minute: int, reason: String) -> void:
	var applied_interest: int = mini(amount, int(contract.interest))
	contract.interest -= applied_interest
	contract.principal -= amount - applied_interest
	if int(contract.principal) == 0 and int(contract.interest) == 0:
		contract.closed = reason
		contract.closed_at = minute
		contract.settled_on_time = minute <= int(contract.due)
		credit.settled(contract,minute)
		if contract.has("walkout") or contract.kind == "repair":
			preload("res://sim/unpaid/settlement.gd").settled(state, contract, minute)

func promise_services(id: String, minute: int) -> bool:
	if not state.contracts.has(id) or amount_due(id, minute) < 3000:
		return false
	var contract: Dictionary = state.contracts[id]
	if contract.kind != "mfo" or contract.restructured:
		return false
	contract.restructured = true
	return true

func complete_service(id: String, service: String, minute: int) -> bool:
	if not state.contracts.has(id) or service not in ["inventory", "delivery"]:
		return false
	var contract: Dictionary = state.contracts[id]
	if not contract.restructured or contract.closed != "" or contract.services.has(service):
		return false
	contract.services.append(service)
	if contract.services.size() == 2:
		var adjustment := int(contract.principal) + int(contract.interest)
		_apply_payment(contract, adjustment, minute, "services")
	return true

func consultation_available(minute: int) -> bool:
	var bank_count: int = 0
	for contract in state.contracts.values():
		if contract.borrower != "hero" or contract.kind != "bank" or contract.closed != "":
			continue
		bank_count += 1
		if bank_count >= 2 or minute > int(contract.due):
			return true
	return false

func discharge_personal_bank(minute: int, submitted_documents: Variant = null) -> Array[String]:
	var discharged: Array[String] = []
	if not consultation_available(minute):
		return discharged
	for contract in state.contracts.values():
		if contract.kind != "bank" or contract.borrower != "hero" or contract.closed != "":
			continue
		if submitted_documents != null and not submitted_documents.has(contract.id):
			continue
		if contract.guarantor != "" or contract.collateral != "":
			continue
		contract.principal = 0
		contract.interest = 0
		contract.closed = "discharged"
		contract.closed_at = minute
		discharged.append(str(contract.id))
	return discharged

func liability(minute: int) -> int:
	var total: int = 0
	for contract in state.contracts.values():
		if contract.borrower == "hero" or contract.guarantor == "hero":
			total += amount_due(str(contract.id), minute)
	return total + int(state.get("debt", 0))

func _accrue_contract(contract: Dictionary, minute: int) -> void:
	if contract.kind != "mfo" or contract.closed != "" or contract.restructured:
		return
	var full_days := floori(float(minute - int(contract.accrued)) / MINUTE_PER_DAY)
	if full_days <= 0:
		return
	contract.interest += full_days * floori(float(contract.principal) * 0.5)
	contract.accrued += full_days * MINUTE_PER_DAY

func _can_borrow_unsecured(borrower: String) -> bool:
	if int(state.get("dirt", 0)) > 75:
		return false
	var timely: int = 0
	for contract in state.contracts.values():
		if contract.borrower == borrower and contract.settled_on_time:
			timely += 1
	return timely >= 2

func _credit(who: String, amount: int, to_card: bool) -> void:
	match who:
		"hero":
			var account := "card" if to_card else "cash"
			state[account] += amount
		"sanya":
			state.sanya_cash += amount
		RESTAURANT:
			state.restaurant_cash += amount
		_:
			state.wallets[who] = balance(who) + amount
