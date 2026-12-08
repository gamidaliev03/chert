extends RefCounted

const Trading := preload("res://sim/venues.gd")
const CATALOG := "res://world/data/author_leisure_places.json"

var game
var district
var schedule: Trading
var records := {}
var own_venues := {}
var anchors
var visible_location := ""
var sign_minute := -1
var near_open := false


func _init(owner: Node, world: Node) -> void:
	game = owner
	district = world
	var source: Variant = JSON.parse_string(FileAccess.get_file_as_string(CATALOG))
	var converted := []
	if source is Dictionary:
		for item: Dictionary in source.get("places", []):
			var data: Dictionary = item.schedule
			var key: String = item.id
			records[key] = item
			var residents: Array = district.friday.population.records[item.settlement_id].residents
			var offset := posmod(key.hash(), residents.size())
			var staff := [residents[offset], residents[(offset + 1) % residents.size()]]
			converted.append({
				"id": key, "settlement": item.settlement_id, "name": item.name, "open": _time(data.opens_minute),
				"close": _time(data.closes_minute), "days": data.iso_weekdays, "seasons": data.seasons,
				"menu": [{"id": "entry", "name": "Вход", "price": int(item.entry_rub), "minutes": 2}], "staff": staff,
			})
	schedule = Trading.new(game.dinner.state, converted)
	own_venues = schedule.data.get_or_add("activities", {})
	if ResourceLoader.exists("res://world/venue_anchors.gd"):
		anchors = load("res://world/venue_anchors.gd").new()
		district.add_child(anchors)
		anchors.configure(district.regions)


func update() -> void:
	if not is_instance_valid(anchors):
		return
	anchors.follow(game.player.position)
	var near: String = anchors.nearest(game.player.position, 6.0)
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
		var should_open: bool = bool(entry.open) or own_venues.get(near, {}).get("pending", "") != ""
		if changed or should_open != near_open:
			anchors.set_open(near, should_open)
			near_open = should_open


func nearest(at: Vector3) -> String:
	if not is_instance_valid(anchors):
		return ""
	return anchors.nearest(at, 2.2)


func prompt(id: String) -> String:
	var status := schedule.description(id, _minute())
	if status.is_empty():
		return ""
	return "E   ·   %s %s" % [status.name, "" if status.open else "· закрыто"]


func panel(id: String) -> bool:
	if not records.has(id):
		return false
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
		body += "\nНа смене %s, %s." % [str(resident.get("name", record.host_role)), record.host_role]
	if int(visit.get("completed", 0)) > 0:
		body += "\nЗдесь помнят предыдущий визит. " + str(record.npc_consequence)
	if not permit.is_empty():
		rows.append(["Воспользоваться оплаченным входом", _collect.bind(id, permit)])
	elif status.open:
		rows.append(["Войти  ·  %d ₽" % int(offer.price), _buy.bind(id, int(offer.price))])
	rows.append(["Отойти от входа", game._close])
	game._open("venue_catalog", district.friday.population.records[record.settlement_id].name.to_upper(),
		str(record.name), body, rows)
	return true


func _buy(venue_id: String, expected: int) -> void:
	var ticket := schedule.buy(venue_id, "entry", expected, _minute())
	if ticket.is_empty():
		game.hud.message("Вход не оплатили. Проверьте деньги или часы работы.")
		return
	var record: Dictionary = own_venues.get_or_add(venue_id, {"completed": 0})
	record.pending = ticket
	district.friday.absolute_minute += 2.0
	district.friday.advance(0.0)
	game._save()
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


func _collect(id: String, permit: String) -> void:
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
		_:
			rows.insert(0, ["Поучаствовать", _attend.bind(id)])
	game._open("venue_activity", str(record.name).to_upper(), "Внутри", str(record.player_activity), rows)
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


func _attend(id: String) -> void:
	_activity(id, "attended", 16, "Смена запомнила, что ты участвовал.")


func _activity(id: String, result: String, duration: int, line: String) -> void:
	own_venues[id].outcome = result
	district.friday.absolute_minute += duration
	district.friday.advance(0.0)
	game.hud.message(line)
	game._close()
	game._save()
