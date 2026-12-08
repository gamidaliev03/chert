extends Node3D

const Stories := preload("res://sim/roadside_stories.gd")
const Station := preload("res://world/roadside_station.gd")
const Reach := preload("res://core/interaction_reach.gd")
const PREFIX := "roadside/"
const LAYOUT := {
	"lipki": ["brod_station", "lipki_station", Vector2(-99, 290), 22.0],
	"yar": ["yar_station", "brod_station", Vector2(-1339.4, -1123.6), 185.0],
}
var world
var game
var story: Stories
var sites := {}
var cast := {}
var station: Station
var loaded_key := ""
var next_check := 0.0


func setup(district) -> void:
	world = district
	game = district.game
	story = Stories.new(district.friday)
	for id in LAYOUT:
		var def: Array = LAYOUT[id]
		var points: PackedVector3Array = world.regions.route(def[0], def[1])
		if points.size() < 2:
			continue
		var route := Curve3D.new()
		for p in points:
			route.add_point(p)
		var anchor: Vector2 = def[2]
		var start := (
			route.get_closest_offset(
				Vector3(anchor.x, world.regions.height_at(anchor.x, anchor.y), anchor.y)
			)
			+ float(def[3])
		)
		sites[id] = {
			"meet": _shoulder(route, start, 7.0),
			"friend": _shoulder(route, start + 2.1, 7.55),
			"object": _shoulder(route, start + 43.0, 7.0),
			"approach": _shoulder(route, start - 46.0, 2.0)
		}


func _shoulder(curve: Curve3D, along: float, offset: float) -> Vector3:
	var end := curve.get_baked_length()
	var dist := clampf(along, 0.0, end)
	var center := curve.sample_baked(dist)
	var dir := curve.sample_baked(minf(dist + 1, end)) - curve.sample_baked(maxf(0, dist - 1))
	var side := Vector2(dir.x, dir.z).normalized().orthogonal() * offset
	center.x += side.x
	center.z += side.y
	center.y = world.regions.height_at(center.x, center.z)
	return center


func update(delta: float) -> void:
	next_check -= delta
	if next_check > 0:
		return
	next_check = .25
	var now := _now()
	var old_stage = str(story.state.current.get("stage", ""))
	story.tick(now)
	var entry: Dictionary = story.state.current
	if not old_stage.is_empty() and str(entry.get("stage", "")) != old_stage:
		if entry.get("stage", "") == "broken":
			game._update_props()
			game.hud.message("В Чёртофоне отметили пропущенное обещание на обочине.")
		game._save()
	if not loaded_key.is_empty() and (entry.is_empty() or str(entry.key) != loaded_key):
		_unload()
	if not world.friday.room.is_empty() or game.visit_was_inside:
		if entry.get("stage", "") in ["waiting", "met"]:
			entry.stage = "passed"
			entry.present = false
			story.state.tracking = false
			game._save()
		_unload()
		return
	var plan := story.plan(now)
	if not sites.has(plan.place):
		return
	var coords: Dictionary = sites[plan.place]
	var at: Vector3 = game.player.position
	var dist: float = at.distance_to(coords.meet)
	if entry.is_empty():
		if dist < 36.0 or dist > 138.0:
			return
		entry = story.activate(now)
		if entry.is_empty():
			return
		world.friday.street_people.withdraw(entry.people)
		game._save()
	if dist > 150.0 or posmod(now, 1440) >= Stories.CLOSE:
		_unload()
		if entry.stage in ["waiting", "met"]:
			entry.stage = "passed"
			story.state.tracking = false
		if not entry.stage in ["waiting", "met", "promised", "collected"] and entry.present:
			entry.present = false
			game._save()
		return
	if not entry.present:
		return
	if loaded_key.is_empty() and (dist >= 36.0 or entry.get("appeared", false)):
		_spawn(entry, coords)
	for actor: Node3D in cast.values():
		actor.call("pose", 0.0, false, .25)
	if is_instance_valid(station) and entry.kind == "lunch":
		station.get_node("Lunch").visible = entry.stage not in ["collected", "done"]


