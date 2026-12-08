extends Node3D

const Clock := preload("res://sim/world_clock.gd")
const WorldWeather := preload("res://sim/world_weather.gd")

const Dinner := preload("res://sim/dinner.gd")
const Reputation := preload("res://sim/reputation.gd")
const Ledger := preload("res://sim/ledger.gd")
const Walker := preload("res://core/walker.gd")
const Car := preload("res://core/car.gd")
const Slot := preload("res://core/slot.gd")
const Hud := preload("res://ui/hud.gd")
const AUDIO := preload("res://audio/sound.gd")
const Dressing := preload("res://world/dressing.gd")
const Friday := preload("res://core/friday.gd")
const Perception := preload("res://sim/perception.gd")
const Distant := preload("res://world/distant_terrain.gd")

const HOME := Vector3(0, 0.04, 205)
const DOOR := Vector3(0, 0, 6)
const SEAT := Vector3(2.30, 0, -1.60)
const AISLE := Vector3(1.17, 0.02, -1.61)
const SANYA_SEAT := Vector3(4, 0, -1.60)
const TIMUR_SEAT := Vector3(3.10, 0, -3.40)
const LIDA := Vector3(-4.50, 0, -1.80)
const SERVICE_SPOT := Vector3(1.27, 0, -1.52)
const BUS_STOP := Vector3(1.33, 0, 35)
const CALL_OUT := "Лид, десерт тоже на меня!"
const JACKET_OFFER := "Подержи, я на секунду."

var dinner := Dinner.new()
var slot := Slot.new()
var hud := Hud.new()
var sound := AUDIO.new()
var dressing := Dressing.new()
var traffic := preload("res://core/civil_traffic.gd").new()
var friday := Friday.new(self)
var raining := false
var snow_season := false
var weather := WorldWeather.at(0.0)
var world: Node3D
var player := Walker.new()
var car := Car.new()
var motor_pool := preload("res://core/motor_pool.gd").new()
var camera := Camera3D.new()
var people: Dictionary = {}
var mode := "title"
var panel := ""
var context := ""
var inspection := ""
var minutes := 17.0 * 60.0 + 40.0
var quiet := true
var muted := false
var driving := false
var impact_latched := false
var visit_was_inside := false
var saved := {}
const Pockets := preload("res://ui/pockets.gd")
var last_transfer := -1
var money_gesture_left := 0.0
var check_in_hand := false
var show_check := 0.0
var next_light_update := -1
var last_weather_sample := -1
var weather_landscape_id := 0
var serving := 0.0
var staff_return := false
var comic_beat := 0.0
var comic_started := false
var sanya_path := PackedVector3Array()
var sanya_at_stop := false
var comments: Dictionary = {}
var reset_camera := true
var refresh_tick := 0.0
var save_tick := 0.0
var qa := false
var qa_choices: Array = []
var _camera_volume := SphereShape3D.new()
var _camera_sweep := PhysicsShapeQueryParameters3D.new()


func _ready() -> void:
	_load_preferences()
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), muted)
	_add_inputs()
	_set_fps()
	get_viewport().size_changed.connect(_set_fps)
	world = load("res://world/neighborhood.gd").new()
	add_child(world)
	add_child(dressing)
	add_child(player)
	player.position = HOME
	player.visual = _actor("hero", player, Vector3.ZERO, 0)
	people.sanya = _actor("sanya", self, SANYA_SEAT, PI * 0.5)
	people.timur = _actor("timur", self, TIMUR_SEAT, PI)
	people.lida = _actor("lida", self, LIDA, -0.57)
	for resident: String in people:
		people[resident].set_meta("resident_id", resident)
	people.sanya.call("pose", 0.0, true, 0.0)
	people.timur.call("pose", 0.0, true, 0.0)
	add_child(car)
	motor_pool.setup(self,car)
	camera.fov = 63.0
	camera.near = 0.10
	camera.far = 460.0
	add_child(camera)
	camera.make_current()
	add_child(hud)
	add_child(sound)
	sound.radio_state = func() -> Dictionary: return dinner.state
	sound.station_message.connect(hud.message)
	add_child(friday)
	add_child(traffic)
	if OS.has_feature("web"):
		qa = bool(JavaScriptBridge.eval("new URLSearchParams(location.search).has('qa')"))
		JavaScriptBridge.eval("window.chertReady?.()")
	_show_title()


func _physics_process(delta: float) -> void:
	if mode != "play":
		return
	if friday.region != null and friday.region.rotor.riding():
		friday.region.rotor.step(delta)
		_refresh_context()
		return
	if friday.region != null and (friday.region.in_transit() or friday.region.lost.inspecting_yard):
		player.stop()
		_refresh_context()
		return
	if driving:
		car.set_wetness(float(weather.ground))
		car.drive(delta)
		_track_impact()
		player.position = car.position
		player.stop()
	elif player.seated:
		player.visual.call("pose", 0.0, true, delta)
	else:
		player.intoxication = float(friday.hygiene.body.intoxication) / 100.0 if friday.active else 0.0
		player.injured = friday.active and friday.hygiene.body.hp < 30
		player.walk(delta)
		if player.position.y < -12:
			player.position = HOME
			player.stop()
	_advance_cast(delta)
	if not driving and not player.seated:
		_door_crossing()
	_refresh_context()


func _process(delta: float) -> void:
	if mode == "modal" and panel == "prison_sentence" and friday.conflict != null:
		friday.conflict.tick_sentence(delta)
	if mode == "play":
		_money_handoff(delta)
		_advance_time(delta)
		_advance_scene(delta)
		_follow_camera(delta)
		_update_marker()
		save_tick += delta
		if save_tick >= 12.0:
			_save()
	_refresh_readout(delta)


func _unhandled_input(event: InputEvent) -> void:
	if mode == "play" and friday.region != null:
		if context == "freight:ride" and event.is_action_pressed("transport") and friday.region.freight.interact(context):
			get_viewport().set_input_as_handled()
			return
		var rotor = friday.region.rotor
		if event.is_action_pressed("transport") and rotor.transport():
			get_viewport().set_input_as_handled()
			return
		if rotor.riding() and (event.is_action_pressed("crouch") or event.is_action_pressed("provoke")
				or event.is_action_pressed("stage_bar") or event.is_action_pressed("stage_pop")):
			get_viewport().set_input_as_handled()
			return
	if mode == "play" and friday.region != null and event is InputEventKey and event.pressed and not event.echo:
		if friday.region.leisure.sing(event.physical_keycode - KEY_1):
			get_viewport().set_input_as_handled()
			return
	if mode == "play" and friday.region != null and event.is_action_pressed("pause") and (friday.region.lost.restore_yard_camera() or friday.region.lost.stand_up()):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pockets") and (mode == "play" or (mode == "modal" and panel == "pockets")):
		if mode == "play":
			Pockets.display(self)
		else:
			_close()
		get_viewport().set_input_as_handled()
		return
	if not event.is_echo() and event.is_action_pressed("world_map") and ((mode == "play") or (mode == "modal" and panel == "atlas")):
		if mode == "modal":
			_close()
		elif friday.region != null:
			friday.region.map()
		elif is_instance_valid(friday.landscape):
			friday._early_map()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause"):
		if mode == "title":
			return
		if mode == "modal":
			if panel == "help_title":
				_show_title()
			elif panel not in ["jacket", "death_final", "prison_sentence", "hero_crisis"]:
				_close()
		else:
			_pause()
		get_viewport().set_input_as_handled()
	elif mode == "play" and event.is_action_pressed("crouch") and not (driving or player.seated):
		if friday.conflict != null and friday.conflict.active():
			friday.conflict.defend()
		else:
			player.set_crouched(not player.crouched)
	elif mode == "play" and event.is_action_pressed("transport") and not driving and not player.seated and friday.room.is_empty() and (friday.region == null or not friday.region.in_transit()) and motor_pool.nearest(self) != null:
		_enter_car()
		get_viewport().set_input_as_handled()
	elif mode == "play" and event.is_action_pressed("transport") and context in ["car", "exit_car", "stop", "exit_transit", "board_taxi", "exit_taxi"]:
		if context != "exit_transit" or not friday.region.lost.stand_up():
			_act()
	elif mode == "play" and friday.conflict != null and not event.is_echo() and event.is_action_pressed("provoke"):
		friday.conflict.provoke()
	elif mode == "play" and friday.conflict != null and event.is_action_pressed("stage_bar"):
		friday.conflict.tool_strike()
	elif mode == "play" and friday.conflict != null and not event.is_echo() and event.is_action_pressed("stage_pop"):
		friday.conflict.fire_prop()
	elif mode == "play" and event.is_action_pressed("radio") and driving:
		hud.message("Радио КУНИС 91,4 FM" if sound.toggle_radio() else "Радио выключено")
	elif mode == "play" and event.is_action_pressed("phone"):
		_phone()
	elif mode == "play" and event.is_action_pressed("act"):
		if context != "exit_transit" or not friday.region.lost.bus_action():
			_act()
	elif mode == "play" and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and friday.conflict != null and friday.conflict.has_method("quick_reply"):
			friday.conflict.call("quick_reply")
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
	elif mode == "play" and event is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
		player.aim(event.relative)


