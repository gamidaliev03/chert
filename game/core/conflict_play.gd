extends RefCounted

const Incidents := preload("res://sim/incidents.gd")
const Perception := preload("res://sim/perception.gd")
const Reach := preload("res://core/interaction_reach.gd")
const OFFICER := "yuri_lavrin"
const EYE_HEIGHT := 1.55
const RECOGNITION_TIME := 1.65
const HOLD_LAST_VIEW := 2.4
const FULL_HEALTH := 100
const REPLY_DAMAGE := 30
const PROP_DAMAGE := 45
const CASUALTY_VIEW_DISTANCE := 30.0
const QUICK_REACH := 1.85
const POP_REACH := 5.5
const PROP_VENDOR_RANGE := 24.0
const Wardrobe := preload("res://characters/wardrobe.gd")

var district
var game
var story
var incidents: Incidents
var state: Dictionary
var opponent: Node3D
var officer: Node3D
var officer_case := ""
var noticed := 0.0
var _last_seen := Vector3.INF
var _time_out_of_view := 0.0
var _scan_time := 0.0
var borrowed := false
var facing := 0.0
var bodies: Dictionary = {}
var suppressed: Dictionary = {}
var displayed_sentence := -1
var sentence_tick := 0.0
var prop_booth: Node3D
var prop_seller: Node3D
var prop_seller_id := ""


func _init(chapter: Node) -> void:
	story = chapter
	game = chapter.game
	district = chapter
	incidents = Incidents.new(game.dinner.state)
	state = game.dinner.state.get_or_add("street_conflicts", {
		"serial": 0, "active": {}, "reports": {},
	})
	state.get_or_add("fallen", {})


func active() -> bool:
	return not state.active.is_empty()


func covers(id: String) -> bool:
	return incidents.unavailable(id) or (active() and str(state.active.victim) == id)


func begin(victim: String, site: String, at: Vector3, named: bool, actor: Node3D = null, reach := 3.6) -> void:
	if active() or victim.is_empty() or incidents.unavailable(victim) or game.driving or game.player.seated or not at.is_finite() or game.player.position.distance_to(at) > reach:
		return
	if not Reach.clear(game.get_world_3d(), game.player.position, at):
		return
	var exterior: Vector3 = at if story.room.is_empty() else story.rooms.door(story.room)
	state.serial += 1
	state.active = {"id": "street-%d" % int(state.serial), "victim": victim, "site": site,
		"room": story.room, "street_point": [exterior.x, exterior.y, exterior.z],
		"point": [at.x, at.y, at.z], "named": named, "health": FULL_HEALTH, "turn": 0,
		"wait": 1.18, "guard": 0.0, "recover": 0.0}
	if is_instance_valid(actor):
		_take_actor(actor)
	game._close()
	game.hud.message("ЛКМ / Q — удар · C — защита · отойди, чтобы прекратить драку")
	game._save()


func update(delta: float) -> void:
	var minute := int(story.absolute_minute)
	if hero_dead():
		show_death_result()
		return
	if serving_sentence():
		show_prison_result()
		return
	var changed := incidents.advance_cases(minute)
	_update_casualties()
	_update_prop_vendor()
	if story.room == "custody":
		if active():
			_finish(_is_down())
		var case_id := str(incidents.data.active)
		if not case_id.is_empty() and incidents.advance(minute, story.campaign.reputation.count()):
			if serving_sentence():
				show_prison_result()
				game._save()
			else:
				_release()
				var trial: Dictionary = incidents.case_record(case_id).get("trial", {})
				if not trial.is_empty():
					var line := "Суд оправдал героя. Можно выйти через коридор."
					game.hud.message(line)
		elif changed:
			game._save()
		return
	if active():
		if str(state.active.get("room", "")) == story.room:
			_advance_fight(delta)
		else:
			_finish(_is_down())
	_advance_reports(minute)
	if not active() and story.room.is_empty() and not game.driving:
		_watch(delta, minute)
	elif is_instance_valid(officer):
		_remove_officer()
	if changed:
		game._save()


func prompt() -> String:
	if _is_down():
		return "E   ·   Пострадавший без сознания"
	if float(state.active.get("wait", 1.0)) < .32:
		return "C   ·   Защита"
	if float(state.active.get("recover", 0.0)) > 0.0:
		return "C   ·   Закрыться"
	var hint := "ЛКМ / Q · Удар   C · Защита"
	if state.get("bar", false):
		hint += "   V · Арматура"
	if int(state.get("charges", 0)) > 0:
		hint += "   G · Хлопок (%d)" % int(state.charges)
	return hint


func defend() -> void:
	if active() and not _is_down():
		state.active.guard = .86
		game.player.visual.call("gesture", "guard")


