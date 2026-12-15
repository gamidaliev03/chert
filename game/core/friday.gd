extends Node

const Clock := preload("res://sim/world_clock.gd")

const Campaign := preload("res://sim/campaign.gd")
const Hospital := preload("res://core/hospital.gd")
const Places := preload("res://world/friday_places.gd")
const Ledger := preload("res://sim/ledger.gd")
const Routine := preload("res://sim/routine.gd")
const Population := preload("res://sim/population.gd")
const FirstWeek := preload("res://sim/first_week.gd")
const Phone := preload("res://sim/phone_calls.gd")
const StreetLife := preload("res://core/brod_street_life.gd")
const OpenWorld := preload("res://core/open_world.gd")
const Regions := preload("res://world/regions.gd")

const BUILDINGS := {
	"hospital": "Районная больница",
	"home": "Садовая, 12",
	"office": "Подстанция скорой",
	"club": "Полночь",
}

var game
var active := false
var campaign: Campaign
var hygiene: Routine
var population: Population
const RegionalMissions := preload("res://sim/regional_missions.gd")
const TransportRules := preload("res://sim/transport.gd")
var missions: RegionalMissions
var week: FirstWeek
var phone: Phone
var ringing := ""
var ring_cd := 0.0
var rooms: Places
var hospital: Hospital
var street_people: StreetLife
const ConflictPlay := preload("res://core/conflict_play.gd")
var conflict: ConflictPlay
var region: OpenWorld
var landscape: Regions
var cast := {}
var room := ""
var started := false
var absolute_minute := float(Campaign.FIRST_MORNING)
var read_minute := -1
var intro_shown := false


func _init(owner: Node) -> void:
	game = owner


func enter(new_campaign: bool, snapshot: Dictionary = {}) -> void:
	game.traffic.reset(game)
	if hospital != null:
		hospital.dispose()
		hospital = null
	if is_instance_valid(street_people):
		street_people.hide()
		street_people.queue_free()
		street_people = null
	if conflict != null:
		conflict.dispose()
		conflict = null
	active = new_campaign
	game.infamy=preload("res://sim/infamy.gd").new(game.dinner.state) if active else null
	game.dares.setup(game.infamy)
	if is_instance_valid(region):
		region.rotor.retire()
		region.freight.park()
		region.queue_free()
		region = null
	if is_instance_valid(landscape):
		landscape.hide()
		landscape.queue_free()
		landscape = null
	if not active:
		campaign = null
		hygiene = null
		population = null
		week = null
		missions = null
		phone = null
		started = false
		intro_shown = false
		ringing = ""
		absolute_minute = float(Campaign.FIRST_MORNING)
		if is_instance_valid(rooms):
			rooms.queue_free()
			rooms = null
		_remove_people()
		room = ""
		return
	campaign = Campaign.new(game.dinner.state)
	hygiene = Routine.new(game.dinner.state)
	population = Population.new(game.dinner.state)
	week = FirstWeek.new(campaign, population)
	missions = RegionalMissions.new(campaign, TransportRules.new(game.dinner.state), population)
	street_people = StreetLife.new()
	add_child(street_people)
	street_people.setup(game, self)
	phone = Phone.new(game.dinner.state)
	conflict = ConflictPlay.new(self)
	hospital = Hospital.new(self)
	ringing = ""
	ring_cd = 0.0
	if not is_instance_valid(rooms):
		rooms = Places.new()
		game.add_child(rooms)
		_make_people()
	absolute_minute = float(snapshot.get("absolute_minute", Campaign.FIRST_MORNING))
	started = bool(snapshot.get("left_home", false))
	intro_shown = bool(snapshot.get("intro_shown", false))
	read_minute = -1
	room = str(snapshot.get("room", "home"))
	if game.get("nights")!=null:
		game.nights.resume()
	if not snapshot.is_empty() and not room.is_empty() and game.player.position.z > -10000.0:
		game.player.position.z -= 14000.0
	if snapshot.is_empty():
		game.player.position = rooms.spawn("home")
		game.player.heading = 0.0
		game.minutes = Campaign.FIRST_MORNING
		game.hud.message("Первый день  ·  Разговор с мамой изменит проводы.")
	_sync_world()
	if not conflict.hero_dead() and not conflict.serving_sentence() and not conflict.hero_collapse_pending():
		_step_clock()
	if campaign.progress.intro == "passed":
		_start_region()
	else:
		_start_landscape()
	game.motor_pool.place_showroom(game,region.regions if region!=null else landscape)
	if room == "custody" and str(conflict.incidents.data.active).is_empty():
		rooms.custody_released(true)
		rooms.open("custody", true)


func snapshot() -> Dictionary:
	return {
		"campaign_mode": active, "absolute_minute": absolute_minute, "left_home": started,
		"room": room, "intro_shown": intro_shown,
	}


func advance(delta: float) -> void:
	if is_instance_valid(rooms):
		rooms.lobby.follow(game.player.position, game.camera.position, delta)
	if _resolve_critical_health():
		return
	if started:
		absolute_minute += delta * Clock.GAME_MINUTES_PER_SECOND
	game.minutes = fposmod(absolute_minute, 1440.0)
	_step_clock()
	if _resolve_critical_health():
		return
	if region != null:
		region.update(delta)
	elif landscape != null:
		if room.is_empty():
			landscape.follow(game.player.position)
		landscape.set_hour(game.minutes / 60.0)
		street_people.advance(delta, landscape)
	hospital.update()
	conflict.update(delta)
	game.cabin.advance(delta)
	if _resolve_critical_health():
		return
	var call := phone.active()
	if call.is_empty():
		ringing = ""
		game.hud.update_call("")
		return
	var caller := _contact_name(str(call.creditor), str(call.name))
	game.hud.update_call(caller, fposmod(4.25 - ring_cd, 0.65) < 0.13)
	ring_cd -= delta
	if ringing != str(call.id) or ring_cd <= 0.0:
		ringing = str(call.id)
		ring_cd = 4.25
		game.sound.ring_phone()


func _resolve_critical_health() -> bool:
	if game.mode != "play":
		return false
	if conflict.hero_dead():
		conflict.show_death_result()
		return true
	if conflict.serving_sentence():
		conflict.show_prison_result()
		return true
	if conflict.hero_collapse_pending():
		conflict.show_hero_crisis()
		return true
	if float(hygiene.body.hp) > 0.0 or (region != null and region.in_transit()):
		return false
	if conflict.active() or bool(hygiene.body.get("acute_mortal", false)):
		conflict.hero_collapse()
	else:
		_admit()
	return true


