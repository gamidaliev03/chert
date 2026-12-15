extends Node3D

const Follow := preload("res://core/unpaid/follow.gd")
const Rules := preload("res://sim/unpaid/settlement.gd")
const ShiftCar := preload("res://core/unpaid/shift_car.gd")
const Clock := preload("res://sim/world_clock.gd")
const DURATION := 8.
const MINIMUM := 16.
var game
var actor
var hero
var world
var taxi := false
var motion := Follow.new()
var held := false
var running := false
var ready_to_run := false
var complete := false
var elapsed := .0
var gap := .0
var away := .0
var words := ""
var result := ""
var behind := false
var title := ""
var _repeated := false
var _prepared := false
var _anchor := Vector3.ZERO
var _driver_exit := Vector3.ZERO
var _driver_seat := Vector3.ZERO
var _start_yaw := .0
var _driver_door: Node3D
var _passenger_door: Node3D
var _cab: Node3D
var _worker_pose := Transform3D.IDENTITY
var _fixed := {}
var _safe := Vector3.ZERO
var _next_view := .0
var _line := .0
var _outro := .0
var _intro := .0
var _called := false
var _caution := false
var _winded := false
var _rear := false
var _pay_phone := false
var _parting := false
var _counter_view := .0
var _old_distance := 1.
var _previous := Vector3.ZERO


func setup(owner, bill: Dictionary) -> bool:
	set_process(false)
	game = owner
	world = game.friday.region
	hero = game.player
	if not is_instance_valid(world) or not world.friday.room.is_empty() or game.driving:
		return false
	taxi = bill.walkout.service == "taxi"
	title = "Костик" if taxi else "Мастер"
	_repeated = game.infamy.has("walkout/taxi" if taxi else "walkout/garage")
	_old_distance = game.camera_distance
	_safe = hero.global_position
	_anchor = _safe
	_previous = _safe
	var who := Rules.CAB if taxi else Rules.MECHANIC
	game.friday.street_people.dismiss_bubble()
	game.friday.street_people.withdraw([who])
	if taxi:
		var meter = world.taxi
		if not is_instance_valid(meter.car):
			meter._make_car()
			var bay: Vector3 = meter._position(str(bill.meeting))
			var parked: Array = bill.walkout.get("parked", [])
			if parked.size() == 4:
				var origin := Vector3(parked[0], parked[1], parked[2])
				if origin.distance_squared_to(bay) < 20.:
					bay = origin
					meter.car.rotation.x = float(parked[3])
			meter.car.global_position = bay
		meter._sign.hide()
		meter.car.rotation.y = float(bill.walkout.get("yaw",.0))
		_cab = meter.car
		actor = meter.driver
		_driver_seat = actor.global_position
		actor.reparent(self, true)
		_passenger_door = _cab.find_child("DoorRight", true, false)
		_driver_door = _cab.find_child("DoorLeft", true, false)
	else:
		if not is_instance_valid(world.employer_jobs.worker):
			world.employer_jobs.update()
		actor = world.employer_jobs.worker
		if not is_instance_valid(actor) or world.employer_jobs.worker_town != "brod":
			actor = null
			return false
		_worker_pose = actor.global_transform
		for child in actor.get_children():
			if child is StaticBody3D:
				_fixed[child] = child.collision_layer
				child.collision_layer = 0
	actor.set_person_solid(false)
	actor.set_wetness(clampf(float(game.weather.ground), .0, 1.))
	hero.show()
	hero.visual.show()
	hero.stop()
	hero.set_crouched(false)
	hero.pitch = -.298
	hero.camera_lower = .0
	game.turn_help = .0
	game.focus_guide = Vector3.INF
	game.radar_target = Vector3.INF
	game.camera_distance = clampf(float(_old_distance) * 1.4, 1.28, 1.7)
	game.reset_camera = true
	return true


func _ground(point: Vector3) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 1.16, point - Vector3.UP * 1.54, 1)
	var floor_hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if floor_hit.is_empty() or floor_hit.normal.y < .72:
		return Vector3.INF
	return floor_hit.position + Vector3.UP * .014


