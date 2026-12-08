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
const CrewPlay := preload("res://core/crew_play.gd")
const ConflictPlay := preload("res://core/conflict_play.gd")
const RegionalMissions := preload("res://sim/regional_missions.gd")
const VenuePlay := preload("res://core/venue_play.gd")
const LostEffects := preload("res://core/lost_effects.gd")
const HomeResident := preload("res://core/home_resident.gd")
const Homes := preload("res://world/region_home_instances.gd")
const Taxi := preload("res://core/taxi_play.gd")

const PLACES := {
	"brod_pasture": ["Пастбище и пастух", Vector3(53.2, 0, 256.8)],
	"brod_market": ["Продавец на рынке", Vector3(25.25, 0, 63.7)],
	"taxi_stand": ["Стоянка такси", Vector3(14, 0, 34.7)],
	"food_court": ["Фудкорт ТЦ", Vector3(20.0, 0, 60.8)],
	"fairground": ["Ярмарочный павильон", Vector3(24.0, 0, 184.3)],
	"store": ["Продуктовая лавка", Vector3(-8.7, 0, 59.1)],
	"clothing": ["Сдать одежду", Vector3(-2.4, 0, 145.0)],
	"groceries": ["Сдать продукты", Vector3(-0.3, 0, 145.0)],
	"pawnshop": ["Приёмка при ломбарде", Vector3(-1.7, 0, 145.2)],
	"precinct": ["Дежурная часть", Vector3(25.0, 0, 106.0)],
	"casino": ["Золотая рыбка", Vector3(-12.0, 0, 97.1)],
	"river_camp": ["Палатка у реки", Vector3(28.0, 0, -15.0)],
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
	"brod_plaza": ["Круглая площадь", 2], "brod_pier": ["Причал", 2],
	"bridge_north": ["Верхний мост", 2], "bridge_south": ["Мост у устья", 2],
	"home": ["Садовая, 12", 2], "office": ["Подстанция", 2],
	"hospital": ["Районная больница", 2],
	"brod_station": ["Автостанция", 1], "brod_market": ["Рынок", 2],
	"brod_rail_station": ["Электричка", 2], "food_court": ["Фудкорт ТЦ", 2],
	"brod_night": ["Полночь", 1], "do_poluchki": ["До получки", 2],
	"river_camp": ["Стоянка у реки", 1], "fairground": ["Ярмарка", 1],
	"pawnshop": ["Ломбард", 1], "brod_pasture": ["Пастбище", 1],
	"store": ["Продукты", 1], "taxi_stand": ["Такси", 1],
	"brod_old_courts": ["Старые дворы", 2], "brod_cooperative": ["Артельный двор", 1],
	"brod_foundry": ["Мастерские", 2], "brod_boulevard": ["Кооперативный бульвар", 2],
}

var game
var friday
var regions: Regions
var actions: Actions
var leisure: Leisure
var mayor: Mayor
var property: PropertyPlay
const RegionalTrade := preload("res://core/regional_trade.gd")
var trade: RegionalTrade
var employer_jobs: EmployerJobs
var crew: CrewPlay
var conflict: ConflictPlay
var missions: RegionalMissions
var venues: VenuePlay
var taxi: Taxi
var transport
var state: Dictionary
var shared: Dictionary
var tick := 0.0
var location := ""
var searching: Node3D
var search_clock := 0.0
var search_id := ""
var search_status := ""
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
	trade = RegionalTrade.new(self)
	property = PropertyPlay.new(self)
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


func _exit_tree() -> void:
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
	roadside.update(delta)
	if friday.street_people != null:
		friday.street_people.advance(delta, regions)
	mayor.advance(delta, DisplayServer.window_is_focused())
	leisure.advance(delta)
	if transport != null:
		transport.advance()
	taxi.update()
	crew.update(delta)
	venues.advance()
	tick += delta
	if tick < 0.15:
		return
	tick = 0.0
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
	_run_search()
	_mark_expired_promises()


func in_transit() -> bool:
	return (transport != null and transport.riding()) or (taxi != null and taxi.riding())