func _step_clock() -> void:
	var minute := int(absolute_minute)
	if minute == read_minute:
		return
	read_minute = minute
	var calls: int = campaign.progress.calls.size()
	campaign.advance(minute)
	var food_before := float(week.state.food_minutes) if campaign.progress.intro == "passed" else INF
	week.advance(minute)
	missions.advance_family(minute)
	phone.advance(minute)
	var speed: Vector3 = game.player.velocity
	var effort := 0.0 if game.driving else speed.length() / 7.0
	hygiene.advance(minute, effort)
	hygiene.advance_vitals(minute, food_before, effort)
	if campaign.progress.calls.size() > calls and game.mode == "play":
		game.hud.message("Начальник звонит. Tab — Чёртофон.")
		game.sound.ring_phone()
	if campaign.progress.ending == "reputation":
		show_reputation_result()
		game._save()
		return
	if campaign.progress.intro != "active" and not intro_shown and not game.road.live() and not game.episodes.active():
		intro_shown = true
		if campaign.progress.intro == "failed":
			intro_failure()
		else:
			game.sound.speak("first_week_start")
			game._open("intro_result", "ГОЛОСОВОЕ ОТ САНЬКА" if campaign.progress.has("overtime") else "СУББОТА    /    ГОЛОСОВОЕ ОТ САНЬКА", "За мой счёт", "«А Тём, я всем переслал. Как ты и просил».\n\nДальше твой голос. «На катере! Сразу двенадцать мест! Проводы с работы — за мой счёт!»\n\nВ кармане один билет. На одного. Ищи Санька на стоянке такси.", [
				["Разыскать Санька", _continue_week],
			])
		game._save()


func show_reputation_result() -> void:
	var final_refusal:=campaign.reputation.win_scene()
	if final_refusal.is_empty():
		return
	var town:String=final_refusal.settlement
	var site:String=final_refusal.site
	var place_name:String=population.records[town].name
	var site_name:=site
	for row:Array in campaign.reputation.sites_in(town):
		if row[0]==site:
			site_name=str(row[1])
			break
	var resident:Dictionary=population.people.get(final_refusal.provider,{})
	var provider:=str(resident.get("name","Хозяин"))
	var line:="%s, %s. %s просит предоплату. Этот отказ закрасил последнее поселение." % [place_name,site_name,provider]
	if final_refusal.get("evaded_capture",not campaign.progress.caught):
		line+="\nИ не попался."
	if region != null and region.mayor.state.office_holder == "hero":
		line += "\nТы мэр. У проходной ждут рабочие. Долги остаются в телефоне, охрану можно нанять в кабинете."
	game._open("reputation_final","ВСЕ 20 ПОСЕЛЕНИЙ","ЧЁРТ",line,[["Остаться в регионе",_stay_after_ending]])


func _stay_after_ending() -> void:
	if campaign.apply("resume_free_play"):
		game._save()
	game._close()


func _continue_week() -> void:
	_start_region()
	game._close()
	game._save()


func follow_early_landscape(at: Vector3, hour: float) -> void:
	if active or region != null:
		return
	if not is_instance_valid(landscape):
		landscape = Regions.new()
		landscape.configure(Population.new({}))
		add_child(landscape)
		landscape.follow(at, true)
	else:
		landscape.follow(at)
	landscape.set_hour(hour)


func _start_region() -> void:
	if is_instance_valid(region):
		return
	region = OpenWorld.new(game, self)
	add_child(region)
	region.setup(landscape)
	landscape = null


func _start_landscape() -> void:
	if is_instance_valid(landscape):
		return
	landscape = Regions.new()
	landscape.configure(population)
	add_child(landscape)
	var outside: Vector3 = game.player.position if room.is_empty() else rooms.door(room)
	landscape.follow(outside, true)
	landscape.set_hour(fposmod(absolute_minute, 1440.0) / 60.0)


func start_taxi_shift() -> void:
	if region != null:
		region.start_taxi()


func start_company_favor() -> void:
	if region != null:
		region.start_favor()


func place_work_car() -> void:
	if region != null:
		region.park_work_car()


func crew_offer() -> bool:
	return region != null and region.crew.available()


func invite_crew_partner() -> void:
	if region != null:
		region.crew.invite()


func pawn_earrings_available() -> bool:
	return region != null and str(region.missions.state.earrings) in ["hero", "pawnshop"]


func pawn_earrings() -> void:
	if pawn_earrings_available():
		region.mission_panel("pawnshop")


func target(at: Vector3) -> String:
	if not active or game.driving:
		return ""
	if game.player.seated:
		return region.trade.barber.PREFIX if region != null and region.trade.barber.is_sitting() else ""
	if conflict.active():
		return "street_conflict"
	if room.is_empty():
		if game.wheel.near(at) and (region == null or not region.in_transit()):
			return "ferris"
		for place: String in BUILDINGS:
			if game._flat_distance(at, rooms.door(place)) < 1.60:
				return "door_" + place
		if game.downhill.near(at) and (region==null or not region.in_transit()):
			if region!=null:
				var spot:String=region.spot()
				if spot.begins_with("serial/"):
					return spot
			return "market_cart"
		var invitation: String = game.cabin.meeting.spot()
		if invitation != "":
			return invitation
		if region != null:
			return region.spot()
		if conflict.prop_counter_near(at):
			return "early_prop_counter"
		return street_people.near() if street_people != null else ""
	if room == "custody":
		if not str(conflict.incidents.data.active).is_empty():
			return "custody_gate" if game._flat_distance(at, rooms.point(room, "gate")) < 1.80 else ""
	if room == "hospital":
		var id := hospital.target(at)
		if not id.is_empty():
			return id
	if game._flat_distance(at, rooms.exit(room)) < (1.46 if room=="home" else 1.15):
		return "leave_room"
	match room:
		"home":
			if game._flat_distance(at, rooms.point(room, "phone")) < 1.48:
				return "kitchen_table"
			if not conflict.incidents.unavailable("valentina") and game._flat_distance(at, cast.valentina.position) < 1.50:
				return "mother"
			if game._flat_distance(at, rooms.point(room, "fridge")) < 1.50:
				return "household"
		"office":
			if not conflict.incidents.unavailable("ambulance_chief") and game._flat_distance(at, cast.boss.position) < 1.95:
				return "chief"
			if game._flat_distance(at, rooms.point(room, "cooler")) < 1.50:
				return "cooler"
		"club":
			if not conflict.incidents.unavailable("olya") and game._flat_distance(at, cast.olya.position) < 1.95:
				return "olya"
			if game._flat_distance(at, rooms.point(room, "dance")) < 1.7:
				return "dance"
	return ""


func building_title() -> String:
	if room == "custody":
		return "Дежурная часть"
	return str(BUILDINGS.get(room, ""))


