extends RefCounted

const Circle := preload("res://sim/neighbor_circle.gd")
const Population := preload("res://sim/population.gd")
const Destinations := preload("res://sim/street_destinations.gd")
const Wardrobe := preload("res://characters/wardrobe.gd")
const LOCAL := preload("res://audio/neighbourhood_lines.json")
const PAGE := 5
const HELLO := [
	["Извиняй, я тут сдачу пересчитываю.", "Артём! Ты вовремя. Проверь, два по пятьдесят всё ещё сто?"],
	["Как, говоришь, тебя зовут? Погоди, я запишу.", "Тёма! У меня тут про тебя целая страница."],
	["Давай с этой стороны. Мне отсюда вход видно.", "Артём! Ещё издали куртку твою видно."],
	["Ты ко мне? Секунду, телефон уберу.", "О, Тёма! А я только телефон в карман."],
	["Здорово! Ты пешком? Тогда нам по пути.", "Артём! Ну что, опять без билета?"],
]
const ABOUT := [
	"Мелочь всегда два раза считаю. Один раз в магазине, второй дома, когда уже поздно.",
	"Пишу всё на обороте календаря. За прошлый год. В этом ещё картинки хорошие.",
	"Люблю такое место, чтоб сразу видно было, кто зашёл. Иногда очень вовремя можно выйти.",
	"Когда разговариваю, телефон убираю. Если разговор интересный, даже звук выключаю.",
	"С водителями всегда здороваюсь. Один меня теперь через весь салон по имени будит.",
]
const STORIES := [
	"На новоселье сели ужинать на коробках. Все тарелки внизу, подо мной. До сих пор на кухне один складной стул на такой случай стоит.",
	"В тот год заливали каток всем двором. Первый круг пёс соседский открыл, за ним весь подъезд на одном коньке.",
	"В паводок разгружали машину по цепочке. Так и познакомились. Половину соседей до сих пор знаю по тому, что они передавали.",
	"За ночь ветер положил забор. Пока вместе ставили, привыкли ходить друг к другу. В итоге пришлось делать ещё и калитку.",
	"Строили навес у остановки. В день открытия автобус прошёл мимо. Водитель решил, что мы тут просто стоим любуемся.",
]
const WORRIES := [
	"Теперь с крыши капает. Кастрюля под потолком у нас вместо часов.",
	"Каждый день проверяю ящик. На почте сказали, извещение вот-вот принесут.",
	"Утром потерялся ключ от сарая. Вся семья подозрительно смотрит на кота.",
	"Собралась целая прихожая вещей для родни, а доехать всё некогда.",
	"В списке на ремонт перепутали номер дома. Соседи напротив пока довольны.",
]
const TIES := {
	"rita": "С утра фудкорт, вечером опять фудкорт. Если принесёшь судок обратно, уже считай, что помог.",
	"sanya": "У меня рейс с утра. Тёма, если снова понадобятся ключи, напомни сначала, куда делись прошлые.",
	"timur": "После закрытия киоска сверяю кассу. Как-то раз вся недостача нашлась в кармане фартука.",
	"valentina": "Ты мне только скажи по-человечески, на сколько приборов накрывать. Я и на тебя положу.",
	"driver_kostya": "Я перед сменой два круга вокруг машины даю. На втором обычно замечаю пассажира.",
	"lekha": "Сумка у меня лёгкая. Тяжёлое начинается, когда надо делить заработанное.",
	"zhenya": "К утру в теплицах всё должно быть полито. Срезанные цветы до вечера в воду поставь.",
	"olya": "Сначала разбираю заявки на зал. Потом звоню тем, кто написал «без ограничений по гостям».",
	"lida": "После смены у меня два правила. Никакой посуды и разговоров про сдачу.",
	"petrovich": "В гараже у меня порядок. На каждом ключе бирка. На бирке написано «этот».",
	"mikhailych": "Ветер к вечеру меняется. Воду из окна видно, а волну лучше сходить проверить.",
}
var street
var game
var friday
var circle: Circle
var speaker := ""
var place := ""
var indoors := false
var kind := ""
var beat := ""
var destination := ""
var _page := 0


func _init(walks, residents: Circle) -> void:
	street = walks
	game = street.game
	friday = street.friday
	circle = residents


func _now() -> int:
	return int(friday.absolute_minute)


func _profile() -> Dictionary:
	return circle.people.current_profile(speaker)


func _memory() -> Dictionary:
	return circle.contacts.street.get(speaker, {})


func _person(id: String) -> String:
	return str(circle.people.current_profile(id).get("name", "Сосед"))


func _bad_terms() -> bool:
	return (circle.angry(speaker) or friday.conflict.state.get("remembered_by", {}).has(speaker)
		or friday.campaign.reputation.denied_greeting(_profile().settlement, speaker))


