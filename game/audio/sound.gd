extends Node

signal station_message(text: String)

const Programme = preload("res://audio/radio_kunis/programme.gd")
var programme := Programme.new()
var radio_state: Callable

const CLIPS := "res://audio/clips/"

var last_clip := ""
var phone_rings := 0
var queued_line := ""
var groups: Dictionary = {}
var streams: Dictionary = {}
var steps := 0.0
var greenlight := false
var indoors := false
var raining := false
var radio_enabled := true
var portable := false
var wheel := false
var previous := 0.0


func _ready() -> void:
	for category in ["Music", "Ambience", "SFX", "Voice", "Phone"]:
		var bus := AudioServer.bus_count
		AudioServer.add_bus(bus)
		AudioServer.set_bus_name(bus, category)
		var player := AudioStreamPlayer.new()
		player.bus = category
		groups[category] = player
		player.max_polyphony = 3 if category == "SFX" else 1
		add_child(player)
	groups.Ambience.finished.connect(_update_ambient)
	groups.Voice.finished.connect(_continue_voice)
	groups.Music.finished.connect(_radio_music)


func speak(id: String, followup := "") -> void:
	queued_line = followup
	groups.Music.volume_db = -25.0
	_play(groups.Voice, id, -4.0)


func _continue_voice() -> void:
	if not queued_line.is_empty():
		var id := queued_line
		queued_line = ""
		_play(groups.Voice, id, -4.0)
	else:
		groups.Music.volume_db = -17.0 if wheel else -29.0


func effect(id: String) -> void:
	_play(groups.SFX, id, -13.0)


func ring_phone() -> void:
	_play(groups.Phone, "phone_ring", -10.0)
	if groups.Phone.playing:
		phone_rings += 1


func ambience(active: bool) -> void:
	greenlight = active
	if not active:
		groups.Ambience.stop()
		groups.Music.stop()
		groups.Voice.stop()
		groups.Phone.stop()
	elif not groups.Ambience.playing:
		_update_ambient()
		_radio_music()


func location(inside: bool, car: bool, velocity: Vector3, wet := false) -> void:
	if inside != indoors or wheel != car or wet != raining:
		indoors = inside
		var car_changed := wheel != car
		wheel = car
		raining = wet
		_update_ambient()
		if car_changed:
			_begin_radio()
	var now := Time.get_ticks_msec() * 0.001
	var delta := clampf(now - previous, 0.0, 0.2)
	previous = now
	var distance := Vector2(velocity.x, velocity.z).length() * delta
	if distance > 0.1:
		steps += distance
		if steps > 1.62:
			steps -= 1.62
			effect("step_in" if indoors else "step_out")


func _update_ambient() -> void:
	if not greenlight:
		return
	var key := "engine" if wheel else ("room" if indoors else ("rain" if raining else "street"))
	_play(groups.Ambience, key, -23.0 if wheel else -21.0, false)


func venue_music() -> void:
	_play(groups.Music, "radio_song", -13.0, false)


func toggle_radio() -> bool:
	radio_enabled = not radio_enabled
	_begin_radio()
	return radio_enabled


func _begin_radio() -> void:
	if not greenlight or not radio_enabled:
		groups.Music.stop()
	elif wheel:
		_play(groups.Music, "kunis/jingle", -16.0, false)
	else:
		_radio_music()


func _radio_music() -> void:
	if not greenlight or not radio_enabled:
		return
	if (wheel or portable) and radio_state.is_valid():
		var shared: Dictionary = radio_state.call()
		var item := programme.next(shared)
		_play(groups.Music, "kunis/" + str(item.clip), -25.0 if groups.Voice.playing else -17.0, false)
		if item.has("caption"):
			station_message.emit(item.caption)
	else:
		_play(groups.Music, "radio_song", -29.0, false)


func _play(player: AudioStreamPlayer, id: String, level: float, report := true) -> void:
	if not streams.has(id):
		var path := ("res://audio/radio_kunis/" + id.trim_prefix("kunis/") if id.begins_with("kunis/") else CLIPS + id) + ".ogg"
		if not ResourceLoader.exists(path):
			return
		streams[id] = load(path)
	player.stream = streams[id]
	player.volume_db = level
	player.play()
	if report and player == groups.Voice:
		last_clip = id
