extends RefCounted

const RuralKiosk := preload("res://sim/rural_kiosk.gd")
const RoadsideStories := preload("res://sim/roadside_stories.gd")

const RoadDuties := preload("res://sim/road_duties.gd")

const Employment := preload("res://sim/city_employment.gd")
const Outings := preload("res://sim/resident_outings.gd")
const Destinations := preload("res://sim/street_destinations.gd")
const Atlas := preload("res://world/region_atlas.gd")

# Column 4 stores the original census used to reconstruct every existing address.
const CITY_POPULATION := 200
const VILLAGE_MIN := 50
const VILLAGE_MAX := 60
const ATLAS := [
	["brod", "Солнечный Брод", 38, 66, 195, "", "Автостанция"],
	["lipki", "Липки", 23, 69, 0, "brod", "Семейная баня"],
	["klyuchi", "Ключи", 45, 48, 0, "brod", "Водонапорная башня"],
	["zavodskoe", "Заводское", 31, 54, 0, "brod", "Автобусное депо"],
	["yar", "Рыжий Яр", 19, 39, 128, "", "Рыбацкий мост"],
	["berezovka", "Берёзовка", 9, 29, 0, "yar", "Грибной рынок"],
	["krutoy_log", "Крутой Лог", 24, 22, 0, "yar", "Старый клуб"],
	["plotina", "Плотина", 8, 50, 0, "yar", "Мосток у шлюза"],
	["plyos", "Снежный Плёс", 51, 18, 142, "", "Автовокзал"],
	["vyselki", "Выселки", 40, 10, 0, "plyos", "Обсерватория"],
	["gorki", "Горки", 65, 11, 0, "plyos", "Мастерская"],
	["podnozhye", "Подножье", 60, 30, 0, "plyos", "База скорой"],
	["tumannyi_log", "Туманный Лог", 75, 37, 116, "", "Рынок запчастей"],
	["kamyshi", "Камыши", 86, 25, 0, "tumannyi_log", "Лодочная переправа"],
	["torfyanoe", "Торфяное", 86, 45, 0, "tumannyi_log", "Станция узкоколейки"],
	["olkhovka", "Ольховка", 67, 51, 0, "tumannyi_log", "Гаражная сторожка"],
	["bereg", "Кунис", 76, 76, 183, "", "Набережная"],
	["sad", "Цветущий Сад", 60, 65, 0, "bereg", "Теплицы и павильон"],
	["bukhta", "Бухта", 89, 70, 0, "bereg", "Рыбный причал"],
	["kosa", "Дальняя Коса", 66, 89, 0, "bereg", "Стоянка катеров"],
]

const FOREST := [
	["galya", "Галина Клёнова", 67, "Сторожка на развилке", "Лесной пост закрыли, а она всё ещё меряет ветер."],
	["egor", "Егор Плотников", 47, "Пасека за Перевалом", "Проверяет ульи, ждёт поздних заморозков."],
	["mara", "Мария Белова", 64, "Домик у Каменного озера", "Собирает травы и помнит, когда осел старый мост."],
	["lesnik", "Павел Угольников", 54, "Дозорная вышка", "Раньше тушил торфяники. На вышке откладывает ремонт крыши."],
	["innokentiy", "Иннокентий Лукин", 37, "Землянка у Карьера", "Латает лодку и ждёт, пока отвяжутся рыночные заказчики."],
	["varya", "Варвара Струнина", 58, "Будка у старой турбазы", "Сторожит щитовую, на старой базе сама работала кассиром."],
	["agnat", "Игнат Жаров", 71, "Кордоны у Глухого озера", "Гоняет ворон с огорода и собирается чинить насос."],
]

