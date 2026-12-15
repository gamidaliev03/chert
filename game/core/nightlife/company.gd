extends RefCounted
## The company is carried across rooms by the host. Their plans and trust
## affect the next invitation. No world clock or accounts live in this room.
const MODELS:=["lida","olya","rita"]
const COATS:={"lida":Color("#d33e4e"),"olya":Color("#168878"),"rita":Color("#7852ba")}
const HAIR:={"lida":Color("#422119"),"olya":Color("#7e351f"),"rita":Color("#3f1f19")}
const KINDS:=["karaoke","club","sauna","dinner","sleepover"]
const DEFAULTS:=[
	{"id":"night_maya","name":"Майя","model":"lida","age":31,"plan":"karaoke"},
	{"id":"night_nika","name":"Ника","model":"olya","age":34,"plan":"club"},
	{"id":"night_asya","name":"Ася","model":"rita","age":38,"plan":"sauna"}
]
const LINES:={
	"karaoke":["Я беру второй микрофон.","Слышишь? В соседнем зале наш припев.","Дуэт? Только я запеваю!"],
	"club":["Пока играет бас, идём в клуб!","На танцполе свободен пятачок.","Ноги просятся на паркет."],
	"sauna":["Подруги уже ставят в бане чайник.","За веником! Самовар с меня.","Нам оставили целую парную."],
	"dinner":["Успеем на горячее.","Пельмени ещё не сварились. За мной!","Кто за ужин у окна?"],
	"sleepover":["Диван свободен. Плед у окна.","До автобуса поспишь в гостиной.","Положу тебе подушку на диван."],
	"bus":["Будильник не прозевали. На остановку!","Встречаем первый автобус.","Автобус у поворота. Бегом!"]
}
var people:Array[Dictionary]=[]
var _extras:={}
var _names:={}
var main:=""
var code:=""
var plan:=""
var rapport:=0
var shift:=0
var tab:=0
var promise:=false
var treated:=false
var following:=false
var assistance:=false
var morning:Dictionary={}
var change:=0
var invitation:=""
var line:=""


func _init(options:Dictionary) -> void:
	shift=maxi(0,int(options.get("night_step",0)))
	tab=maxi(0,int(options.get("tab",0)))
	promise=bool(options.get("promise",false))
	treated=bool(options.get("treated",false))
	main=str(options.get("companion","")).strip_edges().get_slice(" ",0).left(21)
	code=str(options.get("companion_id",""))
	var roster:Array=options.get("friends",[]) if options.get("friends") is Array else []
	following=main!="" or code!="" or not roster.is_empty() or options.has("night_step") or str(options.get("kind","")) in ["sleepover","sauna","lounge","night_bus","bath"]
	if not following:
		return
	var lead:Dictionary={}
	var taken_ids:={}
	var taken_names:={}
	for entry:Variant in roster:
		var item:Dictionary=entry if entry is Dictionary else {"name":str(entry)}
		var who:=str(item.get("name","")).strip_edges().get_slice(" ",0)
		var name_id:=str(item.get("id",""))
		if who=="" and name_id=="":
			continue
		if name_id!="" and taken_ids.has(name_id) or name_id=="" and who in taken_names:
			continue
		taken_ids[name_id]=true
		taken_names[who]=true
		if (code!="" and name_id==code) or (main!="" and main==who and lead.is_empty() and (code=="" or name_id=="")):
			lead=item.duplicate()
		else:
			people.append(item.duplicate())
	if lead.is_empty() and (main!="" or code!=""):
		for entry:Dictionary in DEFAULTS:
			if entry.name==main or entry.id==code:
				lead=entry.duplicate()
				break
		if lead.is_empty():
			lead={"id":code,"name":main if main!="" else "Майя","model":MODELS[posmod((code+main).hash(),3)]}
	if lead:
		# An acquaintance may share a local performer's first name. Keep
		# the campaign ID so a return trip addresses the same resident.
		if code!="":
			lead.id=code
		if main!="":
			lead.name=main
		people.push_front(lead)
	if people.is_empty():
		for entry:Dictionary in DEFAULTS:
			people.append(entry.duplicate())
	people.resize(mini(3,people.size()))
	var styles:=[]
	for i in people.size():
		var item:=people[i]
		var style:=str(item.get("model",""))
		if style not in MODELS:
			style=MODELS[i]
			if style in styles:
				for choice:String in MODELS:
					if choice not in styles:
						style=choice
						break
		styles.append(style)
		people[i]={"id":str(item.get("id","")),"name":str(item.get("name",DEFAULTS[i].name)).strip_edges().get_slice(" ",0).left(21),
			"model":style,"age":clampi(int(item.get("age",DEFAULTS[i].age)),21,90),"plan":str(item.get("plan",DEFAULTS[i].plan)),
			"rapport":clampi(int(item.get("rapport",0)),-5,5)}
	main=people[0].name
	code=people[0].id
	rapport=clampi(int(options.get("rapport",people[0].rapport)),-5,5)
	people[0].rapport=rapport
	plan=str(options.get("plan",people[0].plan))
	people[0].plan=plan
	assistance=rapport>=2 or (treated and rapport>=0)
	for i in range(people.size(),3):
		var next_style:String=MODELS[i]
		if next_style in styles:
			for choice:String in MODELS:
				if choice not in styles:
					next_style=choice
					break
		styles.append(next_style)
		_extras[i]=next_style
		var display:=str(DEFAULTS[MODELS.find(next_style)].name)
		for extra_name:String in ["Яна","Лера","Аня","Женя","Люба"]:
			var unique:=display not in _names.values()
			for person:Dictionary in people:
				if person.name==display:
					unique=false
			if unique:
				break
			display=extra_name
		_names[i]=display


