extends RefCounted

const Sessions := preload("res://core/leisure_sessions.gd")
const Trading := preload("res://sim/venues.gd")
const Reputation := preload("res://sim/reputation.gd")
const Population := preload("res://sim/population.gd")
const Mayor := preload("res://sim/mayor.gd")
const LOCKER_GYM := "leisure_brod_podval"
const CATALOG := "res://world/data/author_leisure_places.json"
const NIGHT_CATALOG := "res://world/data/kunis_night_places.json"

var game
var district
var sessions: Sessions
var schedule: Trading
var reputation: Reputation
var records := {}
var night_ids: Array[String] = []
var own_venues := {}
var talks := {}
var anchors
var visible_location := ""
var sign_minute := -1
var near_open := false
var activity_minute := -1
var feedback := ""
var night_host: Node3D
var night_host_venue := ""
var stage_actor: Node3D
var stage_venue := ""
var stage_start := 0.0


func _init(owner: Node, world: Node) -> void:
	game = owner
	district = world
	reputation = Reputation.new(game.dinner.state)
	var catalogue := _read_places(CATALOG) + _read_places(NIGHT_CATALOG)
	var converted := []
	for item: Dictionary in catalogue:
		var data: Dictionary = item.schedule
		var key: String = item.id
		records[key] = item
		if item.has("night_slot"):
			night_ids.append(key)
		reputation.register_site(item.settlement_id, key, item.name)
		var staff: Array = district.friday.population.venue_staff(item.settlement_id, key)
		if key in night_ids:
			staff = ["bereg.%03d" % (161 + int(item.night_slot))]
		if item.has("regulated_stock"):
			district.mayor.register_outlet(key, item.regulated_stock.goods)
		converted.append({
			"id": key, "settlement": item.settlement_id, "name": item.name, "open": _time(data.opens_minute),
			"close": _time(data.closes_minute), "days": data.iso_weekdays, "seasons": data.seasons,
			"menu": [{"id": "entry", "name": "Вход", "price": int(item.entry_rub), "minutes": 2}], "staff": staff,
		})
	schedule = Trading.new(game.dinner.state, converted)
	for id in night_ids:
		var record: Dictionary = records[id]
		var host := str(schedule.catalog[id].staff[0])
		district.friday.population.assign_venue_host(host, id, record.host_name, record.host_role, schedule)
	own_venues = schedule.data.get_or_add("activities", {})
	sessions = Sessions.new(self)
	talks = schedule.data.get_or_add("local_talk", {})
	if ResourceLoader.exists("res://world/venue_anchors.gd"):
		anchors = load("res://world/venue_anchors.gd").new()
		district.add_child(anchors)
		anchors.configure(district.regions, catalogue)
		anchors.set_locker_weighted(bool(own_venues.get(LOCKER_GYM, {}).get("key_missing", false)))


func _read_places(path: String) -> Array:
	if not FileAccess.file_exists(path):
		return []
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data.get("places", []) if data is Dictionary else []


func advance() -> void:
	sessions.update()
	if not stage_venue.is_empty():
		_advance_show()
	var now := _minute()
	if now != activity_minute:
		activity_minute = now
		_check_promises(now)
		_spread_stories(now)


func update() -> void:
	if not is_instance_valid(anchors):
		return
	anchors.follow(game.player.position)
	var clock := _minute()
	for id in night_ids:
		if anchors.is_nearby(id):
			var visit: Dictionary = own_venues.get(id, {})
			anchors.set_open(id, schedule.is_open(id, clock) or sessions.inside(id) or not str(visit.get("pending", "")).is_empty())
	var near: String = anchors.nearest(game.player.position, 6.0)
	_update_night_host(near, clock)
	if near.is_empty() or (near == visible_location and _minute() == sign_minute):
		return
	var changed := near != visible_location
	visible_location = near
	sign_minute = _minute()
	var entry := schedule.description(near, _minute())
	if not entry.is_empty():
		var quote := schedule.quote(near, "entry", _minute())
		if anchors.has_method("update_sign"):
			anchors.update_sign(near, "%s · %d ₽\n%s" % [
				"Открыто" if entry.open else "Закрыто", int(quote.get("price", 0)), entry.hours,
			])
		var should_open: bool = bool(entry.open) or sessions.inside(near) or own_venues.get(near, {}).get("pending", "") != ""
		if changed or should_open != near_open:
			anchors.set_open(near, should_open)
			near_open = should_open


