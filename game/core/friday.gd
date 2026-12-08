extends Node

const Campaign := preload("res://sim/campaign.gd")
const Places := preload("res://world/friday_places.gd")
const Ledger := preload("res://sim/ledger.gd")
const Routine := preload("res://sim/routine.gd")
const Population := preload("res://sim/population.gd")
const FirstWeek := preload("res://sim/first_week.gd")
const Phone := preload("res://sim/phone_calls.gd")
const OpenWorld := preload("res://core/open_world.gd")

const BUILDINGS := {
	"home": "Садовая, 12",
	"office": "Подстанция скорой",
	"club": "Полночь",
}

var game
var active := false
var campaign: Campaign
var hygiene: Routine
var population: Population
var week: FirstWeek
var phone: Phone
var ringing := ""
var ring_cd := 0.0
var rooms: Places
var region: OpenWorld
var cast := {}
var room := ""
var started := false
var absolute_minute := float(Campaign.FIRST_MORNING)
var read_minute := -1
var intro_shown := false


func _init(owner: Node) -> void:
	game = owner


func enter(new_campaign: bool, snapshot: Dictionary = {}) -> void:
	active = new_campaign
	if is_instance_valid(region):
		region.queue_free()
		region = null
	if not active:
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
	phone = Phone.new(game.dinner.state)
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
	if not snapshot.is_empty() and not room.is_empty() and game.player.position.z > -10000.0:
		game.player.position.z -= 14000.0
	if snapshot.is_empty():
		game.player.position = rooms.spawn("home")
		game.player.heading = 0.0
		game.minutes = Campaign.FIRST_MORNING
		game.hud.message("Телефон на столе. Начальник ждёт на подстанции.")
	_sync_world()
	_step_clock()
	if campaign.progress.intro == "passed":
		_start_region()


func snapshot() -> Dictionary:
	return {
		"campaign_mode": active, "absolute_minute": absolute_minute, "left_home": started,
		"room": room, "intro_shown": intro_shown,
	}


func advance(delta: float) -> void:
	if started:
		absolute_minute += delta * 1.6
	game.minutes = fposmod(absolute_minute, 1440.0)
	_step_clock()
	if region != null:
		region.update(delta)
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


func _step_clock() -> void:
	var minute := int(absolute_minute)
	if minute == read_minute:
		return
	read_minute = minute
	var calls: int = campaign.progress.calls.size()
	campaign.advance(minute)
	week.advance(minute)
	phone.advance(minute)
	var speed: Vector3 = game.player.velocity
	hygiene.advance(minute, speed.length() / 7.0)
	if campaign.progress.calls.size() > calls and game.mode == "play":
		game.hud.message("Начальник звонит. Tab — Чёртофон.")
		game.sound.ring_phone()
	if campaign.progress.intro != "active" and not intro_shown:
		intro_shown = true
		if campaign.progress.intro == "failed":
			game._open("intro_result", "СУББОТА", "Пятница начнётся сначала", campaign.intro_line(), [
				["Повторить пятницу", game._begin.bind(true)],
				["В главное меню", game._show_title],
			])
		else:
			game.sound.speak("first_week_start")
			game._open("intro_result", "СУББОТА", "Только до ломбарда", "Смены больше нет. Поешь, найди Санька у таксистов и познакомься с компанией из ТЦ.", [
				["Продолжить", _continue_week],
			])
		game._save()


func _continue_week() -> void:
	_start_region()
	game._close()
	game._save()


func _start_region() -> void:
	if is_instance_valid(region):
		return
	region = OpenWorld.new(game, self)
	add_child(region)
	region.setup()


func start_taxi_shift() -> void:
	if region != null:
		region.start_taxi()


func start_company_favor() -> void:
	if region != null:
		region.start_favor()


func target(at: Vector3) -> String:
	if not active or game.driving or game.player.seated:
		return ""
	if room.is_empty():
		for place: String in BUILDINGS:
			if game._flat_distance(at, rooms.door(place)) < 1.60:
				return "door_" + place
		if region != null:
			return region.spot()
		return ""
	if game._flat_distance(at, rooms.exit(room)) < 1.15:
		return "leave_room"
	match room:
		"home":
			if game._flat_distance(at, rooms.point(room, "phone")) < 1.48:
				return "kitchen_table"
			if game._flat_distance(at, cast.valentina.position) < 1.50:
				return "mother"
			if game._flat_distance(at, rooms.point(room, "fridge")) < 1.50:
				return "household"
		"office":
			if game._flat_distance(at, cast.boss.position) < 1.95:
				return "chief"
			if game._flat_distance(at, rooms.point(room, "cooler")) < 1.50:
				return "cooler"
		"club":
			if game._flat_distance(at, cast.olya.position) < 1.95:
				return "olya"
			if game._flat_distance(at, rooms.point(room, "dance")) < 1.7:
				return "dance"
	return ""


