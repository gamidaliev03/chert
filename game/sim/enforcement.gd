extends RefCounted

## A single open invoice, rather than a second "wanted" currency. Finishing
## an encounter never forges a repayment. Even if the driver gave the car
## back, the garage still expects the same money through the phone.
const Vice:=preload("res://sim/infamy.gd")
const NAMES:={"sanya":"Санёк","timur":"Тимур","olya":"Оля","rita":"Рита","lekha":"Лёха","driver_kostya":"Костя","valentina":"мама","bank":"Банк","mfo":"Микрозайм","club":"Клуб","officer_lavrin":"Лаврин","tolya":"Толя","ambulance_chief":"Начальник"}
const KINDS:=["repair","tab","bank","mfo","neighbor","business"]
var rep:Vice
var history:Dictionary
var pending:Dictionary


func _init(shared:Vice) -> void:
	rep=shared
	history=rep.book.story.get_or_add("collections",{})


func _meter(id:String) -> Dictionary:
	return rep.state.contracts.get(id,{})


func next(minute:int) -> Dictionary:
	var best:={}
	var closest:=2147483647
	for c:Dictionary in rep.state.contracts.values():
		if c.borrower!="hero" or c.closed!="" or c.kind not in KINDS:
			continue
		var due:=maxi(int(c.due),int(c.get("truce",0)))
		if due>=closest or rep.ledger.amount_due(c.id,minute)<=0:
			continue
		closest=due
		best=c
	if best.is_empty():
		return best
	return {"id":best.id,"owner":best.lender,"kind":best.kind,"amount":rep.ledger.amount_due(best.id,minute),
		"name":name_of(best.lender),"remaining":closest-minute,"due":closest,"tries":int(best.get("meetings",0))}


func name_of(id:String) -> String:
	return str(NAMES.get(id,"Сосед"))


func paid(id:String) -> bool:
	return not rep.state.contracts.has(id) or rep.ledger.amount_due(id,rep.now())<=0


func direct(id:String) -> int:
	if not pending.is_empty() or paid(id):
		return 0
	var due:=rep.ledger.amount_due(id,rep.now())
	if rep.ledger.balance("hero")<due:
		return 0
	return rep.ledger.repay(id,"hero",due,rep.now())


func back_off(id:String,minute:int,avoided:bool) -> void:
	var bill:=_meter(id)
	if bill.is_empty() or paid(id):
		return
	bill.truce=maxi(minute+(86 if avoided else 23),int(bill.get("truce",0)))
	if avoided:
		bill.eluded=int(bill.get("eluded",0))+1
		history.escaped=int(history.get("escaped",0))+1
		rep.act("collection/run/"+bill.lender,"sprint",bill.lender,"Снова ушёл, едва показали квитанцию.",[],0,"office")


func open(id:String) -> Dictionary:
	if not pending.is_empty() or paid(id):
		return {}
	var c:=_meter(id)
	if c.borrower!="hero" or c.closed!="" or c.kind not in KINDS:
		return {}
	var minute:=rep.now()
	if maxi(int(c.due),int(c.get("truce",0)))>minute:
		return {}
	pending={"id":id,"owner":c.lender,"value":rep.ledger.amount_due(id,minute)}
	var prior:=int(c.get("meetings",0))
	return {"reason":"lekha" if c.lender=="lekha" else "debt","creditor":name_of(c.lender),
		"amount":pending.value,"easy":int(c.get("losses",0))>0,"hard":prior>=2 and int(c.get("wins",0))>=2}


func finish(result:Dictionary) -> Dictionary:
	if pending.is_empty():
		return {}
	var current:=pending
	pending={}
	var minute:=rep.now()
	var id:String=current.id
	var owner:String=current.owner
	var c:=_meter(id)
	if c.is_empty() or paid(id):
		return {"title":"Уже оплачено","paid":0,"tab":0}
	var left:bool=result.get("outcome","left")=="left"
	if left:
		back_off(id,minute,false)
		return {"title":"Ушёл через двор","paid":0,"tab":current.value,"again":23}
	c.meetings=int(c.get("meetings",0))+1
	history.meetings=int(history.get("meetings",0))+1
	var won:bool=result.get("won",false) and result.get("briefcase",false)
	var collected:=0
	var rest:=0
	var title:=""
	if won:
		rest=345+clampi(int(result.get("receipts",0)),0,3)*65
		c.wins=int(c.get("wins",0))+1
		history.wins=int(history.get("wins",0))+1
		history.case=true
		history.stars=maxi(int(history.get("stars",0)),clampi(int(result.get("stars",0)),0,3))
		rep.act("collection/case/"+owner,"collector",owner,"Тёма унёс наш портфель и выиграл время.",[],0,"office")
		title="Портфель твой"
	else:
		c.losses=int(c.get("losses",0))+1
		rest=166
		var payment:=mini(ceili(float(current.value)*.26),rep.ledger.balance("hero"))
		collected=rep.ledger.repay(id,"hero",payment,minute)
		title="Забрали %d ₽ в счёт долга"%collected if collected>0 else "Дали ещё одну отсрочку"
	c.truce=minute+rest
	# Two different creditors can be outside at once. Returning from the
	# fight is always playable for at least a few streets.
	history.rest=minute+42
	return {"title":title,"won":won,"paid":collected,"tab":rep.ledger.amount_due(id,minute),"again":rest}