func _update_night_host(id: String, minute: int) -> void:
	var show_host := id in night_ids and schedule.is_open(id, minute)
	if night_host_venue == id and is_instance_valid(night_host) and show_host:
		return
	if is_instance_valid(night_host):
		night_host.hide()
		night_host.queue_free()
	night_host = null
	night_host_venue = ""
	if not show_host:
		return
	var lot: Dictionary = anchors.entry(id)
	var staff := str(schedule.description(id, minute).staff)
	var person: Dictionary = district.friday.population.people[staff]
	var first := str(person.name).get_slice(" ", 0)
	var look := "lida" if first in Population.FEMALE or str(records[id].host_role).ends_with("а") else "mikhail"
	var at: Vector3 = lot.door + Vector3(-1.62, .04, -3.54).rotated(Vector3.UP, float(lot.yaw))
	night_host = game._actor(look, anchors, at, float(lot.yaw) + PI)
	night_host.set_meta("resident_id", staff)
	night_host_venue = id


func nearest(at: Vector3) -> String:
	if not is_instance_valid(anchors):
		return ""
	var play := sessions.near()
	if not play.is_empty():
		return play
	var foyer: String = anchors.nearest(at, 2.2, true)
	if not foyer.is_empty() and sessions.state.session.get("id") == foyer:
		return ""
	return foyer


func address(id: String) -> Vector3:
	return anchors.entry(id).get("point", Vector3.INF) if is_instance_valid(anchors) else Vector3.INF


func prompt(id: String) -> String:
	if sessions.near() == id:
		return sessions.prompt()
	var status := schedule.description(id, _minute())
	if status.is_empty():
		return ""
	return "E   ·   %s %s" % [status.name, "" if status.open else "· закрыто"]


func panel(id: String) -> bool:
	if not records.has(id):
		return false
	if sessions.near() == id:
		return sessions.act()
	var record: Dictionary = records[id]
	var status := schedule.description(id, _minute())
	var offer := schedule.quote(id, "entry", _minute())
	var visit: Dictionary = own_venues.get(id, {})
	var permit := str(visit.get("pending", ""))
	var rows := []
	var body := "%s. %s." % [status.hours, "Открыто" if status.open else "Сейчас закрыто"]
	var employee := str(status.staff)
	if not employee.is_empty():
		var resident: Dictionary = district.friday.population.people.get(employee, {})
		body += "\nНа смене %s, %s." % [str(record.get("host_name", resident.get("name", record.host_role))), record.host_role]
	if sessions.state.records.has(id):
		body += "\n" + str(sessions.state.records[id].last_line)
	elif int(visit.get("completed", 0)) > 0 and not sessions.plans.has(id):
		body += "\nЗдесь помнят предыдущий визит. " + str(record.npc_consequence)
	if not feedback.is_empty():
		body += "\n" + feedback
		feedback = ""
	if not permit.is_empty():
		if sessions.plans.has(id) or id in night_ids:
			if sessions.inside(id):
				_collect(id, permit)
				return true
			body += "\nБилет уже оплачен. Пройди через дверь и подтверди вход внутри."
			rows.append(["Войти пешком", game._close])
		else:
			rows.append(["Воспользоваться оплаченным входом", _collect.bind(id, permit)])
	elif status.open and id in night_ids and sessions.inside(id) and visit.has("night_shift") and int(visit.night_shift) == _night_shift(id):
		return _night_service(id)
	elif status.open:
		rows.append(["Войти  ·  %d ₽" % int(offer.price), _buy.bind(id, int(offer.price))])
		if int(offer.price) > 0 and int(offer.price) <= 15000:
			rows.append(["Попросить записать вход в долг", _ask_tab.bind(id, int(offer.price), employee)])
		var promise: Dictionary = visit.get("promise", {})
		if promise.is_empty():
			rows.append(["Пообещать помочь закрыть смену", _promise.bind(id, employee)])
		elif promise.result == "open":
			rows.append(["Помочь со сменой", _keep_promise.bind(id, employee)])
	rows.append(["Отойти от входа", game._close])
	if id == LOCKER_GYM and status.open and visit.has("locker_ticket") and is_instance_valid(anchors):
		var room: Dictionary = anchors.entry(id)
		if game.player.position.distance_to(room.inside) < 2.2:
			rows.append(["Взять ключ от шкафчика № 8", _locker.bind(str(visit.locker_ticket))])
	game._open("venue_catalog", district.friday.population.records[record.settlement_id].name.to_upper(),
		str(record.name), body, rows)
	return true


