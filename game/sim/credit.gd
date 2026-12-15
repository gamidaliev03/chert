extends RefCounted

## This is an in-game score. A past due date stays in the statement after
## repayment. Popularity, street notoriety and money carry no direct weight.
const SLIP:="credit_book"
const LOW:=300
const HIGH:=900
const START:=580
const FROZEN:=425
const ENTRY:=605
const CREDITORS:=["bank","mfo","business","neighbor"]
var state:Dictionary
var book:Dictionary


func _init(shared:Dictionary) -> void:
	state=shared
	book=shared.get_or_add(SLIP,{})
	book.get_or_add("passport",{})
	book.get_or_add("venues",{})
	book.get_or_add("favors",{})
	book.get_or_add("calls",0)


static func valid(booklet:Variant) -> bool:
	if not booklet is Dictionary:
		return false
	for label in ["passport","venues","favors"]:
		if not booklet.get(label,{}) is Dictionary:
			return false
	var paper:Dictionary=booklet.get("passport",{})
	if not paper.is_empty():
		for key in ["contract","site","name"]:
			if not paper.get(key) is String or len(paper[key])>250:
				return false
	for id:Variant in booklet.get("venues",{}):
		if not id is String or not booklet.venues[id] is Dictionary or not booklet.venues[id].get("history",[]) is Array:
			return false
		for key in ["sessions","fails","spent","awarded","last_minute","highest"]:
			var value:Variant=booklet.venues[id].get(key,0)
			if not (value is float or value is int) or not is_finite(value) or value<0 or value>2147483647:
				return false
		for event:Variant in booklet.venues[id].get("history",[]):
			if not event is Dictionary:
				return false
	return true


func due(c:Dictionary) -> int:
	return int(c.get("principal",0))+int(c.get("interest",0)) if c.get("closed","")=="" else 0


func cash_score(minute:int) -> Dictionary:
	var grade:=START
	var timely:=0
	var missed:=0
	var late:=0
	var owes:=0
	var current:=0
	var worst:=0
	var note:=""
	for c:Dictionary in state.get("contracts",{}).values():
		if c.get("borrower","")!="hero" and c.get("guarantor","")!="hero":
			continue
		var own:=due(c)
		var high:bool=c.get("kind","") in CREDITORS
		var fresh:=int(c.get("issued",0))
		var end:=int(c.get("closed_at",-1)) if own<=0 else minute
		var delay:=maxi(0,end-int(c.get("due",minute)))
		if c.get("closed","")=="discharged":
			grade-=103
			missed+=1
			continue
		if own>0:
			current+=1
			owes+=own
			grade-=6 if high else 2
		if delay>0:
			grade-=mini(116,(46 if high else 22)+ceili(delay/520.)*6)
			missed+=1
			worst=maxi(worst,delay)
			if own>0:
				late+=1
				grade-=27
				note=str(c.lender)
		elif own==0 and c.get("settled_on_time",false):
			timely+=1
			if timely<=10:
				grade+=24 if high else (14 if end-fresh>=3 else 7)
	grade-=mini(63,floori(owes/4700.))
	grade=clampi(grade,LOW,HIGH)
	var title:="Отличная" if grade>=735 else ("Надёжная" if grade>=ENTRY else ("Без истории" if current+timely+missed==0 else ("С риском" if grade>=FROZEN else "Отказ")))
	return {"score":grade,"title":title,"timely":timely,"missed":missed,"overdue":late,"liability":owes,"max_late":worst,"open":current,"lender":note}


func document() -> Dictionary:
	var p:Dictionary=book.passport
	if p.is_empty():
		return {}
	var bill:Dictionary=state.get("contracts",{}).get(p.contract,{})
	if bill.is_empty() or due(bill)<=0:
		book.passport={}
		return {}
	return p


func can_apply(minute:int,kind:String,family:=false) -> String:
	if not document().is_empty():
		return "Паспорт в залоге  ·  "+str(book.passport.name)
	var score:=cash_score(minute)
	if score.overdue>0:
		return "Сначала закрой просрочку"
	if kind=="bank" and not family and score.score<FROZEN:
		return "Плохая история  ·  %d"%int(score.score)
	return ""


