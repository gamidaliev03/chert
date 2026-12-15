extends Node

const PropertyPlay := preload("res://core/property_play.gd")
const Roadside := preload("res://core/roadside_play.gd")
const Reach := preload("res://core/interaction_reach.gd")
const Population := preload("res://sim/population.gd")
const Regions := preload("res://world/regions.gd")
const Actions := preload("res://core/first_week_actions.gd")
const Leisure := preload("res://core/local_leisure.gd")
const Mayor := preload("res://sim/mayor.gd")
const Perception := preload("res://sim/perception.gd")
const Reputation := preload("res://sim/reputation.gd")
const Atlas := preload("res://world/region_atlas.gd")
const MapView := preload("res://ui/atlas.gd")
const BrodMap := preload("res://ui/brod_map.gd")
const EmployerJobs := preload("res://core/employer_jobs.gd")
const RegionalErrands := preload("res://core/resident_notices.gd")
const RotorPlay := preload("res://core/rotor_play.gd")
const FactoryFreight := preload("res://core/factory_freight.gd")
const CrewPlay := preload("res://core/crew_play.gd")
const ConflictPlay := preload("res://core/conflict_play.gd")
const RegionalMissions := preload("res://sim/regional_missions.gd")
const VenuePlay := preload("res://core/venue_play.gd")
const LostEffects := preload("res://core/lost_effects.gd")
const HomeResident := preload("res://core/home_resident.gd")
const Homes := preload("res://world/region_home_instances.gd")
const Taxi := preload("res://core/taxi_play.gd")
const SerialPlay := preload("res://core/serial_play.gd")

const PLACES := {
	"brod_pasture": ["Пастбище и пастух", Vector3(53.2, 0, 256.8)],
	"brod_market": ["Продавец на рынке", Vector3(25.25, 0, 63.7)],
	"taxi_stand": ["Стоянка такси", Vector3(14, 0, 34.7)],
	"food_court": ["Фудкорт ТЦ", Vector3(20.0, 0, 60.8)],
	"fairground": ["Ярмарочный павильон", Vector3(24.0, 0, 184.3)],
	"kickpark": ["Парк „Без сдачи“", Vector3(49.05, .02, 204.5)],
	"ferris": ["Колесо обозрения", Vector3(65.9, 1.0, 226.04)],
	"store": ["Продуктовая лавка", Vector3(-8.7, 0, 59.1)],
	"clothing": ["Сдать одежду", Vector3(-2.4, 0, 145.0)],
	"groceries": ["Сдать продукты", Vector3(-0.3, 0, 145.0)],
	"pawnshop": ["Приёмка при ломбарде", Vector3(-1.7, 0, 145.2)],
	"precinct": ["Дежурная часть", Vector3(25.0, 0, 106.0)],
	"casino": ["Золотая рыбка", Vector3(-12.0, 0, 97.1)],
	"river_camp": ["Палатка у реки", Vector3(28.0, 0, -15.0)],
	"brewery_brod": ["Пивоварня у товарной станции", Vector3.INF],
	"brewery_plyos": ["Варка на перевале", Vector3.INF],
	"brewery_yar": ["Речной розлив", Vector3.INF],
	"brewery_west": ["Западная пивоварня", Vector3.INF],
	"brewery_east": ["Восточная пивоварня", Vector3.INF],
	"kunis_hall": ["Мэрия Куниса", Vector3.INF],
	"liquor_shop": ["Алкомаркет «Пузырчатый конь»", Vector3.INF],
	"island_office": ["Адвокатура", Vector3.INF],
	"greenhouse": ["Теплицы Жени", Vector3.INF],
	"hotel": ["Гостиница у моря", Vector3.INF],
	"garage": ["Гараж Петровича", Vector3.INF],
	"record_store": ["Звук и свет", Vector3.INF],
	"club_bereg": ["Клуб у набережной", Vector3.INF],
	"lipki_garden": ["Огороды за баней", Vector3.INF],
}
const BROD_MAP := {
	"brod_fountain": ["Три карася", 1], "brod_lemonade": ["Лимонадная", 1], "brod_overlook": ["Смотровая", 1],
	"brod_zarechye": ["Часовая площадь", 2], "brod_sunbridge": ["Солнечный мост", 2],
	"brod_plaza": ["Круглая площадь", 2], "brod_pier": ["Причал", 2],
	"bridge_north": ["Верхний мост", 2], "bridge_south": ["Мост у устья", 2],
	"home": ["Садовая, 12", 2], "office": ["Подстанция", 2],
	"hospital": ["Районная больница", 2],
	"brod_station": ["Автостанция", 1], "brod_market": ["Рынок", 2],
	"brod_rail_station": ["Электричка", 2], "food_court": ["Фудкорт ТЦ", 2],
	"brod_night": ["Полночь", 1], "do_poluchki": ["До получки", 2],
	"river_camp": ["Стоянка у реки", 1], "fairground": ["Ярмарка", 1],
	"kickpark": ["Парк „Без сдачи“", 1],
	"ferris": ["Колесо обозрения", 1],
	"pawnshop": ["Ломбард", 1], "brod_pasture": ["Пастбище", 1],
	"store": ["Продукты", 1], "taxi_stand": ["Такси", 1],
	"brod_old_courts": ["Старые дворы", 2], "brod_cooperative": ["Артельный двор", 1],
	"brod_foundry": ["Мастерские", 2], "brod_boulevard": ["Кооперативный бульвар", 2],
}

var game
var friday
var regions: Regions
const Lavatory := preload("res://core/station_lavatory.gd")
var lavatory: Lavatory
var malls: MallPlay
const MallPlay := preload("res://core/mall_play.gd")
var actions: Actions
var leisure: Leisure
const MayorStreet := preload("res://core/mayor_street.gd")
var mayor_street: MayorStreet
var mayor: Mayor
var property: PropertyPlay
const RegionalTrade := preload("res://core/regional_trade.gd")
var trade: RegionalTrade
var employer_jobs: EmployerJobs
var errands: RegionalErrands
var rotor: RotorPlay
var freight: FactoryFreight
var crew: CrewPlay
var conflict: ConflictPlay
var missions: RegionalMissions
var venues: VenuePlay
var taxi: Taxi
var serial: SerialPlay
var transport
var state: Dictionary
var shared: Dictionary
var tick := 0.0
var location := ""
const CreditorPursuit := preload("res://core/creditor_pursuit.gd")
var pursuit: CreditorPursuit
var roadside: Roadside
var lost: LostEffects
var home_resident: HomeResident
var guest_house: Node3D
var _closing_guest_house: Node3D
var _house_light_minute := -1


func _init(owner: Node, story: Node) -> void:
	game = owner
	friday = story


