extends RefCounted

const Incidents := preload("res://sim/incidents.gd")
const Perception := preload("res://sim/perception.gd")
const Reach := preload("res://core/interaction_reach.gd")
const OFFICER := "yuri_lavrin"
const EYE_HEIGHT := 1.55
const RECOGNITION_TIME := 1.65
const HOLD_LAST_VIEW := 2.4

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


func _init(chapter: Node) -> void:
	story = chapter
	game = chapter.game
	district = chapter
	incidents = Incidents.new(game.dinner.state)
	state = game.dinner.state.get_or_add("street_conflicts", {
		"serial": 0, "active": {}, "reports": {},
	})


func active() -> bool:
	return not state.active.is_empty()


func covers(id: String) -> bool:
	return active() and str(state.active.victim) == id


func begin(victim: String, site: String, at: Vector3, named: bool, actor: Node3D = null) -> void:
	if active() or victim.is_empty() or game.driving or game.player.seated or not at.is_finite() or game.player.position.distance_to(at) > 3.6:
		return
	if not Reach.clear(game.get_world_3d(), game.player.position, at):
		return
	var exterior: Vector3 = at if story.room.is_empty() else story.rooms.door(story.room)
	state.serial += 1
	state.active = {"id": "street-%d" % int(state.serial), "victim": victim, "site": site,
		"room": story.room, "street_point": [exterior.x, exterior.y, exterior.z],
		"point": [at.x, at.y, at.z], "named": named, "stamina": 3, "turn": 0,
		"wait": 1.18, "guard": 0.0, "recover": 0.0}
	if is_instance_valid(actor):
		_take_actor(actor)
	game._close()
	game.hud.message("E — отпор · C — защита · отойти — прекратить драку")
	game._save()


func update(delta: float) -> void:
	var minute := int(story.absolute_minute)
	if story.room == "custody":
		if active():
			_finish(false)
		if incidents.advance(minute):
			_release()
		return
	if active():
		if str(state.active.get("room", "")) == story.room:
			_advance_fight(delta)
		else:
			_finish(false)
	_advance_reports(minute)
	if not active() and story.room.is_empty() and not game.driving:
		_watch(delta, minute)
	elif is_instance_valid(officer):
		_remove_officer()


func prompt() -> String:
	if float(state.active.get("wait", 1.0)) < .32:
		return "C   ·   Защита"
	if float(state.active.get("recover", 0.0)) > 0.0:
		return "C   ·   Закрыться"
	var hint := "E · Отпор   C · Защита"
	if state.get("bar", false):
		hint += "   V · Арматура"
	if int(state.get("charges", 0)) > 0:
		hint += "   G · Хлопок (%d)" % int(state.charges)
	return hint


func defend() -> void:
	if active():
		state.active.guard = .86
		game.player.visual.call("gesture", "receive")


func answer(with_bar := false) -> void:
	if not active():
		return
	var fight: Dictionary = state.active
	if with_bar and not bool(state.get("bar", false)):
		game.hud.message("Театральную арматуру продают на старой ярмарке.")
		return
	if not is_instance_valid(opponent) or game.player.position.distance_to(opponent.global_position) > 1.85:
		game.hud.message("Подойди ближе или уйди.")
		return
	if not Reach.clear(game.get_world_3d(), game.player.position, opponent.global_position):
		return
	if float(fight.wait) < .27 or float(fight.get("recover", 0.0)) > 0.0:
		game.hud.message("Успей закрыться и ответить после выпада.")
		return
	fight.last_action = "stage_bar" if with_bar else "reply"
	fight.stamina -= 2 if with_bar else 1
	fight.recover = .85 if with_bar else .46
	game._update_props()
	game.player.visual.call("gesture", "give")
	opponent.call("gesture", "receive")
	game.sound.effect("door")
	if int(fight.stamina) <= 0:
		_finish(true)
	else:
		game.hud.message("Он отступил на шаг, но остался.")
		game._save()