func mark_passport(key:String,site:String,name:String) -> bool:
	if not document().is_empty():
		return false
	var c:Dictionary=state.get("contracts",{}).get(key,{})
	if c.is_empty() or due(c)<=0 or c.borrower!="hero" or c.kind!="tab" or c.lender!=site:
		return false
	c.collateral="passport"
	book.passport={"contract":key,"site":site,"name":name,"since":c.issued}
	return true


func history(site:String) -> Dictionary:
	return book.venues.get(site,{})


func remember(site:String,host:String,event:String,minute:int,money:=0,bill:="",sponsor:="",score:=0) -> void:
	if site.is_empty():
		return
	var row:Dictionary=book.venues.get_or_add(site,{"history":[]})
	row.last=event
	row.host=host
	row.last_minute=minute
	if not sponsor.is_empty():
		row.sponsor=sponsor
	if not bill.is_empty():
		row.bill=bill
	if event in ["paid","tab","pledge","friend","replay","win","lost","free","round","visit"]:
		row.sessions=int(row.get("sessions",0))+1
	if event in ["refused","caught","broken","unpaid","friend","cheat","lost"]:
		row.fails=int(row.get("fails",0))+1
	if score>0:
		row.highest=maxi(score,int(row.get("highest",0)))
	if money!=0:
		row.awarded=int(row.get("awarded",0))+maxi(0,money)
		row.spent=int(row.get("spent",0))+maxi(0,-money)
	row.history.push_front({"kind":event,"host":host,"time":minute,"change":money,"contract":bill,"friend":sponsor})
	while row.history.size()>9:
		row.history.pop_back()


func unpaid(site:String) -> Dictionary:
	if site=="":
		return {}
	for c:Dictionary in state.get("contracts",{}).values():
		if (c.get("borrower","")!="hero" and c.get("guarantor","")!="hero") or due(c)<=0:
			continue
		if c.lender==site or str(c.get("venue",""))==site:
			return c
	return {}


func obligation(person:String) -> Dictionary:
	if person in ["hero",""]:
		return {}
	var result:={"amount":0,"overdue":false,"reason":"","contract":"","forgiven":false}
	for c:Dictionary in state.get("contracts",{}).values():
		if c.borrower!="hero" or c.lender!=person:
			continue
		if due(c)<=0:
			result.forgiven=true
			continue
		result.amount+=due(c)
		result.contract=c.id
		result.overdue=result.overdue or int(c.due)<int(state.get("minute",0))
		result.reason=str(c.get("venue",c.get("site",person)))
	var acts:Dictionary=state.get("infamy",{}).get("acts",{})
	var crossed:=false
	for a:Dictionary in acts.values():
		if a.owner!=person or a.get("back",false):
			continue
		if not a.get("bill","").is_empty() and due(state.contracts.get(a.bill,{}))<=0:
			continue
		if a.get("kind","") in ["ride","traffic","neighbors","grab","share","shame","resist","cart","brag","greed"]:
			crossed=true
	var cell:Dictionary=state.get("infamy",{}).get("story",{}).get("zone_history",{})
	result.snitch=person in cell.get("told",[])
	if not result.snitch and cell.get("letters",{}).has(person):
		result.forgiven=true
	result.offended=crossed or result.snitch
	if int(result.amount)>0 or result.snitch:
		result.reaction="confront" if result.overdue or result.snitch or int(result.amount)>8400 else "refuse"
	elif crossed:
		result.reaction="cold"
	else:
		result.reaction="warm" if result.forgiven else "neutral"
	return result


func settled(c:Dictionary,minute:int) -> void:
	var site:String=c.get("venue",c.get("lender",""))
	if book.passport.get("contract","")==c.id:
		book.passport={}
	if not history(site).is_empty():
		remember(site,history(site).get("host",""),"settled",minute,-int(c.original),c.id)
	for a:Dictionary in state.get("infamy",{}).get("acts",{}).values():
		if a.get("bill","")==c.id:
			a.back=true


func report(minute:int) -> Dictionary:
	var result:=cash_score(minute)
	result.passport=document().duplicate()
	result.places=book.venues.size()
	return result

