extends RefCounted

const Serial := preload("res://sim/serial.gd")
const Story := preload("res://sim/serial_scenes.gd")
const WhatIf := preload("res://sim/serial_what_if.gd")
const Tour := preload("res://sim/serial_tour.gd")
const Assignment := preload("res://sim/serial_assignment.gd")
const Field := preload("res://core/correspondent/report.gd")
const Toss := preload("res://core/serial_toss.gd")
const Crane := preload("res://core/serial_crane.gd")
const Cast := preload("res://core/serial_cast.gd")
const Route := preload("res://core/serial_route.gd")
const Trial := preload("res://core/serial_trial.gd")
const Shot := preload("res://core/serial_shot.gd")
const Reach := preload("res://core/interaction_reach.gd")
const Plan := preload("res://core/passage/plan.gd")
const Treats := preload("res://core/passage/treats.gd")
const Supplies := Plan.Supplies
const Passage := preload("res://core/passage/play.gd")
const Street := preload("res://core/passage/street.gd")
const Receipts := preload("res://core/passage/receipts.gd")
const PREFIX := "serial/"
const PIER := ["reckoning", "cashier", "table", "horn", "shore"]

var world
var game
var story
var rules: Serial
var tour: Tour
var quay: Toss
var machine: Crane
var nav: Route
var cast: Cast
var shot: Shot
var assignment_view: Field
var action_view: Passage
var street := Street.new()
var gifts := Treats.new()
var speaker := ""
var _party := false
var _revision := -1
var _target := {}
var _office := ""


func _init(region) -> void:
	world = region
	game = region.game
	story = region.friday
	rules = Serial.new(story.campaign, story.week, story.missions)
	tour = Tour.new(rules, world.mayor)
	nav = Route.new(region)
	cast = Cast.new(region, nav, rules)
	quay = Toss.new()
	quay.setup(world, self)
	machine = Crane.new()
	machine.setup(world, self)
	if rules.data.ending != "":
		_party = true
		world.regions.banquet_stage(true, "party" if rules.data.ending in ["picnic", "skim"] else "sailed")
		gifts.set_table(self)
	elif rules.data.phase in PIER:
		_prepare_pier()


func _prepare_pier() -> void:
	if not _party:
		_party = true
		world.regions.banquet_stage(true)
		gifts.set_table(self)


func dispose() -> void:
	gifts.clear()
	if is_instance_valid(quay):
		quay.play = null
	if cast != null:
		street.clear(self)
		cast.dispose()


func _scene() -> Dictionary:
	var office := ""
	if not tour.town().is_empty():
		tour.refresh_staff()
	if tour.town() == "bereg":
		var state: Dictionary = world.mayor.state
		office = "%s/%d/%d/%d/%d" % [state.deal, state.breweries.size(), state.handed_over.size(), rules.now(), tour.rep.count()]
	if _revision != int(rules.data.revision) or _office != office:
		_office = office
		_revision = int(rules.data.revision)
		_target = rules.target() if tour.town().is_empty() else tour.target()
	return _target


func brief() -> Dictionary:
	var result := rules.brief()
	if _scene().get("tour", false):
		result.title = tour.title(tour.town())
		result.objective = _scene().objective
		result.site = _scene().site
		result.speaker = _scene().speaker
		result.town = tour.town()
	if not street.status.is_empty():
		result.street = {"index":street.index,"stage":street.status,"amount":snappedf(street.progress,.01)}
	if is_instance_valid(action_view) and game.mode=="passage" and action_view.task and not action_view._closing:
		result.passage = action_view.report()
	if is_instance_valid(assignment_view) and game.panel == "serial_field" and assignment_view.run != null:
		result.field = assignment_view.report()
	return result


func epilogue() -> Dictionary:
	return rules.data.result.duplicate(true)


func skip_cut() -> void:
	if is_instance_valid(shot):
		shot.skip()