const CAST := {
	"brod": [
		["hero", "Артём Зуев", 27, "офис", "Взял домой ключ от офиса.", "Договориться, кто оплатит вечер."],
		["valentina", "Валентина Зуева", 54, "рынок", "Переехала в Брод с вокзальной улицы.", "Найти серьги перед выходом."],
		["sanya", "Александр Куликов", 28, "депо", "Однажды остался ночевать в автобусе.", "Успеть на рейс и не забыть куртку."],
		["timur", "Тимур Галин", 31, "киоск", "Открыл киоск у остановки.", "Забрать товар после ужина."],
		["rita", "Рита Шестакова", 29, "фудкорт", "Устроила первую раздачу обедов под Лестничным мостом.", "Вовремя позвонить сторожу."],
		["lekha", "Алексей Белов", 32, "разгрузка", "Сам пришил ручки к старой сумке.", "Забрать пакет у соседки до смены."],
		["driver_kostya", "Константин Фомин", 45, "диспетчерская", "Водил последний рейс до закрытого автовокзала.", "Успеть проверить масло до выезда."],
		["officer_lavrin", "Юрий Лаврин", 44, "дежурная часть", "Перешёл с маршрута на работу с заявлениями.", "Закончить сверку объяснений к пересменке."],
	],
	"zavodskoe": [
		["lida", "Лидия Седых", 39, "До получки", "Подавала обеды в депо.", "Отложить чаевые на дорогу матери."],
	],
	"yar": [
		["mikhailych", "Илья Михайлович Орлов", 60, "рыбацкий мост", "Сменил лесопилку на рыбацкий причал.", "Забрать чью-то лодку до ветра."],
	],
	"gorki": [
		["arsen", "Арсен Серов", 43, "мастерская", "Чинил холодильники на лыжной базе.", "Успеть в баню в среду."],
	],
	"olkhovka": [
		["petrovich", "Валерий Петрович Мухин", 57, "гараж", "Трижды менял замок после одной и той же истории.", "Вспомнить, кому обещал фургон."],
	],
	"bereg": [
		["olya", "Ольга Мельник", 28, "гостиница", "Сняла первый ролик на сломанной набережной.", "Получить зал на вечеринку."],
	],
	"sad": [
		["zhenya", "Евгений Лаптев", 32, "теплицы", "Отремонтировал старый телефон соседу без запчастей.", "Довезти цветы до дождя."],
	],
}

const HospitalRoster := preload("res://sim/hospital_roster.gd")
const MALE := ["Андрей", "Антон", "Артём", "Борис", "Вадим", "Виктор", "Владимир", "Денис", "Дмитрий", "Иван", "Игорь", "Илья", "Кирилл", "Максим", "Назар", "Олег", "Роман", "Степан", "Фёдор", "Юрий"]
const FEMALE := ["Алёна", "Анна", "Валентина", "Вера", "Галина", "Дарья", "Елена", "Ирина", "Инна", "Кира", "Ксения", "Лариса", "Лидия", "Людмила", "Марина", "Надежда", "Нина", "Оксана", "Полина", "Светлана"]
const SURNAMES := ["Агеев", "Белов", "Брагин", "Буров", "Власов", "Гущин", "Доронин", "Егоров", "Жаров", "Зуев", "Игнатьев", "Кашин", "Клёнов", "Котов", "Куликов", "Лаптев", "Лукин", "Мартынов", "Мухин", "Носов", "Орлов", "Пахомов", "Романов", "Серов", "Соколов", "Струнин", "Фролов", "Чистяков"]
const STREETS := ["Заречная", "Школьная", "Центральная", "Лесная", "Набережная"]
const LIVELIHOODS := ["продуктовый", "пекарня", "школа", "почта", "медпункт", "котельная", "мастерская", "рынок"]
const WISHES := ["Починить велосипед", "Пойти на концерт", "Вырастить рассаду", "Съездить к воде", "Выкроить день на рыбалку", "Найти клуб для настольных игр"]
const SHARED_PAST := ["Переехали после ремонта дома.", "Заливали каток соседям всю зиму.", "Помогали разгружать товары во время паводка.", "Чинили общий забор после ветра.", "Строили навес для автобусной остановки."]
const CONCERNS := ["Промокает крыша.", "Ждёт извещение с почты.", "Потерялся ключ от сарая.", "Давно пора отвезти вещи родственникам.", "В списке на ремонт перепутали адрес."]
const HABITS := ["Считает сдачу дважды.", "Записывает всё на обороте старого календаря.", "Пересаживается туда, откуда видно вход.", "Убирает телефон, как только кто-то садится рядом.", "Первым здоровается с водителем."]
const LIMITS := ["Не даёт ключей после одного опоздания.", "Не терпит грубости к кассиру.", "Выслушает просьбу только после работы.", "В долг даёт только по знакомству.", "Просит вернуть инструмент к закрытию."]

var records: Dictionary = {}
var people: Dictionary = {}
var homes: Dictionary = {}
var state: Dictionary
var medical_profiles := {}
var regular_profiles := {}
var seed: int