func _buy(venue_id: String, expected: int, defer_payment := false) -> void:
	if not str(own_venues.get(venue_id, {}).get("pending","")).is_empty():
		return
	var ticket := schedule.buy(venue_id, "entry", expected, _minute(), defer_payment)
	if ticket.is_empty():
		feedback = "Вход не оплатили. Проверьте деньги или часы работы."
		panel(venue_id)
		return
	var record: Dictionary = own_venues.get_or_add(venue_id, {"completed": 0})
	record.pending = ticket
	if defer_payment:
		var order: Dictionary = schedule.data.orders[ticket]
		record.tab = {"id": order.contract, "staff": order.staff, "marked": false}
		game.hud.message("Касса записала номер и сумму. Срок оплаты в Чёртофоне.")
	district.friday.absolute_minute += 2.0
	district.friday.advance(0.0)
	game._save()
	if (sessions.plans.has(venue_id) or venue_id in night_ids) and is_instance_valid(anchors):
		anchors.set_open(venue_id,true)
		game._close()
		game.hud.message("Билет на руках. Войди в дверь и нажми E в фойе.")
		return
	if is_instance_valid(anchors):
		var entry: Dictionary = anchors.entry(venue_id)
		if not entry.is_empty() and not entry.get("existing", false):
			anchors.set_open(venue_id, true)
			game.mode = "transit"
			game.player.stop()
			var tween: Tween = district.create_tween()
			tween.tween_interval(0.27)
			tween.tween_property(game.player, "position", Vector3(entry.inside) + Vector3.UP * 0.04, 0.48)
			await tween.finished
	_collect(venue_id, ticket)


func _ask_tab(id: String, amount: int, employee: String) -> void:
	if district.friday.hygiene.refuses_credit():
		feedback = "Проветрись, потом поговорим. Оплатить вход можно у кассы."
		panel(id)
		return
	var visit: Dictionary = own_venues.get(id, {})
	var town := str(records[id].settlement_id)
	var response := reputation.request_credit(town, id, employee, int(visit.get("completed", 0)) > 0)
	if not response.allowed:
		feedback = "В долг здесь больше не пускают. Оплатить вход можно у кассы."
		game._save()
		panel(id)
		return
	var tab: Dictionary = visit.get("tab", {})
	if not tab.is_empty() and schedule.ledger.amount_due(tab.id, _minute()) > 0:
		feedback = "Сначала закрой предыдущий счёт."
		panel(id)
		return
	_buy(id, amount, true)


func _promise(id: String, staff: String) -> void:
	var shift := schedule.description(id, _minute())
	if not shift.open or staff != shift.staff:
		return
	var visit: Dictionary = own_venues.get_or_add(id, {"completed": 0})
	if visit.has("promise"):
		return
	visit.promise = {"staff": staff, "due": int(shift.next), "result": "open"}
	game._close()
	game.hud.message("Договорились. Вернись до закрытия.")
	game._save()


func _keep_promise(id: String, staff: String) -> void:
	var promise: Dictionary = own_venues[id].promise
	if promise.result != "open" or _minute() >= int(promise.due) or not schedule.is_open(id, _minute()):
		return
	promise.result = "kept"
	district.friday.population.observe("leisure_shift_help", id, _minute(), [str(promise.staff), staff])
	schedule.ledger.transfer("jobs", "hero", 90, "leisure_shift_help_" + id)
	_activity(id, "worked", 12, "Помог смене. Получено 90 ₽.")


func _check_promises(now: int) -> void:
	var changed := false
	for id: String in own_venues:
		var visit: Dictionary = own_venues[id]
		var promise: Dictionary = visit.get("promise", {})
		if promise.get("result") == "open" and now >= int(promise.due):
			promise.result = "broken"
			_record_breach(id, str(promise.staff), "broken_promise", id + ":shift")
			changed = true
		var tab: Dictionary = visit.get("tab", {})
		if tab.is_empty() or tab.get("marked", false):
			continue
		var contract: Dictionary = schedule.ledger.state.contracts.get(tab.id, {})
		if contract.get("closed") == "" and now > int(contract.due):
			tab.marked = true
			_record_breach(id, str(tab.staff), "unpaid_tab", str(tab.id))
			changed = true
	if changed:
		game._save()