func marker() -> Dictionary:
	if room.is_empty() and game.porch.carried() and not game.road.live():
		return {"name":"Ломбард «Два уса»","at":game.porch.SHOP}
	if not room.is_empty():
		match room:
			"home":
				if _ready_for_saturday():
					return {"name":"Ночлег", "at":rooms.point(room, "fridge")}
				return {"name": "Выход", "at": rooms.exit(room)}
			"office":
				if not campaign.progress.employed:
					return {"name":"Выход", "at":rooms.exit(room)}
				return {"name": "Начальник", "at": cast.boss.position}
			"club":
				if _ready_for_saturday() or _promises().get("club") in ["guest","sponsor"]:
					return {"name":"Выход", "at":rooms.exit(room)}
				return {"name": "Оля", "at": cast.olya.position}
			"hospital":
				return {"name":"Регистратура", "at": rooms.point(room,"registration")} if int(hospital.state.current)==0 else {"name":"Дежурный", "at":rooms.point(room,"doctor")}
			"custody":
				return {"name": "Решётка", "at": rooms.point(room, "gate")}
	if room.is_empty():
		var pin := str(game.dinner.state.get("chosen_street", ""))
		if not pin.is_empty():
			var point := _street_point(pin)
			if point.is_finite() and game._flat_distance(point,game.player.position)>1.60:
				return {"name": str(OpenWorld.BROD_MAP.get(pin,["Адрес"])[0]), "at":point}
			game.dinner.state.erase("chosen_street")
	var invitation: Dictionary = game.cabin.meeting.marker()
	if not invitation.is_empty():
		return invitation
	if region != null and region.lost != null:
		var owner_marker := region.lost.owner_marker()
		if not owner_marker.is_empty():
			return owner_marker
	if region != null and region.roadside != null:
		var roadside_marker := region.roadside.marker()
		if not roadside_marker.is_empty():
			return roadside_marker
	if room.is_empty() and bool(conflict.state.get("fairground_pin", false)):
		var counter := conflict.prop_counter()
		if counter.is_finite():
			return {"name": "Старая ярмарка · реквизит", "at": counter}
	if campaign.progress.intro == "active" and bool(campaign.progress.employed):
		return {"name": "Подстанция скорой", "at": rooms.door("office")}
	if campaign.progress.intro == "active":
		if _ready_for_saturday():
			return {"name": "Дом · до утра", "at": rooms.door("home")}
		return {"name": "Клуб «Полночь»", "at": rooms.door("club")}
	if region != null:
		var task := region.marker()
		if not task.is_empty():
			return task
		return {"name": "Фудкорт ТЦ", "at": region.point("food_court")}
	return {}


func _track_prop_counter() -> void:
	conflict.state.fairground_pin = not bool(conflict.state.get("fairground_pin", false))
	game._close()
	if conflict.state.fairground_pin:
		game.hud.message("Старая ярмарка на юго-восток от Садовой, за последними домами. Ищи зелёную вывеску у павильона.")
	game._save()


func prompt(id: String) -> String:
	if id == game.cabin.meeting.KEY:
		return game.cabin.meeting.prompt()
	if id=="market_cart":
		return "E   ·   Гонка в тележке"
	if id == "ferris":
		return "E   ·   Колесо обозрения"
	if Hospital.PROMPTS.has(id):
		return Hospital.PROMPTS[id]
	if id == "street_conflict" and conflict != null:
		return conflict.prompt()
	if id.begins_with(StreetLife.PREFIX) and street_people != null:
		return street_people.prompt(id)
	if id=="door_club" and _closed_club():
		return region.venues.prompt("leisure_brod_polnoch")
	if id.begins_with("door_"):
		return "E   ·   Войти"
	if id == "early_prop_counter":
		return "E   ·   Прилавок реквизита"
	if region != null and room.is_empty():
		var hint := region.prompt(id)
		if not hint.is_empty():
			return hint
	return {
		"leave_room": "E   ·   Выйти", "kitchen_table": "E   ·   Стол и телефон",
		"mother": "E   ·   Поговорить с мамой", "household": "E   ·   Домашние дела",
		"chief": "E   ·   Поговорить с начальником", "cooler": "E   ·   Попить воды",
		"olya": "E   ·   Поговорить с Олей", "dance": "E   ·   Выйти на танцпол",
		"custody_gate": "E   ·   Позвать дежурного",
	}.get(id, "")


func _closed_club() -> bool:
	return (region!=null and campaign.progress.intro!="active" and region.venues!=null
		and region.venues.barred("leisure_brod_polnoch"))


func interact(id: String) -> bool:
	if id == game.cabin.meeting.KEY:
		return game.cabin.meeting.meet()
	if id.begins_with(StreetLife.PREFIX) and street_people != null:
		return street_people.talk(id)
	if not active:
		return false
	if Hospital.PROMPTS.has(id) and room == "hospital":
		hospital.interact(id)
		return true
	if id=="door_club" and _closed_club():
		return region.venues.panel("leisure_brod_polnoch")
	if id.begins_with("door_"):
		_change_room(id.trim_prefix("door_"), true)
		return true
	match id:
		"market_cart":
			game.downhill.directory(false)
		"ferris":
			game.wheel.ticket_desk()
		"street_conflict":
			conflict.answer()
		"early_prop_counter":
			return conflict.open_prop_counter()
		"custody_gate":
			conflict.custody()
		"leave_room":
			_change_room(room, false)
		"kitchen_table":
			_kitchen()
		"mother":
			_mother()
		"household":
			_household()
		"chief":
			_chief()
		"cooler":
			drink_water("Вода с лёгким привкусом канистры.")
		"olya":
			_club()
		"dance":
			if game.get("nights")!=null:
				game.nights.floor_menu()
			elif region != null:
				region.leisure.karaoke()
			else:
				game.sound.venue_music()
				game.hud.message("Под низкой колонкой дрожит пол.")
		_:
			return region.interact(id) if region != null else false
	return true


func phone_status() -> String:
	if not active:
		return ""
	var body_text := campaign.intro_line()
	if campaign.progress.intro == "passed":
		body_text = "Сытость %d%%." % roundi(100.0 * week.satiety())
	body_text += "\n" + hygiene.phone_line()
	return body_text