func _show_title() -> void:
	sound.ambience(false)
	dressing.weather(Vector3.ZERO, 0.0)
	mode = "title"
	world.call("set_hour", 18.65)
	world.call("set_weather", 0, 0.0, 0.0)
	weather_landscape_id = -1
	dressing.set_hour(18.65)
	camera.position = Vector3(9.1, 2.36, 18.8)
	camera.look_at(Vector3(-0.7, 1.85, 3.6))
	saved = slot.load_latest()
	hud.title(not saved.is_empty(), {
		"resume": _resume, "new_game": _request_new.bind(true), "episode": _request_new.bind(false), "help": func(): _help(true),
	}, slot.error, quiet)
	_publish_qa()


func _request_new(campaign_mode: bool) -> void:
	if saved.is_empty():
		_begin(campaign_mode)
		return
	_open("replace", "СОХРАНЕНИЕ", "Начать заново?", "Новая партия займёт место текущей.", [
		["Новая игра", _begin.bind(campaign_mode)], ["К главному меню", _show_title],
	])


func _begin(campaign_mode := false) -> void:
	last_transfer = -1
	money_gesture_left = 0.0
	slot.allow_replacement()
	dinner = Dinner.new()
	dinner.state.run_id = Crypto.new().generate_random_bytes(16).hex_encode()
	if campaign_mode:
		dinner.state.population_seed = randi_range(1, 2147483646)
	player.position = HOME
	player.stop()
	player.heading = 0.0
	player.pitch = -0.20
	player.visual.rotation.y = 0.0
	player.seated = false
	player.set_crouched(false)
	player.show()
	driving = false
	impact_latched = false
	motor_pool.reset(self,campaign_mode)
	car.set_profile("sedan")
	car.position = Car.START
	car.face_destination()
	people.sanya.position = SANYA_SEAT
	people.sanya.rotation.y = PI * 0.5
	people.sanya.call("pose", 0.0, true, 0.0)
	visit_was_inside = false
	check_in_hand = false
	show_check = 0.0
	serving = 0.0
	staff_return = false
	people.lida.position = LIDA
	comic_beat = 0.0
	comic_started = false
	sanya_path.clear()
	sanya_at_stop = false
	comments.clear()
	minutes = 1060.0
	reset_camera = true
	if not campaign_mode:
		hud.message("Санёк ждёт в «До получки». Иди прямо по тротуару.")
	friday.enter(campaign_mode)
	_close()
	_update_props()
	_save()


func _resume() -> void:
	last_transfer = -1
	money_gesture_left = 0.0
	if saved.is_empty():
		return
	dinner = Dinner.new()
	dinner.state.merge(saved.dinner, true)
	dinner.state.get_or_add("run_id", "legacy-" + str(dinner.state.get("population_seed", 2451)))
	player.position = _vector(saved.get("hero", [HOME.x, HOME.y, HOME.z]))
	player.heading = float(saved.get("heading", 0.0))
	player.pitch = -0.20
	player.visual.rotation.y = player.heading
	player.stop()
	motor_pool.restore(self,saved)
	car.position = _vector(saved.get("car", [Car.START.x, Car.START.y, Car.START.z]))
	car.face_destination()
	car.rotation.y = float(saved.get("car_heading", car.rotation.y))
	car.restore_state(saved.get("car_state", {}))
	driving = bool(saved.get("driving", false))
	impact_latched = bool(saved.get("impact_latched", false))
	player.visible = not driving
	player.seated = bool(saved.get("seated", false))
	player.set_crouched(bool(saved.get("crouched", false)))
	visit_was_inside = bool(dinner.state.inside)
	minutes = float(saved.get("minutes", 1060.0))
	check_in_hand = bool(saved.get("check", false))
	comic_started = bool(saved.get("comic_started", false))
	comic_beat = float(saved.get("comic_beat", 0.0))
	serving = 2.45 if dinner.state.meal == "ordered" else 0.0
	staff_return = false
	people.lida.position = LIDA
	comments = saved.get("comments", {})
	sanya_at_stop = bool(saved.get("at_stop", false)) and int(dinner.state.day) == 1
	var chapter: Dictionary = saved.get("friday", {})
	friday.enter(bool(chapter.get("campaign_mode", false)), chapter)
	sanya_path.clear()
	people.sanya.position = BUS_STOP if sanya_at_stop else SANYA_SEAT
	people.sanya.rotation.y = 0.0 if sanya_at_stop else PI * 0.5
	people.sanya.call("pose", 0.0, not sanya_at_stop, 0.0)
	if bool(saved.get("headed_to_stop", false)) and not sanya_at_stop and int(dinner.state.day) == 1:
		_walk_sanya_out()
	_update_props()
	reset_camera = true
	_close()
	if friday.active:
		if friday.conflict.hero_dead():
			friday.conflict.show_death_result()
		elif friday.conflict.serving_sentence():
			friday.conflict.show_prison_result()
		elif friday.conflict.hero_collapse_pending():
			friday.conflict.show_hero_crisis()
		elif friday.campaign.progress.ending == "reputation":
			friday.show_reputation_result()


func _vector(data: Array) -> Vector3:
	if data.size() != 3:
		return HOME
	return Vector3(float(data[0]), float(data[1]), float(data[2]))


func _save() -> void:
	save_tick = 0.0
	saved = {
		"dinner": dinner.state, "hero": [player.position.x, player.position.y, player.position.z],
		"car": [car.position.x, car.position.y, car.position.z], "heading": player.heading, "car_heading": car.rotation.y,
		"car_state": car.save_state(), "fleet": motor_pool.snapshot(self), "impact_latched": impact_latched,
		"seated": player.seated, "crouched": player.crouched, "driving": driving, "minutes": minutes, "check": check_in_hand,
		"comic_started": comic_started, "comic_beat": comic_beat, "at_stop": sanya_at_stop,
		"headed_to_stop": not sanya_path.is_empty(), "comments": comments, "friday": friday.snapshot(),
	}
	if not slot.write(saved):
		hud.message(slot.error)
	_publish_qa()


func _actor(id: String, parent: Node, at: Vector3, yaw: float) -> Node3D:
	var actor: Node3D = load("res://characters/actor.gd").new()
	parent.add_child(actor)
	actor.position = at
	actor.rotation.y = yaw
	actor.call("setup", id)
	if id != "hero":
		actor.add_to_group("conflict_residents")
		actor.call("set_person_solid", true)
	return actor


