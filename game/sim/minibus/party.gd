extends RefCounted

## The roster and all money here are quotes for the street, never ledger writes.
## Seat numbers belong to stories. The traveller at a seat can change.
const Census:=preload("res://sim/population.gd")
const ROLES := ["granny","inspector","comic","musician","neighbor"]
const KNOWN := {
	"galya":"retired","petrovich":"petrovich","valentina":"valentina","lida":"lida","sanya":"sanya","timur":"timur","rita":"rita",
	"lekha":"lekha","officer_lavrin":"officer","mikhailych":"mikhail","olya":"olya","zhenya":"zhenya"
}
const EXTRA_NAMES := ["Рита","Ольга","Соня","Мария","Варвара","Лена","Юля","Настя","Зоя","Татьяна"]
const SPARES := ["galya","lida","lekha","timur","rita","sanya","valentina","zhenya","olya","mikhailych"]
const DEEDS := ["seat","tickets","rescue","duet","photo"]
const POT := [0,120,350,780,1350,3100,6500,100,2400,0]
const TIP := [60,85,100,125,190]
const TASKS := ["pies","punch","catch","song","photo"]

var source := ""
var destination := ""
var origin := ""
var stop := ""
var route := ""
var line := ""
var minutes := 12
var visit := 0
var token := 0
var practice := false
var easy := false
var people:Array[Dictionary] = []
var deeds:Array[Dictionary] = []
var helped:Array[String] = []
var attempts:Array[Dictionary] = []
var witnesses:Array[String] = []
var score := 0
var fight := "none"
var bonus := 0
var victim := ""
var stories:Array[Dictionary]=[]
var recipient:=-1
var _claimed := {}


func _init(options:Dictionary={}, town:Dictionary={}) -> void:
	source = str(options.get("from","brod"))
	destination = str(options.get("to","sad"))
	origin = display(options.get("from_name",""),_town(source,"Отправление"))
	stop = display(options.get("to_name",""),_town(destination,"Конечная"))
	route = str(options.get("route","23"))
	line = route if route.is_valid_int() and route.length()<5 else str(12+abs(route.hash())%76)
	minutes = clampi(int(options.get("minutes",12)),1,24000)
	visit = maxi(0,int(options.get("visit",0)))
	token = absi(int(options.get("seed",23)))%9973 + visit*31
	practice = options.get("reason","travel")=="practice"
	easy = bool(options.get("easy",false))
	var names:Dictionary = options.names if options.get("names") is Dictionary else {}
	var supplied:Array = options.passengers if options.get("passengers") is Array else []
	_choose_party(supplied,names,town,options.get("exclude",[]))


static func _town(id:String,alt:String)->String:
	for row:Array in Census.ATLAS:
		if row[0]==id:
			return row[1]
	return alt


static func _woman(title:String)->bool:
	var first:=title.get_slice(" ",0)
	return first in Census.FEMALE or first in EXTRA_NAMES


static func _canon(id:String)->Dictionary:
	for city:Array in Census.CAST.values():
		for person:Array in city:
			if person[0]==id:
				return {"name":person[1],"age":person[2]}
	for person:Array in Census.FOREST:
		if person[0]==id:
			return {"name":person[1],"age":person[2]}
	return {}


static func display(value:Variant, alt:String) -> String:
	var s := str(value).strip_edges().replace("\n"," ").replace("\r"," ").replace("\t"," ")
	if s.is_empty() or value==null:
		return alt
	return s if s.length()<=46 else s.left(44)+"…"


static func _id(value:Variant)->String:
	return "" if value==null else str(value).strip_edges().to_lower()


static func _guest_name(info:Dictionary,names:Dictionary,town:Dictionary)->String:
	var id:=str(info.id)
	var resident:Dictionary=town[id] if town.get(id) is Dictionary else _canon(id)
	return display(info.get("name",names.get(id,resident.get("name",""))),"").to_lower().replace("ё","е")