func answer(with_bar := false) -> void:
	if not active():
		return
	if _is_down():
		if not with_bar:
			_casualty_panel()
		return
	var fight: Dictionary = state.active
	if with_bar and not bool(state.get("bar", false)):
		game.hud.message("Театральную арматуру продают на старой ярмарке.")
		return
	if not is_instance_valid(opponent) or game.player.position.distance_to(opponent.global_position) > QUICK_REACH:
		game.hud.message("Подойди ближе или уйди.")
		return
	if not Reach.clear(game.get_world_3d(), game.player.position, opponent.global_position):
		return
	if float(fight.wait) < .27 or float(fight.get("recover", 0.0)) > 0.0:
		game.hud.message("Успей закрыться и ответить после выпада.")
		return
	fight.last_action = "stage_bar" if with_bar else "reply"
	fight.health = maxi(0, _health(fight) - (PROP_DAMAGE if with_bar else REPLY_DAMAGE))
	fight.recover = .85 if with_bar else .46
	game._update_props()
	game.player.visual.call("gesture", "swing")
	opponent.call("gesture", "flinch")
	game.sound.effect("arcade_hit")
	if game.has_method("impact_reply"):
		game.impact_reply(opponent.global_position,true)
	if int(fight.health) < Incidents.UNCONSCIOUS_HP:
		_fall()
	else:
		game.hud.message("Он отступил на шаг, но остался.")
		game._save()


func provoke() -> void:
	quick_reply()


func quick_reply() -> bool:
	if not _can_start():
		return false
	if active():
		if _is_down():
			game.hud.message("Человек без сознания. E — проверить состояние.")
			return false
		answer()
		return true
	var actor := _visible_actor("", game.player.global_position, QUICK_REACH)
	if actor == null:
		game.player.visual.call("gesture", "swing")
		game.sound.effect("sleeve")
		game.hud.message("Удар мимо. Подойди и повернись к человеку.")
		return true
	if not _begin_on(actor):
		return false
	answer()
	return true


func tool_strike() -> void:
	if not _can_start():
		return
	if not state.get("bar", false):
		game.hud.message("Арматуры в руках нет. Старая ярмарка отмечается через Чёртофон.")
		return
	if not active():
		var target := _visible_actor("", game.player.global_position, QUICK_REACH)
		if target == null:
			game.hud.message("Рядом никого. Подойди и повернись к человеку.")
			return
		if not _begin_on(target):
			return
	answer(true)


func action_hint() -> String:
	if not _can_start():
		return ""
	if active():
		var who := str(story.population.people.get(str(state.active.victim), {}).get("name", "Соперник"))
		return "%s · %d / 100" % [who, _health(state.active)]
	var person := _visible_actor("", game.player.global_position, POP_REACH)
	if person == null:
		return ""
	var distance: float = game.player.global_position.distance_to(person.global_position)
	var id := str(person.get_meta("resident_id", ""))
	var who := str(story.population.people.get(id, {}).get("name", "Прохожий"))
	return "%s · %.1f м%s" % [who, distance, " · в пределах удара" if distance <= QUICK_REACH else ""]


func _can_start() -> bool:
	return not game.driving and not game.player.seated and story.room != "custody" and (story.region == null or (not story.region.in_transit() and not story.region.rotor.riding()))


func _venue_site(actor: Node3D) -> String:
	if is_instance_valid(prop_seller) and actor == prop_seller:
		return "fairground"
	return story.region.venues.physical_host_site(actor) if story.region != null else ""


func _at_casino(site: String) -> bool:
	return story.region != null and story.region.venues.is_casino(site)


func _begin_on(actor: Node3D, reach := 3.6) -> bool:
	var id := str(actor.get_meta("resident_id"))
	var site := str(story.room)
	if site.is_empty():
		site = _venue_site(actor)
		if site.is_empty():
			site = "do_poluchki" if game.visit_was_inside else str(story.street_people.area)
	if story.region != null and story.region.roadside.cast.get(id) == actor:
		story.region.roadside._argue(id)
		return false
	var familiar: bool = id in ["valentina", "ambulance_chief", "sanya", "timur", "olya"] or story.week.state.met.has(id)
	if not familiar and story.region != null:
		familiar = story.region.venues.host_received_guest(site, id)
	begin(id, site, actor.global_position, familiar, actor, reach)
	return active()


func _visible_actor(id: String, at: Vector3, reach: float) -> Node3D:
	var best: Node3D
	var closest := reach
	var forward := Vector3.FORWARD.rotated(Vector3.UP, float(game.player.heading))
	for actor: Node3D in game.get_tree().get_nodes_in_group("conflict_residents"):
		if not actor.is_visible_in_tree() or actor.is_queued_for_deletion() or not actor.has_meta("resident_id"):
			continue
		if incidents.unavailable(str(actor.get_meta("resident_id"))):
			continue
		var diff := actor.global_position - at
		if not id.is_empty() and str(actor.get_meta("resident_id")) != id:
			continue
		var distance := diff.length()
		if distance > closest or (id.is_empty() and distance > .35 and forward.dot(diff.normalized()) < .28):
			continue
		if Reach.clear(game.get_world_3d(), at, actor.global_position):
			best = actor
			closest = distance
	return best


func _take_actor(actor: Node3D) -> void:
	opponent = actor
	borrowed = true
	facing = actor.rotation.y


func _clear_opponent() -> void:
	if is_instance_valid(opponent):
		if borrowed:
			opponent.rotation.y = facing
		else:
			opponent.hide()
			opponent.queue_free()
	opponent = null
	borrowed = false


func dispose() -> void:
	_clear_opponent()
	_remove_officer()
	for victim: String in bodies.keys():
		_remove_body(victim)
	_restore_residents(true)
	_remove_prop_vendor()


