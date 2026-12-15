extends RefCounted

# Endpoints are surveyed on the walking side of the kerb. Running lanes,
# market stalls and the through route to the ambulance entrance stay clear.
const BROD := [
	["yard", "подъезда", "соседнего двора", [Vector2(-7.1,206.2), Vector2(-2.2,206.2), Vector2(-.8,204.1), Vector2(-.8,199.2)], "brod.120"],
	["yard", "газетных ящиков", "угла дома", [Vector2(-5.9,210.6), Vector2(.8,210.6), Vector2(.8,214.3)], "brod.132"],
	["yard", "поворота к парку", "аптеки", [Vector2(15.5,212.4), Vector2(15.5,186.7)]],
	["clinic", "подстанции", "дворика на Садовой", [Vector2(-.4,154.8), Vector2(-.4,121.7)]],
	["clinic", "аптеки", "Дома быта", [Vector2(3.68,152.8), Vector2(3.68,110.4)]],
	["market", "торгового ряда", "фудкорта", [Vector2(17.5,65.66), Vector2(25.3,65.66), Vector2(36.7,65.66)], "brod.121"],
	["market", "ларька", "площадки такси", [Vector2(34.8,62.17), Vector2(24.1,62.17), Vector2(18.3,62.17)]],
	["market", "рынка", "парковки", [Vector2(34.35,66.8), Vector2(34.35,53.8)]],
	["market", "булочной", "торговой улицы", [Vector2(.45,43.7), Vector2(.45,76.85)]],
	["station", "кафе", "автостанции", [Vector2(-.55,9.2), Vector2(-.55,39.0)]],
	["station", "речного поворота", "остановки", [Vector2(1.49,-5.5), Vector2(1.49,28.1), Vector2(1.49,41.8)]],
	["station", "набережной", "вокзала", [Vector2(15.87,-4.5), Vector2(15.87,38.5)]],
	["station", "дальнего двора", "остановки", [Vector2(-39.,43.6), Vector2(-20.,47.), Vector2(-2.7,47.)]],
	["club", "афиш", "танцплощадки", [Vector2(1.,79.), Vector2(-5.2,79.), Vector2(-10.4,79.)]],
	["club", "входа в клуб", "Дома быта", [Vector2(-.31,72.), Vector2(-.31,103.7)]],
	["club", "участка", "остановки", [Vector2(17.6,99.2), Vector2(17.6,69.3)]],
	["mall", "парковки", "витрин", [Vector2(44.9,143.), Vector2(44.9,117.3)]],
	["mall", "платформы", "вывески торгового центра", [Vector2(39.4,117.), Vector2(39.4,134.6)]],
	["mall", "аллеи", "входа в торговый центр", [Vector2(46.2,145.4), Vector2(46.2,119.)]],
	["quay", "Солнечного моста", "речного кафе", [Vector2(-43.8,-12.2), Vector2(-24.,-12.2), Vector2(-6.,-12.2)]],
	["quay", "поворота к реке", "набережной", [Vector2(-9.,-10.25), Vector2(3.8,-10.25), Vector2(16.75,-10.3)]],
	["quay", "парапета", "рыбацкой тропы", [Vector2(-5.8,-13.35), Vector2(3.2,-13.35), Vector2(16.8,-13.35)]],
	["quay", "кафе", "рыбацкого костра", [Vector2(14.9,-8.95), Vector2(21.,-9.68), Vector2(24.9,-12.7)]],
	["park", "скамеек", "финиша", [Vector2(47.4,205.), Vector2(47.4,181.), Vector2(47.4,167.3)], "brod.122"],
	["park", "арки", "трамплина", [Vector2(46.65,202.4), Vector2(46.65,170.4)], "brod.133"],
	["park", "Садовой", "самокатного парка", [Vector2(17.6,191.67), Vector2(32.8,191.67), Vector2(46.95,191.67)]],
	["park", "парка", "пешеходной аллеи", [Vector2(45.5,194.25), Vector2(30.5,194.25), Vector2(18.,194.25)]],
	["park", "зелёной дорожки", "трибуны", [Vector2(72.36,204.), Vector2(72.36,169.8)]],
	["fair", "входа на ярмарку", "колеса обозрения", [Vector2(43.,240.), Vector2(46.8,229.), Vector2(55.8,226.4)], "brod.134"],
	["fair", "лавки с пончиками", "ярмарочных ворот", [Vector2(65.3,238.), Vector2(54.,238.9), Vector2(43.8,239.5)], "brod.123"],
	["fair", "киоска с лимонадом", "воздушных шаров", [Vector2(33.7,246.7), Vector2(46.8,246.7), Vector2(65.8,246.7)]],
	["fair", "входа в парк", "кассы колеса", [Vector2(49.1,211.1), Vector2(49.1,226.5), Vector2(57.4,228.)]],
]
const NORTH := [
	["hill", "лимонадной", "Часовой площади", [Vector2(-154.,-104.), Vector2(-112.,-104.), Vector2(-76.,-104.)], "brod.127"],
	["hill", "башни", "смотровой", [Vector2(-145.,-102.), Vector2(-105.,-102.), Vector2(-86.,-102.)]],
	["hill", "террасы", "края смотровой", [Vector2(-112.,-98.), Vector2(-96.,-98.), Vector2(-76.,-98.)]],
	["north", "Часовой площади", "Солнечного моста", [Vector2(-81.,-104.), Vector2(-45.,-104.), Vector2(19.,-104.)]],
	["north", "второй улицы Заречья", "перекрёстка", [Vector2(-150.,-132.), Vector2(-105.,-132.), Vector2(-46.,-132.)]],
	["north", "Заречья", "поворота к мосту", [Vector2(-45.,-149.), Vector2(-45.,-105.)]],
	["north", "моста", "башни", [Vector2(-42.,-102.), Vector2(-92.,-102.)]],
	["crossing", "набережной", "Заречья", [Vector2(-46.,-15.), Vector2(-46.,-100.)]],
	["crossing", "северного берега", "речного кафе", [Vector2(-44.,-100.), Vector2(-44.,-15.)]],
	["crossing", "Солнечного моста", "ближней улицы", [Vector2(-45.,-13.), Vector2(-45.,20.), Vector2(-48.,36.)]],
]