func _habit() -> int:
	return maxi(0, Population.HABITS.find(_profile().get("habit", "")))


func _voice() -> String:
	return street._local_voice(speaker)


func _say(panel: String, words: String, rows: Array, gesture := "", expression := "curious") -> void:
	var name := _person(speaker)
	var actor: Node3D
	if indoors:
		game._open("neighbor", str(_profile().address), name, words, rows)
		if street._is_host(speaker):
			actor = friday.region.home_resident.speaker(name)
	else:
		game._open("street_" + panel, "НА УЛИЦЕ", name, words, rows)
		if street.actors.has(speaker):
			actor = street.actors[speaker].actor
	if is_instance_valid(actor):
		if not gesture.is_empty():
			actor.call("gesture", gesture)
		actor.call("speaking", clampf(words.length() * .042, 1.3, 4.8), expression)


func open(id: String, at: String, trip := {}, home := false) -> bool:
	if id == "hero" or not circle.people.people.has(id) or street._unavailable(id):
		return false
	indoors = home
	speaker = id
	place = at
	kind = str(trip.get("kind", "home"))
	beat = str(trip.get("beat", ""))
	destination = str(trip.get("destination", ""))
	var first := circle.introduce(id, at, _now())
	var memory := _memory()
	memory.last_place = place
	memory.last_visit = _now()
	if home:
		memory.address_known = true
	elif street.actors.has(id):
		street.actors[id].actor.set_meta("familiar", true)
	street.dismiss_bubble()
	_conversation(first, true)
	game._save()
	return true


func _business() -> String:
	var person := _profile()
	if indoors:
		if TIES.has(speaker):
			return TIES[speaker]
		if person.settlement == "forest":
			return str(person.past)
		if street._is_host(speaker):
			return "Чай наливай, я пока расскажу. " + str(circle.project(speaker).line)
		return "Я дома. %s" % circle.project(speaker).line
	if kind == "regular" and Destinations.REGULARS.has(speaker):
		return Destinations.REGULARS[speaker][6]
	if _task() == "change":
		return "В чеке вроде всё на месте, а в ладони как будто меньше. Глянешь?"
	if _task() == "package":
		return "Бечёвка соскочила. Сейчас вся посуда пойдёт по тротуару."
	var kin: String = person.acquaintances.front() if not person.acquaintances.is_empty() else ""
	var first := _person(kin).get_slice(" ", 0)
	match kind:
		"night":
			return "До %s ещё дойдём. А там надо решить, кто из нас помнит дорогу обратно." % destination
		"early":
			return "Иду за первым хлебом. Пока все спят, мне достаются обе горбушки."
		"patrol":
			return "Я на обходе. До %s и обратно." % destination
		"to_work":
			return "У меня смена с %02d:00. Пока дойду до %s, опять впритык." % [int(person.job_start / 60), destination]
		"work_errand":
			return "На работе отпустили на десять минут. За это время разве что до %s успею." % destination
		"off_shift":
			return "Всё, смена кончилась. Дойду до %s и домой." % destination
		"market":
			return "Иду за покупками. В списке четыре строчки, а сумку уже двумя руками держать надо."
		"visit":
			return "Меня ждёт %s. Если не дойду до %s вовремя, опять весь вечер слушать про пунктуальность." % [first, destination]
		"forest":
			return str(person.past)
	return "Автобус по расписанию через пять минут. По опыту он ушёл две минуты назад."


