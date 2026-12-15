extends Node

# «У нас по записи» is a separate, original loop. The scene owns its
# playback and Foley. Dialogue still uses the city's lip sync and volume.
const FILES := "res://core/collectors/audio/"
const LINES := preload("res://audio/drama.gd").LINES
const PLAYER_COUNT := 8
# Clip, volume, speed, minimum interval. Group aliases share a cooldown.
const CUES := {
	"wind":["flip",-17.,1.12,.125], "rush":["flip",-10.,.66,.22],
	"dash":["flip",-12.,.82,.155], "spin":["spring",-12.,1.27,.41],
	"clap":["pop",-10.,1.,.073], "tumble":["spring",-10.,.8,.178],
	"ouch":["bump",-11.,1.1,.27], "block":["seal",-11.,1.36,.145],
	"cover":["rub",-14.,1.26,.19], "dodge":["pay",-15.,1.39,.33],
	"landing":["bump",-8.,.72,.214], "boss_arrives":["bump",-9.,.74,.24],
	"bounce":["spring",-11.,.79,.18], "warning":["phone",-13.,1.21,.425],
	"return":["rub",-13.,.87,.41], "stamp":["seal",-8.,.88,.28],
	"confetti":["chime",-10.,1.,.6], "bill":["pay",-9.,1.18,.16],
	"clear":["chime",-11.,1.17,.52], "next":["horn",-13.,1.,.52],
	"slip":["spring",-11.,1.05,.21], "rattle":["shuffle",-17.,1.,.25],
	"fold":["rub",-11.,.77,.34], "brief_thud":["bump",-13.,1.,.29],
	"case":["shuffle",-10.,.93,.25], "pickup":["pay",-10.,1.,.24],
	"reclaim":["phone",-11.,.78,.44]
}
var channels: Array[AudioStreamPlayer] = []
var music: AudioStreamPlayer
var clips := {}
var played := 0
var paused := false
var _sound
var _last := 0
var _cooldowns := {}
var _mix := .0
var _voice_left := .0
var _voice := ""
var _sound_step := true
var _headless := false


func _channel(bus: String) -> AudioStreamPlayer:
	var out := AudioStreamPlayer.new()
	out.bus = bus if AudioServer.get_bus_index(bus)>=0 else "Master"
	add_child(out)
	return out


func _stream(file: String) -> AudioStreamOggVorbis:
	var path := FILES+file+".ogg"
	return load(path) as AudioStreamOggVorbis if ResourceLoader.exists(path) else null


func start(sound) -> void:
	_sound = sound
	_sound_step = sound.is_processing()
	_headless = DisplayServer.get_name()=="headless"
	music = _channel("Music")
	music.stream = _stream("counter")
	if music.stream:
		music.stream.loop = true
		music.volume_db = -58.
	for i in PLAYER_COUNT:
		channels.append(_channel("SFX"))
	for row: Array in CUES.values():
		if not clips.has(row[0]):
			clips[row[0]] = _stream(row[0])


func step(delta: float, state: String) -> void:
	if paused:
		return
	var dt := clampf(delta,.0,.25)
	_voice_left = maxf(.0,_voice_left-dt)
	_mix = move_toward(_mix,.0,dt*10.)
	for key: String in _cooldowns:
		_cooldowns[key] = maxf(.0,float(_cooldowns[key])-dt)
	if music.stream:
		var db := -15.4-_mix
		if state in ["printing","down"]:
			db -= 5.
		if _voice_left>.0:
			db = minf(db,-24.)
		if not _sound.score_on:
			db = -69.
		music.volume_db = move_toward(music.volume_db,db,dt*(52. if db>music.volume_db else 121.))
		if _sound.score_on and not music.playing and not _headless:
			music.play()
		elif not _sound.score_on and music.volume_db < -65.:
			music.stop()


func hold(value: bool) -> void:
	if paused==value:
		return
	paused = value
	music.stream_paused = value
	for player in channels:
		player.stream_paused = value
	_sound.groups.Voice.stream_paused = value
	_sound.set_process(false if value else _sound_step)


func stop() -> void:
	hold(false)
	music.stop()
	_sound.hush()
	for player in channels:
		player.stop()


func hush() -> void:
	_sound.hush()
	_voice_left = .0
	_voice = ""


func say(id: String, face: Node3D) -> Dictionary:
	if _voice_left>.03 and id in ["ticket","cart","charge","bounce"]:
		return {}
	var line := "dept_"+id
	var clip: Dictionary = LINES.get(line,{})
	if not clip.is_empty():
		_voice_left = _sound.dialogue(line,face,"angry" if id in ["charge","cart","case"] else "curious")
		_voice = id
	return clip


func react(ev: Dictionary) -> void:
	if paused or not CUES.has(ev.kind):
		return
	var cue: Array = CUES[ev.kind]
	var key: String = cue[0]
	if not clips[key] or _cooldowns.get(key,.0)>.0:
		return
	_cooldowns[key] = cue[3]
	var rate := float(cue[2])
	match str(ev.kind):
		"clap","wind":
			rate *= 1.04-.102*float(ev.value)
		"bill":
			rate *= pow(2.,float(ev.value)/6.)
		"warning":
			rate = .84 if ev.value>1. else 1.21
		"stamp","confetti":
			_mix = 6.
	var player := channels[_last]
	_last = (_last+1)%channels.size()
	player.stream = clips[key]
	player.pitch_scale = rate*(1.+.023*sin(played*5.3))
	player.volume_db = float(cue[1])-(2.6 if _voice_left>.0 else .0)
	if not _headless:
		player.play()
	played += 1
