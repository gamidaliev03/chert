extends RefCounted

const Perception := preload("res://sim/perception.gd")
const Reach := preload("res://core/interaction_reach.gd")
const NEAR := 62.0
const RUN := 5.3

var world
var game
var story
var tracks: Dictionary
var cast := {}
var first_outside := true


func _init(region) -> void:
	world = region
	game = region.game
	story = region.friday
	tracks = region.shared.get_or_add("creditor_walks", {})


func _point(values: Array, fallback: Vector3) -> Vector3:
	return Vector3(values[0], values[1], values[2]) if values.size() == 3 else fallback


func _coordinates(p: Vector3) -> Array:
	return [p.x, p.y, p.z]


func _leave(id: String) -> void:
	if cast.has(id):
		cast[id].hide()
		cast[id].queue_free()
		cast.erase(id)


func update(delta: float) -> void:
	var plans := {}
	for plan: Dictionary in story.phone.searches():
		var id := str(plan.creditor)
		if plan.phase in ["en_route", "checking"] and not plans.has(id):
			plans[id] = plan
	for id: String in tracks.keys():
		if not plans.has(id):
			if cast.has(id) and story.room.is_empty() and story.population.people.has(id):
				var person: Dictionary = story.population.people[id]
				var destination: Vector3 = world.regions.home(str(person.home_id))
				story.street_people.release_walker(id, cast[id], destination)
				cast.erase(id)
			else:
				_leave(id)
			tracks.erase(id)
	for id: String in plans:
		var plan: Dictionary = plans[id]
		var mark := _point(plan.get("at", []), world._address_point(str(plan.place)))
		if not mark.is_finite():
			mark = world.regions.point(str(plan.place))
		if not mark.is_finite():
			_leave(id)
			continue
		var person: Dictionary = story.population.people.get(id, {})
		var home: Vector3 = world.regions.home(str(person.get("home_id", "")))
		if not home.is_finite():
			home = world._address_point(str({"olya":"club", "tolya":"office", "lida":"do_poluchki"}.get(id, "taxi_stand")))
		var minutes := float(story.absolute_minute)
		var fraction := clampf((minutes - float(plan.started)) / 25.0, 0, 1)
		var patrol := mark + Vector3(sin(minutes * .18), 0, cos(minutes * .18)) * 3.2
		var nominal := home.lerp(patrol, fraction)
		nominal.y = world.regions.height_at(nominal.x, nominal.z)
		var track: Dictionary = tracks.get_or_add(id, {})
		if track.get("obligation") != plan.obligation:
			track.clear()
			track.obligation = plan.obligation
		var pos := _point(track.get("at", []), nominal)
		var recent := minutes - float(track.get("updated", -10000)) < 2.0
		var following: bool = track.get("mode", "") in ["pursue", "last_seen"]
		if not cast.has(id) and not recent and not following:
			pos = nominal
		var far := pos.distance_squared_to(game.player.position) > NEAR * NEAR
		var retained: bool = cast.has(id) and story.street_people._protected(game.player.position, pos)
		if not story.room.is_empty() or (far and not retained):
			_leave(id)
			continue
		if not cast.has(id):
			var actor: Node3D = story.street_people.take_actor(id)
			if is_instance_valid(actor):
				pos = actor.global_position
				actor.reparent(world.regions, true)
			elif not first_outside and not recent and story.street_people._protected(game.player.position, pos):
				continue
			elif not person.is_empty():
				actor = story.street_people.create_resident(person)
				actor.reparent(world.regions, false)
			else:
				actor = game._actor("mikhail", world.regions, pos, 0)
				actor.set_meta("resident_id", id)
			actor.position = pos
			actor.call("set_person_solid", true)
			actor.rotation.y = float(track.get("yaw", 0))
			cast[id] = actor
		if story.conflict.covers(id):
			continue
		_walk(id, track, nominal, delta)
	first_outside = not story.room.is_empty()


func _walk(id: String, track: Dictionary, nominal: Vector3, delta: float) -> void:
	var actor: Node3D = cast[id]
	var pos := actor.global_position
	var hero: Vector3 = game.player.global_position
	var crouched: bool = game.player.crouched
	var light := clampf(sin((float(game.minutes) / 60.0 - 6.0) * TAU / 24.0) + .38, .1, 1.0)
	var result := Perception.evaluate(pos + Vector3.UP * 1.55, -actor.global_basis.z,
		hero + Vector3.UP * (.90 if crouched else 1.48), -game.player.visual.global_basis.z,
		light, Reach.clear(game.get_world_3d(), pos, hero), crouched, true, float(track.get("look", 0)))
	track.look = 0.0 if result == "hidden" else float(track.get("look", 0)) + delta
	var previous := str(track.get("mode", "walk"))
	var locked := previous in ["pursue", "caught"] and result != "hidden"
	var target := nominal
	var speed := 2.35
	if result == "recognized" or locked:
		target = hero
		track.last_seen = _coordinates(hero)
		var close := pos.distance_squared_to(hero) <= 1.8 * 1.8
		track.mode = "caught" if close else "pursue"
		speed = 0.0 if close else RUN
		if previous not in ["pursue","caught"]:
			game.hud.message("%s узнал тебя и побежал следом." % _name(id))
		if close and not track.get("met", false):
			track.met = true
			story.population.observe("creditor_caught_up", str(world.regions.settlement_at(pos)),
				int(story.absolute_minute), [id], {"contract": track.obligation})
			game.hud.message("%s догнал тебя. E — поговорить о долге." % _name(id))
			game._save()
	elif previous in ["pursue", "last_seen", "caught"]:
		target = _point(track.get("last_seen", []), nominal)
		track.mode = "last_seen" if pos.distance_squared_to(target) > 1.5 else "walk"
		speed = 3.0
		if previous in ["pursue", "caught"]:
			game.hud.message("Кредитор потерял тебя из виду.")
	else:
		track.mode = "walk"
	var flat := Vector3(target.x - pos.x, 0, target.z - pos.z)
	if flat.length_squared() > .025 and speed > 0:
		var direction := flat.normalized()
		var step := minf(flat.length(), delta * speed)
		for yaw: float in [0.0, .65, -.65, 1.25, -1.25]:
			var travel := direction.rotated(Vector3.UP, yaw)
			var next := pos + travel * step
			next.y = world.regions.height_at(next.x, next.z)
			if absf(next.y - pos.y) < 1.2 and Reach.clear(game.get_world_3d(), pos, next + travel * .32):
				actor.call("step_on_foot", next, step)
				actor.rotation.y = atan2(-travel.x, -travel.z)
				break
	actor.call("pose", speed if pos.distance_squared_to(actor.global_position) > .001 else 0.0, false, delta)
	track.at = _coordinates(actor.global_position)
	track.updated = story.absolute_minute
	track.yaw = actor.rotation.y


func _name(id: String) -> String:
	return str(story.population.people.get(id, {}).get("name", story.phone.NAMES.get(id, "Кредитор")))


func nearby() -> String:
	for id: String in cast:
		var at: Vector3 = cast[id].global_position
		if tracks[id].get("mode") == "caught" and at.distance_squared_to(game.player.position) < 5 and Reach.clear(game.get_world_3d(), game.player.position, at):
			return "creditor_meeting:" + id
	return ""


func talk(id: String) -> void:
	for debt: Dictionary in story.phone.registry():
		if debt.creditor == id and int(debt.amount) > 0:
			story._debt(debt)
			return