func _record_breach(id: String, witness: String, kind: String, incident: String) -> void:
	var town := str(records[id].settlement_id)
	var reason := "Помощник обещал прийти до закрытия, но не пришёл." if kind == "broken_promise" else "Вход записали в долг, а оплата не поступила в срок."
	if reputation.record(town, id, witness, kind, incident, "witness", "", "касса", reason):
		reputation.decide(town, id, witness)
		reputation.inform_circle(town, "commerce", witness, incident)
		var event: int = district.friday.population.observe(kind, id, _minute(), [witness], {"reputation_incident": incident})
		talks[incident] = {"town": town, "site": id, "kind": kind, "known": [witness], "event": event,
			"next": _minute() + 45}


func _spread_stories(now: int) -> void:
	var local: Population = district.friday.population
	var changed := false
	for incident: String in talks:
		var story: Dictionary = talks[incident]
		if story.known.size() >= 3 or now < int(story.next):
			continue
		var speaker := str(story.known.back())
		var at := local.at(now, speaker)
		if at.get("activity") == "working" or posmod(now, 1440) >= 1320 or posmod(now, 1440) < 420:
			continue
		var residents: Array = local.records[story.town].residents
		for candidate: String in residents:
			if candidate == "hero" or story.known.has(candidate):
				continue
			if candidate not in local.people[speaker].acquaintances and speaker not in local.people[candidate].acquaintances:
				continue
			var other := local.at(now, candidate)
			var meeting: bool = other.get("place") == at.get("place")
			if not meeting or not local.share(speaker, candidate, now, int(story.event)):
				continue
			var circle := "neighbors" if story.known.size() == 1 else "gathering"
			var channel := "разговор у дома" if at.get("activity") == "home" else "встреча у районного ориентира"
			reputation.record(story.town, story.site, candidate, story.kind, incident, "rumor", speaker, channel)
			reputation.inform_circle(story.town, circle, candidate, incident)
			story.known.append(candidate)
			story.next = now + 45
			changed = true
			break
	if changed:
		game._save()


func _collect(id: String, permit: String) -> void:
	if (sessions.plans.has(id) or id in night_ids) and not sessions.inside(id):
		return
	var activity := schedule.collect(permit, _minute())
	if activity.is_empty():
		game.hud.message("Смена ещё готовит место.")
		return
	var record: Dictionary = records[id]
	own_venues[id].pending = ""
	own_venues[id].completed += 1
	own_venues[id].last = _minute()
	var who := str(activity.staff)
	district.friday.population.observe("leisure_admitted", id, _minute(), [who], {
		"result": own_venues[id].completed, "price": activity.price,
	})
	if sessions.plans.has(id):
		sessions.start(id, permit, who)
		return
	if id in night_ids:
		own_venues[id].night_shift = _night_shift(id)
		own_venues[id].night_witness = who
		_night_service(id)
		game._save()
		return
	var rows := [["Закончить визит", game._close]]
	match str(record.kind):
		"nightclub", "karaoke", "adult_cabaret", "concert", "music":
			rows.insert(0, ["Подойти к микрофону", district.leisure.karaoke])
		"casino", "slots":
			rows.insert(0, ["Подойти к автоматам", district.leisure.casino])
		"fishing_pier", "fishing":
			rows.insert(0, ["Взять удочку", district.leisure.camp])
		"gym", "fitness", "outdoor_gym":
			rows.insert(0, ["Тренировка", _exercise.bind(id)])
		"cafe", "diner", "eatery", "restaurant", "tea":
			rows.insert(0, ["Поесть", _eat.bind(id)])
		"sauna", "swimming", "relax":
			rows.insert(0, ["Провести время у воды", _rest.bind(id)])
		"board_game", "chess", "checkers", "puzzle", "table_hockey", "table_tennis", "billiards":
			rows.insert(0, ["Сыграть партию", _game_table.bind(id)])
		"craft", "pottery", "glass_art", "printmaking", "floristry", "workshop_game", "mural", "beach_art":
			rows.insert(0, ["Сделать вещь на занятии", _make_item.bind(id)])
	var description := str(record.player_activity)
	if id == LOCKER_GYM:
		var weighted := bool(own_venues[id].get("key_missing", false))
		anchors.set_locker_weighted(weighted)
		if weighted:
			description += "\nТренер достаёт запасной ключ. К цепи привинчен блин на пять кило."
		rows.append(["Взять ключ от шкафчика № 8", _locker.bind(permit)])
		own_venues[id].locker_ticket = permit
	game._open("venue_activity", str(record.name).to_upper(), "Внутри", description, rows)
	game._save()


