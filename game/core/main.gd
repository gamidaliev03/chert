extends Node3D

const Blocks:=preload("res://sim/blocks.gd")
const Banks:=preload("res://world/riverback.gd")
var keys:=preload("res://core/friend_drive.gd").new(self)
const Infamy:=preload("res://sim/infamy.gd")
var infamy:Infamy
var hurry:=false
var episodes:=preload("res://core/episodes.gd").new(self)
var council:=preload("res://core/council_route.gd").new(self)
var dares:=preload("res://core/yard_dares.gd").new(self)
var porch:=preload("res://core/porch_play.gd").new(self)
var road:=preload("res://core/road_guard.gd").new(self)
var patrol:=preload("res://core/collection_patrol.gd").new(self)
var cabin:=preload("res://core/cabin_link.gd").new(self)
var nights:=preload("res://core/night_round.gd").new(self)
var trips:=preload("res://core/city_link.gd").new(self)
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

const StreetFX := preload("res://core/street_fx.gd")
var fx: StreetFX
const Lens:=preload("res://core/kinetic_lens.gd")
var lens:Lens
var downhill:=preload("res://core/cart_play.gd").new()
var street_games := preload("res://core/street_games.gd").new()
var scooter := preload("res://core/street_cart.gd").new()
var intro:=preload("res://core/kitchen_cut.gd").new()
var album := preload("res://ui/album.gd").new()
var wheel := preload("res://core/wheel_ride.gd").new(self)
var portable := preload("res://core/portable.gd").new(self)
var dialogue := preload("res://core/conversation_camera.gd").new()
var dinner := Dinner.new()
var turn_help := 0.0
var input_buffer := 0.0
var focus_guide := Vector3.INF
var footpath := preload("res://core/footpath.gd").new()
var camera_distance := 1.0
var resume_notice := ""
var active_episode := false
var journey_last := ""
var journey_region := 0
var menu_open := true
var safe_feet := Vector3.INF
var keep_looking := false
var _return_focus := false
var navigator: Node3D
var slot := Slot.new()
var hud := Hud.new()
const Book:=preload("res://ui/blackbook.gd")
var blackbook:Book
var tactile: Control
var sound := AUDIO.new()
var dressing := Dressing.new()
var traffic := preload("res://core/civil_traffic.gd").new()
var friday := Friday.new(self)
var raining := false
var snow_season := false
var weather := WorldWeather.at(0.0)
var air_mass := WorldWeather.air(0.0,weather)
var last_coat_sample:=-INF
var coat_wetness:=.0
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
var screen_quality:=1
var _saved_video:=false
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
var warming_city:=false
var qa_choices: Array = []
var _camera_volume := SphereShape3D.new()
var _camera_sweep := PhysicsShapeQueryParameters3D.new()
var _shoulder_view := preload("res://core/shoulder_view.gd").new()


