extends RefCounted

## A running dare is part of the same ledger as a full mission. Starting
## another dare suspends the old one. A day changing during a run never
## wipes the player's work or awards the same run twice.
const Rep:=preload("res://sim/infamy.gd")
const Wire:=preload("res://sim/street_wire.gd")
const KINDS:=["pass","horn","air","wake"]
const DEF:={
	"pass":["Обратный пас","Тележка","Раскрути двор на игру в пас. Поймай два ответа или подставь игрока на глазах у своих.","V  тележка    G  бросок","cart",640,550],
	"horn":["Свадьбы не будет","Чужие ключи","Кто-то отменил торжество, а кортеж уже в пути. Гуди в двух точках. Кому припишут шум, решишь на парковке.","F  сесть и выйти    G  гудок","shame",920,900],
	"air":["Разогрев","Самокат","У входа в «Полночь» пустует сцена. Укради внимание публики на самокате. Реши, куда увести зрителей.","R  самокат    Пробел → C","stunt",760,450],
	"wake":["Тихий час","Подъезд","В доме выбирают старшего. Постучи в три двери, пока все дома. Помоги жильцам или дай концерт под окном.","N  подъезд    E  стук    G  гудок","neighbors",810,680],
}
const CALLS:=["Садовая","У клуба","У рынка","У казино"]
const STOPS:=[Vector3(9.,.04,185.),Vector3(7.1,.04,81.),Vector3(10.,.04,61.3),Vector3(9.,.04,125.)]
const CALL_ID:=["brod","boulevard","market","square"]
const STORY_KEEP:=16
var rep:Rep
var logbook:Dictionary


func _init(source:Rep) -> void:
	rep=source
	logbook=rep.book.story.get_or_add("wire",{})
	logbook.get_or_add("items",[])
	logbook.get_or_add("jobs",{})
	logbook.get_or_add("marks",{})
	logbook.get_or_add("active","")
	logbook.get_or_add("count",0)
	logbook.get_or_add("repeats",0)


static func valid(data:Variant) -> bool:
	if not data is Dictionary or not data.get("items",[]) is Array or data.get("items",[]).size()>STORY_KEEP:
		return false
	for counter in ["count","repeats"]:
		if not Rep._int(data.get(counter,0),10000 if counter=="repeats" else 1900000000):
			return false
	if not data.get("jobs",{}) is Dictionary or not data.get("marks",{}) is Dictionary:
		return false
	for key in data.get("jobs",{}):
		if key not in KINDS or not data.jobs[key] is Dictionary:
			return false
		var q:Dictionary=data.jobs[key]
		if not q.has_all(["key","day","phase","person","vehicle","first","other","bells","place"]):
			return false
		if q.key!=key or not Rep._int(q.phase,2 if key=="horn" else 1) or not q.person is String or not q.vehicle is String or q.vehicle not in Rep.CARS+[""]:
			return false
		if not Rep._int(q.bells,3) or not Rep._int(q.day,1900000) or not Rep._int(q.first,3) or not Rep._int(q.other,3) or not q.get("answered",{}) is Dictionary or not q.get("seen",[]) is Array:
			return false
		if key=="horn" and int(q.phase)>0 and q.vehicle=="":
			return false
		if int(q.first)<0 or int(q.first)>=STOPS.size() or int(q.other)<0 or int(q.other)>=STOPS.size() or not q.place is Array or q.place.size()!=3:
			return false
		for v in q.place:
			if not (v is float or v is int) or not is_finite(v):
				return false
	for row in data.get("items",[]):
		if not row is Dictionary or not row.has_all(["key","when","kind","owner","seen","caption","district","place","bad"]) or row.key not in KINDS or not row.seen is Array or not row.bad is bool:
			return false
	for key in data.get("marks",{}):
		if key not in KINDS or not data.marks[key] is Dictionary:
			return false
		var stamp:Dictionary=data.marks[key]
		if not Rep._int(stamp.get("day",-1),1900000) or not Rep._int(stamp.get("hits",-1),1900000) or not Rep._int(stamp.get("peace",-1),1900000):
			return false
		if not stamp.get("last") is Dictionary or not stamp.last.has_all(["key","when","bad","caption","owner"]):
			return false
	var active:String=str(data.get("active",""))
	return active=="" or data.get("jobs",{}).has(active)


