extends Node

## Soft transients, two original radio arrangements and a low room tone.
## The existing voice bus and lip cues stay in charge of dialogue.
const DIRECTORY := "res://core/neighbors/audio/"
const LINES := preload("res://audio/drama.gd").LINES
const KEYS := [1.,1.189207,1.498307]
const CUES := {
	"visit":["hinge",-17.,.908,.5],"exit":["hinge",-17.,1.,.5],
	"hinge":["hinge",-14.,1.,.36],"tap":["knock",-9.,1.,.107],
	"bang":["bang",-7.,.968,.128],"foot":["step",-17.,1.,.109],
	"weight":["clatter",-13.,1.,.248],"lift":["slide",-15.,.946,.375],
	"restored":["heavy",-13.,.923,.322],"stairs":["slide",-21.,1.,.52],
	"steps":["heavy",-17.,.841,.409],"stumble":["clatter",-11.,.91,.398],
	"take":["clink",-16.,1.,.318],"bowl":["clink",-17.,1.13,.463],
	"hiss":["hiss",-23.,.935,.69],"purr":["meow",-13.,1.,1.],
	"clear":["win",-13.,1.,.458],"cash":["spark",-15.,1.063,.215],
	"drip":["drip",-20.,1.,.429],"miss":["miss",-15.,.97,.212],
	"hit":["note",-11.,1.,.112],"tuned":["spark",-16.,1.12,.24],
	"favor":["clink",-17.,.88,.193],"throw":["paper",-17.,.963,.171],
	"level":["spark",-19.,.87,.324],"cancel":["slide",-20.,1.056,.477],
	"arming":["paper",-22.,.783,.452],"alarm":["alarm",-12.,.979,.7],
	"quiet":["slide",-23.,.88,.585],"point":["clink",-24.,.914,.419]
}
var played := 0
var speech := 0
var paused := false
var music: AudioStreamPlayer
var air: AudioStreamPlayer
var channels: Array[AudioStreamPlayer] = []
var samples := {}
var _sound
var _started := false
var _headless := false
var _enabled := true
var _left := .0
var _gaps := {}
var _last := 0
var _bpm := 0
var _night := false
var _beat := -1
var _next_words := {}


func _load(id: String) -> AudioStreamOggVorbis:
	var file := DIRECTORY+id+".ogg"
	if not samples.has(id):
		samples[id] = load(file) if ResourceLoader.exists(file) else null
	return samples[id]


func _channel(bus: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus if AudioServer.get_bus_index(bus)>=0 else "Master"
	add_child(player)
	return player


func _bed(slot: AudioStreamPlayer,id: String) -> void:
	slot.stream = _load(id)
	if slot.stream:
		slot.stream.loop = true
		slot.volume_db = -67.
		if not _headless:
			slot.play()


func start(sound,night: bool) -> void:
	_sound = sound
	_enabled = sound.is_processing()
	_headless = DisplayServer.get_name()=="headless"
	_night = night
	music = _channel("Music")
	air = _channel("Ambience")
	_bed(air,"room")
	_bed(music,"evening" if night else "radio")
	for i in 8:
		channels.append(_channel("SFX"))
	for data: Array in CUES.values():
		_load(data[0])
	_load("water")
	_started = true


func step(dt: float,run) -> void:
	if paused or not _started:
		return
	_left = maxf(.0,_left-dt)
	for k: String in _gaps:
		_gaps[k] = maxf(.0,_gaps[k]-dt)
	var in_music: bool = run!=null and run.favor!=null and run.favor.kind in ["pick","disc"]
	var tv: bool = run!=null and run.heavy()
	var music_db := -29. if run==null or run.room()<0 else -23.
	if _night:
		music_db -= 2.8
	if in_music or tv:
		music_db -= 7.
	if _left>.0:
		music_db -= 6.
	if not _sound.score_on:
		music_db = -72.
	if run and _night!=(run.darkness>.57):
		_night = run.darkness>.57
		_bed(music,"evening" if _night else "radio")
	if music.stream:
		music.volume_db = move_toward(music.volume_db,music_db,dt*(47. if music_db>music.volume_db else 112.))
		if _sound.score_on and not music.playing and not _headless:
			music.play()
		elif not _sound.score_on and music.volume_db< -65.:
			music.stop()
	if air.stream:
		air.volume_db = move_toward(air.volume_db,-34. if _left>.0 else -28.,dt*44.)
	if in_music:
		var beat := int(run.favor.count)+int(run.favor.misses)
		if beat!=_beat and run.favor.pulse>-.449 and not run.favor.played:
			_beat = beat
			_play("note",-24.,KEYS[run.favor.lane]*.5)
	else:
		_beat = -1


func hold(value: bool) -> void:
	if paused==value or not _started:
		return
	paused = value
	music.stream_paused = value
	air.stream_paused = value
	for channel: AudioStreamPlayer in channels:
		channel.stream_paused = value
	_sound.groups.Voice.stream_paused = value
	_sound.set_process(false if value else _enabled)


func stop() -> void:
	if not _started:
		return
	hold(false)
	music.stop()
	air.stop()
	_sound.hush()
	for channel: AudioStreamPlayer in channels:
		channel.stop()
	_started = false


func say(id: String,actor: Node3D) -> Dictionary:
	if paused or (_left>.22 and id in ["who","who_m","again","again_m","thanks","thanks_m"]):
		return {}
	var key := "porch_"+id
	var line: Dictionary = LINES.get(key,{})
	if line.is_empty():
		return {}
	var expression := "curious"
	if id in ["quiet","quiet_m","thief","rattle","money"]:
		expression = "anger"
	elif id in ["thanks","thanks_m","clear","great","hello","cheers"]:
		expression = "kind"
	if _left>.0:
		_sound.hush()
	_left = _sound.dialogue(key,actor,expression)
	speech += 1
	return line


func _play(sample: String,volume: float,rate: float) -> void:
	if not samples.get(sample):
		return
	var channel: AudioStreamPlayer = channels[_last]
	_last = (_last+1)%channels.size()
	channel.stream = samples[sample]
	channel.pitch_scale = rate
	channel.volume_db = volume-(3.23 if _left>.0 else .0)
	if not _headless:
		channel.play()
	played += 1


func react(ev: Dictionary) -> void:
	if paused or not CUES.has(ev.kind) or _gaps.get(ev.kind,.0)>.0:
		return
	var cue: Array = CUES[ev.kind]
	var rate: float = cue[2]
	var file: String = cue[0]
	var volume: float = cue[1]
	_gaps[ev.kind] = cue[3]
	match str(ev.kind):
		"foot":
			if ev.heavy:
				file = "heavy"
				volume += 1.
			if ev.stairs:
				rate *= .87
		"take":
			if ev.item=="post":
				file = "paper"
		"hit":
			if ev.mode=="leak":
				file = "water"
				volume -= 4.
			rate *= KEYS[ev.lane]
	if ev.kind not in ["hit","clear","cash","tuned"]:
		rate *= 1.+.025*sin(played*4.712)
	_play(file,volume,rate)