func spot() -> String:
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
	var best := 2.4
	var selected := ""
	for id: String in PLACES:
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
				return hint
			return "F / E   ·   Выйти на остановке" if transport.displayed_phase == "arrived" else "Рейс   ·   В пути"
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


func marker() -> Dictionary:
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
			if at.x > 20.2:
				return {"name": "Выход от ТЦ", "at": point("brod_mall_exit")}
			if at.x > 16.9 and absf(at.z - 60.2) > 1.0:
				return {"name": "Пешеходный переход", "at": point("brod_shop_crossing_east")}
			if at.x > crossing.x:
				return {"name": "Переход к лавке «Хлеб»", "at": crossing}
		return {"name": str(task.label), "at": point(str(task.end))}
	var booked := taxi.marker()
	if not booked.is_empty():
		return booked
	var crew_stop := crew.marker()
	if not crew_stop.is_empty():
		return crew_stop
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
	state.person_destination = {"home": resident.home_id, "name": resident.name}
	game._close()
	game._save()


func interact(id: String) -> bool:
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
			transport.leave()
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
		"brewery_west", "brewery_east":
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
	var rows: Array = []
	for entry: Array in info.options:
		rows.append([entry[0], _mission_action.bind(id, entry[1])])
	rows.append(["Отойти", game._close])
	game._open("regional_mission", str(info.title), "Разговор", str(info.line), rows)
	return true


func _mission_action(id: String, verb: String) -> void:
	if missions.act(id, verb):
		game.hud.message(missions.last_line)
		game._save()
		game._close()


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


func _knock(home_id: String) -> void:
	var house: Dictionary = friday.population.homes.get(home_id, {})
	var occupants: Array = house.get("residents", house.get("people", []))
	var person: Dictionary = {}
	var minute := int(friday.absolute_minute)
	for id: String in occupants:
		if friday.population.at(minute, id).get("activity") == "home":
			person = friday.population.people[id]
			break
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
	var current: Dictionary = friday.population.at(int(friday.absolute_minute), str(person.id))
	var line := "Сейчас я дома. Потом пойду на работу. Дело на сегодня — %s." % str(person.get("concern", current.get("place", "смена"))).to_lower()
	game._open("neighbor", str(person.address), str(person.name),
		friday.hygiene.social_line(line, "Зайди потом, ладно?"), [["Попрощаться", game._close]])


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
	var key := "old_brewery" if id == "brewery_west" else "pier_brewery"
	mayor.visit_brewery(key)
	mayor.verify_brewery(key)
	game._open("brewery", "ПУЗЫРЧАТЫЙ КОНЬ", str(PLACES[id][0]),
		"За воротами грузят ящики для алкомаркетов Куниса. Машины идут по разным маршрутам.",
		[["Отойти от ворот", game._close]])
	game._save()


func _mayor() -> void:
	var response := mayor.offer()
	var rows := [["Уйти", game._close]]
	if response.phase == "open":
		rows.insert(0, ["Принять сделку", _mayor_choice.bind("accept")])
	elif response.phase == "accepted":
		rows.insert(0, ["Сдать бумаги и оставить мэра с его сделкой", _mayor_choice.bind("betray")])
		rows.insert(0, ["Выполнить обещание", _mayor_choice.bind("honor")])
	var line:=str(response.line)
	if response.phase=="waiting":
		line+="\nВ журнале посещений %d из двух пивоварен. Для предложения требуется 50 активных часов в игре. Осталось %.1f ч." % [response.visited.size(),float(response.needed_seconds)/3600.0]
	elif response.phase=="accepted":
		line+="\nСверено на местах договоров: %d/2." % response.filed.size()
		if not response.local_ready:
			line+=" Сначала местные должны запомнить два разных поступка, передать одну историю трём кругам и лично отказать тебе в долг."
	game._open("mayor", "МЭРИЯ КУНИСА", "Мэр", line, rows)


func _mayor_choice(choice: String) -> void:
	var changed: bool = mayor.accept_deal() if choice == "accept" else mayor.resolve(choice)
	game.hud.message("Разговор записан в Чёртофон." if changed else "Мэр ещё не готов к этому разговору.")
	game._save()
	_mayor()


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