func today() -> int:
	return maxi(0,floori(rep.now()/1440.))


func running() -> Dictionary:
	return logbook.jobs.get(logbook.active,{})


func done(key:String) -> bool:
	return int(logbook.marks.get(key,{}).get("day",-1))>=today()


func choose(key:String) -> bool:
	if key not in KINDS or done(key):
		return false
	if logbook.active==key:
		logbook.active=""
		return true
	var d:=today()
	# On the first day the car can be picked up outside the hero's door.
	var a:=posmod(d,4)
	var b:=posmod(d+1+int(d%3==2),4)
	logbook.jobs.get_or_add(key,{"key":key,"day":d,"phase":0,"person":"","vehicle":"",
		"first":a,"other":b,"bells":0,"place":[0.,0.,0.],"house":"","answered":{}})
	logbook.active=key
	return true


func _advance(q:Dictionary,phase:int,message:String) -> Dictionary:
	q.phase=phase
	return {"step":phase,"line":message,"complete":false}


func _result(q:Dictionary,bad:bool,owner:String,line:String,seen:Array,area:String) -> Dictionary:
	var key:=str(q.key)
	if logbook.active!=key or done(key) or owner in ["","hero"]:
		return {}
	var names:=[]
	for eye in seen:
		if eye is String and not eye in ["","hero",owner] and not eye in names and names.size()<5:
			names.append(eye)
	var detail:Array=DEF[key]
	var entry:={"key":key,"when":rep.now(),"kind":detail[4],"owner":owner,"seen":names,
		"district":area,"place":"street","bad":bad,"caption":line,"back":not bad}
	var serial:="dare/"+key
	var pay:=0
	var reward:=0
	var earned:=0
	var rec:Dictionary=logbook.marks.get_or_add(key,{"hits":0,"peace":0})
	if q.key=="wake":
		entry.by=str(q.get("answered",{}).get(owner,""))
	if bad:
		rec.hits=int(rec.hits)+1
		var cost:int=detail[6]
		var town:="brod" if area.begins_with("brod_") or area in ["market","square","boulevard","fairground"] else ("bereg" if area=="bereg_night" else area)
		var site:="market" if area=="market" else "yard"
		var incident:=rep.act(serial,entry.kind,owner,line,names,cost,site,town)
		if incident:
			rep.book.acts[serial].street=area
			pay=cost if str(rep.book.acts[serial].bill)!="" else 0
			earned=int(Rep.MARKS[entry.kind])
		else:
			# Repeats are accounted for in a bounded journal. Never create
			# hundreds of tiny debts or overwrite a named original claimant.
			var dues:=rep.ledger.credit.unpaid(owner)
			if dues.is_empty():
				var bill:=rep.ledger.issue(owner,"hero","tab",cost,rep.now(),{"site":owner})
				if not bill.is_empty():
					pay=cost
			if int(logbook.repeats)<10000:
				logbook.repeats=int(logbook.repeats)+1
				rep.book.currency=int(rep.book.currency)+1
				earned=1
				rep.crest()
	else:
		rec.peace=int(rec.peace)+1
		var budget:=rep.ledger.balance("jobs")
		reward=mini(budget,int(detail[5]))
		if reward>0:
			if not rep.ledger.transfer("jobs","hero",reward,"dare/"+key):
				reward=0
			else:
				reward+=rep.ledger.tip(reward,"dare/"+key)
	entry.paid=reward
	entry.due=pay
	entry.points=earned
	rec.day=today()
	rec.last=entry.duplicate(true)
	logbook.items.append(entry)
	while logbook.items.size()>STORY_KEEP:
		logbook.items.pop_front()
	logbook.count=int(logbook.count)+1
	logbook.jobs.erase(key)
	logbook.active=""
	return {"complete":true,"line":line,"key":key,"entry":entry,"step":3}


