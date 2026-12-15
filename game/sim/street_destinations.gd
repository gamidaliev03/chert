extends RefCounted

# Outings are attached to an existing citizen. A visitor cannot also appear
# in the village they travelled from, answer their door or work a second shift.
const CITIES := ["brod", "yar", "plyos", "tumannyi_log", "bereg"]
const DAY := 1440
const CITY_ROUTE := [
	"yard", "market", "quay", "station", "park", "clinic", "mall", "fair", "plaza",
	"market", "yard", "quay", "station", "park", "clinic", "fair", "club", "old",
	"station", "yard", "quay", "park", "market", "clinic", "mall", "club", "plaza",
	"artel", "foundry", "yard", "market", "quay", "station", "mall", "fair",
	"artel", "foundry", "park", "clinic", "club", "old",
]
const OUT_OF_TOWN := {
	"lipki": ["hill", "crossing", "hill", "north", "market"],
	"klyuchi": ["pier", "promenade", "hill", "north", "fair"],
	"zavodskoe": ["north", "crossing", "hill", "artel", "foundry"],
	"sad": ["island", "island_office", "pier", "promenade"],
	"bukhta": ["island", "island_office", "pier", "promenade"],
	"kosa": ["island", "island_office", "pier", "promenade"],
}
const HOST := {
	"yard": "brod", "market": "brod", "clinic": "brod", "quay": "brod",
	"station": "brod", "mall": "brod", "fair": "brod", "park": "brod",
	"club": "brod", "plaza": "brod_old_courts", "old": "brod_old_courts",
	"artel": "brod_artel", "foundry": "brod_foundry",
	"north": "brod_north", "hill": "brod_north", "crossing": "brod_north",
	"pier": "brod_pier", "promenade": "south_promenade",
	"island": "advokatura_pier", "island_office": "island_office",
	"evening": "bereg_night", "bog": "marsh_yard",
}
# Duty, favourite circuit, hours, what they carry, greeting, why they are there.
# IDs retain the same name, family, home, money and relationships on old saves.
const REGULARS := {
	"brod.120": ["газетный курьер", "yard", 390, 940, "crew_bag", "Газету вам в ящик?", "Ношу по утрам газеты. У двенадцатого дома третий ящик без дна. Там газету надо поперёк вставлять."],
	"brod.121": ["цветочная лавка", "market", 450, 1150, "flowers", "Осторожно, там вода!", "Ставлю цветы под лестницей, там прохладно. Вчера за букетом шёл человек, а вернулся уже с помолвкой."],
	"brod.122": ["инструктор по самокату", "park", 425, 1230, "", "Смотри на выход из виража!", "На красной дорожке сначала научись приземляться. Трюк на жёлтой делай в воздухе. Дека ударит в щиколотку, сам вспомнишь."],
	"brod.123": ["фотограф на колесе", "fair", 480, 1290, "phone", "В кадр влезете?", "Снимаю людей на колесе. Когда кабинка вверху, все делают одно и то же. Ищут крышу своего дома."],
	"brod.124": ["смотритель причала", "quay", 360, 1080, "fishers_satchel", "Не спугни, клюёт!", "За двадцать лет здесь видел всякое. Вчера утащили весло, через час прибило обратно вместе с запиской. «Извините, второе не нашли»."],
	"brod.125": ["координатор перевозок", "station", 405, 1120, "phone", "Автобус ждёте?", "Считаю, сколько человек стоит на остановке. Как подойдёт маршрутка, из хлебного высыпает вдвое больше."],
	"brod.126": ["фельдшер выездной бригады", "clinic", 430, 1180, "crew_bag", "Проезд оставьте свободным!", "Проверяю въезд, чтобы машинам хватало места. Здесь по утрам каждый считает, что на минуточку можно."],
	"brod.127": ["экскурсовод", "hill", 450, 1170, "star", "У башни вся группа?", "На смотровой прошу каждого найти свой двор. Потом предлагаю найти мост. Мост обычно находят быстрее."],
	"brod.128": ["почтальон Заречья", "crossing", 395, 1040, "crew_bag", "Почта на тот берег!", "Хожу от башни через мост с сумкой писем. По пути мне каждый день трижды обещают починить велосипед."],
	"brod.129": ["реставратор", "plaza", 450, 1140, "receipt", "Под ноги смотрите!", "Переписываю старую плитку. На площади есть три с собачьими следами. Их жильцы просили обязательно оставить."],
	"brod.130": ["диджей", "club", 810, 1435, "disc", "Пластинки не продаю!", "Вечером ставлю первую пластинку. Если через минуту у входа тоже танцуют, громкость убавляю. Соседи и так уже текст знают."],
	"brod.131": ["декоратор витрин", "mall", 440, 1200, "flowers", "Ещё чуть-чуть левее!", "Выбираю, куда поставить цветы. У входа ветер, внутри тесно. А за спиной как встанут с тележкой, так сразу выясняется, куда."],
	"brod.132": ["кондитер на Садовой", "yard", 405, 1160, "parcel", "Дверь придержите, пожалуйста!", "Несу соседям торт. Дом напротив, переход за углом. С третьего этажа уже пять минут подсказывают, куда свернуть."],
	"brod.133": ["распорядитель старта", "park", 430, 1280, "", "Давай ещё круг!", "Подбадриваю у старта. Кто хоть раз уехал на зелёную дорожку, на красную возвращается уже с учениками."],
	"brod.134": ["механик колеса", "fair", 450, 1260, "keys", "До закрытия на кругах!", "По утрам проверяю замочки на кабинках. Вечером ещё раз прохожу все двенадцать. А то город засыпает, и кто-нибудь наверху тоже."],
	"brod.135": ["портной артели", "artel", 450, 1150, "jacket", "Рукава по мерке?", "В ателье прислали куртку без мерок, в кармане билет на автобус. Жду, когда хозяин хватится."],
	"brod.136": ["сборщик Литейных мастерских", "foundry", 400, 1070, "crew_bag", "Ты на проходную?", "Перед сменой заглядываю на склад. Если у стенда пусто, втулки нужно принести из ЗИПа."],
	"yar.162": ["инспектор рыбартели", "landmark", 360, 1060, "fishers_satchel", "На мосту тихо!", "Первый улов везём в ледник. Кому мало свежей рыбы в Яру, тот просто встаёт слишком поздно."],
	"yar.163": ["ледовар", "stop", 405, 1105, "crew_bag", "Не садись на этот мешок!", "Проверяю, как держит холод сумка. Однажды по дороге раскрыл, а там обед от жены. Она решила, что мне нужнее."],
	"plyos.162": ["инструктор турбазы", "landmark", 420, 1110, "crew_bag", "На перевал собрались?", "Группу у вокзала собираю парами. Потом наверху одна пара непременно пропадает. Обычно это рукавицы."],
	"plyos.163": ["метеонаблюдатель", "stop", 390, 1145, "phone", "Сниму показания и поедем.", "С перевала присылают погоду, а я проверяю по шофёрам. Если все сразу в шапках, будет метель."],
	"tumannyi_log.162": ["приёмщик запчастей", "landmark", 420, 1140, "keys", "Какая резьба нужна?", "Вожу на рынок детали от узкоколейки. Теперь такая редкость, что на каждую запчасть находится по два бывших хозяина."],
	"tumannyi_log.163": ["мастер весовой", "stop", 435, 1060, "receipt", "Тут кто последний на базу?", "На весовой веду два журнала. В одном торф, в другом то, что прилипло к нему по пути."],
	"bereg.158": ["смотритель маяка", "landmark", 420, 1140, "keys", "Огонь видите?", "По ночам в рубке чай пьём из жестяных кружек. На качке фарфор однажды кончился за одно дежурство."],
	"bereg.159": ["член танцевальной труппы", "evening", 710, 1435, "", "Правой ногой, потом левой!", "Наша площадка у пирса. Музыка из двух заведений сразу. К концу лета все у нас умеют танцевать в разных ритмах."],
	"lipki.041": ["банщик", "lipki", 450, 1190, "crew_bag", "К веникам не прислоняться!", "У нас в бане все родня. К концу смены знаю, кто кому кум и у кого лежит ключ от дровяника."],
	"klyuchi.041": ["смотритель башни", "klyuchi", 435, 1190, "keys", "Вода есть?", "В башне такой звук, что наверху разговор слышно с улицы. Вот и проверяю, что про меня говорят."],
	"zavodskoe.041": ["приёмщик автобусов", "zavodskoe", 395, 1160, "receipt", "Из депо ещё не звонили?", "Записываю, с чем машины вернулись с линии. За вчера две сумки, зонт и чья-то кастрюля борща."],
	"berezovka.041": ["сборщик грибов", "berezovka", 360, 990, "crew_bag", "С места не торгую!", "Самые лучшие грибы везу на рынок с утра. Самое лучшее место в лесу не выдаю даже за обедом своим."],
	"krutoy_log.041": ["киномеханик", "krutoy_log", 450, 1230, "disc", "Сеанс будет!", "Запаса плёнки хватит на целый вечер. Если оборвётся, заведующий клубом расскажет конец по памяти."],
	"plotina.041": ["дежурный у шлюза", "plotina", 425, 1080, "keys", "Только по мостику!", "Проверяю затворы. Раньше под мостом жила утка. Теперь там семья из семи человек. Ну, птиц."],
	"vyselki.041": ["лаборант обсерватории", "vyselki", 460, 1200, "star", "Давай покажу созвездие.", "Днём настраиваем окуляр по трубе на соседнем доме. Хозяин думает, что мы следим за его антенной."],
	"gorki.041": ["мастер по холодильникам", "gorki", 450, 1150, "crew_bag", "У тебя тоже гудит?", "Иду в мастерскую за прокладкой. В горах летом без холодильника никуда. Зимой там, наоборот, теплее."],
	"podnozhye.041": ["санитар базы", "podnozhye", 425, 1130, "parcel", "Одеяла на базу.", "Из прачечной иду. На этой неделе все фонарики на базе перешили к курткам, чтобы на снегу не терялись."],
	"kamyshi.041": ["перевозчик", "kamyshi", 400, 1160, "fishers_satchel", "На ту сторону?", "Эх, переправа у нас тихая. Самое громкое место на лодке — пакет с сухарями. Утки сразу узнают."],
	"torfyanoe.041": ["обходчик узкоколейки", "torfyanoe", 415, 1080, "crew_bag", "На рельсах не стой!", "По шпалам хожу уже тридцать лет. Мне до дома тысяча семьсот две. В обратную сторону один раз получилось меньше."],
	"olkhovka.041": ["сторож гаражей", "olkhovka", 425, 1110, "keys", "Какой бокс нужен?", "У ворот теперь журнал. Петрович оставляет запись даже когда за чаем уходит. Чайную ложку ищем уже неделю."],
	"sad.041": ["цветовод", "sad", 375, 1080, "flowers", "Не трогай бутоны!", "Утром срезаем цветы для павильона. На дорожку всегда ставим ведро воды для тех, кто пришёл с букетом из дома."],
	"bukhta.041": ["смотритель сетей", "bukhta", 385, 1130, "fishers_satchel", "Крючок не видел?", "Когда штопаю сеть, у причала собирается публика. Никто не уйдёт, пока сам узелок не завяжет."],
	"kosa.041": ["мастер стоянки катеров", "kosa", 415, 1170, "keys", "С какого ты причала?", "Хозяев катеров узнаю по связке ключей. У двух один брелок на двоих. Договариваются, кому сегодня выходить в море."],
}