func update(delta: float) -> void:
	if game.mode != "play" or story.conflict.active():
		return
	if rules.campaign.progress.ending == "ordinary":
		speaker = ""
		game._open("serial_ordinary", "ЧЕТЫРЕ СМЕНЫ ПОДРЯД", "Нормальный человек",
			"На доску почёта впервые повесили твоё фото лицом к залу. На работе всё хорошо. В общем чате по-прежнему спорят, кто за кого платит.", [
				["Снова податься в чёрты", _resume_ordinary],
				["В главное меню", game._show_title],
			])
		return
	if not rules.campaign.progress.ending.is_empty():
		return
	street.step(self,delta)
	quay.update()
	machine.update()
	if rules.data.phase in PIER:
		_prepare_pier()
	if rules.data.phase == "deliver":
		if rules.delivery_received():
			street.start(self,"brod.195",nav.waypoint("store"),-1)
			_notice()
		elif world.state.task.is_empty():
			world.start_favor()
	elif rules.data.phase == "posters" and story.room.is_empty() and not world.in_transit():
		var at: Vector3 = game.player.global_position
		var point := nav.waypoint(_scene().site)
		if absf(at.z - point.z) < 5.0 and absf(at.x - point.x) < 11.0 and absf(at.y - point.y) < 2.8:
			var who := str(_scene().speaker)
			var number:=int(rules.data.flags.posted)
			if rules.post(number, game.driving, who if cast.cast.has(who) else ""):
				street.start(self,who,point,number)
				_notice()
	cast.update(delta, _scene())


func _resume_ordinary() -> void:
	if rules.campaign.apply("resume_free_play"):
		game._save()
	game._close()


func prop() -> String:
	match str(rules.data.phase):
		"done":
			return preload("res://core/correspondent/entry.gd").prop(self)
		"crane", "split", "posters", "report", "home", "reveal", "cashier", "horn":
			return "receipt"
		"load":
			return "star"
		"deliver":
			return "parcel"
		"route":
			var step := str(rules.data.route_steps.get(rules.data.selected, ""))
			return str({"flowers_hotel": "flowers", "music_club": "disc", "garage_return": "crew_bag",
				"linen_return": "parcel"}.get(step, ""))
	return ""


func fulldestination() -> Dictionary:
	return nav.direct(_destination())


func _destination() -> Dictionary:
	if rules.data.get("quay_pin", false):
		return {"site": "quay", "name": Toss.NAME, "stop": "brod_pier"}
	return _scene()


func marker() -> Dictionary:
	if not rules.data.tracked:
		return {}
	return nav.marker(_destination(), bool(rules.data.route_help))


func objective() -> String:
	if not rules.data.tracked or _destination().is_empty():
		return ""
	if story.room in ["home", "office", "club"]:
		return "Выйди на улицу к цели"
	var instruction := nav.instruction(_destination(), bool(rules.data.route_help))
	if instruction != "":
		return instruction
	return "Три броска у восточного настила" if rules.data.get("quay_pin", false) else _hint()


func _hint() -> String:
	return str(_scene().objective) if _scene().get("tour", false) else rules.hint()


func travel_goal(id: String) -> String:
	return nav.target_hop(_destination(), id) if rules.data.tracked and rules.data.route_help else ""


func _near(scene: Dictionary, at: Vector3) -> bool:
	if scene.is_empty() or not story.room.is_empty() or game.driving or world.in_transit():
		return false
	var point := nav.waypoint(scene.site)
	if not point.is_finite():
		return false
	var radius := 1.45 if scene.site == "banquet_horn" else 2.65
	if at.distance_squared_to(point) < radius * radius and Reach.clear(game.get_world_3d(), at, point):
		return true
	if scene.site == "banquet_horn" or at.distance_squared_to(point) > 18. or not cast.actors_key.begins_with(str(scene.site) + "/"):
		return false
	var actor: Node3D = cast.cast.get(scene.speaker)
	return is_instance_valid(actor) and at.distance_squared_to(actor.global_position) < 3.25 and Reach.clear(game.get_world_3d(), at, actor.global_position)


func spot(at: Vector3) -> String:
	if not rules.campaign.progress.ending.is_empty():
		return ""
	if quay.nearby(at):
		return Toss.KEY
	var scene := _scene()
	if scene.is_empty() and not rules.data.get("quay_pin", false):
		return ""
	if rules.data.phase not in ["deliver", "posters"] and _near(scene, at):
		if scene.get("public", false):
			return str(scene.site)
		return PREFIX + str(scene.site)
	if rules.data.tracked and rules.data.route_help and world.transport != null:
		var hop := nav.next_stop(_destination(), true)
		# At village stops the bench and low roof extend beyond 3 m
		# diagonally. Board from the open side, within the ticket zone.
		if not hop.is_empty() and at.distance_squared_to(hop.at) < 4.4 * 4.4:
			world.location = str(hop.from)
			return "stop"
	return ""


func prompt(id: String) -> String:
	if id == Toss.KEY:
		return quay.prompt()
	if id.trim_prefix(PREFIX) != str(_scene().get("site", "")):
		return ""
	return "E   ·   " + str(_scene().name)