func _init(shared: Dictionary, world_seed: int = 2451) -> void:
	state = shared
	seed = int(state.get_or_add("population_seed", world_seed))
	state["population_version"] = 2
	state.get_or_add("region_events", [])
	state.get_or_add("region_memories", {})
	state.get_or_add("gossip_contacts", {})
	state.get_or_add("resident_meetings", {})
	for index in range(ATLAS.size()):
		_generate_location(ATLAS[index], index)
	for entry in FOREST:
		_add_watcher(entry)
	# Forest biographies also depend on the original census size. Expand only after all originals exist.
	for index in range(ATLAS.size()):
		_expand_location(ATLAS[index], index)
	regular_profiles = Destinations.profiles(people)

	for id: String in RoadDuties.RUNS:
		if people.has(id):
			people[id].job = RoadDuties.RUNS[id].job
			people[id].job_start = RoadDuties.RUNS[id].shift[0]
			people[id].job_end = RoadDuties.RUNS[id].shift[1]
			people[id].road_duty = true

	for district: Dictionary in records.values():
		var serials := [180, 181] if district.city else [46]
		for serial: int in serials:
			var patrol_id := "%s.%03d" % [district.id, serial]
			var local: Dictionary = people[patrol_id].duplicate()
			local.patrol = true
			local.job = "уличный патруль" if district.city else "участковый"
			local.job_start = 420 if serial != 181 else 900
			local.job_end = 900 if serial != 181 else 1380
			patrol_profiles[patrol_id] = local

	for id: String in HospitalRoster.STAFF:
		var current: Dictionary = people[id].duplicate()
		current.job = HospitalRoster.STAFF[id][0]
		current.job_start = HospitalRoster.STAFF[id][1]
		current.job_end = HospitalRoster.STAFF[id][2]
		medical_profiles[id] = current

var venue_duties := {}
var patrol_profiles := {}


func assign_venue_host(id: String, venue: String, host_name: String, role: String, calendar: RefCounted) -> void:
	if not people.has(id):
		return
	people[id].name = host_name
	people[id].job = role
	regular_profiles.erase(id)
	venue_duties[id] = {"venue": venue, "calendar": calendar}


func running_venue(id: String, minute: int) -> String:
	var assigned: Dictionary = venue_duties.get(id, {})
	if not assigned.is_empty() and assigned.calendar.is_open(str(assigned.venue), minute):
		return str(assigned.venue)
	return ""


func current_profile(id: String) -> Dictionary:
	return medical_profiles.get(id, patrol_profiles.get(id, regular_profiles.get(id, people.get(id, {}))))


func at(minute: int, person: String) -> Dictionary:
	if not people.has(person):
		return {}
	var resident := current_profile(person)
	var duty := HospitalRoster.duty(minute, person)
	if not duty.is_empty():
		return {"settlement":"brod", "place":"hospital", "activity":duty, "purpose":resident.job if duty == "working" else "приём врача"}
	var venue := running_venue(person, minute)
	if not venue.is_empty():
		return {"settlement": resident.settlement, "place": venue, "activity": "working", "purpose": resident.job}
	if resident.has("road_duty") and RoadDuties.on_shift(person,minute):
		return {"settlement":resident.settlement,"place":RoadDuties.RUNS[person].line,"activity":"driving","purpose":resident.job}
	if not RuralKiosk.reservation(state, person, minute).is_empty():
		return {"settlement":"lipki","place":RuralKiosk.SITE,"activity":"at_kiosk"}
	var meeting := RoadsideStories.reservation(state, person, minute)
	if not meeting.is_empty():
		return {"settlement": resident.settlement, "place": meeting, "activity": "at_roadside"}
	var trip := Outings.at(resident, minute)
	if not trip.is_empty():
		var beat: String = trip.beat
		var town := Destinations.settlement(resident, beat)
		return {"settlement": town, "place": town + ".walk." + beat, "beat": beat,
			"activity": "walking" if trip.walking else "waiting", "purpose": trip.kind}
	var hour: int = posmod(minute, 1440)
	var day: int = floori(float(minute) / 1440.0)
	var weekend := posmod(day + 4, 7) in [5, 6]
	var weekend_worker: bool = person in ["lida", "sanya", "timur", "olya", "valentina", "mikhailych"]
	if hour >= int(resident.job_start) and hour < int(resident.job_end) and (not weekend or weekend_worker):
		var work_site: String = "brod" if person in ["lida", "sanya", "timur"] else str(resident.settlement)
		return {"settlement": work_site, "place": resident.job, "activity": "working"}
	if hour >= 900 and hour < 1260:
		return {"settlement": resident.settlement, "place": resident.favorite, "activity": "visiting"}
	return {"settlement": resident.settlement, "place": resident.address, "activity": "home"}