func _advance_time(delta: float) -> void:
	if friday.active:
		friday.advance(delta)
	else:
		minutes = minf(minutes + delta * Clock.GAME_MINUTES_PER_SECOND, 1439.0)
		dinner.state.minute = int(minutes)
	if int(minutes) != next_light_update:
		next_light_update = int(minutes)
		friday.follow_early_landscape(player.position, minutes / 60.0)
		world.call("set_hour", minutes / 60.0)
		dressing.set_hour(minutes / 60.0)
	var absolute_minute := friday.absolute_minute if friday.active else (int(dinner.state.day) - 1) * WorldWeather.DAY + minutes
	var sample := floori(absolute_minute * 4.0)
	var landscape: Node3D = friday.landscape if friday.region == null else friday.region.regions
	var landscape_id := landscape.get_instance_id() if is_instance_valid(landscape) else 0
	if sample != last_weather_sample or landscape_id != weather_landscape_id:
		last_weather_sample = sample
		var forecast := WorldWeather.at(absolute_minute)
		if forecast != weather or landscape_id != weather_landscape_id:
			weather = forecast
			weather_landscape_id = landscape_id
			snow_season = weather.season == 2
			raining = weather.precipitation > 0.08
			world.call("set_weather", weather.season, weather.ground, weather.cloud)
			get_tree().call_group("regional_landscape", "set_weather", weather.season, weather.ground)
	var outdoors := not visit_was_inside and friday.room.is_empty()
	if outdoors and weather.precipitation > 0.0 and is_instance_valid(landscape):
		outdoors = not landscape.malls.shelters(player.position)
	dressing.weather(player.position, float(weather.precipitation) if outdoors else 0.0, snow_season)


func _follow_camera(delta: float) -> void:
	if friday.region!=null and friday.region.trade!=null and friday.region.trade.barber.frame_camera(camera):
		return
	var outside := friday.room.is_empty() and not visit_was_inside
	camera.far = Distant.CAMERA_FAR if outside else 110.0
	var aim := player.position + Vector3(0, 0.94 if player.crouched else 1.34, 0)
	var yaw := player.heading
	var pitch := player.pitch
	var length := 4.25
	var shoulder := 0.52
	var rail: Node3D = null
	if friday.region != null and friday.region.freight.riding() and is_instance_valid(friday.region.freight.vehicle()):
		var truck: Node3D = friday.region.freight.vehicle()
		aim = truck.global_position + Vector3.UP * 1.68
		yaw = truck.rotation.y
		pitch = -.29
		length = 9.0
		shoulder = .65
	elif friday.region != null and friday.region.in_transit():
		length = 5.7
		shoulder = 0.0
		if friday.region.transport != null:
			rail = friday.region.transport.rail_camera()
		if is_instance_valid(rail):
			aim = rail.global_position + Vector3.UP * 2.35
			yaw = rail.rotation.y
			pitch = -0.42
			length = 14.7
			shoulder = 7.0
	elif friday.region != null and friday.region.rotor.riding():
		var rotor = friday.region.rotor
		aim = rotor.camera_anchor()
		yaw = rotor.vehicle.rotation.y
		pitch = -.29
		length = 8.65
		shoulder = .5
	elif driving:
		aim = car.position + Vector3(0, 0.88, 0)
		yaw = car.rotation.y
		pitch = -0.29
		length = 4.6
		shoulder = 0.0
	elif player.seated:
		aim = SEAT + Vector3(0.58, 0.97, -0.20)
		yaw = -0.18
		pitch = -0.23
		length = 2.66
		shoulder = 0.1
	elif visit_was_inside or not friday.room.is_empty():
		length = 2.5
	var offset := Vector3(shoulder, -sin(pitch) * length, cos(pitch) * length).rotated(Vector3.UP, yaw)
	var ideal := aim + offset
	var rail_view := is_instance_valid(rail)
	var end := _camera_end(aim, ideal, not rail_view)
	if rail_view and end.distance_squared_to(aim) < 25.0:
		var other_side := Vector3(-shoulder, offset.y, cos(pitch) * length).rotated(Vector3.UP, yaw)
		var alternate := _camera_end(aim, aim + other_side, false)
		if alternate.distance_squared_to(aim) > end.distance_squared_to(aim):
			end = alternate
	if reset_camera or camera.position.distance_to(end) > 9.0:
		camera.position = end
		reset_camera = false
	else:
		var blend := camera.position.lerp(end, 1.0 - exp(-delta * 14.0))
		camera.position = _camera_end(aim, blend, not rail_view)
	if aim.distance_squared_to(camera.position) > 0.001:
		camera.look_at(aim)


func _camera_end(aim: Vector3, end: Vector3, use_volume := true) -> Vector3:
	var space := get_world_3d().direct_space_state
	if not use_volume:
		var ray := PhysicsRayQueryParameters3D.create(aim, end, 1)
		var hit := space.intersect_ray(ray)
		if not hit.is_empty():
			var point: Vector3 = hit.position
			return point.move_toward(aim, 0.14)
		return end
	if aim.is_equal_approx(end):
		return aim
	# Bound the near-plane corners in every camera orientation, including a wide viewport.
	var half_plane := camera.get_camera_projection().get_viewport_half_extents()
	var radius := sqrt(camera.near * camera.near + half_plane.length_squared()) + 0.02
	if not is_equal_approx(_camera_volume.radius, radius):
		_camera_volume.radius = radius
	if _camera_sweep.shape == null:
		_camera_sweep.shape = _camera_volume
		_camera_sweep.collision_mask = 1 # World geometry. Walkers and cars have separate layers.
	var start := aim
	_camera_sweep.transform = Transform3D(Basis.IDENTITY, start)
	_camera_sweep.motion = Vector3.ZERO
	if not space.intersect_shape(_camera_sweep, 1).is_empty():
		# Motion queries skip initial overlaps. Allow a short exit only along a clear center line.
		start = aim.move_toward(end, radius * 2.0)
		var exit_ray := PhysicsRayQueryParameters3D.create(aim, start, 1)
		exit_ray.hit_from_inside = true
		_camera_sweep.transform.origin = start
		if not space.intersect_ray(exit_ray).is_empty() or not space.intersect_shape(_camera_sweep, 1).is_empty():
			return aim
	var motion := end - start
	_camera_sweep.motion = motion
	var fractions := space.cast_motion(_camera_sweep)
	if fractions.is_empty() or fractions[0] >= 1.0:
		return end
	return start + motion.normalized() * maxf(motion.length() * fractions[0] - 0.015, 0.0)


func _door_crossing() -> void:
	var at := player.position
	var now_inside := at.z < DOOR.z - 0.17 and at.z > -8.5 and absf(at.x) < 6.2
	if now_inside == visit_was_inside:
		return
	visit_was_inside = now_inside
	if now_inside:
		dinner.apply("visit")
		if int(dinner.state.day) > 1:
			hud.message("Лида на смене. Узнай, кто вчера закрыл счёт.")
		else:
			sound.effect("door")
	else:
		var unpaid := str(dinner.state.meal) in ["served", "eaten"]
		var witnessed := _lida_sees_door()
		var observation := "seen" if witnessed else "unseen"
		if sanya_at_stop and not dinner.state.agreed and unpaid:
			observation = "refused" if witnessed else "unseen_refused"
		dinner.apply("leave", observation)
		if serving > 0.0:
			serving = 0.0
			staff_return = true
		sound.effect("door")
		if unpaid:
			var amount := int(dinner.state.total)
			match str(dinner.state.meal):
				"sanya_paid":
					hud.message("Санёк оставил в кассе %d ₽." % amount)
				"left_unpaid":
					hud.message("Счёт на %d ₽ остался у Лиды." % amount)
	_update_props()
	_save()


func _lida_sees_door() -> bool:
	var lida: Node3D = people.lida
	var origin := lida.position + Vector3.UP * 1.58
	var target := player.position + Vector3.UP * (0.92 if player.crouched else 1.42)
	var sightline := PhysicsRayQueryParameters3D.create(origin, target, 1)
	var clear := get_world_3d().direct_space_state.intersect_ray(sightline).is_empty()
	var light := 0.88 if minutes > 18.0 * 60.0 else 1.0
	return Perception.evaluate(origin, -lida.basis.z, target, -player.visual.basis.z, light, clear, player.crouched) != "hidden"