func phone_rows() -> Array:
	if not active:
		return []
	var rows := [["Кому должен", _debts.bind(0)],["Улицы Солнечного Брода", city_map]]
	if street_people != null:
		rows.append(["Соседи и обещания",street_people.directory])
	if region != null:
		if region.get("serial") != null:
			rows.push_front(["За мой счёт · сюжет",region.get("serial").journal])
		rows.append(["Карта региона", region.map])
		if region.roadside != null:
			rows.append(["Дорожные записки · обочина", region.roadside.journal])
		rows.append(["Магазины и приёмки", region.trade.directory])
		rows.append(["Бродский авторемонт · маршрут", region.trade.pin_garage])
		rows.append(["Карта кредиторов", region.map.bind(true)])
		rows.append(["Вызвать такси", region.taxi.panel])
		rows.append(["Квартирный вопрос · жильё и ключи", region.property.listings])
		rows.append(["Куда сходить · досуг", region.recreation_map])
		rows.append(["Дела жителей", region.errands_map])
		if region.lost != null and (region.lost.state.seen or region.lost.state.can != "yard"):
			rows.append(["Бюро находок", region.lost.journal])
		if not region.venues.sessions.state.gallery.is_empty():
			rows.insert(0,["Галерея Чёртофона",region.venues.sessions.gallery])
	elif is_instance_valid(landscape):
		if _backup_available():
			rows.push_front(["Диспетчерская · записать долг", _back_door])
		rows.append(["Карта региона", _early_map])
		var pinned := bool(conflict.state.get("fairground_pin", false))
		rows.append(["Снять отметку ярмарки" if pinned else "Старая ярмарка · сценический реквизит", _track_prop_counter])
	rows.append(["История Артёма · ход партии", story_journal])
	if hospital != null and not hospital.state.visits.is_empty():
		rows.append(["Больница · мои обращения", hospital.history])
	var call := phone.active()
	if not call.is_empty():
		rows.insert(0, ["Входящий · %s" % _contact_name(str(call.creditor), str(call.name)), _incoming])
	if campaign.progress.calls.any(func(entry: Dictionary): return entry.status == "ringing"):
		rows.append(["Ответить начальнику", _call_answer])
	return rows


func _early_map(roads := false) -> void:
	var at: Vector3 = game.player.position if room.is_empty() else rooms.door(room)
	var marks := campaign.reputation.atlas_marks()
	game._open("atlas", "ЧЁРТОФОН  ·  КАРТА РЕГИОНА", campaign.reputation.atlas_title(), OpenWorld.MapView.LEGEND,
		[["В телефон", game._phone], ["Скрыть дороги" if roads else "Показать проезды и переправы", _early_map.bind(not roads)]])
	var here := OpenWorld.Atlas.normalized(Vector2(at.x, at.z))
	game.hud.add_panel_content(OpenWorld.MapView.new(landscape.map_data(), marks, [], game._reputation_places, here, roads))


func _incoming() -> void:
	var call := phone.active()
	if call.is_empty():
		game._phone()
		return
	var name := _contact_name(str(call.creditor), str(call.name))
	var rows := [
		["Выслушать", _resolve_call.bind("listen")],
		["Вернуть четверть", _resolve_call.bind("quarter")],
		["Сбросить", _resolve_call.bind("reject")],
		["Убрать телефон, не отвечая", game._close],
	]
	if not call.get("reminder", false):
		rows.insert(1, ["Пообещать вернуть позже", _resolve_call.bind("promise")])
	game._open("incoming", "ЧЁРТОФОН", name, "Долг %d ₽. Срок — %s." % [
		int(call.amount), _deadline(int(call.due)),
	], rows)


func _resolve_call(choice: String) -> void:
	var result := phone.reject() if choice == "reject" else phone.answer(choice)
	if not result.is_empty():
		game.hud.message("Звонок записан. Остаток %d ₽." % int(result.get("balance", result.get("amount", 0))))
		game._save()
	game._phone()


func _debts(page: int) -> void:
	var entries := phone.registry().filter(func(entry: Dictionary): return int(entry.amount) > 0)
	var rows := []
	for index in range(page * 4, mini(entries.size(), (page + 1) * 4)):
		var entry: Dictionary = entries[index]
		rows.append(["%s  ·  %d ₽" % [_contact_name(str(entry.creditor), str(entry.name)), int(entry.amount)], _debt.bind(entry)])
	if page > 0:
		rows.append(["Назад по списку", _debts.bind(page - 1)])
	if entries.size() > (page + 1) * 4:
		rows.append(["Дальше", _debts.bind(page + 1)])
	rows.append(["В телефон", game._phone])
	var body := "Контакты сохранены вместе с расписками. Просрочка каждого договора идёт отдельно."
	if entries.is_empty():
		body = "Действующих долгов нет."
	game._open("debts", "ЧЁРТОФОН", "Кому должен", body, rows)


func _debt(entry: Dictionary) -> void:
	var active_search: Dictionary = entry.get("search", {})
	var place := str(entry.get("meeting", entry.get("place", "")))
	var lead: Dictionary = phone.state.leads.get(entry.creditor, {})
	if place.is_empty():
		place = str(lead.get("place", ""))
	var where := _meeting_label(place)
	if not active_search.is_empty():
		where += "\nКредитор пытается тебя найти."
	var rows := [["Назад к списку", _debts.bind(0)]]
	if region != null and entry.creditor == "mfo":
		where = "Снежный Плёс, ломбард «Окно на перевале». Борька сидит за левой стойкой с 07:00 до 17:00." + ("\nКредитор пытается тебя найти." if not active_search.is_empty() else "")
		rows.push_front(["Отметить стойку Борьки", region.trade.pin_mfo])
	if region != null and population.people.has(entry.creditor):
		var resident: Dictionary = population.people[entry.creditor]
		where += "\nДомашний адрес: %s." % str(resident.address)
		rows.push_front(["Отметить дом кредитора", region.track_creditor_home.bind(str(entry.creditor))])
	if str(entry.kind) == "contract":
		rows.insert(0, ["Погасить %d ₽" % int(entry.amount), _pay_debt.bind(str(entry.id), int(entry.amount))])
	game._open("debt", "КОМУ ДОЛЖЕН", _contact_name(str(entry.creditor), str(entry.name)),
		"%d ₽. Срок — %s.\n%s" % [int(entry.amount), _deadline(int(entry.due)), where], rows)


func _meeting_label(place: String) -> String:
	if place == "employer_brod":
		return "Бродский авторемонт · проходная с 07:00 до 15:00"
	if BUILDINGS.has(place):
		return str(BUILDINGS[place])
	if place in ["do_poluchki", "brod_dispatch"]:
		return "До получки" if place == "do_poluchki" else "Диспетчерская подстанции"
	if OpenWorld.PLACES.has(place):
		return str(OpenWorld.PLACES[place][0])
	if OpenWorld.Taxi.STOPS.has(place):
		return str(OpenWorld.Taxi.STOPS[place])
	if region != null and region.venues.records.has(place):
		return str(region.venues.records[place].name)
	var home: Dictionary = population.homes.get(place, {})
	if not home.is_empty() and not home.residents.is_empty():
		return str(population.people[home.residents[0]].address)
	return "Место встречи не записано."

