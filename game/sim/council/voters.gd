extends RefCounted

# The public and the petitioners are two different sets. Someone who has
# helped you can attend and wave, but can never count as an accusation.
const Rep := preload("res://sim/infamy.gd")
const Phone := preload("res://sim/phone_calls.gd")
const Mayor := preload("res://sim/mayor.gd")
const Population := preload("res://sim/population.gd")
const CAST := {
	"hero":"Артём Зуев","smetanin":"Аркадий Палыч Сметанин","mayor_kunis":"Мэр Куниса","mayor":"Мэр",
	"valentina":"Мама","driver_kostya":"Костя","ambulance_chief":"Начальник смены","officer_lavrin":"Лаврин",
	"zone_nina":"Нина Петровна","zone_mitya":"Митя Полосатый","zone_shayba":"Лёня Шайба",
	"zone_klavisha":"Витя Клавиша","zone_ilya":"Илья Захарович","zone_vera":"Вера Авдеевна",
	"mikhailych":"Михалыч","brod_dispatch":"Диспетчерская","mfo":"БыстроГрош","bank":"Золотой Телец",
	"town_hall":"Казначейство","club":"Клуб","fairground":"Ярмарка","pawnshop":"Ломбард","mall":"ТЦ",
	"hospital":"Больница","brod_night":"Полночь","do_poluchki":"До получки","tolya":"Толя",
	"worry":"Борис","zhenya":"Женя","arsen":"Арсен","inspector":"Инспектор","rita":"Рита",
	"olya":"Оля","sanya":"Санёк","timur":"Тимур","collectors":"Выездной отдел",
}
const EMPLOYERS := ["town_hall","bank","club","mfo","brod_dispatch","hospital","store","mall","pawnshop","fairground","brod_night","do_poluchki"]
const GUESTS := ["valentina","sanya","lekha","rita","driver_kostya","olya","ambulance_chief","lida","timur","officer_lavrin","petrovich","mikhailych"]
const KIND := {
	"home":["КРЫШУ!","home"], "family":["Я РУЧАЛАСЬ","heart"], "shift":["НА СМЕНУ!","cross"],
	"taxi":["ЗА РЕЙС!","bus"], "zone":["ПОМНИШЬ ДВОР?","ear"], "traffic":["А ШТРАФ?","wheel"],
	"ride":["ГДЕ КЛЮЧИ?","wheel"], "tv":["ВЕРНИ ТВ","tv"], "club":["ЗА ВЕЧЕР!","note"],
	"credit":["ВЕРНИ ДОЛГ","coin"], "office":["ГДЕ СМЕТА?","hall"], "jewel":["ГДЕ КОЛЬЦО?","gem"],
	"wages":["ГДЕ ЗАРПЛАТА?","coin"], "cargo":["НАШ ГРУЗ!","bus"],
	"envelope":["ГДЕ КОНВЕРТ?","envelope"],
	"phone":["ГДЕ ТЕЛЕФОН?","phone"], "forum":["КТО КРАЙНИЙ?","camera"], "boat":["А МОЁ МЕСТО?","ship"],
	"patrol":["ПО ПОРЯДКУ","badge"], "friend":["МЫ ЖЕ СВОИ","heart"], "guest":["МЫ ЗДЕСЬ","star"]
}
const DIVERSE := ["wages","cargo","tv","envelope","family","shift","zone","taxi","ride","home","patrol","jewel","club","phone","boat","credit","traffic","forum","friend","office"]
const MAX_PEOPLE := 22
const GALLERY := {
	"valentina":["ДОМОЙ!","heart","Во дворе сегодня собрание. Я тебе место на табуретке заняла."],
	"sanya":["ДАВАЙ, ТЁМА!","star","Тём, только помни, что у этой штуки нет ручника."],
	"lekha":["НАМ ПО ПУТИ","wheel","Я за тебя голосовал. По ошибке. Ты внизу был."],
	"rita":["БЛИЖЕ К ДЕЛУ","heart","Можно без предисловия? У нас последний автобус."],
	"driver_kostya":["ДАЙТЕ РЕЙС","bus","Увезу всех по домам. Трон для этого придётся сложить."],
	"olya":["ПРЯМОЙ ЭФИР","camera","Мне в объектив не маши. Смотри на тех, кто пришёл."],
	"ambulance_chief":["ДЕЖУРСТВО","cross","Вижу, кресло тебе по росту. График дежурств не забудь."],
	"lida":["СЧЁТ ПРИНЯТ","coin","У меня сегодня выходной. А я опять с калькулятором."],
	"timur":["БРОД ГУЛЯЕТ","star","Рынок с утра закрыт. У нас вся смена на площади."],
	"officer_lavrin":["ПОРЯДОК","badge","Главное, чтобы это кресло не выехало на дорогу."],
	"petrovich":["ПОРА НАМ","hall","На заседание взял складной стул. Зря, вижу."],
	"mikhailych":["ДАЛИ ГУДОК","ship","Прилив в семь. С председателями ждать не будем."],
	"zone_shayba":["ЗА ДВОР","star","Во дворе всё помнят. И за хорошее спасибо скажут."],
	"zone_mitya":["ВИДНО ОТСЮДА","star","От нас поздоровайся. Я на всякий случай с ложкой."]
}
var rep: Rep
var roster: Array[Dictionary] = []
var voices := {}
var charges := {}
var pilots := {}
var money := {}
var notes := {}
var duties := {}
var unpaid := {}
var receivers := {}
var inspections := {}
var _pop
var _background := {}
var _neighbors := {}
var _pronounced := {}