func _advance_scene(delta: float) -> void:
	if show_check > 0.0:
		show_check -= delta
		if show_check <= 0.0:
			_update_props()
	if serving > 0.0:
		serving -= delta
		if serving <= 0.0 and dinner.apply("serve"):
			staff_return = true
			_gesture(people.lida, "give")
			sound.effect("plate")
			sound.speak("lida_serve")
			hud.message("Лида  ·  Горячее. Чек на краю стола.")
			_update_props()
			_save()
	if comic_beat > 0.0:
		comic_beat -= delta
		if comic_beat <= 0.0:
			sound.effect("bus")
			sound.speak("sanya_jacket")
			_open("jacket", "САНЁК", "«Подержи, я на секунду»", "С улицы слышно, как автобус спускает воздух. Санёк вскакивает и суёт тебе куртку.", [
				["Взять куртку", _send_sanya.bind(true)],
				["Пропустить его к выходу", _send_sanya.bind(false)],
			])


func _advance_cast(delta: float) -> void:
	var sanya: Node3D = people.sanya
	if friday.region != null and friday.region.home_resident != null and friday.region.home_resident.at_home:
		sanya.call("pose", 0.0, true, delta)
	elif sanya_path.is_empty():
		sanya.call("pose", 0.0, not sanya_at_stop, delta)
	elif not sanya_at_stop:
		var target := sanya_path[0]
		var vector := target - sanya.position
		sanya.position = sanya.position.move_toward(target, delta * 3.8)
		if vector.length_squared() > 0.012:
			sanya.rotation.y = lerp_angle(sanya.rotation.y, atan2(-vector.x, -vector.z), delta * 9.0)
		sanya.call("pose", 3.8, false, delta)
		if sanya.position.distance_to(target) < 0.03:
			sanya_path.remove_at(0)
			if sanya_path.is_empty():
				sanya_at_stop = true
				sanya.rotation.y = 0.0
	people.timur.call("pose", 0.0, true, delta)
	var lida: Node3D = people.lida
	if serving > 0.0 or staff_return:
		var at := SERVICE_SPOT if serving > 0.0 else LIDA
		var step := minf(3.7 * delta, lida.position.distance_to(at))
		lida.position = lida.position.move_toward(at, step)
		if staff_return and lida.position.distance_squared_to(LIDA) < 0.01:
			staff_return = false
		if step > 0.006:
			var direction := at - lida.position
			if direction.length_squared() > 0.014:
				lida.rotation.y = lerp_angle(lida.rotation.y, atan2(-direction.x, -direction.z), delta * 8.0)
			lida.call("pose", step / delta, false, delta)
			return
	if visit_was_inside:
		var facing := player.position - lida.position
		if facing.length_squared() > 0.1 and facing.length_squared() < 148.0:
			lida.rotation.y = lerp_angle(lida.rotation.y, atan2(-facing.x, -facing.z), delta * 5.0)
	lida.call("pose", 0.0, false, delta)


func _send_sanya(take: bool) -> void:
	if take:
		dinner.apply("take_jacket")
		check_in_hand = false
		_gesture(player.visual, "receive")
		_update_props()
	else:
		dinner.apply("head_for_bus")
	_close()
	_walk_sanya_out()
	hud.message("Санёк спешит к остановке. Можешь пойти за ним.")
	_save()


func _walk_sanya_out() -> void:
	sanya_path = PackedVector3Array([
		Vector3(4.6, 0, 0.45), Vector3(0, 0, 1.0), Vector3(0, 0, 7.6),
		Vector3(0.35, 0, 20.0), BUS_STOP,
	])


func _refresh_context() -> void:
	context = ""
	if friday.region != null and friday.region.freight.riding():
		context = friday.region.freight.spot()
		return
	if friday.region != null and friday.region.rotor.riding():
		context = friday.region.rotor.spot()
		return
	var at := player.position
	var chapter_context := friday.target(at)
	if not chapter_context.is_empty():
		context = chapter_context
		return
	if driving:
		context = "exit_car"
	elif player.seated:
		context = "table"
	elif visit_was_inside:
		if _flat_distance(at, LIDA) < 2.05:
			context = "lida"
		elif dinner.state.meal not in ["paid", "sanya_paid", "left_unpaid"] and _flat_distance(at, SEAT) < 1.88:
			context = "table"
		elif not sanya_at_stop and sanya_path.is_empty() and _flat_distance(at, SANYA_SEAT) < 1.85:
			context = "sanya"
		elif _flat_distance(at, TIMUR_SEAT) < 1.62:
			context = "timur"
	elif sanya_at_stop and _flat_distance(at, BUS_STOP) < 2.4:
		context = "bus_sanya"
	elif motor_pool.nearest(self) != null:
		context = "car"
	elif not friday.active and _flat_distance(at, HOME) < 4.1 and int(dinner.state.day) == 1 and str(dinner.state.meal) in ["paid", "sanya_paid", "left_unpaid"]:
		context = "home"


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))


func _act() -> void:
	if friday.interact(context):
		return
	match context:
		"table":
			_table()
		"sanya", "lida", "timur":
			_talk(context)
		"bus_sanya":
			dinner.apply("catch_sanya")
			_save()
			_talk("sanya")
		"car":
			_enter_car()
		"exit_car":
			_leave_car()
		"home":
			_open("rest", "ДОМ", "Переночевать?", "Утром Лида будет на смене. Санёк обещал зайти к открытию.", [
				["До утра", _morning],
				["Остаться во дворе", _close],
			])


func _table() -> void:
	if not player.seated:
		if dinner.state.meal == "none":
			dinner.apply("seat")
			sound.speak("sanya_seat")
		player.position = SEAT
		player.stop()
		player.seated = true
		player.set_crouched(false)
		player.visual.rotation.y = -PI * 0.5
		_save()
	var rows: Array = []
	var body := ""
	var title_text := "Стол у окна"
	match str(dinner.state.meal):
		"none", "seated":
			body = "Санёк занял стол. За выбранное блюдо отвечаешь ты."
			for item: Dictionary in dinner.menu:
				rows.append(["%s  ·  %d ₽" % [item.name, item.price], _order.bind(item.id)])
		"ordered":
			body = "Лида унесла заказ на кухню."
			rows.append(["Подождать за столом", _close])
		"served", "eaten":
			title_text = str(dinner.state.items[0].name)
			body = "На чеке %d ₽. %s" % [
				int(dinner.state.total), "Санёк согласился закрыть счёт." if dinner.state.agreed else "Плательщик — ты.",
			]
			if dinner.state.meal == "served":
				rows.append(["Поесть", _eat])
			rows.append(["Взять чек и оплатить  ·  %d ₽" % int(dinner.state.total), _pay])
			if not dinner.state.agreed and not sanya_at_stop and sanya_path.is_empty():
				rows.append(["Спросить, заплатит ли Санёк", _ask_sanya])
		"paid":
			body = "Чек закрыт. Лида получила %d ₽." % int(dinner.state.total)
	rows.append(["Встать из-за стола", _stand])
	_open("table", "ДО ПОЛУЧКИ", title_text, body, rows)


func _order(id: String) -> void:
	if dinner.apply("order", id):
		serving = 2.45
		staff_return = false
		sound.speak("lida_order")
		hud.message("Лида  ·  Сейчас принесу.")
		_save()
	_close()


func _eat() -> void:
	if dinner.apply("eat"):
		_gesture(player.visual, "eat")
		_call_for_dessert()
		_update_props()
		_save()
	_close()


func _call_for_dessert() -> void:
	if comic_started:
		return
	comic_started = true
	comic_beat = 2.6
	sound.speak("sanya_dessert")
	hud.message("Санёк  ·  " + CALL_OUT)


func _pay() -> void:
	if dinner.apply("pay"):
		check_in_hand = true
		show_check = 0.22
		_gesture(player.visual, "receive")
		_update_props()
		sound.effect("terminal")
		hud.message("Лида получила %d ₽. Счёт закрыт." % int(dinner.state.total))
		_save()
	else:
		hud.message("На счёте не хватает денег.")
	_close()