func setup(existing_landscape: Regions = null) -> void:
	shared = game.dinner.state
	state = shared.get_or_add("world_play", {"promises": {}, "task": {}, "events": [], "visited": {}, "guest": {}})
	actions = Actions.new(friday, game)
	leisure = Leisure.new(game)
	mayor = Mayor.new(shared)
	mayor.register_outlet("liquor_shop", ["beer", "cigarettes"])
	missions = friday.missions
	if is_instance_valid(existing_landscape):
		regions = existing_landscape
		regions.reparent(self, false)
	else:
		regions = Regions.new()
		regions.configure(friday.population)
		add_child(regions)
	var outside: Vector3 = game.player.position if friday.room.is_empty() else friday.rooms.door(friday.room)
	regions.follow(outside, true)
	roadside = Roadside.new()
	add_child(roadside)
	roadside.setup(self)
	home_resident = HomeResident.new(game, friday.population)
	venues = VenuePlay.new(game, self)
	employer_jobs = EmployerJobs.new(self)
	errands = RegionalErrands.new(self)
	trade = RegionalTrade.new(self)
	property = PropertyPlay.new(self)
	pursuit = CreditorPursuit.new(self)
	crew = CrewPlay.new(self)
	conflict = friday.conflict
	conflict.district = self
	if friday.room == "custody" and str(conflict.incidents.data.active).is_empty():
		friday.rooms.custody_released(true)
		friday.rooms.open("custody", true)
	lost = LostEffects.new(self)
	taxi = Taxi.new(self)
	if ResourceLoader.exists("res://core/regional_transport.gd"):
		transport = load("res://core/regional_transport.gd").new(self, game, lost)
	rotor = RotorPlay.new(self)
	malls = MallPlay.new(self)
	actions.set_shop(self)
	freight = FactoryFreight.new(self)
	mayor_street = MayorStreet.new(self)
	lavatory = Lavatory.new(self)
	serial = SerialPlay.new(self)


func _exit_tree() -> void:
	if serial != null:
		serial.dispose()
	if malls != null:
		malls.dispose()
	if errands != null:
		errands.dispose()
	if lost != null:
		lost.dispose()
	if trade != null:
		trade.dispose()
	if employer_jobs != null:
		employer_jobs.dispose()
	if home_resident != null:
		home_resident.restore()
	if taxi != null:
		taxi.dispose()
	if transport != null:
		transport.dispose()


func update(delta: float) -> void:
	mayor_street.update(delta)
	malls.update(delta)
	roadside.update(delta)
	if friday.street_people != null:
		friday.street_people.advance(delta, regions)
	actions.shop.update()
	errands.update(delta)
	rotor.update(delta)
	mayor.produce(int(friday.absolute_minute))
	freight.update(delta)
	mayor.advance(delta, DisplayServer.window_is_focused())
	leisure.advance(delta)
	if transport != null:
		transport.advance()
	taxi.update()
	crew.update(delta)
	venues.advance()
	serial.update(delta)
	game.council.update(delta)
	tick += delta
	if tick < 0.15:
		return
	var elapsed := tick
	tick = 0.0
	lavatory.update()
	pursuit.update(elapsed)
	home_resident.update(game, friday, regions)
	employer_jobs.update()
	trade.update()
	property.advance()
	lost.advance()
	if not friday.room.is_empty():
		_update_guest_visit()
		return
	regions.follow(game.player.position)
	_update_guest_visit()
	regions.set_hour(float(game.minutes) / 60.0)
	venues.update()
	_update_house()
	_run_task()
	_mark_expired_promises()


func in_transit() -> bool:
	return (transport != null and transport.riding()) or (taxi != null and taxi.riding()) or (freight != null and freight.riding())


func travel_goal(stop_id: String) -> String:
	var hop: String = game.council.travel_goal(stop_id)
	if not hop.is_empty():
		return hop
	return serial.travel_goal(stop_id) if serial != null else ""


func spot() -> String:
	if freight.riding():
		return freight.spot()
	if conflict.active():
		return "street_conflict"
	if taxi.riding():
		return "exit_taxi"
	if in_transit():
		return "exit_transit"
	if leisure.fishing:
		return "fishing"
	if not friday.room.is_empty() or game.driving:
		return ""
	var appointment: String = game.council.spot()
	if not appointment.is_empty():
		return appointment
	var episode := serial.spot(game.player.position)
	if not episode.is_empty():
		return episode
	var wc := lavatory.spot()
	if not wc.is_empty():
		return wc
	var shipment := freight.spot()
	if not shipment.is_empty():
		return shipment
	var shopping := malls.spot()
	if shopping != "":
		return shopping
	var helipad := rotor.spot()
	if not helipad.is_empty():
		return helipad
	var creditor := pursuit.nearby()
	if not creditor.is_empty():
		return creditor
	if lost.near_can():
		return "yard_cat_can"
	if taxi.at_pickup():
		return "board_taxi"
	var roadside_spot := roadside.spot()
	if not roadside_spot.is_empty():
		return roadside_spot
	var estate := property.spot()
	if not estate.is_empty():
		return estate
	var retail := trade.spot()
	if not retail.is_empty():
		return retail
	var at: Vector3 = game.player.position
	if crew.nearby(at):
		return "crew_job"
	var employer := employer_jobs.nearest()
	if not employer.is_empty():
		return employer
	var guest_action := _guest_action()
	if not guest_action.is_empty():
		return guest_action
	var work_spot := regions.lipki_garden_spot(&"WorkSpot")
	if at.distance_squared_to(work_spot) < 2.25 and Reach.clear(game.get_world_3d(), at, work_spot):
		return "lipki_water_beds"
	var errand := errands.spot(at)
	if not errand.is_empty():
		return errand
	var best := 2.4
	var selected := ""
	for id: String in PLACES:
		if id in ["kickpark", "ferris"]:
			continue
		var target := point(id)
		if not target.is_finite() or absf(target.y - at.y) > 2.0:
			continue
		var distance := at.distance_to(target)
		if distance < best and Reach.clear(game.get_world_3d(), at, target):
			selected = id
			best = distance
	if not selected.is_empty():
		return selected
	var venue := venues.nearest(at)
	if not venue.is_empty():
		return venue
	if transport != null:
		location = regions.nearest_stop(at, 3.0)
		if not location.is_empty():
			return "stop"
	location = regions.home_at(at, 1.9)
	if not location.is_empty() and Reach.clear(game.get_world_3d(), at, regions.home(location)):
		return "home_near"
	return friday.street_people.near() if friday.street_people != null else ""


func point(id: String) -> Vector3:
	var at := regions.site(id)
	if at.is_finite():
		return at
	var fallback: Vector3 = PLACES.get(id, ["", Vector3.INF])[1]
	if fallback.is_finite():
		fallback.y = regions.height_at(fallback.x, fallback.z)
	return fallback