func interact(id: String) -> bool:
	if id != spot(game.player.global_position):
		return false
	if id == Toss.KEY:
		rules.data.erase("quay_pin")
		quay.panel()
		return true
	_panel()
	return true


func _panel(feedback := "") -> void:
	var scene := _scene()
	if not _near(scene, game.player.global_position):
		game._close()
		return
	var menu := tour.menu() if scene.get("tour", false) else rules.menu()
	var rows := []
	var key := rules.stamp()
	speaker = str(scene.speaker)
	cast.update(0.0, scene)
	cast.talk(speaker)
	for option: Array in menu.rows:
		var verb := str(option[0])
		var run := _trial.bind(key, verb) if verb.begins_with("play_") else _commit.bind(key, verb)
		if verb == "field":
			run = _field.bind(key)
		rows.append([str(option[1]), run])
	if world.PLACES.has(scene.site):
		rows.append(["Другие дела здесь", world.interact.bind(str(scene.site))])
	if rules.data.phase == "route":
		rows.append(["Выбрать другое дело", _routes])
	elif scene.get("tour", false):
		rows.append(["Другой выпуск", town_journal])
	elif rules.data.phase == "load" and not rules.task_free():
		rows.append(["Открыть журнал", journal])
	rows.append(["Отойти", game._close])
	var who := str(menu.title)
	if who.is_empty():
		who = str(Story.ACTOR_NAMES.get(speaker, scene.name))
	var body := (feedback + "\n\n" if not feedback.is_empty() else "") + str(menu.body)
	if scene.get("tour", false) and preload("res://core/correspondent/entry.gd").open(self, scene, who, body, rows):
		return
	if not scene.get("tour",false) and _hands(scene,menu,"serial_talk",_chapter_line(),who,body,rows):
		return
	game._open("serial_talk", _chapter_line(), who, body, rows)


func _hands(site: Dictionary, menu: Dictionary, panel: String, chapter: String, who: String, body: String, rows: Array) -> bool:
	var view := Passage.new()
	if view.begin(self,site,menu,panel,chapter,who,body,rows):
		action_view = view
		return true
	view.free()
	return false


func _trial(key: String, verb: String) -> void:
	var available := tour.can_act(key, verb) if _scene().get("tour", false) else rules.can_act(key, verb)
	if not available or not _near(_scene(), game.player.global_position):
		game._close()
		return
	var kind := verb.trim_prefix("play_")
	var panel := Trial.new()
	panel.setup(kind, _commit.bind(key, verb), game.sound, int(rules.data.revision))
	var rows := []
	if kind == "print":
		for i in 3:
			rows.append(["Корешок %d" % [i + 1], panel.submit.bind(i)])
	else:
		rows.append([Trial.HIT[kind], panel.submit])
	rows.append(["Назад к разговору", _panel])
	speaker = ""
	game._open("serial_trial", _chapter_line(), Trial.TITLES[kind], Trial.BODY[kind], rows)
	game.hud.add_panel_content(panel)
	if kind == "crane" and _scene().get("site") == "fairground":
		machine.show_trial(panel)


func _field(key: String) -> void:
	var scene := _scene()
	if game.mode != "modal" or game.panel != "serial_talk" or not scene.get("tour", false):
		return
	if not tour.can_act(key, "field") or not _near(scene, game.player.global_position):
		game._close()
		return
	var id := tour.town()
	var challenge := Assignment.new(id, int(tour.data.jobs[id].issued))
	var view := Field.new()
	view.bind_world(self)
	assignment_view = view
	speaker = ""
	var staff := []
	for person: String in scene.people.slice(0,2):
		staff.append(story.population.current_profile(person))
	game._open("serial_field", _chapter_line(), challenge.title, "", [])
	game.hud.overlay.add_child(view)
	view.start(challenge, tour.place(id), _panel, _commit.bind(key, "field", challenge), game.sound,
		bool(game.hud.reduced), bool(game.hud.touch), staff)