func _ask_sanya() -> void:
	dinner.apply("ask_sanya")
	_save()
	_talk("sanya")


func _stand() -> void:
	player.seated = false
	player.position = AISLE
	player.visual.rotation.y = PI
	player.heading = PI
	player.stop()
	reset_camera = true
	_close()
	_save()


func _talk(who: String) -> void:
	var names := {"lida": "Лида", "sanya": "Санёк", "timur": "Тимур"}
	inspection = dinner.line(who)
	if friday.active:
		inspection = friday.hygiene.social_line(inspection, "Поговорим позже. Проветрись сначала.")
	if int(dinner.state.day) > 1:
		comments[who] = true
	if who == "timur":
		if dinner.has_event("timur", "agreed"):
			sound.speak("timur_agreed")
		elif dinner.has_event("timur", "entrusted_jacket"):
			sound.speak("timur_jacket")
		else:
			sound.speak("timur_memory" if dinner.has_event("timur", "ordered") else "timur_hello")
	elif who == "lida":
		sound.speak("lida_" + _lida_voice())
	else:
		var followup := ""
		if int(dinner.state.day) > 1:
			if dinner.has_event("sanya", "returned_jacket"):
				followup = "sanya_returned"
			elif dinner.state.get("jacket", "") == "hero":
				followup = "sanya_kept" if dinner.state.get("follows_bus", false) else "sanya_stayed"
		sound.speak("sanya_" + _sanya_voice(), followup)
	var rows: Array = []
	if int(dinner.state.debt) > 0 and who == dinner.state.creditor and int(dinner.state.day) > 1:
		rows.append(["Вернуть %d ₽" % int(dinner.state.debt), _repay.bind(who)])
	if who == "sanya" and dinner.state.get("jacket", "") == "hero" and (sanya_at_stop or int(dinner.state.day) > 1):
		rows.append(["Отдать куртку", _return_jacket])
	rows.append(["Закончить разговор", _close])
	if who == "lida" and int(dinner.state.day) > 1:
		rows.append(["Попросить чай в долг", _ask_lida_credit])
	_open("talk_" + who, "ОСТАНОВКА" if sanya_at_stop and who == "sanya" else "ДО ПОЛУЧКИ", names[who], inspection, rows)
	_save()


func _lida_voice() -> String:
	if dinner.has_event("lida", "repaid"):
		return "repaid"
	match str(dinner.state.meal):
		"paid":
			return "self"
		"sanya_paid":
			return "sanya_paid"
		"left_unpaid":
			return "unpaid"
	return "hello"


func _sanya_voice() -> String:
	if context == "bus_sanya":
		return "returned" if dinner.has_event("sanya", "returned_jacket") else "bus"
	if dinner.has_event("sanya", "repaid"):
		return "repaid"
	if dinner.state.creditor == "sanya":
		return "covered"
	if dinner.state.agreed and dinner.state.outcome == "":
		return "agrees"
	match str(dinner.state.outcome):
		"self":
			return "self"
		"agreed":
			return "agreed"
		"walkout":
			return "walkout"
	return "seat"


func _ask_lida_credit() -> void:
	if friday.active and friday.hygiene.refuses_credit():
		inspection = "С таким запахом я в долг ничего не дам."
		_open("credit_lida", "ДО ПОЛУЧКИ", "Лида", inspection,
			[["Вернуться", _talk.bind("lida")], ["Чай по кассе  ·  90 ₽", _buy_tea]])
		return
	if not dinner.apply("ask_credit"):
		return
	inspection = dinner.credit_line()
	var result: Dictionary = dinner.state.credit_result
	match str(result.get("reason", "")):
		"seen":
			sound.speak("lida_credit_seen")
		"rumor":
			sound.speak("lida_credit_rumor")
		_:
			sound.speak("lida_credit_yes")
	var rows := [["Вернуться к разговору", _talk.bind("lida")], ["Чай по кассе  ·  90 ₽", _buy_tea]]
	if bool(result.get("allowed", false)):
		rows.insert(1, ["Записать чай на свой счёт", _buy_tea.bind(true)])
	_open("credit_lida", "ДО ПОЛУЧКИ", "Лида", inspection, rows)
	if bool(result.get("recorded", false)):
		hud.message("Чёртофон  ·  «До получки» просит предоплату")
	_save()


func _buy_tea(credit := false) -> void:
	if credit:
		dinner.state["tea_debt"] = int(dinner.state.get("tea_debt", 0)) + 90
	elif not Ledger.new(dinner.state).transfer("hero", Dinner.VENUE, 90, "tea_at_counter"):
		hud.message("На чай нужно 90 ₽.")
		return
	sound.effect("plate")
	hud.message("Лида налила чай. " + ("В тетради ещё 90 ₽." if credit else "Оплачено 90 ₽."))
	_close()
	_save()


func _repay(who: String) -> void:
	if dinner.apply("repay"):
		hud.message("Долг закрыт.")
		sound.effect("terminal")
		_talk(who)


func _return_jacket() -> void:
	if dinner.apply("return_jacket"):
		_gesture(player.visual, "give")
		_update_props()
		hud.message("Куртка снова у Санька.")
		_save()
	_talk("sanya")


func _gesture(actor: Node3D, kind: String) -> void:
	if actor.has_method("gesture"):
		actor.call("gesture", kind)


func _money_handoff(delta: float) -> void:
	var entries: Array = dinner.state.get("transfers", [])
	if money_gesture_left > 0.0:
		money_gesture_left = maxf(0.0, money_gesture_left - delta)
		if money_gesture_left == 0.0:
			_update_props()
	if last_transfer < 0 or entries.size() < last_transfer:
		last_transfer = entries.size()
	if entries.size() == last_transfer:
		return
	var previous := last_transfer
	last_transfer = entries.size()
	for i in range(entries.size() - 1, previous - 1, -1):
		var row: Dictionary = entries[i]
		if row.from != "hero" and row.to != "hero":
			continue
		var outgoing: bool = row.from == "hero"
		var party: String = row.to if outgoing else row.from
		if not driving and not (friday.conflict != null and friday.conflict.active()):
			money_gesture_left = .95
			player.visual.call("hold", "cash" if (not outgoing and not row.get("to_card", false)) or int(row.get("cash_used", 0)) > 0 else "bank_card")
			_gesture(player.visual, "give" if outgoing else "receive")
			for actor: Node3D in get_tree().get_nodes_in_group("conflict_residents"):
				if actor.get_meta("resident_id", "") == party and actor.is_visible_in_tree() and actor.global_position.distance_to(player.global_position) < 3.0:
					_gesture(actor, "receive" if outgoing else "give")
					break
		hud.show_transfer("%s%d ₽  ·  %s" % ["−" if outgoing else "+", row.amount, Pockets.party(self, party)])
		return


func _update_props() -> void:
	preload("res://art/barber/hero_groom.gd").apply(player.visual,dinner.state.get("grooming",{}))
	preload("res://art/barber/hero_groom.gd").outfit(player.visual,str(dinner.state.get("horse_malls",{}).get("outfit","")))
	var status := str(dinner.state.meal)
	var food := status == "served"
	var check: bool = status in ["served", "eaten"] and dinner.state.inside
	if world.has_method("set_table_scene"):
		world.call("set_table_scene", food, check or show_check > 0.0)
	if player.visual.has_method("hold") and money_gesture_left <= 0.0:
		var item := "receipt" if check_in_hand and show_check <= 0.0 else ("jacket" if dinner.state.get("jacket", "") == "hero" else "")
		if friday.region != null and not friday.region.mayor.state.owner_crates.is_empty():
			item = "parcel"
		elif friday.region != null and friday.region.roadside != null and friday.region.roadside.carrying_lunch():
			item = "parcel"
		elif friday.region != null and friday.region.state.task.get("kind") == "favor":
			item = "parcel"
		elif friday.region != null and friday.region.crew.job.state.paper_holder == "hero":
			item = "receipt"
		elif item.is_empty() and friday.region != null and friday.region.lost != null:
			if friday.region.lost.state.bag == "hero":
				item = "fishers_satchel"
			elif friday.region.lost.state.can == "hero":
				item = "yard_cat_can"
		if item.is_empty() and friday.active and friday.week != null:
			if friday.week.state.items.groceries.holder == "hero":
				item = "parcel"
			elif friday.week.state.items.bag.holder == "hero":
				item = "crew_bag"
		if friday.conflict != null and friday.conflict.active():
			item = {"stage_pop": "stage_popper", "stage_bar": "stage_bar"}.get(friday.conflict.state.active.get("last_action", ""), "")
		player.visual.call("hold", item)