func _init(source: Rep, citizens = null) -> void:
	rep = source
	_pop = citizens
	_background = rep.book.story
	var registry: Variant = _background.get("neighbors",{})
	if registry is Dictionary and registry.get("cast") is Dictionary:
		_neighbors = registry.cast
	var claims := source.claims()
	for id: String in source.book.acts:
		var act: Dictionary = source.book.acts[id]
		if not act.get("back",false):
			var owner := str(act.owner)
			duties.get_or_add(owner,[]).append(act.kind)
			if id.begins_with("missing/") and act.kind=="grab" or ("телевиз" in str(act.caption).to_lower() and act.kind=="neighbors"):
				receivers[owner] = act
			if id=="patrol/"+owner and act.kind=="bribe":
				var incident: Dictionary = _background.get("court",{}).get("envelopes",{}).get(owner,{})
				if int(incident.get("count",0))>0:
					inspections[owner] = incident
			if not notes.has(owner) or int(notes[owner].when)<int(act.when):
				notes[owner] = act
	var payroll: Dictionary = rep.state.get("mayor",{}).get("payroll",{})
	var contracts: Dictionary = rep.state.get("contracts",{})
	for key: String in contracts:
		var row: Dictionary = contracts[key]
		var value := rep.ledger.credit.due(row)
		if row.get("borrower")!="hero" or value<=0:
			continue
		var owner := str(row.lender)
		money[owner] = int(money.get(owner,0))+value
		# A brewery's payroll is a historical receipt. Only a signed,
		# outstanding wage contract can put a worker in the front row.
		var sheet: Dictionary = payroll.get("workers",{}).get(owner,{})
		if row.get("purpose")=="unpaid_brewery_wages" and payroll.get("status")=="stolen" and sheet.get("contract")==key:
			var site: Dictionary = Mayor.BREWERIES.get(str(sheet.get("brewery","")),{})
			unpaid[owner] = {"plant":site.get("name","Пивоварня"),"due":value}
		if row.get("guarantor")=="valentina":
			_pronounced.mom = true
		if row.get("collateral")=="passport":
			_pronounced.passport = owner
	var pool := {}
	var reserve := []
	for owner: String in claims:
		if owner in ["","hero"]:
			continue
		var entry := _voter(owner,str(claims[owner]))
		charges[owner] = entry
		var group: Array = pool.get_or_add(entry.kind,[])
		if owner in EMPLOYERS or entry.kind=="wages":
			group.append(entry)
		else:
			group.push_front(entry)
	var used: Dictionary = {}
	# Invite a household, employer, former cellmate and driver even if a
	# large batch of shop invoices was issued on the same day.
	for chapter: String in DIVERSE:
		var waiting: Array = pool.get(chapter,[])
		if waiting.is_empty():
			continue
		_seat(waiting.pop_front(),used)
		reserve.append_array(waiting)
	for person: Dictionary in reserve:
		_seat(person,used)
	var friends: Array = GUESTS.duplicate()
	for id: String in _background.get("zone_history",{}).get("allies",[]):
		if not friends.has(id):
			friends.push_front(id)
	if _pronounced.get("mom",false):
		friends.push_front("valentina")
	for id: String in friends:
		if not used.has(id) and not claims.has(id):
			_seat(_voter(id,"",false),used)
	if roster.size()<MAX_PEOPLE and _pop:
		for id: String in _pop.people:
			if id!="hero" and not used.has(id) and not claims.has(id):
				_seat(_voter(id,"",false),used)
			if roster.size()==MAX_PEOPLE:
				break
	_choose_friends()


