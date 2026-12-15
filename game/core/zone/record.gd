extends RefCounted
## A portable card for a single stay. This chapter owns no campaign balance
## or clock. Only the court can release the character or charge time.
const CONTACTS:=preload("res://sim/phone_calls.gd").NAMES
const KNOWN:=preload("res://sim/enforcement.gd").NAMES
const ROLES:={
	"zone_nina":"Нина Петровна","zone_mitya":"Митя Полосатый",
	"zone_shayba":"Лёня Шайба","zone_klavisha":"Витя Клавиша",
	"zone_ilya":"Илья Захарович","zone_vera":"Вера Авдеевна",
	"officer_lavrin":"Лаврин","mayor":"Мэр","worry":"Борис",
	"zhenya":"Женя","arsen":"Арсен","inspector":"Инспектор"
}
const OFFICES:=["","hero","town_hall","bank","club","mfo","brod_dispatch","hospital","store","mall","pawnshop","fairground"]
const WORK:=["tray","pairs","table","beat"]
const HOST:={"tray":"zone_nina","pairs":"zone_mitya","table":"zone_shayba","beat":"zone_klavisha","post":"zone_ilya","gate":"zone_vera"}
const SECRET:="Вторая ложка"
const VERSION:=1
var card:Dictionary
var labels:Dictionary={}
var restored:=false
var practice:=false
var hard:=false
var easy:=false
var memories:Dictionary={}
var contacts:Array=[]
var bystanders:Array=[]
var reason:="sentence"


func _init(options:Dictionary={},prior:Variant=null,file:String="") -> void:
	reason=str(options.get("reason","sentence"))
	if options.get("memories") is Dictionary:
		memories=options.memories.duplicate(true)
	practice=reason=="practice"
	hard=bool(options.get("hard",false))
	easy=not hard and bool(options.get("easy",false))
	for source in ["crew","witnesses"]:
		var group:Variant=options.get(source,[])
		if group is Array or group is PackedStringArray:
			for person:Variant in group:
				if person is String and person not in OFFICES and person.length()<120 and not person.begins_with("zone_"):
					if source=="witnesses" and not bystanders.has(person):
						bystanders.append(person)
					if not contacts.has(person) and contacts.size()<72:
						contacts.append(person)
	if contacts.is_empty():
		# No bystanders in the charge sheet. Never manufacture a street witness.
		contacts.assign(["zone_shayba","zone_mitya","zone_klavisha"])
	var names:Dictionary=options.get("names",{}) if options.get("names",{}) is Dictionary else {}
	for i:int in contacts.size():
		var who:String=contacts[i]
		var label:=str(names.get(who,CONTACTS.get(who,ROLES.get(who,KNOWN.get(who,"")))))
		labels[who]="Знакомый №%d"%(i+1) if label.is_empty() else label.left(50)
	var minutes:=clampi(int(options.get("minutes",2880)),1,43200)
	card={"format":VERSION,"case":file,"minutes":minutes,"shifts":{},"tries":{},"respect":0,
		"allies":[],"boats":[],"post":false,"amends":"","bun":"","told":[],"credit":0,
		"crown":"","stamps":0,"anchor":"","intro":false,"answers":{},"elapsed":.0,"steps":0}
	if not practice and prior is Dictionary and prior.get("format",0)==VERSION and prior.get("case","")==file and prior.get("minutes",0)==minutes:
		_resume(prior)


func _resume(prior:Dictionary) -> void:
	for key:String in ["shifts","tries","allies","boats","told","post","intro","amends","anchor","crown","bun"]:
		if typeof(prior.get(key))!=typeof(card[key]):
			return
	for key:String in ["respect","stamps","steps","elapsed","credit"]:
		var n:Variant=prior.get(key)
		if not (n is int or n is float) or not is_finite(n):
			return
	for task:String in WORK+["stamp","crown"]:
		var runs:Variant=prior.tries.get(task,0)
		var score:Variant=prior.shifts.get(task,0)
		if not (runs is int or runs is float) or not (score is int or score is float):
			return
	for task:String in WORK:
		if task in prior.shifts:
			card.shifts[task]=clampi(int(prior.shifts[task]),0,3)
	for task:String in WORK+["stamp","crown"]:
		card.tries[task]=clampi(int(prior.tries.get(task,0)),0,50)
	card.respect=clampi(int(prior.respect),-12,20)
	card.steps=clampi(int(prior.steps),0,65535)
	card.elapsed=clampf(float(prior.elapsed),.0,999999.)
	card.post=bool(prior.post)
	card.intro=bool(prior.intro)
	if prior.get("answers") is Dictionary:
		for id:String in HOST:
			if prior.answers.get(id) in ["open","joke"]:
				card.answers[id]=prior.answers[id]
	card.amends=prior.amends.left(120)
	card.anchor=prior.anchor
	card.crown=prior.crown if prior.crown in ["won","lost","playing"] else ""
	card.bun=prior.bun if prior.bun in ["kept","shared","eaten"] else ""
	for ally:Variant in prior.allies:
		if ally is String and ally in HOST.values() and not card.allies.has(ally):
			card.allies.append(ally)
	for boat:Variant in prior.boats:
		if boat is String and boat in ["boat_1","boat_2","boat_3"] and not card.boats.has(boat):
			card.boats.append(boat)
	for who:Variant in prior.told:
		if who is String and who not in OFFICES and who.length()<120 and not card.told.has(who) and card.told.size()<72:
			card.told.append(who)
	if snitch():
		card.stamps=clampi(int(prior.stamps),1,3)
		card.credit=clampi(int(prior.credit),0,int(card.minutes)-1)
	restored=true


