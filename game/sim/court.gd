extends RefCounted

## Fictional municipal court. Store nouns (the people, invoice and car) on
## the case so a different driver or new day cannot change an old statement.
const Rep:=preload("res://sim/infamy.gd")
const Memories:=preload("res://sim/street_witnesses.gd")
const LIMIT:=36
const PATROL:="officer_lavrin"
var rep:Rep
var data:Dictionary


func _init(source:Rep) -> void:
	rep=source
	data=rep.book.story.get_or_add("court",{})
	data.get_or_add("log",[])
	data.get_or_add("serial",0)
	data.get_or_add("current",{})
	data.get_or_add("record",0)
	data.get_or_add("wanted",0)


func active() -> Dictionary:
	return data.current


func phase() -> String:
	return str(data.current.get("phase",""))


func _new(reason:String,vehicle:String,at:Vector3) -> Dictionary:
	data.serial=int(data.serial)+1
	var row:={"key":"court/%d"%int(data.serial),"reason":reason,"minute":rep.now(),
		"phase":"scene","time":.0,"car":vehicle,"seen":[],"victims":[],"claims":[],
		"severity":0,"drunk":false,"assisted":false,"fled":false,"strikes":0,
		"fine":0,"paid":0,"credit":0,"sentence":0,"bribe":0,"star":1,
		"status":"открыто","at":[at.x,at.y,at.z]}
	data.current=row
	return row


func hit(id:String,velocity:float,who:Array,vehicle:String,at:Vector3,intoxication:float) -> Dictionary:
	if id.is_empty() or id=="hero" or velocity<2.35 or not at.is_finite() or phase() not in ["","scene","wanted"]:
		return {}
	var c:=active()
	if c.is_empty():
		c=_new("traffic",vehicle,at)
	if id in c.victims or c.victims.size()>=9:
		return {}
	c.reason="traffic"
	c.drunk=c.drunk or intoxication>.18
	c.victims.append(id)
	c.at=[at.x,at.y,at.z]
	c.severity=maxi(int(c.severity),3 if velocity>=11.8 else (2 if velocity>=6.5 else 1))
	c.strikes=int(c.strikes)+1
	for bystander:Variant in who:
		if bystander is String and bystander!=id and bystander!="hero" and not bystander in c.seen and c.seen.size()<24:
			c.seen.append(bystander)
	c.star=mini(3,maxi(1,int(c.severity)+int(c.drunk)+int(c.strikes>1)))
	data.wanted=c.star
	var loss:int=clampi(roundi((560.+573.*velocity)/10.)*10,850,14200)
	var claim:=rep.ledger.issue(id,"hero","tab",loss,rep.now(),{"site":id})
	if not claim.is_empty():
		c.claims.append(claim)
		rep.state.contracts[claim].incident=c.key
	var book:Dictionary=rep.book.story.get_or_add("traffic",{})
	var recent:Array=book.get_or_add("injured",[])
	if not id in recent and recent.size()<30:
		rep.act("road/"+id,"traffic",id,"Сбил на улице. Соседи меня поднимали.",c.seen,0,"road")
		recent.append(id)
	c.status="ДТП"
	return {"due":loss,"key":c.key,"star":c.star,"claim":claim}


func check_set(who:String,owner:String,at:Vector3,model:String) -> bool:
	if not active().is_empty() or who.is_empty() or owner.is_empty() or not at.is_finite():
		return false
	var c:=_new("receiver","",at)
	c.status="Чей телевизор?"
	c.owner=owner
	c.officer=who
	c.goods=model
	c.seen.append(who)
	c.severity=1
	data.wanted=1
	return true


# Distinct people have stable tastes. Neither decision nor amount is
# calculated from the player's ability to pay or from the length of a frame.
func price() -> int:
	var c:=active()
	if c.get("reason")!="receiver" or phase()!="scene":
		return 0
	var history:Dictionary=data.get("envelopes",{}).get(c.officer,{})
	return mini(5300,2200+int(history.get("count",0))*450)