func _night_shift(id: String) -> int:
	return floori(float(_minute() - int(records[id].schedule.opens_minute)) / 1440.0)


func _night_service(id: String) -> bool:
	var record: Dictionary = records[id]
	var visit: Dictionary = own_venues[id]
	var rows: Array = []
	var body := str(record.player_activity)
	var previous := str(visit.get("night_line", ""))
	if not previous.is_empty():
		body += "\nВ прошлый раз. " + previous
	match str(record.kind):
		"casino":
			rows.append(["Подойти к кассе, автоматам и покеру", district.leisure.casino.bind(record.name, _record_night.bind(id))])
		"adult_cabaret":
			if visit.get("show_shift", -1) != visit.night_shift:
				rows.append(["Сесть у сцены на номер 18+", _night_show.bind(id)])
		"karaoke":
			if visit.get("song_shift", -1) != visit.night_shift:
				rows.append(["Подойти к микрофону", district.leisure.karaoke.bind(record.name, _record_night.bind(id))])
		"pour_house":
			if visit.get("glass", false):
				rows.append(["Вернуть кружку", _return_glass.bind(id)])
	if schedule.is_open(id, _minute()):
		for item: String in record.get("regulated_stock", {}).get("goods", []):
			var drink: Dictionary = Mayor.STOCK[item]
			rows.append(["%s · %d ₽" % [drink.name, drink.price], _night_drink.bind(id, item)])
	rows.append(["Встать и выйти", game._close])
	game._open("venue_activity", str(record.name), str(record.host_name), body, rows)
	return true


func _night_drink(id: String, item: String) -> void:
	if not sessions.inside(id) or not schedule.is_open(id, _minute()):
		game._close()
		return
	if not district.mayor.buy_regulated(id, item):
		game.hud.message("Покупка не прошла. Проверь деньги.")
		return
	district.friday.hygiene.apply("drink")
	if records[id].kind == "pour_house":
		own_venues[id].glass = true
	var seller := "городской конторы" if district.mayor.state.monopoly else "местного поставщика"
	_night_remember(id, item, "%s. На накладной печать %s." % [Mayor.STOCK[item].name, seller])


func _return_glass(id: String) -> void:
	if sessions.inside(id) and own_venues[id].get("glass", false):
		own_venues[id].glass = false
		_night_remember(id, "returned_glass", "Хозяин поставил твою кружку сушиться на полку.")


func _night_show(id: String) -> void:
	if not sessions.inside(id) or not stage_venue.is_empty():
		return
	stage_venue = id
	stage_start = float(district.friday.absolute_minute)
	var lot: Dictionary = anchors.entry(id)
	var at: Vector3 = lot.door + Vector3(0, .24, -4.62).rotated(Vector3.UP, float(lot.yaw))
	stage_actor = game._actor("olya", anchors, at, float(lot.yaw) + PI)
	game.sound.venue_music()
	game._close()
	game.hud.message("Свет погас. Номер начинается.")


func _advance_show() -> void:
	var id := stage_venue
	if not sessions.inside(id):
		_end_show()
		return
	var elapsed := float(district.friday.absolute_minute) - stage_start
	var lot: Dictionary = anchors.entry(id)
	stage_actor.position = lot.door + Vector3(sin(elapsed * .74) * .8, .24, -4.62).rotated(Vector3.UP, float(lot.yaw))
	stage_actor.rotation.y = float(lot.yaw) + PI + sin(elapsed * .54) * .59
	stage_actor.call("pose", .90 + absf(cos(elapsed * .74)) * 1.1, false, .016)
	if elapsed < 15.0:
		return
	_end_show()
	own_venues[id].show_shift = _night_shift(id)
	_night_remember(id, "show", "Закончился номер. В зале хлопают, бармен убирает пустой стол.")


func _end_show() -> void:
	stage_actor.hide()
	stage_actor.queue_free()
	stage_actor = null
	stage_venue = ""