func _outside(side: float) -> Vector3:
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = .315
	shape.height = 1.69
	query.shape = shape
	query.collision_mask = 1 | 4 | 8
	for local: Vector2 in [Vector2(1.54,.27),Vector2(1.39,.92),Vector2(1.86,.52),Vector2(1.37,-.54),Vector2(1.72,1.41)]:
		var floor_pos := _ground(_cab.to_global(Vector3(local.x * side, .0, local.y)))
		if not floor_pos.is_finite() or _anchor.distance_squared_to(floor_pos) < 1.16:
			continue
		query.transform.origin = floor_pos + Vector3.UP * .91
		if get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			return floor_pos
	return Vector3.INF


func _heading() -> float:
	# Choose an initial view along an open pavement. No movement is forced.
	var broad := -INF
	var angle := .0
	var away_from: Vector3 = actor.global_position.direction_to(_anchor)
	var space := get_world_3d().direct_space_state
	for i in 16:
		var yaw := float(i) * TAU / 16.
		var dir := Vector3.FORWARD.rotated(Vector3.UP, yaw)
		var right := Vector3(dir.z, .0, -dir.x) * .39
		var length := 19.
		for edge: Vector3 in [Vector3.ZERO, right, -right]:
			var from := _anchor + edge + Vector3.UP * .71
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * 19., 1 | 4))
			if not hit.is_empty():
				length = minf(length, from.distance_to(hit.position))
		var mark := length + 3.2 * dir.dot(away_from) + (1.4 if i%4 == 0 else .0)
		# A gap between buildings can still be occupied by a queue. At
		# checkout only, prefer a free first few strides to a passer-by's back.
		if mark > broad:
			for edge: Vector3 in [Vector3.ZERO, right, -right]:
				var from := _anchor + edge + Vector3.UP * .81
				var person := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * minf(length,5.8), 8))
				if not person.is_empty():
					mark -= 12. - from.distance_to(person.position)
					break
		if mark > broad:
			broad = mark
			angle = yaw
	return angle


func _say(line: String, expression := "anger", length := 1.66, action := "") -> void:
	words = line
	_line = length
	actor.speaking(minf(1.12, length * .68), expression)
	if not action.is_empty():
		actor.gesture(action)


func _place() -> void:
	_prepared = true
	if taxi:
		_driver_exit = _outside(-1.)
		if not _driver_exit.is_finite():
			_driver_exit = _outside(1.)
		if not _driver_exit.is_finite():
			result = "deferred"
			complete = true
			return
		game.sound.effect("door")
	else:
		var foot: Vector3 = _ground(actor.global_position)
		if foot.is_finite():
			actor.global_position = foot
		actor.hold("receipt")
		actor.set_person_solid(true)
		hero.visual.gesture("shrug")
	_start_yaw = _heading()
	hero.heading = _start_yaw
	actor.set_meta("look_at_point", _anchor + Vector3.UP * 1.38)
	_say(("Тёма, опять?!" if _repeated else "А триста двадцать?") if taxi else ("О, наш бегун!" if _repeated else "Ключи взял. А деньги?"), "alarm", 2.35, "" if taxi else "give")


func _exit(actor_body, visual, seat: Vector3, foot: Vector3, door: Node3D, ratio: float, dt: float) -> void:
	var turn := smoothstep(.13,.53,ratio)
	var rise := smoothstep(.32,.72,ratio)
	var walk := smoothstep(.67,1.,ratio)
	var side := signf(_cab.to_local(foot).x)
	var edge := _cab.to_global(Vector3(side * 1.24,.031,.29))
	var at := seat.lerp(edge, smoothstep(.14,.7,ratio)).lerp(foot, walk)
	at.y = lerpf(seat.y, foot.y, rise)
	var open := smoothstep(.0,.24,ratio) * (1. - smoothstep(.7,1.,ratio))
	if is_instance_valid(door):
		door.rotation.y = side * open * 1.18
	actor_body.global_position = at
	var yaw := _cab.global_rotation.y - side * turn * 1.57
	if actor_body == hero:
		visual.rotation.y = lerp_angle(yaw, _start_yaw, walk)
	else:
		var delta := _anchor - at
		visual.rotation.y = lerp_angle(yaw, atan2(-delta.x, -delta.z), walk)
	visual.crouch(turn > .19 and rise < .91)
	visual.pose(2.62 if rise > .68 and walk < .99 else .0, rise < .31, dt)


