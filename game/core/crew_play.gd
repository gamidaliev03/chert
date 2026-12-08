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
	if stage != "travel":
		return
	if not previous.is_finite() or previous.distance_squared_to(at) > 1.20:
		previous = at
		if trail.size() < 96:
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
		partner.position = movement
		if direction.length_squared() > 0.001:
			partner.rotation.y = atan2(-direction.x, -direction.z)
		partner.call("pose", 4.9, false, delta)
		last_update += delta
		if last_update >= 0.15:
			last_update = 0.0
			job.state.partner_at = [movement.x, movement.y, movement.z]
			job.state.partner_path = trail.map(func(point: Vector3) -> Array: return [point.x, point.y, point.z])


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