func prompt(id: String) -> String:
	if id.begins_with("council/"):
		return game.council.prompt(id)
	if id.begins_with(SerialPlay.PREFIX):
		return serial.prompt(id)
	if id.begins_with(Lavatory.PREFIX):
		return "E · Кассир привокзального туалета"
	if id.begins_with(FactoryFreight.PREFIX):
		return freight.prompt(id)
	if id.begins_with(MallPlay.PREFIX):
		return malls.prompt(id)
	if id.begins_with(RotorPlay.PREFIX):
		return rotor.prompt(id)
	if id.begins_with("creditor_meeting:"):
		return "E · Поговорить о долге"
	if id.begins_with(RegionalErrands.PREFIX):
		return errands.prompt(id)
	if id.begins_with(Roadside.PREFIX):
		return roadside.prompt(id)
	if id.begins_with("retail/"):
		return trade.prompt(id)
	if id.begins_with(PropertyPlay.PREFIX):
		return property.prompt(id)
	if id.begins_with(EmployerJobs.PREFIX):
		return employer_jobs.prompt(id)
	if venues.records.has(id):
		return venues.prompt(id)
	if PLACES.has(id):
		return "E   ·   " + str(PLACES[id][0])
	match id:
		"street_conflict":
			return conflict.prompt()
		"crew_job":
			return "E   ·   Дело с Лёхой"
		"board_taxi":
			return "F / E   ·   Сесть в такси"
		"exit_taxi":
			return "F / E   ·   Выйти" if taxi.arrived() else "Такси   ·   В пути"
		"stop":
			return "F / E   ·   Рейсы"
		"yard_cat_can":
			return "E · Взять банку   Esc · Отойти" if lost.inspecting_yard else "E · Рассмотреть банку на парапете"
		"exit_transit":
			var hint := lost.bus_hint()
			if not hint.is_empty():
				return hint if transport.displayed_phase == "arrived" else hint.replace("Выйти на остановке", "Доехать")
			return "F / E   ·   Выйти на остановке" if transport.displayed_phase == "arrived" else "F / E   ·   Доехать до остановки"
		"home_near":
			return "E   ·   Постучать"
		"fishing":
			return leisure.fishing_prompt()
		"guest_bed":
			return "E   ·   Поспать до 08:00"
		"guest_meal":
			return "E   ·   Поужинать за столом"
		"lipki_water_beds":
			return "E   ·   Грядки"
	return ""


func _venue_route(target: Vector3, label: String) -> Dictionary:
	# From the council building the straight line to the waterfront runs
	# through the loading door and cash registers of the shopping centre.
	# Use the east service lane, then the gap just south of the facade.
	var here: Vector3 = game.player.global_position
	var entrance := point("mall_bereg")
	if not game.driving and entrance.is_finite() and here.distance_squared_to(entrance) < 95. * 95.:
		var destination := target - entrance
		var local := here - entrance
		if destination.z > 0. and destination.z < 28. and absf(destination.x) < 16.:
			if local.z < -29. and local.x > 1. and local.x < 18.4:
				return {"name": "В обход галереи", "at": entrance + Vector3(19.35, 0., -34.)}
			if local.z < -1.8 and local.x > 17.35 and local.x < 25.:
				return {"name": "Вдоль галереи", "at": entrance + Vector3(19.35, 0., -.20)}
	return {"name": label, "at": target}


func marker() -> Dictionary:
	var refusal: Dictionary = state.get("refusal_pin",{})
	if not refusal.is_empty():
		var target := refusal_point(str(refusal.town),str(refusal.site))
		if target.is_finite():
			return _venue_route(target, str(refusal.title))
	var shopping := malls.marker() if malls != null else {}
	if not shopping.is_empty():
		return shopping
	var aircraft := rotor.marker()
	if not aircraft.is_empty():
		return aircraft
	var shipment := freight.marker()
	if not shipment.is_empty():
		return shipment
	if str(errands.rules.data.tracked).begins_with(RegionalErrands.NOTICE_PREFIX):
		var notice := errands.marker()
		if not notice.is_empty():
			return notice
	var selected: String = state.get("map_venue", "")
	if venues.records.has(selected):
		var entrance := venues.address(selected)
		if entrance.is_finite():
			return _venue_route(entrance, str(venues.records[selected].name))
	var retail := trade.marker()
	if not retail.is_empty():
		return retail
	var estate := property.marker()
	if not estate.is_empty():
		return estate
	var employer := employer_jobs.marker()
	if not employer.is_empty():
		return employer
	var task: Dictionary = state.task
	if not task.is_empty():
		var crossing := point("brod_shop_crossing")
		if task.kind == "favor":
			var at: Vector3 = game.player.position
			var door := point("brod_mall_exit")
			var east := point("brod_shop_crossing_east")
			# Switch before guided walking eases to a stop at a waypoint.
			if at.x > door.x + 1.48:
				return {"name": "Выход от ТЦ", "at": door}
			if at.x > east.x + 1.0 and absf(at.z - east.z) > 1.28:
				return {"name": "Пешеходный переход", "at": east}
			if at.x > crossing.x + 1.48:
				return {"name": "Переход к лавке «Хлеб»", "at": crossing}
		return {"name": str(task.label), "at": point(str(task.end))}
	var booked := taxi.marker()
	if not booked.is_empty():
		return booked
	var crew_stop := crew.marker()
	if not crew_stop.is_empty():
		return crew_stop
	var errand := errands.marker()
	if not errand.is_empty():
		return errand
	var pin := str(state.get("brod_destination", ""))
	if BROD_MAP.has(pin):
		var at := _address_point(pin)
		if at.is_finite():
			return {"name": str(BROD_MAP[pin][0]), "at": at}
	var night_pin := str(state.get("night_destination", ""))
	if night_pin in venues.night_ids:
		return {"name": str(venues.records[night_pin].name), "at": venues.address(night_pin)}
	var destination: Dictionary = state.get("person_destination", {})
	if not destination.is_empty():
		var address := regions.home(str(destination.home))
		if address.is_finite():
			return {"name": str(destination.name), "at": address}
	var meeting: Dictionary = game.council.marker()
	if not meeting.is_empty():
		return meeting
	var episode := serial.marker()
	if not episode.is_empty():
		return episode
	var chapter: Dictionary = friday.week.state
	if not chapter.met.has_all(["sanya", "driver_kostya"]):
		return {"name": "Познакомься с Костей и Саньком", "at": point("taxi_stand")}
	if not chapter.met.has_all(["rita", "lekha"]):
		return {"name": "Компания у лестницы ТЦ", "at": point("food_court")}
	if chapter.items.magnet.holder == "fairground":
		return {"name": "Старый павильон", "at": point("fairground")}
	if not chapter.promised_shares.has("favor") or chapter.items.bag.holder != "hero":
		return {"name": "Вернись к компании", "at": point("food_court")}
	if chapter.vehicle.is_empty():
		return {"name": "Ключи у Кости", "at": point("taxi_stand")}
	return {}