func prop_refusal() -> String:
	if not is_instance_valid(story.street_people) or story.street_people.wire==null:
		return ""
	var news = story.street_people.wire
	var left: int = news.probation()
	if left>0:
		return "До конца условного срока ничего не продаю. Ещё %d ч %02d мин."%[floori(left/60.),left%60]
	if news.infamous():
		return "Весь город уже видел твои фокусы. Ярмарка тебе реквизит больше не выдаст."
	return ""


func buy_prop(kind: String) -> void:
	if not props_on_sale() or kind not in ["stage_popper", "stage_bar"] or not prop_refusal().is_empty():
		return
	if not prop_counter_near(game.player.position, 3.0):
		return
	var popper := kind == "stage_popper"
	if (popper and int(state.get("charges", 0)) > 0) or (not popper and state.get("bar", false)):
		return
	var price := 240 if popper else 160
	if story.campaign.ledger.transfer("hero", "fairground", price, kind):
		if popper:
			state.charges = 3
		else:
			state.bar = true
		state.fairground_pin = false
		story.population.observe("stage_prop_purchase", "fairground", int(story.absolute_minute), [prop_seller_id],
			{"item": kind, "amount": price})
		game.sound.effect("terminal")
		game.hud.message("G в ссоре — выстрел реквизитом. Три хлопка." if popper else "V в ссоре — отпор театральной арматурой.")
		game._save()
	else:
		game.hud.message("У прилавка просят %d ₽." % price)
	game._close()


func props_on_sale() -> bool:
	if not is_instance_valid(_prop_landscape()):
		return false
	return not incidents.unavailable(seller())


func seller() -> String:
	if prop_seller_id.is_empty():
		prop_seller_id = str(story.population.venue_staff("brod", "fairground")[0])
	return prop_seller_id


func prop_counter() -> Vector3:
	var ground := _prop_landscape()
	return ground.call("site", "fairground") if is_instance_valid(ground) else Vector3.INF


func prop_counter_near(at: Vector3, reach := 2.6) -> bool:
	var point := prop_counter()
	return (story.room.is_empty() and not game.driving and point.is_finite() and at.distance_to(point) < reach
		and Reach.clear(game.get_world_3d(), at, point))


func open_prop_counter() -> bool:
	if not props_on_sale() or not prop_counter_near(game.player.position):
		return false
	var denied := prop_refusal()
	if not denied.is_empty():
		var clerk := str(story.population.current_profile(seller()).name)
		game._open("fairground_refusal","СТАРАЯ ЯРМАРКА",clerk,denied,[["Уйти",game._close]])
		if story.street_people.wire.probation()>0:
			game.sound.dialogue("wire_fine",prop_seller,"guard")
		return true
	var rows: Array = []
	if int(state.get("charges", 0)) == 0:
		rows.append(["Сценический травмат «Гастролёр» · 3 хлопка · 240 ₽", buy_prop.bind("stage_popper")])
	if not state.get("bar", false):
		rows.append(["Театральная арматура · 160 ₽", buy_prop.bind("stage_bar")])
	rows.append(["Отойти", game._close])
	var name := str(story.population.current_profile(seller()).name)
	var body := "Открытый прилавок у старого аттракциона. «Гастролёр» и арматура — сценический реквизит."
	game._open("fairground_props", "СТАРАЯ ЯРМАРКА", name, body, rows)
	return true


func _prop_landscape() -> Node3D:
	return story.region.regions if story.region != null else story.landscape


func _update_prop_vendor() -> void:
	var ground := _prop_landscape()
	if not is_instance_valid(ground) or not story.room.is_empty():
		_remove_prop_vendor()
		return
	if is_instance_valid(prop_seller) and opponent == prop_seller:
		return
	var marker: Vector3 = prop_counter()
	if not marker.is_finite() or game.player.position.distance_to(marker) > PROP_VENDOR_RANGE or not props_on_sale():
		_remove_prop_vendor()
		return
	if is_instance_valid(prop_booth):
		return
	prop_booth = Node3D.new()
	prop_booth.name = "Сценический реквизит"
	ground.add_child(prop_booth)
	prop_booth.position = marker + Vector3(1.55, .035, -.52)
	_prop_stand_piece(Vector3(0, .45, .53), Vector3(1.6, .90, .59), Color("#68523d"), true)
	_prop_stand_piece(Vector3(0, .94, .53), Vector3(1.75, .08, .71), Color("#907958"))
	for side in [-1, 1]:
		_prop_stand_piece(Vector3(float(side) * .86, 1.53, .28), Vector3(.055, 1.32, .055), Color("#68523d"))
	_prop_stand_piece(Vector3(0, 2.13, .28), Vector3(1.92, .40, .063), Color("#435c51"))
	prop_seller = game._actor(_look_for(prop_seller_id), prop_booth, Vector3.ZERO, PI)
	prop_seller.set_meta("resident_id", prop_seller_id)
	for side in [-1, 1]:
		var sign := Label3D.new()
		sign.text = "СЦЕНИЧЕСКИЙ РЕКВИЗИТ"
		sign.position = Vector3(0, 2.13, .28 + .042 * float(side))
		sign.rotation.y = 0.0 if side > 0 else PI
		sign.font_size = 26
		sign.pixel_size = .0035
		sign.modulate = Color("#fcdeb1")
		sign.outline_size = 2
		prop_booth.add_child(sign)


