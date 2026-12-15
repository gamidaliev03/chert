extends RefCounted

## Negative standing and monetary liability are different numbers. There is
## exactly one source of roubles (the campaign ledger) and one claim per
## event. Legacy Friday, restaurant, boat and council saves contribute too.
const Ledger:=preload("res://sim/ledger.gd")
const PATH:="infamy"
const LIMIT:=384
const SKILLS:=["legs","wheels","basket","favors"]
const COST:=[4,8,14]
const STEPS:=[0,5,15,30,48,72,100,160]
const CLOSE:=["sanya","valentina","lida","rita","timur","olya","lekha","tolya","driver_kostya","mikhailych"]
const LAST:=7
const TITLES:=["Свой парень","Халявщик","Кидала","Гроза района","Чёрт города","Хозяин казны","Последний чёрт","СУКА"]
const MARKS:={
	"ride":6,"wreck":3,"racket":4,"cart":3,"pass":3,"grab":4,"share":7,"collector":8,
	"resist":5,"badge":7,"greed":8,"lobby":8,"mayor":10,"boss":15,"goods":4,"bribe":5,
	"sprint":3,"street":2,"tax":5,"brag":3,"rumour":4,"clock":3,"water":3,"stall":3,"traffic":4,"stunt":3,"neighbors":3,"night":6,"shame":5,"pot":4,"dine":4,"late":3,"jewel":8,"lease":6,"pawn":4,"office":6,"wire":7,"freight":6,"alarm":3,"family":7,"taxi":3,"inform":7,
}
const FACES:=["sanya","lekha","rita","timur","driver_kostya","olya","valentina","officer_lavrin","ambulance_chief","mayor","petrovich","zhenya","lida","mikhailych","worry"]
const CARS:=["cherry","mint","touring","delivery","taxi","plum"]
var state:Dictionary
var book:Dictionary
var ledger:Ledger


func _init(shared:Dictionary) -> void:
	state=shared
	book=shared.get_or_add(PATH,{})
	book.get_or_add("acts",{})
	book.get_or_add("vehicles",{})
	book.get_or_add("souvenirs",{})
	book.get_or_add("currency",0)
	book.get_or_add("learned",{})
	book.get_or_add("high",0)
	book.get_or_add("story",{})
	ledger=Ledger.new(shared)


static func _int(value:Variant,limit:int) -> bool:
	return (value is float or value is int) and is_finite(value) and value>=0 and value<=limit and absf(value-roundf(value))<.0001


static func valid(data:Variant) -> bool:
	if not data is Dictionary:
		return false
	if data.is_empty():
		return true
	for field in ["acts","vehicles","souvenirs","story","learned"]:
		if not data.get(field,{}) is Dictionary:
			return false
	if not _int(data.get("high",0),1000000):
		return false
	for code:String in data.get("learned",{}):
		if code not in SKILLS or not _int(data.learned[code],3):
			return false
	if not _int(data.get("currency",0),10000000):
		return false
	var acts:Dictionary=data.get("acts",{})
	if acts.size()>LIMIT:
		return false
	for key:Variant in acts:
		if not key is String or key.length()>160:
			return false
		var a:Variant=acts[key]
		if not a is Dictionary or not MARKS.has(a.get("kind","")) or not _int(a.get("when",-1),1900000000):
			return false
		if not a.get("owner","") is String or not a.get("caption","") is String or not a.get("bill","") is String or not a.get("seen",[]) is Array or not a.get("back",false) is bool:
			return false
		for id:Variant in a.get("seen",[]):
			if not id is String or id.length()>120:
				return false
	var cars:Dictionary=data.get("vehicles",{})
	for key in cars:
		if not key in CARS or not cars[key] is Dictionary:
			return false
		var car:Dictionary=cars[key]
		for k in ["missing","returned","reported"]:
			if not car.get(k,false) is bool:
				return false
		for k in ["condition","times","at","cost","settled"]:
			if not _int(car.get(k,0),1900000000):
				return false
		if not car.get("bill","") is String:
			return false
	return true