func _commit(key: String, verb: String, assignment: Assignment = null, proof := {}) -> void:
	if game.mode != "modal" or game.panel not in ["serial_talk", "serial_trial", "serial_field"] or rules.stamp() != key:
		return
	if (game.panel == "serial_field") != (verb == "field"):
		return
	var scene := _scene()
	if not _near(scene, game.player.global_position):
		game._close()
		return
	var ending := str(rules.data.ending)
	var count: int = rules.data.cases.size()
	var paper: bool = scene.get("tour", false)
	var witnesses := {} if paper else Receipts.witness(self,scene)
	var accepted := tour.act(key, verb, cast.cast.keys(), assignment) if paper else rules.act(key, verb)
	if not accepted:
		game._close()
		game.hud.message(rules.last_line if rules.last_line != "" else "Ситуация изменилась. Поговори ещё раз.")
		return
	if not paper:
		Receipts.write(self,witnesses,verb,proof)
	if ending == "" and rules.data.ending != "":
		shot = Shot.new()
		shot.start(world, cast, epilogue())
		return
	if rules.data.phase in PIER:
		_prepare_pier()
	if verb == "borrow_car":
		world.park_work_car()
	game._close()
	if rules.data.phase == "deliver":
		world.start_favor()
	_notice()
	cast.update(0.0, _scene())
	if rules.campaign.progress.ending == "reputation":
		story.show_reputation_result()
	elif paper and verb == "credit":
		_refusal(scene)
	elif paper and verb in ["keep", "return"] and tour.data.jobs[scene.town].phase == "desk":
		_published(str(scene.town))
	elif rules.data.phase == "route" and (count < rules.data.cases.size() or scene.site == "family_door"):
		_routes()
	elif _scene().get("site") == scene.site:
		_panel(rules.last_line)


func _notice() -> void:
	game._update_props()
	game._save()
	game.hud.message(rules.last_line)
	game.sound.effect("terminal")


func _chapter_line() -> String:
	if not tour.town().is_empty():
		return "ГАЗЕТА   /   " + tour.title(tour.town()).to_upper()
	if rules.data.ending != "":
		return "ПОСЛЕ ПРОВОДОВ   /   " + rules.title().to_upper()
	return "ГЛАВА %02d   /   %s" % [rules.chapter(), rules.title().to_upper()]


func journal() -> void:
	speaker = ""
	var rows := []
	var body := ""
	var active := not _scene().is_empty()
	if active:
		body = _hint()
		var extra := nav.text(_scene(), bool(rules.data.route_help))
		if extra != "":
			body += "\n" + extra
		rows.append(["Показать путь", _track.bind(true)])
		if game.trips.reason().is_empty():
			rows.append(["Подъехать по делу  ·  H", _ride_menu])
		elif rules.data.phase == "deliver":
			body += "\nДонеси коробку через дорогу пешком. Без премии работу всё равно оплатят."
	var ticket := nav.reserved()
	if not ticket.is_empty():
		var paid := int(ticket.get("paid", 0))
		var label := "Сдать билет до «%s»" % nav.name_of(ticket.to)
		if paid > 0:
			label += "  ·  вернуть %s ₽" % Story.money(paid)
		rows.append([label, _return_ticket.bind(str(ticket.id))])
	if rules.data.phase in ["route", "done"] and not rules.route_ids().is_empty():
		rows.append(["Дела в крае  ·  %d из 7" % rules.data.cases.size(), _routes])
	if rules.data.ending != "":
		rows.append(["Чёрт всего края  ·  %d из 20" % rules.campaign.reputation.count(), town_journal])
		if not tour.data.articles.is_empty():
			rows.append(["Газетные вырезки", _articles])
		rows.append(["Вспомнить финал", _credits])
		if not WhatIf.plans(rules.data.get("at_desk", {})).is_empty():
			rows.append(["Что, если…", alternative])
	if rules.data.phase in PIER or rules.data.ending != "" or rules.data.get("quay_pin", false):
		var label := "Круговая порука  ·  рекорд %d" % int(quay.run.book.best)
		rows.append(["Снять метку аттракциона", _track.bind(true)] if rules.data.get("quay_pin", false) else [label, track_toss])
	if not world.state.task.is_empty() and rules.data.phase != "deliver":
		rows.append(["Отменить поручение  ·  " + str(world.state.task.label), _cancel_task])
	if not rules.data.history.is_empty():
		if rules.data.phase == "route" and rules.data.ending == "":
			body += "\n\nПечатей %d/3. В кассе %s ₽ из 100 000 ₽." % [rules.data.cases.size(), Story.money(rules.fund())]
		elif tour.town().is_empty() and rules.data.ending == "":
			var last: Dictionary = rules.data.history.back()
			body += ("\n\n" if not body.is_empty() else "") + str(last.line)
		elif not active:
			body = "Проводы позади. " + str(rules.data.result.get("subtitle", "")).trim_suffix(".") + "."
		rows.append(["Дневник Артёма", _archive])
	if not rules.data.relations.is_empty():
		rows.append(["Кто что запомнил", _relations])
	if not rules.data.fund_history.is_empty():
		rows.append(["Общая касса  ·  %s ₽" % Story.money(rules.fund()), _accounts])
	if active:
		rows.append(["Идти напрямую" if rules.data.route_help else "Подсказывать пересадки", _directions])
		if rules.data.tracked:
			rows.append(["Скрыть маршрут", _track.bind(false)])
	if not _records().is_empty() and not game.driving and not world.in_transit() and story.room.is_empty():
		rows.append(["Тренировки  ·  %d" % _records().size(),_workshop])
	if not rules.data.get("orders",{}).is_empty():
		body+="\nНа праздник из своего кармана %s ₽." % Story.money(Supplies.total(rules))
	rows.append(["Закрыть", game._close])
	game._open("serial_journal", _chapter_line(), "За мой счёт", body, rows)