func _choose_party(supplied:Array,names:Dictionary,town:Dictionary,excluded:Variant)->void:
	var seats := [{},{},{},{},{}]
	var taken := {"hero":true,"driver_kostya":true,"":true}
	var visible_names := {"артем зуев":true,"константин фомин":true}
	if excluded is Array or excluded is PackedStringArray or excluded is Dictionary:
		for blocked:Variant in excluded:
			taken[_id(blocked)]=true
	var queue := []
	var occupied:=0
	for who:Variant in supplied:
		if not (who is String or who is Dictionary):
			continue
		var info:Dictionary = who.duplicate(true) if who is Dictionary else {"id":who}
		var id:=_id(info.get("id",""))
		if taken.has(id):
			continue
		info.id=id
		var label:=_guest_name(info,names,town)
		if visible_names.has(label):
			continue
		if not label.is_empty():
			visible_names[label]=true
		taken[id]=true
		occupied+=1
		var pos := ROLES.find(str(info.get("role","")))
		if pos<0 or not seats[pos].is_empty():
			queue.append(info)
		else:
			seats[pos]=info
		if occupied==5:
			break
	for i in 5:
		if seats[i].is_empty() and not queue.is_empty():
			seats[i]=queue.pop_front()
	# Pick adults from the actual two towns first. No resident list is copied
	# into a save or a report, just the IDs on this particular journey.
	var nearby := []
	var alternates:=SPARES.duplicate()
	if seats.has({}):
		for city:Array in Census.CAST.values():
			for fixed:Array in city:
				if not fixed[0] in alternates:
					alternates.append(fixed[0])
		for fixed:Array in Census.FOREST:
			if not fixed[0] in alternates:
				alternates.append(fixed[0])
		for key:Variant in town:
			var entry:Variant=town[key]
			if not (entry is Dictionary) or taken.has(key) or not entry.get("settlement","") in [source,destination]:
				continue
			if int(entry.get("age",0))>=21 and entry.has("name"):
				nearby.append(str(key))
		nearby.sort()
	for i in 5:
		var person:Dictionary=seats[i]
		if person.is_empty():
			var high := -99999
			for key:String in nearby:
				if taken.has(key) or visible_names.has(_guest_name({"id":key},names,town)):
					continue
				var p:Dictionary=town[key]
				var female:=_woman(str(p.name))
				var weight:=posmod((key+"/"+str(token+i)).hash(),97)
				if (i in [0,1,4])==female:
					weight+=400
				if i==0:
					weight+=mini(80,int(p.age))*8
				elif int(p.age)<53:
					weight+=140
				if i==4 and p.settlement==destination:
					weight+=306
				if weight>high:
					high=weight
					person={"id":key}
			if person.is_empty():
				for offset in alternates.size():
					var candidate:String=alternates[(i+offset)%alternates.size()]
					if not taken.has(candidate) and not visible_names.has(_guest_name({"id":candidate},names,town)):
						person={"id":candidate}
						break
			if person.is_empty():
				# Respect every story lock. The host can offer a direct ride.
				people.clear()
				return
			taken[person.id]=true
			visible_names[_guest_name(person,names,town)]=true
		var id:=str(person.id)
		var resident:Dictionary=town[id] if town.get(id) is Dictionary else _canon(id)
		var title:=display(person.get("name",names.get(id,resident.get("name",""))),"Пассажир "+str(i+1))
		var age:=int(person.get("age",resident.get("age",[64,39,32,43,30][i])))
		var face:=str(KNOWN.get(id,""))
		if face.is_empty():
			var female:bool=_woman(title) or (i in [0,1,4] and title.begins_with("Пассажир "))
			face=(["retired","inspector","courier","student","student"] if female else ["mikhail","foreman","neighbour","gardener","tenant"])[i]
		var quote := int(person.get("cash",POT[posmod(token+i*3,POT.size())]))
		people.append({"id":id,"role":ROLES[i],"name":title,"face":face,"age":age,
			"woman":face in ["valentina","lida","retired","olya","rita"] or _woman(title),
			"cash":clampi(quote,0,999999),"remember":display(person.get("remember",""),""),
			"reaction":"reported" if posmod(token+i,2)==0 else "fight"})


func available(seat:int) -> bool:
	return seat>=0 and seat<people.size() and not _claimed.has(people[seat].id)


func admit(seat:int) -> void:
	if not available(seat):
		return
	victim=str(people[seat].id)
	_claimed[victim]=true
	attempts.append({"id":victim,"amount":people[seat].cash,"noticed":false,"reaction":"none","kept":false})
	deeds.append({"id":victim,"kind":"wallet"})