static func build(street, town: String, paths: Dictionary) -> void:
	var world = street.world
	if town == "brod":
		for key: int in paths:
			var row: Dictionary = paths[key]
			if key >= 30:
				row.beat = "yard"
			elif key < 16:
				row.beat = ["yard","yard","clinic","clinic","station","club","market","yard"][key / 2]
			else:
				row.beat = ["market","market","market","club","clinic","clinic","station","market","market"][key - 16]
		_rows(street, paths, BROD)
	elif town == "brod_north":
		_rows(street, paths, NORTH)
	elif town == "brod_old_courts":
		for key in paths:
			paths[key].beat = "old"
		_rows(street, paths, [
			["plaza", "старого двора", "Круглой площади", [Vector2(-92.,117.7), Vector2(-79.,117.7), Vector2(-69.,117.7)]],
			["plaza", "памятника", "угловой лавки", [Vector2(-89.,111.1), Vector2(-89.,123.), Vector2(-72.,123.)]],
			["old", "кирпичной улицы", "проезда у площади", [Vector2(-114.,71.), Vector2(-114.,126.)]],
		])
	elif town in ["south_promenade", "brod_pier", "advokatura_pier", "island_office", "marsh_yard"]:
		var anchor: Vector3 = world.site(town) if town not in ["brod_pier", "advokatura_pier"] else world.stop(town)
		var point := Vector2(anchor.x, anchor.z)
		var pier := town in ["advokatura_pier", "brod_pier"]
		var origin := "автобуса" if pier else "поворота"
		var destination: String = "трапа" if pier else {"island_office":"адвокатуры", "marsh_yard":"двора у болот", "south_promenade":"набережной"}[town]
		_parallel(street, paths, town, point, origin, destination, 14.)
	elif town == "brod_artel":
		for key in paths:
			paths[key].beat = "artel"
		_rows(street, paths, [
			["artel", "Артельного двора", "лавочек", [Vector2(-129.,140.5), Vector2(-188.,140.5)]],
			["artel", "Кооперативного бульвара", "мастерской", [Vector2(-199.,207.), Vector2(-199.,153.)]],
			["artel", "ателье", "сквера", [Vector2(-186.8,151.5), Vector2(-186.8,209.)]],
		])
	elif town == "brod_foundry":
		for key in paths:
			paths[key].beat = "foundry"
		_rows(street, paths, [
			["foundry", "рабочего квартала", "поворота к мастерским", [Vector2(-276.3,220.), Vector2(-276.3,273.)]],
			["foundry", "перекрёстка", "проходной", [Vector2(-334.,285.), Vector2(-282.,285.)]],
		])
	elif town == "bereg_night":
		for key in paths:
			paths[key].beat = "evening"
	elif street.friday.population.records.has(town):
		_town(street, town, paths)


static func _rows(street, paths: Dictionary, rows: Array) -> void:
	for row: Array in rows:
		var index := paths.size() + 100
		street._bake(paths, index, row[1], row[2], row[3], str(row[0]), str(row[0]))
		if paths.has(index) and row.size() > 4:
			paths[index].regular = row[4]


static func _parallel(street, paths: Dictionary, beat: String, center: Vector2, from: String, to: String, size: float) -> void:
	var along := Vector2(size, 0.)
	for y: float in [1., -3.3, 4.8]:
		var at := center + Vector2(0, y)
		_rows(street, paths, [[beat, from, to, [at - along, at, at + along]]])


static func _town(street, town: String, paths: Dictionary) -> void:
	var world = street.world
	var city: bool = street.friday.population.records[town].city
	var station: Vector3 = world.stop(town + "_station")
	var base := Vector2(station.x - 4.6, station.z - 4.9)
	var landmark := base + Vector2(-14.8,-13.8)
	var yard := base + Vector2(15.1,-12.3)
	for key in paths:
		paths[key].beat = town
	_rows(street, paths, [
		["stop", "автобусной остановки", "перекрёстка", [base + Vector2(5.9,14.), base + Vector2(5.9,5.), base + Vector2(5.9,-11.3)]],
		["stop", "центра", "лавочки", [base + Vector2(-9.3,6.3), base + Vector2(3.3,6.3), base + Vector2(19.,6.3)]],
		["landmark", "центра", "площади", [base + Vector2(1.3,4.6), landmark + Vector2(4.,3.)]],
		["landmark", "дома у площади", "магазинного двора", [landmark + Vector2(-5.,3.7), yard + Vector2(-4.,3.7)]],
		["backyards", "дворика", "лавочки у магазина", [yard + Vector2(2.,-8.), yard + Vector2(2.,8.)]],
	])
	if city:
		_parallel(street, paths, "landmark", landmark, "площади", "рынка", 11.)
		_parallel(street, paths, "backyards", yard, "жилого дома", "скамейки", 12.)
		var entry: Vector3 = world.site("mall_" + town)
		if entry.is_finite():
			_parallel(street, paths, "shops", Vector2(entry.x, entry.z), "парковки", "торгового центра", 14.)
		else:
			_parallel(street, paths, "trade", base + Vector2(-48.,12.), "весовой", "автобуса", 15.)
	else:
		# Villages have one shared set of walks, including the local meeting point.
		for key in paths:
			paths[key].beat = town
