extends RefCounted

const Race:=preload("res://sim/street_race.gd")
const Tape:=preload("res://core/time_trial.gd")
const Book:=preload("res://sim/postcards.gd")
const FORMAT := "brod-1"
const BYTE_LIMIT := 16000000
const Slot := preload("res://core/slot.gd")
var pending := {}
var waiting := false
var tick := .0
var game


func _init(owner:Node) -> void:
	game=owner


static func archive(saved:Dictionary) -> String:
	var content:=JSON.stringify(saved)
	return JSON.stringify({"format":FORMAT,"payload":content,"hash":content.sha256_text()})


static func unpack(text:String) -> Dictionary:
	if text.length()<200 or text.length()>BYTE_LIMIT:
		return {}
	var parser:=JSON.new()
	if parser.parse(text)!=OK or not parser.data is Dictionary:
		return {}
	var root:Dictionary=parser.data
	if str(root.get("format",""))!=FORMAT:
		return {}
	var content:=str(root.get("payload",""))
	if content.sha256_text()!=root.get("hash","") or parser.parse(content)!=OK or not parser.data is Dictionary:
		return {}
	var data:Dictionary=parser.data
	if not _shape(data):
		return {}
	if not data.has_all(["dinner","friday","hero","car","minutes","heading"]) or not data.dinner is Dictionary or not data.friday is Dictionary:
		return {}
	var dinner:Dictionary=data.dinner
	if not dinner.has_all(["cash","card","day","run_id","meal","payer","relations","events","memories","inside","visits","jacket","transfers"]):
		return {}
	for coords:Variant in [data.hero,data.car]:
		if not coords is Array or coords.size()!=3:
			return {}
		for number:Variant in coords:
			if not (number is float or number is int) or not is_finite(number) or absf(number)>100000.0:
				return {}
	if not data.friday.get("campaign_mode") is bool:
		return {}
	if data.friday.campaign_mode:
		if not dinner.has_all(["campaign","routine","population_seed"]) or not dinner.campaign is Dictionary:
			return {}
		if not dinner.campaign.get("intro") in ["active","failed","passed"]:
			return {}
		if str(data.friday.get("room","")) not in ["","office","home","hospital","club","custody"]:
			return {}
	return data


static func _number(value:Variant,limit:float=1.e12) -> bool:
	return (value is float or value is int) and is_finite(value) and absf(value)<limit


static func _race_records(food:Dictionary) -> bool:
	if not food.get("race_rival",true) is bool:
		return false
	for field:String in ["race_tapes","street_records"]:
		var rows:Variant=food.get(field,{})
		if not rows is Dictionary or rows.size()>Race.OFFERS.size():
			return false
		for key:String in rows:
			if not key.is_valid_int() or int(key)<0 or int(key)>=Race.OFFERS.size() or str(int(key))!=key or not rows[key] is Dictionary:
				return false
			var row:Dictionary=rows[key]
			var track:=Race.new(int(key))
			if field=="race_tapes":
				if Tape.decode(row,track).is_empty():
					return false
				continue
			for value:String in ["best","chain","medal","paid","runs"]:
				if not _number(row.get(value)) or float(row[value])<0:
					return false
				if value!="best" and int(row[value])!=row[value]:
					return false
			if row.best<=0. or row.medal<1 or row.medal>3 or row.paid>Race.OFFERS[track.id][8] or row.runs<1 or row.chain>track.points.size():
				return false
	return true


static func _shape(data:Dictionary) -> bool:
	if not _number(data.get("minutes"),1441.) or float(data.minutes)<.0 or not _number(data.get("heading")):
		return false
	for name:String in ["dinner","friday","car_state","fleet","comments"]:
		if data.has(name) and not data[name] is Dictionary:
			return false
	for name:String in ["driving","crouched","seated","impact_latched","check"]:
		if data.has(name) and not data[name] is bool:
			return false
	var food:Dictionary=data.get("dinner",{})
	if not food.get("run_id") is String or food.run_id.is_empty() or str(food.run_id).length()>192:
		return false
	for field:String in ["day","cash","card","visits","debt"]:
		if not _number(food.get(field)) or float(food[field])<.0:
			return false
	if not _number(food.day,1000000.) or int(food.day)<1:
		return false
	if not food.get("inside") is bool or not food.get("meal") is String or not food.get("jacket") is String:
		return false
	for field:String in ["transfers","events"]:
		if not food.get(field) is Array:
			return false
	for field:String in ["relations","memories","wallets","postcards","observation","street_records","contracts","incidents","serial","routine","campaign","first_week","transit","world_play","reputation","gossip_contacts"]:
		if food.has(field) and not food[field] is Dictionary:
			return false
	for person:String in ["lida","sanya","timur"]:
		if not food.get("relations",{}).get(person) is Dictionary or not food.get("memories",{}).get(person) is Array:
			return false
	if food.has("observation") and (not food.observation.get("ticket") is bool or not _number(food.observation.get("rides"))):
		return false
	if not preload("res://sim/credit.gd").valid(food.get("credit_book",{})):
		return false
	if not preload("res://sim/infamy.gd").valid(food.get("infamy",{})):
		return false
	if not preload("res://sim/minibus/fare.gd").valid(food.get("infamy",{}).get("story",{}).get("seats",{})):
		return false
	if not preload("res://sim/unpaid/settlement.gd").valid(food):
		return false
	if not preload("res://sim/yard_day.gd").valid(food.get("infamy",{}).get("story",{}).get("wire",{})):
		return false
	if not preload("res://sim/street_witnesses.gd").valid(food.get("street_witnesses",{})):
		return false
	if not preload("res://sim/cart_records.gd").valid(food.get("cart_scores",{})):
		return false
	if not _race_records(food) or not food.get("photo_fee",false) is bool:
		return false
	if food.has("postcards"):
		var cards:Dictionary=food.postcards
		if cards.size()>7:
			return false
		for slot:String in cards:
			if not slot in Book.CARDS and slot!="free":
				return false
			var entry:Variant=cards[slot]
			if not entry is Dictionary or not entry.get("image") is String or entry.image.length()>52500 or not entry.image.begins_with("/9j/"):
				return false
			if not _number(entry.get("minute",.0),1441.) or not _number(entry.get("day",1),1.e7):
				return false
	if not data.get("friday",{}).get("campaign_mode",false):
		return true
	if not _number(data.friday.get("absolute_minute"),1.e10) or not _number(food.get("population_seed")):
		return false
	if not food.get("routine",{}).has_all(["skin","clothes","mouth","alcohol","minute"]):
		return false
	if not food.get("campaign",{}).has_all(["employed","ending","intro","jobs","key","missions","services","calls"]):
		return false
	if food.has("serial"):
		var serial:Dictionary=food.serial
		if not serial.get("phase") is String or not serial.get("history") is Array or not serial.get("flags") is Dictionary or not serial.get("trust") is Dictionary:
			return false
		if not serial.get("selected") is String or not serial.get("ending") is String:
			return false
	return true