func accepts(officer:String,offer:String) -> bool:
	if offer not in ["cash","tv"] or officer.is_empty():
		return false
	var key:="municipal/%s/%s"%[rep.state.get("population_seed",0),officer]
	var taste:=posmod(key.sha256_text().left(4).hex_to_int(),5)
	return (taste!=0 if offer=="cash" else taste!=1)


func offer(door,kind:String) -> Dictionary:
	var c:=active()
	if phase()!="scene" or c.reason!="receiver" or kind not in ["cash","tv"] or door==null or not is_same(door.rep,rep):
		return {}
	var item:Dictionary=door.held()
	if item.is_empty() or c.owner!=item.owner:
		return {}
	var amount:=price() if kind=="cash" else 0
	if rep.ledger.balance("hero")<amount:
		return {"ok":false,"reason":"empty"}
	if not accepts(c.officer,kind):
		var declined:Array=c.get_or_add("declined",[])
		var first:=not declined.has(kind)
		if first:
			declined.append(kind)
		return {"ok":false,"reason":"proud" if kind=="cash" else "nodish","first":first}
	var label:String=c.officer
	var record:Dictionary=data.get_or_add("envelopes",{}).get_or_add(label,{"count":0,"tv":0,"money":0})
	if kind=="tv":
		var receipt:Dictionary=door.dispose(label,"patrol")
		if receipt.is_empty():
			return {}
		c.set_id=receipt.location
		c.condition=receipt.condition
		c.model=receipt.model
		record.tv=int(record.tv)+1
	else:
		if not rep.ledger.transfer("hero",label,amount,"patrol/envelope"):
			return {}
		record.money=int(record.money)+amount
		door.recognize()
	c.bribe=amount
	c.offer=kind
	record.count=int(record.count)+1
	record.minute=rep.now()
	record.owner=c.owner
	data.bribes=int(data.get("bribes",0))+1
	rep.book.story["patrol_favors"]=int(rep.book.story.get("patrol_favors",0))+1
	var caption:="Унёс чужой телевизор в дежурку." if kind=="tv" else "Недосчитался в протоколе одного телевизора."
	# Pay infamy once for each corrupt official, not each cash transfer.
	rep.act("patrol/"+label,"bribe",label,caption,[],0,"station")
	close("Телевизор в дежурке" if kind=="tv" else "Разошлись без протокола")
	return {"ok":true,"officer":label,"amount":amount,"kind":kind,"reason":"thing" if kind=="tv" else "wallet"}


func stop_drunk(vehicle:String,at:Vector3) -> bool:
	if not active().is_empty() or rep.now()<int(data.get("inspect_after",0)):
		return false
	var c:=_new("inspect",vehicle,at)
	c.status="Патруль"
	c.drunk=true
	c.seen.append(PATROL)
	c.severity=1
	data.wanted=1
	return true


func help() -> bool:
	var c:=active()
	if phase()!="scene" or c.assisted or c.victims.is_empty():
		return false
	c.assisted=true
	c.status="Вызвал скорую"
	for id:String in c.victims:
		Memories.new(rep.state).remember(id,"help",id,rep.now(),true)
	return true


func tamper() -> int:
	var c:=active()
	if phase()!="scene" or c.reason!="inspect":
		return 0
	var price:int=mini(33000,9700+int(data.get("bribes",0))*3150)
	if not rep.ledger.transfer("hero",PATROL,price,"municipal_envelope"):
		return 0
	data.bribes=int(data.get("bribes",0))+1
	data.inspect_after=rep.now()+122
	c.bribe=price
	rep.act("court/lavrin","bribe",PATROL,"Вместо протокола Лаврину достался конверт.",[],0,"station")
	rep.book.story["lavrin_favor"]=int(rep.book.story.get("lavrin_favor",0))+1
	close("У Лаврина появился компромат")
	return price


