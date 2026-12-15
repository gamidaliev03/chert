extends RefCounted

## The people in the cabin come from the two towns. Debiting the same wallet
## as a kiosk or the lift home keeps a second encounter from minting cash.
const Postcard:=preload("res://sim/minibus/postcard.gd")
const Party:=preload("res://sim/minibus/party.gd")
const Rep:=preload("res://sim/infamy.gd")
const Population:=preload("res://sim/population.gd")
const DRIVER:="driver_kostya"
const LAST:=18
const CLOSE:={"lida":1,"lekha":2,"timur":3,"rita":4,"sanya":4,"petrovich":3,"mikhailych":2,"zhenya":1}
const WORK:={"seat":"Ты нам пироги спас. Держи место.","tickets":"Билет в рамку повесили!","rescue":"Бабочку ещё не потерял?","duet":"Опять споём? Я возьму повыше.","photo":"У нас полдома на том снимке.","souvenir":"Твою фотографию мама в сервант поставила.","duel":"После тебя пол в перьях. Будет реванш?","reported":"У меня до сих пор номер заявления есть."}
var rep:Rep
var people:Population
var history:Dictionary
var manifest:Dictionary={}
var offer:Dictionary={}


func _init(source:Rep, census:Population) -> void:
	rep=source
	people=census
	history=source.book.story.get_or_add("seats",{})
	history.get_or_add("runs",0)
	history.get_or_add("people",{})
	history.get_or_add("papers",[])
	history.get_or_add("latest",{})
	history.get_or_add("invitation",{})
	history.get_or_add("quiet",0)
	history.get_or_add("accused",0)


static func valid(raw:Variant) -> bool:
	if not raw is Dictionary:
		return false
	if raw.is_empty():
		return true
	for key in ["runs","quiet","accused"]:
		if not Rep._int(raw.get(key,0),10000000):
			return false
	for key in ["people","latest","invitation"]:
		if not raw.get(key,{}) is Dictionary:
			return false
	if not raw.get("papers",[]) is Array or raw.get("papers",[]).size()>LAST or raw.get("people",{}).size()>56:
		return false
	for id:Variant in raw.get("people",{}):
		if not id is String or not raw.people[id] is Dictionary:
			return false
		var row:Dictionary=raw.people[id]
		if not Rep._int(row.get("minute",0),1900000000) or not Rep._int(row.get("day",0),1900000):
			return false
		if not row.get("kind","") is String:
			return false
		for flag in ["attempted","saw","victim","lost","woman"]:
			if not row.get(flag,false) is bool:
				return false
	var pass_item:Dictionary=raw.get("invitation",{})
	if not pass_item.is_empty():
		for key in ["id","name","to"]:
			if not pass_item.get(key) is String or pass_item[key].is_empty() or pass_item[key].length()>120:
				return false
		if not pass_item.get("kind","") in ["tea","concert","rematch"] or not Rep._int(pass_item.get("until",-1),1900000000):
			return false
	if raw.has("court"):
		var filing:Variant=raw.court
		if not filing is Dictionary or not filing.get("jail") is bool or not filing.get("who") is String or filing.who.is_empty():
			return false
		if not filing.get("seen") is Array or filing.seen.size()>5 or not filing.who in filing.seen:
			return false
		for witness:Variant in filing.seen:
			if not witness is String or witness.is_empty() or witness.length()>120:
				return false
	for line:Variant in raw.get("papers",[]):
		if not line is Dictionary or not line.get("line") is String:
			return false
	return Postcard.valid(raw)


func memory(id:String) -> String:
	var note:Dictionary=history.people.get(id,{})
	if int(note.get("minute",-50000))+7200<rep.now():
		return ""
	if note.has("square") and Postcard.RETURN.has(note.square):
		return Postcard.RETURN[note.square]
	if note.get("victim",false):
		return "Эй! В прошлый раз я за тобой по всему салону бегал." if not note.get("woman",false) else "Сумку сегодня лучше на коленях подержу."
	if note.get("lost",false):
		return "В прошлый раз тут деньги пропали. Никто не находил?"
	if note.get("saw",false):
		return "Про твою поездку уже весь дом знает."
	return WORK.get(str(note.get("kind","")),"")


func _purse(id:String) -> int:
	if id=="sanya" or rep.state.wallets.has(id):
		return rep.ledger.balance(id)
	return int(people.current_profile(id).get("wallet",0))


func _on_duty(id:String) -> bool:
	var current:=people.at(rep.now(),id)
	return str(current.get("activity","")) not in ["home","visiting","waiting","walking"]