func _ride_menu() -> void:
	if game.panel != "serial_journal" or _scene().is_empty():
		return
	_track(true)
	game.trips.menu()


func _return_ticket(id: String) -> void:
	if game.panel != "serial_journal" or nav.reserved().get("id", "") != id:
		return
	if nav.tickets.cancel("hero"):
		world.transport.advance()
		game._save()
		journal()


func _credits() -> void:
	if story.has_method("serial_credits"):
		story.serial_credits(epilogue())
	else:
		game._open("serial_end", "ЗА МОЙ СЧЁТ", epilogue().title, epilogue().body, [["Назад", journal]])


func alternative(plan := "", id := "") -> void:
	if rules.data.ending == "":
		return
	var seat: Dictionary = rules.data.get("at_desk", {})
	var paths := WhatIf.plans(seat)
	if paths.is_empty():
		return
	var rows := []
	var note := ""
	var kicker := "ЧТО, ЕСЛИ…    /    ВООБРАЖЕНИЕ АРТЁМА"
	speaker = ""
	if not paths.has(plan):
		note = "У кассы у тебя было %s ₽, в конверте двора %s ₽. Михалыч спросил, кто платит за катер. Помнишь?" % [
			Story.money(int(seat.cash)), Story.money(int(seat.fund))]
		note += "\n\nМожно представить другой ответ. В твоей партии ничего не изменится."
		for key: String in paths:
			rows.append([paths[key].label, alternative.bind(key)])
		rows.append(["Назад в журнал", journal])
		game._open("serial_alternative", kicker, "Если бы я тогда…", note, rows)
		return
	var ticket: Dictionary = paths[plan]
	if not ticket.ids.has(id):
		note = "Михалыч кивает. «С кем поедешь?»" if ticket.paid == 100000 else "Михалыч убирает билет. «А остаток куда?»"
		if ticket.paid == 50000:
			note += " Пятьдесят тысяч за бронь останутся у капитана."
		if ticket.paid == 100000 and not ticket.ids.has("surprise"):
			note += "\n\nМама не взяла бы штурвал. Для этого нужно было поставить её в списке первой и сохранить доверие её и Риты."
		for choice: String in ticket.ids:
			rows.append([WhatIf.TITLES[choice], alternative.bind(plan, choice)])
		rows.append(["Обратно к кассе", alternative])
		game._open("serial_alternative", kicker, ticket.label, note, rows)
		return
	var result := WhatIf.preview(seat, plan, id)
	note = "%s\n\n%s\n%s" % [result.body, result.ledger, "\n".join(result.lines)]
	rows.append(["Другой ответ", alternative.bind(plan)])
	rows.append(["Обратно к кассе", alternative])
	rows.append(["Вернуться в журнал", journal])
	game._open("serial_alt_" + id, kicker, result.title, note, rows)


func _routes() -> void:
	speaker = ""
	var rows := []
	for id: String in rules.route_ids():
		var route: Array = Story.ROUTES[id]
		var mark := "◆   " if id == rules.data.selected else ""
		if rules.data.route_steps.has(id):
			mark = "↪   "
		rows.append([mark + str(route[1]) + "  ·  " + str(route[0]), _select_preview.bind(id)])
	rows.append(["Назад в журнал", journal])
	var label := "В кассе %s ₽ из 100 000 ₽. Собери три печати из семи. Другие дела останутся после проводов." % Story.money(rules.fund())
	var title := "Печати  ·  %d из 3" % rules.data.cases.size()
	if rules.data.ending != "":
		label = "Деньги за эти печати вернутся в кассу взаимопомощи. Своё вознаграждение получишь на месте."
		title = "Дела края  ·  %d из 7" % rules.data.cases.size()
	elif rules.diverted() > 0:
		label += "\nТы отложил себе %s ₽. Для рейса эту сумму нужно вернуть." % Story.money(rules.diverted())
	if _hands({},{},"serial_routes","ЗА МОЙ СЧЁТ   /   КРАЙ",title,label,rows):
		return
	game._open("serial_routes", "ЗА МОЙ СЧЁТ   /   КРАЙ", title, label, rows)