func _memory_line() -> String:
	var memory := _memory()
	var active: Dictionary = circle.state.active
	if active.get("recipient") == speaker:
		return "Про деньги уже звонили. %s ждёт, чтобы мы сверили сумму. Конверт при тебе?" % _person(active.owner)
	if active.get("owner") == speaker:
		return "Там %d ₽, не забудь. %s ждёт твоего звонка в дверь." % [active.amount, _person(active.recipient)]
	var repair := circle.repair_for(speaker)
	if not repair.is_empty():
		return "Так и не сошлись на %d ₽. Знаешь, кому пришлось объясняться?" % int(repair.balance)
	var history: Dictionary = circle.state.history.get(speaker, {})
	if not history.is_empty():
		if history.has("refunded"):
			return "Перевод пришёл. Спасибо, что закрыл вопрос с конвертом."
		if history.has("repaired"):
			return "Деньги дошли, это да. В следующий раз сама отнесу." if Wardrobe.is_woman(_profile()) else "Деньги дошли, это да. В следующий раз сам отнесу."
		if history.outcome == "delivered":
			return "За тот конверт спасибо. Если вечером некуда будет податься, постучи ко мне."
		return "Мы тогда по телефону всё сверили. Ты оставил себе %d ₽." % int(history.balance)
	if memory.has("kiosk_wage"):
		var wage: Dictionary = game.dinner.state.contracts.get(memory.kiosk_wage, {})
		return "За смену в киоске до сих пор жду денег." if str(wage.get("closed","")).is_empty() else "За смену ты всё вернул. А пустую кассу я всё равно помню."
	if memory.has("road_bump"):
		return "Куртку твою можно не показывать. Я тебя даже по звуку бампера узнаю."
	if memory.get("roadside_word", "") == "done":
		return "Помню, как ты у дороги выручил. Долг за мной."
	if memory.get("roadside_word", "") == "broken":
		return "Ты у дороги обещал вернуться. До сих пор жду."
	var news := circle.fact(speaker, _now())
	if news.is_empty():
		return ""
	if news.direct:
		if news.event.kind in ["street_fare", "street_phone"]:
			return "Спасибо за проезд. На тот автобус как раз хватило." if news.event.kind == "street_fare" else "Помнишь, ты дал позвонить? Дома как раз волновались."
		if news.event.kind == "street_change":
			return "Ту десятку мне на кассе вернули. Хорошо, что сверили чек."
		if news.event.kind == "street_miscalculation":
			return "В магазине потом вместе пересчитали. Нам с тобой на двоих калькулятор нужен."
		if news.event.kind == "street_package":
			return "Помнишь ту коробку? Ни одной чашки не разбилось, спасибо."
		if str(news.line).begins_with("Артём "):
			return "Помню, как было. Ты " + str(news.line).trim_prefix("Артём ")
		return "Помню, как было. " + str(news.line)
	return "До меня тут дошло кое-что. «%s»" % str(news.line)


func _conversation(first := false, say_hello := false) -> void:
	var person := _profile()
	var memory := _memory()
	var greeting: String = HELLO[_habit()][0 if first else 1]
	if not indoors and kind == "regular" and Destinations.REGULARS.has(speaker):
		greeting = Destinations.REGULARS[speaker][5]
	if first:
		var recommendation := circle.contacts.received(speaker)
		if not recommendation.is_empty() or circle.contacts.heard_trouble(speaker, _now()):
			greeting = circle.contacts.visit_line(speaker, true, _now())
	var line := _memory_line()
	if line.is_empty():
		line = _business()
	if not first and int(memory.get("visits", 0)) > 2 and not indoors:
		greeting = ["О, знакомые всё лица.", "Что на этот раз, Тёма?", "Уже можно часы по тебе сверять."][int(memory.visits) % 3]
	if street._is_host(speaker):
		greeting = "Ну как, устроился? Сахар рядом с чайником."
	elif indoors and posmod(_now(), Circle.DAY) >= 22 * 60:
		greeting = "Потише, а? Тут кое-кто уже спит."
	elif not indoors and game.raining and not game.snow_season:
		greeting = "Стань под козырёк, вон как льёт."
	var debt: Dictionary = street._debt(speaker)
	var pose := "nod"
	var mood := "curious"
	if _bad_terms():
		greeting = "За два шага, Артём. Отсюда тоже слышно."
		if memory.get("fought", false) or friday.conflict.state.get("remembered_by", {}).has(speaker):
			line = "Прошлый разговор я хорошо помню. Ещё один такой мне не нужен."
		mood = "anger"
		pose = "guard"
	elif friday.hygiene.refuses_credit():
		greeting = "Подожди там, пожалуйста."
		line = "Голова кругом от твоего запаха. Когда помоешься, договорим."
		mood = "scent"
		pose = "recoil_scent"
	elif float(friday.hygiene.body.intoxication) >= 45.0:
		greeting = "Присядь, Артём."
		line = "Тебя качает. Про деньги поговорим на трезвую голову."
		mood = "drunk"
		pose = "shake"
	elif circle.trust(speaker) >= 3 and debt.is_empty():
		mood = "kind"
		pose = "wave"
	if not debt.is_empty():
		line += "\nМои %d ₽ при тебе? Мы договаривались на %s." % [debt.amount, friday._deadline(int(debt.due))]
	var rows := []
	_commitment_rows(rows, speaker)
	var comfortable := mood in ["kind", "curious"]
	if not debt.is_empty():
		rows.append(["Вернуть %d ₽ лично" % int(debt.amount), _repay.bind(str(debt.id))])
	if comfortable:
		if (not indoors and not person.get("patrol", false)
			and int(memory.get("last_help", -1)) != floori(float(_now()) / Circle.DAY)):
			match _task():
				"change":
					rows.append(["Сверить сдачу по чеку", _receipt])
				"package":
					rows.append(["Поддержать коробку", _help.bind(false, "package")])
				"fare":
					rows.append(["Помочь с проездом · 40 ₽", _help.bind(true)])
				_:
					rows.append(["Дать телефон для звонка", _help.bind(false)])
		if not circle.offer(speaker, _now()).is_empty():
			rows.append(["Что за конверт?", _offer])
		if kind == "regular":
			rows.append(["Куда тут сходить?", _local])
		rows.append(["Спросить, чем живёт", _about])
	if not circle.fact(speaker, _now()).is_empty() and mood not in ["scent", "drunk"]:
		rows.append(["Что обо мне говорят?", _news])
	if debt.is_empty() and not TIES.has(speaker):
		rows.append(["Попросить 500 ₽ на два дня", _borrow.bind(500)])
		if comfortable:
			var limit := circle.credit_limit(speaker, _now())
			if limit > 500:
				rows.append(["Попросить %d ₽ по знакомству" % limit, _borrow.bind(limit)])
	rows.append(["До встречи", game._close])
	if not indoors and friday.conflict != null and not memory.get("fought", false):
		rows.append(["Спровоцировать ссору", street._start_conflict.bind(speaker)])
	if say_hello:
		if mood != "curious":
			game.sound.speak("neighbor_%s_%s" % [mood, _voice()])
		else:
			var cue := str({"to_work":"work","work_errand":"work","off_shift":"home","visit":"visit","home":"home"}.get(kind, "street"))
			game.sound.speak("walk_%s_%s" % [_voice(), "debt" if not debt.is_empty() else cue])
	_say("talk", greeting + "\n" + line, rows, pose, mood)


