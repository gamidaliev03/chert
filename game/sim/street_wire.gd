extends RefCounted
## Read-only view of what the city actually knows. Household sources are
## local. A bystander in another district can recognise a face only after a
## public ending or from their own memory. No rumour creates a new witness.
const NIGHT := ["nightclub","casino","adult_cabaret","karaoke","pour_house","wine_stand","dance","slots","billiards","sauna","concert","bar","pub"]
const DAY := 1440
const SAD := "brod"
const CITY_NAMES := {
	"brod":"Садовая", "brod_north":"Северный", "brod_old_courts":"Старые дворы",
	"brod_artel":"Артель", "brod_foundry":"Литейные", "brod_pier":"Причал",
	"bereg_night":"Ночной Кунис", "bereg":"Кунис", "island_office":"Остров"
}
const FELLOW_RIDERS:={
	"seat":"Мои пирожки доехали целыми!",
	"tickets":"Твой билет у меня в рамке.",
	"rescue":"Бабочку-то помнишь? Я её надел!",
	"duet":"Давай опять в два голоса!",
	"photo":"Глянь на афишу. Весь салон в сборе!",
	"souvenir":"Твоя фотография у меня на серванте."
}
const HANDS := ["film","suspect","shy","warn","protest","amused"]
const YARD := ["Девочки! Зуев у нас во дворе!","Уберите бельё. Тёма идёт!","Ключи у консьержки оставь!","Твоё фото висит у лифта.","Иди, иди. Мы с балкона видим.","На доске почёта опять ты. Вверх ногами."]
const RIVER := ["Сниму-ка, кто лезет на борт…","Не потеряй билет, капитан.","Круг по бухте? Опять за наш счёт?","Без билета даже на стул не садись!","Эй, Зуев, людей на берегу не оставь!","Вёсла прячьте! Адмирал идёт."]
const SHOP := ["Вечер добрый. Руки на виду!","Оставь хоть один стул в цеху.","Народ, кассу смены подальше.","Мы на тебя горбатиться закончили.","Ты за зарплатой? Опять за нашей?","Товарищ начальник, куда понесли?"]
const PARTY := ["Артём! Хоть к нам не заходи!","Где Зуев, там и неоплаченный счёт.","Отдай номерок и домой!","Ты у всех на стоп-листе.","Ленточку тебе не откроют.","Этого даже на бис не зовут!"]
const ECHO := {
	"traffic":"Сбавь ход в следующий раз!","cart":"С тележкой близко не подходи.",
	"wreck":"Тебе и самокат доверять нельзя.","ride":"Сам за руль больше не сядешь?",
	"neighbors":"На лестнице всё слышно.","grab":"У нас вещи с ногами, да?",
	"collector":"Тебя с портфелем ищут.","night":"Последний раз за тебя платили!",
	"pot":"Опять угощает кто-то другой?","dine":"Счёт на себя бери.",
	"bribe":"Твой конверт уже притча во дворе.","mayor":"И почём наш город, а?",
	"office":"Казна опять пуста!","inform":"При тебе говорить не буду.",
	"taxi":"Я лучше пешком дойду.","freight":"Ящики были полные, Артём!",
	"stunt":"И кто тебя за руль пустил?", "rumour":"Откуда ж ты всё знаешь, а?"
}
var state: Dictionary


func _init(shared: Dictionary) -> void:
	state = shared


func _story() -> Dictionary:
	return state.get("infamy",{}).get("story",{})


func public_face() -> bool:
	var c: Dictionary = state.get("campaign",{})
	var journal := _story()
	return (c.get("reputation_seen",false) or c.get("ending","")=="reputation"
		or journal.get("crown",{}).get("earned",false)
		or not str(journal.get("council",{}).get("ending","")).is_empty()
		or not str(state.get("serial",{}).get("ending","")).is_empty())


func infamous() -> bool:
	if not public_face():
		return false
	# The family picnic is a chapter ending. It makes Artyom recognisable
	# on the pier, but does not erase a clean account or count as a scandal.
	var c: Dictionary = state.get("campaign",{})
	var journal := _story()
	return (c.get("reputation_seen",false) or c.get("ending","")=="reputation"
		or journal.get("crown",{}).get("earned",false)
		or not str(journal.get("council",{}).get("ending","")).is_empty()
		or state.get("serial",{}).get("ending","") in ["alone","skim"]
		or int(state.get("infamy",{}).get("high",0))>=48)


func barred(kind: String) -> bool:
	return kind in NIGHT and infamous()


func probation() -> int:
	return maxi(0,int(_story().get("court",{}).get("probation_until",0))-int(state.get("minute",0)))


func has_news() -> bool:
	return (public_face() or not state.get("infamy",{}).get("acts",{}).is_empty()
		or not _story().get("wire",{}).get("items",[]).is_empty()
		or not _story().get("seats",{}).get("people",{}).is_empty())


static func neighbourhood(area: String, at: Vector3) -> String:
	if area == "brod":
		if at.x>24. and at.z>225.:
			return "fairground"
		if at.z > 166.:
			return SAD
		if at.z < 70.:
			return "market"
		if at.z > 100.:
			return "square"
		return "boulevard"
	return area