func _select_preview(id: String) -> void:
	var route: Array = Story.ROUTES[id]
	var body := str(route[3])
	if rules.data.route_steps.has(id):
		var step := str(rules.data.route_steps[id])
		body += "\n\nПродолжить с того же шага. " + str(Story.JOURNEYS[step][2]) + "."
	elif id == "garage":
		body += "\n\nВодитель автобуса в Ольховку помнит пассажиров. Покажи Петровичу билет."
	elif id == "depot":
		body += "\n\nБилет электрички подойдёт для сверки. Без него придётся сравнить оттиски."
	elif id == "island" and not rules.campaign.progress.missions.has("m11"):
		body += "\n\nЗаодно можно списать личные кредиты. Собери договоры дома и приезжай на пароме. Адвокат поможет, если есть просрочка или два кредита."
	if rules.data.ending == "":
		body += "\nПечать принесёт в общую кассу до 20 000 ₽."
	game._open("serial_route", str(route[1]).to_upper(), route[0], body, [
		["Проложить маршрут", _choose_route.bind(id)],
		["К другим делам", _routes],
	])


func _choose_route(id: String) -> void:
	if rules.select_route(id):
		tour.stop()
		_track(true)
	else:
		journal()


func track_toss() -> void:
	_track(true, true)


func _track(enable: bool, attraction := false) -> void:
	rules.data.quay_pin = attraction
	rules.data.tracked = enable
	if enable:
		game.switch_pin()
		game.dinner.state.erase("chosen_street")
		for key in ["refusal_pin", "map_venue", "brod_destination", "night_destination", "person_destination",
				"garage_pin", "trade_destination"]:
			world.state.erase(key)
		world.errands.rules.track("")
		world.roadside.story.state.tracking = false
		world.malls.accounts.book.erase("destination")
		world.property.registry.records.pin = ""
		story.conflict.state.fairground_pin = false
	game._close()
	game._save()
	game.hud.message(objective() if enable else "J   ·   Вернуться к маршруту")


func _directions() -> void:
	rules.data.route_help = not rules.data.route_help
	_track(true)


func _cancel_task() -> void:
	if not world.state.task.is_empty() and rules.data.phase != "deliver":
		var id := str(world.state.task.get("person", ""))
		if id != "" and world.state.promises.has(id):
			world.state.promises[id].status = "broken"
			story.population.observe("broken_promise", str(world.state.task.end), rules.now(), [id])
		world.state.task = {}
		game._update_props()
		game._save()
	journal()


func _archive(page := 0) -> void:
	var lines := []
	for row: Dictionary in rules.data.history:
		lines.append("%02d   ·   %s\n%s" % [row.chapter, row.title, row.line])
	for row: Dictionary in rules.data.outings:
		lines.append("После проводов   ·   %s\n%s" % [row.title, row.line])
	_pages("Дневник Артёма", lines, page, _archive)


func _relations(page := 0) -> void:
	var lines := []
	for row: Dictionary in rules.data.relations:
		var name := str(Story.ACTOR_NAMES.get(row.id, story.population.people.get(row.id, {}).get("name", "Сосед")))
		var value := int(row.change)
		lines.append("%s   ·   доверие %+d\n%s" % [name, value, row.line])
	_pages("Кто что запомнил", lines, page, _relations)