func _prop_stand_piece(at: Vector3, size: Vector3, paint: Color, solid := false) -> void:
	var piece := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = paint
	material.roughness = .94
	mesh.material = material
	piece.mesh = mesh
	piece.position = at
	prop_booth.add_child(piece)
	if solid:
		var body := StaticBody3D.new()
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collider.shape = shape
		body.add_child(collider)
		prop_booth.add_child(body)
		body.position = at


func _remove_prop_vendor() -> void:
	if is_instance_valid(prop_booth):
		prop_booth.hide()
		prop_booth.queue_free()
	prop_booth = null
	prop_seller = null


func fire_prop() -> void:
	if _is_down():
		return
	if not _can_start():
		return
	if int(state.get("charges", 0)) <= 0:
		game.hud.message("Зарядов нет. Tab → Старая ярмарка. У прилавка 3 заряда за 240 ₽.")
		return
	if not active():
		if not _can_start():
			return
		var target := _visible_actor("", game.player.global_position, POP_REACH)
		if not is_instance_valid(target):
			state.charges -= 1
			_show_pop(game.player.global_position + Vector3.UP * 1.2 + Vector3.FORWARD.rotated(Vector3.UP, game.player.heading) * 1.1)
			game.hud.message("Хлопок в воздух. Осталось %d." % int(state.charges))
			game._save()
			return
		if not _begin_on(target, POP_REACH):
			return
	var fight: Dictionary = state.active
	if float(fight.get("recover", 0.0)) > 0.0 or not is_instance_valid(opponent):
		return
	var at := opponent.global_position
	if game.player.global_position.distance_to(at) > POP_REACH or not Reach.clear(game.get_world_3d(), game.player.global_position, at):
		game.hud.message("Из-за преграды ничего не видно.")
		return
	state.charges -= 1
	fight.last_action = "stage_pop"
	game._update_props()
	fight.health = maxi(0, _health(fight) - PROP_DAMAGE)
	fight.recover = .85
	opponent.call("gesture", "flinch")
	_show_pop(at + Vector3.UP * 1.1)
	if int(fight.health) < Incidents.UNCONSCIOUS_HP:
		_fall()
	else:
		game.hud.message("Хлопок. Осталось %d." % int(state.charges))
		game._save()


func _show_pop(at: Vector3) -> void:
	game.player.visual.call("gesture", "stage_pop")
	game.sound.effect("stage_pop")
	var flash := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = .11
	ring.outer_radius = .16
	ring.rings = 16
	ring.ring_segments = 5
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color("#ffd072")
	ring.material = paint
	flash.mesh = ring
	game.add_child(flash)
	flash.global_position = at
	flash.rotation.x = PI / 2
	var tween: Tween = flash.create_tween()
	tween.tween_property(flash, "scale", Vector3.ONE * 2.3, .16)
	tween.tween_callback(flash.queue_free)


func custody() -> void:
	if serving_sentence():
		show_prison_result()
		return
	var incident := str(incidents.data.active)
	var line := "Дежурный открыл журнал. Дело останется в журнале и после выхода."
	var rows: Array = []
	var minute := int(story.absolute_minute)
	if incident.is_empty():
		line = "Решётку открыли. Теперь можно выйти через коридор."
	elif incidents.is_fatal_case(incident):
		line = "Дело передано в суд. В журнале сохранились только собранные показания."
		rows.append(["Дождаться суда", _wait_in_custody.bind(incident)])
	else:
		match incidents.bail_status(incident, Incidents.EARRINGS_ID, minute):
			"need_consent":
				rows.append(["Позвонить маме насчёт серёг", _call_mother.bind(incident)])
			"ready":
				rows.append(["Передать мамины серьги под расписку", _pledge.bind(incident)])
			"refused":
				line += "\nМама сказала, что серьги не отдаст."
			"pawned", "missing", "unavailable":
				line += "\nСерёг на руках нет. Предъявить залог не получится."
		rows.append(["Дождаться решения дежурного", _wait_in_custody.bind(incident)])
	rows.append(["Вернуться к решётке", game._close])
	game._open("custody", "ДЕЖУРНАЯ ЧАСТЬ", "Юрий Лаврин", line, rows)