func _about() -> void:
	var p := _profile()
	var memory := _memory()
	memory.biography = true
	var people := PackedStringArray()
	for other: String in p.acquaintances.slice(0, 2):
		if other != "hero":
			people.append(_person(other))
	var details := str(TIES.get(speaker, circle.project(speaker).line))
	if Destinations.REGULARS.has(speaker):
		details = Destinations.REGULARS[speaker][6]
	if p.settlement == "forest":
		details = str(p.past)
	var lines := [details, str(ABOUT[_habit()]), "Смена %02d:%02d–%02d:%02d · %s" % [
		int(p.job_start / 60), int(p.job_start) % 60, int(p.job_end / 60), int(p.job_end) % 60, p.job]]
	if not people.is_empty():
		lines.append("Часто видится с соседями · " + ", ".join(people))
	var rows := [["А что здесь за район?", _local], ["Назад к разговору", _conversation]]
	if p.past in Population.SHARED_PAST:
		rows.push_front(["Давно вы тут живёте?", _family])
	if circle.trust(speaker) >= 3 and not _bad_terms():
		lines.append("Будешь рядом, загляни. " + str(p.address))
		memory.address_known = true
	rows.append(["До встречи", game._close])
	game._save()
	_say("story", "\n".join(lines), rows, "shrug", "kind")


func _family() -> void:
	var p := _profile()
	var story := Population.SHARED_PAST.find(p.past)
	var worry := Population.CONCERNS.find(p.concern)
	if story < 0:
		_about()
		return
	var lines := [str(STORIES[story])]
	if worry >= 0:
		lines.append(str(WORRIES[worry]))
	var rows := []
	if indoors:
		for id: String in circle.people.homes[p.home_id].residents:
			if id != speaker and street.at_door(id, p.home_id):
				rows.append(["Позвать · " + _person(id), friday.region._knock.bind(str(p.home_id), id)])
	rows.append(["Назад к разговору", _conversation])
	rows.append(["До встречи", game._close])
	_say("story", "\n\n".join(lines), rows, "nod", "kind")


func _local() -> void:
	var district := Destinations.settlement(_profile(), beat)
	var location := str({"plyos":"ples", "tumannyi_log":"log"}.get(district, district))
	if not LOCAL.data.has(location):
		location = "village"
	var voice := _voice()
	var line := str(LOCAL.data[location][0 if voice in ["aidar", "baya"] else 1])
	game.sound.speak("neighbor_%s_%s" % [location, voice])
	var guide := circle.contacts.local_line(district)
	var rows := []
	var directions := ""
	if district == "brod":
		# The temporary street marker yields to the current story goal
		# as soon as Artyom reaches the recommended address.
		var options: Array = {
			"park": ["ferris", "fairground", "river_camp"], "fair": ["kickpark", "food_court"],
			"yard": ["office", "kickpark", "brod_market"], "quay": ["brod_sunbridge", "brod_lemonade"],
			"hill": ["brod_overlook", "brod_zarechye", "brod_lemonade"],
			"market": ["kickpark", "brod_sunbridge", "brod_plaza"],
		}.get(beat, ["brod_overlook", "fairground", "brod_night", "ferris"])
		for key: String in options:
			var target: Vector3 = friday._street_point(key)
			if not target.is_finite() or game.player.position.distance_squared_to(target) < 144.:
				continue
			var title := str(friday.OpenWorld.BROD_MAP[key][0])
			rows.append(["Покажи на карте · " + title, friday._street_pin.bind(key)])
			if rows.size() == 2:
				break
	elif friday.region != null:
		var venues = friday.region.venues
		var open := []
		for key: String in venues.records:
			if venues.records[key].settlement_id != district or not venues.schedule.is_open(key, _now()):
				continue
			if venues.address(key).is_finite():
				open.append(key)
		if not open.is_empty():
			var pick: String = open[posmod(hash(speaker.hash()) + Destinations.day_of(_now()), open.size())]
			var desc: Dictionary = venues.schedule.description(pick, _now())
			directions = "\n\nСейчас открыто · %s · %s" % [desc.name, desc.hours]
			rows.append(["Покажи на карте · " + str(desc.name), friday.region._pin_venue.bind(pick)])
	rows.append(["Назад к разговору", _conversation])
	rows.append(["До встречи", game._close])
	_say("story", line + ("\n\n" + guide if not guide.is_empty() else "") + directions, rows, "point")