func _accounts() -> void:
	var lines := []
	for item: Dictionary in rules.data.fund_history:
		lines.append("%s   +%s ₽" % [item.label, Story.money(int(item.amount))])
	var paid := int(rules.campaign.progress.dock_paid)
	lines.append("Капитану внесено   %s ₽" % Story.money(paid))
	if rules.data.flags.get("self_paid", false):
		lines.append("Лично за рейс   100 000 ₽")
		var reimbursed := int(rules.data.get("at_desk", {}).get("diverted", 0))
		if reimbursed > 0:
			lines.append("Возмещено за печати   %s ₽" % Story.money(reimbursed))
	elif rules.data.ending == "":
		var promised := maxi(0, 3 - int(rules.data.cases.size())) * Serial.STIPEND
		var needed := maxi(0, 100000 - paid - rules.fund() - promised)
		if promised > 0:
			lines.append("За оставшиеся печати   до %s ₽" % Story.money(promised))
		if needed > 0:
			lines.append("К посадке добавь свои   %s ₽" % Story.money(needed))
	if rules.data.ending != "":
		if paid < 100000 or rules.data.flags.get("self_paid", false):
			lines.append("Остаток сдан в кассу взаимопомощи.")
	if rules.data.flags.has("premium"):
		lines.append("Премия организатору   %s ₽" % Story.money(int(rules.data.flags.premium)))
	game._open("serial_accounts", "ЗА МОЙ СЧЁТ", "Общая касса  ·  %s ₽" % Story.money(rules.fund()), "\n".join(lines), [["Назад", journal]])


func _pages(title: String, lines: Array, page: int, turn: Callable) -> void:
	var rows := []
	var size := 4
	if page * size + size < lines.size():
		rows.append(["Раньше", turn.bind(page + 1)])
	if page > 0:
		rows.append(["Позже", turn.bind(page - 1)])
	rows.append(["Назад в журнал", journal])
	lines.reverse()
	var text := "\n\n".join(lines.slice(page * size, page * size + size))
	game._open("serial_history", "ЗА МОЙ СЧЁТ   /   ЛИСТ %d" % (page + 1), title, text, rows)


func _next_editions(id: String, rows: Array) -> void:
	var next := tour.next_town(id)
	if not next.is_empty():
		rows.append(["Следующий выпуск  ·  " + tour.place(next), _edition.bind(next, _district(next))])
	rows.append(["Все выпуски", town_journal.bind(_district(id))])


func _district(id: String) -> int:
	return maxi(0, floori(Tour.NEWS.keys().find(id) / 5.0))


func _published(id: String) -> void:
	var job: Dictionary = tour.data.jobs[id]
	var text := str(tour.data.articles.back().line)
	if job.acted or job.kept:
		text += "\n\nДо отказа остался один поступок. " + ("Сорви дело при трёх местных." if job.kept else "Оставь чужую вещь себе.")
	else:
		text += "\n\nДоверие сохранилось. В следующем номере можно сменить город."
	var rows := []
	_next_editions(id, rows)
	rows.append(["Ещё один номер здесь", _track.bind(true)])
	rows.append(["Отложить газету", _put_away])
	game._open("serial_published", "ВЫПУСК ГОТОВ   /   " + tour.place(id).to_upper(), tour.title(id), text, rows)


func _refusal(scene: Dictionary) -> void:
	speaker = str(scene.speaker)
	var rows := []
	var text := str(rules.last_line)
	if scene.town == "bereg" and not world.mayor.state.betrayed:
		text += "\nОбойди все пять проходных, возьми договор у мэра и собери подписи. На собрании решится судьба зарплат."
		rows.append(["К проходным и в мэрию", _track.bind(true)])
	_next_editions(str(scene.town), rows)
	rows.append(["Отойти", game._close])
	game._open("serial_refusal", "ОТКАЗ   /   %s   /   %d ИЗ 20" % [tour.place(scene.town).to_upper(), tour.rep.count()],
		story.population.people[speaker].name, text, rows)


func _articles(page := 0) -> void:
	var lines := []
	for article: Dictionary in tour.data.articles:
		lines.append("%s   ·   %s\n%s" % [tour.place(article.town), article.title, article.line])
	_pages("Газетные вырезки", lines, page, _articles)


func town_journal(page := 0) -> void:
	if rules.data.ending == "":
		journal()
		return
	speaker = ""
	var towns := Tour.NEWS.keys()
	var rows := []
	for i in range(page * 5, page * 5 + 5):
		var id := str(towns[i])
		var name := tour.place(id)
		var label := ("◆ " if tour.town() == id else "") + name + "  ·  " + tour.local_status(id)
		rows.append([label, _edition.bind(id, page)])
	rows.append(["Следующий район   ·   %d/4" % (page + 1), town_journal.bind((page + 1) % 4)])
	rows.append(["Назад в журнал", journal])
	var body := "Редакция ищет внештатника. Честный выпуск приносит 950 ₽. Для дурной славы сорви дело при трёх местных, зажми чужую вещь и попроси газету в долг."
	if "bereg" in towns.slice(page * 5, page * 5 + 5):
		body += "\nВ Кунисе после отказа ещё нужно добраться до мэрии и присвоить фонд зарплаты."
	game._open("serial_paper", "ГАЗЕТА   /   КРАЙ   /   %d ИЗ 20" % tour.rep.count(), tour.place(towns[page * 5]), body, rows)