func _advance_fight(delta: float) -> void:
	var fight: Dictionary = state.active
	var at := _point(fight.point)
	var hero: Vector3 = game.player.position
	if hero.distance_to(at) > 6.6 or game.driving:
		_finish(_is_down())
		return
	if _is_down():
		var casualty := incidents.casualty(str(fight.victim))
		if casualty.get("status", "") == "recovered":
			_finish(true)
		return
	if not is_instance_valid(opponent):
		var original := _visible_actor(str(fight.victim), at, 2.4)
		if is_instance_valid(original):
			_take_actor(original)
	if not is_instance_valid(opponent):
		borrowed = false
		opponent = game._actor(_look_for(str(fight.victim)), district, at, 0.0)
		opponent.set_meta("resident_id", fight.victim)
	fight.wait = float(fight.wait) - delta
	fight.guard = maxf(0.0, float(fight.guard) - delta)
	fight.recover = maxf(0.0, float(fight.get("recover", 0.0)) - delta)
	var to_hero: Vector3 = hero - opponent.global_position
	var distance := Vector2(to_hero.x, to_hero.z).length()
	if distance > .02:
		opponent.rotation.y = atan2(-to_hero.x, -to_hero.z)
	opponent.call("pose", 0.0, false, delta)
	if float(fight.wait) > 0:
		return
	fight.turn += 1
	fight.wait = 1.23
	opponent.call("gesture", "swing")
	if distance < 1.72 and Reach.clear(game.get_world_3d(), opponent.global_position, hero):
		if float(fight.guard) > 0.0:
			game.hud.message("Удар пришёлся по защите. Теперь можно ответить.")
		else:
			story.hygiene.hurt(6)
			if game.has_method("impact_reply"):
				game.impact_reply(hero,false)
			game.hud.message("Ты пропустил. Отойди или закройся.")
	if float(story.hygiene.body.hp) <= 0.0:
		hero_collapse()
	elif int(fight.turn) >= 18:
		_finish(false)


func _health(fight: Dictionary) -> int:
	return int(fight.get("health", 10 + int(fight.get("stamina", 3)) * REPLY_DAMAGE))


func _is_down() -> bool:
	return active() and bool(state.active.get("down", false))


func _fall() -> void:
	var fight: Dictionary = state.active
	var victim := str(fight.victim)
	var minute := int(story.absolute_minute)
	if not incidents.fall_unconscious(victim, str(fight.id), _health(fight), minute):
		return
	var at := opponent.global_position if is_instance_valid(opponent) else _point(fight.point)
	var yaw := opponent.rotation.y if is_instance_valid(opponent) else 0.0
	state.fallen[victim] = {"point": [at.x, at.y, at.z], "room": fight.room, "yaw": yaw}
	fight.point = [at.x, at.y, at.z]
	fight.down = true
	_clear_opponent()
	_update_casualties()
	game._update_props()
	game.player.visual.call("hold", "")
	game.hud.message("Пострадавший без сознания. E — подойти и позвать помощь.")
	game._save()


func _casualty_panel() -> void:
	if not _can_reach_casualty():
		return
	game._open("fight_unconscious", "ПОСЛЕ ССОРЫ", "Человек без сознания",
		"Можно позвать помощь или отойти.", [
			["Позвать помощь", _call_help],
			["Отойти", _leave_casualty],
			["Выбрать смертельный исход", _confirm_fatal],
		])


func _can_reach_casualty() -> bool:
	if not _is_down() or str(state.active.room) != str(story.room):
		return false
	var at := _point(state.active.point)
	return game.player.position.distance_to(at) <= 2.4 and Reach.clear(game.get_world_3d(), game.player.position, at)


func _call_help() -> void:
	if not _can_reach_casualty():
		return
	if incidents.request_help(str(state.active.victim), str(state.active.id), int(story.absolute_minute)):
		game._close()
		_finish(true)
		game.hud.message("Помощь вызвана. Пострадавший ещё без сознания.")


func _leave_casualty() -> void:
	game._close()
	if _is_down():
		_finish(true)


func _confirm_fatal() -> void:
	if not _can_reach_casualty():
		return
	game._open("fight_confirm_fatal", "ПОСЛЕ ССОРЫ", "Необратимый выбор",
		"Человек погибнет, а по этому эпизоду откроют дело.", [
			["Вернуться", _casualty_panel],
			["Подтвердить смертельный исход", _commit_fatal],
		])


func _commit_fatal() -> void:
	if not _can_reach_casualty():
		return
	game._close()
	_finish(true, true)


func _look_for(victim: String) -> String:
	if Wardrobe.CAST.has(victim):
		return Wardrobe.CAST[victim]
	var person: Dictionary = story.population.current_profile(victim)
	return str(Wardrobe.look(person).model)


func _update_casualties() -> void:
	if state.fallen.is_empty():
		return
	for victim: String in state.fallen.keys():
		var location: Dictionary = state.fallen[victim]
		var at := _point(location.point)
		if not incidents.unavailable(victim):
			state.fallen.erase(victim)
			_remove_body(victim)
			continue
		if str(location.room) != str(story.room) or game.player.position.distance_to(at) > CASUALTY_VIEW_DISTANCE:
			_remove_body(victim)
			continue
		if not is_instance_valid(bodies.get(victim)):
			var actor: Node3D = game._actor(_look_for(victim), story, at + Vector3.UP * .14, float(location.yaw))
			actor.remove_from_group("conflict_residents")
			actor.rotation.x = PI / 2.0
			actor.call("pose", 0.0, false, 0.0)
			bodies[victim] = actor
	_restore_residents()
	for actor: Node3D in game.get_tree().get_nodes_in_group("conflict_residents"):
		if actor.is_queued_for_deletion() or not actor.visible:
			continue
		if incidents.unavailable(str(actor.get_meta("resident_id", ""))):
			suppressed[actor.get_instance_id()] = actor
			actor.hide()


func _remove_body(victim: String) -> void:
	var body: Node3D = bodies.get(victim)
	if is_instance_valid(body):
		body.hide()
		body.queue_free()
	bodies.erase(victim)