func checkpoint() -> Dictionary:
	return card.duplicate(true)


func name_of(who:String) -> String:
	return str(labels.get(who,ROLES.get(who,"Знакомый")))


func guest_names(ids:Array,cap:int=3) -> String:
	var names:=PackedStringArray()
	for i:int in mini(cap,ids.size()):
		names.append(name_of(ids[i]))
	return ", ".join(names)+(" и ещё %d"%(ids.size()-cap) if ids.size()>cap else "")


func done(task:String) -> bool:
	return card.shifts.has(task)


func snitch() -> bool:
	return not card.told.is_empty()


func marks() -> int:
	return card.shifts.size()


func released() -> bool:
	return marks()>=3 or snitch()


func can_bet() -> bool:
	return card.crown=="" and not snitch() and int(card.respect)>=5 and done("table") and marks()>=2


func level(task:String) -> int:
	var n:=int(card.tries.get(task,0))
	return clampi(int(hard)-int(easy)-int(n>=2)-int(n>=4),-2,1)


func tried(task:String) -> void:
	card.tries[task]=int(card.tries.get(task,0))+1


func _ally(who:String) -> void:
	if not card.allies.has(who):
		card.allies.append(who)


func shift(task:String,stars:int) -> void:
	if done(task) or not task in WORK:
		return
	var rating:=clampi(stars,0,3)
	card.shifts[task]=rating
	card.respect+=rating if rating>0 else -1
	if rating>=2:
		_ally(HOST[task])


func share_bun() -> void:
	if card.bun=="kept":
		card.bun="shared"
		card.respect+=1
		_ally(HOST.beat)


func post_letter(person:String) -> void:
	if card.post and card.boats.size()==3 and card.amends=="" and person in contacts and not person in card.told:
		card.amends=person
		card.respect+=2
		_ally(HOST.post)


func gamble(won:bool) -> void:
	if card.crown!="playing":
		return
	card.crown="won" if won else "lost"
	if won:
		card.respect+=3
		_ally(HOST.table)
	else:
		card.respect=mini(0,int(card.respect)-6)
		card.allies.erase(HOST.table)


func reduction(number:int,stamps:int) -> int:
	if number<1 or stamps<1:
		return 0
	var fraction:=.12+.1*clampi(stamps,1,3)+.08*mini(number,3)
	return clampi(roundi(float(card.minutes)*fraction/5.)*5,0,int(card.minutes)-1)


func inform(names:Array,stamps:int) -> void:
	if snitch() or stamps<1:
		return
	for person:Variant in names:
		if person is String and person in contacts and not person in card.told:
			card.told.append(person)
	if card.told.is_empty():
		return
	card.stamps=clampi(stamps,1,3)
	card.credit=reduction(card.told.size(),card.stamps)
	card.respect=-2-mini(card.told.size(),4)
	card.allies.clear()
	if card.amends in card.told:
		card.amends=""


static func hours(minutes:int) -> String:
	var m:=maxi(0,minutes)
	return (str(floori(m/60.))+" ч" if m>=60 else "")+(" " if m>=60 and m%60!=0 else "")+(str(m%60)+" мин" if m<60 or m%60!=0 else "")


func title() -> String:
	if snitch():
		return "Чёрт с печатью"
	if card.crown=="won":
		return "Авторитет двора"
	if card.crown=="lost":
		return "Слово проиграно"
	if int(card.respect)>=7:
		return "Свой за столом"
	if int(card.respect)>=2:
		return "Дежурный по двору"
	return "Без рекомендаций"


func keepsake() -> String:
	if card.bun=="shared" and done("beat") and int(card.shifts.beat)>=2 and card.amends!="" and not snitch():
		return SECRET
	return ""


func result() -> Dictionary:
	var friends:Array=card.allies.duplicate()
	var informed:Array=card.told.duplicate()
	var aware:Array=[]
	for id:String in bystanders+informed+[card.amends]:
		if id!="" and not id.begins_with("zone_") and not aware.has(id):
			aware.append(id)
	var lost:bool=card.crown=="lost" and not snitch()
	var authority:bool=card.crown=="won" and not snitch()
	var stars:=0
	if released():
		stars=(card.stamps if snitch() else (3 if authority else 1 if lost or int(card.respect)<4 else 2))
	var score:=0
	for n:Variant in card.shifts.values():
		score+=int(n)*80
	score+=int(authority)*425+int(card.amends!="")*140+int(keepsake()!="")*200+int(card.stamps)*175
	return {"outcome":"lost" if lost else "won","won":not lost,"title":title(),
		"authority":authority,"lost_crown":card.crown=="lost","respect":int(card.respect),
		"snitch":snitch(),"told":informed,"allies":friends,"remembered":aware,
		"amends":str(card.amends),"keepsake":keepsake(),"shifts":card.shifts.duplicate(true),
		"minutes":int(card.minutes),"credit":int(card.credit),"served":int(card.minutes)-int(card.credit),
		"answers":card.answers.duplicate(),"stars":stars,"score":score,"seconds":float(card.elapsed),"reason":reason,"practice":practice}