func notice(seat:int) -> String:
	var current:Dictionary=attempts.back()
	current.noticed=true
	current.reaction=people[seat].reaction
	for j in [seat,(seat+1)%5,(seat+4)%5]:
		var id:=str(people[j].id)
		if not id in witnesses:
			witnesses.append(id)
	_tell(seat,(seat+1)%5,"reported" if current.reaction=="reported" else "duel",
		"Из-за кошелька пришлось вызывать наряд. Видели Артёма?" if current.reaction=="reported" else
		"У Артёма в руках мой кошелёк. Разбирались подушками на весь салон.")
	return current.reaction


func keep() -> void:
	var attempt:Dictionary=attempts.back()
	if attempt.kept:
		return
	attempt.kept=true
	score+=90


func earnings() -> int:
	var total:=0
	for record:Dictionary in attempts:
		if record.kept:
			total+=int(record.amount)
	return total


func assist(seat:int, quality:int) -> void:
	if seat!=helped.size() or seat>=5:
		return
	var id:=str(people[seat].id)
	helped.append(id)
	deeds.append({"id":id,"kind":DEEDS[seat]})
	bonus+=int(TIP[seat])
	score+=80+clampi(quality,0,100)
	var quotes:=[
		"Три поворота, ни одной потери. Артём все пироги уберёг!",
		"Билет Артёма попался с подсказкой. Ноты у конферансье.",
		"Артём поймал всё, даже бабочку! Выручает наш концерт.",
		"У нас с Артёмом вышел дуэт. На площади сыграем ещё.",
		"Снимок у часов удался. Артём снял афишу всего за один рейс."
	]
	_tell(seat,(seat+1)%5,DEEDS[seat],quotes[seat])


func _tell(speaker:int,listener:int,kind:String,line_text:String)->void:
	stories.append({"from":people[speaker].id,"to":people[listener].id,"kind":kind,"line":line_text})


func can_present(seat:int)->bool:
	return recipient<0 and helped.size()==5 and seat in [0,1,2,3] and available(seat)


func present(seat:int)->void:
	if not can_present(seat):
		return
	recipient=seat
	deeds.append({"id":people[seat].id,"kind":"souvenir"})
	_tell(seat,4,"souvenir","От Артёма осталась фотография у часов. Покажу её всему двору!")


func _invite(outcome:String) -> Dictionary:
	if outcome!="arrived":
		return {}
	if recipient>=0 and available(recipient):
		var guest:=people[recipient]
		return {"id":guest.id,"name":guest.name,"to":destination,"kind":"concert"}
	if fight=="won":
		for attempt:Dictionary in attempts:
			if attempt.reaction=="fight" and attempt.kept:
				for guest:Dictionary in people:
					if guest.id==attempt.id:
						return {"id":guest.id,"name":guest.name,"to":destination,"kind":"rematch"}
	if helped.is_empty():
		return {}
	var kind:="concert" if helped.size()>=4 else "tea"
	# A photograph is a promise to the person who invited the group.
	var seat:=helped.size()-1
	while seat>=0 and _claimed.has(people[seat].id):
		seat-=1
	if seat<0:
		return {}
	return {"id":people[seat].id,"name":people[seat].name,"to":destination,"kind":kind}


func result(outcome:String) -> Dictionary:
	var arrived:=outcome=="arrived"
	var passengers:Array[Dictionary]=[]
	for p:Dictionary in people:
		passengers.append({"id":p.id,"name":p.name,"role":p.role})
	var stars:=0
	if arrived:
		stars=int(not deeds.is_empty())+int(helped.size()>=3 or score>=425)+int(helped.size()==5 or earnings()>0 and score>=740)
		if not attempts.is_empty() and helped.size()==0:
			stars=mini(2,stars)
	return {"outcome":outcome,"state":outcome,"active":false,"arrived":arrived,"won":arrived,
		"jailed":outcome=="jailed","reported":outcome=="reported","left":outcome=="left",
		"honest":attempts.is_empty(),"fight":fight,"from":source,"to":destination,"route":route,
		"visit":visit,"minutes":minutes,"practice":practice,"score":score,"stars":stars,
		"helped":helped.duplicate(),"witnesses":witnesses.duplicate(),"victim":victim,
		"stories":stories.duplicate(true),"souvenir":people[recipient].id if recipient>=0 else "",
		"deeds":deeds.duplicate(true),"passengers":passengers,"attempts":attempts.duplicate(true),
		"loot":earnings(),"bonus":bonus if arrived else 0,"invitation":_invite(outcome)}