func now() -> int:
	return maxi(0,int(state.get("minute",0)))


func _negative() -> int:
	var chapter:Dictionary=state.get("campaign",{})
	var serial:Dictionary=state.get("serial",{})
	var flags:Dictionary=serial.get("flags",{})
	var r:int=clampi(int(book.story.get("wire",{}).get("repeats",0)),0,10000)
	var involved:={}
	for src:Dictionary in [chapter.get("distrust",{}),state.get("personal_distrust",{})]:
		for person:String in src:
			if not involved.has(person):
				involved[person]=true
				r+=2
	for key:String in book.acts:
		var row:Dictionary=book.acts[key]
		var points:int=MARKS.get(row.kind,0)
		r+=maxi(1,roundi(points*.33)) if row.get("back",false) else points
		match row.kind:
			"ride","grab","share","greed":
				if involved.has(row.owner):
					r+=1
				involved[row.owner]=true
	if state.get("friday_promises",{}).get("boss","") in ["kick","fuel"]:
		r+=4
	if state.get("friday_promises",{}).get("mother","")=="dodge":
		r+=3
	if state.get("meal","")=="left_unpaid":
		r+=4
	if flags.get("sanya_paid",false):
		r+=3
	for value in serial.get("trust",{}).values():
		r+=mini(3,maxi(0,-int(value)))
	r+=mini(20,state.get("reputation",{}).get("qualified",{}).size()*2)
	if state.get("mayor",{}).get("betrayed",false):
		r+=15
	return r


func standing() -> int:
	return -_negative()


func tier() -> int:
	var n:=_negative()
	if crowned():
		return LAST
	var rank:=0
	for k:int in LAST:
		if n>=STEPS[k]:
			rank=k
	return rank


func liability() -> int:
	return ledger.liability(now())


func has(key:String) -> bool:
	return book.acts.has(key)


func car(id:String) -> Dictionary:
	return book.vehicles.get_or_add(id,{"missing":false,"returned":false,"times":0,"condition":0,"at":0,"bill":"","reported":false,"cost":0})


func act(key:String,kind:String,owner_id:String,caption:String,seen:Array=[],amount:int=0,place:="yard",district:="brod") -> bool:
	if has(key) or not MARKS.has(kind) or key.is_empty() or key.length()>160 or owner_id.is_empty() or book.acts.size()>=LIMIT:
		return false
	if now()>1900000000:
		return false
	var bill:=""
	if amount>0:
		bill=ledger.issue(owner_id,"hero","tab",clampi(amount,1,15000),now(),{"site":owner_id})
	var witnesses:Array=[]
	for observer:String in seen:
		if not observer.is_empty() and observer.length()<=120 and observer!=owner_id and observer!="hero" and not witnesses.has(observer):
			witnesses.append(observer)
	var row:={"kind":kind,"owner":owner_id,"caption":caption,"bill":bill,"seen":witnesses,"when":now(),"back":false,"district":district,"place":place}
	book.acts[key]=row
	book.currency+=int(MARKS[kind])
	var c:Dictionary=state.get("campaign",{})
	if not c.is_empty():
		c.get_or_add("distrust",{}).get_or_add(owner_id,{"reason":caption,"source":key,"minute":now()})
	var reputation:=preload("res://sim/reputation.gd").new(state)
	var why:="unreturned_item" if kind in ["ride","wreck","grab","goods"] else ("unpaid_tab" if amount>0 else "broken_promise")
	var label:="dvor/"+key
	reputation.record(district,place,owner_id,why,label,"witness","","present",caption)
	# Only people physically present can give independent statements.
	var interests:=["neighbors","commerce","gathering"]
	for i:int in witnesses.size():
		var witness:String=witnesses[i]
		if reputation.record(district,place,witness,why,label,"witness","","present",caption):
			reputation.inform_circle(district,interests[i%3],witness,label)
	crest()
	return true