func _restore_residents(force := false) -> void:
	for key: int in suppressed.keys():
		var actor: Node3D = suppressed[key]
		if not is_instance_valid(actor) or actor.is_queued_for_deletion():
			suppressed.erase(key)
		elif force or not incidents.unavailable(str(actor.get_meta("resident_id", ""))):
			actor.show()
			suppressed.erase(key)


func _finish(won: bool, fatal := false) -> void:
	var fight: Dictionary = state.active
	state.active = {}
	_clear_opponent()
	game._update_props()
	if not won:
		game.hud.message("Драка закончилась. Можно уйти.")
		game._save()
		return
	var minute := int(story.absolute_minute)
	var at := _point(fight.point)
	var room_name := str(fight.get("room", ""))
	var action := str(fight.get("last_action", "reply"))
	var description := {"site": str(fight.site), "appearance": "Мужчина в кепке", "action": action}
	if bool(fight.named):
		description.identity = "hero"
	var witnesses := []
	var known := [] if fatal else [str(fight.victim)]
	var observers := _fight_observers(room_name)
	var illumination := _visibility_light(minute, room_name)
	for id: String in observers:
		if id == fight.victim or incidents.unavailable(id):
			continue
		var person: Node3D = observers[id]
		if not is_instance_valid(person) or not person.is_visible_in_tree() or person.global_position.distance_to(at) > 9.0:
			continue
		var sight := _see_hero(person, illumination, false)
		if sight == "hidden":
			continue
		if not _sightline(person.global_position + Vector3.UP * EYE_HEIGHT, at + Vector3.UP * 1.3):
			continue
		var evidence := {"appearance": description.appearance, "action": action}
		if fatal and sight == "recognized" and story.week.state.met.has(id):
			evidence.identity = "hero"
		witnesses.append({"id": id, "description": evidence})
		known.append(id)
	var incident := incidents.finish_fatal(fight.victim, fight.id, witnesses, description, minute) if fatal else incidents.finish_fight(fight.victim, fight.id, witnesses, description, minute)
	if incident.is_empty():
		return
	if not fatal:
		state.get_or_add("remembered_by", {})[str(fight.victim)] = {"minute": minute, "site": fight.site, "action": action}
		story.campaign.record_distrust(str(fight.victim), "Помнит драку с героем.", str(fight.victim))
	story.population.observe("fatal_conflict" if fatal else "street_fight", fight.site, minute, known, {"action": action})
	if incident.will_report:
		var report_point: Array = fight.get("street_point", []) if not room_name.is_empty() else fight.point
		if report_point.size() != 3 and not room_name.is_empty() and is_instance_valid(story.rooms):
			var door: Vector3 = story.rooms.door(room_name)
			if door.is_finite():
				report_point = [door.x, door.y, door.z]
		if report_point.size() == 3 and _point(report_point).is_finite():
			var patient := incidents.casualty(str(fight.victim))
			var report_at := minute + 8 if fatal else maxi(minute + 8, int(patient.get("recovery_at", 0)))
			state.reports[incident.id] = {"point": report_point, "victim": fight.victim,
				"source": Incidents.DISPATCH if fatal else fight.victim, "at": report_at, "status": "waiting",
				"witnesses": known if fatal else []}
	if fatal:
		game.hud.message("Пострадавший погиб.")
	elif fight.get("down", false):
		game.hud.message("Драка закончилась. Пострадавший без сознания.")
	else:
		game.hud.message("Драка закончилась. Можно уйти.")
	game._save()


func _fight_observers(room_name: String) -> Dictionary:
	if room_name.is_empty():
		var present := {}
		if is_instance_valid(story.street_people):
			for id: String in story.street_people.actors:
				present[id] = story.street_people.actors[id].actor
		if story.region != null:
			present.merge(story.region.venues.conflict_observers())
		if is_instance_valid(prop_seller) and prop_seller.is_visible_in_tree():
			present[prop_seller_id] = prop_seller
		return present
	if room_name != str(story.room):
		return {}
	match room_name:
		"home":
			return {"valentina": story.cast.get("valentina")}
		"office":
			return {"ambulance_chief": story.cast.get("boss")}
		"club":
			return {"olya": story.cast.get("olya")}
	return {}


func _visibility_light(minute: int, room_name: String) -> float:
	if not room_name.is_empty():
		return .67 if room_name == "club" else .88
	var hour := float(posmod(minute, 1440)) / 60.0
	return clampf(sin((hour - 6.0) * TAU / 24.0) + .38, .10, 1.0)


func _see_hero(observer: Node3D, illumination: float, searching: bool) -> String:
	var eyes := observer.global_position + Vector3.UP * EYE_HEIGHT
	var crouched: bool = game.player.crouched
	var target: Vector3 = game.player.global_position + Vector3.UP * (.90 if crouched else 1.48)
	var face: Vector3 = -game.player.visual.global_basis.z
	var seen := Perception.evaluate(eyes, -observer.global_basis.z, target, face, illumination, true, crouched, searching)
	# Check solid cover independently of the range, angle and recognition rules.
	if seen != "hidden" and not _sightline(eyes, target):
		return "hidden"
	return seen