func model(i:int,fallback:String) -> String:
	if i<people.size():
		return people[i].model
	return str(_extras.get(i,fallback)) if fallback in MODELS else fallback


func coat(i:int,fallback:Color) -> Color:
	return COATS.get(model(i,"lida"),fallback) if i<people.size() or i in _extras else fallback


func hair(i:int,fallback:Color) -> Color:
	return HAIR.get(model(i,"lida"),fallback) if i<people.size() or i in _extras else fallback


func age(i:int,fallback:int) -> int:
	return people[i].age if i<people.size() else fallback


func first_name(i:int) -> String:
	return people[i].name if i<people.size() else str(_names.get(i,DEFAULTS[i%3].name))


func after(activity:String,outcome:String,details:Dictionary) -> void:
	if not following:
		return
	var delta:=1 if outcome=="won" else -1 if outcome=="lost" else 0
	if details.get("helped_friend",false):
		delta+=1
	if activity=="sleepover" and not details.get("confetti",false):
		morning={"caught_bus":bool(details.get("caught_bus",false)),"found":int(details.get("found",0)),
			"total":int(details.get("total",0)),"claim":"bill" if tab>0 else "mixup" if details.get("mixup",false) else "",
			"tab":tab,"promise":promise}
	if details.get("mixup",false):
		delta-=1
	if details.get("confetti",false):
		change=0 if details.get("apologized",false) else -1 if details.get("peaceful",false) or details.get("won",false) else -2
		invitation="bus" if activity=="sleepover" else ""
		line="%s помогла собрать бумажки."%main if details.get("apologized",false) else "%s вышла на воздух. «Я подожду снаружи»."%main
		return
	change=clampi(delta,-2,2)
	invitation=""
	var mood:=rapport+change+int(treated)
	if activity=="sleepover":
		invitation="bus"
		if tab>0:
			line="%s ждёт расчёта. Осталось %d ₽."%[main,tab]
		elif morning.claim=="mixup":
			line="%s поймала тебя с чужой сумкой."%main
		else:
			line="%s придержала дверь автобуса."%main if morning.caught_bus else "%s уже ушла за следующим автобусом."%main
		return
	if mood< -2 or (tab>0 and not promise and not treated and mood<1):
		line="%s пошла домой. «Сначала разберись со счётом»."%main if tab>0 else "%s вызвала такси. «Сегодня я сама»."%main
		return
	if shift>=5 or (mood<0 and shift>=2):
		invitation="bus"
	elif shift>=3 and mood>=2:
		invitation="sleepover"
	elif plan in KINDS and plan!=activity and (plan!="sleepover" or mood>=1):
		invitation=plan
	else:
		invitation={"cabaret":"karaoke","karaoke":"club","club":"sauna","dinner":"sauna","wine":"sauna","lounge":"karaoke","sauna":"sleepover"}.get(activity,"bus")
	if invitation=="sleepover" and mood<1:
		invitation="bus"
	if tab>0 and not promise and invitation=="sleepover":
		invitation="dinner"
	var index:=MODELS.find(people[0].model)
	line="%s  «%s»"%[main,LINES[invitation][maxi(index,0)]]


func receipt() -> Dictionary:
	return {"companion":main,"companion_id":code,"night_step":shift,"company":people.duplicate(true),
		"rapport_delta":change,"invitation":invitation,"company_line":line,"morning":morning.duplicate(true)}