func _pay_debt(id: String, amount: int) -> void:
	var payment := campaign.ledger.repay(id, "hero", amount, int(absolute_minute))
	if payment == 0:
		game.hud.message("Не хватает денег.")
	else:
		phone.advance(int(absolute_minute))
		game.hud.message("Договор погашен. Звонки по нему отменены.")
		game._save()
	_debts(0)


func _contact_name(id: String, fallback: String) -> String:
	return "Толя с подстанции" if id == "tolya" else fallback


func _deadline(minute: int) -> String:
	return "день %d, %02d:%02d" % [floori(minute / 1440.0) + 1, posmod(int(minute / 60.0), 24), posmod(minute, 60)]

func _call_answer() -> void:
	if campaign.apply("answer_boss"):
		game.sound.speak("chief_phone")
		game.hud.message("Начальник ждёт лично на подстанции.")
		game._save()
	game._phone()


func _change_room(place: String, entering: bool) -> void:
	game.mode = "transit"
	game.player.stop()
	rooms.open(place, not entering)
	game.sound.effect("door")
	await get_tree().create_timer(0.26).timeout
	if not active:
		return
	if entering:
		room = place
		if place == "custody":
			rooms.custody_released(false)
		game.player.position = rooms.spawn(place)
		game.player.heading = 0.0
		if place == "home":
			var encounter := hygiene.home_arrival(int(absolute_minute))
			if encounter.get("status") == "caught":
				game.hud.message("Приставы застали тебя у подъезда. Долг %d ₽. Взыскано %d ₽." % [
					int(encounter.debt_at_door), int(encounter.enforced),
				])
	else:
		if place == "hospital":
			hospital.close_visit()
			if hospital.state.return_to_custody:
				hospital.state.return_to_custody = false
				if not str(conflict.incidents.data.active).is_empty():
					room = "custody"
					game.player.position = rooms.spawn(room)
					rooms.custody_released(false)
					game.reset_camera = true
					game._close()
					game._save()
					return
		room = ""
		game.player.position = rooms.door(place) + Vector3(0, 0.02, 0.88)
		if place == "custody":
			var at: Vector3 = game.player.position
			var terrain := region.regions if region != null else landscape
			game.player.position.y = terrain.height_at(at.x, at.z) + .04
		if place in ["office","club"]:
			game.player.position.z += .93
		if place == "home":
			game.player.position += Vector3(1.28,0,.32)
			game.player.heading = -1.47
		else:
			game.player.heading = PI
		if not started and place == "home":
			started = true
			game.hud.message("Веди джойстик к цели. Санёк подбросит через меню «Ещё»." if game.hud.touch else "H — выбрать район. Зажми X и W, чтобы идти к цели.")
	game.player.visual.rotation.y = game.player.heading
	if region != null and not entering:
		region.regions.follow(game.player.position, true)
	game.reset_camera = true
	game._close()
	game._save()
	if place=="home" and entering and _ready_for_saturday():
		game._follow_camera(.016)
		_homecoming()


func _kitchen() -> void:
	game.sound.speak("chief_phone")
	game._open("kitchen_table", "САДОВАЯ, 12", "Телефон на клеёнке", "Начальник ждёт на подстанции с восьми. Санёк уже придумал, где отметить увольнение. Осталось уволиться.", [
		["Запомнить", game._close], ["Домашние дела", _household], ["Открыть Чёртофон", game._phone],
		["Посмотреть вступление", game.intro.start.bind(game,true)],
	])


func _mother() -> void:
	game.sound.speak("mother_hello")
	var rows := [
		["Домашние дела", _household], ["Закончить разговор", game._close],
	]
	if campaign.progress.intro == "active" and not _promises().has("mother"):
		_mother_choice(false)
		return
	if region != null:
		rows.insert(1, ["Поговорить о шкатулке и документах", region.mission_panel.bind("apartment")])
	game._open("mother", "САДОВАЯ, 12", "Валентина", "Обед на столе. Смену хоть доведи до конца. И куртку смени, она на табаке стоит.", rows)


func _household() -> void:
	var rows := [
		["Поесть", _home_eat], ["Принять душ", _clean.bind("shower")],
		["Почистить зубы", _clean.bind("brush")], ["Переодеться", _clean.bind("clothes")],
		["Провести время дома до 08:00", _sleep], ["Встать", game._close],
	]
	if not started:
		rows.remove_at(4)
	rows.insert(1, ["Налить воды из графина", drink_water.bind("Мама оставила графин на кухне.")])
	game._open("household", "САДОВАЯ, 12", "Дома", hygiene.phone_line(), rows)


func drink_water(line: String) -> void:
	hygiene.hydrate()
	game.sound.effect("plate")
	game._close()
	game.hud.message(line + " Запас воды %d%%." % roundi(100.0 * float(hygiene.body.water) / Routine.FULL_WATER))
	game._save()


func _admit() -> void:
	hospital.emergency()


func _clean(action: String) -> void:
	hygiene.apply(action)
	game.sound.effect("plate")
	game._save()
	_household()


func _home_eat() -> void:
	var day := floori(absolute_minute / 1440.0)
	if week.satiety() >= .999:
		game.hud.message("Ты сыт. Тарелка осталась в холодильнике.")
	elif int(week.state.get("home_meal_day", -1)) == day:
		game.hud.message("Сегодняшнюю порцию уже съел. На полке только пустая тарелка.")
	elif week.eat("meal"):
		week.state.home_meal_day = day
		game.hud.message("Разогрел мамин обед. Сытость %d%%." % roundi(week.satiety()*100))
	else:
		game.hud.message("Мама накрыла обед и оставила на потом.")
	game._save()
	game._close()


func _sleep() -> void:
	var first_night := _ready_for_saturday() and room=="home"
	var next := (floori((absolute_minute - 480.0) / 1440.0) + 1) * 1440 + 480
	absolute_minute = float(next)
	game._close()
	_step_clock()
	if first_night:
		# A short cut from Friday morning to the following breakfast includes a wash.
		for action:String in ["brush","clothes","shower"]:
			hygiene.apply(action)
		hygiene.hydrate()
	game._save()


func _chief() -> void:
	if not campaign.progress.employed:
		game.sound.speak("chief_refusal")
		var rows := [["Уйти", game._close]]
		if _backup_available():
			rows.push_front(["Оставить счёт за бензин Толе", _back_door])
		game._open("chief", "ПОДСТАНЦИЯ СКОРОЙ", "Начальник", "Ты даже на свои проводы умудрился опоздать заранее. Ключи у меня. Ступай.", rows)
		return
	game.sound.speak("chief_intro")
	game._open("chief", "ПОДСТАНЦИЯ СКОРОЙ    /    СМЕНА № 12", "Начальник", "Тёма, тут Толя на бензин семьсот внёс. А ты уже всем написал, что увольняешься?\n\n— Так вы первые узнали. Там я в общий чат.", [
		["Уволиться · бензин в долг, 700 ₽", _quit.bind("fuel")],
		["Сдать ключи по-тихому · без долга", _quit.bind("resign")],
		["Пнуть начальника и бросить смену", _quit.bind("kick")],
		["Сказать, что ещё подумаю", game._close],
	])