func building_title() -> String:
	return str(BUILDINGS.get(room, ""))


func marker() -> Dictionary:
	if not room.is_empty():
		match room:
			"home":
				return {"name": "Выход", "at": rooms.exit(room)} if not started else {}
			"office":
				return {"name": "Начальник", "at": cast.boss.position}
			"club":
				return {"name": "Оля", "at": cast.olya.position}
	if bool(campaign.progress.employed):
		return {"name": "Подстанция скорой", "at": rooms.door("office")}
	if campaign.progress.intro == "active" and campaign.intro_requirements().values().count(true) == 3:
		return {"name": "Дом", "at": rooms.door("home")}
	if region != null:
		var task := region.marker()
		if not task.is_empty():
			return task
		return {"name": "Фудкорт ТЦ", "at": region.point("food_court")}
	return {}


func prompt(id: String) -> String:
	if id.begins_with("door_"):
		return "E   ·   Войти"
	if region != null and room.is_empty():
		var hint := region.prompt(id)
		if not hint.is_empty():
			return hint
	return {
		"leave_room": "E   ·   Выйти", "kitchen_table": "E   ·   Стол и телефон",
		"mother": "E   ·   Поговорить с мамой", "household": "E   ·   Домашние дела",
		"chief": "E   ·   Поговорить с начальником", "cooler": "E   ·   Попить воды",
		"olya": "E   ·   Поговорить с Олей", "dance": "E   ·   Выйти на танцпол",
	}.get(id, "")


func interact(id: String) -> bool:
	if not active:
		return false
	if id.begins_with("door_"):
		_change_room(id.trim_prefix("door_"), true)
		return true
	match id:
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
			game.hud.message("Вода с лёгким привкусом канистры.")
			game.sound.effect("plate")
		"olya":
			_club()
		"dance":
			if region != null:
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
	var rows := [["Кому должен", _debts.bind(0)]]
	if region != null:
		rows.append(["Карта региона", region.map])
		rows.append(["Карта кредиторов", region.map.bind(true)])
		rows.append(["Вызвать такси", region.taxi.panel])
	var call := phone.active()
	if not call.is_empty():
		rows.insert(0, ["Входящий · %s" % _contact_name(str(call.creditor), str(call.name)), _incoming])
	if campaign.progress.calls.any(func(entry: Dictionary): return entry.status == "ringing"):
		rows.append(["Ответить начальнику", _call_answer])
	return rows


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
	var place := str(entry.get("place", ""))
	var lead: Dictionary = phone.state.leads.get(entry.creditor, {})
	if place.is_empty():
		place = str(lead.get("place", ""))
	var where := str(BUILDINGS.get(place, "До получки" if place == "do_poluchki" else place))
	if where.is_empty():
		where = "Адрес не записан."
	if not active_search.is_empty():
		where += "\nКредитор пытается тебя найти."
	var rows := [["Назад к списку", _debts.bind(0)]]
	if str(entry.kind) == "contract":
		rows.insert(0, ["Погасить %d ₽" % int(entry.amount), _pay_debt.bind(str(entry.id), int(entry.amount))])
	game._open("debt", "КОМУ ДОЛЖЕН", _contact_name(str(entry.creditor), str(entry.name)),
		"%d ₽. Срок — %s.\n%s" % [int(entry.amount), _deadline(int(entry.due)), where], rows)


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
		game.player.position = rooms.spawn(place)
		game.player.heading = 0.0
		if place == "home":
			var encounter := hygiene.home_arrival(int(absolute_minute))
			if encounter.get("status") == "caught":
				game.hud.message("Приставы застали тебя у подъезда. Долг %d ₽. Взыскано %d ₽." % [
					int(encounter.debt_at_door), int(encounter.enforced),
				])
	else:
		room = ""
		game.player.position = rooms.door(place) + Vector3(0, 0.02, 0.88)
		game.player.heading = PI
		if not started and place == "home":
			started = true
			game.hud.message("Смена началась. Подстанция за двумя дворами.")
	game.player.visual.rotation.y = game.player.heading
	if region != null and not entering:
		region.regions.follow(game.player.position, true)
	game.reset_camera = true
	game._close()
	game._save()


func _kitchen() -> void:
	game.sound.speak("chief_phone")
	game._open("kitchen_table", "САДОВАЯ, 12", "Телефон на клеёнке", "Начальник: «Сменщик на подстанции. Ты за рулём с восьми». Санёк вечером собирает своих в «До получки».", [
		["Запомнить", game._close], ["Домашние дела", _household], ["Открыть Чёртофон", game._phone],
	])


