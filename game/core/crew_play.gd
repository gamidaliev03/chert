extends RefCounted

const Crew := preload("res://sim/crew_job.gd")
const Reach := preload("res://core/interaction_reach.gd")
const PARTNER := "lekha"
const PLACES := {
	"brod_foundry": "Литейные мастерские",
	"brod_cooperative": "Артельный двор",
	"taxi_stand": "Стоянка такси",
}

var world
var game
var job: Crew
var partner: Node3D
var trail: Array[Vector3] = []
var previous := Vector3.INF
var last_update := 0.0


func _init(region: Node) -> void:
	world = region
	game = region.game
	job = Crew.new(region.friday.campaign, region.friday.population)


func available() -> bool:
	var week: Dictionary = world.friday.week.state
	return week.met.has(PARTNER) and week.favor_done and _stage().is_empty()


func invite() -> void:
	if not available() or not job.invite(_now()):
		return
	game._close()
	game.sound.speak("crew_invite")
	game.hud.message("Лёха с тобой. Дойдите до конторы литейных мастерских.")
	game._save()


func marker() -> Dictionary:
	var target := _destination()
	if target.is_empty():
		return {}
	return {"name": str(PLACES[target]), "at": world.point(target)}


func nearby(at: Vector3) -> bool:
	var target := _destination()
	if target.is_empty():
		return false
	var mark: Vector3 = world.point(target)
	return at.distance_squared_to(mark) < 5.76 and Reach.clear(game.get_world_3d(), at, mark)


func panel() -> void:
	var target := _destination()
	if not nearby(game.player.position) or target.is_empty():
		return
	match _stage():
		"travel":
			if not is_instance_valid(partner) or partner.position.distance_to(game.player.position) > 7.0:
				game.hud.message("Лёха ещё идёт. Подожди у входа в контору.")
				return
			if not job.arrive(target, _now()):
				return
			game._save()
			_receiver()
		"decision": _receiver()
		"rival":
			game._open("crew_rival", "АРТЕЛЬНЫЙ ДВОР", "Чужая ведомость", "Артельщик предлагает 1 500 ₽ за ведомость мастерских. Лёху ждут обратно у кассы.", [
				["Передать ведомость  ·  1 500 ₽", _settle.bind("sell", target)],
				["Убрать ведомость", game._close],
			])
		"aftermath":
			if not is_instance_valid(partner):
				update(0.0)
			var reaction: Dictionary = job.confront(target, _now())
			if not reaction.is_empty():
				game.sound.speak("crew_" + str(job.state.resolution.outcome))
				var rows := [["Отойти", game._close]]
				if not str(reaction.reason).is_empty() and is_instance_valid(partner):
					rows.append(["Продолжить ссору", world.conflict.begin.bind(PARTNER, target, partner.position, true)])
				game._open("crew_aftermath", "СТОЯНКА ТАКСИ", "Лёха", str(reaction.line), rows)
				game._save()


func _receiver() -> void:
	game._open("crew_share", "ЛИТЕЙНЫЕ МАСТЕРСКИЕ", "Расчёт за двоих", "Лёха сверил ящик по ведомости. У кассы положили 1 200 ₽ на двоих. Лёха вышел разгрузить пустую тележку.", [
		["Поделить по 600 ₽", _settle.bind("fair", "brod_foundry")],
		["Забрать себе 1 200 ₽", _settle.bind("keep", "brod_foundry")],
		["Унести ведомость в артель", _settle.bind("rival", "brod_foundry")],
		["Отойти от кассы", game._close],
	])


func _settle(outcome: String, site: String) -> void:
	if not nearby(game.player.position):
		return
	if outcome == "rival":
		job.state.to_rival = true
		game.hud.message("Ведомость у тебя. Артельный двор через два квартала.")
	elif not job.choose(outcome, site, _now()):
		return
	else:
		game.sound.effect("terminal")
	game._close()
	game._save()