func _quit(kind: String) -> void:
	if not campaign.apply("leave_job", "walkout" if kind=="fuel" else kind):
		return
	_promises().boss = kind
	if kind in ["kick","fuel"]:
		if kind=="kick":
			game._gesture(game.player.visual, "kick")
			cast.boss.position.x += 0.35
			campaign.record_distrust("ambulance_chief", "Сорвал смену и пнул начальника.", "ambulance_chief")
			game.sound.speak("chief_kick")
			game.hud.message("Уволен. Начальник больше не даст тебе в долг.")
		else:
			game._gesture(game.player.visual, "offer")
			campaign.record_distrust("ambulance_chief", "Записал бензин на Толю, хотя обещал рассчитаться сам.", "ambulance_chief")
			game.sound.speak("chief_leave")
		_charge_shift_fuel()
		game.sound.cue("task")
	else:
		game.sound.speak("chief_leave")
		game.hud.message("Смена сорвана. У Оли в «Полночи» можно занять на проводы.")
	_sync_world()
	game._close()
	game._save()
	if kind=="fuel":
		game._open("chief", "СМЕНА СДАНА    /    ТОЛЯ    700 ₽", "А кто вернёт?", "— Я, конечно. В пятницу.\n— Так сегодня пятница.\n— Слушайте, ну я же год не сказал.\n\nНачальник больше тебе не верит. По дороге домой можно заглянуть к Оле в «Полночь».", [
			["На выход", game._close],
			["Позвонить маме про проводы", _mother_choice.bind(false)] if not _promises().has("mother") else ["Долг Толе",_debts.bind(0)],
		])


func _charge_shift_fuel() -> void:
	campaign.ledger.state.wallets.get_or_add("tolya", 3400)
	var debt := campaign.ledger.issue("tolya", "hero", "neighbor", 700, int(absolute_minute), {"site": "office"})
	if not debt.is_empty():
		campaign.ledger.transfer("hero", "ambulance", 700, "fuel_for_missed_shift")
		phone.advance(int(absolute_minute))
		game.hud.message("Толя записал твой номер. Долг 700 ₽ за смену.")


func _club() -> void:
	game.sound.speak("olya_door")
	var body_text := "Вход 300 ₽. Сегодня караоке у стены. Если хочешь зал целиком, это пятьдесят тысяч."
	var rows := [
		["Купить вход  ·  300 ₽", _club_door],
		["Снять клуб  ·  50 000 ₽", _book_club],
		["Спросить у Оли 500 ₽ в долг", _olya_loan],
		["Вернуться", game._close],
	]
	if campaign.progress.intro == "active" and not _promises().get("club") in ["guest","sponsor"]:
		rows[2] = ["Предложить Оле сделку · 500 ₽",_club_pitch]
		rows.push_front(rows.pop_at(2))
	if game.get("nights")!=null:
		for option:Array in rows:
			if option[1]==_club_door and game.nights.paid():
				option[0]="К сцене · есть браслет"
		rows.insert(-1,["Программа вечера",game.nights.floor_menu])
	if region != null and region.lost.state.can == "hero":
		rows.insert(0, ["Показать Оле грушевую «Кошку»", region.lost.ask_olya])
	if conflict.state.get("remembered_by", {}).has("olya"):
		body_text = "Ты здесь уже устроил драку. В долг больше не дам. За вход плати в кассу."
	game._open("club", "ПОЛНОЧЬ", "Оля", body_text, rows)


func _club_door() -> void:
	if game.get("nights")!=null:
		if game.nights._block(game.nights.CLUB):
			return
		if game.nights.paid():
			game.nights.floor_menu()
			return
	if campaign.ledger.transfer("hero", "club", 300, "club_entry"):
		if campaign.progress.intro=="active" and not _promises().has("club"):
			_promises().club="paid"
		game.sound.venue_music()
		if game.get("nights")!=null:
			game.nights.stamp()
		game.hud.message("Оля надела браслет. Проходи к сцене.")
	else:
		game.hud.message("Вход стоит 300 ₽.")
	game._close()
	game._save()


func _book_club() -> void:
	if campaign.apply("book_service", "club_opening"):
		game.sound.venue_music()
		game.hud.message("Зал открыт. Свет на танцполе включился.")
	else:
		game.hud.message("Оля проверила кассу. Зал уже оплачен или не хватает денег.")
	_sync_world()
	game._close()
	game._save()


func _olya_loan(offer := "") -> void:
	if not offer.is_empty() and _promises().get("club") in ["guest","sponsor"]:
		game._close()
		return
	if conflict.state.get("remembered_by", {}).has("olya"):
		game.hud.message("Оля помнит драку и отказала в займе.")
	elif hygiene.refuses_credit():
		game.hud.message("Оля отступила. «Давай поговорим после душа».")
	else:
		campaign.ledger.state.wallets.get_or_add("olya", 5600)
		var id := campaign.ledger.issue("olya", "hero", "neighbor", 500, int(absolute_minute), {"site": "club"})
		if not id.is_empty():
			phone.advance(int(absolute_minute))
			if not offer.is_empty():
				_promises().club = offer
				var note := "Продал Оле место, которое обещал Михалычу." if offer == "guest" else "Взял аванс за рекламу на катере, не спросив капитана."
				campaign.record_distrust("olya", note, "olya")
				game.sound.cue("earn")
				game._save()
				game._open("club","ПОЛНОЧЬ    /    ОДОЛЖЕНО    500 ₽","Оля",("А Михалычу ты что продал? Место за бортом?" if offer=="guest" else "Капитан на громкой. Слышишь, как он против?")+"\n\nДеньги я дала. Раз уж ты такой деловой, запишу и сумму, и обещание.",[["Пора идти",game._close]])
				return
		game.hud.message("Оля дала 500 ₽. Номера и срок в Чёртофоне." if not id.is_empty() else "Оля не может одолжить.")
	game._save()
	game._close()


func _make_people() -> void:
	cast.valentina = game._actor("valentina", game, rooms.point("home", "mother"), -1.12)
	cast.boss = game._actor("boss", game, rooms.point("office", "boss"), 2.75)
	cast.olya = game._actor("olya", game, rooms.point("club", "cashier"), -1.75)
	for id: String in cast:
		cast[id].set_meta("resident_id", "ambulance_chief" if id == "boss" else id)