func _news() -> void:
	var current := circle.fact(speaker, _now())
	if current.is_empty():
		_conversation()
		return
	var rows := []
	if not _bad_terms():
		for id: String in _profile().acquaintances:
			if id in ["hero", current.source] or not circle.people.people.has(id):
				continue
			rows.append(["Расскажи об этом · %s" % _person(id), _pass_word.bind(id, int(current.event.id))])
			break
	rows.append(["Назад к разговору", _conversation])
	rows.append(["До встречи", game._close])
	_say("news", circle.source_line(current), rows, "shrug")


func _pass_word(receiver: String, event: int) -> void:
	var shared := circle.people.share(speaker, receiver, _now(), event)
	var text := "Уже обсуждали. Давать второй раз один и тот же концерт не стану."
	if shared:
		circle.people.record_meeting(speaker, receiver, place, _now(), "call")
		text = "Отправляю голосовое. Слушай сам, я от себя ни слова не добавлю."
		game._save()
	_say("news", text, [["Назад к разговору", _conversation], ["До встречи", game._close]], "nod")


func _task() -> String:
	if indoors or not street.actors.has(speaker):
		return ""
	if int(_memory().get("last_help", -1)) == floori(float(_now()) / Circle.DAY):
		return ""
	var item := str(street.actors[speaker].actor.get("_prop_kind"))
	if item == "receipt":
		return "change"
	if item == "parcel":
		return "package"
	return "fare" if kind in ["bus", "to_work", "off_shift"] else "phone"


func _receipt() -> void:
	var bill := circle.bill(speaker, _now())
	var text := "Чай за %d ₽ и хлеб за %d ₽. Плачу пятисоткой, в руке %d ₽. Сколько должны были дать?" % [
		bill.tea, bill.bread, int(bill.change) - 10]
	var rows := []
	for amount: int in bill.choices:
		rows.append(["Сдача · %d ₽" % amount, _help.bind(false, "change", amount)])
	rows.append(["Погоди, мне нужно подумать", _conversation])
	_say("change", text, rows, "give")


func _help(bus: bool, task := "phone", answer := 0) -> void:
	if not circle.help(speaker, bus, place, _now(), task, answer):
		game.hud.message("На проезд не хватает." if bus else "Уже договорились.")
		return
	var reply := "Как раз на билет. А то уже прикидываю, как пешком обогнать автобус." if bus else "Алло, это я. Да, с чужого. Нет, покупать ничего не надо! Просто телефон сел."
	if task == "change":
		var exact := int(circle.bill(speaker, _now()).change)
		if answer != exact:
			game._save()
			_say("help", "Погоди, у тебя тоже не сходится. В чеке написано %d ₽! Пойду обратно на кассу." % exact,
				[["Продолжить разговор", _conversation], ["До встречи", game._close]], "shake")
			return
		reply = "Точно, десятки не хватает! Вернусь за ней. Спасибо."
	elif task == "package":
		game.player.visual.call("gesture", "receive")
		reply = "Вот так и держи. Теперь два узла и ещё один для верности. Спасибо, тут целый сервиз."
	else:
		game.player.visual.call("gesture", "give")
	var rows := []
	if not circle.offer(speaker, _now()).is_empty():
		reply += "\n\nСлушай, ты ведь по городу ходишь? Есть ещё одна просьба."
		rows.append(["Что за просьба?", _offer])
	rows.append(["Продолжить разговор", _conversation])
	rows.append(["До встречи", game._close])
	game._save()
	_say("help", reply, rows, "receive", "kind")