func provoke() -> void:
	if active() or game.driving or game.player.seated or (story.region != null and story.region.in_transit()):
		return
	var actor := _visible_actor("", game.player.global_position, 2.4)
	if actor == null:
		game.hud.message("Подойди к человеку и повернись к нему.")
		return
	var id := str(actor.get_meta("resident_id"))
	var site := str(story.room)
	if site.is_empty():
		site = "do_poluchki" if game.visit_was_inside else str(story.street_people.area)
	if story.region != null and story.region.roadside.cast.get(id) == actor:
		story.region.roadside._argue(id)
		return
	var familiar: bool = id in ["valentina", "ambulance_chief", "sanya", "timur", "olya"] or story.week.state.met.has(id)
	begin(id, site, actor.global_position, familiar, actor)


func _visible_actor(id: String, at: Vector3, reach: float) -> Node3D:
	var best: Node3D
	var closest := reach
	var forward := Vector3.FORWARD.rotated(Vector3.UP, float(game.player.heading))
	for actor: Node3D in game.get_tree().get_nodes_in_group("conflict_residents"):
		if not actor.is_visible_in_tree() or actor.is_queued_for_deletion() or not actor.has_meta("resident_id"):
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


func buy_prop(kind: String) -> void:
	if story.region == null or not story.week.state.favor_done or kind not in ["stage_popper", "stage_bar"]:
		return
	var counter: Vector3 = story.region.point("fairground")
	if game.player.position.distance_to(counter) > 3.0 or not Reach.clear(game.get_world_3d(), game.player.position, counter):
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
		game.sound.effect("terminal")
		game.hud.message("G в ссоре — выстрел реквизитом. Три хлопка." if popper else "V в ссоре — отпор театральной арматурой.")
		game._save()
	else:
		game.hud.message("У прилавка просят %d ₽." % price)
	game._close()


func fire_prop() -> void:
	if not active():
		return
	var fight: Dictionary = state.active
	if int(state.get("charges", 0)) <= 0:
		game.hud.message("У «Гастролёра» кончились заряды. За ними на старую ярмарку.")
		return
	if float(fight.get("recover", 0.0)) > 0.0 or not is_instance_valid(opponent):
		return
	var at := opponent.global_position
	if game.player.global_position.distance_to(at) > 5.5 or not Reach.clear(game.get_world_3d(), game.player.global_position, at):
		game.hud.message("Из-за преграды ничего не видно.")
		return
	state.charges -= 1
	fight.last_action = "stage_pop"
	game._update_props()
	fight.stamina -= 2
	fight.recover = .85
	game.player.visual.call("gesture", "give")
	opponent.call("gesture", "receive")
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
	flash.global_position = at + Vector3.UP * 1.1
	flash.rotation.x = PI / 2
	var tween: Tween = flash.create_tween()
	tween.tween_property(flash, "scale", Vector3.ONE * 2.3, .16)
	tween.tween_callback(flash.queue_free)
	if fight.stamina <= 0:
		_finish(true)
	else:
		game.hud.message("Хлопок разнёсся по округе. Осталось %d." % int(state.charges))
		game._save()


func custody() -> void:
	var incident := str(incidents.data.active)
	var line := "Дежурный открыл журнал. Дело останется в журнале и после выхода."
	var rows: Array = []
	var minute := int(story.absolute_minute)
	if incident.is_empty():
		line = "Решётку открыли. Теперь можно выйти через коридор."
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
		_finish(false)
		return
	if not is_instance_valid(opponent):
		var original := _visible_actor(str(fight.victim), at, 2.4)
		if is_instance_valid(original):
			_take_actor(original)
	if not is_instance_valid(opponent):
		borrowed = false
		var person: Dictionary = story.population.people.get(fight.victim, {})
		var first := str(person.get("name", "")).get_slice(" ", 0)
		var look := "olya" if first in story.population.FEMALE else "mikhail"
		opponent = game._actor(look, district, at, 0.0)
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
	opponent.call("gesture", "give")
	if distance < 1.72 and Reach.clear(game.get_world_3d(), opponent.global_position, hero):
		if float(fight.guard) > 0.0:
			game.hud.message("Удар пришёлся по защите. Теперь можно ответить.")
		else:
			story.hygiene.hurt(6)
			game.hud.message("Ты пропустил. Отойди или закройся.")
	if int(fight.turn) >= 18 or float(story.hygiene.body.hp) <= 0.0:
		_finish(false)