func _remove_people() -> void:
	for actor: Node3D in cast.values():
		actor.queue_free()
	cast.clear()


func _sync_world() -> void:
	rooms.set_office_key(false, not campaign.progress.employed)
	rooms.set_club_booked(campaign.progress.services.has("club_opening"))


func story_journal() -> void:
	var rows := []
	var scenes := PackedStringArray()
	var req := campaign.intro_requirements()
	scenes.append("Пятница. Увольнение %s · долг %s · первый отказ %s." % [
		_mark(req.job), _mark(req.obligation), _mark(req.distrust)])
	if region != null:
		var chapter: Dictionary = week.state
		scenes.append("ТЦ. Знакомства %d/4 · общая работа %s · машина %s." % [
			["sanya","driver_kostya","rita","lekha"].filter(func(id): return chapter.met.has(id)).size(),
			_mark(chapter.favor_done), _mark(not str(chapter.vehicle).is_empty())])
		scenes.append("В руках. Магнит %s · сумка %s." % [_mark(chapter.items.magnet.holder == "hero"), _mark(chapter.items.bag.holder == "hero")])
		var contract := str(missions.state.get("family_contract", ""))
		if not contract.is_empty():
			scenes.append("Семейный кредит. Валентина подписала. Остаток %d ₽, из её денег внесено %d ₽." % [
				campaign.ledger.amount_due(contract,int(absolute_minute)),int(missions.state.get("mother_paid",0))])
		var board: Dictionary = region.mayor.state
		var offer:Dictionary=region.mayor.offer()
		var condition:="Приглашение получено" if offer.invitation else "Время в игре %.1f/50 ч" % (float(board.active_seconds)/3600.)
		scenes.append("Кунис. Пивоварни %d/%d · %s\n%s" % [
			board.breweries.size(),region.mayor.BREWERIES.size(),condition,offer.line])
		rows.append(["Дела жителей", region.errands_map])
		rows.append(["Заведения и занятия", region.recreation_map])
		rows.append(["Посмотреть, кому должен", region.map.bind(true)])
		rows.append(["Репутация на карте", region.map])
	else:
		scenes.append("Начальник на подстанции. Сдай смену, оставь счёт за бензин на Толе или займи у Оли в «Полночи». Если не вышло, позвони в диспетчерскую. Возвращайся на Садовую, 12 и ложись спать.")
	scenes.append("Тебе отказали в долг и тебя узнали во всём поселении: %d/20." % campaign.reputation.count())
	rows.append(["В Чёртофон", game._phone])
	game._open("campaign_journal", "ЧЁРТОФОН", "История Артёма", "\n\n".join(scenes), rows)


func _mark(achieved: bool) -> String:
	return "✓" if achieved else "—"


func _promises() -> Dictionary:
	return game.dinner.state.get_or_add("friday_promises",{})


func _ready_for_saturday() -> bool:
	return campaign.progress.intro=="active" and campaign.intro_requirements().values().count(true)==3


func _backup_available() -> bool:
	return campaign.progress.intro=="active" and not _ready_for_saturday() and (
		not campaign.progress.employed or campaign.progress.has("overtime") or conflict.incidents.unavailable("ambulance_chief"))


func _back_door() -> void:
	game._open("chief", "ДИСПЕТЧЕРСКАЯ   /   ЗВОНОК", "За счёт Толи", "— Я сегодня всё-таки увольняюсь. Толя же на бензин скинулся? Так ему и верну, на проводах.\n— Он это слышал. Сказал, только под расписку.", [
		["Оставить Толе расписку · 700 ₽",_take_receipt],
		["Сбросить",game._close],
	])


func _take_receipt() -> void:
	if _backup_available():
		if campaign.progress.employed:
			campaign.apply("leave_job","walkout")
		_promises().boss = "fuel"
		_charge_shift_fuel()
		campaign.record_distrust("tolya", "Переложил смену и бензин на напарника.", "tolya")
		_sync_world()
		game.sound.cue("task")
		game._save()
	game._close()


func _club_pitch() -> void:
	game._open("club","КЛУБ «ПОЛНОЧЬ»   /   В ДОЛГ","Оля","Весь город гудит, что ты катер снял. А я, значит, на берегу в гардеробе? Давай так. Я тебе пятьсот до зарплаты, ты мне…\n\n— Зарплаты у меня уже нет. Давай сначала про катер.",[
		["«Сядешь у окна вместо Михалыча»",_olya_loan.bind("guest")],
		["«Баннер клуба повесим на корму»",_olya_loan.bind("sponsor")],
		["Не брать деньги",game._close],
	])


func _mother_choice(at_home: bool) -> void:
	game._open("mother", "САДОВАЯ, 12    /    НА ПРОВОДЫ", "Валентина", "Сын, за мной-то кто заедет? Я салат уже в кастрюлю положила. Нашу, на восемь литров. В автобусе с этой штукой мне тоже билет брать?", [
		["«Заберу сам. И тебя, и кастрюлю»",_set_mother.bind("help",at_home)],
		["«Заедет Лёха» · Лёха не в курсе",_set_mother.bind("dodge",at_home)],
		["Сменить тему",_homecoming if at_home else game._close],
	])


func _set_mother(choice: String,at_home: bool) -> void:
	_promises().mother = choice
	game.sound.cue("flip")
	game._save()
	if at_home:
		_homecoming()
	else:
		game._close()
		game.hud.message("Мама ждёт тебя за салатом." if choice=="help" else "Забыть бы не забыть предупредить Лёху.")


func _homecoming() -> void:
	var rows := [["Выспаться и умыться · Сб, 08:00",_sleep],["Поесть, умыться, переодеться",_household],["Погулять ещё",game._close]]
	if not _promises().has("mother"):
		rows.insert(1,["Позвать маму на проводы",_mother_choice.bind(true)])
	game._open("homecoming","ПЯТНИЦА   /   3 ИЗ 3", "Свободен до утра","Смена сдана, первый долг в телефоне. Кто-то уже жалеет, что тебе поверил. Теперь можно выспаться. Утром у Санька будут вопросы.",rows)


