extends Node

# Dedicated mixer for «Тормоза потом». No bus, radio or master preferences
# are changed here. Each instance owns and retires its players.
const BASE := "res://audio/market/"
const TRACKS := ["orchard", "fair", "pier"]
const BEDS := ["tyres", "basket", "wind", "brake", "skid"]
const MUTE := -69.
const VOICES := 9
# Level in dB, maximum pitch jitter, music duck in dB, retrigger delay.
const EVENTS := {
	"count": [-12.,.0,1.8,.16],
	"go": [-10.,.0,4.8,.32],
	"coin": [-12.8,.0,1.8,.047],
	"loss": [-9.,.057,4.4,.16],
	"jump": [-12.,.066,2.4,.145],
	"land": [-9.,.09,1.2,.11],
	"crash": [-9.,.071,5.4,.21],
	"drift": [-14.,.046,1.8,.28],
	"boost": [-12.,.04,2.6,.29],
	"finish": [-10.,.0,6.4,.43],
	"fanfare": [-10.,.0,12.,1.2],
	"splash": [-10.,.076,3.8,.22],
}
var music: AudioStreamPlayer
var beds := {}
var channels: Array[AudioStreamPlayer] = []
var track := -1
var paused := false
var _owner
var _voices := {}
var _cooldown := {}
var _choice := 0
var _duck := .0
var _hold_duck := .0
var _combo := .0
var _streak := 0
var _landing := .0
var _speed := .0
var _slip := .0
var _boost := .0
var _stress := .0
var _brake := .0
var _ground := 1.
var _noise := RandomNumberGenerator.new()
var _last_step := -1


func _player(bus: String) -> AudioStreamPlayer:
	var node := AudioStreamPlayer.new()
	node.bus = bus if AudioServer.get_bus_index(bus)>=0 else "Master"
	node.volume_db = MUTE
	add_child(node)
	return node


func _clip(id: String, repeat: bool) -> AudioStreamOggVorbis:
	var file := BASE + id + ".ogg"
	if not ResourceLoader.exists(file):
		return null
	var clip := load(file) as AudioStreamOggVorbis
	if clip != null:
		clip.loop = repeat
	return clip


func start(game, id: int) -> void:
	stop()
	_owner = game
	track = clampi(id,0,TRACKS.size()-1)
	if not is_instance_valid(music):
		music = _player("Music")
		for key: String in BEDS:
			beds[key] = _player("Ambience" if key=="wind" else "SFX")
		for i in VOICES:
			channels.append(_player("SFX"))
	music.stream = _clip(TRACKS[track],true)
	for key: String in BEDS:
		beds[key].stream = _clip(key,true)
	for key: String in EVENTS:
		_voices[key] = _clip(key,false)
	_last_step = Engine.get_process_frames()
	set_process(true)
	_mix(.016)


func _process(dt: float) -> void:
	# Countdown and results can stay on screen without a physics step.
	if Engine.get_process_frames() > _last_step+1:
		_mix(dt)


func step(dt: float, speed: float, slip: float, grounded: bool, boost: float, brake: float, stress: float) -> void:
	if track<0 or paused:
		return
	_last_step = Engine.get_process_frames()
	_speed = clampf(absf(speed)/22.,0.,1.)
	_slip = clampf(absf(slip),0.,1.)
	_boost = clampf(boost,0.,1.)
	_stress = clampf(stress,0.,1.)
	_brake = clampf(brake,0.,1.)
	_ground = 1. if grounded else .0
	_mix(dt)