func _borrow(amount: int) -> void:
	var answer := ""
	var blocked := true
	if not street._debt(speaker).is_empty():
		answer = "Сначала рассчитаемся за прошлый раз."
	elif friday.hygiene.refuses_credit():
		answer = "В душ, Артём. Об остальном поговорим потом."
	elif float(friday.hygiene.body.intoxication) >= 45.0:
		answer = "Завтра всё равно не вспомнишь. Приходи трезвым."
	elif _bad_terms():
		answer = "Мне однажды хватило твоего слова. Больше денег не дам."
	else:
		answer = circle.refusal(speaker, _now())
		if answer.is_empty():
			var key := circle.issue(speaker, amount, place, _now())
			if key.is_empty():
				answer = "Столько сейчас не получится."
			else:
				blocked = false
				var debt: Dictionary = game.dinner.state.contracts[key]
				friday.phone.advance(_now())
				var pos: Vector3 = game.player.global_position
				friday.phone.remember_where(speaker, place, speaker, "last_seen", [pos.x, pos.y, pos.z])
				answer = "Держи %d ₽. Срок — %s. Запиши, где живу.\n%s." % [amount,
					friday._deadline(int(debt.due)), _profile().address]
				game.sound.cue("earn")
	game._save()
	_say("credit", answer, [["Продолжить разговор", _conversation], ["До встречи", game._close]],
		"shake" if blocked else "give", "curious" if blocked else "kind")


func _repay(contract: String) -> void:
	var debt: Dictionary = street._debt(speaker)
	if debt.get("id") != contract:
		_conversation()
		return
	var paid: int = friday.campaign.ledger.repay(contract, "hero", int(debt.amount), _now())
	if paid > 0:
		friday.phone.advance(_now())
		circle.check_clock(_now())
		game._save()
	var line := "Пересчитай ещё раз. Тут не хватает."
	if paid > 0:
		line = "Наконец-то. Деньги на месте. За ожидание спасибо не скажу." if debt.overdue else "И ведь вовремя! Зря про тебя всякое говорят."
	_say("credit", line, [["До встречи", game._close]], "receive" if paid > 0 else "shake")


func _offer() -> void:
	var job := circle.offer(speaker, _now())
	if job.is_empty():
		_conversation()
		return
	var plan := circle.project(speaker)
	var text := "%s\n\n%s ждёт %d ₽ %s. Тебе сразу %d ₽ за дорогу. Предупрежу по телефону, чтобы дома ждали.\n%s · до %s." % [
		plan.ask, _person(job.recipient), job.amount, job.purpose, job.fee,
		circle.people.people[job.recipient].address, friday._deadline(job.due)]
	_say("offer", text, [
		["Взять конверт · %d ₽" % (int(job.amount) + int(job.fee)), _accept.bind(str(job.recipient))],
		["Сегодня не по пути", _conversation], ["До встречи", game._close]], "point")


func _accept(recipient: String) -> void:
	if not circle.accept(speaker, recipient, _now()):
		_conversation()
		return
	_memory().address_known = true
	_pin(recipient, false)
	var job: Dictionary = circle.state.active
	game.sound.cue("earn")
	game._save()
	_say("offer", "Договорились. Здесь твои %d ₽ и ещё %d ₽ на передачу. Отдельно их держи, ты же себя знаешь.\n\nАдрес в Чёртофоне, раздел «Соседи и обещания»." % [
		job.fee, job.amount], [["К получателю", game._close]], "give", "kind")


func _commitment_rows(rows: Array, id: String) -> void:
	var active: Dictionary = circle.state.active
	if active.get("recipient") == id:
		rows.append(["Передать конверт · %d ₽" % int(active.amount), _handover])
	elif active.get("owner") == id:
		rows.append(["Уточнить адрес", _goal.bind(active)])
	var owed := circle.repair_for(id)
	if not owed.is_empty():
		rows.append(["Возместить %d ₽" % int(owed.balance), _repair])


func commitment(id: String, home_id: String) -> Array:
	var rows := []
	var active: Dictionary = circle.state.active
	if active.get("recipient") == id:
		rows.append(["Передать конверт · %d ₽" % int(active.amount), _answer_door.bind(id, home_id)])
	var owed := circle.repair_for(id)
	if not owed.is_empty():
		rows.append(["Донести %d ₽" % int(owed.balance), _answer_door.bind(id, home_id)])
	return rows


func _answer_door(id: String, home_id: String) -> void:
	if not street.at_door(id, home_id):
		game._close()
		return
	indoors = true
	place = home_id
	speaker = id
	circle.introduce(id, place, _now())
	_memory().address_known = true
	if circle.state.active.get("recipient") == id:
		_handover()
	else:
		_repair()


