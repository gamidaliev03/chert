extends RefCounted
## The visit commits on the outer doorstep. Only the TV which was carried
## through the door travels into the world. A loan is not a paid errand.
const Rep:=preload("res://sim/infamy.gd")
const FAVOR_TEXT:={"jar":"Заготовки на рынке","cat":"Кот у ювелирки","disc":"Пластинка для клуба","post":"Письмо в мэрию","leak":"Заявка диспетчеру"}
const TV:=preload("res://world/neighbors/television.gd")
var rep:Rep
var file:Dictionary
var active_visit:=""


func _init(vice:Rep) -> void:
	rep=vice
	file=rep.book.story.get_or_add("landing",{})
	file.get_or_add("favor",{})
	file.get_or_add("items",{})
	file.get_or_add("count",0)
	file.get_or_add("last",{})


func held() -> Dictionary:
	var one:Dictionary=file.items.get("tv",{})
	if one.get("place","")!="hands":
		return {}
	return one


func prop() -> String:
	var one:=held()
	return "tv/%d/%d"%[int(one.model),int(one.condition)] if not one.is_empty() else ""


func begin(house:String) -> void:
	active_visit=house


func finish(row:Dictionary) -> Dictionary:
	if active_visit.is_empty():
		return {}
	var home:=active_visit
	active_visit=""
	var place:=str(row.get("id",home))
	if place!=home and home!="hill_gate":
		return {}
	var visits:=int(file.count)+1
	var origin:=str(row.get("settlement","brod"))
	var earned:=maxi(0,int(row.get("earned",0)))
	var spent:=maxi(0,int(row.get("spent",0)))
	var ledger:=rep.ledger
	var start:=ledger.balance("hero")
	var info:={"id":place,"when":rep.now(),"address":str(row.get("address","")),"turn":visits,
		"knocks":int(row.get("knocks",0)),"tasks":int(row.get("completed",0)),
		"tv":false,"caught":bool(row.get("caught",false)),"news":"","change":0}
	file.count=visits
	# Neighbours pay from their own district fund instead of consuming
	# the finite wages reserved for hospital and taxi shifts.
	if earned>0:
		var source:="houses/"+origin
		var budgets:Dictionary=ledger.state.get_or_add("wallets",{})
		budgets[source]=maxi(earned,int(budgets.get(source,0)))
		ledger.transfer(source,"hero",earned,"landing/work")
	if spent>0:
		ledger.transfer("hero","houses/"+origin,mini(ledger.balance("hero"),spent),"landing/peace")
	for paid:Dictionary in row.get("repayments",[]):
		ledger.repay(str(paid.id),"hero",int(paid.amount),rep.now())
	for bad:Dictionary in row.get("claims",[]):
		var key:=str(bad.key)
		if rep.act(key,"neighbors",bad.owner,bad.caption,bad.seen,bad.amount,"yard",origin):
			var contract:=str(rep.book.acts[key].bill)
			if not contract.is_empty():
				ledger.state.contracts[contract].label=str(bad.caption).split(" • ")[0]
	for key:String in row.get("repairs",[]):
		rep.repair(key)
	var reward:=0
	for act:Dictionary in row.get("favors",[]):
		var kind:=str(act.kind)
		if kind not in FAVOR_TEXT or int(act.get("amount",0))<=0:
			continue
		reward+=int(act.amount)
		var help:Dictionary=file.favor.get_or_add(kind,{"total":0,"first":rep.now(),"used":0})
		help.total=int(help.total)+1
		help.owner=act.owner
		help.name=act.name
		help.address=info.address
		help.flat=act.flat
		help.time=rep.now()
		info.news=FAVOR_TEXT[kind]
		if kind=="disc" and not file.get("pick",false):
			file.pick=true
			info.news="Отмычка «Камертон»  ·  у пустых квартир"
	if reward>0:
		ledger.tip(reward,"porch")
	var property:Dictionary=row.get("tv_event",{})
	if not property.is_empty():
		var caught:=bool(property.get("caught",info.caught))
		var victim:=str(property.owner)
		var nickname:String=TV.TITLES[posmod(int(property.model),4)]
		var key:="missing/"+str(property.id)
		var cargo:Dictionary=row.get("loot",{})
		var taken:bool=not caught and cargo.get("kind","")=="tv" and file.items.get("tv",{}).is_empty()
		if taken:
			info.tv=true
			file.items.tv={"owner":victim,"name":property.owner_name,"address":property.address,
				"location":property.id,"building":place,"place":"hands","label":nickname,
				"model":int(cargo.model),"condition":clampi(int(cargo.condition),1,100),
				"when":rep.now(),"claim":key,"seen":property.seen.duplicate(),"known":not property.seen.is_empty()}
			info.news="«%s»  ·  к машине или в ломбард"%nickname
		if taken and not property.seen.is_empty():
			recognize()
		elif caught:
			rep.act("attempt/"+str(property.id),"grab",victim,"Поймал Зуева с моим телевизором.",property.seen,0,"yard",origin)
			info.news="Хозяин узнал тебя  ·  телевизор остался дома"
	info.change=ledger.balance("hero")-start
	file.last=info
	return info


