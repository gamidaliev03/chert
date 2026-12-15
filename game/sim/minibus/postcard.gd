extends RefCounted

## The paper ticket survives a save made between the ride and the visit.
## Apart from the original passenger's identity, the only authority to pay
## is the ticket serial. No amount is accepted from a scene callback.
const Party:=preload("party.gd")
const Rep:=preload("res://sim/infamy.gd")
const TITLE:={"tea":"Чай на площади","concert":"Концерт у часов","rematch":"Реванш у часов"}
const RATE:={"tea":[0,90,135,180],"concert":[0,120,180,240],"rematch":[0,70,105,140]}
const DURATION:={"tea":7,"concert":12,"rematch":6}
const ECHO:={
	"tea":"Артём с подносом лавировал, как Костя на поворотах. Ни один пирог не пропал!",
	"concert":"Слышали, как мы с Артёмом у башни играли? Он на трёх бутылках весь двор собрал!",
	"rematch":"Артём у часов устроил реванш. Победил честно. До сих пор перья из волос достаю."
}
const RETURN:={
	"tea":"Я теперь лимонад только тебе доверяю.",
	"concert":"На следующей площади играем на бис?",
	"rematch":"Подушки оставим дома. А то Костя опять чихать начнёт."
}


static func midnight(minute:int)->int:
	return (floori(minute/1440.)+1)*1440


static func issue(r:Dictionary,offer:Dictionary,serial:int,minute:int)->Dictionary:
	var ticket:Dictionary=r.invitation
	if ticket.is_empty() or not r.get("arrived",false) or not TITLE.has(ticket.get("kind")) or ticket.get("to")!=offer.to:
		return {}
	var seats:Array=offer.passengers
	for i in seats.size():
		var seat:Dictionary=seats[i]
		if ticket.get("id")!=seat.id:
			continue
		if ticket.kind=="rematch" and r.fight!="won":
			return {}
		if ticket.kind!="rematch" and seat.id not in r.helped and seat.id!=r.souvenir:
			return {}
		return {"serial":serial,"id":seat.id,"name":seat.name,"kind":ticket.kind,"to":offer.to,
			"until":midnight(minute+int(offer.minutes)),"seat":i}
	return {}


static func valid(h:Dictionary)->bool:
	var ticket:Dictionary=h.get("invitation",{})
	if not h.get("square_easy",false) is bool:
		return false
	for row:Dictionary in h.get("people",{}).values():
		if row.has("square") and not TITLE.has(row.square):
			return false
	for key:String in ["seat","serial","attempts","renewed"]:
		if not Rep._int(ticket.get(key,0),4 if key=="seat" else 10000000):
			return false
	if not h.get("square",{}) is Dictionary:
		return false
	var book:Dictionary=h.get("square",{})
	if book.is_empty():
		return true
	if not Rep._int(book.get("serial"),10000000) or int(book.serial)>int(h.get("runs",0)):
		return false
	if not Rep._int(book.get("visits"),10000000) or not Rep._int(book.get("minute"),1900000000):
		return false
	if not book.get("kind") in TITLE or not book.get("id") is String or not book.get("name") is String:
		return false
	if not Rep._int(book.get("stars"),3) or not Rep._int(book.get("paid"),240):
		return false
	if not Rep._int(book.get("score"),1000) or grade(int(book.score))!=int(book.stars):
		return false
	if book.paid!=0 and book.paid!=amount(str(book.kind),int(book.stars)):
		return false
	if not book.get("best") is Dictionary or book.best.size()>3:
		return false
	for key:Variant in book.best:
		if not TITLE.has(key) or not Rep._int(book.best[key],1000):
			return false
	return true


static func live(h:Dictionary)->Dictionary:
	var card:Dictionary=h.get("invitation",{})
	if card.is_empty() or not TITLE.has(card.get("kind")) or not card.get("id") is String:
		return {}
	if card.id in ["","hero","driver_kostya","olya","valentina","mayor_kunis","officer_lavrin","ambulance_chief"]:
		return {}
	var serial:=int(card.get("serial",h.get("runs",0)))
	if serial<=int(h.get("square",{}).get("serial",-1)) or serial>int(h.get("runs",0)):
		return {}
	return card