func _ready() -> void:
	fx = StreetFX.new()
	add_child(fx)
	lens=Lens.new()
	add_child(lens)
	lens.setup(self)
	_load_preferences()
	if not _saved_video:
		quiet=DisplayServer.is_touchscreen_available()
		screen_quality=0 if quiet else 1
	hud.ui_cue.connect(sound.cue)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), muted)
	_add_inputs()
	_add_pad()
	get_window().focus_exited.connect(_focus_lost)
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
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"),not sound.score_on)
	sound.radio_state = func() -> Dictionary: return dinner.state
	sound.station_message.connect(hud.message)
	add_child(friday)
	add_child(traffic)
	add_child(street_games)
	add_child(downhill)
	tactile=preload("res://ui/tactile.gd").new()
	hud.root.add_child(tactile)
	tactile.z_index=80
	tactile.setup(self)
	hud.live.setup(self)
	blackbook=Book.new()
	hud.root.add_child(blackbook)
	blackbook.setup(self)
	add_child(album)
	if OS.has_feature("web"):
		qa = bool(JavaScriptBridge.eval("new URLSearchParams(location.search).has('qa')"))
		JavaScriptBridge.eval("window.chertReady?.()")
	_show_title()
	if OS.has_feature("web") and bool(JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('hill') === '1'")):
		downhill.solo_mode=true
		downhill.launch.call_deferred(0)
	elif OS.has_feature("web") and bool(JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('yard') === '1'")):
		hurry=true
		_launch.call_deferred(not saved.is_empty(),true)


func _bank_contact() -> void:
	if not friday.active or not friday.room.is_empty() or visit_was_inside or player.seated:
		return
	var at:Vector3=car.position if driving else player.position
	if at.z> -13. or at.z< -431. or absf(at.x)>381.:
		return
	if friday.region!=null and (friday.region.in_transit() or friday.region.rotor.riding() or friday.region.freight.riding() or friday.region.lost.inspecting_yard):
		return
	var y:=Banks.sample(at.x,at.z)
	if not is_finite(y) or at.y>=y-(.23 if driving else .052):
		return
	# Repair pre-patch checkpoints on the buried regional sheet. Lift on
	# the same XZ, never pull a jumper, a bridge or a cabin down to earth.
	if at.y<y-1.:
		reset_camera=true
	if driving:
		car.position.y=y+.15
		car.reset_motion()
		player.position=car.position
	else:
		player.position.y=y+.049
		player.velocity.y=maxf(player.velocity.y,.0)
		player.step_rise=.0
		player.visual.position.y=.0
	safe_feet=player.position


func _physics_process(delta: float) -> void:
	if mode != "play":
		return
	_bank_contact()
	var previous_ground:=player.position
	if scooter.active and not scooter.available(self):
		scooter.drop(self)
	if street_games.active():
		street_games.step(delta)
		if mode!="play" or street_games.current=="wait":
			return
	_read_view(delta)
	if nights.walk.active() and (driving or (friday.region!=null and (friday.region.in_transit() or friday.region.rotor.riding()))):
		nights.walk._finish("Сошёл с пешеходного маршрута")
	if friday.region != null and friday.region.rotor.riding():
		friday.region.rotor.step(delta)
		_refresh_context()
		return
	if friday.region != null and (friday.region.in_transit() or friday.region.lost.inspecting_yard):
		player.stop()
		_refresh_context()
		return
	if driving:
		road.prepare()
		car.set_wetness(float(weather.ground))
		car.drive(delta)
		sound.transport_speed(car.speed, car.braking)
		_track_impact()
		player.position = car.position
		player.stop()
	elif player.seated:
		player.visual.call("pose", 0.0, true, delta)
	else:
		player.intoxication = float(friday.hygiene.body.intoxication) / 100.0 if friday.active else 0.0
		player.injured = friday.active and friday.hygiene.body.hp < 30
		player.ground_wetness = float(weather.ground) if friday.room.is_empty() and not visit_was_inside else 0.0
		if porch.busy():
			player.stop()
			player.visual.call("pose",0.,false,delta)
		elif scooter.active:
			scooter.step(self,delta)
		else:
			player.stride_scale=infamy.speed_up() if friday.active and not street_games.active() else 1.
			player.walk(delta)
		if player.is_on_floor() and player.position.y > -.36 and friday.room.is_empty():
			safe_feet = player.position
		if player.position.y < -12:
			scooter.drop(self)
			player.position = safe_feet if safe_feet.is_finite() else HOME
			if not friday.room.is_empty():
				player.position = friday.rooms.spawn(friday.room)
			player.stop()
			reset_camera = true
			hud.message("Снова на твёрдой земле.")
	_bank_contact()
	if friday.active:
		keys.update(delta)
		road.step(delta)
		if mode=="play":
			porch.step(delta)
		if mode=="play" and nights.walk.active():
			nights.walk.step(delta)
		if not road.live() and mode=="play":
			patrol.step(delta)
		if mode!="play":
			return
	trips.border(delta,previous_ground)
	if mode!="play":
		return
	_advance_cast(delta)
	if not driving and not player.seated:
		_door_crossing()
	_refresh_context()
	if input_buffer > 0.0:
		input_buffer -= delta
		if not context.is_empty():
			input_buffer = 0
			_act()


func _process(delta: float) -> void:
	if mode=="blackbook":
		return
	if episodes.active():
		episodes.step(delta)
		return
	if mode=="seat_change":
		keys.transition(delta)
		return
	if mode=="cart":
		downhill.advance(delta)
		return
	if mode=="opening":
		intro.step(delta)
		return
	if mode=="building":
		return
	if mode=="ferris":
		wheel.step(delta)
		return
	if portable.waiting:
		portable.update(delta)
	if mode=="modal":
		dialogue.animate(self,delta)
	if mode == "modal" and panel == "prison_sentence" and friday.conflict != null:
		friday.conflict.tick_sentence(delta)
	if mode == "play":
		_money_handoff(delta)
		_advance_time(delta)
		if mode != "play":
			return
		_advance_scene(delta)
		if mode != "play":
			return
		_follow_camera(delta)
		fx.drive_camera(self, delta)
		hud.momentum.tick(self,delta)
		hud.live.tick(delta)
		_update_marker()
		save_tick += delta
		if save_tick >= 12.0:
			_save()
	_refresh_readout(delta)


func _unhandled_input(event: InputEvent) -> void:
	if episodes.active():
		episodes.input(event)
		get_viewport().set_input_as_handled()
		return
	if mode=="seat_change":
		if event.is_action_pressed("pause"):
			keys.progress=keys.DURATION
			keys.transition(.0)
			_pause()
		get_viewport().set_input_as_handled()
		return
	if road.input(event):
		get_viewport().set_input_as_handled()
		return
	if mode=="play" and friday.active and not road.live() and (event.is_action_pressed("book") or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and event.device!=-1 and Rect2(12,11,260,70).has_point(event.position) and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED)):
		blackbook.enter()
		get_viewport().set_input_as_handled()
		return
	if porch.input(event):
		get_viewport().set_input_as_handled()
		return
	if keys.input(event):
		get_viewport().set_input_as_handled()
		return
	if mode=="cart":
		downhill.handle(event)
		get_viewport().set_input_as_handled()
		return
	if (mode=="title" or (mode=="play" and friday.active)) and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_L:
		downhill.directory(mode=="title")
		get_viewport().set_input_as_handled()
		return
	if mode=="opening":
		if intro.input(event):
			get_viewport().set_input_as_handled()
		return
	if mode in ["ferris","photo","album","proof","edition","spread","building"]:
		return
	if trips.input(event):
		get_viewport().set_input_as_handled()
		return
	if friday.active and event.is_action_pressed("city_link") and (mode=="play" or (mode=="modal" and panel=="city_link")):
		if mode=="play":
			trips.menu()
		else:
			_close()
		get_viewport().set_input_as_handled()
		return
	if mode=="play" and friday.active and (event.is_action_pressed("photo") or event.is_action_pressed("album")):
		if event.is_action_pressed("photo"):
			album.camera_mode()
		else:
			album.gallery()
		get_viewport().set_input_as_handled()
		return
	if mode == "serial_cut":
		if event.is_action_pressed("pause") or event.is_action_pressed("act"):
			friday.region.get("serial").skip_cut()
		get_viewport().set_input_as_handled()
		return
	if mode in ["transit","serial_toss","correspondent","passage"]:
		return
	if friday.active and mode=="play" and not driving and not friday.conflict.active():
		if (event.is_action_pressed("stage_bar") or (event is InputEventJoypadButton and event.is_action_pressed("radio"))) and (scooter.basket or (not street_games.active() and scooter.available(self))):
			scooter.unfold(self)
			get_viewport().set_input_as_handled()
			return
		if scooter.basket and (event.is_action_pressed("stage_pop") or (event is InputEventJoypadButton and event.is_action_pressed("provoke"))):
			scooter.throw_item(self)
			get_viewport().set_input_as_handled()
			return
	if friday.active and mode=="play" and not driving and event.is_action_pressed("scooter"):
		scooter.toggle(self)
		get_viewport().set_input_as_handled()
		return
	if scooter.active and mode=="play" and event.is_action_pressed("crouch"):
		scooter.trick()
		get_viewport().set_input_as_handled()
		return
	if friday.active and event.is_action_pressed("races") and (mode=="play" or (mode=="modal" and panel.begins_with("race_"))):
		if mode=="modal":
			_close()
		else:
			street_games.directory()
		get_viewport().set_input_as_handled()
		return
	if street_games.gates() and mode=="play" and (event.is_action_pressed("act") or event.is_action_pressed("provoke") or event.is_action_pressed("transport")):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("journal") and (mode == "play" or (mode == "modal" and (panel.begins_with("serial_") or panel=="campaign_journal"))):
		if mode=="modal":
			_close()
		elif friday.region != null and friday.region.get("serial") != null:
			friday.region.get("serial").journal()
		elif friday.active:
			friday.story_journal()
		else:
			_phone()
		get_viewport().set_input_as_handled()
		return
	if mode=="modal" and panel=="phone" and event.is_action_pressed("phone"):
		_close()
		get_viewport().set_input_as_handled()
		return
	if mode=="play" and event.is_action_pressed("look_goal"):
		turn_help = .62
		get_viewport().set_input_as_handled()
		return
	if mode=="play" and event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
		camera_distance = clampf(camera_distance + (.09 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -.09), .67,1.55)
		return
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
	if not event.is_echo() and event.is_action_pressed("world_map") and ((mode == "play") or (mode == "modal" and panel in ["atlas","brod_map"])):
		if mode == "modal":
			_close()
		elif friday.active and _in_brod():
			friday.city_map()
		elif friday.region != null:
			friday.region.map()
		elif is_instance_valid(friday.landscape):
			friday._early_map()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause") or (mode=="modal" and event is InputEventJoypadButton and event.is_action_pressed("ui_cancel")):
		if mode == "title":
			return
		if mode == "modal":
			if menu_open or panel in ["help_title","replace","episode_slot","intro_result"] and not friday.active:
				_show_title()
			elif panel=="intro_result":
				if friday.campaign.progress.intro=="passed":
					friday._continue_week()
				else:
					_show_title()
			elif panel=="cake_delivery":
				nights.walk.accept()
			elif panel=="city_gate":
				trips.back_inside()
			elif panel == "reputation_final":
				friday._stay_after_ending()
			elif panel not in ["jacket", "death_final", "prison_sentence", "hero_crisis"]:
				_close()
		else:
			_pause()
		get_viewport().set_input_as_handled()
	elif mode == "play" and event.is_action_pressed("crouch") and not (driving or player.seated):
		if friday.conflict != null and friday.conflict.active():
			friday.conflict.defend()
		else:
			player.duck()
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
		if context.is_empty():
			input_buffer = .18
			return
		if context != "exit_transit" or not friday.region.lost.bus_action():
			_act()
	elif mode == "play" and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if not context.is_empty():
				_act()
			else:
				input_buffer = .18
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
	elif mode == "play" and event is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
		turn_help = 0
		player.aim(event.relative)


func _show_title() -> void:
	keys.reset()
	scooter.drop(self)
	street_games.clear()
	dialogue.stop(self)
	menu_open = true
	hud.menu_only = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	active_episode = false
	slot.select_episode(false)
	panel = ""
	context = ""
	qa_choices.clear()
	sound.ambience(false)
	if fx:
		fx.reset()
	dressing.weather(Vector3.ZERO, 0.0)
	mode = "title"
	world.call("set_hour", 18.65)
	world.call("set_atmosphere",.0,Vector2.ZERO,.0)
	world.call("set_weather", 0, 0.0, 0.0)
	weather_landscape_id = -1
	dressing.set_hour(18.65)
	camera.position = Vector3(9.1, 2.36, 18.8)
	camera.look_at(Vector3(-0.7, 1.85, 3.6))
	saved = slot.load_latest()
	_migrate_episode()
	var menu := {
		"resume": _launch.bind(true,true), "new_game": _request_new.bind(true), "episode": _episode_menu, "help": func(): _help(true),
	}
	if OS.has_feature("web"):
		menu.portable=portable.screen
	menu.cart=downhill.directory.bind(true)
	hud.title(not saved.is_empty(),menu,slot.error,quiet)
	_publish_qa()


func _migrate_episode() -> void:
	# In early builds the standalone dinner could occupy the main slot.
	# Copy it once, preserving both the source and any newer dinner.
	if saved.is_empty() or bool(saved.get("friday",{}).get("campaign_mode",false)):
		return
	var legacy:=Slot.new()
	legacy.select_episode(true)
	if legacy.load_latest().is_empty():
		if not legacy.error.is_empty():
			return
		var data:=saved.duplicate(true)
		data.dinner.get_or_add("run_id","legacy-"+str(data.dinner.get("population_seed",2451)))
		data.get_or_add("friday",{}).campaign_mode=false
		legacy.allow_replacement()
		if not legacy.write(data):
			return
	saved={}


func _launch(continue_save:bool,campaign_mode:bool) -> void:
	if mode=="building" or (continue_save and saved.is_empty()):
		return
	if OS.has_feature("web"):
		mode="building"
		warming_city=true
		hud.clear_overlay()
		hud.hide()
		var curtain:=JavaScriptBridge.get_interface("window")
		curtain.chertBuilding("Вспоминаем, где остановились…" if continue_save else ("Встречаем пятницу…" if campaign_mode else "Накрываем стол…"))
		await get_tree().process_frame
		await get_tree().process_frame
		hud.show()
	if continue_save:
		_resume()
	else:
		_begin(campaign_mode)
		if campaign_mode:
			if hurry:
				await friday._change_room("home",false)
				player.position=motor_pool.YARD
				player.heading=motor_pool.YARD_YAW
				player.visual.rotation.y=player.heading
				player.pitch=-.24
				if OS.has_feature("web") and bool(JavaScriptBridge.eval("new URLSearchParams(location.search).get('rain')==='1'")):
					porch.rain_start()
				elif OS.has_feature("web") and bool(JavaScriptBridge.eval("new URLSearchParams(location.search).get('eve')==='1'")):
					nights.poster.saturday()
				reset_camera=true
				safe_feet=player.position
				_close()
				_follow_camera(.016)
				hud.notice.get_parent().hide()
				_save()
			else:
				intro.start(self)
	hurry=false
	if OS.has_feature("web"):
		if mode=="play" and friday.active and friday.room.is_empty() and not visit_was_inside:
			# Pay for the first ring of terrain while the curtain is still up.
			# No hidden input, NPC travel, simulation time or autosaves.
			mode="building"
			JavaScriptBridge.get_interface("window").chertBuilding("Зажигаем окна на Садовой…")
			var district=friday.region.regions if friday.region!=null else friday.landscape
			var until:=Time.get_ticks_msec()+1700
			for i in 32:
				if not is_instance_valid(district) or not district.warming() or Time.get_ticks_msec()>=until:
					break
				await RenderingServer.frame_post_draw
			if mode=="building":
				mode="play"
		await RenderingServer.frame_post_draw
		JavaScriptBridge.get_interface("window").chertBuilding("")
		warming_city=false
		_publish_qa()
	if not resume_notice.is_empty():
		hud.message(resume_notice)
		resume_notice=""


func _episode_menu() -> void:
	active_episode = true
	slot.select_episode(true)
	saved = slot.load_latest()
	if saved.is_empty():
		_launch(false,false)
		return
	_open("episode_slot", "ОТДЕЛЬНАЯ ИСТОРИЯ", "Ужин с кентами", "У этого вечера своё сохранение. Сюжетная партия останется на месте.", [
		["Продолжить ужин", _launch.bind(true,false)], ["Начать ужин заново", _request_new.bind(false)], ["Назад", _show_title]])


func _request_new(campaign_mode: bool) -> void:
	if saved.is_empty():
		_launch(false,campaign_mode)
		return
	_open("replace", "СОХРАНЕНИЕ", "Начать заново?", "Новая партия заменит текущее сохранение этой истории.", [
		["Новая игра", _launch.bind(false,campaign_mode)], ["К главному меню", _show_title],
	])


func _reset_feel() -> void:
	council.stop()
	episodes.stop()
	lens.clear()
	patrol.reset()
	road.reset()
	porch.reset()
	keys.reset()
	cabin.reset()
	nights.reset()
	trips.reset()
	scooter.drop(self)
	scooter=preload("res://core/street_cart.gd").new()
	street_games.clear()
	street_games.result={}
	album.reset()
	menu_open = false
	hud.menu_only = false
	hud.notice.get_parent().hide()
	hud.update_call("")
	safe_feet = Vector3.INF
	journey_last = ""
	journey_region = 0
	refresh_tick = 0
	save_tick = 0
	input_buffer = 0
	turn_help = 0
	camera.h_offset = 0
	camera.v_offset = 0
	camera.fov = 63.0
	next_light_update = -1
	last_weather_sample = -1
	last_coat_sample=-INF
	coat_wetness=.0
	player.visual.set_wetness(.0)
	radar_target = Vector3.INF
	footpath.reset()
	if fx:
		fx.reset()


func _begin(campaign_mode := false) -> void:
	_reset_feel()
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
	_reset_feel()
	last_transfer = -1
	money_gesture_left = 0.0
	if saved.is_empty():
		return
	dinner = Dinner.new()
	dinner.state.merge(saved.dinner, true)
	coat_wetness=clampf(float(dinner.state.get("wet_coat",.0)),.0,1.)
	player.visual.set_wetness(coat_wetness)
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
	if driving and not car.friend_id.is_empty():
		# Start in neutral after loading. Resuming never throws the player
		# into oncoming traffic before they have touched the controls.
		car.reset_motion()
		player.position=car.position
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
	_bank_contact()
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
		elif friday.campaign.progress.intro == "failed":
			friday.intro_failure()
		elif friday.campaign.progress.ending == "reputation":
			friday.show_reputation_result()
		elif friday.region != null:
			episodes.scenes.unpaid.resume()
		if mode=="play":
			nights.walk.resume_receipt()


func _vector(data: Array) -> Vector3:
	if data.size() != 3:
		return HOME
	return Vector3(float(data[0]), float(data[1]), float(data[2]))


func _save() -> void:
	if episodes.key == "unpaid":
		# A neighbourhood autosave must not overwrite the checkout with a
		# half-open door or a player midair. The outcome saves immediately.
		return
	save_tick = 0.0
	saved = {
		"dinner": dinner.state, "hero": [player.position.x, player.position.y, player.position.z],
		"car": [car.position.x, car.position.y, car.position.z], "heading": player.heading, "car_heading": car.rotation.y,
		"car_state": car.save_state(), "fleet": motor_pool.snapshot(self), "impact_latched": impact_latched,
		"seated": player.seated, "crouched": player.crouched and player.slide_remaining<=0, "driving": driving, "minutes": minutes, "check": check_in_hand,
		"comic_started": comic_started, "comic_beat": comic_beat, "at_stop": sanya_at_stop,
		"headed_to_stop": not sanya_path.is_empty(), "comments": comments, "friday": friday.snapshot(),
	}
	if not slot.write(saved):
		hud.message(slot.error)
	_publish_qa()


func _actor(id: String, parent: Node, at: Vector3, yaw: float) -> Node3D:
	var actor: Node3D = preload("res://characters/street_skin.gd").new() if id == "hero" else preload("res://characters/actor.gd").new()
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
	else:
		world.sun_track(minutes / 60.0)
	var absolute_minute := friday.absolute_minute if friday.active else (int(dinner.state.day) - 1) * WorldWeather.DAY + minutes
	var sample := floori(absolute_minute * 4.0)
	var landscape: Node3D = friday.landscape if friday.region == null else friday.region.regions
	var landscape_id := landscape.get_instance_id() if is_instance_valid(landscape) else 0
	if sample != last_weather_sample or landscape_id != weather_landscape_id:
		last_weather_sample = sample
		var forecast := WorldWeather.at(absolute_minute)
		air_mass=WorldWeather.air(absolute_minute,forecast)
		var rainfall:=float(forecast.precipitation) if forecast.season!=2 else .0
		world.call("set_atmosphere",air_mass.fog,air_mass.sheet,rainfall)
		if is_instance_valid(landscape):
			landscape.water_air(Vector3(forecast.cloud,air_mass.fog,rainfall))
		if is_instance_valid(landscape) and (forecast.precipitation!=weather.precipitation or landscape_id!=weather_landscape_id):
			landscape.quarters.rainfall(.0 if forecast.season==2 else forecast.precipitation)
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
	var drops:float=weather.precipitation if outdoors else 0.
	dressing.weather(player.position,drops,snow_season,air_mass.wind)
	if last_coat_sample==-INF:
		last_coat_sample=absolute_minute
	var gap:=absolute_minute-last_coat_sample
	if gap>=.08 or gap<.0:
		# A bed, a cut or a long trip must not soak the hero for the whole
		# skipped interval just because the destination happens to be wet.
		var shelter:=driving or not outdoors or gap>3.
		var strength:=drops*(.27 if snow_season else 1.)
		coat_wetness=WorldWeather.garment(coat_wetness,air_mass,strength,shelter,clampf(gap/Clock.GAME_MINUTES_PER_SECOND,.0,240.))
		dinner.state.wet_coat=coat_wetness
		player.visual.set_wetness(coat_wetness)
		last_coat_sample=absolute_minute


func _follow_camera(delta: float) -> void:
	if friday.region!=null and friday.region.trade!=null and friday.region.trade.barber.frame_camera(camera):
		return
	var outside := friday.room.is_empty() and not visit_was_inside
	camera.far = Distant.CAMERA_FAR if outside else 110.0
	var aim := player.position + Vector3(0, 1.34-player.camera_lower, 0)
	var yaw := player.heading
	var pitch := player.pitch
	var length := 4.05 * camera_distance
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
		length = 5.35*camera_distance + smoothstep(5,16,absf(car.speed))*1.9
		shoulder = .22
		if car.speed < -1.0:
			pitch = -.43
		if road.approach():
			aim=road.glance(aim)
		if friday.active:
			yaw+=keys.orbit+keys.rear*PI
			length*=keys.next_zoom if keys.next_zoom>.1 else 1.
			pitch+=.055 if keys.view==2 else (-.125 if keys.view==1 else .0)
			aim.y+=.155 if keys.view==1 else .0
	elif scooter.active:
		aim.y += .064 if scooter.basket else -.08
		length = (4.10+smoothstep(4.,12.,scooter.speed)*.85)*camera_distance
		if scooter.basket:
			length+=.77+.39*smoothstep(5.,10.,scooter.speed)
		shoulder = .30
		pitch -= .045
		yaw = lerp_angle(scooter.yaw,yaw,.68)
	elif nights.walk.active() and outside:
		aim += Vector3(.47,-.12,-.41).rotated(Vector3.UP,yaw)
		pitch=clampf(pitch-.118,-.8,.08)
		shoulder=1.06
		length=3.34*camera_distance
	elif player.seated:
		aim = SEAT + Vector3(0.58, 0.97, -0.20)
		yaw = -0.18
		pitch = -0.23
		length = 2.66
		shoulder = 0.1
	elif visit_was_inside or not friday.room.is_empty():
		length = 2.85*camera_distance
		aim.y -= .19
		shoulder = .37
	var offset := Vector3(shoulder, -sin(pitch) * length, cos(pitch) * length).rotated(Vector3.UP, yaw)
	var ideal := aim + offset
	var rail_view := is_instance_valid(rail)
	if outside and not driving and not rail_view and not player.seated and (friday.region==null or not friday.region.in_transit()):
		ideal=_raise_over_traffic(aim,ideal)
	var end := _camera_end(aim, ideal, not rail_view)
	var on_foot := not driving and not player.seated and not rail_view and (friday.region == null or not friday.region.in_transit())
	if reset_camera or not on_foot:
		_shoulder_view.reset()
	if on_foot:
		end = _shoulder_view.around(self, aim, ideal, end)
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
		# The blend can cross the very post that made us change shoulders.
		if on_foot and camera.position.distance_squared_to(aim) < .77 and end.distance_squared_to(aim) > 1.0:
			camera.position = end
	if outside and camera.position.z< -13. and camera.position.z> -431. and absf(camera.position.x)<381.:
		var hill:=Banks.sample(camera.position.x,camera.position.z)
		if is_finite(hill) and camera.position.y<hill+.18:
			camera.position.y=hill+.18
	if aim.distance_squared_to(camera.position) > 0.001:
		camera.look_at(aim)


func _raise_over_traffic(aim:Vector3,where:Vector3) -> Vector3:
	var ray:=PhysicsRayQueryParameters3D.create(aim,where,Car.VEHICLE_LAYER)
	var space:=get_world_3d().direct_space_state
	var hit:=space.intersect_ray(ray)
	if hit.is_empty():
		return where
	var separation:=aim.distance_to(where)
	var best:=where
	var high:=.0
	# Lift and gently sidestep the camera without shrinking it inside the driver.
	for dx:float in [.0,.75,-.75,1.47,-1.47]:
		var test:=aim+(where-aim).rotated(Vector3.UP,dx)
		test.y+=minf(separation*.43,1.83)
		ray.to=test
		var other:=space.intersect_ray(ray)
		if other.is_empty():
			return test
		var distance:=aim.distance_to(other.position)
		if distance>high:
			high=distance
			best=other.position.move_toward(aim,.27)
	return best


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
		scooter.drop(self)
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
			_open("jacket", "САНЁК", "«Подержи, я на секунду»", "За окном шипят тормоза автобуса. Санёк хватает куртку со спинки стула и протягивает тебе через стол.", [
				["Взять куртку", _send_sanya.bind(true)],
				["Пропустить его к выходу", _send_sanya.bind(false)],
			])


func _advance_cast(delta: float) -> void:
	var sanya: Node3D = people.sanya
	if not friday.active:
		var carries: bool = int(dinner.state.day) == 1 and (sanya_at_stop or not sanya_path.is_empty()) and dinner.state.get("jacket") == "sanya"
		sanya.call("hold", "jacket" if carries else "")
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
	if porch.action in ["load","return","pawn"] and porch.carried():
		context="porch"
		return
	if not chapter_context.is_empty():
		context = chapter_context
		return
	if not porch.action.is_empty() and not porch.primary().is_empty():
		context="porch"
	elif driving:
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
	if not context.is_empty():
		scooter.drop(self)
	if context=="porch":
		porch.use()
		return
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
		var tab := int(dinner.state.get("tea_debt", 0))
		if tab > 0:
			inspection += "\nЗа чай у меня ещё %d ₽ записано. Тетрадь достать?" % tab
			rows.append(["Вернуть за чай · %d ₽" % tab, _repay_tea])
			rows.append(["Чай по кассе · 90 ₽", _buy_tea])
		else:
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
	if not dinner.apply("tea_tab" if credit else "tea_cash"):
		hud.message("Сначала закрой прежний счёт за чай." if credit else "На чай нужно 90 ₽.")
		return
	sound.effect("plate")
	hud.message("Лида налила чай. " + ("В тетради ещё 90 ₽." if credit else "Оплачено 90 ₽."))
	_close()
	_save()


func _repay_tea() -> void:
	var amount := int(dinner.state.get("tea_debt", 0))
	if not dinner.apply("tea_repay"):
		hud.message("За чай нужно %d ₽. В тетради пока ничего не вычёркиваю." % amount)
		return
	hud.message("Лида вычеркнула чай из тетради. Оплачено %d ₽." % amount)
	sound.effect("terminal")
	_talk("lida")


func _repay(who: String) -> void:
	if dinner.apply("repay"):
		hud.message("Долг закрыт.")
		sound.effect("terminal")
		_talk(who)
	else:
		hud.message("Не хватает денег. Долг пока остаётся за тобой.")


func _return_jacket() -> void:
	if dinner.apply("return_jacket"):
		_gesture(player.visual, "give")
		people.sanya.call("hold", "jacket")
		_gesture(people.sanya, "receive")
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
	var latest := int(entries.back().get("id",entries.size())) if not entries.is_empty() else 0
	if last_transfer < 0 or latest < last_transfer:
		last_transfer = latest
	if latest == last_transfer:
		return
	var previous := last_transfer
	last_transfer = latest
	for i in range(entries.size() - 1, -1, -1):
		var row: Dictionary = entries[i]
		if int(row.get("id",i+1))<=previous:
			break
		if row.from != "hero" and row.to != "hero":
			continue
		var outgoing: bool = row.from == "hero"
		var party: String = row.to if outgoing else row.from
		if not driving and not porch.carried() and not (friday.conflict != null and friday.conflict.active()):
			money_gesture_left = .95
			player.visual.call("hold", "cash" if (not outgoing and not row.get("to_card", false)) or int(row.get("cash_used", 0)) > 0 else "bank_card")
			_gesture(player.visual, "give" if outgoing else "receive")
			for actor: Node3D in get_tree().get_nodes_in_group("conflict_residents"):
				if actor.get_meta("resident_id", "") == party and actor.is_visible_in_tree() and actor.global_position.distance_to(player.global_position) < 3.0:
					_gesture(actor, "receive" if outgoing else "give")
					break
		sound.cue("pay" if outgoing else "earn",-16)
		if fx and not driving and player.visible:
			fx.celebrate(player.position,true)
		hud.show_transfer("%s%d ₽  ·  %s" % ["−" if outgoing else "+", row.amount, Pockets.party(self, party)])
		return


func _update_props() -> void:
	preload("res://art/barber/hero_groom.gd").apply(player.visual,dinner.state.get("grooming",{}))
	preload("res://art/barber/hero_groom.gd").outfit(player.visual,dinner.state.get("horse_malls",{}))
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
		if item.is_empty() and friday.region != null and friday.region.get("serial") != null:
			item = friday.region.get("serial").prop()
		if friday.conflict != null and friday.conflict.active():
			item = {"stage_pop": "stage_popper", "stage_bar": "stage_bar"}.get(friday.conflict.state.active.get("last_action", ""), "")
		if nights.walk.active():
			item="cake"
		var load_prop:=porch.prop()
		if not load_prop.is_empty():
			item=load_prop
		player.visual.call("hold", item)


func _enter_car() -> void:
	var nearby := motor_pool.nearest(self)
	if not motor_pool.enterable(self,nearby):
		hud.message("Двери заперты. У мастера продаётся машина." if nearby == motor_pool.vehicles.private else "Нужны ключи владельца.")
		return
	if keys.entering(nearby):
		return
	scooter.drop(self)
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
	hud.message("Джойстик вверх — газ, вниз — тормоз и задний ход." if hud.touch else "W — газ   ·   S — тормоз, затем назад   ·   F — выйти")
	if friday.region != null:
		friday.region.crew.update(0.0)
	_save()


func _leave_car() -> void:
	if absf(car.speed) > 1.2:
		hud.message("Сначала останови машину.")
		return
	# In the two-day episode, prefer the side of the restaurant or house.
	# The car still probes the sill, ground and headroom on both sides.
	var toward:=DOOR if int(dinner.state.day)>1 else HOME
	var prefer_right:=not friday.active and car.global_basis.x.dot(toward-car.position)>.4
	var safe := car.safe_exit_point(prefer_right)
	if not safe.is_finite():
		hud.message("У дверей нет места. Отъедь от препятствия.")
		return
	if keys.exiting(safe):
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
	if fx:
		fx.impact(car.impact_point, car.collision_speed*.22, true, car.impact_point - car.global_position)
	var hit := smoothstep(2.7, 13.0, car.collision_speed)
	sound.cue("crunch", -14. + 7. * hit)
	_rumble(.28 + .39 * hit, .11 + .15 * hit)
	var result := motor_pool.impact(self,car.collision_speed)
	var witness: String = traffic.witness_impact(car.impact_driver)
	hud.message(result if witness.is_empty() else result + " Водитель тебя узнал: " + witness + ".")
	_save()


func _morning() -> void:
	if not dinner.apply("next_day"):
		return
	minutes = 8.0 * 60.0
	if not friday.active:
		preload("res://core/dinner_morning.gd").wake(self)
		people.sanya.call("hold", "")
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
	sound.hush()
	dialogue.stop(self)
	mode = "play"
	panel = ""
	input_buffer = 0.0
	_refresh_context()
	_update_props()
	hud.clear_overlay()
	sound.ambience(true)
	_refresh_readout(1.0)


func _open(id: String, kicker: String, title_text: String, body: String, rows: Array) -> void:
	mode = "modal"
	input_buffer = 0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	panel = id
	if qa:
		qa_choices = rows.map(func(row: Array) -> String: return str(row[0]))
	if not driving and not scooter.active:
		player.stop()
	sound.wheels(0,false)
	hud.section = id
	hud.speaker = ""
	if id=="neighbor" and is_instance_valid(friday.street_people) and friday.street_people.conversations!=null:
		hud.speaker=str(friday.street_people.conversations.speaker)
	if id.begins_with("serial_") and friday.region != null and friday.region.get("serial") != null:
		hud.speaker = str(friday.region.get("serial").speaker)
	sound.hush()
	dialogue.frame(self,id,hud.speaker,body)
	if id in ["serial_talk","mother","chief","club","ferris_ticket"]:
		var line:=sound.line_for(body)
		if not line.is_empty():
			var mood:="kind" if id=="mother" or line in ["home","table","pickup"] else ("guard" if id=="chief" or line=="reveal" else "curious")
			var length:=sound.dialogue(line,dialogue.actor if dialogue.active else null,mood)
			if dialogue.active:
				dialogue.duration=length
	hud.panel(kicker, title_text, body, rows)
	_publish_qa()


func _pause() -> void:
	_save()
	var rows := [
		["Вернуться", _close],
		["Управление и настройки", func(): _help(false)],
		["В главное меню", _show_title],
	]
	if OS.has_feature("web"):
		rows.append(["Перенос сохранений",portable.screen])
	if friday.active:
		rows.append(["Куда в городе?  ·  H",trips.menu])
		if not street_games.active() and not road.live():
			rows.append(["Дела двора, навыки и счета  ·  U",func(): _close(); blackbook.enter()])
	var body := "Текущий прогресс записан." if slot.error.is_empty() else slot.error
	if street_games.active():
		body+=" Время забега остановлено. После перезагрузки старт придётся взять заново."
	_open("pause","ЧЁРТ","Пауза",body,rows)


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
	if friday.active:
		rows.append(["Забеги и заезды · T",street_games.directory])
		rows.append(["Фотоальбом  ·  %d/6"%album.count_cards(),album.gallery])
	rows.append_array(council.phone_rows())
	rows.append_array(friday.phone_rows())
	if friday.active:
		rows.append(["По городу без ожидания   ·   H",trips.menu])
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
		if friday.region != null and friday.region.get("serial") != null and not str(friday.region.get("serial").brief().ending).is_empty():
			rows.push_front(["Местное дело · показать путь", friday.region.get("serial").select_town.bind(id)])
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
	var controls_text:="WASD или стрелки — идти. Shift — бежать. Пробел — прыгнуть, C — присесть. На бегу C — подкат. Клик по сцене включает обзор мышью. Можно зажать правую кнопку. Колесо меняет расстояние, X поворачивает к цели. Z и B вращают камеру.\n\nR на улице — достать или сложить самокат. Удерживай W для толчков, Shift для разгона, A и D для поворота. S — тормоз. Зажми пробел и нажми C в начале прыжка. Успеешь поймать деку — получишь ускорение. E у цели складывает самокат. На геймпаде — крестовина влево.\n\nE — действовать, F — сесть или выйти. В машине пробел — ручник, R — радио. Q — затеять ссору, C — защититься. В диалогах выбирай цифрой, мышью или стрелками и Enter.\n\nH — вызвать Санька. 1 — центр, 2 — к делу, 0 — по краю. В меню Санька A и D листают районы, B — в салон маршрутки. В ней 1–5 — место, E — помочь, Q — пошалить, F — доехать. J — дела, M — карта, I — вещи, T — заезды, L — горка с тележкой, Tab — телефон. Esc или P — пауза. Геймпад — левый стик для ходьбы, правый для обзора, A — действие, B — прыжок, X — транспорт, Y — телефон, RB — бег.\n\nK — фото, R — ракурс, E — снять. Y — фотоальбом. Фотозадания газеты можно выполнять по пути."
	if hud.touch:
		controls_text="Джойстик слева отвечает за ходьбу. Веди к краю, чтобы бежать. Веди пальцем справа, чтобы осмотреться. «Цель» поворачивает к метке на карте. Жёлтая подсказка работает как кнопка.\n\nНа бегу нажми «Вниз» для подката. «Прыжок» можно удерживать. На самокате оттолкнись, прыгни и нажми «Трюк» в начале полёта. Джойстик вниз тормозит.\n\n«Кадр» останавливает время. В меню «Ещё» есть фотоальбом с заданиями, девять трасс и вещи. Через «Тел.» можно позвать такси, найти долг и узнать новости."
	_open("help_title" if from_title else "help", "ЧЁРТ    /    ЗА МОЙ СЧЁТ", "Как играть",controls_text,
		[
			["Кадры  ·  %s" % ("30 в секунду" if quiet else "60 в секунду"), _toggle_quiet.bind(from_title)],
			["Звук  ·  %s" % ("выключен" if muted else "включён"), _toggle_mute.bind(from_title)],
			["Музыка  ·  %s" % ("вкл" if sound.score_on else "выкл"), _toggle_music.bind(from_title)],
			["Чувствительность обзора  ·  %d%%" % roundi(player.mouse_speed*100),_sensitivity.bind(from_title)],
			["Камера и цвет  ·  "+("Спокойно" if hud.reduced else Lens.PALETTES[lens.stock]), _lens_options.bind(from_title)],
			["Подсказки клавиш  ·  %s" % ("выкл" if hud.hide_tips else "вкл"), _toggle_controls.bind(from_title)],
			["Музыка и голоса", _audio_credits.bind(from_title)],
			["Детализация  ·  "+str(["Экономная","Чёткая","Высокая"][screen_quality]), _video.bind(from_title)],
			["Назад", _show_title if from_title else _pause],
		])


func _audio_credits(from_title: bool) -> void:
	_open("audio_credits", "РАДИО КУНИС", "Музыка и голоса",
		"«За мой счёт», «Мимо рынка», «Крайний паром» и позывные написаны для игры. Эфир — Denis, Piper. Реплики жителей записаны с помощью Silero v5_ru (snakers4 / Silero Models, CC-NC-BY).\n\nBackbay Lounge · Kevin MacLeod (incompetech.com). 42-секундный радиомонтаж, плавное начало и окончание, нормализация и моно. Лицензия CC BY 3.0 — creativecommons.org/licenses/by/3.0/",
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
	if not muted:
		sound.sound_check()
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
		if preload("res://sim/cart_records.gd").valid(prefs.get("cart_scores",{})):
			downhill.solo=prefs.get("cart_scores",{})
		hud.hide_tips = bool(prefs.get("no_hints",false))
		hud.reduced = bool(prefs.get("reduced", false))
		fx.reduced = hud.reduced
		lens.shake=clampi(int(prefs.get("shake",2)),0,3)
		lens.blur=clampi(int(prefs.get("blur",2)),0,3)
		lens.stock=clampi(int(prefs.get("palette",0)),0,Lens.PALETTES.size()-1)
		player.mouse_speed = clampf(float(prefs.get("sensitivity",1.0)),.65,1.4)
		sound.score_on = bool(prefs.get("music",true))
		if prefs.get("quiet") is bool:
			quiet = prefs.quiet
			_saved_video=true
		if prefs.get("screen_quality") is float or prefs.get("screen_quality") is int:
			screen_quality=clampi(int(prefs.screen_quality),0,2)
		if prefs.get("muted") is bool:
			muted = prefs.muted


func _save_preferences() -> void:
	var raw := JSON.stringify({"cart_scores":downhill.solo,"quiet": quiet, "screen_quality":screen_quality, "muted": muted, "music":sound.score_on,"sensitivity":player.mouse_speed,"reduced":hud.reduced,"shake":lens.shake,"blur":lens.blur,"palette":lens.stock,"no_hints":hud.hide_tips})
	if OS.has_feature("web"):
		var storage := JavaScriptBridge.get_interface("chertStorage")
		if storage != null:
			storage.write("preferences", raw)
	else:
		var file := FileAccess.open("user://preferences.json", FileAccess.WRITE)
		if file != null:
			file.store_string(raw)


func _video(from_title:bool) -> void:
	screen_quality=posmod(screen_quality+1,3)
	_save_preferences()
	_set_fps()
	_help(from_title)


func _set_fps() -> void:
	Engine.max_fps=30 if quiet else 60
	# On high-density screens the shell also caps the composited viewport
	# (the HUD, lens pass and map use a separate budget from the 3D view).
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.chertDetail?.(%d)"%screen_quality)
	var sz:=Vector2(DisplayServer.window_get_size())
	var max_pixels:float=[1050000.,2690000.,4650000.][screen_quality]
	var max_short:float=[768.,1200.,1620.][screen_quality]
	var edge:=max_short/maxf(1.,minf(sz.x,sz.y))
	var area:=sqrt(max_pixels/maxf(1.,sz.x*sz.y))
	var view:=get_viewport()
	view.scaling_3d_scale=clampf(minf(edge,area),.25,1.)
	view.msaa_3d=Viewport.MSAA_DISABLED if screen_quality==0 else (Viewport.MSAA_2X if screen_quality==1 else Viewport.MSAA_4X)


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
	if context=="porch":
		prompt="E   ·   "+porch.label
	var local_prompt := friday.prompt(context) if prompt.is_empty() else prompt
	if friday.active and not driving and friday.room.is_empty() and not visit_was_inside:
		var candidate:=motor_pool.nearest(self)
		if candidate and not candidate.friend_id.is_empty() and context in ["","car"]:
			var who:Array=keys.Cars.DRIVERS[candidate.friend_id]
			local_prompt="F   ·   «%s»    /    %s"%[who[2],who[1]]
	if street_games.gates():
		local_prompt = ""
	var here := friday.building_title().to_upper() if not friday.room.is_empty() else ("ДО ПОЛУЧКИ" if visit_was_inside else "СОЛНЕЧНЫЙ БРОД")
	if friday.active and friday.room.is_empty() and not visit_was_inside:
		here=trips.blocks.district(Blocks.from3(player.position)).to_upper()
	var controls := ""
	if mode == "play":
		if driving:
			controls = "F · Выйти   G · Гудок   C · Камера   R · Радио" if friday.active else "F · Выйти    R · Радио    Пробел · Ручник"
		elif scooter.active:
			controls = scooter.controls()
		elif porch.carried():
			controls = "X + W · К окну   N · Передать"
		elif player.seated:
			controls = "E · Действия за столом    Esc · Назад"
		elif player.slide_remaining>0:
			controls = "Подкат    ·    Пробел — выпрыгнуть"
		elif player.previous_pace>4.9 and friday.room.is_empty():
			controls = "C · Подкат      Пробел · Прыжок      X · Цель"
		elif friday.conflict != null and friday.conflict.active():
			controls = "Q · Ответить     C · Защита     S · Отойти"
		elif friday.room=="home" and not friday.started:
			controls = "WASD · Идти    E · Действие    J · Дела"
		elif not friday.room.is_empty() or visit_was_inside:
			controls = "WASD · Идти    E · Действие    X · К цели"
		else:
			controls = "H · Город   X · Цель   R · Самокат   V · Тележка" if friday.active else "Shift · Бег    X · Цель    Tab · Телефон"
		_activity()
	hud.controls.text = controls
	hud.controls.get_parent().visible = not controls.is_empty()
	if mode == "play":
		var terrain = friday.region.regions if friday.region != null else friday.landscape
		var outside := friday.room.is_empty() and not visit_was_inside
		var venues = friday.region.venues if friday.region != null else null
		var look := -camera.global_basis.z
		hud.radar.locate(terrain if outside else null, venues, player.position, look, radar_target, driving, world.street_footprints)
		hud.radar.street(self)
	hud.update_status(here, _objective(), stamp, local_prompt if mode == "play" else "")
	if friday.active:
		var routine = friday.hygiene
		hud.update_needs(int(dinner.state.cash), int(dinner.state.card), friday.week.satiety(),
			roundi(100.0 * float(routine.body.water) / routine.FULL_WATER), ceili(routine.body.hp), roundi(routine.scent()), routine.bearing())
	else:
		hud.update_needs(int(dinner.state.cash), int(dinner.state.card), -1.0)
	hud.live.sample()
	sound.portable = bool(dinner.state.get("pocket_radio", false))
	sound.location(visit_was_inside or not friday.room.is_empty(), driving, player.velocity, raining)
	_publish_qa()


## Suspend the previous optional route. Progress and mandatory jobs survive.
func switch_pin(next := "") -> void:
	if next!="council":
		council.track(false)
	if next!="yard" and dares.active():
		dares.route.logbook.active=""


func _objective() -> String:
	if nights.walk.active():
		return nights.walk.text()
	if street_games.active():
		return street_games.objective()
	if dares.guiding():
		return dares.hint()
	if friday.active:
		var pin:=str(dinner.state.get("chosen_street",""))
		if not pin.is_empty() and not visit_was_inside and friday.OpenWorld.BROD_MAP.has(pin):
			return ("Метка  ·  " if friday.room.is_empty() else "На улицу  ·  ")+str(friday.OpenWorld.BROD_MAP[pin][0])
		if friday.campaign.progress.intro == "active":
			return friday.friday_objective()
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
	focus_guide = Vector3.INF
	if mode != "play" or player.seated:
		hud.update_marker(Vector2.ZERO, "", false)
		return
	var target := DOOR
	var name := "До получки"
	var prologue := friday.marker() if friday.active else {}
	if dares.guiding():
		var task:=dares.marker()
		if not task.is_empty():
			prologue=task
	if nights.walk.active():
		prologue=nights.walk.guide()
	if street_games.active() and not street_games.guide().is_empty():
		prologue=street_games.guide()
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
	var waypoint := _next_corner(target)
	if street_games.gates():
		waypoint=target
	elif not driving and not friday.room.is_empty() and _flat_distance(player.position,waypoint)>2.55:
		waypoint=footpath.route(player,waypoint,radar_target)
	elif not driving and friday.room.is_empty() and not visit_was_inside and (_in_brod() or _flat_distance(player.position,waypoint)<310.0) and player.is_on_floor() and _flat_distance(player.position,waypoint)>2.25:
		if player.position.z> -12. or not _in_brod():
			waypoint=footpath.route(player,waypoint,radar_target)
	focus_guide = waypoint
	var via := waypoint.distance_squared_to(target)>1.0
	if via:
		target = waypoint
		name = "Поворот"
		distance = _flat_distance(player.position, target)
	var pin := target + Vector3(0, 1.65 if not friday.room.is_empty() else 2.28, 0)
	var bounds := get_viewport().get_visible_rect().size
	var back := camera.is_position_behind(pin)
	var point := camera.unproject_position(pin)
	var side := camera.global_basis.x.dot(pin-camera.position)
	if back:
		point = Vector2(0 if side<0 else bounds.x,bounds.y*.52)
	if back or point.x<0 or point.x>bounds.x:
		name = ("<   " + name) if side<0 else (name+"   >")
	point.x = clampf(point.x, 86, bounds.x - 86)
	point.y = clampf(point.y, 115, bounds.y - 105)
	var caption := "%s  ·  %d м" % [name, ceili(distance)]
	if distance<20 and distance>2.8 and not back and not friday.room.is_empty():
		caption = name
	hud.update_marker(point,caption,distance>1.48 and not (player.seated or mode!="play" or (street_games.gates() and scooter.active and scooter.in_air>.035)))


func _next_corner(target: Vector3) -> Vector3:
	var pos := player.position
	if driving or not friday.room.is_empty() or visit_was_inside or not _in_brod():
		return target
	var land=friday.region.regions if friday.region!=null else friday.landscape
	var bridge:=Blocks.bridge_step(pos,target,land)
	if bridge.is_finite():
		return bridge
	# Local walking directions along Sadovaya. Route via the pavement before
	# turning into a courtyard, and cross at the mall rather than cutting through a shop.
	# The fairground is at the far end of the east pavement, behind two blocks.
	if target.x>36 and target.x<57 and target.z>230 and target.z<256:
		if pos.z<224 and (pos.x>18 or pos.x<13.5):
			return Vector3(15.7,0,pos.z)
		if pos.z<224:
			return Vector3(15.7,0,230.0)
	elif pos.z>221 and pos.z<260 and pos.x>16 and pos.x<55 and target.z<207 and target.x<40:
		return Vector3(15.7,0,231.0)
	# Use the alley into the scooter park. Its southern gate is open from the fair.
	if target.x>=48 and target.x<=72 and target.z>165 and target.z<=208:
		if pos.z>221 and pos.x>34:
			if pos.x<49.7 or pos.x>52.9:
				return Vector3(50.75,0,239.90)
			return Vector3(50.75,0,206.0)
		if pos.x<46:
			if pos.x<.0:
				return Vector3(2.40,0,pos.z)
			if absf(pos.z-192.85)>1.02:
				return Vector3(clampf(pos.x,1.7,15.70) if pos.x<18 else pos.x,0,192.85)
			return Vector3(48,0,192.85)
		if pos.x<49.25 and target.z>199 and absf(pos.z-target.z)>1.85:
			return Vector3(49.12,0,204.5)
		return target
	if pos.x>46 and pos.x<76 and pos.z>165 and pos.z<210 and target.x<37:
		if pos.x>49.65 and absf(pos.z-192.85)>1.05:
			return Vector3(49.,0,pos.z)
		return Vector3(45,0,192.85)
	if pos.x>16.35 and pos.x<=46 and absf(pos.z-192.85)<2.0 and target.x<37 and absf(target.z-pos.z)>7:
		return Vector3(15.7,0,192.85)
	if target.x>29 and target.x<31 and target.z>62 and target.z<64 and pos.z<61.8 and pos.x>=1.65:
		return Vector3(15.7,0,63.38)
	if target.x>29 and target.x<31 and target.z>62 and target.z<64 and pos.z>66 and pos.z<224 and pos.x>=13.5:
		return Vector3(15.7,0,pos.z) if pos.x>18 and pos.z>100 else Vector3(15.7,0,63.38)
	if target.x< -4.5 and target.z>180 and target.z<220 and pos.x>5.5 and pos.x<36 and pos.z>52 and pos.z<76:
		return Vector3(2.42,0,60.2)
	if target.x>37 and target.x<40 and target.z>124 and target.z<127 and pos.x<20.0 and absf(pos.z-target.z)>2.0:
		return Vector3(15.7,0,126.)
	if target.x>24 and target.x<27 and target.z>94 and target.z<98 and pos.z<93:
		return Vector3(15.7,0,63.5) if pos.x>18 and pos.z<70 else Vector3(15.7,0,95.5)
	if pos.z > 15 and pos.z < 219 and target.z > 0 and target.z < 220 and pos.x >= -13.0 and target.x>=-13 and target.x < 37:
		if pos.x < 1.65 and absf(target.z-pos.z)>12:
			return Vector3(2.36,0,pos.z)
		if pos.x < 4.1 and target.x >= 12.0 and absf(pos.z-target.z)>3:
			return Vector3(2.42,0,target.z+.5)
		if pos.x>13.1 and target.x<4.0 and absf(pos.z-target.z)>8 and pos.z<97:
			return Vector3(2.42,0,pos.z)
		if pos.x>=1.65 and pos.x<6.0 and target.x < -4.5 and absf(pos.z-target.z)>2.3:
			return Vector3(2.42,0,target.z+.65)
		if target.x< -4.5 and pos.x>target.x+2.0 and absf(pos.z-target.z)<8.0:
			return Vector3(target.x,0,target.z+1.22)
	return target


func _add_inputs() -> void:
	var keyboard := {
		"move_forward": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"book":[KEY_U], "porch":[KEY_N], "pay_now":[KEY_O], "provoke": [KEY_Q], "stage_pop": [KEY_G], "stage_bar": [KEY_V],
		"run": [KEY_SHIFT], "crouch": [KEY_C], "photo": [KEY_K], "album": [KEY_Y], "jump": [KEY_SPACE], "act": [KEY_E],
		"look_goal": [KEY_X], "scooter": [KEY_R], "city_link":[KEY_H], "races":[KEY_T], "journal": [KEY_J], "cam_left": [KEY_Z], "cam_right": [KEY_B],
		"pause": [KEY_ESCAPE,KEY_P], "phone": [KEY_TAB], "world_map": [KEY_M], "transport": [KEY_F], "radio": [KEY_R], "pockets": [KEY_I],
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
	if not qa or warming_city:
		return
	var walkers := {}
	if is_instance_valid(friday.street_people):
		for id: String in friday.street_people.actors:
			var actor: Node3D = friday.street_people.actors[id].actor
			var p := actor.global_position
			walkers[id] = [snappedf(p.x,.02), snappedf(p.y,.02), snappedf(p.z,.02), camera.is_position_in_frustum(p + Vector3.UP)]
	var terrain = friday.region.regions if friday.region != null else friday.landscape
	var snapshot := JSON.stringify({
		"cut":intro.report(),"voice_line":sound.line_id,"album":album.report(), "wheel":{"t":wheel.elapsed,"high":wheel.high,"view":wheel.view,"state":dinner.state.get("observation",{})},
		"book":blackbook.info() if blackbook else {}, "road":road.report(),"porch":porch.report(),"patrol":patrol.report(),"episode":episodes.report(),"night":nights.report(),
		"credit":infamy.ledger.credit.report(infamy.now()) if infamy!=null and friday.active else {},
		"vice":infamy.report() if infamy!=null and friday.active else {},"ignition":keys.report(),"cart":downhill.report(),"race":street_games.report(),"scooter":scooter.report(),"touch":hud.touch,
		"serial":friday.region.get("serial").brief() if friday.region != null and friday.region.get("serial") != null else {},
		"objective": hud.objective_label.text, "marker":hud.marker_label.text if hud.marker.visible else "",
		"lens":lens.report() if lens else {},"fx": {"particles":fx.emitted,"footsteps":fx.footsteps,"surface":fx.ground_kind,"speed":fx.current_speed,"stars":fx.stars,"contacts":fx.contacts,"impacts":fx.impacts,"loaded":fx.active.size(),"side":fx._shoe,"drop":fx.last_drop} if fx else {},
		"radar": hud.radar.visible if hud.radar != null else false,
		"nav_pin": [radar_target.x, radar_target.z] if radar_target.is_finite() else [],
		"mall": {"town":friday.region.malls.town, "book":friday.region.malls.accounts.book} if friday.region != null and friday.region.malls != null else {},
		"mayor_street": {"available":friday.region.mayor_street.available(),"covered":friday.region.mayor_street.guarding(),"record":friday.region.mayor_street.record} if friday.region != null else {},
		"coach":cabin.report(),"council":council.report(),"dare":dares.report(),"wire":friday.street_people.echo_report() if is_instance_valid(friday.street_people) else {},
		"memory":{"nodes":get_tree().get_node_count(), "orphans":Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
			"objects":Performance.get_monitor(Performance.OBJECT_COUNT), "resources":Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
			"bytes":OS.get_static_memory_usage(),"peak":OS.get_static_memory_peak_usage(),
			"roads":terrain._road_cache.size() if is_instance_valid(terrain) else 0,
			"hits":terrain._road_hits if is_instance_valid(terrain) else 0,
			"pages":terrain._terrain._height_map.size() if is_instance_valid(terrain) else 0},
		"street_people": walkers, "ground_cells": terrain._cells.size() if is_instance_valid(terrain) else 0,
		"detail_cells": terrain._detail_at.size() if is_instance_valid(terrain) else 0,
		"pursuit": friday.region.pursuit.tracks if friday.region != null and friday.region.pursuit != null else {},
		"karaoke": friday.region.leisure.call("rhythm_status") if friday.region != null and friday.region.leisure.has_method("rhythm_status") else {},
		"night_show": friday.region.venues.call("show_status") if friday.region != null and friday.region.venues.has_method("show_status") else {},
		"mode": mode, "panel": panel, "context": context, "line": inspection,
		"choices": qa_choices if mode in ["modal","passage"] else [],
		"hero": [player.position.x, player.position.y, player.position.z],
		"car": [car.position.x, car.position.z], "driving": driving,"traffic":traffic.report(),"vehicle_damage":car.wear,"motor_speed":car.speed,"motor_id":motor_pool.active_id(self),"motor_brakes":car.improved_brakes,
		"day": dinner.state.day, "meal": dinner.state.meal, "cash": dinner.state.cash,
		"satiety": friday.week.satiety() if friday.active else -1.0,
		"hp": friday.hygiene.body.hp if friday.active else -1.0,
		"water": friday.hygiene.body.water if friday.active else -1.0,
		"card": dinner.state.card, "debt": dinner.state.debt, "payer": dinner.state.payer,
		"inside": visit_was_inside, "heading": player.heading, "seated": player.seated,
		"at_stop": sanya_at_stop, "sanya": [people.sanya.position.x, people.sanya.position.z],
		"crouched":player.crouched,"slides":player.slide_count,"slide_weight":player.slide_weight,"landing":player.landing,"velocity":[player.velocity.x,player.velocity.y,player.velocity.z],"corner":[focus_guide.x,focus_guide.z] if focus_guide.is_finite() else [],
		"jacket": dinner.state.get("jacket", ""), "followed": dinner.state.get("follows_bus", false),
		"comments": comments, "save_error": slot.error, "revision": slot.revision, "audio": sound.last_clip,
		"visits": dinner.state.visits, "fps": Engine.get_frames_per_second(),
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"triangles": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"render_scale": get_viewport().scaling_3d_scale,"quality":screen_quality,"camera":[camera.position.x,camera.position.y,camera.position.z],"route_panel":trips.page,"district":trips.blocks.district(Blocks.from3(player.position)),
		"refusal": dinner.state.get("credit_result", {}), "site": Reputation.new(dinner.state).site_status("brod", "do_poluchki"),
		"room": friday.room, "campaign": friday.active, "absolute": friday.absolute_minute,
		"freight": friday.region.freight.telemetry() if friday.region != null else {},
		"weather": weather, "fog":air_mass.fog, "coat":coat_wetness,"weather_name":WorldWeather.name(weather,air_mass),"wind":air_mass.speed,"visible_drops": dressing.precipitation.multimesh.visible_instance_count,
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

func _in_brod() -> bool:
	if not friday.active:
		return false
	var at: Vector3 = player.position if friday.room.is_empty() else friday.rooms.door(friday.room)
	return Blocks.BROD.has_point(Vector2(at.x,at.z))


func _read_view(delta: float) -> void:
	var pad := Input.get_connected_joypads()
	var turn := Input.get_axis("cam_left","cam_right")
	if not pad.is_empty():
		var stick := Vector2(Input.get_joy_axis(pad[0],JOY_AXIS_RIGHT_X), Input.get_joy_axis(pad[0],JOY_AXIS_RIGHT_Y))
		if stick.length()>.16:
			turn_help = 0
			player.aim(stick*delta*850.0)
	if absf(turn)>.05:
		turn_help = 0
		player.heading = wrapf(player.heading - turn*delta*2.60,-PI,PI)
	if turn_help > 0 or Input.is_action_pressed("look_goal"):
		turn_help = maxf(0,turn_help-delta)
		var dest := focus_guide if focus_guide.is_finite() else radar_target
		var forward := dest - player.position
		forward.y = 0
		if forward.is_finite() and forward.length()>.18 and not driving:
			player.heading = wrapf(lerp_angle(player.heading,atan2(-forward.x,-forward.z),1-exp(-delta*12.0)),-PI,PI)
			# Holding guidance eases the last step near a door or a person.
			if not street_games.gates() and radar_target.is_finite() and Input.is_action_pressed("look_goal") and Input.is_action_pressed("move_forward") and not Input.is_action_pressed("move_left") and not Input.is_action_pressed("move_right"):
				var dist := _flat_distance(player.position,radar_target)
				var close_to := 1.48 if context.begins_with("serial/") or context.begins_with("council/") or context in ["chief","olya","mother"] else .84
				player.precise_stop=smoothstep(close_to-.08,close_to+1.11,dist)
			player.pitch = lerpf(player.pitch,-.24,1-exp(-delta*9.0))


func _add_pad() -> void:
	var buttons := {
		"book":JOY_BUTTON_MISC1, "act":JOY_BUTTON_A, "transport":JOY_BUTTON_X, "jump":JOY_BUTTON_B, "crouch":JOY_BUTTON_LEFT_STICK,
		"look_goal":JOY_BUTTON_RIGHT_STICK, "world_map":JOY_BUTTON_BACK, "pause":JOY_BUTTON_START,
		"phone":JOY_BUTTON_Y, "run":JOY_BUTTON_RIGHT_SHOULDER, "journal":JOY_BUTTON_DPAD_UP,
		"scooter":JOY_BUTTON_DPAD_LEFT, "pockets":JOY_BUTTON_DPAD_DOWN, "radio":JOY_BUTTON_DPAD_RIGHT, "provoke":JOY_BUTTON_LEFT_SHOULDER
	}
	for id: String in buttons:
		var press := InputEventJoypadButton.new()
		press.button_index = buttons[id]
		if not InputMap.action_has_event(id,press):
			InputMap.action_add_event(id,press)
	for id: String in ["move_forward","move_back","move_left","move_right"]:
		var axis := InputEventJoypadMotion.new()
		axis.axis = JOY_AXIS_LEFT_Y if id in ["move_forward","move_back"] else JOY_AXIS_LEFT_X
		axis.axis_value = -1 if id in ["move_forward","move_left"] else 1
		if not InputMap.action_has_event(id,axis):
			InputMap.action_add_event(id,axis)
		InputMap.action_set_deadzone(id,.17)


func _rumble(amount: float, dur: float) -> void:
	if hud.reduced:
		return
	for id in Input.get_connected_joypads():
		Input.start_joy_vibration(id,amount*.65,amount,dur)


func impact_reply(at: Vector3, successful: bool) -> void:
	if fx:
		fx.impact(at+Vector3.UP*1.19,.72 if successful else 1.0,false,at-player.position)
	sound.cue("bonk",-15.0 if successful else -12.0)
	_rumble(.25 if successful else .4,.1)


func _focus_lost() -> void:
	patrol.touch=false
	road._touch=""
	if episodes.active():
		episodes.focus_lost()
		return
	if mode=="seat_change":
		keys.progress=keys.DURATION
		keys.transition(.0)
	if mode=="cart":
		downhill.hold(true)
	if is_instance_valid(tactile) and hud.touch:
		tactile._clear()
	if mode == "play" and is_inside_tree() and not get_tree().paused:
		_pause()


func _activity() -> void:
	if street_games.active():
		street_games.refresh_hud()
		return
	var title := ""
	var fraction := -1.0
	var status := ""
	if friday.active:
		var recognized := friday.campaign.reputation.count()
		var serial = friday.region.get("serial") if friday.region != null else null
		if serial != null:
			var brief: Dictionary = serial.brief()
			if str(brief.ending).is_empty():
				title = "Глава %d/%d   ·   %s" % [brief.chapter,brief.total,brief.title]
				fraction = (float(brief.chapter)-.5)/float(brief.total)
				status = "Наглость %d    •    Слава %d/20" % [brief.standing,recognized]
			else:
				title = "Чёрт всего края   ·   %d/20" % recognized
				status = "Слава    %d/20" % recognized
				fraction = recognized / 20.0
		elif friday.campaign.progress.intro=="active":
			var steps := friday.campaign.intro_requirements().values().count(true)
			title = "Пролог   /   Сорвать смену    %d/3" % steps
			fraction = steps / 3.0
			status = "Подмена  ·  без срока" if friday.campaign.progress.has("overtime") else "До субботы, 08:00"
		else:
			status = "Слава    %d/20" % recognized
		var council_title := council.chapter_label()
		if not council_title.is_empty():
			title = council_title
			fraction = council.chapter_fraction()
			status = council.chapter_status()
		if dares.guiding():
			var task:=dares.route.running()
			title="Во дворе   ·   "+str(dares.Day.DEF[task.key][0])
			fraction=float(task.phase)/(3. if task.key=="horn" else 2.)
			status="U   ·   Дела двора"
		if not title.is_empty() and title!=journey_last:
			if not journey_last.is_empty():
				sound.cue("task",-19.0)
				if fx and player.visible and not driving:
					fx.celebrate(player.position,false)
			journey_last = title
		journey_region = recognized
	else:
		title = "Отдельная история   /   Ужин с кентами"
	if scooter.active:
		status = scooter.status()
	if driving:
		status = "%d км/ч     •     Износ %d%%" % [roundi(absf(car.speed)*3.6),car.wear]
	hud.progress(title,fraction,status)


func _lens_options(from_title:bool) -> void:
	var grades:=["Выкл","Мягко","Обычно","Ярко"]
	var caption:="Скорость размывает края. На кочках и в поворотах камера следует за корпусом."
	if hud.reduced:
		caption="Действует спокойный режим. Размытие, тряска и вибрация отключены. Твои настройки сохранятся."
	_open("lens_options","ОБЗОР","Камера и цвет",caption,[
		["Спокойный режим   ·   "+("вкл" if hud.reduced else "выкл"),_lens_set.bind(from_title,"rest")],
		["Отклик камеры   ·   "+grades[lens.shake],_lens_set.bind(from_title,"shake")],
		["Размытие в движении   ·   "+grades[lens.blur],_lens_set.bind(from_title,"blur")],
		["Палитра   ·   "+Lens.PALETTES[lens.stock],_lens_set.bind(from_title,"palette")],
		["К настройкам",_help.bind(from_title)]])


func _lens_set(from_title:bool,which:String) -> void:
	match which:
		"rest":hud.reduced=not hud.reduced
		"palette":lens.stock=(lens.stock+1)%Lens.PALETTES.size()
		"shake":
			hud.reduced=false
			lens.shake=(lens.shake+1)%4
		"blur":
			hud.reduced=false
			lens.blur=(lens.blur+1)%4
	fx.reduced=hud.reduced
	lens.clear()
	_save_preferences()
	_lens_options(from_title)


func _toggle_controls(from_title: bool) -> void:
	hud.hide_tips = not hud.hide_tips
	_save_preferences()
	_help(from_title)


func _sensitivity(from_title: bool) -> void:
	player.mouse_speed = .65 if player.mouse_speed>1.2 else (1.0 if player.mouse_speed<1.0 else 1.4)
	_save_preferences()
	_help(from_title)


func _toggle_music(from_title: bool) -> void:
	sound.score_on = not sound.score_on
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"),not sound.score_on)
	if sound.score_on:
		if from_title:
			sound.menu_theme()
		else:
			sound.ambience(true)
	_save_preferences()
	_help(from_title)