func repair(key:String) -> void:
	if not has(key):
		return
	book.acts[key].back=true


func crowned() -> bool:
	var badge:Dictionary=book.story.get("crown",{})
	return badge.get("earned",false) and int(badge.get("score",0))>=STEPS[LAST] and int(badge.get("protest",0))>=8


# The last title belongs to a particular crowd, not to a generic high
# score. Each of its witnesses belongs to this save file. A settlement
# before the vote can remove a complaint. A past vote stays on record.
func verdict() -> Dictionary:
	var circle:={}
	var kinds:={}
	var streets:={}
	var people:=claims()
	var debts:={}
	var hall:=false
	var corrupt:=false
	var sponsors:={}
	var liability_total:=0
	for id:String in book.acts:
		var a:Dictionary=book.acts[id]
		kinds[a.kind]=true
		var street:String=a.get("district","brod")+"/"+a.get("place","yard")
		if a.get("back",false):
			continue
		if a.kind in ["lobby","bribe","office"]:
			hall=true
		if a.kind=="mayor":
			corrupt=true
		if CLOSE.has(a.owner):
			circle[a.owner]=true
		streets[street]=true
		if a.bill!="":
			sponsors[a.bill]=street
	for id:String in state.contracts:
		var c:Dictionary=state.contracts[id]
		if c.borrower!="hero" and c.guarantor!="hero":
			continue
		var due:=ledger.credit.due(c)
		if due<=0:
			continue
		var key:String=c.lender
		liability_total+=due
		if CLOSE.has(key):
			circle[key]=true
		debts[key]=sponsors.get(id,c.get("venue",c.get("site",key)))
	var districts:={}
	for key:String in debts:
		var area:=str(debts[key])
		if area=="":
			area=key
		districts[area]=true
	var score:=-standing()
	var checks:=[
		["Уронить авторитет до −160",score,160],
		["Разные виды подлостей",kinds.size(),12],
		["Подвести близких",circle.size(),3],
		["Оставить долги в разных местах",districts.size(),3],
		["Задолжать городу",liability_total,25000],
		["Получить доступ к казне",int(hall),1],
		["Присвоить долю мэра",int(corrupt),1],
		["Люди с личными претензиями",people.size(),8],
	]
	var eligible:=true
	var count:=0
	for line:Array in checks:
		if int(line[1])>=int(line[2]):
			count+=1
		else:
			eligible=false
	return {"checklist":checks,"score":score,"eligible":eligible,"distinct":kinds.size(),"people":people.keys(),"friends":circle.keys(),"places":districts.keys(),"done":count,"crown":crowned(),"receipt":book.story.get("crown",{}),"streets":streets.size()}


func crown(protesters:Array,stage:Dictionary) -> bool:
	if crowned() or stage.get("outcome","")!="won" or int(stage.get("rounds",0))<3:
		return false
	var case:=verdict()
	if not case.eligible:
		return false
	var voted:={}
	for who in protesters:
		if who is String and who in case.people and who not in ["","hero"]:
			voted[who]=true
	if voted.size()<8:
		return false
	book.story.crown={"earned":true,"score":case.score,"protest":voted.size(),"people":voted.keys(),"when":now(),"friends":case.friends,"places":case.places,"checklist":case.checklist}
	return true


func claims() -> Dictionary:
	var people:={}
	for key:String in book.acts:
		var a:Dictionary=book.acts[key]
		if not a.get("back",false):
			people[a.owner]=a.caption
	for src:Dictionary in [state.get("campaign",{}).get("distrust",{}),state.get("personal_distrust",{})]:
		for key:String in src:
			var row:Dictionary=src[key] if src[key] is Dictionary else {}
			if not people.has(key) and not has(row.get("source","")):
				people[key]=row.get("reason","Требует объяснений")
	for key:String in state.get("contracts",{}):
		var c:Dictionary=state.contracts[key]
		if c.borrower=="hero" and ledger.amount_due(key,now())>0:
			people.get_or_add(c.lender,"Не вернул долг")
	return people