func _mix(dt: float) -> void:
	if paused or track<0:
		return
	var t := clampf(dt,.0,.16)
	_hold_duck = maxf(.0,_hold_duck-t)
	_combo = maxf(.0,_combo-t)
	if _hold_duck <= .0:
		_duck = move_toward(_duck,.0,t*10.)
	_landing = move_toward(_landing,.0,t*2.55)
	for id: String in _cooldown:
		_cooldown[id] = maxf(.0,float(_cooldown[id])-t)
	var enabled := is_instance_valid(_owner) and is_instance_valid(_owner.sound) and bool(_owner.sound.score_on)
	_tone(music,t,1. if enabled else .0,-14.4-_duck,1.,true)
	var v := _speed
	var rumble := smoothstep(.012,.43,v)
	var roll := _ground*rumble
	var clank := roll*(.31+.24*v+.55*_stress) + .59*_landing
	var drag := _ground*smoothstep(.03,.29,v)
	var air := smoothstep(.07,1.,v) * (1.+.31*_boost+.26*(1.-_ground))
	_tone(beds.tyres,t,roll*(.57+.43*v),-19.3,.54+v*1.13)
	_tone(beds.basket,t,clank,-21.4,.75+.49*v+.15*_stress)
	_tone(beds.wind,t,air,-20.9,.73+.53*v+.17*_boost)
	_tone(beds.brake,t,_brake*drag,-19.4,.69+.54*v)
	_tone(beds.skid,t,_slip*drag,-18.8,.81+.36*v+.18*_slip)


func _tone(node: AudioStreamPlayer, dt: float, amount: float, db: float, pitch: float, score := false) -> void:
	if not node.stream:
		return
	var goal := db + linear_to_db(clampf(amount,.001,1.))
	var target := maxf(MUTE,goal)
	var rise := 88. if score else 351.
	node.volume_db = move_toward(node.volume_db,target,dt*rise)
	node.pitch_scale = lerpf(node.pitch_scale,pitch,1.-exp(-dt*14.))
	if DisplayServer.get_name()=="headless":
		return
	if amount>.002 and not node.playing:
		node.play()
	elif amount<=.002 and node.volume_db < -65.:
		node.stop()


func event(id: String, level: float=1.) -> void:
	if paused or track<0 or level<=.0 or not EVENTS.has(id) or not _voices.get(id):
		return
	if float(_cooldown.get(id,0.))>.0:
		return
	var profile: Array = EVENTS[id]
	var strength := clampf(level,.0,1.)
	_cooldown[id] = float(profile[3])
	var pitch := 1.+_noise.randf_range(-float(profile[1]),float(profile[1]))
	if id=="coin":
		_streak = (_streak+1)%4 if _combo>.0 else 0
		_combo = .63
		pitch = pow(2.,[.0,2.,5.,7.][_streak]/12.)
	if id in ["land","crash"]:
		_landing = strength
	if id in ["finish","fanfare"]:
		_hold_duck = maxf(_hold_duck,.55 if id=="finish" else 1.68)
		_speed = .0
		_ground = .0
	_duck = maxf(_duck,float(profile[2])*strength)
	var node := _channel()
	node.stream = _voices[id]
	node.volume_db = float(profile[0]) + linear_to_db(.24+.76*strength)
	node.pitch_scale = pitch
	if DisplayServer.get_name()!="headless":
		node.play()


func _channel() -> AudioStreamPlayer:
	for i in channels.size():
		_choice = (_choice+1)%channels.size()
		if not channels[_choice].playing:
			break
	return channels[_choice]


func hold(value: bool) -> void:
	if track<0 or value==paused:
		return
	paused = value
	set_process(not paused)
	for node: AudioStreamPlayer in [music]+beds.values()+channels:
		if node.playing or node.stream_paused:
			node.stream_paused = value


func stop() -> void:
	set_process(false)
	if is_instance_valid(music):
		for node: AudioStreamPlayer in [music]+beds.values()+channels:
			node.stream_paused = false
			node.stop()
			node.stream = null
			node.volume_db = MUTE
			node.pitch_scale = 1.
	track = -1
	paused = false
	_owner = null
	_voices.clear()
	_cooldown.clear()
	_choice = 0
	_duck = .0
	_hold_duck = .0
	_combo = .0
	_streak = 0
	_landing = .0
	_speed = .0
	_slip = .0
	_boost = .0
	_stress = .0
	_brake = .0
	_ground = 1.


func _exit_tree() -> void:
	stop()