func _sightline(eyes: Vector3, target: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(eyes, target, 1)
	ray.hit_from_inside = true
	return game.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _advance_reports(minute: int) -> void:
	for key: String in state.reports:
		var lead: Dictionary = state.reports[key]
		if minute < int(lead.at) or lead.status == "filed":
			continue
		var source := str(lead.get("source", lead.victim))
		if lead.status == "waiting" and incidents.call_police(key, source, minute):
			lead.status = "called"
			game._save()
		if minute >= int(lead.at) + 12 and incidents.file_statement(key, source, minute):
			for witness: String in lead.get("witnesses", []):
				if not incidents.unavailable(witness):
					incidents.file_statement(key, witness, minute)
			lead.status = "filed"
			game._save()


func _watch(delta: float, minute: int) -> void:
	var hero: Vector3 = game.player.global_position
	var candidate := ""
	var near := 40.0
	for key: String in state.reports:
		if state.reports[key].status != "filed" or incidents.search_status(key) not in ["area", "description", "named"]:
			continue
		var distance := hero.distance_to(_point(state.reports[key].point))
		if distance < near:
			candidate = key
			near = distance
	if candidate != officer_case:
		_remove_officer()
	if candidate.is_empty():
		return
	var report_at := _point(state.reports[candidate].point)
	if not is_instance_valid(officer):
		var terrain = story.region.regions if is_instance_valid(story.region) else story.landscape
		if not is_instance_valid(terrain):
			return
		var post := _officer_post(report_at, terrain)
		officer = game._actor("officer", district, post, _look_yaw(report_at - post, 0.0))
		officer_case = candidate
		_last_seen = Vector3.INF
		_time_out_of_view = 0.0
		_scan_time = 0.0
	var sight := _see_hero(officer, _visibility_light(minute, ""), true)
	if sight == "hidden":
		_time_out_of_view += delta
	else:
		if not _last_seen.is_finite() or _time_out_of_view >= HOLD_LAST_VIEW:
			game.hud.message("Дежурный у места драки сверяет приметы.")
		_last_seen = hero
		_time_out_of_view = 0.0
	if sight == "recognized":
		noticed += delta
	else:
		noticed = 0.0
	var base_yaw := _look_yaw(report_at - officer.global_position, 0.0)
	var goal_yaw := base_yaw
	if _last_seen.is_finite() and _time_out_of_view < HOLD_LAST_VIEW:
		goal_yaw = _look_yaw(_last_seen - officer.global_position, officer.rotation.y)
	else:
		_scan_time += delta
		goal_yaw += sin(_scan_time * .78) * 2.10
	officer.rotation.y = rotate_toward(officer.rotation.y, goal_yaw, delta * 1.45)
	var can_identify := not incidents.is_fatal_case(candidate) or incidents.search_status(candidate) != "area"
	if can_identify and noticed >= RECOGNITION_TIME and incidents.identify(candidate, OFFICER, "hero", minute):
		if incidents.begin_detention(candidate, OFFICER, "hero", minute):
			_remove_officer()
			game.sound.speak("custody_officer")
			story._change_room("custody", true)


func _officer_post(at: Vector3, terrain: Node) -> Vector3:
	for shift in [Vector3.BACK, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD]:
		var post: Vector3 = at + shift * 2.75
		post.y = terrain.height_at(post.x, post.z)
		if _sightline(at + Vector3.UP * EYE_HEIGHT, post + Vector3.UP * EYE_HEIGHT):
			return post
	return at


func _look_yaw(heading: Vector3, fallback: float) -> float:
	if Vector2(heading.x, heading.z).length_squared() <= .02:
		return fallback
	return atan2(-heading.x, -heading.z)


func _remove_officer() -> void:
	if is_instance_valid(officer):
		officer.hide()
		officer.queue_free()
	officer = null
	officer_case = ""
	noticed = 0.0


func _call_mother(incident: String) -> void:
	var agreed: bool = not story.campaign.progress.distrust.has("valentina") and not game.dinner.state.get("personal_distrust", {}).has("valentina")
	incidents.request_bail_consent(incident, Incidents.EARRINGS_OWNER, Incidents.EARRINGS_ID, agreed, int(story.absolute_minute))
	game._save()
	custody()


func _pledge(incident: String) -> void:
	if incidents.release_with_earrings(incident, Incidents.EARRINGS_ID, int(story.absolute_minute)):
		_release()
		custody()


func _wait_in_custody(incident: String) -> void:
	var detention := incidents.detention_record(incident)
	if detention.is_empty():
		return
	story.absolute_minute = maxf(story.absolute_minute, float(detention.until))
	story.advance(0.0)
	if incidents.is_fatal_case(incident):
		if not serving_sentence():
			game._close()
		return
	custody()


func _release() -> void:
	story.rooms.custody_released(true)
	story.rooms.open("custody", true)
	game.hud.message("Решётку открыли. Выход в конце коридора.")
	game._save()


func serving_sentence() -> bool:
	return not incidents.data.prison.is_empty()


func tick_sentence(delta: float) -> void:
	if not serving_sentence():
		return
	sentence_tick -= delta
	if sentence_tick <= 0.0:
		sentence_tick = 1.0
		show_prison_result()


func show_prison_result() -> void:
	if not serving_sentence():
		return
	if game.episodes.active():
		return
	var remaining := incidents.sentence_remaining()
	var file:="street/"+str(incidents.data.prison.case)
	var paused:bool=game.infamy.book.story.get("zone_session",{}).get("case","")==file
	if remaining <= 0 and not paused:
		_finish_sentence()
		return
	var record:=incidents.case_record(incidents.data.prison.case)
	var seen:Array=record.get("statements",{}).keys()
	seen.erase(Incidents.DISPATCH)
	var options:={"reason":"sentence","minutes":Incidents.SENTENCE_GAME_MINUTES,"case_key":file,
		"crew":game.infamy.claims().keys(),"witnesses":seen}
	if game.episodes.open("zone",_yard_return.bind(file),options):
		return
	if game.panel == "prison_sentence" and displayed_sentence == remaining:
		return
	displayed_sentence = remaining
	var line := "Двое игровых суток · час реального времени\nОсталось %02d:%02d. Время идёт и при закрытом браузере." % [
		int(float(remaining) / 60.0), remaining % 60,
	]
	game._open("prison_sentence", "ПРИГОВОР", "Срок в тюрьме", line, [
		["В главное меню", game._show_title],
	])


func _yard_return(result:Dictionary,file:String) -> void:
	if not serving_sentence() or file!="street/"+str(incidents.data.prison.case):
		return
	if result.get("outcome","left")=="left":
		game._save()
		game._show_title()
		return
	_finish_sentence(result)


func _finish_sentence(result:Dictionary={}) -> void:
	var file:="street/"+str(incidents.data.prison.case)
	var ends_at := int(incidents.data.prison.game_until)
	if not result.is_empty():
		var credit:=clampi(int(result.get("credit",0)),0,Incidents.SENTENCE_GAME_MINUTES-1)
		if not incidents.play_term(int(story.absolute_minute),credit):
			return
		ends_at=maxi(int(story.absolute_minute)+1,ends_at-credit)
		game.infamy.act("court/record","resist","officer_lavrin","У Зуева теперь судимость.",[],0,"station")
		preload("res://sim/after_yard.gd").settle(game.infamy,file,result,Incidents.SENTENCE_GAME_MINUTES-credit)
	elif not incidents.advance(int(story.absolute_minute), story.campaign.reputation.count()):
		return
	story.absolute_minute = maxf(story.absolute_minute, float(ends_at))
	var court: Dictionary = game.infamy.book.story.get_or_add("court",{})
	court.probation_until=maxi(int(court.get("probation_until",0)),int(story.absolute_minute)+1440+clampi(int(result.get("credit",0)),0,Incidents.SENTENCE_GAME_MINUTES-1))
	game.minutes = fposmod(story.absolute_minute, 1440.0)
	story.hygiene.body.vital_minute = int(story.absolute_minute)
	game._close()
	_release()
	story._step_clock()
	game._save()


func hero_dead() -> bool:
	return not incidents.data.death.is_empty()


func hero_collapse_pending() -> bool:
	return state.get("hero_crisis", {}).get("status", "") == "pending"


func hero_collapse() -> void:
	if hero_dead() or serving_sentence() or float(story.hygiene.body.hp) > 0.0:
		return
	if not hero_collapse_pending():
		state.hero_crisis = {"status": "pending", "minute": int(story.absolute_minute),
			"cause": "conflict" if active() else "acute"}
		if active():
			_finish(_is_down())
		game._save()
	show_hero_crisis()


func show_hero_crisis() -> void:
	if not hero_collapse_pending():
		return
	game._open("hero_crisis", "КРИТИЧЕСКОЕ СОСТОЯНИЕ", "Герой потерял сознание",
		"Можно дать скорой забрать героя. Если выбрать гибель, эта партия закончится навсегда.", [
			["Принять помощь", _hero_emergency],
			["Завершить жизнь героя", _confirm_hero_death],
		])


func _hero_emergency() -> void:
	if not hero_collapse_pending():
		return
	state.hero_crisis.status = "treated"
	story.hygiene.body.erase("acute_mortal")
	game._close()
	story._admit()


func _confirm_hero_death() -> void:
	if not hero_collapse_pending():
		return
	game._open("hero_crisis", "КРИТИЧЕСКОЕ СОСТОЯНИЕ", "Завершить партию?",
		"Решение окончательное. Продолжить эту партию после гибели нельзя.", [
			["Вернуться к выбору", show_hero_crisis],
			["Подтвердить гибель героя", _end_hero_life],
		])


func _end_hero_life() -> void:
	if not hero_collapse_pending() or not incidents.end_life(int(story.absolute_minute), str(state.hero_crisis.cause)):
		return
	state.hero_crisis.status = "death"
	game._save()
	show_death_result()


func show_death_result() -> void:
	if not hero_dead() or game.panel == "death_final":
		return
	game._open("death_final", "КОНЕЦ ПАРТИИ", "Герой погиб",
		"Эта партия завершена.", [
			["Начать новую игру", game._request_new.bind(true)],
			["В главное меню", game._show_title],
		])


func _point(coords: Array) -> Vector3:
	return Vector3(float(coords[0]), float(coords[1]), float(coords[2]))