func report() -> Dictionary:
	var n:=tier()
	return {"points":standing(),"debt":liability(),"title":TITLES[n],"rank":n,"peak":book.high,"currency":book.currency,"skills":book.learned,"acts":book.acts.keys(),"claimants":claims().keys(),"cars":book.vehicles}


func crest() -> int:
	# A past deed remains a lesson after a return or repayment.
	book.high=maxi(-standing(),int(book.high))
	return int(book.high)


func licensed() -> int:
	var record:=int(book.high)
	if crowned():
		return LAST
	for idx:int in range(LAST-1,0,-1):
		if record>=int(STEPS[idx]):
			return idx
	return 0


func grade(name:String) -> int:
	return clampi(int(book.learned.get(name,0)),0,3)


func price(name:String) -> int:
	return int(COST[grade(name)]) if grade(name)<3 else 0


func buy(name:String) -> bool:
	if not name in SKILLS:
		return false
	var cost:=price(name)
	var current:=grade(name)
	if current>=3 or cost>int(book.currency) or licensed()<=current:
		return false
	book.learned[name]=current+1
	book.currency=int(book.currency)-cost
	return true


func bonus(base:int) -> int:
	return 10*floori(.01*base*grade("favors"))


func speed_up() -> float:
	return 1.+.058*grade("legs")


const VALUES:={"cherry":374,"plum":492,"touring":383,"delivery":585,"mint":344,"taxi":428}

func crash(id:String,driver:String,old:int,wear:int,seen:Array=[]) -> int:
	# A collision has a real bill from the instant of impact. All dents
	# before the next trip to a mechanic go on the same insurance invoice.
	if not VALUES.has(id) or wear<=old or driver.is_empty():
		return 0
	var vehicle:=car(id)
	var bill:=str(vehicle.get("bill",""))
	var active:Dictionary=state.contracts.get(bill,{})
	var current:bool=not active.is_empty() and active.get("kind")=="repair" and active.lender==driver and active.borrower=="hero" and active.get("car")==id and active.closed==""
	# A repaired car can be scratched again before its first bill is paid.
	# Keep the completed work order separate from the new damage.
	current=current and not active.has("walkout")
	var amount:=int(VALUES[id])*(wear-old)+(0 if current else 950)
	if current:
		active.principal+=amount
		active.original+=amount
	else:
		bill=ledger.issue(driver,"hero","repair",amount,now(),{"site":driver})
		if bill.is_empty():
			return 0
		active=state.contracts[bill]
		active.car=id
		vehicle.bill=bill
	vehicle.condition=wear
	vehicle.cost=int(vehicle.get("cost",0))+amount
	var message:="Разбил машину. Счёт от мастера на %d ₽."%int(active.original)
	var event:="scratch/"+id
	if not act(event,"wreck",driver,message,seen,0,"garage"):
		if not book.acts.has(event):
			return amount
		book.acts[event].caption=message
		book.acts[event].back=false
	book.acts[event].bill=bill
	return amount


func garage_bill(id:String) -> int:
	var record:Dictionary=book.vehicles.get(id,{})
	if not record.has("bill") or str(record.bill).is_empty():
		return -1
	var tabs:Dictionary=state.contracts
	if not tabs.has(record.bill):
		return -1
	return ledger.amount_due(record.bill,now())


func chase_due(minute:int) -> Dictionary:
	var choice:={}
	for debt:Dictionary in state.contracts.values():
		if debt.borrower!="hero" or debt.closed!="" or debt.kind not in ["repair","tab","bank","mfo","neighbor","business"]:
			continue
		var when:=maxi(int(debt.get("truce",0)),int(debt.due))
		if when>minute or ledger.amount_due(str(debt.id),minute)<=0:
			continue
		if choice.is_empty() or int(choice.due)>int(debt.due):
			choice=debt
	return choice