func _handover() -> void:
	var job: Dictionary = circle.state.active
	if job.get("recipient") != speaker:
		_conversation()
		return
	var short := circle.quote(job, "short")
	var line := "А вот и конверт. На связи %s, сейчас включу громкую." % _person(job.owner)
	if street._unavailable(job.owner):
		line = "А вот и конверт. У меня всё записано."
	line += "\n\nДоговорились на %d ₽ %s. Давай пересчитаем вместе." % [int(job.amount), job.purpose]
	_say("envelope", line, [
		["Отдать все %d ₽" % job.amount, _deliver.bind("delivered")],
		["Удержать «комиссию» · %d ₽" % (int(job.amount) - short), _deliver.bind("short")],
		["Сказать, что конверт был пуст", _deliver.bind("kept")],
		["Я ещё вернусь", game._close]], "receive")


func _deliver(choice: String) -> void:
	var job: Dictionary = circle.state.active
	if job.is_empty() or job.recipient != speaker:
		game._close()
		return
	if not circle.deliver(speaker, choice, _now()):
		_say("envelope", "Здесь меньше, чем договаривались. Зайди, когда соберёшь всю сумму.",
			[["Я ещё вернусь", game._close]], "shake")
		return
	var honest := choice == "delivered"
	var plan := circle.project(job.owner)
	var answer := str(plan.thanks) if honest else str(plan.caught)
	if honest:
		_unpin(speaker)
		if not street._unavailable(job.owner):
			answer += "\n\nНа том конце провода тоже рады. %s теперь больше тебе доверяет." % _person(job.owner)
	elif street._unavailable(job.owner):
		answer += "\n\nТы ещё %d ₽ должен. Принеси при следующей встрече." % job.balance
	else:
		answer += "\n\nНа громкой связи всё слышно. %s и %s запомнили обман. Возместить %d ₽ можно при следующей встрече." % [
			_person(job.owner), _person(speaker), job.balance]
	game._save()
	_say("envelope", answer, [["До встречи", game._close]],
		"nod" if honest else "shake", "kind" if honest else "anger")


func _repair() -> void:
	if not circle.repair(speaker, _now()):
		_say("envelope", "Не сходится. Приходи с остатком.", [["В другой раз", game._close]], "shake")
		return
	_unpin(speaker)
	game._save()
	_say("envelope", "Теперь квиты. И соседям скажу, что ты рассчитался. Но чужие деньги в руки тебе я больше не дам.",
		[["До встречи", game._close]], "nod")


func _pin(id: String, close := true) -> void:
	var region = friday.region
	if region == null:
		return
	var person := circle.people.current_profile(id)
	if person.is_empty() or not region.regions.home(str(person.home_id)).is_finite():
		game.hud.message("Адрес пока недоступен.")
		return
	region.state.person_destination = {"home": person.home_id, "name": person.name, "neighbor": id}
	if close:
		game._close()
		game.hud.message("Отмечено · " + str(person.address))
		game._save()


func _unpin(id: String) -> void:
	if friday.region != null and friday.region.state.get("person_destination", {}).get("neighbor") == id:
		friday.region.state.erase("person_destination")


func priority(id: String) -> int:
	if circle.state.active.get("recipient") == id or not circle.repair_for(id).is_empty():
		return 4
	if not street._debt(id).is_empty():
		return 3
	if friday.region != null and friday.region.state.get("person_destination", {}).get("neighbor") == id:
		return 2
	return 1 if circle.met(id) else 0


func directory(page := 0) -> void:
	if circle.check_clock(_now()):
		game._save()
	var people := []
	for id: String in circle.contacts.street:
		if circle.met(id) and circle.people.people.has(id) and id != "hero":
			people.append(id)
	people.sort_custom(func(a: String, b: String) -> bool:
		var left: Dictionary = circle.contacts.street[a]
		var right: Dictionary = circle.contacts.street[b]
		return int(left.get("last_visit", left.met)) > int(right.get("last_visit", right.met)))
	var pages := maxi(1, ceili(float(people.size()) / PAGE))
	_page = clampi(page, 0, pages - 1)
	var rows := []
	var active: Dictionary = circle.state.active
	var text := "Подойди к прохожему и нажми E. Здесь появятся знакомые, обещания и адреса, которые тебе оставили."
	if not active.is_empty():
		text = "Конверт «%s» · %d ₽ %s.\n%s ждёт до %s." % [
			active.title, active.amount, active.purpose, _person(active.recipient), friday._deadline(active.due)]
		if circle.condition(active.recipient) == "deceased":
			text = "Конверт «%s». Получатель умер. Верни аванс на счёт отправителя." % active.title
			rows.append(["Конверт · возврат", _goal.bind(active)])
		else:
			rows.append(["Конверт · адрес получателя", _goal.bind(active)])
	elif not people.is_empty():
		text = "Знакомых в записной книжке · %d. Страница %d из %d." % [people.size(), _page+1, pages]
	var owed := _unfinished()
	if not owed.is_empty():
		rows.append(["Вернуть недостачу · %d" % owed.size(), _balances.bind(0)])
	for id: String in people.slice(_page * PAGE, (_page + 1) * PAGE):
		rows.append(["%s · %s" % [_person(id), _status(id)], _contact.bind(id)])
	if _page > 0:
		rows.append(["Назад", directory.bind(_page - 1)])
	if _page < pages - 1:
		rows.append(["Ещё знакомые", directory.bind(_page + 1)])
	rows.append(["В телефон", game._phone])
	game._open("neighbors", "ЧЁРТОФОН", "Соседи и обещания", text, rows)