func _entry(dt: float) -> void:
	_intro += dt
	var ready := 1.06 if taxi else .69
	if taxi:
		var side := signf(_cab.to_local(_anchor).x)
		var player_door := _passenger_door if side > .0 else _driver_door
		var driver_door := _driver_door if _cab.to_local(_driver_exit).x < .0 else _passenger_door
		_exit(hero, hero.visual, _cab.to_global(ShiftCar.PASSENGER), _anchor, player_door, clampf(_intro/.745,.0,1.), dt)
		_exit(actor, actor, _driver_seat, _driver_exit, driver_door, clampf((_intro-.226)/.807,.0,1.), dt)
	else:
		var turn: Vector3 = _anchor - actor.global_position
		actor.rotation.y = rotate_toward(actor.rotation.y, atan2(-turn.x, -turn.z), dt*5.)
		hero.visual.rotation.y = rotate_toward(hero.visual.rotation.y, _start_yaw, dt*5.37)
		actor.pose(.0, false, dt)
		hero.visual.pose(.0, false, dt)
	if _intro < ready:
		return
	ready_to_run = true
	actor.hold("phone" if taxi else "receipt")
	actor.gesture("point" if taxi else "shake")
	motion.setup(actor, hero, taxi, _repeated)
	if taxi:
		game.sound.effect("door")
		motion.round_car(_cab)
	gap = actor.global_position.distance_to(_anchor)
	game.reset_camera = false


func _escape_lines() -> void:
	if _line > .0 or gap > 22.:
		return
	var velocity: Vector3 = hero.velocity
	var coming: bool = velocity.dot(hero.global_position.direction_to(actor.global_position)) > 1.42
	if not _caution and coming and gap < 6.7:
		_caution = true
		_say("Вот. Теперь по-человечески.", "guard", 1.55, "receive")
	elif not _called and motion.lost > 1.33:
		_called = true
		_say("Куда ты делся-то?", "curious", 1.64, "shake")
	elif not _called and elapsed > 1.46 and gap < 2.4:
		_called = true
		_say("Стой! Карту достану." if taxi else "Терминал я с собой взял!", "anger", 1.7)
	elif not _winded and motion.fatigue > .41:
		_winded = true
		_say("Да чтоб я ещё… пешком…" if taxi else "Фух… Пробег-то какой!", "guard", 1.84)
	elif not _called and elapsed > 3.94 and gap > 6.:
		_called = true
		_say("Километры тоже посчитаю!" if taxi else "Так и запишу. Клиент на ходу!", "anger", 2., "wave")


func _end(how: String) -> void:
	result = how
	behind = false
	actor.set_meta("look_at_point", hero.global_position + Vector3.UP * 1.33)
	if how == "caught":
		_say("Ну? Набегался?", "guard", 1.4, "give")
		hero.visual.gesture("shrug")
		game.sound.cue("loss", -12.)
		game._rumble(.23,.13)
	elif how == "escaped":
		_say("Я тебе счёт пришлю!", "anger", 1.2, "shake")
		game.sound.cue("task", -12.)
	else:
		_say("Давай сюда.", "relief", 1.13, "receive")
		hero.visual.gesture("give")
	if how != "escaped" and hero.visual.get("_prop_kind") == "":
		_pay_phone = true
		hero.visual.hold("phone")
	if hero.slide_remaining > .0:
		hero._end_slide()
	hero.visual.set_meta("look_at_point", actor.global_position + Vector3.UP * 1.4)


func surrender() -> void:
	if result.is_empty() and ready_to_run:
		_end("returned")