func contact(event:String,actor:String,at:Vector3,area:String,observers:Array=[],details:Dictionary={}) -> Dictionary:
	var q:=running()
	if q.is_empty() or not at.is_finite() or done(q.key) or area=="":
		return {}
	var stage:=int(q.phase)
	match str(q.key):
		"pass":
			if actor in ["","hero"]:
				return {}
			if event=="catch":
				if stage==0:
					q.person=actor
					return _advance(q,1,"Пас принят! Ещё один или подстава?")
				if stage==1:
					return _result(q,false,actor,"Пас без потерь. Соседи сложились на приз.",[],area)
			if event=="bump" and stage==1:
				var line:="После паса Зуев зацепил меня тележкой!" if q.person==actor else "Зуев затеял игру. Мне достались колёса!"
				return _result(q,true,actor,line,observers,area)
		"horn":
			var car:=str(details.get("car",""))
			if car not in Rep.CARS or actor in ["","hero"] or (stage>0 and car!=q.vehicle):
				return {}
			if event=="horn" and stage<2:
				var place:=int(q.first if stage==0 else q.other)
				if at.distance_to(STOPS[place])>13.:
					return {}
				q.person=actor
				q.seen=observers.slice(0,5)
				q.vehicle=car
				return _advance(q,stage+1,"Услышали! Теперь ко второму окну." if stage==0 else "Верни машину или брось её у чужого окна.")
			if event=="park" and stage==2 and car==q.vehicle and actor==q.person:
				var home:bool=details.get("home",false)
				if not home and at.distance_to(STOPS[int(q.other)])>16.:
					return {}
				return _result(q,not home,actor,"Машину вернули к дому. Кортеж распущен." if home else "Гудел Зуев, а машину бросил мою.",q.get("seen",[]),CALL_ID[int(q.other)])
		"air":
			if event=="trick" and stage==0 and at.distance_to(STOPS[1])<=18.:
				return _advance(q,1,"Разогрев! Уведи шоу на рынок или к дому.")
			if event=="trick" and stage==1:
				if at.distance_to(STOPS[2])<=14.:
					return _result(q,true,"olya","Зуев увёл наш вечер к торговым рядам.",observers,area)
				if at.distance_to(STOPS[0])<=14.:
					return _result(q,false,"olya","Клуб получил свой ролик, двор — свой трюк.",observers,area)
		"wake":
			if event=="knocks" and not str(details.get("house","")).is_empty():
				if stage==1 and int(details.get("tasks",0))>0:
					return _result(q,false,q.person,"Помог жильцам. Даже консьержка смягчилась.",[],area)
				if stage!=0 or int(details.get("knocks",0))<=0:
					return {}
				var answered:Dictionary=q.get_or_add("answered",{})
				var prior:=answered.size()
				for person:String in details.get("people",{}):
					if answered.size()>=3:
						break
					if person not in ["","hero"]:
						answered[person]=str(details.people[person])
				if answered.size()==prior:
					return {}
				q.bells=answered.size()
				if int(q.bells)<3:
					return _advance(q,0,"Ответили из разных квартир   %d/3"%int(q.bells))
				q.person=str(answered.keys().back())
				q.house=str(details.house)
				q.place=[at.x,at.y,at.z]
				if int(details.get("tasks",0))>0:
					return _result(q,false,q.person,"Помог жильцам. Даже консьержка смягчилась.",[],area)
				return _advance(q,1,"Помоги в подъезде или гуди у дома.")
			if event=="horn" and stage==1 and at.distance_to(Vector3(q.place[0],q.place[1],q.place[2]))<28.:
				return _result(q,true,q.person,"Стучал в двери, потом сигналил под окнами!",observers,area)
	return {}