func _mother() -> void:
	game.sound.speak("mother_hello")
	game._open("mother", "САДОВАЯ, 12", "Валентина", "Обед на столе. Смену хоть доведи до конца. И куртку смени, она на табаке стоит.", [
		["Домашние дела", _household], ["Закончить разговор", game._close],
	])


func _household() -> void:
	var rows := [
		["Поесть", _home_eat], ["Принять душ", _clean.bind("shower")],
		["Почистить зубы", _clean.bind("brush")], ["Переодеться", _clean.bind("clothes")],
		["Провести время дома до 08:00", _sleep], ["Встать", game._close],
	]
	if not started:
		rows.remove_at(4)
	game._open("household", "САДОВАЯ, 12", "Дома", hygiene.phone_line(), rows)


func _clean(action: String) -> void:
	hygiene.apply(action)
	game.sound.effect("plate")
	game._save()
	_household()


func _home_eat() -> void:
	if campaign.progress.intro == "passed":
		week.eat("meal")
	game.hud.message("На кухне остался тёплый обед.")
	game._save()
	game._close()


func _sleep() -> void:
	var next := (floori((absolute_minute - 480.0) / 1440.0) + 1) * 1440 + 480
	absolute_minute = float(next)
	game._close()
	_step_clock()
	game._save()


func _chief() -> void:
	if not campaign.progress.employed:
		game.sound.speak("chief_refusal")
		game._open("chief", "ПОДСТАНЦИЯ СКОРОЙ", "Начальник", "Ты вчера всех оставил без машины. Ко мне за одолжениями даже не подходи.", [
			["Уйти", game._close],
		])
		return
	game.sound.speak("chief_intro")
	game._open("chief", "ПОДСТАНЦИЯ СКОРОЙ", "Начальник", "Ты за рулём. Машина во дворе, врач ждёт. Толя на бензин уже внёс семьсот. Если смену бросишь, будешь должен ему.", [
		["Сдать ключи и уволиться", _quit.bind("resign")],
		["Пнуть начальника и бросить смену", _quit.bind("kick")],
		["Сказать, что пришёл на смену", game._close],
	])


func _quit(kind: String) -> void:
	if not campaign.apply("leave_job", kind):
		return
	if kind == "kick":
		game._gesture(game.player.visual, "kick")
		cast.boss.position.x += 0.35
		campaign.record_distrust("ambulance_chief", "Сорвал смену и пнул начальника.", "ambulance_chief")
		_charge_shift_fuel()
		game.sound.speak("chief_kick")
		game.hud.message("Уволен. Начальник больше не даст тебе в долг.")
	else:
		game.sound.speak("chief_leave")
		game.hud.message("Смена сорвана. Ключи и пропуск остались у начальника.")
	_sync_world()
	game._close()
	game._save()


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
	game._open("club", "ПОЛНОЧЬ", "Оля", body_text, [
		["Купить вход  ·  300 ₽", _club_door],
		["Снять клуб  ·  50 000 ₽", _book_club],
		["Спросить у Оли 500 ₽ в долг", _olya_loan],
		["Вернуться", game._close],
	])


func _club_door() -> void:
	if campaign.ledger.transfer("hero", "club", 300, "club_entry"):
		game.sound.venue_music()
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


func _olya_loan() -> void:
	if hygiene.refuses_credit():
		game.hud.message("Оля отступила. «Давай поговорим после душа».")
	else:
		campaign.ledger.state.wallets.get_or_add("olya", 5600)
		var id := campaign.ledger.issue("olya", "hero", "neighbor", 500, int(absolute_minute), {"site": "club"})
		if not id.is_empty():
			phone.advance(int(absolute_minute))
		game.hud.message("Оля дала 500 ₽. Номера и срок в Чёртофоне." if not id.is_empty() else "Оля не может одолжить.")
	game._save()
	game._close()


func _make_people() -> void:
	cast.valentina = game._actor("valentina", game, rooms.point("home", "mother"), -1.12)
	cast.boss = game._actor("boss", game, rooms.point("office", "boss"), 2.75)
	cast.olya = game._actor("olya", game, rooms.point("club", "cashier"), -1.75)


func _remove_people() -> void:
	for actor: Node3D in cast.values():
		actor.queue_free()
	cast.clear()


func _sync_world() -> void:
	rooms.set_office_key(false, not campaign.progress.employed)
	rooms.set_club_booked(campaign.progress.services.has("club_opening"))