static func location(event: Dictionary) -> String:
	if not str(event.get("street","")).is_empty():
		return str(event.street)
	var area := str(event.get("district",SAD))
	var place := str(event.get("place",""))
	if place.begins_with("kunis_night_") or place=="kunis_hall":
		return "bereg_night"
	if place in ["brod_artel","brod_old_courts","brod_foundry","brod_pier","brod_north"]:
		return place
	if area != SAD:
		return area
	match place:
		"market","store": return "market"
		"fairground": return "fairground"
		"brod_plaza","station": return "square"
		"garage": return "brod_artel"
		"club","leisure_brod_polnoch": return "boulevard"
		"yard": return SAD
	return str(event.get("street",area))


func _story_for(id: String, area: String, now: int) -> Dictionary:
	# Examine direct memories before gossip. Searching only for nearby
	# visible actors keeps the per-frame cost independent of population.
	var hearsay := {}
	var acts: Dictionary = state.get("infamy",{}).get("acts",{})
	var items: Array = _story().get("wire",{}).get("items",[])
	for src: Array in [items,acts.values()]:
		for n in range(src.size()-1,-1,-1):
			var event: Dictionary = src[n]
			var elapsed := now-int(event.get("when",0))
			if elapsed<2 or event.get("back",false):
				continue
			var witnesses: Array = event.get("seen",[])
			var owner := id==str(event.get("owner",""))
			if id in witnesses or (owner and event.kind not in ["grab","inform"]):
				return {"type":"personal" if owner else "witness","from":id,"event":event}
			if not hearsay.is_empty() or witnesses.is_empty() or elapsed>DAY*3 or location(event)!=area:
				continue
			var who := str(witnesses[0])
			# Introduce the story in waves, not the same frame as the incident.
			var delay := 12+posmod((who+"/"+id).hash(),130)
			if elapsed<delay or who in ["","hero"]:
				continue
			hearsay={"type":"local","from":who,"event":event}
	return hearsay


func reaction(id: String, area: String, woman: bool) -> Dictionary:
	if id in ["","hero"] or area.is_empty():
		return {}
	var now := int(state.get("minute",0))
	var note := _story_for(id,area,now)
	var day := floori(now/1440.)
	var n := posmod((id+"/"+area).hash()+day,HANDS.size())
	if not note.is_empty():
		var kind := str(note.event.kind)
		var personal: bool = note.type=="personal"
		var phrase := str(ECHO.get(kind,"Я помню, что ты натворил." if personal else "Это про тебя у нас говорят!"))
		if note.event.get("service") == "taxi":
			phrase = "С тебя ещё за прошлую поездку!" if personal else "Костик теперь деньги берёт до посадки."
		elif note.event.get("service") in ["repair", "brakes"]:
			phrase = "У меня твой заказ до сих пор открыт!" if personal else "За работу тоже платить надо, Тёма."
		return {"line":phrase,"voice":"","action":"protest" if personal else ("suspect" if n%2 else "warn"),"why":note.type,"source":note.from}
	var trip:Dictionary=_story().get("seats",{}).get("people",{}).get(id,{})
	var task:=str(trip.get("kind",""))
	var elapsed:=now-int(trip.get("minute",0))
	if elapsed>=1 and elapsed<=DAY*3 and not trip.get("attempted",false) and not trip.get("saw",false) and FELLOW_RIDERS.has(task):
		var line:String=FELLOW_RIDERS[task]
		if task=="rescue" and woman:
			line="Бабочка теперь у меня на сумке!"
		return {"line":line,"voice":"","action":"amused" if n%2 else "nod","why":"minibus","source":id}
	if not public_face():
		return {}
	if not infamous():
		return {"line":["Зуев! Как там мама?","У нас ваше фото с причала.","Видели вас на проводах!"][n%3],"voice":"","action":"nod" if n%2 else "amused","why":"boat","source":""}
	var lines := YARD
	var voice := ""
	var action := str(HANDS[n])
	match area:
		"brod_artel","brod_foundry":
			lines=SHOP
			if not woman and n in [1,4]:
				voice="wire_factory"
		"bereg_night","bereg","boulevard":
			lines=PARTY
			if n==0 and woman:
				voice="wire_party"
		"brod_pier","advokatura_pier","island_office":
			lines=RIVER
		"market","fairground":
			if not woman and n%2==1:
				voice="wire_market"
		_:
			if woman and n==0:
				voice="wire_seen_f"
	var line := str(lines[n])
	if voice.is_empty() and n==3:
		if not woman:
			voice="wire_shoo"
		elif not _story().get("council",{}).get("news",[]).is_empty():
			voice="wire_fact"
	if voice.is_empty() and not woman and n==0 and not _story().get("council",{}).get("news",[]).is_empty():
		voice="wire_seen"
	if probation()>0 and n==2:
		line="Тёма, у тебя ж условный. Полегче!"
		voice=""
	return {"line":line,"voice":voice,"action":action,"why":"city","source":""}