func _enter_car() -> void:
	var nearby := motor_pool.nearest(self)
	if not motor_pool.enterable(self,nearby):
		hud.message("Двери заперты. У мастера продаётся машина." if nearby == motor_pool.vehicles.private else "Нужны ключи владельца.")
		return
	car = nearby
	if car == motor_pool.vehicles.ambulance:
		dinner.state.issued_van = true
	driving = true
	player.set_crouched(false)
	player.hide()
	player.stop()
	car.reset_motion()
	impact_latched = false
	reset_camera = true
	sound.effect("door")
	hud.message("W — газ   ·   S — тормоз, затем назад   ·   F — выйти")
	if friday.region != null:
		friday.region.crew.update(0.0)
	_save()


func _leave_car() -> void:
	if absf(car.speed) > 1.2:
		hud.message("Сначала останови машину.")
		return
	var safe := car.safe_exit_point()
	if not safe.is_finite():
		hud.message("У дверей нет места. Отъедь от препятствия.")
		return
	driving = false
	player.position = safe
	if friday.region != null:
		friday.region.crew.update(0.0)
	player.heading = car.rotation.y
	player.show()
	player.stop()
	reset_camera = true
	sound.effect("door")
	_save()


func _track_impact() -> void:
	if car.collision_speed <= 0.1 and absf(car.speed) > 2.8:
		impact_latched = false
	if car.collision_speed <= 3.4 or impact_latched:
		return
	impact_latched = true
	var result := motor_pool.impact(self,car.collision_speed)
	var witness: String = traffic.witness_impact(car.impact_driver)
	hud.message(result if witness.is_empty() else result + " Водитель тебя узнал: " + witness + ".")
	_save()


func _morning() -> void:
	if not dinner.apply("next_day"):
		return
	minutes = 8.0 * 60.0
	if not friday.active:
		car.face_destination()
	people.sanya.position = SANYA_SEAT
	people.sanya.rotation.y = PI * 0.5
	sanya_at_stop = false
	sanya_path.clear()
	comic_beat = 0.0
	_set_fps()
	_close()
	_save()
	hud.message("Суббота, 08:00. Вернись в «До получки».")


func _close() -> void:
	mode = "play"
	panel = ""
	_update_props()
	hud.clear_overlay()
	sound.ambience(true)
	_refresh_readout(1.0)


func _open(id: String, kicker: String, title_text: String, body: String, rows: Array) -> void:
	mode = "modal"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	panel = id
	if qa:
		qa_choices = rows.map(func(row: Array) -> String: return str(row[0]))
	if not driving:
		player.stop()
	hud.panel(kicker, title_text, body, rows)
	_publish_qa()


func _pause() -> void:
	_save()
	_open("pause", "ЧЁРТ", "Пауза", "Текущий прогресс записан, если браузер разрешил сохранение.", [
		["Вернуться", _close],
		["Управление и настройки", func(): _help(false)],
		["В главное меню", _show_title],
	])


func _phone() -> void:
	player.visual.call("hold", "phone")
	var body := "Наличными %d ₽   ·   На карте %d ₽" % [int(dinner.state.cash), int(dinner.state.card)]
	if int(dinner.state.debt) > 0:
		body += "\nДолг %d ₽ — %s." % [int(dinner.state.debt), "Саньку" if dinner.state.creditor == "sanya" else "ресторану"]
	if int(dinner.state.get("tea_debt", 0)) > 0:
		body += "\nЧай у Лиды — ещё %d ₽." % int(dinner.state.tea_debt)
	body += "\n\n" + (friday.phone_status() if friday.active else _objective())
	var count := Reputation.new(dinner.state).count()
	var rows := [
		["Убрать телефон", _close],
		["Репутация  ·  %d из 20" % count, _reputation_places.bind("brod")],
	]
	rows.append_array(friday.phone_rows())
	if friday.active and friday.campaign.reputation.won():
		rows.insert(2,["Итог кампании · ЧЁРТ",friday.show_reputation_result])
	_open("phone", "ЧЁРТОФОН", "Дела и деньги", body, rows)


func _reputation_places(id: String, page := 0) -> void:
	var reputation := Reputation.new(dinner.state)
	for place: Dictionary in reputation.map():
		if place.id != id:
			continue
		var rows := []
		for site: Dictionary in place.sites.slice(page * 5, (page + 1) * 5):
			var color := Color("#ed8272") if site.status == "red" else Hud.DIM
			var status := "предоплата" if site.status == "red" else "обычные условия"
			rows.append(["%s  ·  %s" % [site.name, status], _reputation_note.bind(place, site, page), color])
		if (page + 1) * 5 < place.sites.size():
			rows.append(["Следующие адреса", _reputation_places.bind(id, page + 1)])
		if page > 0:
			rows.append(["Предыдущие адреса", _reputation_places.bind(id, page - 1)])
		if id == "bereg" and friday.region != null:
			rows.push_front(["Вечерний квартал Куниса", friday.region.kunis_directory])
		rows.append(["Все поселения", _reputation_page.bind(0)])
		rows.append(["Назад", _phone])
		_open("reputation", "ЗДЕСЬ ТЕБЯ ЗНАЮТ  ·  %d ИЗ 20" % reputation.count(), place.name,
			_reputation_progress(place), rows)
		return


func _reputation_progress(place: Dictionary) -> String:
	var marks: Array[String]=[]
	for circle:String in ["commerce","neighbors","gathering"]:
		var names:Dictionary={"commerce":"касса","neighbors":"соседи","gathering":"компания"}
		if place.circles.has(circle):
			marks.append(names[circle])
	var known:="пока никто" if marks.is_empty() else ", ".join(marks)
	var line:="Разных проступков со свидетелями: %d/2. Об одной истории знают: %s (%d/3). Личный отказ: %s." % [mini(2,int(place.acts)),known,marks.size(),"получен" if place.refused else "ещё нет"]
	if place.status!="red":
		line+="\nМестные замечают разные вещи. У кассы можно пообещать помочь и попросить записать вход в долг. После срока зайди снова и услышь ответ сам."
	if place.special_pending:
		line+="\nКунис ждёт развязки с пивоварнями «Пузырчатого коня» и мэром."
	return line


func _reputation_note(place: Dictionary, site: Dictionary, page := 0) -> void:
	var reason := str(site.get("cause", ""))
	if reason.is_empty() and site.id == "do_poluchki" and site.status == "red":
		reason = "Лида видела, как ты ушёл с открытым счётом. Теперь сначала расчёт."
	if reason.is_empty():
		reason = "Ты ещё не получил предупреждения от хозяина."
	var provider := str(site.get("provider", ""))
	if not provider.is_empty() and friday.active:
		var person: Dictionary = friday.population.people.get(provider, {})
		var title := str(person.get("name", friday.phone.NAMES.get(provider, "")))
		if not title.is_empty():
			reason += "\nУ двери — " + title + "."
	var rows := [["К адресам", _reputation_places.bind(place.id, page)]]
	if site.status == "red" and friday.region != null and friday.region.refusal_point(place.id,site.id).is_finite():
		rows.push_front(["Показать дверь на радаре",friday.region.track_refusal.bind(place.id,site.id,site.name)])
	_open("reputation_note", place.name.to_upper(), site.name, reason,rows)