func _seat(entry: Dictionary, used: Dictionary) -> void:
	if roster.size()<MAX_PEOPLE and not used.has(entry.id):
		used[entry.id] = true
		roster.append(entry)
		if entry.voice!="" and not voices.has(entry.voice):
			voices[entry.voice] = entry.id


func _choose_friends() -> void:
	# Each photograph has two genuinely different names in the frame.
	var candidate: Array = ["lekha","sanya","rita"]
	var job: Dictionary = rep.state.get("friday_promises",{})
	if job.get("mother") in ["dodge","help"]:
		candidate[2] = "valentina"
	if _pronounced.get("mom",false):
		candidate[2] = "valentina"
	if charges.has("driver_kostya"):
		candidate[1] = "driver_kostya"
	if job.get("club") in ["guest","sponsor"] and candidate[2]=="rita":
		candidate[2] = "olya"
	pilots = {"friends":candidate,"crew":"zhenya"}
	for entry in roster:
		if entry.kind in ["home","tv"] and entry.claim:
			pilots.crew = entry.id
			break


func _profile(id: String) -> Dictionary:
	var raw: Dictionary = {}
	if _pop:
		raw = _pop.current_profile(id)
	if raw.is_empty() and _neighbors.get(id) is Dictionary:
		raw = _neighbors[id]
	var label := str(CAST.get(id,Phone.NAMES.get(id,raw.get("name","")))).strip_edges()
	if label.is_empty():
		if id.begins_with("porch.") or id.contains("."):
			label = "Житель дома"
		else:
			label = "Представитель города"
	return {"id":id,"name":label,"age":int(raw.get("age",35)),
		"real_name":str(raw.get("name",label)).left(64),"job":str(raw.get("job","")).left(55),
		"patrol":bool(raw.get("patrol",false))}


func _group(id: String, source: Array, detail: String) -> String:
	if unpaid.has(id):
		return "wages"
	for kind: String in source:
		if kind.contains("freight") or kind.contains("cargo"):
			return "cargo"
	if inspections.has(id):
		return "envelope"
	if receivers.has(id):
		return "tv"
	if id=="valentina":
		return "family"
	if id.begins_with("zone_") or id in _background.get("zone_history",{}).get("told",[]):
		return "zone"
	if "телевиз" in detail and id in _neighbors:
		return "home"
	if id.begins_with("porch.") or id in _neighbors or "neighbors" in source:
		return "home"
	if "jewel" in source:
		return "jewel"
	if "lease" in source or "айфон" in detail or "телефон" in detail:
		return "phone"
	if id in ["ambulance_chief","tolya","brod_dispatch","hospital"]:
		return "shift"
	if "taxi" in source or id=="driver_kostya" and id in money:
		return "taxi"
	if id=="officer_lavrin" or "badge" in source:
		return "patrol"
	if "ride" in source or "wreck" in source:
		return "ride"
	if "traffic" in source:
		return "traffic"
	if "shame" in source or "inform" in source:
		return "forum"
	if id in ["club","brod_night"] or "night" in source or "pot" in source:
		return "club"
	if id in ["smetanin","mayor","mayor_kunis","town_hall"] or "office" in source or "lobby" in source:
		return "office"
	if id in money:
		return "credit"
	if id in ["olya","mikhailych"] and rep.state.get("serial",{}).get("ending","") in ["alone","skim"]:
		return "boat"
	return "friend"