func _run_search() -> void:
	var plans: Array[Dictionary] = friday.phone.searches()
	var plan: Dictionary = {}
	for candidate in plans:
		if candidate.get("phase") in ["en_route", "checking"] and not str(candidate.get("place", "")).is_empty():
			plan = candidate
			break
	if plan.is_empty():
		if is_instance_valid(searching):
			searching.queue_free()
		searching = null
		search_status = ""
		return
	var name := str(plan.get("creditor", ""))
	var place: String = plan.place
	var place_at := _address_point(place)
	if not place_at.is_finite():
		return
	var resident: Dictionary = friday.population.people.get(name, {})
	var origin := regions.home(str(resident.get("home_id", "")))
	if not origin.is_finite():
		origin = _address_point(str({"olya": "club", "tolya": "office", "lida": "do_poluchki"}.get(name, "taxi_stand")))
	var elapsed := float(friday.absolute_minute) - float(plan.get("started", friday.absolute_minute))
	var progress := clampf(elapsed / 25.0, 0.0, 1.0)
	var drift := Vector3(sin(float(friday.absolute_minute) * 0.18), 0, cos(float(friday.absolute_minute) * 0.18)) * 3.2
	var goal := origin.lerp(place_at + drift, progress)
	goal.y = regions.height_at(goal.x, goal.z)
	if not is_instance_valid(searching) or search_id != name:
		if is_instance_valid(searching):
			searching.queue_free()
		search_id = name
		searching = game._actor("olya" if name == "olya" else "mikhail", regions, goal, 0)
		search_clock = 0.0
	var seen_at: Vector3 = game.player.position
	var travel := goal - searching.position
	searching.position = searching.position.move_toward(goal, 0.42)
	if travel.length_squared() > 0.08:
		searching.rotation.y = lerp_angle(searching.rotation.y, atan2(-travel.x, -travel.z), 0.55)
	searching.call("pose", 2.4, false, 0.15)
	var from := searching.position + Vector3.UP * 1.55
	var target := seen_at + Vector3.UP * (0.90 if game.player.crouched else 1.48)
	var ray := PhysicsRayQueryParameters3D.create(from, target, 1)
	var clear: bool = game.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
	var light := clampf(sin((float(game.minutes) / 60.0 - 6.0) * TAU / 24.0) + 0.38, 0.1, 1.0)
	var result := Perception.evaluate(from, -searching.basis.z, target, -game.player.visual.basis.z,
		light, clear, game.player.crouched, true, search_clock)
	search_clock = 0.0 if result == "hidden" else search_clock + 0.15
	if result != search_status:
		search_status = result
		if result != "hidden":
			game.hud.message("Кредитор узнал тебя." if result == "recognized" else "Кредитор заметил движение.")
		if result == "recognized":
			friday.phone.remember_where(name, place, name, "last_seen")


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
	var streets := Rect2(-155, -52, 610, 500)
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
	state.night_destination = id
	game._close()
	game._save()


func map(creditors := false, roads := false) -> void:
	var red_ids := {}
	var reputation := Reputation.new(shared)
	for entry: Dictionary in reputation.map():
		red_ids[entry.id] = entry.status == "red"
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
	var caption := String("\n").join(labels) if creditors else "Бирюзовое кольцо — ты. Красные отметки — места, где требуют предоплату. Нажми на поселение."
	if creditors and caption.is_empty():
		caption = "Сейчас открытых долгов нет."
	var choices := [["В телефон", game._phone], ["Скрыть дороги" if roads else "Показать проезды и переправы", map.bind(creditors, not roads)]]
	game._open("atlas", "ЧЁРТОФОН", "Кому должен" if creditors else "Карта региона", caption, choices)
	var at: Vector3 = game.player.position if friday.room.is_empty() else friday.rooms.door(friday.room)
	game.hud.add_panel_content(MapView.new(regions.map_data(), red_ids, debts, game._reputation_places, Atlas.normalized(Vector2(at.x, at.z)), roads))