func objective() -> String:
	var task: Dictionary = state.task
	if task.is_empty():
		var meeting: String = game.council.objective()
		if not meeting.is_empty():
			return meeting
	var episode := serial.objective()
	if not episode.is_empty() and (task.is_empty() or task.kind == "favor" and serial.rules.data.phase == "deliver"):
		return episode
	if not task.is_empty():
		return str(task.label)
	var week: Dictionary = friday.week.state
	if not week.met.has_all(["sanya", "driver_kostya"]):
		return "Поговори с Костей и Саньком"
	if not week.met.has_all(["rita", "lekha"]):
		return "Найди Риту и Лёху в ТЦ"
	if week.items.magnet.holder == "fairground":
		return "Забери магнит из старого павильона"
	if not week.favor_done:
		return "Возьми работу у Лёхи"
	if not week.promised_shares.has("favor"):
		return "Вернись за расчётом к компании"
	if week.items.bag.holder != "hero":
		return "Договорись с Лёхой о сумке"
	if week.vehicle.is_empty():
		return "Попроси Костю дать машину"
	if int(week.earnings) < 1400:
		return "Доставь одежду и продукты в приёмку"
	return "Выбери следующее дело"


func track_creditor_home(person: String) -> void:
	var resident: Dictionary = friday.population.people.get(person, {})
	if resident.is_empty() or not regions.home(str(resident.home_id)).is_finite():
		return
	game.switch_pin()
	state.person_destination = {"home": resident.home_id, "name": resident.name}
	game._close()
	game._save()


func interact(id: String) -> bool:
	if id.begins_with("council/"):
		return game.council.interact(id)
	if id.begins_with(SerialPlay.PREFIX):
		return serial.interact(id)
	if id.begins_with(Lavatory.PREFIX):
		return lavatory.panel(id)
	if id.begins_with(FactoryFreight.PREFIX):
		return freight.interact(id)
	if id.begins_with(MallPlay.PREFIX):
		return malls.interact(id)
	if id == "precinct" and malls.report():
		return true
	if id.begins_with(RotorPlay.PREFIX):
		return rotor.interact(id)
	if id.begins_with("creditor_meeting:") and pursuit.nearby() == id:
		pursuit.talk(id.trim_prefix("creditor_meeting:"))
		return true
	if id.begins_with(RegionalErrands.PREFIX):
		return errands.interact(id)
	if id.begins_with(Roadside.PREFIX):
		return roadside.panel(id)
	if id.begins_with("retail/"):
		return trade.panel(id)
	if id.begins_with(PropertyPlay.PREFIX):
		return property.interact(id)
	if id.begins_with(EmployerJobs.PREFIX):
		return employer_jobs.interact(id)
	if venues.records.has(id):
		return venues.panel(id)
	if id in ["taxi_stand", "food_court", "fairground", "store", "clothing", "groceries", "pawnshop", "precinct"]:
		return actions.panel(id)
	match id:
		"street_conflict":
			conflict.answer()
		"crew_job":
			crew.panel()
		"board_taxi":
			taxi.board()
		"exit_taxi":
			taxi.leave()
		"stop":
			transport.panel(location)
		"yard_cat_can":
			lost.view_can()
		"exit_transit":
			transport.passenger_action()
		"fishing":
			leisure.reel()
		"casino":
			leisure.casino()
		"river_camp":
			leisure.camp()
		"brod_pasture":
			_local("shepherd", "Егор с пастбища", "Гоню коров к воде. Одна всё время остаётся за кустами.", "brod_pasture", "brod_market")
		"brod_market":
			_local("market_trader", "Нина с рынка", "Жду накладную. Без неё ящики в павильон не пущу.", "brod_market", "brod_pasture")
		"home_near":
			_knock(location)
		"guest_bed":
			_guest_sleep()
		"guest_meal":
			_guest_eat()
		"brewery_west", "brewery_east", "brewery_brod", "brewery_plyos", "brewery_yar":
			_brewery(id)
		"kunis_hall":
			_mayor()
		"liquor_shop":
			_liquor()
		"island_office":
			if not mission_panel(id):
				_advocate()
		"greenhouse", "hotel", "garage", "record_store", "club_bereg":
			return mission_panel(id)
		"lipki_garden":
			_lipki_garden()
		"lipki_water_beds":
			_lipki_work()
		_:
			return false
	return true


func mission_panel(id: String) -> bool:
	var info := missions.panel(id)
	if info.is_empty():
		return false
	if id == "family":
		game.sound.speak("family_terms")
	elif id == "apartment" and int(missions.state.get("mother_paid",0)) > 0 and not missions.state.get("family_refunded", false):
		game.sound.speak("family_bill")
	var rows: Array = []
	for entry: Array in info.options:
		rows.append([entry[0], _mission_action.bind(id, entry[1])])
	rows.append(["Отойти", game._close])
	game._open("regional_mission", str(info.title), "Разговор", str(info.line), rows)
	return true


func _mission_action(id: String, verb: String) -> void:
	if verb == "ask_family":
		mission_panel("family")
		return
	if missions.act(id, verb):
		friday.phone.advance(int(friday.absolute_minute))
		if verb == "repair_washer":
			game.sound.speak("family_washer")
		elif verb == "refund_mother":
			game.sound.speak("family_paid")
		game.hud.message(missions.last_line)
		game._save()
		game._close()
	elif not missions.last_line.is_empty():
		game.hud.message(missions.last_line)


func _lipki_garden() -> void:
	var people: Population = friday.population
	var resident: String = people.venue_staff("lipki", "lipki_garden")[0]
	var farmer: String = people.people[resident].name
	var clock := posmod(int(friday.absolute_minute), 1440)
	var rows := [["Отойти от калитки", game._close]]
	var line := "Калитка открыта. В глубине двора за поленницей есть выход к лесной тропе."
	var work: Dictionary = state.get_or_add("lipki_work", {})
	if (clock >= 390 and clock < 650) or (clock >= 960 and clock < 1200):
		line = "«Грядки пересохли. Пройди вдоль забора до лейки. Полей — дам девяносто»."
		if int(work.get("done", 0)) == int(shared.day):
			line = "«Спасибо за сегодня. Завтра заглядывай: земля тут сохнет быстро»."
		else:
			rows.push_front(["Согласиться помочь", _lipki_accept.bind(resident)])
	game._open("lipki_garden", "ЛИПКИ", farmer, line, rows)


func _lipki_accept(resident: String) -> void:
	var work: Dictionary = state.get_or_add("lipki_work", {})
	work.requested = int(shared.day)
	work.host = resident
	game._close()
	game._save()


func _lipki_work() -> void:
	var work: Dictionary = state.get_or_add("lipki_work", {})
	if int(work.get("requested", 0)) != int(shared.day) or int(work.get("done", 0)) == int(shared.day):
		game.hud.message("Лейка у грядок. Спроси хозяина у калитки, нужна ли помощь.")
		return
	if not friday.campaign.ledger.transfer("jobs", "hero", 90, "lipki_garden_%d" % int(shared.day)):
		return
	work.done = int(shared.day)
	friday.absolute_minute += 18.0
	friday.population.observe("watered_garden", "lipki_garden", int(friday.absolute_minute), [str(work.host)])
	friday.advance(0.0)
	game.hud.message("Грядки политы. Хозяин отдал 90 ₽.")
	game._save()


func start_taxi() -> void:
	if not state.task.is_empty():
		return
	state.task = {"kind": "taxi", "end": "brod_market", "label": "Довези пассажира до рынка",
		"serial": int(friday.absolute_minute)}
	park_work_car()
	game.hud.message("Пассажир у машины. Сядь за руль и езжай к рынку.")
	game._save()