static func profiles(people: Dictionary) -> Dictionary:
	var result := {}
	for id: String in REGULARS:
		var card: Array = REGULARS[id]
		var person: Dictionary = people[id].duplicate()
		person.job = card[0]
		person.job_start = card[2]
		person.job_end = card[3]
		result[id] = person
	return result


static func day_of(minute: float) -> int:
	# The Friday evening crowd walks home after midnight.
	return floori((minute - 240.0) / DAY)


static func place(person: Dictionary, day: int) -> String:
	var id: String = person.id
	var town: String = person.settlement
	if REGULARS.has(id):
		return REGULARS[id][1]
	if town == "forest":
		return "forest." + id
	if person.get("patrol", false) or person.has("employer") or person.has("road_duty"):
		if town == "brod":
			return "foundry" if person.has("employer") else "clinic"
		return town
	var n := int(id.get_slice(".", 1))
	var weekend := posmod(day + 4, 7) in [5, 6]
	if town == "brod":
		var beat: String = CITY_ROUTE[posmod(n * 17 + day * 9, CITY_ROUTE.size())]
		if weekend and beat in ["clinic", "club"] and n % 2 == 1:
			return "fair" if beat == "club" else "park"
		return beat
	if OUT_OF_TOWN.has(town):
		var visit := posmod(n * 13 + day * 7, 47)
		if visit < (24 if weekend else 20):
			var places: Array = OUT_OF_TOWN[town]
			return places[visit % places.size()]
	if town not in CITIES:
		return town
	var draw := posmod(n * 13 + day * 7, 23)
	if town == "bereg" and draw < 8:
		return "evening"
	if town == "tumannyi_log" and draw < 4:
		return "bog"
	if draw in [8, 9, 10]:
		return "shops" if town != "tumannyi_log" else "trade"
	if draw in [11, 12, 13, 14]:
		return "landmark"
	if draw in [15, 16, 17]:
		return "backyards"
	return "stop" if draw >= 18 else town


static func district(person: Dictionary, beat: String) -> String:
	return HOST.get(beat, beat if beat.begins_with("forest.") else person.settlement)


static func settlement(person: Dictionary, beat: String) -> String:
	if beat in ["island", "island_office", "evening"]:
		return "bereg"
	if HOST.has(beat) and beat != "bog":
		return "brod"
	return person.settlement


static func origins(area: String) -> Array:
	match area:
		"brod":
			return ["brod", "lipki", "klyuchi"]
		"brod_north":
			return ["brod", "lipki", "klyuchi", "zavodskoe"]
		"brod_artel", "brod_foundry":
			return ["brod", "zavodskoe"]
		"brod_old_courts":
			return ["brod"]
		"brod_pier", "south_promenade":
			return ["klyuchi", "sad", "bukhta", "kosa"]
		"advokatura_pier", "island_office":
			return ["sad", "bukhta", "kosa"]
		"bereg_night":
			return ["bereg"]
		"marsh_yard":
			return ["tumannyi_log"]
	return [area]