func _reputation_page(page: int) -> void:
	var reputation := Reputation.new(dinner.state)
	var locations := reputation.map()
	var rows := []
	var start := page * 5
	for index in range(start, mini(start + 5, locations.size())):
		var entry: Dictionary = locations[index]
		var color := Color("#ed8272") if entry.status == "red" else Hud.DIM
		rows.append([entry.name, _reputation_places.bind(entry.id), color])
	if page < 3:
		rows.append(["Следующие адреса", _reputation_page.bind(page + 1)])
	if page > 0:
		rows.append(["Предыдущие адреса", _reputation_page.bind(page - 1)])
	rows.append(["В телефон", _phone])
	_open("reputation_list", "ЧЁРТОФОН", "%d из 20" % reputation.count(),
		"Местные могут знать разные истории об одном человеке.", rows)


func _help(from_title: bool) -> void:
	_open("help_title" if from_title else "help", "НАСТРОЙКИ", "Управление",
		"WASD и стрелки — движение, мышь — обзор. Shift — бег, C — присесть, пробел — прыжок. E — действие, F — транспорт, R в машине — радио. ЛКМ или Q — удар по человеку перед героем, E — действие, C — защита, G — выстрел реквизитом, V — театральная арматура. I — кошелёк и вещи, M — карта, Tab — телефон, Esc — назад. Клик по сцене захватывает мышь.",
		[
			["Графика  ·  %s" % ("Тихо, 30 кадров/с" if quiet else "Плавно, 60 кадров/с"), _toggle_quiet.bind(from_title)],
			["Звук  ·  %s" % ("выключен" if muted else "включён"), _toggle_mute.bind(from_title)],
			["Музыка и голоса", _audio_credits.bind(from_title)],
			["Назад", _show_title if from_title else _pause],
		])


func _audio_credits(from_title: bool) -> void:
	_open("audio_credits", "РАДИО КУНИС", "Музыка и голоса",
		"«Мимо рынка», «Крайний паром» и позывные написаны для игры. Русский голос — Denis, Piper.\n\nBackbay Lounge · Kevin MacLeod (incompetech.com). 42-секундный радиомонтаж, плавное начало и окончание, нормализация и моно. Лицензия CC BY 3.0 — creativecommons.org/licenses/by/3.0/",
		[["К управлению", _help.bind(from_title)]])


func _toggle_quiet(from_title: bool) -> void:
	quiet = not quiet
	_save_preferences()
	_set_fps()
	_help(from_title)


func _toggle_mute(from_title: bool) -> void:
	muted = not muted
	_save_preferences()
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), muted)
	_help(from_title)


func _load_preferences() -> void:
	var raw := ""
	if OS.has_feature("web"):
		var storage := JavaScriptBridge.get_interface("chertStorage")
		if storage != null:
			raw = str(storage.read("preferences"))
	elif FileAccess.file_exists("user://preferences.json"):
		raw = FileAccess.get_file_as_string("user://preferences.json")
	if raw.is_empty():
		return
	var prefs: Variant = JSON.parse_string(raw)
	if prefs is Dictionary:
		if prefs.get("quiet") is bool:
			quiet = prefs.quiet
		if prefs.get("muted") is bool:
			muted = prefs.muted


func _save_preferences() -> void:
	var raw := JSON.stringify({"quiet": quiet, "muted": muted})
	if OS.has_feature("web"):
		var storage := JavaScriptBridge.get_interface("chertStorage")
		if storage != null:
			storage.write("preferences", raw)
	else:
		var file := FileAccess.open("user://preferences.json", FileAccess.WRITE)
		if file != null:
			file.store_string(raw)


func _set_fps() -> void:
	Engine.max_fps = 30 if quiet else 60
	var height := float(DisplayServer.window_get_size().y)
	get_viewport().scaling_3d_scale = clampf(720.0 / maxf(1.0, height), 0.38, 1.0) if quiet else 1.0


func _refresh_readout(delta: float) -> void:
	refresh_tick += delta
	if refresh_tick < 0.14:
		return
	refresh_tick = 0.0
	if mode == "title":
		return
	var mins := int(minutes)
	var weekdays := ["ПТ", "СБ", "ВС", "ПН", "ВТ", "СР", "ЧТ"]
	var stamp := "%s  %02d:%02d" % [weekdays[posmod(int(dinner.state.day) - 1, 7)], int(minutes / 60.0), mins % 60]
	var prompt: String = {
		"lida": "E   ·   Поговорить с Лидой", "sanya": "E   ·   Поговорить с Саньком",
		"timur": "E   ·   Поговорить с Тимуром", "bus_sanya": "E   ·   Окликнуть Санька",
		"table": "E   ·   Стол" if player.seated else "E   ·   Сесть с кентами",
		"car": "F / E   ·   Сесть в машину", "exit_car": "F / E   ·   Выйти из машины", "home": "E   ·   Пойти домой",
	}.get(context, "")
	var local_prompt := friday.prompt(context) if prompt.is_empty() else prompt
	var here := friday.building_title().to_upper() if not friday.room.is_empty() else ("ДО ПОЛУЧКИ" if visit_was_inside else "СОЛНЕЧНЫЙ БРОД")
	if friday.region != null and friday.room.is_empty():
		var settlement: String = friday.region.regions.settlement_at(player.position)
		here = str(friday.population.records.get(settlement, {}).get("name", "ОКРЕСТНОСТИ")).to_upper()
	var controls := ""
	if mode == "play":
		if driving:
			controls = "W/S · Газ и тормоз    A/D · Руль\nF · Выйти    R · Радио    M · Карта"
		elif player.seated:
			controls = "E · Действия за столом    Esc · Назад"
		elif friday.conflict != null and friday.conflict._can_start():
			var rounds := int(friday.conflict.state.get("charges", 0))
			var who: String = friday.conflict.action_hint()
			controls = "ЛКМ / Q · Удар    C · %s\nG · Выстрел   %d заряд%s    I · Вещи" % [
				"Защита" if friday.conflict.active() else "Присесть", rounds, "а" if rounds in [2, 3, 4] else ("" if rounds == 1 else "ов")]
			if not who.is_empty():
				controls += "\n" + who
		else:
			controls = "WASD · Идти    E · Действие    Esc · Меню"
	hud.controls.text = controls
	hud.controls.get_parent().visible = not controls.is_empty()
	if mode == "play":
		var terrain = friday.region.regions if friday.region != null else friday.landscape
		var outside := friday.room.is_empty() and not visit_was_inside
		var venues = friday.region.venues if friday.region != null else null
		var look := -camera.global_basis.z
		hud.radar.locate(terrain if outside else null, venues, player.position, look, radar_target, driving, world.street_footprints)
	hud.update_status(here, _objective(), stamp, local_prompt if mode == "play" else "")
	if friday.active:
		var routine = friday.hygiene
		hud.update_needs(int(dinner.state.cash), int(dinner.state.card), friday.week.satiety(),
			roundi(100.0 * float(routine.body.water) / routine.FULL_WATER), ceili(routine.body.hp), roundi(routine.scent()), routine.bearing())
	else:
		hud.update_needs(int(dinner.state.cash), int(dinner.state.card), -1.0)
	sound.portable = bool(dinner.state.get("pocket_radio", false))
	sound.location(visit_was_inside or not friday.room.is_empty(), driving, player.velocity, raining)
	_publish_qa()


func _objective() -> String:
	if friday.active:
		if friday.campaign.progress.intro == "active":
			var objectives := friday.campaign.intro_requirements()
			if not objectives.job:
				return "Сходи к начальнику скорой"
			if not objectives.obligation:
				return "Возьми деньги или услугу в долг"
			if not objectives.distrust:
				return "Лиши кого-то доверия к себе"
			return "Пятница удалась. Дождись утра."
		if friday.campaign.progress.intro == "passed":
			return friday.region.objective() if friday.region != null else "Найди работу и людей у ТЦ"
	if int(dinner.state.day) > 1:
		if comments.has_all(["lida", "sanya"]):
			return "Вчерашний счёт выяснен"
		return "Спроси Лиду и Санька о вчерашнем"
	match str(dinner.state.meal):
		"none":
			return "Сядь с кентами" if visit_was_inside else "Дойди до «До получки»"
		"seated":
			return "Сделай заказ"
		"ordered":
			return "Дождись Лиду"
		"served", "eaten":
			return "Реши, что делать со счётом"
	return "Возвращайся домой" if not visit_was_inside else "Выйди из заведения"