func park_work_car() -> void:
	var bay := Vector3(10.15, 0.02, 66.2)
	bay.y += regions.height_at(bay.x, bay.z)
	var work_car = game.motor_pool.vehicles.sedan
	work_car.position = bay
	work_car.rotation.y = PI
	work_car.reset_motion()


func can_use_car() -> bool:
	return not friday.week.state.vehicle.is_empty() or state.task.get("kind") == "taxi"


func start_favor() -> void:
	if not state.task.is_empty():
		return
	state.task = {"kind": "favor", "end": "store", "label": "Отнеси коробку к лавке",
		"serial": int(friday.absolute_minute)}
	game.player.visual.call("hold", "parcel")
	game.hud.message("Лёха передал коробку. Перейди улицу к вывеске «Хлеб».")
	game._save()


func _run_task() -> void:
	var task: Dictionary = state.task
	if task.is_empty():
		return
	var at: Vector3 = game.player.position
	var end := point(str(task.end))
	var distance: float = game._flat_distance(at, end)
	if distance > 3.4:
		return
	var kind := str(task.kind)
	if kind == "favor" and not Reach.clear(game.get_world_3d(), at, end):
		return
	if kind == "taxi" and not game.driving:
		return
	state.task = {}
	if kind == "taxi":
		if actions.taxi_finished("taxi-%s" % task.serial):
			game.hud.message("Пассажир вышел. Получено 700 ₽.")
	elif kind == "favor":
		if actions.favor_finished("favor-%s" % task.serial):
			game.player.visual.call("hold", "")
			game.hud.message("Коробку приняли. Вернись к компании за своей долей.")
	else:
		var id := str(task.person)
		var promise: Dictionary = state.promises.get(id, {})
		if not promise.is_empty() and promise.status == "open":
			promise.status = "done"
			friday.campaign.ledger.transfer("jobs", "hero", 180, "neighbor_help")
			friday.population.observe("promised_help_delivered", str(task.end), int(friday.absolute_minute), [id])
			game.hud.message("Груз приняли. За помощь заплатили 180 ₽.")
	game._save()


func _local(id: String, name: String, line: String, origin: String, destination: String) -> void:
	var known: Dictionary = state.promises.get(id, {})
	var rows := [["Закончить разговор", game._close]]
	if known.is_empty():
		rows.insert(0, ["Предложить помочь за 180 ₽", _promise.bind(id, origin, destination)])
	elif known.status == "done":
		line = "Ты обещанное принёс. Теперь у меня всё на месте."
	elif known.status == "broken":
		line = "Ждал до закрытия. Больше сам с делами разберусь."
	game._open("local", "СОЛНЕЧНЫЙ БРОД", name,
		friday.hygiene.social_line(line, "Говори коротко. Проветрись сначала."), rows)


func _promise(id: String, origin: String, destination: String) -> void:
	if not state.task.is_empty():
		game.hud.message("Сначала закончи прежнее дело.")
		return
	state.promises[id] = {"status": "open", "origin": origin, "end": destination,
		"due": int(friday.absolute_minute) + 80}
	state.task = {"kind": "promise", "end": destination, "label": "Доставь обещанное", "person": id}
	game._close()
	game._save()


func _mark_expired_promises() -> void:
	for id: String in state.promises:
		var promise: Dictionary = state.promises[id]
		if promise.status != "open" or int(friday.absolute_minute) <= int(promise.due):
			continue
		promise.status = "broken"
		friday.campaign.record_distrust(id, "Дал слово и не принёс обещанное.", "witness")
		var rep := Reputation.new(shared)
		rep.record("brod", "market", id, "broken_promise", "promise-" + id)
		if state.task.get("person", "") == id:
			state.task = {}
		game.hud.message("Тебя ждали до закрытия.")
		game._save()


func _knock(home_id: String, requested := "") -> void:
	var house: Dictionary = friday.population.homes.get(home_id, {})
	var occupants: Array = house.get("residents", house.get("people", []))
	var person: Dictionary = {}
	var minute := int(friday.absolute_minute)
	var present := []
	var priority := -1
	var street = friday.street_people
	for id: String in occupants:
		if not street.at_door(id, home_id):
			continue
		present.append(id)
		var importance: int = 10 if id == requested else street.conversations.priority(id)
		if importance > priority:
			person = friday.population.current_profile(id)
			priority = importance
	var title := str(house.get("address", "%s, %d" % [str(house.get("street", "Лесная")), int(house.get("number", 1))]))
	if person.is_empty():
		game._open("knock", "ПОДЪЕЗД", title, "За дверью тихо. Хозяев сейчас нет.", [["Отойти", game._close]])
		return
	var greeting := "Из-за двери слышно: «Кто там?»"
	var claim := _home_debt(str(person.id), home_id, minute)
	if not claim.is_empty():
		greeting = claim
		if str(person.id) == "rita":
			game.sound.speak("rita_due_home")
	if str(person.id) == "sanya":
		game.sound.speak("guest_sanya_hello")
		greeting = "А, это ты. Слышно меня? Звонок опять заело."
	var rows := [["Спросить о планах", _home_conversation.bind(person)], ["Отойти", game._close]]
	var scene := Homes.find(regions, home_id)
	if is_instance_valid(scene):
		scene.call("knock")
		scene.call("set_world_minute", minute, true, true)
		rows.insert(1, ["Попроситься на ночлег", _guest_request.bind(person, home_id, scene)])
		if not state.visited.has("helped-" + str(person.id)):
			rows.insert(1, ["Помочь с покупками  ·  90 ₽", _guest_groceries.bind(person, home_id)])
	if present.size() > 1:
		rows.insert(1, ["Позвать другого жильца", street.household.bind(home_id, present)])
	for action in street.conversations.commitment(str(person.id), home_id):
		rows.push_front(action)
	lost.add_house_row(rows, home_id)
	game._open("knock", title, str(person.name), greeting, rows)


func _home_debt(creditor: String, home_id: String, minute: int) -> String:
	for debt: Dictionary in friday.phone.registry():
		if debt.creditor != creditor or not debt.overdue:
			continue
		friday.phone.remember_where(creditor, home_id, creditor)
		if state.get("person_destination", {}).get("home") == home_id:
			state.erase("person_destination")
		game._save()
		return "Артём? Вот и ты. Мы договаривались на %s. Ты всё ещё должен %d ₽." % [
			friday._deadline(int(debt.due)), int(debt.amount),
		]
	return ""


func _home_conversation(person: Dictionary) -> void:
	var street = friday.street_people
	if not street.at_door(str(person.id), str(person.home_id)):
		_knock(str(person.home_id))
		return
	street.conversations.open(str(person.id), str(person.home_id), {}, true)