func update(delta: float) -> void:
	if world.conflict != null and world.conflict.covers(PARTNER):
		return
	var stage := _stage()
	if stage not in ["travel", "decision", "aftermath"] or not world.friday.room.is_empty():
		_hide_partner()
		return
	var at: Vector3 = game.player.position
	if stage == "aftermath" and _destination().is_empty():
		_hide_partner()
		return
	if not is_instance_valid(partner):
		var spawn: Vector3 = world.point("food_court") if stage == "travel" else world.point(_destination())
		spawn += Vector3(.64, .04, .23)
		var stored: Array = job.state.get("partner_at", [])
		if stage == "travel" and stored.size() == 3:
			spawn = Vector3(float(stored[0]), float(stored[1]), float(stored[2]))
			for point: Array in job.state.get("partner_path", []):
				trail.append(Vector3(float(point[0]), float(point[1]), float(point[2])))
		if not spawn.is_finite():
			return
		partner = game._actor("mikhail", world, spawn, PI)
		partner.set_meta("resident_id", PARTNER)
		partner.call("set_person_solid", true)
	if stage != "travel":
		return
	if _passenger(delta):
		return
	if not previous.is_finite() or previous.distance_squared_to(at) > 1.20:
		previous = at
		# Straight streets only need their ends. Keep every bend when the player outruns their companion.
		if trail.size() >= 2:
			var direction := trail[-2].direction_to(trail[-1])
			var next := trail[-1].direction_to(at)
			if direction.dot(next) > .9995:
				trail.pop_back()
		trail.append(at)
	if trail.is_empty() or partner.position.distance_squared_to(at) < 1.85:
		partner.call("pose", 0.0, false, delta)
		return
	var step := trail[0]
	while trail.size() > 1 and game._flat_distance(partner.position, step) < 0.71:
		trail.pop_front()
		step = trail[0]
	step.y = world.regions.height_at(step.x, step.z)
	var movement := partner.position.move_toward(step, minf(4.9 * delta, 0.74))
	if Reach.clear(game.get_world_3d(), partner.position, movement):
		var direction := movement - partner.position
		partner.call("step_on_foot", movement, 4.9 * delta)
		if direction.length_squared() > 0.001:
			partner.rotation.y = atan2(-direction.x, -direction.z)
		partner.call("pose", 4.9, false, delta)
		last_update += delta
		if last_update >= 0.15:
			last_update = 0.0
			job.state.partner_at = [partner.position.x, partner.position.y, partner.position.z]
			job.state.partner_path = trail.map(func(point: Vector3) -> Array: return [point.x, point.y, point.z])


func _passenger(delta: float) -> bool:
	var id := str(job.state.get("passenger_car", ""))
	if id.is_empty():
		if not game.driving or absf(game.car.speed) > 1.2 or partner.global_position.distance_to(game.car.global_position) > 3.4:
			return false
		var entry: Vector3 = game.car.safe_exit_point(true)
		if not entry.is_finite() or not Reach.clear(game.get_world_3d(), partner.global_position, entry):
			return false
		id = game.motor_pool.active_id(game)
		job.state.passenger_car = id
		trail.clear()
		job.state.erase("partner_path")
		game.hud.message("Лёха сел рядом.")
		game._save()
	var vehicle: Node3D = game.motor_pool.vehicles.get(id)
	if not is_instance_valid(vehicle):
		job.state.erase("passenger_car")
		return false
	partner.call("set_person_solid", false)
	partner.global_transform = vehicle.passenger_seat()
	partner.call("pose", 0.0, true, delta)
	if game.driving and game.car == vehicle:
		return true
	var exit: Vector3 = vehicle.safe_exit_point(true, game.player.global_position)
	if not exit.is_finite():
		return true
	partner.global_position = exit
	partner.call("set_person_solid", true)
	job.state.partner_at = [exit.x, exit.y, exit.z]
	job.state.erase("passenger_car")
	previous = Vector3.INF
	trail.clear()
	game._save()
	return false


func _hide_partner() -> void:
	if is_instance_valid(partner):
		partner.hide()
		partner.queue_free()
	partner = null
	trail.clear()
	previous = Vector3.INF


func _stage() -> String:
	match job.stage:
		"invited": return "travel"
		"ready": return "rival" if job.state.get("to_rival", false) else "decision"
		"settled":
			if job.state.followup.is_empty():
				return "aftermath"
			return "finished"
	return ""


func _destination() -> String:
	match _stage():
		"travel", "decision": return "brod_foundry"
		"rival": return "brod_cooperative"
		"aftermath": return "taxi_stand" if _now() >= int(job.state.resolution.minute) + Crew.FOLLOWUP_DELAY else ""
	return ""


func _now() -> int:
	return int(world.friday.absolute_minute)