func _edition(id: String, page: int) -> void:
	var rows := []
	var job: Dictionary = tour.data.jobs.get(id, {})
	var text := str(Tour.NEWS[id][3])
	if job.get("refusal", "") != "":
		text = str(job.refusal)
	if job.has("dispatch"):
		var item: Dictionary = job.dispatch
		text += "\n\nРепортаж · %s · %.1f с\n%s %s" % [item.outcome, item.elapsed,
			story.population.people[item.witness].name, item.quote]
	else:
		var field: Array = Assignment.EDITIONS[id]
		text += "\n\nВживую · %s. Выбери, что попадёт в газету. «%s» или «%s»." % [field[2], field[3], field[4]]
	if id == "bereg" and job.get("phase") == "deal":
		if world.mayor.state.betrayed:
			text += "\nПосле собрания редактор ждёт тебя у остановки."
		else:
			text += "\n" + str(world.mayor.offer().line)
	if job.get("phase") != "closed" and not (job.get("phase") == "deal" and tour.rep.data.qualified.has(id)):
		rows.append(["Проложить маршрут", select_town.bind(id)])
	if not job.get("debt", "").is_empty():
		var due := rules.ledger.amount_due(job.debt, rules.now())
		text += "\nЗа вещь осталось вернуть %d ₽." % due if due > 0 else "\nДолг за вещь погашен."
	if id == tour.town():
		rows.append(["Отложить выпуск", _put_away])
	rows.append(["К списку выпусков", town_journal.bind(page)])
	game._open("serial_edition", "%s   /   %s" % [tour.place(id).to_upper(), tour.local_status(id).to_upper()], tour.title(id), text, rows)


func _put_away() -> void:
	tour.stop()
	game._close()
	game._save()


func select_town(id: String) -> void:
	if tour.data.jobs.get(id, {}).get("phase") == "closed":
		_edition(id, _district(id))
		return
	if tour.choose(id):
		_track(true)


func focused_town() -> String:
	return tour.town()



func _order(key: String, product: String, return_pick: int) -> void:
	if game.mode!="modal" or game.panel!="serial_talk" or not _near(_scene(),game.player.global_position):
		game._close()
		return
	if not Supplies.order(rules,key,product):
		game._close()
		game.hud.message("Заказ не принят. Проверь деньги и список покупок.")
		return
	if product=="shawl" and is_instance_valid(cast.cast.get("valentina")):
		Treats.accessory(rules,cast.cast.valentina)
	if _party:
		gifts.set_table(self)
	game.sound.cue("pay",-15.)
	game._close()
	_notice()
	_panel(rules.last_line)
	if is_instance_valid(action_view) and game.mode=="passage" and not action_view._closing:
		action_view._prepare(clampi(return_pick,0,action_view.plan.choices.size()-1))


func _workshop(page:=0) -> void:
	var list:=_records()
	if list.is_empty():
		journal()
		return
	var pages:=ceili(list.size()/6.)
	page=posmod(page,pages)
	var rows:=[]
	for i in range(page*6,mini(list.size(),page*6+6)):
		var id:=str(list[i])
		var score:Dictionary=rules.data.hands[id]
		var label:="%s  ·  %.2f с  ·  промахов %d" % [Plan.CARDS[id][0],score.best,score.misses]
		rows.append([label,_practice.bind(id,page)])
	if pages>1:
		rows.append(["Следующие",_workshop.bind(page+1)])
		rows.append(["Предыдущие",_workshop.bind(page-1)])
	rows.append(["В журнал",journal])
	game._open("serial_workshop","ТРЕНИРОВКИ  ·  %d / %d" % [page+1,pages],"Мои результаты",
			"Без расходов и изменения сюжета. Выше ценится точность, затем скорость.",rows)


func _records() -> Array:
	var list:=[]
	for id: String in rules.data.get("hands",{}):
		if Plan.CARDS.has(id):
			list.append(id)
	return list


func _practice(verb:String,page:int) -> void:
	var rows:=[["К тренировкам",_workshop.bind(page)],["Закрыть",game._close]]
	if not _hands({},{"verb":verb},"serial_practice","ЗА МОЙ СЧЁТ  /  ПРОБА","Личный рекорд",
			"Можно повторять сколько угодно. Время и промахи запишутся, деньги останутся у тебя.",rows):
		_workshop(page)