func _update_house() -> void:
	var now := int(friday.absolute_minute)
	if _house_light_minute == now:
		return
	_house_light_minute = now
	# The group contains only instantiated authored houses in streamed cells.
	for house in get_tree().get_nodes_in_group(Homes.GROUP):
		if not regions.is_ancestor_of(house):
			continue
		var occupants: Array = friday.population.homes.get(str(house.home_id), {}).get("residents", [])
		var occupied := false
		for person: String in occupants:
			if friday.population.at(now, person).get("activity") == "home":
				occupied = true
				break
		house.call("set_world_minute", now, occupied, true)


func _guest_groceries(person: Dictionary, home_id: String) -> void:
	var id := str(person.id)
	if state.visited.has("helped-" + id):
		return
	if not friday.campaign.ledger.transfer("hero", id, 90, "family_groceries"):
		game.hud.message("На покупки нужно 90 ₽.")
	else:
		var relations: Dictionary = shared.get_or_add("relations", {})
		var relation: Dictionary = relations.get_or_add(id, {"trust": 0, "resentment": 0, "fear": 0, "obligation": 0})
		relation.trust += 13
		state.visited["helped-" + id] = true
		friday.population.observe("groceries_help", home_id, int(friday.absolute_minute), [id])
		game.hud.message("%s запомнил помощь с покупками." % str(person.name))
	game._save()
	_knock(home_id)


func _guest_request(person: Dictionary, home_id: String, house: Node3D) -> void:
	var id := str(person.id)
	var now := int(friday.absolute_minute)
	var hour := posmod(now, 1440)
	var relations: Dictionary = shared.get("relations", {})
	var local_trust := int(relations.get(id, {}).get("trust", 0))
	var shared_experience := int(friday.week.state.trust.get(id, 0))
	var distrusted: bool = shared.get("personal_distrust", {}).has(id) or friday.campaign.progress.distrust.has(id)
	var trusted_here := local_trust + shared_experience >= 12 and not distrusted
	var after_shift := hour >= 18 * 60 or hour < 5 * 60
	var present: bool = friday.population.at(now, id).get("activity") == "home"
	var until := now - hour + 480 + (1440 if hour >= 480 else 0)
	var visit: Dictionary = state.get("guest_visit", {})
	var same: bool = not visit.is_empty() and visit.get("address", "") == home_id and visit.get("until", -1) == until
	var last: Dictionary = state.get("guest_nights", {})
	if same:
		game.hud.message("Уже договорились. Заходи, до восьми утра.")
	elif int(last.get(home_id, -1)) == until:
		if id == "sanya":
			game.sound.speak("guest_sanya_no")
			game.hud.message("Санёк: «Не сегодня, брат. Давай как-нибудь в другой раз». На эту ночь уже попрощались.")
		else:
			game.hud.message("На сегодня попрощались. Загляни в другой вечер.")
	elif trusted_here and present and after_shift and is_instance_valid(house):
		_end_guest_visit()
		last = state.get_or_add("guest_nights", {})
		for old_home in last.keys():
			if int(last[old_home]) <= now:
				last.erase(old_home)
		last[home_id] = until
		state.guest_visit = {"address": home_id, "host": id, "until": until,
			"entered": false, "meal": false, "slept": false}
		guest_house = house
		if _closing_guest_house == house:
			_closing_guest_house = null
		house.call("set_door_open", true)
		if id == "sanya":
			game.sound.speak("guest_sanya_yes")
			game.hud.message("Санёк: «Разувайся. Тапки под батареей, самые тёплые твои». Ночлег до 08:00.")
		else:
			game.hud.message("%s: «Ужин на столе, ложись на диван. До восьми»." % str(person.name))
	else:
		if id == "sanya":
			game.sound.speak("guest_sanya_no")
			game.hud.message("Санёк: «Не сегодня, брат. Давай как-нибудь в другой раз».")
		else:
			game.hud.message("%s: «Сегодня не выйдет. Давай в другой раз»." % str(person.name))
	game._close()
	game._save()


func _end_guest_visit() -> void:
	state.erase("guest_visit")
	if is_instance_valid(guest_house) and not guest_house.call("set_door_open", false):
		_closing_guest_house = guest_house
	guest_house = null


func _update_guest_visit() -> void:
	if is_instance_valid(_closing_guest_house) and _closing_guest_house.call("set_door_open", false):
		_closing_guest_house = null
	var visit: Dictionary = state.get("guest_visit", {})
	if visit.is_empty():
		return
	var address: String = visit.address
	var now := int(friday.absolute_minute)
	var player_at: Vector3 = game.player.global_position
	var approach := regions.home(address)
	if now >= int(visit.until) or not friday.room.is_empty() or game.driving or in_transit() or player_at.distance_to(approach) > 13.0:
		_end_guest_visit()
		game._save()
		return
	if not is_instance_valid(guest_house):
		guest_house = Homes.find(regions, address)
		if is_instance_valid(guest_house):
			guest_house.call("set_door_open", true)
	if not is_instance_valid(guest_house):
		return
	var local := guest_house.to_local(player_at)
	var inside := absf(local.x) < 3.07 and local.z > -3.54 and local.z < 3.46
	if inside:
		visit.entered = true
	elif bool(visit.entered) and (local.z > 3.96 or absf(local.x) > 3.40 or local.z < -3.82):
		_end_guest_visit()
		game._save()


func _guest_action() -> String:
	if not is_instance_valid(guest_house):
		return ""
	var visit: Dictionary = state.get("guest_visit", {})
	if visit.is_empty() or int(friday.absolute_minute) >= int(visit.until) or not friday.room.is_empty() or game.driving or in_transit():
		return ""
	var player_at: Vector3 = game.player.global_position
	var local := guest_house.to_local(player_at)
	if absf(local.x) >= 3.07 or local.z < -3.54 or local.z > 3.46 or absf(local.y) > 2.0:
		return ""
	var table: Vector3 = guest_house.call("activity_anchor", &"eat")
	var bed: Vector3 = guest_house.call("activity_anchor", &"sleep")
	var table_dist := player_at.distance_to(table)
	var bed_dist := player_at.distance_to(bed)
	var meal_available: bool = not visit.meal and int(state.get("guest_meal_until", -1)) != int(visit.until)
	if meal_available and table_dist < 1.35 and (table_dist < bed_dist or bool(visit.slept)):
		return "guest_meal"
	if not visit.slept and bed_dist < 1.45:
		return "guest_bed"
	return ""


func _guest_eat() -> void:
	if _guest_action() != "guest_meal":
		return
	if friday.week.satiety() >= 1.0:
		game.hud.message("Ты сыт. Хозяин оставил твою тарелку на столе.")
		return
	if not friday.week.eat("meal"):
		return
	var visit: Dictionary = state.guest_visit
	visit.meal = true
	state.guest_meal_until = int(visit.until)
	var line := "Поужинал у знакомого."
	if str(visit.host) == "sanya":
		game.sound.speak("guest_sanya_meal")
		line = "Санёк: «Бери ложку. Картошка вчерашняя, зато лук сегодняшний»."
	game.hud.message("%s Сытость %d%%." % [line, roundi(friday.week.satiety() * 100)])
	game._save()