func _brake(dt: float) -> void:
	# Momentum carries through the decision. If the passenger changes
	# their mind mid-jump, let them land before we return control.
	var grounded: bool = hero.is_on_floor()
	var horizontal := Vector3(hero.velocity.x,.0,hero.velocity.z)
	var slowdown := (21. if grounded else 5.) * lerpf(1., .74, hero.ground_wetness)
	horizontal = horizontal.move_toward(Vector3.ZERO, dt * slowdown)
	var up := -.11 if grounded else maxf(-28., hero.velocity.y - dt * (16.7 if hero.velocity.y > .0 else 21.5))
	hero.velocity = horizontal + Vector3.UP * up
	hero.move_and_slide()
	game._bank_contact()
	if hero.is_on_floor():
		_safe = hero.global_position
	var pace := horizontal.length()
	var change := clampf((pace - hero.previous_pace) / maxf(.001, dt * 30.), -1., .0)
	hero.previous_pace = pace
	hero.step_rise = move_toward(hero.step_rise, .0, dt * 2.5)
	hero.visual.position.y = -hero.step_rise
	hero.slide_weight = move_toward(hero.slide_weight, .0, dt * 10.)
	hero.visual.slide_pose(hero.slide_weight)
	if pace < .8 and result != "escaped":
		var face: Vector3 = actor.global_position - hero.global_position
		hero.visual.rotation.y = rotate_toward(hero.visual.rotation.y, atan2(-face.x, -face.z), dt*4.74)
	hero.visual.locomotion(hero.velocity.y, hero.is_on_floor(), .0, change)
	hero.visual.pose(pace, false, dt)


func _physics_process(dt: float) -> void:
	if held or complete:
		return
	if not _prepared:
		_place()
		if complete:
			return
	_line = maxf(.0, _line - dt)
	if _line <= .0:
		words = ""
	if not ready_to_run:
		_entry(dt)
		return
	if not result.is_empty():
		_outro += dt
		motion.coast(dt)
		_brake(dt)
		if _outro > 1.75 and not hero.is_on_floor():
			hero.global_position = _safe
			complete = true
		elif hero.is_on_floor():
			complete = _outro >= (.83 if result == "escaped" else 1.09)
		return
	game._read_view(dt)
	if not running and Input.get_vector("move_left","move_right","move_forward","move_back").length_squared() > .05:
		running = true
		game.mode = "unpaid"
		game.sound.cue("rush", -15.)
	if not running:
		actor.pose(.0, false, dt)
		hero.visual.pose(.0, false, dt)
		return
	elapsed += dt
	hero.intoxication = float(game.friday.hygiene.body.intoxication)/100.
	hero.injured = game.friday.hygiene.body.hp < 30
	hero.stride_scale = game.infamy.speed_up()
	hero.ground_wetness = float(game.weather.ground)
	hero.walk(dt)
	game._bank_contact()
	var at: Vector3 = hero.global_position
	if hero.is_on_floor():
		_safe = at
	var shift := at - _anchor
	away = Vector2(shift.x, shift.z).length()
	if at.y < -12. or at.distance_squared_to(_previous) > 6.:
		hero.global_position = _safe
		_end("stopped")
		return
	_previous = at
	var headstart := (.25 if taxi else .49) + (.0 if _repeated else .13)
	var caught := motion.advance(dt, elapsed >= headstart)
	gap = actor.global_position.distance_to(at)
	if caught:
		_end("caught")
		return
	# The timer ends on the eighth second, including a jump. Only the
	# landing animation continues. No late capture after a visible zero.
	if elapsed + .000001 >= DURATION:
		elapsed = DURATION
		_end("escaped" if away >= MINIMUM else "stopped")
		return
	_escape_lines()
	if game.friday.started:
		game.friday.absolute_minute += dt * Clock.GAME_MINUTES_PER_SECOND
		game.minutes = fposmod(game.friday.absolute_minute, 1440.)
	_next_view -= dt
	if _next_view <= .0:
		world.regions.follow(at)
		_next_view = .14
	game.friday.street_people.advance(dt, world.regions)