func _unfinished() -> Array:
	var owed := []
	for job: Dictionary in circle.state.history.values():
		if int(job.balance) > 0:
			owed.append(job)
	return owed


func _balances(page: int) -> void:
	var owed := _unfinished()
	var rows := []
	for job: Dictionary in owed.slice(page * PAGE, (page + 1) * PAGE):
		rows.append(["%s · %d ₽" % [_person(job.recipient), job.balance], _goal.bind(job)])
	if page > 0:
		rows.append(["Назад", _balances.bind(page - 1)])
	if (page + 1) * PAGE < owed.size():
		rows.append(["Ещё", _balances.bind(page + 1)])
	rows.append(["К знакомым", directory.bind(_page)])
	game._open("neighbor_balances", "ЧЁРТОФОН", "Недостача",
		"Отнеси деньги получателю. Он сообщит отправителю, что вы рассчитались.", rows)


func _goal(job: Dictionary) -> void:
	var recipient := str(job.recipient)
	var amount := int(job.get("balance", job.amount))
	if circle.condition(recipient) == "deceased":
		if not job.has("outcome"):
			amount += int(job.fee)
		game._open("neighbor_goal", "СОСЕДИ   /   " + str(job.title).to_upper(), _person(recipient),
			"Получатель умер. Деньги можно вернуть на счёт отправителя.\n%s · %d ₽" % [_person(job.owner), amount],
			[["Вернуть %d ₽" % amount, _refund.bind(recipient)], ["К знакомым", directory.bind(_page)],
			["Убрать телефон", game._close]])
		return
	var text := "%s\n%d ₽ %s · отправитель %s." % [
		circle.people.people[recipient].address, amount, job.purpose, _person(job.owner)]
	if circle.condition(recipient) == "unconscious":
		text += "\nПолучатель пока не в состоянии ответить на звонок. Загляни позже."
	if not job.has("outcome"):
		text += "\nСрок · %s. Если днём никого нет, загляни после 23:30." % friday._deadline(job.due)
	game._open("neighbor_goal", "СОСЕДИ   /   " + str(job.title).to_upper(), _person(recipient), text, [
		["Показать дорогу", _pin.bind(recipient)], ["К знакомым", directory.bind(_page)],
		["Убрать телефон", game._close]])


func _refund(id: String) -> void:
	if not circle.refund(id, _now()):
		game.hud.message("Для возврата не хватает денег.")
		return
	_unpin(id)
	game._save()
	directory(_page)
	game.hud.message("Деньги вернулись на счёт отправителя.")


func _status(id: String) -> String:
	if circle.condition(id) == "deceased":
		return "нет в живых"
	if circle.condition(id) == "unconscious":
		return "не на связи"
	var debt: Dictionary = street._debt(id)
	if not debt.is_empty():
		return "ждёт %d ₽" % int(debt.amount)
	if circle.angry(id):
		return "помнит обиду"
	if circle.trust(id) >= 12:
		return "доверяет"
	if circle.trust(id) >= 3:
		return "на твоей стороне"
	return "знакомы"


func _contact(id: String) -> void:
	var p := circle.people.current_profile(id)
	var note: Dictionary = circle.contacts.street[id]
	var rows := []
	var text := "Первая встреча · %s. %s." % [friday._deadline(int(note.met)), _status(id).capitalize()]
	var news := circle.fact(id, _now())
	if not news.is_empty():
		text += "\n" + circle.source_line(news)
	if note.get("biography", false):
		text += "\n%s · %s %s" % [p.job, p.habit, p.limit]
		if not str(p.concern).is_empty():
			text += "\n" + str(p.concern)
	if note.get("address_known", false):
		text += "\n" + str(p.address)
		if friday.region != null and circle.condition(id) != "deceased":
			rows.append(["Показать дорогу к дому", _pin.bind(id)])
	if not street._debt(id).is_empty():
		rows.append(["Долги и сроки", friday._debts.bind(0)])
	rows.append(["К знакомым", directory.bind(_page)])
	rows.append(["В телефон", game._phone])
	game._open("neighbor_contact", "ЗАПИСНАЯ КНИЖКА", str(p.name), text, rows)