func _ground(estimate: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(
		estimate + Vector3.UP * 1.2, estimate - Vector3.UP * 2.1, 1
	)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or hit.normal.y < .68:
		return Vector3.INF
	return hit.position + Vector3.UP * .014


func _spawn(entry: Dictionary, coords: Dictionary) -> void:
	var positions: Array[Vector3] = [
		_ground(coords.meet), _ground(coords.friend), _ground(coords.object)
	]
	for p in positions:
		if not p.is_finite():
			return
	for i in entry.people.size():
		var id: String = entry.people[i]
		if id == entry.get("argued_person", ""):
			continue
		var actor: Node3D = world.friday.street_people.create_resident(
			world.friday.population.people[id]
		)
		actor.reparent(self, false)
		actor.position = positions[i]
		actor.look_at(Vector3(coords.approach.x, actor.position.y, coords.approach.z))
		actor.call("hold", "receipt" if entry.kind == "gauge" else ("phone" if i == 0 else ""))
		cast[id] = actor
	station = Station.new()
	add_child(station)
	station.position = positions[2]
	station.build(entry.kind)
	station.look_at(Vector3(coords.meet.x, station.position.y, coords.meet.z), Vector3.UP, true)
	loaded_key = entry.key
	if not entry.get("appeared", false):
		entry.appeared = true
		game._save()


func _unload() -> void:
	for actor: Node3D in cast.values():
		actor.hide()
		actor.queue_free()
	cast.clear()
	if is_instance_valid(station):
		station.hide()
		station.queue_free()
	station = null
	loaded_key = ""


func spot() -> String:
	if loaded_key.is_empty() or game.driving or game.player.seated:
		return ""
	var at: Vector3 = game.player.position
	var entry: Dictionary = story.state.current
	if (
		entry.get("stage", "") == "promised"
		and is_instance_valid(station)
		and station.reachable_from(at)
	):
		return PREFIX + "object"
	var nearest := 2.45 * 2.45
	var who := ""
	for id: String in cast:
		var actor: Node3D = cast[id]
		var squared := at.distance_squared_to(actor.position)
		if squared < nearest and _within(at, actor.position):
			nearest = squared
			who = PREFIX + id
	return who


func _within(at: Vector3, target: Vector3) -> bool:
	return at.distance_squared_to(target) < 2.45 * 2.45 and Reach.clear(get_world_3d(), at, target)


func prompt(id: String) -> String:
	if id == PREFIX + "object":
		return (
			"E   ·   Снять показание"
			if story.state.current.kind == "gauge"
			else "E   ·   Поднять судок"
		)
	var person: Dictionary = world.friday.population.people.get(id.trim_prefix(PREFIX), {})
	return "E   ·   Заговорить: " + str(person.get("name", "попутчик"))


func carrying_lunch() -> bool:
	var entry: Dictionary = story.state.current
	return entry.get("stage", "") == "collected" and entry.kind == "lunch"


func marker() -> Dictionary:
	if not story.state.tracking:
		return {}
	var plan := story.plan(_now())
	if not sites.has(plan.place):
		return {}
	var entry: Dictionary = story.state.current
	var take: bool = entry.get("stage", "") == "promised"
	var label: String = Stories.TITLES[plan.place]
	if take:
		label = "Дождемер у лесной дороги" if entry.kind == "gauge" else "Скамья путейцев с судком"
	elif entry.get("stage", "") == "collected":
		label = "Вернуться к людям на обочину"
	return {"name": label, "at": sites[plan.place]["object" if take else "meet"]}


func panel(id: String) -> bool:
	if spot() != id:
		return false
	var entry: Dictionary = story.state.current
	if id == PREFIX + "object":
		if not story.collect(_now()):
			return false
		if entry.kind == "lunch":
			station.get_node("Lunch").hide()
			game.player.visual.call("hold", "parcel")
		var text := (
			"На рейке %d мм. Запись в Чёртофоне обновилась. Вернись к Галине." % int(entry.reading)
			if entry.kind == "gauge"
			else "Под резинкой на крышке записка: «Котлеты для обоих. Вилку верните». Возвращайся к ребятам."
		)
		game._open(
			"road_object",
			"У ЛЕСНОЙ ДОРОГИ",
			"Показание записано" if entry.kind == "gauge" else "Судок в руках",
			text,
			[["Убрать и идти", game._close]]
		)
		game._save()
		return true
	var who := id.trim_prefix(PREFIX)
	var person: Dictionary = world.friday.population.people[who]
	var known: bool = game.dinner.state.get("street_contacts", {}).has(who)
	var first := story.meet(_now())
	if first:
		game.sound.speak("roadside_galya_rain" if entry.kind == "gauge" else "roadside_local_bus")
		for member: String in entry.people:
			var memory: Dictionary = game.dinner.state.get_or_add("street_contacts", {}).get_or_add(
				member, {"met": _now(), "visits": 0, "last_help": -1}
			)
			memory.visits = int(memory.visits) + 1
		game._save()
	var line := ""
	var rows := []
	match str(entry.stage):
		"met":
			if entry.kind == "gauge":
				line = (
					("Артём, опять ты? " if known else "Галина я, живу у лесного поста. ")
					+ "Ночью лило, а в бланке у меня «осадков не предусмотрено». Вон мой дождемер дальше по обочине. Сними показание и вернись. За обход район платит 240 рублей."
				)
			else:
				line = "Мы тут вроде как за парковку отвечаем. Уговор такой: сотка «на автобус». Или помоги найти судок на скамье дорожников. Мать записку приложила, её потерять страшнее. За судок сами скинем 180."
			rows.append(["Договорились · вернусь сюда", _promise])
			if entry.kind == "lunch":
				rows.append(["Дать сотню на автобус", _pay])
				rows.append(["Полезть в перепалку", _argue.bind(who)])
			rows.append(["Не сегодня, бывайте", _decline])
		"promised":
			line = (
				"Я здесь до %s. Подойди к метке и вернись ко мне."
				% world.friday._deadline(entry.deadline)
			)
		"collected":
			line = "Ну, с чем вернулся?"
			rows.append(
				[
					(
						"Назвать %d мм" % int(entry.reading)
						if entry.kind == "gauge"
						else "Вернуть судок с запиской"
					),
					_settle
				]
			)
		"done":
			line = (
				"Своё слово держишь. Второй раз за один обход бухгалтерия меня саму заставит бегать."
				if entry.kind == "gauge"
				else "Котлеты для обоих. Вилку верните. Наш судок, нашли! Спасибо, Артём."
			)
		"paid":
			line = "На автобус хватит. Чек? У нас бухгалтерия в кармане."
		"broken":
			line = (
				"Я рейку сама проверила. В бланк хоть что-то вписала. А на тебя теперь как рассчитывать?"
				if entry.kind == "gauge"
				else "Мы договаривались. Я тут до сумерек столб подпирал. Слова у тебя лёгкие."
			)
		_:
			line = "Ну, своей дорогой. Береги подвеску."
	rows.append(["Отойти", game._close])
	game._open("road_talk", Stories.TITLES[entry.place], person.name, line, rows)
	return true


func _promise() -> void:
	if story.promise(_now()):
		game.hud.message("Обещание и срок записаны в Чёртофоне. Метка ведёт к месту.")
		game._save()
	else:
		game.hud.message("На полный обход не хватает времени или денег на расчёт.")
	game._close()


func _settle() -> void:
	var entry: Dictionary = story.state.current
	if story.settle(_now()):
		if entry.kind == "lunch":
			game.player.visual.call("hold", "")
		game.sound.effect("terminal")
		game.sound.speak("roadside_galya_done" if entry.kind == "gauge" else "roadside_local_done")
		game._save()
		game._open(
			"road_paid",
			Stories.TITLES[entry.place],
			"Слово сдержано",
			"Получено %d ₽. На этой развилке запомнят, что ты сдержал слово." % int(entry.reward),
			[["Попрощаться", game._close]]
		)
	else:
		game.hud.message("Расчёт сейчас недоступен.")


func _argue(who: String) -> void:
	if not cast.has(who) or world.conflict.active():
		return
	var actor: Node3D = cast[who]
	world.conflict.begin(
		who, "roadside_" + str(story.state.current.place), actor.global_position, true
	)
	if not world.conflict.covers(who):
		return
	story.argued(who, _now())
	cast.erase(who)
	actor.reparent(world, true)
	world.conflict.opponent = actor
	game._save()


func _pay() -> void:
	if story.pay(_now()):
		game._close()
		game._save()
	else:
		game.hud.message("Сотни не нашлось.")


func _decline() -> void:
	story.decline(_now())
	game._close()
	game._save()


func journal() -> void:
	var plan := story.plan(_now())
	var entry: Dictionary = story.state.current
	var line := "Водители передают: сегодня между семью утра и восемью вечера кого-то видели у дороги. Можно просто проехать."
	match str(entry.get("stage", "")):
		"promised":
			line = (
				"Сними показание дождемера."
				if entry.kind == "gauge"
				else "Найди судок на скамье путейцев."
			)
		"collected":
			line = (
				"Записано %d мм. Вернись к Галине." % int(entry.reading)
				if entry.kind == "gauge"
				else "Судок найден. Ребята ждут его у дороги."
			)
		"done":
			line = "Слово сдержано. Получено %d ₽." % int(entry.reward)
		"paid":
			line = "Помог ребятам с проездом."
		"broken":
			line = "Просрочено. Люди запомнили, что ты не вернулся."
		"declined":
			line = "Ты отказался. Дорога свободна."
		"passed":
			line = "Разъехались. Обещаний никто не давал."
		"argued":
			line = "Ссора обошлась без сделки."
	if entry.get("stage", "") in ["promised", "collected"]:
		line += " Срок — %s." % world.friday._deadline(entry.deadline)
	if not story.state.history.is_empty():
		var last: Dictionary = story.state.history.back()
		var verdict: Dictionary = {
			"done": "сдержал слово",
			"broken": "пропустил срок",
			"paid": "помог с проездом",
			"declined": "отказался"
		}
		line += (
			"\nПоследняя запись: %s — %s."
			% [Stories.TITLES[last.place], verdict.get(last.stage, "разъехались")]
		)
	var rows := []
	if entry.get("stage", "") not in ["done", "broken", "paid", "declined", "passed", "argued"]:
		rows.append(
			[
				"Снять дорожную метку" if story.state.tracking else "Поставить дорожную метку",
				_toggle_pin
			]
		)
	rows.append(["Убрать телефон", game._close])
	game._open(
		"road_journal", "ЧЁРТОФОН · ДОРОЖНЫЕ ЗАПИСКИ", Stories.TITLES[plan.place], line, rows
	)


func _toggle_pin() -> void:
	story.state.tracking = not story.state.tracking
	game._save()
	game._close()


func _now() -> int:
	return int(world.friday.absolute_minute)