func plan(source:String,destination:String,route:String,minutes:int,exclude:Dictionary={}) -> Dictionary:
	manifest.clear()
	offer.clear()
	if exclude.has(DRIVER) or not people.records.has(source) or not people.records.has(destination):
		return {}
	var now:=rep.now()
	var day:=floori(now/1440.)
	var visit:=int(history.runs)
	var seed_value:=absi((source+"/"+destination+"/"+route+"/"+str(int(people.seed))+"/"+str(day)).hash())
	var blacklist:=exclude.duplicate()
	var pool:={}
	for town in [source,destination]:
		for id:String in people.records[town].residents:
			if blacklist.has(id) or id==DRIVER or id in ["hero","mayor_kunis","officer_lavrin","ambulance_chief","valentina","olya"]:
				continue
			if int(people.people[id].age)<21:
				continue
			pool[id]=people.people[id]
	var supplied:=[]
	var occupied:={}
	for id:String in CLOSE:
		var seat:int=CLOSE[id]
		if not pool.has(id) or _on_duty(id) or occupied.has(seat):
			continue
		if posmod(seed_value+visit*3+id.hash(),5)==1:
			continue
		occupied[seat]=true
		supplied.append({"id":id,"role":Party.ROLES[seat]})
	# The deterministic picker varies by run. A reserved or working actor
	# goes back to their actual job and is replaced before the fare is shown.
	var quoted:={}
	var plan_data:={"from":source,"to":destination,"route":route,"visit":visit,"minutes":maxi(minutes,1),
		"seed":seed_value,"reason":"travel","passengers":supplied,"exclude":blacklist}
	for retry in 18:
		var party:=Party.new(plan_data,pool)
		quoted.clear()
		for person in party.people:
			var id:String=person.id
			if not pool.has(id) or _on_duty(id):
				blacklist[id]=true
				continue
			quoted[id]=person
		if quoted.size()==5:
			break
	if quoted.size()!=5:
		return {}
	var tickets:=[]
	for id:String in quoted:
		var row:Dictionary=quoted[id]
		var remembered:Dictionary=history.people.get(id,{})
		var brought:bool=int(remembered.get("day",-1))!=day or not remembered.get("attempted",false)
		var quote:=mini(3500,_purse(id)) if brought and posmod(id.hash()+day+seed_value,5)!=0 else 0
		manifest[id]={"cash":quote,"woman":row.woman,"name":row.name}
		tickets.append({"id":id,"role":row.role,"cash":quote,"name":row.name,"age":row.age,"remember":memory(id)})
	plan_data.passengers=tickets
	offer=plan_data
	return offer


func _remember(id:String,kind:String,stamp:int,info:Dictionary={}) -> void:
	var previous:Dictionary=history.people.get(id,{})
	var day:=floori(stamp/1440.)
	var note:Dictionary={"minute":stamp,"day":day,"kind":kind,"woman":manifest.get(id,{}).get("woman",false)}
	if int(previous.get("day",-1))==day:
		for key:String in ["attempted","saw","lost","victim"]:
			if previous.get(key,false):
				note[key]=true
	note.merge(info,true)
	history.people.erase(id)
	history.people[id]=note
	while history.people.size()>56:
		history.people.erase(history.people.keys().front())


func _check(r:Dictionary) -> bool:
	if offer.is_empty() or r.get("practice",true) or r.get("left",true) or int(history.runs)!=int(offer.visit):
		return false
	for k in ["from","to","visit","route","minutes"]:
		if r.get(k)!=offer[k]:
			return false
	if r.outcome not in ["arrived","reported","jailed"]:
		return false
	var pending:={}
	for a:Dictionary in r.attempts:
		if not manifest.has(a.id) or pending.has(a.id) or a.amount!=manifest[a.id].cash or int(a.amount)>_purse(a.id):
			return false
		pending[a.id]=true
	for id:String in r.witnesses:
		if not manifest.has(id):
			return false
	var reward:=0
	for i in r.helped.size():
		if i>=5 or offer.passengers[i].id!=r.helped[i]:
			return false
		reward+=Party.TIP[i]
	return int(r.bonus)==(reward if r.outcome=="arrived" else 0)


func settle(r:Dictionary) -> Dictionary:
	if not _check(r):
		return {}
	# Stamp before playing any sound, court scene or destination callback.
	history.runs=int(history.runs)+1
	var minute:=rep.now()
	var summary:={"serial":int(history.runs),"from":offer.from,"to":offer.to,"route":offer.route,
		"outcome":r.outcome,"minute":minute,"paid":0,"reward":0,"trouble":false,"kept":0,
		"stars":r.stars,"help":r.helped.size(),"duel":r.fight,"photo":r.souvenir}
	for story:Dictionary in r.stories:
		if manifest.has(story.from) and manifest.has(story.to):
			_remember(story.from,story.kind,minute)
			var paper:=story.duplicate()
			paper.minute=minute
			history.papers.append(paper)
			if history.papers.size()>LAST:
				history.papers.pop_front()
	if r.bonus>0 and rep.ledger.transfer("jobs","hero",int(r.bonus),"bus_festival"):
		summary.reward=r.bonus
	for a:Dictionary in r.attempts:
		var id:String=a.id
		var amount:=int(a.amount)
		var took:=0
		if a.kept and amount>0:
			if id!="sanya":
				rep.state.wallets.get_or_add(id,_purse(id))
			if rep.ledger.transfer(id,"hero",amount,"bus_purse"):
				took=amount
				summary.paid+=amount
		if a.kept:
			summary.kept+=1
		_remember(id,"wallet",minute,{"attempted":true,"victim":a.noticed,"lost":took>0})
		if a.noticed:
			history.accused=int(history.accused)+1
			summary.trouble=true
			var label:="Перетряхнул пустой кошелёк в маршрутке." if amount==0 else ("Из маршрутки Зуев вышел с моими деньгами." if took>0 else "Весь салон из-за кошелька встал.")
			var key:="cabin/"+id
			var first:bool=int(history.accused)<=40 and rep.act(key,"grab",id,label,r.witnesses,took,"station",offer.to)
			if not first:
				if took>0:
					rep.ledger.issue(id,"hero","tab",took,minute,{"site":id})
				_credit()
			for witness:String in r.witnesses:
				if witness!=id:
					_remember(witness,a.reaction,minute,{"saw":true})
		elif a.kept:
			# No witness is invented when a person only discovers a loss later.
			history.quiet=int(history.quiet)+1
			_credit()
	var invitation:=Postcard.issue(r,offer,int(history.runs),minute)
	if not invitation.is_empty():
		history.invitation=invitation
	history.latest=summary
	offer={}
	return summary.duplicate()


func _credit() -> void:
	var wire:Dictionary=rep.book.story.get_or_add("wire",{})
	wire.repeats=mini(10000,int(wire.get("repeats",0))+1)
	rep.book.currency=mini(10000000,int(rep.book.currency)+1)

