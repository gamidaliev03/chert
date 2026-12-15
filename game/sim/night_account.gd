extends RefCounted

## Cash, old receipts and the memory of a house all survive a room change.
## The animation controller can only post individual bets. Never post a
## whole result on exit, even if we quit halfway through the next round.
const Standing:=preload("res://sim/infamy.gd")
const TABLES:=["roulette","slots","poker"]
const CLUB:="leisure_brod_polnoch"
const STAKE:="reserve/round/"
const FLAGS:={"club":"Танцпол","cabaret":"Сцена","karaoke":"Дуэт","roulette":"Казино","poker":"Покер","slots":"Автоматы","billiards":"Бильярд","bar":"Барная стойка","dinner":"Ужин","wine":"Вино","lounge":"Чаепитие","cinema":"Кино","sleepover":"Подъём","sauna":"Парная","canteen":"Столовая","vinyl":"Пластинки"}
var rep:Standing
var book:Dictionary


func _init(standing:Standing) -> void:
	rep=standing
	var ledger:Dictionary=standing.book.story
	book=ledger.get_or_add("nightlife",{})
	book.get_or_add("diary",[])
	book.get_or_add("turn",0)
	book.get_or_add("wrist",-1)
	book.get_or_add("friends",{})
	book.get_or_add("ranks",{})
	book.get_or_add("company",{})
	book.get_or_add("way",{})
	book.get_or_add("tickets",{})


func badge(now:int) -> bool:
	return int(book.wrist)>now


func stamp(now:int) -> void:
	# A wristband bought just before midnight survives through first light.
	book.wrist=maxi(now+120,(floori(float(now+1080)/1440.)*1440)+360)


func options(site:String,town:String,kind:String,staff:String) -> Dictionary:
	book.turn=int(book.turn)+1
	var n:=int(book.turn)
	var reserve:=""
	if kind in TABLES or kind=="casino":
		reserve=STAKE+site
		# Each operator has a single persistent float, even across reloads.
		rep.state.wallets.get_or_add(reserve,195000)
	var key:=site+"/"+kind
	var row:Dictionary=book.ranks.get(key,{})
	book.open={"n":n,"venue":site,"place":town,"staff":staff,"kind":kind,"change":0,"reserve":reserve}
	return {"venue":site,"place":town,"kind":kind,"host_id":staff,
		"visits":int(row.get("visits",0)),"highest":int(row.get("best",0)),
		"balance":rep.ledger.balance("hero"),"bank":rep.ledger.balance(reserve),
		"seed":hash([site,kind,n,rep.now()])}


func post(delta:int,activity:String,n:int) -> bool:
	var row:Dictionary=book.get("open",{})
	if n!=int(row.get("n",-1)) or activity not in TABLES or delta==0 or absi(delta)>1000000:
		return false
	var house:=str(row.reserve)
	if house.is_empty():
		return false
	var ok:=rep.ledger.transfer("hero" if delta<0 else house,house if delta<0 else "hero",
		absi(delta),"night/%s/%d"%[activity,n])
	if ok:
		row.change=int(row.change)+delta
		rep.ledger.credit.remember(row.venue,row.staff,"stake" if delta<0 else "prize",rep.now(),delta)
	return ok


func settle(data:Dictionary,n:int) -> Dictionary:
	var current:Dictionary=book.get("open",{})
	if current.is_empty() or n!=int(current.n) or data.get("venue")!=current.venue or data.get("place")!=current.place:
		return {}
	book.erase("open")
	var incident:Dictionary=data.get("disturbance",{})
	var bar:Dictionary=data.get("bar",{})
	var commotion:=bool(incident.get("started",false))
	var played:=int(data.get("rounds",0))>0 or bool(bar.get("played",false)) or commotion or int(data.get("spent",0))>0
	if not played:
		return {}
	var site:=str(current.venue)
	var place:=str(current.place)
	var staff:=str(current.staff)
	var activity:=str(data.get("activity",current.kind))
	var headline:=str(data.get("title",site)).left(52)
	var total:=clampi(int(data.get("score",0)),0,100)
	var entry:Dictionary=book.ranks.get_or_add(site+"/"+str(current.kind),{})
	entry.best=maxi(total,int(entry.get("best",0)))
	entry.visits=int(entry.get("visits",0))+1
	entry.minute=rep.now()
	var claim:=""
	var damage:=0
	var incident_key:="night-floor/"+str(n)
	var label:=str(data.get("line","")).left(142)
	if commotion:
		for broken:Dictionary in incident.get("items",[]):
			damage+=maxi(0,int(broken.get("price",0)))
		damage=mini(damage,15000)
		var sorry:=bool(incident.get("apologized",false))
		var caption:="«%s» · %s"%[headline,"поднял переполох и извинился" if sorry else "сорвал вечер хлопушкой"]
		var witnesses:Array=incident.get("witnesses",[]).duplicate()
		if staff!="" and not witnesses.has(staff):
			witnesses.push_front(staff)
		if not sorry or damage>0:
			rep.act(incident_key,"shame" if sorry or incident.get("peaceful",false) else "night",site,caption,witnesses,0,site,place)
		if damage>0:
			claim=rep.ledger.issue(site,"hero","tab",damage,rep.now(),{"site":site})
			if rep.has(incident_key):
				rep.book.acts[incident_key].bill=claim
		label=str(incident.get("host_line",caption)).left(142)
		entry.chaos=int(entry.get("chaos",0))+1
		entry.sorry=sorry
		rep.ledger.credit.remember(site,staff,"apology" if sorry else "broken",rep.now(),0,claim)
	else:
		rep.ledger.credit.remember(site,staff,"play",rep.now(),0,"","",total)
		if bar.get("played",false) and int(bar.get("trouble",0))>0:
			rep.act(incident_key,"shame",site,"«%s» · перевернул стойку во время спора"%headline,bar.get("witnesses",[]),0,site,place)
	var row:={"id":n,"venue":site,"town":place,"title":headline,"activity":activity,"owner":staff,
		"minute":rep.now(),"change":int(current.change),"bill":claim,"damage":damage,"best":entry.best,
		"score":total,"line":label,"confetti":commotion,"result":str(data.get("outcome","played"))}
	book.diary.push_front(row)
	while book.diary.size()>16:
		book.diary.pop_back()
	return row


func debt(site:String) -> int:
	var due:Dictionary=rep.ledger.credit.unpaid(site)
	return rep.ledger.amount_due(due.id,rep.now()) if not due.is_empty() else 0


func settle_one(id:String) -> int:
	var left:=rep.ledger.amount_due(id,rep.now())
	if left<=0 or left>rep.ledger.balance("hero"):
		return 0
	return rep.ledger.repay(id,"hero",left,rep.now())