func _pair_camera(weight: float, approach: bool) -> void:
	var h: Vector3 = hero.global_position
	var w: Vector3 = actor.global_position
	var focus := h.lerp(w,.35) + Vector3.UP * 1.12
	var axis := h - w
	axis.y = .0
	var right := Vector3(-axis.z, .0, axis.x).normalized()
	if right.dot(Vector3.BACK.rotated(Vector3.UP, hero.heading)) < .0:
		right = -right
	var arm := 3.1 if not taxi or not approach else 4.95
	var height := 1.73 if taxi and approach else .76
	var point := focus + right * arm + Vector3.UP * height + axis.normalized() * arm * .44
	var place: Vector3 = game._camera_end(focus, point)
	if place.distance_squared_to(focus) < 2.5:
		return
	var camera: Camera3D = game.camera
	var q := camera.quaternion
	var p := camera.global_position
	camera.global_position = place
	camera.look_at(focus, Vector3.UP)
	if not approach:
		# Reserve the left side of the picture for the settlement slip.
		camera.look_at(focus - camera.global_basis.x * .695,Vector3.UP)
	camera.quaternion = q.slerp(camera.quaternion, weight)
	camera.global_position = p.lerp(place, weight)


func draw_frame(dt: float) -> void:
	if not _prepared or complete:
		return
	var low: bool = game.hud.reduced
	var camera: Camera3D = game.camera
	var rear := ready_to_run and result.is_empty() and (behind or Input.is_action_pressed("look_goal"))
	var base: float = hero.heading
	if rear != _rear:
		_rear = rear
		game.reset_camera = true
	if rear:
		hero.heading += PI
		hero.visual.set_meta("look_at_point", actor.global_position + Vector3.UP * 1.32)
	elif result.is_empty() and hero.visual.has_meta("look_at_point"):
		hero.visual.remove_meta("look_at_point")
	game._follow_camera(dt)
	hero.heading = base
	if not ready_to_run and not low:
		_pair_camera(1. - smoothstep(.48,1.07,_intro) if taxi else 1. - smoothstep(.25,.74,_intro), true)
	elif result in ["caught", "returned"] and gap < 3.45 and not low:
		_pair_camera(smoothstep(.0,.64,_outro), false)
	if running:
		game.fx.drive_camera(game, dt)
		game.sound.location(false,false,hero.velocity,game.raining)
	if result == "escaped" and _outro > .19 and not low:
		camera.fov = lerpf(camera.fov, 72., 1. - exp(-dt*3.))


func wait_at_counter() -> void:
	# Keep the person who is talking in the shot while their receipt is
	# open. Closing by Esc, gamepad or touch has the same release path.
	set_physics_process(false)
	_parting = true
	hero.stop()
	if result in ["caught","returned","stopped"]:
		actor.speaking(1.6, "guard" if result == "caught" else "relief")
		actor.gesture("receive" if _pay_phone else "give")
	set_process(true)


func _process(dt: float) -> void:
	if not _parting:
		return
	if game.mode != "modal" or game.panel != "unpaid_result" or not is_instance_valid(world) or world != game.friday.region or not is_instance_valid(actor):
		dispose()
		queue_free()
		return
	if _pay_phone and _counter_view < 1.16 and _counter_view + dt >= 1.16:
		hero.visual.gesture("give")
	_counter_view += dt
	actor.pose(.0, false, dt)
	hero.visual.pose(.0, false, dt)


func dispose() -> void:
	set_physics_process(false)
	set_process(false)
	if is_instance_valid(hero) and (not _parting or game.friday.region == world):
		if not _parting:
			hero.stop()
		if _pay_phone and hero.visual.get("_prop_kind") == "phone":
			hero.visual.hold("")
		hero.visual.crouch(hero.crouched)
		if hero.visual.has_meta("look_at_point"):
			hero.visual.remove_meta("look_at_point")
	if taxi and is_instance_valid(world) and world.taxi.car == _cab:
		world.taxi._remove_car()
	if is_instance_valid(actor):
		actor.set_person_solid(false)
		actor.velocity = Vector3.ZERO
		if taxi:
			actor.hide()
		else:
			actor.global_transform = _worker_pose
			if actor.has_node("PersonCapsule"):
				actor.get_node("PersonCapsule").position.y = .86
			actor.set_person_solid(true)
			actor.hold("receipt")
			for name in ["look_at_point", "street_response"]:
				if actor.has_meta(name):
					actor.remove_meta(name)
			actor.pose(.0, false, .1)
	for collider in _fixed:
		if is_instance_valid(collider):
			collider.collision_layer = _fixed[collider]