func _slot(episode:bool) -> Slot:
	var store:=Slot.new()
	store.select_episode(episode)
	return store


func _name(saved:Dictionary) -> String:
	var dinner:Dictionary=saved.dinner
	var label:="За мой счёт" if saved.friday.campaign_mode else "Ужин с кентами"
	var time:=int(saved.minutes)
	return "%s   ·   день %d, %02d:%02d" % [label,int(dinner.day),floori(time/60.0),time%60]


func screen(line:="") -> void:
	pending.clear()
	waiting=false
	var rows:=[["Открыть файл сохранения",pick]]
	for episode:bool in [false,true]:
		var stored:=_slot(episode).load_latest()
		if not stored.is_empty() and stored.has("friday") and bool(stored.friday.get("campaign_mode",false))!=episode:
			rows.append(["Скачать · "+_name(stored),download.bind(episode)])
	rows.append(["Назад",game._show_title if game.menu_open else game._pause])
	var note:=line+"\n\n" if not line.is_empty() else ""
	note+="В этой вкладке игра сохраняется автоматически. Скачай копию перед переносом в другой браузер или заменой HTML. Ужин и кампания хранятся отдельно."
	game._open("portable","ЧЁРТ    /    НА ЭТОМ УСТРОЙСТВЕ","Твои партии",note,rows)


func download(episode:bool) -> void:
	var stored:=_slot(episode).load_latest()
	if stored.is_empty():
		screen("Сейчас нет записи для этой истории.")
		return
	var tag:="ужин" if episode else "брод"
	var name:="Чёрт-%s-день-%d.chert" % [tag,int(stored.dinner.day)]
	JavaScriptBridge.download_buffer(archive(stored).to_utf8_buffer(),name,"application/octet-stream")
	screen("Браузер получил файл «%s»." % name)


func pick() -> void:
	var files:=JavaScriptBridge.get_interface("chertFiles")
	if files==null:
		screen("Открой сборку с поддержкой переноса сохранений.")
		return
	pending.clear()
	waiting=true
	tick=.0
	files.pick()
	game._open("portable_wait","ИМПОРТ","Выбери файл .chert","Данные проверяются только на этом устройстве.",[["Отмена",screen]])


func update(delta:float) -> void:
	if game.panel!="portable_wait":
		waiting=false
		return
	tick-=delta
	if tick>0:
		return
	tick=.25
	var files:=JavaScriptBridge.get_interface("chertFiles")
	var state:=str(files.status)
	if state=="wait":
		return
	waiting=false
	if state=="cancel":
		screen()
		return
	if state=="ready":
		pending=unpack(str(files.text))
	files.clear()
	if pending.is_empty():
		screen("Файл не читается или это не сохранение игры. Текущая запись осталась на месте.")
		return
	var current:=_slot(not pending.friday.campaign_mode).load_latest()
	var note:=_name(pending)+"\n\n"
	if current.is_empty():
		note+="Игра сохранит эту партию в браузере и откроет её."
	else:
		note+="Текущую запись этой истории заменит партия из файла. Если нужна старая версия, вернись назад и скачай её."
	game._open("portable_accept","ПРОВЕРКА ПРОЙДЕНА","Продолжить из файла?",note,[["Назад",screen],["Загрузить и продолжить",accept]])


func accept() -> void:
	if pending.is_empty():
		screen()
		return
	var episode:bool=not pending.friday.campaign_mode
	var store:=_slot(episode)
	store.load_latest()
	store.allow_replacement()
	if not store.write(pending):
		screen(store.error)
		return
	game.active_episode=episode
	game.slot=store
	game.saved=store.load_latest()
	pending={}
	game.resume_notice="Запись загружена."
	game._launch(true,not episode)

