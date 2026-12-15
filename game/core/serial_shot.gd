extends Node

const WAVE_AT := {"valentina": .75, "rita": 1.5, "sanya": 1.8, "lekha": 2.4, "olya": 2.62, "mikhailych": 3.2}

# The saved position is the pier where the player returns after the circuit.
# Only the short tracking shot rides the animated boat.
var game
var world
var party
var return_to := Vector3.ZERO
var shot := Camera3D.new()
var film := CanvasLayer.new()
var fade := ColorRect.new()
var clock := 0.0
var boat := false
var finished := false
var ending: Dictionary
var reduced := false
var _old_yaw := 0.0
var _guests := {}
var _festival:=preload("res://core/passage/celebration.gd").new()
var _horn_player: AudioStreamPlayer
var _crew := {"mikhailych": Vector3(.77,0,-2.1), "valentina": Vector3(-.73,0,-1.32),
	"rita": Vector3(-.72,0,-2.15), "sanya": Vector3(.72,0,-1.25), "lekha": Vector3(-.18,0,-2.73),
	"olya": Vector3(.77,0,-2.97)}


func start(region, actors, result: Dictionary) -> void:
	world = region
	game = region.game
	party = actors
	ending = result.duplicate(true)
	boat = ending.id not in ["picnic", "skim"]
	reduced = bool(game.hud.get("reduced"))
	_old_yaw = game.player.visual.rotation.y
	return_to = world.regions.banquet_point("desk") + Vector3(.16,.055,.12)
	game.player.global_position = return_to
	game.player.stop()
	game._close()
	game._save()
	game.mode = "serial_cut"
	game.hud.hud.hide()
	world.add_child(self)
	add_child(shot)
	shot.fov = 52.
	shot.make_current()
	add_child(film)
	film.layer = 40
	for edge in [0.,1.]:
		var line := ColorRect.new()
		line.color = Color("#081318")
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		film.add_child(line)
		line.anchor_left = 0
		line.anchor_right = 1
		line.anchor_top = edge
		line.anchor_bottom = edge
		line.offset_top = -46 if edge > .5 else 0
		line.offset_bottom = 0 if edge > .5 else 46
	film.add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.color = Color("#081318")
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Label.new()
	film.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	label.offset_left = -300
	label.offset_top = -34
	label.offset_right = -28
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.add_theme_font_override("font", preload("res://ui/fonts/GolosText.ttf"))
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color("#f5e3bc"))
	label.text = "E  ·  пропустить"
	_guests = party.cast.duplicate()
	for actor: Node3D in _guests.values():
		if is_instance_valid(actor):
			actor.call("set_person_solid", false)
	world.regions.banquet_stage(true, "sailed" if boat else "party")
	_festival.start(self)
	if boat:
		_horn()
	else:
		game.sound.effect("brod_win")
	_process(0.0)


func _process(delta: float) -> void:
	if finished or not is_instance_valid(game):
		return
	clock += delta
	var duration := 5.8 if boat else 4.7
	var t := clampf(clock / duration,0.,1.)
	if t >= 1.:
		skip()
		return
	fade.color.a = maxf(1.0 - smoothstep(0.,.09,t), smoothstep(.87,1.,t))
	var movement := 0.5 if reduced else smoothstep(0.,1.,t)
	if not reduced and ending.id != "skim":
		if ending.id == "alone" and clock - delta < 1.08 and clock >= 1.08:
			game.player.visual.call("gesture", "wave")
		for id: String in _guests:
			var actor: Node3D = _guests[id]
			var when := float(WAVE_AT.get(id, 1.4))
			if is_instance_valid(actor) and clock - delta < when and when <= clock:
				actor.call("gesture", "point" if id == "mikhailych" else "wave")
	if boat:
		var pilot: Vector3 = world.regions.banquet_point("pilot")
		_festival.move(pilot,clock,t)
		var exchange: bool = ending.id == "surprise"
		game.player.global_position = pilot + (_crew.valentina if exchange else Vector3.ZERO)
		game.player.visual.rotation.y = PI
		for id: String in _guests:
			var actor: Node3D = _guests[id]
			if not is_instance_valid(actor):
				continue
			if _crew.has(id) and (id == "mikhailych" or ending.id != "alone"):
				actor.global_position = pilot + (Vector3.ZERO if exchange and id == "valentina" else _crew[id])
				actor.rotation.y = PI + .12 * sin(clock + id.length())
			actor.call("pose", 0., false, delta)
		shot.global_position = pilot + Vector3(-2.33 - movement*6.25, 1.92 + movement*2.9, 4.6 + movement*5.05)
		shot.look_at(pilot + Vector3(0.,1.16 + movement*.89,-.44 - movement*.66))
	else:
		var table: Vector3 = world.regions.banquet_point("table")
		_festival.move(table+Vector3(.0,.0,1.13),clock,t)
		game.player.global_position = table
		game.player.visual.rotation.y = PI
		shot.global_position = table + Vector3(3.32-movement*.96, 2.08+movement*.75, -3.94-movement*.71)
		shot.look_at(table + Vector3(0,1.0,1.05))
		for actor: Node3D in _guests.values():
			if is_instance_valid(actor):
				actor.call("pose", 0., false, delta)
	game.player.visual.call("pose", 0., false, delta)


func _horn() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = 22050
	var length := int(2.18 * wave.mix_rate)
	var sample := PackedByteArray()
	sample.resize(length*2)
	for i in length:
		var t := i / 22050.0
		var x := TAU * t
		var envelope := smoothstep(.02,.15,t)*(1.-smoothstep(1.04,1.56,t))
		var pressure := .32*sin(195.8*x) + .23*sin(146.72*x) + .12*sin(392.*x) + .045*sin(587.5*x)
		var echo := .19*smoothstep(.49,.78,t)*(1.-smoothstep(1.46,2.18,t))*(sin(195.7*x)+.8*sin(146.61*x))
		sample.encode_s16(i*2, int(clampf((pressure*envelope+echo)*.69,-1.,1.) * 32760.))
	wave.data = sample
	var player := AudioStreamPlayer.new()
	_horn_player = player
	add_child(player)
	player.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	player.volume_db = -11.
	player.stream = wave
	player.play()


func skip() -> void:
	if finished:
		return
	finished = true
	set_process(false)
	_festival.stop()
	if is_instance_valid(_horn_player):
		_horn_player.stop()
		_horn_player.stream = null
	game.player.global_position = return_to
	game.player.visual.rotation.y = _old_yaw
	game.player.stop()
	game.camera.make_current()
	game.reset_camera = true
	game.hud.hud.show()
	party.dispose()
	queue_free()
	if world.friday.has_method("serial_credits"):
		world.friday.serial_credits(ending)
	else:
		game._open("serial_final", "ЗА МОЙ СЧЁТ", ending.title, ending.body, [["Остаться в Броде", game._close]])