static func seat(h:Dictionary,card:Dictionary)->int:
	if card.has("seat"):
		return clampi(int(card.seat),0,4)
	# Compatibility with the first generation of tickets. A photograph
	# can have been handed to somebody other than the photographer.
	var previous:=str(h.get("people",{}).get(card.id,{}).get("kind",""))
	var original:=Party.DEEDS.find(previous)
	if original in [0,1,2,3,4]:
		return original
	return clampi(int(h.get("latest",{}).get("help",1))-1,0,4)


static func profile(h:Dictionary,population)->Dictionary:
	var card:=live(h)
	if card.is_empty() or population==null or not population.people.has(card.id):
		return {}
	var p:Dictionary=population.people[card.id]
	if int(p.age)<21:
		return {}
	var i:=seat(h,card)
	var woman:=Party._woman(str(p.name))
	var alternatives:=["retired","inspector","courier","student","student"] if woman else ["mikhail","foreman","neighbour","gardener","tenant"]
	var face:=str(Party.KNOWN.get(card.id,alternatives[i]))
	return {"id":card.id,"serial":int(card.get("serial",h.get("runs",0))),
		"seat":i,"name":p.name,"age":int(p.age),"woman":woman or face in ["lida","retired","rita"],"face":face,
		"kind":card.kind,"until":int(card.get("until",0)),"attempts":int(card.get("attempts",0)),
		"picture":h.get("people",{}).get(card.id,{}).get("kind","")=="souvenir",
		"best":int(h.get("square",{}).get("best",{}).get(card.kind,0))}


static func renew(h:Dictionary,minute:int)->bool:
	var card:=live(h)
	if card.is_empty() or minute<int(card.get("until",0)):
		return false
	card.until=midnight(minute)
	card.renewed=mini(10000000,int(card.get("renewed",0))+1)
	return true


static func amount(kind:String,stars:int)->int:
	return int(RATE[kind][clampi(stars,0,3)]) if RATE.has(kind) else 0


static func settle(h:Dictionary,rep:Rep,r:Dictionary)->Dictionary:
	var card:=live(h)
	if card.is_empty() or card.id!=r.get("id") or card.kind!=r.get("kind") or rep.now()>=int(card.get("until",0)):
		return {}
	var serial:=int(card.get("serial",h.get("runs",0)))
	if r.get("serial")!=serial or r.get("state")!="won" or not Rep._int(r.get("score"),1000):
		return {}
	var stars:=grade(int(r.score))
	if stars<1 or stars!=r.get("stars"):
		return {}
	var previous:Dictionary=h.get("square",{})
	var best:Dictionary=previous.get("best",{}).duplicate()
	var who:String=card.id
	var kind:String=card.kind
	var minute:=rep.now()
	var old:=int(best.get(kind,0))
	best[kind]=maxi(old,int(r.score))
	var receipt:={"serial":serial,"id":who,"name":card.name,"kind":kind,"minute":minute,
		"visits":int(previous.get("visits",0))+1,"stars":stars,"score":int(r.score),
		"paid":0,"best":best,"record":int(r.score)>old}
	# Consume the invitation before emitting a receipt or touching the
	# ledger. Retrying the same callback after a load is a no-op.
	h.square=receipt
	h.invitation={}
	var money:=amount(kind,stars)
	if rep.ledger.transfer("jobs","hero",money,"clock/"+kind):
		receipt.paid=money
	var notes:Dictionary=h.get_or_add("people",{})
	var note:Dictionary=notes.get(who,{})
	notes.erase(who)
	note.minute=minute
	note.square=kind
	# Keep previous transgressions, including a same-day wallet attempt.
	if int(note.get("day",-1))!=floori(minute/1440.):
		note.erase("attempted")
	note.day=floori(minute/1440.)
	notes[who]=note
	while notes.size()>56:
		notes.erase(notes.keys().front())
	var papers:Array=h.get_or_add("papers",[])
	papers.append({"from":who,"to":"driver_kostya","kind":"clock_"+kind,"minute":minute,"line":ECHO[kind]})
	while papers.size()>18:
		papers.pop_front()
	return receipt.duplicate(true)


static func grade(score:int)->int:
	return int(score>=400)+int(score>=680)+int(score>=870)