func observe(kind: String, place: String, minute: int, observers: Array, details: Dictionary = {}) -> int:
	var id: int = state.region_events.size() + 1
	state.region_events.append({"id": id, "kind": kind, "place": place, "minute": minute, "details": details.duplicate(true)})
	for observer in observers:
		if people.has(observer):
			_add_memory(observer, id, observer, 1.0, minute)
	return id

func share(speaker: String, listener: String, minute: int, event := -1) -> bool:
	if speaker == listener or not people.has(speaker) or not people.has(listener):
		return false
	if (not met_between(speaker, listener) and not people[speaker].acquaintances.has(listener)
		and not people[listener].acquaintances.has(speaker)):
		return false
	var contact_id := "%s/%s" % [speaker, listener]
	if minute - int(state.gossip_contacts.get(contact_id, -61)) < 60:
		return false
	var memories: Array = state.region_memories.get(speaker, [])
	for source in range(memories.size() - 1, -1, -1):
		var memory: Dictionary = memories[source]
		if event >= 0 and int(memory.event) != event:
			continue
		if float(memory.confidence) <= 0.4:
			continue
		# Passing on an old story must not give it another three days of life.
		var row := int(memory.event) - 1
		if row < 0 or row >= state.region_events.size() or int(memory.minute) > minute:
			continue
		var age := minute - int(state.region_events[row].minute)
		if age < 0 or age >= 4320:
			continue
		if _add_memory(listener, int(memory.event), speaker, float(memory.confidence) * 0.7, minute):
			state.gossip_contacts[contact_id] = minute
			return true
	return false


func record_meeting(first: String, second: String, place: String, minute: int, channel := "street") -> bool:
	if first == second or not people.has(first) or not people.has(second) or place.is_empty():
		return false
	var key := _meeting_key(first, second)
	if state.resident_meetings.has(key):
		return false
	state.resident_meetings[key] = {"first": first, "second": second, "place": place,
		"minute": minute, "channel": channel}
	return true


func met_between(first: String, second: String) -> bool:
	return state.resident_meetings.has(_meeting_key(first, second))


func _meeting_key(first: String, second: String) -> String:
	return "%s/%s" % [first, second] if first < second else "%s/%s" % [second, first]