func _record_night(result: String, line: String, id: String) -> void:
	var visit: Dictionary = own_venues[id]
	visit.night_line = line
	if result == "song":
		visit.song_shift = _night_shift(id)
	district.friday.population.observe("leisure_activity", id, _minute(), [str(visit.night_witness)], {"result": result})


func _night_remember(id: String, result: String, line: String) -> void:
	_record_night(result, line, id)
	_activity(id, result, 4, line)


func _locker(ticket: String) -> void:
	var visit: Dictionary = own_venues[LOCKER_GYM]
	if visit.get("locker_ticket", "") != ticket:
		return
	var weighted := bool(visit.get("key_missing", false))
	var line := "На стойке ключ с синей биркой. Тренер показывает на крючок у выхода: «Восьмой сюда, когда закончишь»."
	if weighted:
		line = "На блине мелом написано «БРЕЛОК». Тренер кладёт его на стойку обеими руками: «Прошлый маленький был. Ты его не заметил»."
	game._open("venue_locker", "ШТАНГА У КОТЕЛЬНОЙ", "Шкафчик № 8", line, [
		["Вернуть оба ключа на крючок" if weighted else "Повесить ключ на крючок", _finish_locker.bind(ticket, false)],
		["Уйти с ключом", _finish_locker.bind(ticket, true)],
	])


func _finish_locker(ticket: String, keep: bool) -> void:
	var visit: Dictionary = own_venues[LOCKER_GYM]
	if visit.get("locker_ticket", "") != ticket:
		return
	var weighted := bool(visit.get("key_missing", false))
	visit.erase("locker_ticket")
	visit.key_missing = keep
	var order: Dictionary = schedule.data.orders[ticket]
	district.friday.population.observe("gym_key_missing" if keep else "gym_key_returned",
		LOCKER_GYM, _minute(), [str(order.staff)], {"locker": 8, "weighted": weighted})
	game._close()
	var line := "Ключ звякнул о крючок. Тренер махнул рукой."
	if keep:
		line = "Ключ от восьмого остался у тебя. На крючке висит одна бирка."
		if weighted:
			line = "На выходе твоя сумка глухо стукнула о дверной косяк."
	game.hud.message(line)
	game._save()


func _eat(id: String) -> void:
	district.friday.week.eat("meal")
	own_venues[id].ate = _minute()
	game.hud.message("Горячий обед прибавил сытости.")
	game._close()
	game._save()


func _exercise(id: String) -> void:
	district.friday.absolute_minute += 30.0
	district.friday.advance(0.0)
	district.friday.hygiene.body.skin = minf(100, float(district.friday.hygiene.body.skin) + 8)
	own_venues[id].exercised = _minute()
	game.hud.message("Полчаса на тренажёрах. Пора в душ.")
	game._close()
	game._save()


func _minute() -> int:
	return int(district.friday.absolute_minute)


func _time(minute: int) -> String:
	return "%02d:%02d" % [floori(minute / 60.0), posmod(minute, 60)]


func _rest(id: String) -> void:
	district.friday.hygiene.apply("shower")
	_activity(id, "rested", 26, "Смена отметила посещение. После воды стало легче.")


func _game_table(id: String) -> void:
	game._open("venue_game", str(records[id].name), "Партия", "Соперник ждёт первого хода.", [
		["Играть осторожно", _finish_table.bind(id, 1)],
		["Попробовать рискованный ход", _finish_table.bind(id, 2)],
		["Встать из-за стола", game._close],
	])


func _finish_table(id: String, choice: int) -> void:
	var visit: Dictionary = own_venues[id]
	var serial := int(visit.get("rounds", 0)) + 1
	visit.rounds = serial
	var success := posmod(hash([id, serial, choice]), 3) >= (1 if choice == 1 else 2)
	visit.wins = int(visit.get("wins", 0)) + int(success)
	_activity(id, "played", 18, "Соперник признал победу." if success else "Этот раунд остался за соперником.")


func _make_item(id: String) -> void:
	var visit: Dictionary = own_venues[id]
	visit.objects = int(visit.get("objects", 0)) + 1
	_activity(id, "made", 25, "Мастер подписал то, что у тебя получилось.")


func _activity(id: String, result: String, duration: int, line: String) -> void:
	own_venues[id].outcome = result
	district.friday.absolute_minute += duration
	district.friday.advance(0.0)
	game.hud.message(line)
	game._close()
	game._save()