func _line(id: String, kind: String, woman: bool) -> String:
	if id=="valentina" and (_pronounced.get("mom",false) or "family" in duties.get(id,[])):
		return "mom"
	if id==_pronounced.get("passport"):
		return "ticket"
	if id=="olya" and rep.state.get("serial",{}).get("ending","")=="alone":
		return "olya"
	match kind:
		"wages","cargo","ride": return kind+"_f" if woman else kind
		"tv": return "tv" if woman else "tv_m"
		"envelope": return "guardtv" if int(inspections[id].get("tv",0))>0 else "patrol"
		"shift": return "shift" if id=="ambulance_chief" else ""
		"taxi": return "taxi"
		"credit": return "loan" if id in ["mfo","bank"] else ""
		"jewel": return "ring"
		"zone": return "snitch"
	return ""


func _voter(id: String, caption: String, claim := true) -> Dictionary:
	var identity := _profile(id)
	var kinds: Array = duties.get(id,[])
	var group := _group(id,kinds,caption.to_lower()) if claim else "guest"
	if id=="valentina" and _pronounced.get("mom",false):
		group = "family"
	if not claim and id=="olya" and rep.state.get("serial",{}).get("ending","")=="alone":
		group = "boat"
	var sign: Array = KIND[group]
	var first := str(identity.real_name).get_slice(" ",0)
	var woman := first in Population.FEMALE or first in ["Галина","Мария","Варвара","Ольга","Рита","Таисия"] or id in ["lida","valentina","rita","olya","ambulance_chief","zone_nina","zone_vera"]
	var voice := _line(id,group,woman)
	var amount := int(money.get(id,0))
	var statement := caption
	if group=="guest":
		var audience: Array = GALLERY.get(id,[])
		if audience.is_empty():
			statement = "Давайте с лавки начнём. Дальше само пойдёт."
		else:
			sign = [audience[0],audience[1]]
			statement = str(audience[2])
	var prop := ""
	if group=="wages":
		amount = int(unpaid[id].due)
		statement = "«Пузырчатый конь»  ·  "+str(unpaid[id].plant)+"  ·  зарплата"
		if str(identity.name)=="Житель дома":
			identity.name = unpaid[id].plant
	elif group=="cargo":
		statement = "«Пузырчатый конь»  ·  "+statement
		if str(identity.name)=="Житель дома":
			identity.name = "Водитель завода"
	elif group=="tv":
		statement = str(receivers[id].caption)
	elif group=="envelope":
		var inspector: Dictionary = inspections[id]
		identity.patrol = true
		if int(inspector.get("tv",0))>0:
			statement = "У дежурного остался чужой телевизор."
			sign = ["ВЕЩДОК!","tv"]
			for old: Dictionary in _background.get("landing",{}).get("history",[]):
				if old.get("reason")=="patrol" and old.get("place")==id:
					prop = "tv/%d/%d"%[int(old.model),int(old.condition)]
					statement = "В дежурке «%s». Владелец — %s."%[str(old.get("label","ТВ")),str(old.get("name","сосед"))]
					break
		else:
			statement = "Оставил патрулю конверт  ·  %d ₽"%int(inspector.get("money",0))
			prop = "cash"
	if statement=="" and group=="family":
		statement = "Ручалась за кредит"
	if statement=="" and group=="boat":
		statement = "Тёма уплыл без нас"
	if amount>0 and not str(amount) in statement:
		statement = statement.trim_suffix(".")+"   ·   "+str(amount)+" ₽"
	identity.merge({"claim":claim,"kind":group,"sign":sign[0],"icon":sign[1],
		"caption":statement.left(170),"amount":amount,"voice":voice,"case":str(notes.get(id,{}).get("kind","")),"prop":prop})
	return identity


func prepare() -> Dictionary:
	var crew := {}
	for voter in roster:
		crew[voter.id] = voter
	var people: Array = ["hero","smetanin","olya","valentina","timur","driver_kostya","officer_lavrin","ambulance_chief","sanya","rita","lida","mayor_kunis","zhenya","petrovich","lekha","arsen","mikhailych"]
	people.append_array(pilots.friends)
	for id: String in people:
		if not crew.has(id):
			crew[id] = _voter(id,"",false)
	var protesters := []
	for attendee in roster:
		if attendee.claim:
			protesters.append(attendee.id)
	return {"public":roster,"protesters":protesters,"crew":crew,"voice":voices,"friends":pilots.friends,"tenant":pilots.crew}
