extends Node
## Original syncopated score, motor and two-tone patrol loop. Shared radio
## and campaign audio settings are read but never overwritten.
const Race:=preload("race.gd")
const Drama:=preload("res://audio/drama.gd")
const CUSTOM:="res://core/pursuit/audio/"
const MARKET:="res://audio/market/"
const BEDS:={"after_rain":"Music","ignition":"SFX","patrol":"SFX","tyres":"SFX","wind":"Ambience","skid":"SFX"}
const EFFECTS:={
	"count":["count",-19.], "start":["go",-16.], "hit":["crash",-15.],
	"crate":["land",-17.], "drift":["drift",-16.], "boost":["boost",-16.],
	"signal":["coin",-17.], "spray":["splash",-20.], "won":["fanfare",-15.],
	"lost":["loss",-16.], "check":["finish",-19.], "horn":["brod_horn",-13.]
}
const MUTE:=-70.
var subtitle:=""
var last_line:=""
var _game
var _beds:Dictionary={}
var _channels:Array[AudioStreamPlayer]=[]
var _index:=0
var _voices:Dictionary={}
var _pending:=""
var _spoken:=.0
var _turned:=.0
var _muted:=false
var _ready_now:=false


func setup(game) -> void:
	_game=game
	name="PursuitSound"
	_muted=game.muted
	if DisplayServer.get_name()=="headless" or _muted:
		return
	for id:String in BEDS:
		var path:=CUSTOM if id in ["after_rain","ignition","patrol"] else MARKET
		var clip:=_clip(path+id+".ogg",true)
		if not clip:
			continue
		var bed:=_player(BEDS[id])
		bed.stream=clip
		bed.play()
		_beds[id]=bed
	for command:String in EFFECTS:
		var entry:Array=EFFECTS[command]
		var path:=MARKET if command!="horn" else "res://audio/clips/"
		_voices[command]=_clip(path+str(entry[0])+".ogg",false)
	for i in 7:
		_channels.push_back(_player("SFX"))
	_ready_now=true


func _clip(path:String,repeat:bool) -> AudioStreamOggVorbis:
	if not ResourceLoader.exists(path):
		return null
	var source:=load(path) as AudioStreamOggVorbis
	if source and source.loop!=repeat:
		source=source.duplicate() as AudioStreamOggVorbis
		source.loop=repeat
	return source


func _player(bus:String) -> AudioStreamPlayer:
	var player:=AudioStreamPlayer.new()
	player.bus=bus if AudioServer.get_bus_index(bus)>=0 else "Master"
	player.volume_db=MUTE
	add_child(player)
	return player


func say(id:String,interrupt:bool=false) -> void:
	if _spoken>.121 and not interrupt:
		_pending=id
		return
	_pending=""
	var data:Dictionary=Drama.LINES.get(id,{})
	subtitle=str(data.get("line",""))
	_spoken=maxf(1.712,float(data.get("seconds",.0))+.13)
	last_line=id
	if _ready_now and not data.is_empty():
		_game.sound.dialogue(id,null)


func cue(id:String) -> void:
	if not _ready_now or not _voices.get(id):
		return
	var voice:=_channels[_index]
	_index=(_index+1)%_channels.size()
	voice.stream=_voices[id]
	voice.volume_db=float(EFFECTS[id][1])-(2.85 if _spoken>.0 else .0)
	voice.pitch_scale=1.12 if id=="check" else .96 if id=="horn" else 1.
	voice.play()


func hold(on:bool) -> void:
	for child:AudioStreamPlayer in get_children():
		child.stream_paused=on
	if _ready_now and is_instance_valid(_game.sound) and _game.sound.groups.has("Voice"):
		_game.sound.groups.Voice.stream_paused=on


func reset() -> void:
	hold(false)
	for child in _channels:
		child.stop()
	if _ready_now:
		_game.sound.hush()
	subtitle=""
	last_line=""
	_pending=""
	_spoken=.0
	_turned=.0


func retire() -> void:
	hold(false)
	for child:AudioStreamPlayer in get_children():
		child.stop()
	_game=null


func step(race:Race,mode:String,dt:float) -> void:
	_spoken=maxf(.0,_spoken-dt)
	if _spoken==.0:
		subtitle=""
		if _pending!="":
			say(_pending)
	if not _ready_now:
		return
	var live:=mode in ["running","countdown"]
	var ready:=mode=="ready"
	var speed:=absf(race.hero.speed)
	var ratio:=clampf(speed/race.hero.vmax,.0,1.)
	var rpm:=ratio*.512+minf(1.,fmod(speed,5.69)/5.69)*.696
	var desired:=.779+rpm if live else .684
	_turned=lerpf(_turned,desired,1.-exp(-dt*7.4))
	var duck:=6.2 if _spoken>.0 else .0
	var near:=1.-smoothstep(5.7,23.,race.gap)
	_mix("after_rain",-19.-duck-(-1.1 if live else 2.1) if _game.sound.score_on else MUTE,1.,dt)
	_mix("ignition",-27.+ratio*5.8-duck*.523 if live or ready else MUTE,maxf(.548,_turned),dt)
	_mix("patrol",-38.+near*11.25-duck if live else MUTE,.968+.059*near,dt)
	_mix("tyres",-38.+ratio*15.-duck*.439 if live else MUTE,.794+ratio*.53,dt)
	_mix("wind",-45.+ratio*19.-duck if live else MUTE,.742+ratio*.59,dt)
	_mix("skid",-42.+race.hero.skid*23.-duck*.45 if race.hero.skid>.091 and live else MUTE,.829+ratio*.21,dt)


func _mix(id:String,db:float,pitch:float,dt:float) -> void:
	var channel:=_beds.get(id) as AudioStreamPlayer
	if not channel:
		return
	channel.volume_db=lerpf(channel.volume_db,db,1.-exp(-dt*10.5))
	channel.pitch_scale=pitch