func _guest_sleep() -> void:
	if _guest_action() != "guest_bed":
		return
	var visit: Dictionary = state.guest_visit
	visit.slept = true
	var morning := int(visit.until)
	_end_guest_visit()
	friday.absolute_minute = float(morning)
	friday.advance(0.0)
	game.hud.message("08:00. Проснулся на диване. Хозяин собирается по делам.")
	game._close()
	game._save()


func _brewery(id: String) -> void:
	preload("res://core/kunis_succession.gd").brewery(self, id)


func _mayor() -> void:
	preload("res://core/kunis_succession.gd").panel(self)


func _mayor_action(choice: String) -> void:
	preload("res://core/kunis_succession.gd").action(self, choice)


func _liquor() -> void:
	game._open("liquor", "КУНИС", "Алкомаркет",
		"На полках только «Пузырчатый конь». У кассы коробки со второй пивоварни.",
		[["Бутылка по кассе", _bottle], ["Уйти", game._close]])


func _bottle() -> void:
	if mayor.buy_regulated("liquor_shop", "beer"):
		friday.hygiene.apply("drink")
		game.hud.message("Бутылку пробили на кассе.")
	else:
		game.hud.message("Кассир не принял оплату.")
	game._close()
	game._save()


func _advocate() -> void:
	game._open("lawyer", "ОСТРОВ АДВОКАТУРЫ", "Договоры",
		"Я могу принять личные банковские договоры героя. У матери, у соседей и в «БыстроГроше» свои бумаги.",
		[["Показать документы", _discharge], ["Уйти", game._close]])


func _discharge() -> void:
	var ids: Array[String] = friday.campaign.ledger.discharge_personal_bank(int(friday.absolute_minute))
	game.hud.message("Договоров списано: %d." % ids.size() if not ids.is_empty() else "Подходящих договоров нет.")
	game._close()
	game._save()


func refusal_point(town: String, site: String) -> Vector3:
	if site == "paper_stand":
		return serial.nav.waypoint("town.%s.stop" % town)
	if site == "toilet":
		return point("wc_"+town)
	if site == "mayor_office":
		return point("kunis_hall")
	if site == "old_brewery" or site == "pier_brewery":
		return point("brewery_west" if site == "old_brewery" else "brewery_east")
	if site.begins_with("mall_") or venues.records.has(site) or town == "brod":
		return _address_point(site)
	if site == "club" and town == "bereg":
		return point("club_bereg")
	return Vector3.INF

func track_refusal(town: String, site: String, title: String) -> void:
	if refusal_point(town,site).is_finite():
		state.refusal_pin={"town":town,"site":site,"title":title}
	game._save()
	game._close()

func clear_refusal() -> void:
	state.erase("refusal_pin")
	game._save()
	map()

func _address_point(address: String) -> Vector3:
	match address:
		"brod_dispatch":
			return friday.rooms.door("office")
		"home", "office", "club", "hospital":
			return friday.rooms.door(address)
		"do_poluchki":
			return game.DOOR + Vector3(0, 0, 1.8)
	var home := regions.home(address)
	if home.is_finite():
		return home
	var venue := venues.address(address)
	if venue.is_finite():
		return venue
	var station := regions.stop(address)
	return station if station.is_finite() else point(address)


func brod_map(wider := false) -> void:
	var streets := preload("res://sim/blocks.gd").BROD
	if wider:
		streets = Rect2(-275, -1050, 1760, 2780)
	var markers := []
	for id: String in BROD_MAP:
		var address := _address_point(id)
		var at := Vector2(address.x, address.z)
		if streets.has_point(at):
			markers.append({"id": id, "label": BROD_MAP[id][0], "weight": BROD_MAP[id][1], "at": at})
	var body := "Нажми на адрес, чтобы отметить его на экране."
	var rows := [["Кварталы" if wider else "Въезды и переправы", brod_map.bind(not wider)]]
	if state.has("brod_destination"):
		rows.append(["Снять отметку", _clear_brod_destination.bind(wider)])
	rows.append(["В телефон", game._phone])
	var chosen := str(state.get("brod_destination", ""))
	var player_at: Vector3 = game.player.position if friday.room.is_empty() else friday.rooms.door(friday.room)
	game._open("brod_map", "ЧЁРТОФОН", "Въезды и переправы" if wider else "Улицы Солнечного Брода", body, rows)
	game.hud.add_panel_content(BrodMap.new(streets, regions.brod_streets(streets), markers,
		Vector2(player_at.x, player_at.z), chosen, _track_brod_destination))


func _track_brod_destination(id: String) -> void:
	if BROD_MAP.has(id):
		state.erase("night_destination")
		state.erase("map_venue")
		game.switch_pin()
		state.brod_destination = id
		game._close()
		game._save()


func _clear_brod_destination(wider: bool) -> void:
	state.erase("brod_destination")
	game._save()
	brod_map(wider)


func kunis_directory(page := 0) -> void:
	var rows: Array = []
	for id: String in venues.night_ids.slice(page * 5, (page + 1) * 5):
		var info: Dictionary = venues.schedule.description(id, int(friday.absolute_minute))
		rows.append(["%s · %s" % [info.name, info.hours], _track_night.bind(id)])
	if (page + 1) * 5 < venues.night_ids.size():
		rows.append(["Следующие адреса", kunis_directory.bind(page + 1)])
	if page > 0:
		rows.append(["Предыдущие адреса", kunis_directory.bind(page - 1)])
	rows.append(["На карту", map])
	game._open("kunis_nights", "КУНИС", "Вечерний квартал", "Выбери заведение, чтобы отметить его вход. Район к востоку от автостанции.", rows)


func _track_night(id: String) -> void:
	state.erase("brod_destination")
	state.erase("map_venue")
	game.switch_pin()
	state.night_destination = id
	game._close()
	game._save()


func map(creditors := false, roads := false) -> void:
	var reputation := friday.campaign.reputation as Reputation
	var marks := {} if creditors else reputation.atlas_marks()
	var labels := []
	var debts := []
	if creditors:
		for entry: Dictionary in friday.phone.registry():
			if int(entry.amount) <= 0:
				continue
			var at := _address_point(str(entry.meeting))
			if not at.is_finite():
				var resident: Dictionary = friday.population.people.get(entry.creditor, {})
				at = regions.home(str(resident.get("home_id", "")))
			var summary := "%s · %d ₽ · %s" % [str(entry.name), int(entry.amount), friday._deadline(int(entry.due))]
			if at.is_finite():
				debts.append({"uv": Atlas.normalized(Vector2(at.x, at.z))})
				labels.append("%d  %s" % [debts.size(), summary])
			else:
				labels.append(summary + " · без записанного адреса")
	var caption := String("\n").join(labels) if creditors else MapView.LEGEND
	if creditors and caption.is_empty():
		caption = "Сейчас открытых долгов нет."
	var choices := [["В телефон", game._phone], ["Скрыть дороги" if roads else "Показать проезды и переправы", map.bind(creditors, not roads)]]
	if not creditors:
		choices.append(["Куда сходить · заведения", recreation_map])
		choices.append(["ТРЦ «Пузырчатый конь»", malls.directory])
		choices.append(["Дела жителей на карте", errands_map])
		if state.has("refusal_pin"):
			choices.append(["Снять метку отказа",clear_refusal])
		if state.has("map_venue"):
			choices.append(["Снять метку заведения", _clear_venue])
	game._open("atlas", "ЧЁРТОФОН", "Кому должен" if creditors else reputation.atlas_title(), caption, choices)
	var at: Vector3 = game.player.position if friday.room.is_empty() else friday.rooms.door(friday.room)
	game.hud.add_panel_content(MapView.new(regions.map_data(), marks, debts, game._reputation_places, Atlas.normalized(Vector2(at.x, at.z)), roads))