func _generate_location(row: Array, index: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed + index * 104729
	var id: String = row[0]
	var number: int = int(row[4])
	var city: bool = number > 0
	if not city:
		number = rng.randi_range(48, 52)
	var resident_ids: Array[String] = []
	var home_ids: Array[String] = []
	records[id] = {
		"id": id, "name": row[1], "x_percent": Atlas.SETTLEMENTS[id].x * 100.0,
		"z_percent": Atlas.SETTLEMENTS[id].y * 100.0,
		"count": number, "original_count": number, "city": city, "parent": row[5], "landmark": row[6],
		"residents": resident_ids, "addresses": home_ids,
	}
	for fixed in CAST.get(id, []):
		var base := _make_resident(fixed[0], id, fixed[1], fixed[2], fixed[3], rng, row[6])
		base.past = fixed[4]
		base.concern = fixed[5]
		if fixed[0] == "lida":
			base.job_start = 660
			base.job_end = 1360
		people[fixed[0]] = base
		resident_ids.append(fixed[0])
	_add_households(row, number, rng)
	for person in resident_ids:
		if people[person].address.is_empty():
			var household: Array[String] = [person]
			if person == "hero":
				household.append("valentina")
			_assign_home(id, str(row[1]), home_ids, household)
	for i in range(resident_ids.size()):
		var person := resident_ids[i]
		var neighbor := resident_ids[(i + 1) % resident_ids.size()]
		if not people[person].acquaintances.has(neighbor):
			people[person].acquaintances.append(neighbor)
	if id == "brod":
		people.rita.acquaintances.append_array(["sanya", "lekha", "driver_kostya"])
		people.lekha.acquaintances.append("driver_kostya")

func _expand_location(row: Array, index: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed + 2000003 + index * 104729
	var district: Dictionary = records[row[0]]
	var original: int = district.original_count
	var target := CITY_POPULATION
	if not district.city:
		target = rng.randi_range(maxi(original, VILLAGE_MIN), VILLAGE_MAX)
	_add_households(row, target, rng)
	district.count = target
	var ids: Array = district.residents
	for i in range(original, target):
		var resident: Dictionary = people[ids[i]]
		var neighbor: String = ids[(i + 1) % target]
		if neighbor not in resident.acquaintances:
			resident.acquaintances.append(neighbor)

	if district.city:
		var worker: Dictionary = people[str(row[0]) + ".200"]
		var employer: Dictionary = Employment.DATA[row[0]]
		worker.employer = "employer_" + str(row[0])
		worker.job = employer.job
		worker.job_start = employer.start
		worker.job_end = employer.end


func venue_staff(town: String, venue: String) -> Array:
	# Existing save files store purchases and witnesses by resident ID.
	var district: Dictionary = records[town]
	var staff_pool: Array = district.residents.slice(0, int(district.original_count))
	staff_pool.erase("hero")
	var first := posmod(venue.hash(), staff_pool.size())
	return [staff_pool[first], staff_pool[(first + 1) % staff_pool.size()]]


func _add_households(row: Array, number: int, rng: RandomNumberGenerator) -> void:
	var id: String = row[0]
	var resident_ids: Array[String] = records[id].residents
	var home_ids: Array[String] = records[id].addresses
	while resident_ids.size() < number:
		var household := rng.randi_range(2, 4)
		var surname := str(_pick(SURNAMES, rng))
		var past := str(_pick(SHARED_PAST, rng))
		var created: Array[String] = []
		for member in range(household):
			if resident_ids.size() >= number:
				break
			var female := rng.randf() < 0.52
			var first := str(_pick(FEMALE if female else MALE, rng))
			var name := "%s %s" % [first, surname + ("а" if female else "")]
			var person := "%s.%03d" % [id, resident_ids.size() + 1]
			var resident := _make_resident(person, id, name, rng.randi_range(18, 79), _pick(LIVELIHOODS, rng), rng, row[6])
			resident.past = past
			resident.concern = _pick(CONCERNS, rng)
			people[person] = resident
			resident_ids.append(person)
			created.append(person)
		_assign_home(id, str(row[1]), home_ids, created)

func _make_resident(id: String, settlement: String, name: String, age: int, job: String,
		rng: RandomNumberGenerator, favorite: String) -> Dictionary:
	var stage := "young" if age < 35 else ("adult" if age < 60 else "senior")
	var start := rng.randi_range(7, 11) * 60
	return {
		"id": id, "settlement": settlement, "name": name, "age": age,
		"address": "", "home_id": "", "age_group": stage, "job": job, "job_start": start,
		"job_end": start + 480, "wish": _pick(WISHES, rng), "past": "", "concern": "",
		"habit": _pick(HABITS, rng), "limit": _pick(LIMITS, rng), "favorite": favorite,
		"acquaintances": [], "wallet": rng.randi_range(120, 3650),
	}

func _assign_home(settlement: String, town_name: String, home_ids: Array[String], household: Array[String]) -> void:
	var index := home_ids.size()
	var id := "%s.home.%03d" % [settlement, index + 1]
	var street: String = STREETS[index % STREETS.size()]
	var number := floori(float(index) / STREETS.size()) + 1
	var address := "%s, ул. %s, %d" % [town_name, street, number]
	home_ids.append(id)
	homes[id] = {"id": id, "settlement": settlement, "street": street, "number": number, "residents": household}
	for person in household:
		people[person].address = address
		people[person].home_id = id
		for relative in household:
			if relative != person:
				people[person].acquaintances.append(relative)

func _add_watcher(entry: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed + people.size()
	var record := _make_resident(entry[0], "forest", entry[1], entry[2], "сторожка", rng, entry[3])
	record.past = entry[4]
	record.concern = "Проверить запасы у дома до темноты."
	record.address = entry[3]
	record.home_id = "forest.%s" % str(entry[0])
	record.acquaintances.append("mikhailych")
	people[entry[0]] = record
	homes[record.home_id] = {"id": record.home_id, "settlement": "forest", "residents": [entry[0]]}

func _add_memory(who: String, id: int, source: String, confidence: float, minute: int) -> bool:
	var memories: Array = state.region_memories.get_or_add(who, [])
	for memory in memories:
		if int(memory.event) == id:
			return false
	memories.append({"event": id, "source": source, "confidence": confidence, "minute": minute})
	return true

func _pick(options: Array, rng: RandomNumberGenerator) -> Variant:
	return options[rng.randi_range(0, options.size() - 1)]
