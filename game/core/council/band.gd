extends "res://core/collectors/track.gd"

# Scene-owned music and sound. Voice triggers use the same lip curves,
# volume buses and live pause contract as dialogue out on the street.
const PATH := "res://core/council/audio/"
const SCORE := {"chair":"ribbon","roofs":"ribbon","flash":"bulletin","race":"committee","shift":"bulletin","square":"mandate"}
const STAGE := {
	"cast":["flip",-14.,1.107,.126],"gate":["chime",-11.,1.,.184],"spill":["bump",-9.,.918,.304],
	"miss":["spring",-14.,.78,.276],"home":["pay",-10.,1.,.212],"private":["pay",-11.,.794,.212],
	"shutter":["shutter",-9.,1.,.366],"jump":["spring",-12.,1.077,.148],"land":["bump",-11.,1.174,.204],
	"archive":["shuffle",-11.,1.,.351],"boost":["flip",-11.,.813,.17],
	"wave":["horn",-14.,1.256,.38],"caller":["shuffle",-15.,1.218,.949],
	"stamp":["seal",-8.,.897,.104],"mic":["phone",-11.,1.37,.679],"key":["chime",-9.,1.31,.363],
	"passed":["cheer",-11.,1.091,1.07],"decision":["seal",-10.,.82,.321],
	"win":["fanfare",-12.,1.,1.],"lost":["spring",-9.,.662,.447]
}
const BEDS := {"chair":"roll","roofs":"rain","race":"roll","shift":"gear","square":"square"}
const UNIQUE := ["shutter","fanfare","cheer"]
var bed: AudioStreamPlayer
var board := ""
var line_log := []
var last_effect := ""
var held_time := .0
var stress := .0


func _asset(key: String, looping := false) -> AudioStreamOggVorbis:
	var file := PATH+key+".ogg"
	if not ResourceLoader.exists(file):
		return null
	var sample := load(file) as AudioStreamOggVorbis
	if sample and looping:
		sample.loop = true
	return sample


func start_board(sound, key: String) -> void:
	board = key
	_sound = sound
	_sound_step = sound.is_processing()
	_headless = DisplayServer.get_name()=="headless"
	music = _channel("Music")
	music.stream = _asset(SCORE[key],true)
	music.volume_db = -58.
	bed = _channel("SFX")
	if BEDS.has(key):
		bed.stream = _asset(BEDS[key],true)
		if bed.stream and not _headless:
			bed.volume_db = -54.
			bed.play()
	for i in PLAYER_COUNT:
		channels.append(_channel("SFX"))
	for row: Array in STAGE.values():
		if not clips.has(row[0]):
			clips[row[0]] = _asset(row[0]) if row[0] in UNIQUE else _stream(row[0])


func hold(value: bool) -> void:
	super.hold(value)
	bed.stream_paused = value


func stop() -> void:
	super.stop()
	bed.stop()


func cue(ev: Dictionary) -> void:
	if paused or not STAGE.has(ev.kind):
		return
	var row: Array = STAGE[ev.kind]
	var id := str(row[0])
	if not clips[id] or _cooldowns.get(id,.0)>.0:
		return
	_cooldowns[id] = row[3]
	var output := channels[_last]
	_last = (_last+1)%channels.size()
	output.stream = clips[id]
	var accent := pow(2.,float(played%5)*.05) if ev.kind=="gate" else 1.
	output.pitch_scale = float(row[2])*(1.+.039*sin(played*1.27))*accent
	output.volume_db = float(row[1])-(3.6 if _voice_left>.0 else .0)
	if ev.kind in ["stamp","win","lost","passed"]:
		_mix = 7.
	if not _headless:
		output.play()
	played += 1
	last_effect = id


func say(id: String, face: Node3D) -> Dictionary:
	if _voice_left>.08 and id in ["taxi","tv","tv_m","ride","ride_f","shift","ring","mom","loan","ticket","olya","snitch","guardtv","patrol","cargo","cargo_f","wages","wages_f","ruler","spin","crane","stop"]:
		return {}
	var nameplate := id if id=="road_boss" else "hall_"+id
	var clip: Dictionary = LINES.get(nameplate,{})
	if not clip.is_empty():
		var upset := id in ["road_boss","name","key","tv","tv_m","fake","mom","patrol","guardtv","loan","snitch","wages","wages_f"]
		_voice_left = _sound.dialogue(nameplate,face,"anger" if upset else "curious")
		_voice = id
		line_log.append(nameplate)
	return clip


func mix_board(dt: float, run) -> void:
	step(dt,run.state)
	if not bed.stream or paused:
		return
	var target := -21.
	var pitch := 1.
	match board:
		"chair","race":
			var velocity: float = run.act.forward if board=="chair" else run.act.velocity
			var speed := clampf(velocity/7.,.0,1.)
			pitch = .631+.623*speed
			target = lerpf(-52.,-19.,speed) if run.state=="live" else -57.
		"shift":
			target = -29.+minf(1.,absf(run.act.turn_speed)/4.)*12.
			pitch = .77+minf(1.,absf(run.act.turn_speed)/4.)*.627
		"square":
			target = -22.+minf(1.,float(run.act.wave)*.361)*3.
	if _voice_left>.0:
		target -= 6.
	bed.volume_db = move_toward(bed.volume_db,target,dt*76.)
	bed.pitch_scale = move_toward(bed.pitch_scale,pitch,dt*2.7)