func _finish(won: bool) -> void:
	var fight: Dictionary = state.active
	state.active = {}
	_clear_opponent()
	game._update_props()
	if not won:
		game.hud.message("Драка закончилась. Можно уйти.")
		game._save()
		return
	var minute := int(story.absolute_minute)
	state.get_or_add("remembered_by", {})[str(fight.victim)] = {"minute": minute, "site": fight.site, "action": fight.get("last_action", "reply")}
	story.campaign.record_distrust(str(fight.victim), "Помнит драку с героем.", str(fight.victim))
	var at := _point(fight.point)
	var room_name := str(fight.get("room", ""))
	var action := str(fight.get("last_action", "reply"))
	var description := {"site": str(fight.site), "appearance": "Мужчина в кепке и светлой куртке", "action": action}
	if bool(fight.named):
		description.identity = "hero"
	var witnesses := []
	var known := [str(fight.victim)]
	var observers := _fight_observers(room_name)
	var illumination := _visibility_light(minute, room_name)
	for id: String in observers:
		if id == fight.victim:
			continue
		var person: Node3D = observers[id]
		if not is_instance_valid(person) or not person.is_visible_in_tree() or person.global_position.distance_to(at) > 9.0:
			continue
		if _see_hero(person, illumination, false) == "hidden":
			continue
		if not _sightline(person.global_position + Vector3.UP * EYE_HEIGHT, at + Vector3.UP * 1.3):
			continue
		witnesses.append({"id": id, "description": {"appearance": description.appearance, "action": action}})
		known.append(id)
	var incident := incidents.finish_fight(fight.victim, fight.id, witnesses, description, minute)
	story.population.observe("street_fight", fight.site, minute, known, {"action": action})
	if incident.will_report:
		var report_point: Array = fight.get("street_point", []) if not room_name.is_empty() else fight.point
		if report_point.size() != 3 and not room_name.is_empty() and is_instance_valid(story.rooms):
			var door: Vector3 = story.rooms.door(room_name)
			if door.is_finite():
				report_point = [door.x, door.y, door.z]
		if report_point.size() == 3 and _point(report_point).is_finite():
			state.reports[incident.id] = {"point": report_point, "victim": fight.victim, "at": minute + 8, "status": "waiting"}
	game.hud.message("Ты остался на ногах. Тот, с кем ты сцепился, ушёл.")
	game._save()


func _fight_observers(room_name: String) -> Dictionary:
	if room_name.is_empty():
		var present := {}
		if is_instance_valid(story.street_people):
			for id: String in story.street_people.actors:
				present[id] = story.street_people.actors[id].actor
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
		if lead.status == "waiting" and incidents.call_police(key, lead.victim, minute):
			lead.status = "called"
			game._save()
		if minute >= int(lead.at) + 12 and incidents.file_statement(key, lead.victim, minute):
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
		officer = game._actor("boss", district, post, _look_yaw(report_at - post, 0.0))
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
	if noticed >= RECOGNITION_TIME and incidents.identify(candidate, OFFICER, "hero", minute):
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
	custody()


func _release() -> void:
	story.rooms.custody_released(true)
	story.rooms.open("custody", true)
	game.hud.message("Решётку открыли. Выход в конце коридора.")
	game._save()


func _point(coords: Array) -> Vector3:
	return Vector3(float(coords[0]), float(coords[1]), float(coords[2]))