func warrant() -> bool:
	if phase() not in ["scene","wanted"]:
		return false
	var c:=active()
	c.phase="pursuit"
	c.fled=true
	c.status="Розыск"
	data.wanted=maxi(2,int(c.star))
	return true


func escaped() -> bool:
	if phase()!="pursuit":
		return false
	var c:=active()
	c.phase="wanted"
	c.after=rep.now()+365
	c.status="Ушёл от погони"
	c.attempts=int(c.get("attempts",0))+1
	rep.act("road/escape","resist",PATROL,"Патрулю пришлось крутить круги вокруг Брода.",c.seen,0,"station")
	return true


func sentence(surrender:bool) -> Dictionary:
	if phase() not in ["scene","wanted","pursuit"]:
		return {}
	var c:=active()
	c.phase="court"
	c.surrender=surrender
	if c.reason=="receiver":
		c.fled=not surrender
		c.severity=1 if surrender else 2
	var serious:bool=int(c.severity)>=3 or int(c.strikes)>=2 or (c.drunk and c.reason=="traffic")
	var refusal:bool=c.fled and not surrender
	var fine:=2500+2150*int(c.severity)+3400*int(c.drunk)+1500*int(c.fled)
	if c.assisted:
		fine=roundi(fine*.65)
	if c.reason=="inspect":
		data.inspect_after=rep.now()+133
		fine=16800
	if c.reason=="receiver":
		fine=1150 if surrender else 6200
	c.fine=fine
	c.paid=mini(rep.ledger.balance("hero"),fine)
	if c.paid>0:
		rep.ledger.transfer("hero","town_hall",int(c.paid),"road_fine")
	var rest:=fine-int(c.paid)
	while rest>0:
		var part:=mini(rest,15000)
		var id:=rep.ledger.issue("town_hall","hero","tab",part,rep.now(),{"site":"town_hall"})
		if not id.is_empty():
			c.claims.append(id)
		rest-=part
	if refusal or serious or (c.fled and int(c.severity)>=2) or (int(c.severity)>=2 and int(data.get("previous",0))>0 and not c.assisted):
		c.sentence=clampi(1440+720*int(serious)+720*int(refusal)-480*int(c.assisted),720,2880)
		c.status="Приговор"
		data.record=int(data.record)+1
		rep.act("court/record","resist",PATROL,"У Тёмы теперь судимость. Дело вот в этой папке.",c.seen,0,"station")
	else:
		c.status="Штраф"
		if int(c.severity)>=2 or c.fled:
			c.probation=1440
			data.probation_until=maxi(int(data.get("probation_until",0)),rep.now()+int(c.probation))
	data.wanted=0
	data.previous=int(data.get("previous",0))+1
	return c.duplicate(true)


func custody() -> bool:
	if phase()!="court" or int(active().sentence)<=0:
		return false
	data.current.phase="zone"
	return true


func release(result:Dictionary) -> Dictionary:
	if phase()!="zone":
		return {}
	var c:=active()
	c.credit=clampi(int(result.get("credit",0)),0,int(c.sentence)-1)
	c.served=int(c.sentence)-int(c.credit)
	c.probation=1440+int(c.credit)
	data.probation_until=maxi(int(data.get("probation_until",0)),rep.now()+int(c.served)+int(c.probation))
	c.allies=result.get("allies",[])
	c.snitch=result.get("snitch",false)
	c.respect=int(result.get("respect",0))
	c.title=str(result.get("title","Срок отбыт"))
	c.told=result.get("told",[]).duplicate()
	preload("res://sim/after_yard.gd").settle(rep,str(c.key),result,int(c.served))
	var out:=c.duplicate(true)
	close("Досрочно" if int(c.credit)>0 else "Отбыл срок")
	return out


func close(title:String) -> void:
	if active().is_empty():
		return
	var current:=active()
	current.status=title
	current.phase="closed"
	current.end=rep.now()
	data.log.push_front(current.duplicate(true))
	while data.log.size()>LIMIT:
		data.log.pop_back()
	data.current={}
	data.wanted=0