func recognize() -> void:
	var tv:Dictionary=file.items.get("tv",{})
	if tv.is_empty():
		return
	tv.known=true
	if rep.has(tv.claim):
		# Returning this set once doesn't clear a later disappearance.
		# Reopen the claim with the new witnesses, without awarding XP twice.
		var row:Dictionary=rep.book.acts[tv.claim]
		if row.get("back",false):
			row.back=false
			row.when=rep.now()
			row.seen=[]
		for who:String in tv.seen:
			if who not in row.seen and who not in [tv.owner,"hero"]:
				row.seen.append(who)
		return
	rep.act(tv.claim,"grab",tv.owner,"Вынес «%s». Адрес — %s."%[tv.label,tv.address],tv.seen,0,"yard")


func shift(car:String) -> bool:
	var tv:Dictionary=file.items.get("tv",{})
	if car in ["","hands"] or tv.is_empty() or tv.place not in [car,"hands"]:
		return false
	tv.place=car if tv.place=="hands" else "hands"
	return true


func back(house:String) -> bool:
	var tv:=held()
	if tv.is_empty() or house!=tv.building:
		return false
	var record:Dictionary=rep.book.story.get("neighbors",{})
	record.erase("tv:"+str(tv.location))
	rep.repair(tv.claim)
	file.items.erase("tv")
	return true


# Relinquishing an item does not make peace with its actual owner.
# Keep the same serial even when it passes through a second pair of hands.
func dispose(target:String,reason:String) -> Dictionary:
	var tv:=held()
	if target.is_empty() or tv.is_empty() or reason not in ["patrol","pawn","market"]:
		return {}
	recognize()
	var receipt:Dictionary=tv.duplicate(true)
	receipt.place=target
	receipt.disposed=rep.now()
	receipt.reason=reason
	var archive:Array=file.get_or_add("history",[])
	archive.push_front(receipt)
	if archive.size()>32:
		archive.pop_back()
	file.items.erase("tv")
	return receipt


func counter_terms() -> Dictionary:
	var tv:=held()
	if tv.is_empty():
		return {}
	var day:=floori(rep.now()/1440.)
	var counter:Dictionary=file.get_or_add("counter",{})
	var business:="shop/second_hand"
	if counter.get("day",-1)!=day:
		counter.day=day
		counter.visits=0
		# The TV counter is a separate business from the story earrings.
		# Reserve the latter's cash even on a day with lots of trade-ins.
		var wallets:Dictionary=rep.state.wallets
		wallets[business]=maxi(23800,int(wallets.get(business,0)))
	var condition:=clampi(int(tv.condition),1,100)
	var price:=roundi(float([5450,6140,7230,8480][posmod(int(tv.model),4)])*(.36+.0064*condition))
	var cap:=mini(rep.ledger.balance(business),price)
	return {"model":int(tv.model),"condition":condition,"title":tv.label,"cap":cap,"repeat":int(counter.visits),
		"owner":tv.name,"lot":tv.location,"serial":int(tv.when),"known":tv.known,"seed":abs(str(tv.location).hash())%99}


func sell(score:Dictionary) -> Dictionary:
	var tv:=held()
	if tv.is_empty() or not score.get("sold",false) or score.get("lot","")!=tv.location or int(score.get("serial",-1))!=int(tv.when):
		return {}
	var terms:=counter_terms()
	var value:=clampi(int(score.get("cash",0)),0,int(terms.cap))
	if value<=0 or not rep.ledger.transfer("shop/second_hand","hero",value,"pawn/screen"):
		return {}
	var receipt:=dispose("shop/second_hand","pawn")
	receipt.cash=value
	receipt.stations=clampi(int(score.get("stations",0)),0,3)
	file.counter.visits=int(file.counter.visits)+1
	rep.act("pawn/"+str(receipt.location),"pawn","shop/second_hand","Принёс «%s». Потом хозяин заглянул."%receipt.label,[],0,"pawnshop")
	file.last={"id":"pawnshop","news":"«%s»   +%d ₽"%[receipt.label,value],"change":value,"owner":receipt.owner,"when":rep.now()}
	return receipt


func harm(force:float) -> int:
	var tv:Dictionary=file.items.get("tv",{})
	if tv.is_empty() or force<2.45:
		return 0
	var lost:=mini(int(tv.condition)-1,roundi((force-2.)*(1.-.11*rep.grade("basket"))*2.1))
	tv.condition-=lost
	return maxi(0,lost)

# A coin per officer and set, never a coin per frame. Looking at the
# same patrol for longer cannot push the chance towards 100 percent.
func question(who:String) -> int:
	var set_item:=held()
	if who=="" or set_item.is_empty():
		return -1
	var encounters:Dictionary=set_item.get_or_add("patrol",{})
	if encounters.has(who):
		return -1
	var key:="%s/%s/%s/%s"%[rep.state.get("population_seed",0),set_item.location,set_item.when,who]
	var asks:=int((key.sha256_text().left(2).hex_to_int() & 1)==0)
	encounters[who]=asks
	return asks

