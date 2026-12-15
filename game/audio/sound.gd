extends Node

signal station_message(text: String)

const Programme = preload("res://audio/radio_kunis/programme.gd")
var programme := Programme.new()
var radio_state: Callable

const LINES := preload("res://audio/drama.gd").LINES
var line_id := ""
var lip_actor:Node3D
var lip_time:=.0

const CLIPS := "res://audio/clips/"

var last_clip := ""
var phone_rings := 0
var queued_line := ""
var groups: Dictionary = {}
var streams: Dictionary = {}
var channels: Array[AudioStreamPlayer] = []
var channel := 0
var tone_level := 0.0
var score_on := true
var theme_started := false
var greenlight := false
var indoors := false
var raining := false
var radio_enabled := true
var portable := false
var wheel := false
var pavement:AudioStreamPlayer
var previous := 0.0


func _ready() -> void:
	for category in ["Music", "Ambience", "SFX", "Voice", "Phone"]:
		var bus := AudioServer.get_bus_index(category)
		if bus<0:
			bus=AudioServer.bus_count
			AudioServer.add_bus(bus)
			AudioServer.set_bus_name(bus, category)
		var player := AudioStreamPlayer.new()
		player.bus = category
		groups[category] = player
		player.max_polyphony = 3 if category == "SFX" else 1
		add_child(player)
	pavement=AudioStreamPlayer.new()
	pavement.bus="SFX"
	add_child(pavement)
	for _j in 10:
		var channel_player := AudioStreamPlayer.new()
		channel_player.bus = "SFX"
		add_child(channel_player)
		channels.append(channel_player)
	groups.Ambience.finished.connect(_update_ambient)
	groups.Voice.finished.connect(_continue_voice)
	groups.Music.finished.connect(_radio_music)


func line_for(body:String) -> String:
	for id:String in LINES:
		var part:String=LINES[id]["match"]
		if not part.is_empty() and body.contains(part):
			return id
	return ""


func dialogue(id:String,actor:Node3D,expression:="curious") -> float:
	var clip:Dictionary=LINES.get(id,{})
	if clip.is_empty():
		return 0.
	speak("line_"+id)
	line_id=id
	lip_actor=actor
	lip_time=.0
	if is_instance_valid(actor) and actor.has_method("speaking"):
		actor.call("speaking",float(clip.seconds)+.08,expression)
		actor.set_meta("voice_jaw",0.)
	return float(clip.seconds)


func hush() -> void:
	if line_id.is_empty():
		return
	line_id=""
	if is_instance_valid(lip_actor):
		lip_actor.set_meta("voice_jaw",-1.)
		if lip_actor.has_method("speaking"):
			lip_actor.call("speaking",0.)
	lip_actor=null
	queued_line=""
	groups.Voice.stop()
	_continue_voice()


func _process(dt:float) -> void:
	if line_id.is_empty():
		return
	lip_time+=dt
	if not is_instance_valid(lip_actor):
		return
	var t:=lip_time
	if groups.Voice.playing:
		t=maxf(.0,groups.Voice.get_playback_position()+AudioServer.get_time_since_last_mix()-AudioServer.get_output_latency())
	var curve:String=LINES[line_id].cue
	var ix:=int(t*25.)
	var a:=.0
	if ix>=0 and ix<curve.length():
		var left:float=curve.unicode_at(ix)-48
		var right:float=curve.unicode_at(mini(ix+1,curve.length()-1))-48
		a=lerpf(left,right,fposmod(t*25.,1.))/9.
	lip_actor.set_meta("voice_jaw",a)


func speak(id: String, followup := "") -> void:
	hush()
	queued_line = followup
	groups.Music.volume_db = -25.0
	_play(groups.Voice, id, -4.0)


func _continue_voice() -> void:
	if not line_id.is_empty():
		hush()
		return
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
	# Footfall timing is phase-locked to actual displacement in StreetFX.

func cue(id: String, db := -15.0) -> void:
	if channels.is_empty():
		return
	channel = (channel+1)%channels.size()
	var player := channels[channel]
	player.pitch_scale = 1.0 if id in ["task","win","loss","choose","pay","earn"] else randf_range(.93,1.06)
	_play(player,"brod_"+id,db,false)

func sound_check() -> void:
	cue("task",-9.5)

func transport_speed(speed: float, braking: bool) -> void:
	if wheel:
		var ratio := smoothstep(0.0,16.5,absf(speed))
		groups.Ambience.pitch_scale = .86 + ratio * (.41 if braking else .74)
		groups.Ambience.volume_db = -23.0 + ratio*7.0

func wheels(speed:float, braking:bool) -> void:
	if not is_instance_valid(pavement):
		return
	if speed<1.1 or not greenlight:
		if pavement.playing:
			pavement.stop()
		return
	if not pavement.playing and DisplayServer.get_name()!="headless":
		_play(pavement,"brod_wheel",-33,false)
	pavement.pitch_scale=.65+.96*smoothstep(.3,12.,speed)
	pavement.volume_db=-34.+smoothstep(.8,11.,speed)*10.+(3. if braking else 0.)


func menu_theme() -> void:
	if score_on and not groups.Music.playing:
		_play(groups.Music, "brod_river", -19.0, false)


func _update_ambient() -> void:
	if not greenlight:
		return
	groups.Ambience.pitch_scale = 1.0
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
	if not greenlight or not radio_enabled or not score_on:
		return
	if (wheel or portable) and radio_state.is_valid():
		var shared: Dictionary = radio_state.call()
		var item := programme.next(shared)
		_play(groups.Music, "kunis/" + str(item.clip), -25.0 if groups.Voice.playing else -17.0, false)
		if item.has("caption"):
			station_message.emit(str(item.caption).replace("♪ ","Кунис  ·  "))
	else:
		theme_started = not theme_started
		_play(groups.Music, "brod_river" if theme_started else "radio_song", -25.0 if theme_started else -29.0, false)


func _play(player: AudioStreamPlayer, id: String, level: float, report := true) -> void:
	if not streams.has(id):
		var path := ("res://audio/radio_kunis/" + id.trim_prefix("kunis/") if id.begins_with("kunis/") else CLIPS + id) + ".ogg"
		if not ResourceLoader.exists(path):
			return
		streams[id] = load(path)
	player.stream = streams[id]
	player.volume_db = level
	# Dummy rendering has no audio device. Retain resource checks and reporting,
	# and keep asynchronous Ogg playback on live devices.
	if DisplayServer.get_name()!="headless":
		player.play()
	if report and player == groups.Voice:
		last_clip = id


func _exit_tree() -> void:
	greenlight=false
	for source in channels+groups.values()+[pavement]:
		if is_instance_valid(source):
			source.stop()
			source.stream=null
	streams.clear()