func recreation_map() -> void:
	var at: Vector3 = game.player.position if friday.room.is_empty() else friday.rooms.door(friday.room)
	var local := regions.settlement_at(at)
	var choices := [["Рядом со мной", recreation_list.bind(local)], ["К карте региона", map]]
	game._open("recreation_map", "ЧЁРТОФОН  ·  ДОСУГ", "Куда сходить", "Выбери город или село на карте, чтобы увидеть занятия, часы работы и цену входа.", choices)
	game.hud.add_panel_content(MapView.new(regions.map_data(), {}, [], recreation_list, Atlas.normalized(Vector2(at.x, at.z)), true))


func recreation_list(town: String, page := 0) -> void:
	var entries := []
	for id: String in venues.records:
		var place: Dictionary = venues.records[id]
		if str(place.settlement_id) == town:
			entries.append(id)
	var rows := []
	for id: String in entries.slice(page * 6, page * 6 + 6):
		var info: Dictionary = venues.schedule.description(id, int(friday.absolute_minute))
		rows.append(["%s · %s" % [info.name, info.hours], recreation_card.bind(id, page)])
	if page * 6 + 6 < entries.size():
		rows.append(["Дальше", recreation_list.bind(town, page + 1)])
	if page > 0:
		rows.append(["Назад", recreation_list.bind(town, page - 1)])
	rows.append(["Выбрать поселение", recreation_map])
	var name := str(friday.population.records.get(town, {}).get("name", "Окрестности"))
	game._open("recreation_list", "ДОСУГ", name, "Заведения и площадки", rows)


func recreation_card(id: String, page: int) -> void:
	var place: Dictionary = venues.records[id]
	var minute := int(friday.absolute_minute)
	var info: Dictionary = venues.schedule.description(id, minute)
	var entrance := venues.address(id)
	var body := "%s\n%s · %s\nВход %d ₽" % [str(place.player_activity), "Открыто" if venues.schedule.is_open(id, minute) else "Закрыто", info.hours, int(venues.schedule.quote(id, "entry", minute).price)]
	var rows := []
	if entrance.is_finite():
		rows.append(["Отметить вход", _pin_venue.bind(id)])
	rows.append(["К заведениям", recreation_list.bind(str(place.settlement_id), page)])
	game._open("recreation_card", "ДОСУГ", str(place.name), body, rows)


func _pin_venue(id: String) -> void:
	game.switch_pin()
	state.map_venue = id
	game._close()
	game._save()


func _clear_venue() -> void:
	state.erase("map_venue")
	game._save()
	map()


func errands_map() -> void:
	var rows := []
	var points := []
	for pin: Dictionary in errands.pins():
		if pin.status == "resolved" or str(pin.id).begins_with(RegionalErrands.NOTICE_PREFIX):
			continue
		var at: Vector3 = pin.at
		points.append({"uv": Atlas.normalized(Vector2(at.x, at.z))})
		var town := str(friday.population.records.get(pin.town, {}).get("name", pin.town))
		rows.append(["%d. %s · %s" % [points.size(), town, pin.title], _select_errand.bind(str(pin.id))])
	if rotor.pad_at.is_finite():
		points.append({"uv": Atlas.normalized(Vector2(rotor.pad_at.x, rotor.pad_at.z))})
		rows.append(["%d. Плёс · Вертолётная площадка «Маяк»" % points.size(), rotor.track])
	rows.append(["Доска объявлений", _notices_map.bind(0)])
	rows.append(["К карте региона", map])
	game._open("errand_atlas", "ЧЁРТОФОН", "Дела жителей", "Выбери дело. Метка покажет, где сейчас нужен герой.", rows)
	var here: Vector3 = game.player.position if friday.room.is_empty() else friday.rooms.door(friday.room)
	game.hud.add_panel_content(MapView.new(regions.map_data(), {}, points, Callable(), Atlas.normalized(Vector2(here.x, here.z)), true, Color("#ffca78")))


func _notices_map(page: int) -> void:
	var here: Vector3 = game.player.position if friday.room.is_empty() else friday.rooms.door(friday.room)
	var town := regions.settlement_at(here)
	var entries := errands.pins().filter(func(pin: Dictionary) -> bool:
		return str(pin.id).begins_with(RegionalErrands.NOTICE_PREFIX) and pin.status != "resolved")
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if (a.status == "offer") != (b.status == "offer"):
			return a.status != "offer"
		if (a.town == town) != (b.town == town):
			return a.town == town
		return a.id < b.id)
	const PAGE_SIZE := 6
	var page_end := mini(entries.size(), (page + 1) * PAGE_SIZE)
	var rows := []
	var points := []
	for pin: Dictionary in entries.slice(page * PAGE_SIZE, page_end):
		var at: Vector3 = pin.at
		var name := str(friday.population.records[pin.town].name)
		points.append({"uv": Atlas.normalized(Vector2(at.x, at.z))})
		rows.append(["%d. %s · %s" % [points.size(), name, pin.title], _notice_card.bind(str(pin.id), page)])
	if page > 0:
		rows.append(["Предыдущие объявления", _notices_map.bind(page - 1)])
	if page_end < entries.size():
		rows.append(["Следующие объявления", _notices_map.bind(page + 1)])
	rows.append(["К делам жителей", errands_map])
	var line := "Поручение подтверждает заказчик у указанного адреса." if not entries.is_empty() else "Сегодня новых поручений нет."
	game._open("notice_board", "ДЕЛА ЖИТЕЛЕЙ", "Доска объявлений", line, rows)
	game.hud.add_panel_content(MapView.new(regions.map_data(), {}, points, Callable(), Atlas.normalized(Vector2(here.x, here.z)), true, Color("#ffca78")))


func _notice_card(id: String, page: int) -> void:
	var info: Dictionary = errands.rules.view(id, int(friday.absolute_minute))
	if info.is_empty():
		_notices_map(page)
		return
	game._open("notice_card", "ДОСКА ОБЪЯВЛЕНИЙ", str(info.title), "%s\n\n%s" % [info.summary, info.line], [
		["Отметить адрес", _select_errand.bind(id)],
		["К объявлениям", _notices_map.bind(page)],
	])


func _select_errand(id: String) -> void:
	state.erase("map_venue")
	if errands.track(id):
		game.switch_pin()
		game._close()