func friday_objective() -> String:
	if game.porch.carried():
		return "Телевизор  ·  в ломбард или домой"
	if not started:
		return "Уволься с шиком. Для начала выйди из дома"
	if room=="custody":
		return "Поговори с дежурным у решётки"
	if room=="hospital":
		return "Разберись со здоровьем в больнице"
	if room=="office":
		return "Поговори с начальником у стола" if campaign.progress.employed else "Смена сдана. Пора на улицу"
	if room=="club":
		return "Пора на улицу" if _ready_for_saturday() else "Предложи Оле сделку на 500 ₽"
	if campaign.progress.has("overtime") and not _ready_for_saturday():
		return "Подмена  ·  Tab — диспетчерская"
	if campaign.progress.employed:
		if _backup_available():
			return "Позвони диспетчеру · Tab"
		return "Сдай смену на подстанции скорой"
	if _ready_for_saturday():
		if campaign.progress.has("overtime"):
			return "Дождись голосового от Санька"
		return "Домашние дела · спать до 08:00" if room=="home" else "Вернись домой и ложись спать"
	if conflict.incidents.unavailable("olya") or hygiene.refuses_credit() or conflict.state.get("remembered_by",{}).has("olya"):
		return "Позвони в диспетчерскую · Tab"
	return "Займи на проводы у Оли в «Полночи»"


func intro_failure() -> void:
	# A long taxi route, verdict or night out can all cross the deadline.
	# Keep the same world, expenses, relationships and unlocked doors.
	if not campaign.continue_late():
		return
	intro_shown=false
	started=true
	game.sound.cue("task",-18.)
	game.sound.dialogue("again_tolya",null)
	game.hud.message("Толя подменяет тебя  ·  Tab — диспетчерская")


func serial_credits(result: Dictionary) -> void:
	game.hud.hud.show()
	game.hud.outcome = str(result.get("id",""))
	game.sound.cue("win", -8)
	var serial = region.get("serial")
	var after: Array = result.get("lines",[])
	var note := str(result.get("body",""))
	if not after.is_empty():
		note += "\n\n" + "\n".join(PackedStringArray(after))
	game._save()
	game._open("serial_final","ЗА МОЙ СЧЁТ    /    %s" % str(result.get("subtitle","Финал")).to_upper(),str(result.get("title","За мой счёт")),note,[
		["Остаться в Солнечном Броде",game._close],
		["Кто что запомнил",serial.journal],
		["Дальше · все 20 поселений",serial.town_journal],
		["Главное меню",game._show_title],
	])



func _street_point(id: String) -> Vector3:
	if id == game.cabin.meeting.ADDRESS and game.cabin.meeting.pin().is_finite():
		return game.cabin.meeting.pin()
	if id in BUILDINGS:
		return rooms.door(id)
	if id == "brod_night":
		return rooms.door("club")
	if id == "do_poluchki":
		return game.DOOR + Vector3(0,0,1.8)
	if id == "brod_pier":
		var outdoors := region.regions if region != null else landscape
		if outdoors.has_method("banquet_point"):
			return outdoors.banquet_point("desk")
	var source := region.regions if region!=null else landscape
	if is_instance_valid(source):
		var door := source.site(id)
		if door.is_finite():
			return door
	if OpenWorld.PLACES.has(id) and OpenWorld.PLACES[id][1].is_finite():
		return OpenWorld.PLACES[id][1]
	if region != null:
		return region._address_point(id)
	if landscape != null:
		var stop := landscape.stop(id)
		return stop if stop.is_finite() else landscape.site(id)
	return Vector3.INF


func _street_pin(id: String) -> void:
	if region != null:
		region.state.erase("brod_destination")
	if id.is_empty():
		game.dinner.state.erase("chosen_street")
	else:
		game.switch_pin()
		game.dinner.state.chosen_street = id
		game.hud.message("Метка · %s. Снять на карте M." % OpenWorld.BROD_MAP[id][0])
	game._close()
	game._save()


func _street_directory(page:=0) -> void:
	var ids := []
	for id: String in OpenWorld.BROD_MAP:
		if _street_point(id).is_finite():
			ids.append(id)
	var here: Vector3 = game.player.position if room.is_empty() else rooms.door(room)
	ids.sort_custom(func(a,b):return here.distance_squared_to(_street_point(a)) < here.distance_squared_to(_street_point(b)))
	var rows := []
	for id:String in ids.slice(page*6,(page+1)*6):
		rows.append(["%s  ·  %d м" % [OpenWorld.BROD_MAP[id][0], roundi(game._flat_distance(here,_street_point(id)))],_street_pin.bind(id)])
	if (page+1)*6 < ids.size():
		rows.append(["Дальше",_street_directory.bind(page+1)])
	if page>0:
		rows.append(["Ближе",_street_directory.bind(page-1)])
	rows.append(["Показать карту",city_map])
	game._open("addresses","СОЛНЕЧНЫЙ БРОД   /   АДРЕСА","Куда идём?","Выбери адрес для временной отметки. Рядом с ним вернётся основная цель.",rows)


func city_map(wider:=false) -> void:
	var outdoors := region.regions if region != null else landscape
	if not is_instance_valid(outdoors):
		return
	var at: Vector3 = game.player.position if room.is_empty() else rooms.door(room)
	var here := Vector2(at.x,at.z)
	var field := preload("res://sim/blocks.gd").BROD if not wider else Rect2(-375,-1050,1900,2780)
	var paths := outdoors.brod_streets(field)
	paths.append_array(game.world.street_footprints)
	var pins := []
	for id:String in OpenWorld.BROD_MAP:
		var pos := _street_point(id)
		var label := str(OpenWorld.BROD_MAP[id][0])
		var invited: bool = id == game.cabin.meeting.ADDRESS and not game.cabin.meeting.title().is_empty()
		if invited:
			label = game.cabin.meeting.title()
		var point := Vector2(pos.x,pos.z)
		if pos.is_finite() and field.has_point(point):
			pins.append({"id":id,"label":label,"at":point,"weight":4 if invited else OpenWorld.BROD_MAP[id][1]})
	var chosen := str(game.dinner.state.get("chosen_street",""))
	var rows := [["Адреса рядом",_street_directory],["Садовая" if wider else "Въезды и переправы",city_map.bind(not wider)]]
	if not chosen.is_empty() or (region!=null and region.state.has("brod_destination")):
		rows.push_front(["Снять отметку",_street_pin.bind("")])
	rows.append(["Весь регион",region.map if region!=null else _early_map])
	rows.append(["Вернуться в игру",game._close])
	var body := ("Масштаб меняется кнопками − и +." if game.hud.touch else "Колесо — масштаб.")+" Потяни, чтобы сдвинуть. Нажми на адрес, чтобы поставить отметку."
	if not chosen.is_empty() and OpenWorld.BROD_MAP.has(chosen):
		body += "\n\nОтмечено · %s" % OpenWorld.BROD_MAP[chosen][0]
	game._open("brod_map","КАРТА    /    СОЛНЕЧНЫЙ БРОД","Въезды и переправы" if wider else "Город на реке",body,rows)
	var view := OpenWorld.BrodMap.new(field,paths,pins,here,chosen,_street_pin)
	view.set("yaw",game.player.heading)
	view.set("goal",game.radar_target)
	game.hud.add_panel_content(view)