var radar_target := Vector3.INF


func _update_marker() -> void:
	radar_target = Vector3.INF
	if mode != "play" or player.seated:
		hud.update_marker(Vector2.ZERO, "", false)
		return
	var target := DOOR
	var name := "До получки"
	var prologue := friday.marker() if friday.active else {}
	if not prologue.is_empty() and not visit_was_inside:
		target = prologue.at
		name = prologue.name
	elif not friday.room.is_empty():
		hud.update_marker(Vector2.ZERO, "", false)
		return
	elif visit_was_inside:
		if int(dinner.state.day) > 1 and not comments.has("lida"):
			target = LIDA
			name = "Лида"
		elif int(dinner.state.day) > 1 and not comments.has("sanya"):
			target = SANYA_SEAT
			name = "Санёк"
		elif dinner.state.meal == "none":
			target = SEAT
			name = "Стол у окна"
		else:
			hud.update_marker(Vector2.ZERO, "", false)
			return
	elif sanya_at_stop and _flat_distance(player.position, BUS_STOP) < 21 and not dinner.state.get("follows_bus", false):
		target = BUS_STOP
		name = "Санёк"
	elif int(dinner.state.day) == 1 and str(dinner.state.meal) in ["paid", "sanya_paid", "left_unpaid"]:
		target = HOME if driving or car.position.z > 170.0 else car.position
		name = "Дом" if target == HOME else "Машина"
	var distance := _flat_distance(player.position, target)
	radar_target = target
	var pin := target + Vector3(0, 2.55, 0)
	var bounds := get_viewport().get_visible_rect().size
	var point := camera.unproject_position(pin)
	point.x = clampf(point.x, 86, bounds.x - 86)
	point.y = clampf(point.y, 122, bounds.y - 105)
	hud.update_marker(point, "%s  ·  %d м" % [name, int(distance)], distance > 3.0 and not camera.is_position_behind(pin))


func _add_inputs() -> void:
	var keyboard := {
		"move_forward": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"provoke": [KEY_Q], "stage_pop": [KEY_G], "stage_bar": [KEY_V],
		"run": [KEY_SHIFT], "crouch": [KEY_C], "jump": [KEY_SPACE], "act": [KEY_E],
		"pause": [KEY_ESCAPE], "phone": [KEY_TAB], "world_map": [KEY_M], "transport": [KEY_F], "radio": [KEY_R], "pockets": [KEY_I],
	}
	for action: String in keyboard:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in keyboard[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			if not InputMap.action_has_event(action, ev):
				InputMap.action_add_event(action, ev)


func _publish_qa() -> void:
	if not qa:
		return
	var walkers := {}
	if is_instance_valid(friday.street_people):
		for id: String in friday.street_people.actors:
			var actor: Node3D = friday.street_people.actors[id].actor
			var p := actor.global_position
			walkers[id] = [snappedf(p.x,.02), snappedf(p.y,.02), snappedf(p.z,.02), camera.is_position_in_frustum(p + Vector3.UP)]
	var terrain = friday.region.regions if friday.region != null else friday.landscape
	var snapshot := JSON.stringify({
		"radar": hud.radar.visible if hud.radar != null else false,
		"nav_pin": [radar_target.x, radar_target.z] if radar_target.is_finite() else [],
		"mall": {"town":friday.region.malls.town, "book":friday.region.malls.accounts.book} if friday.region != null and friday.region.malls != null else {},
		"mayor_street": {"available":friday.region.mayor_street.available(),"covered":friday.region.mayor_street.guarding(),"record":friday.region.mayor_street.record} if friday.region != null else {},
		"street_people": walkers, "ground_cells": terrain._cells.size() if is_instance_valid(terrain) else 0,
		"detail_cells": terrain._detail_at.size() if is_instance_valid(terrain) else 0,
		"pursuit": friday.region.pursuit.tracks if friday.region != null and friday.region.pursuit != null else {},
		"karaoke": friday.region.leisure.call("rhythm_status") if friday.region != null and friday.region.leisure.has_method("rhythm_status") else {},
		"night_show": friday.region.venues.call("show_status") if friday.region != null and friday.region.venues.has_method("show_status") else {},
		"mode": mode, "panel": panel, "context": context, "line": inspection,
		"choices": qa_choices if mode == "modal" else [],
		"hero": [player.position.x, player.position.y, player.position.z],
		"car": [car.position.x, car.position.z], "driving": driving,"traffic":traffic.report(),"vehicle_damage":car.wear,"motor_speed":car.speed,"motor_id":motor_pool.active_id(self),"motor_brakes":car.improved_brakes,
		"day": dinner.state.day, "meal": dinner.state.meal, "cash": dinner.state.cash,
		"satiety": friday.week.satiety() if friday.active else -1.0,
		"hp": friday.hygiene.body.hp if friday.active else -1.0,
		"water": friday.hygiene.body.water if friday.active else -1.0,
		"card": dinner.state.card, "debt": dinner.state.debt, "payer": dinner.state.payer,
		"inside": visit_was_inside, "heading": player.heading, "seated": player.seated,
		"at_stop": sanya_at_stop, "sanya": [people.sanya.position.x, people.sanya.position.z],
		"crouched": player.crouched,
		"jacket": dinner.state.get("jacket", ""), "followed": dinner.state.get("follows_bus", false),
		"comments": comments, "save_error": slot.error, "revision": slot.revision, "audio": sound.last_clip,
		"visits": dinner.state.visits, "fps": Engine.get_frames_per_second(),
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"triangles": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"render_scale": get_viewport().scaling_3d_scale,
		"refusal": dinner.state.get("credit_result", {}), "site": Reputation.new(dinner.state).site_status("brod", "do_poluchki"),
		"room": friday.room, "campaign": friday.active, "absolute": friday.absolute_minute,
		"freight": friday.region.freight.telemetry() if friday.region != null else {},
		"weather": weather, "visible_drops": dressing.precipitation.multimesh.visible_instance_count,
		"region": friday.region != null,
		"riding": friday.region != null and friday.region.in_transit(),
		"transport_phase": friday.region.transport.displayed_phase if friday.region != null and friday.region.transport != null else "",
		"crew_passenger": friday.region.crew.job.state.get("passenger_car", "") if friday.region != null else "",
		"crew_stage": friday.region.crew.job.stage if friday.region != null else "",
		"crew_task": friday.region.state.task if friday.region != null else {},
		"crew_partner": friday.region.crew.job.state.get("partner_at", []) if friday.region != null else [],
		"bearing": friday.hygiene.bearing() if friday.active else "", "intoxication": player.intoxication,
		"hands": player.visual.get("_prop_kind"), "transfer_notice": hud.transfer_label.text, "controls": hud.controls.text, "gesture": player.visual.get("_gesture_kind"),
		"incident": friday.conflict.state.active if friday.conflict != null else {},
		"taxi_phase": friday.region.taxi.calls.current().get("phase", "") if friday.region != null else "",
		"taxi_arrived": friday.region != null and friday.region.taxi.arrived(),
		"phone_rings": sound.phone_rings,
		"incoming": friday.phone.active().get("creditor", "") if friday.active else "",
		"registry": friday.phone.registry() if friday.active else [],
		"intro": friday.campaign.progress.intro if friday.active else "",
		"steps": friday.campaign.intro_requirements() if friday.active else {},
		"home_door": [-8.15, 207.45], "chief_door": [-9.0, 143.70],
	})
	JavaScriptBridge.eval("window.chertQA = " + snapshot)
