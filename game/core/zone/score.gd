extends Node
## Courtyard waltz in three. The kitchen plays a separate four-beat
## arrangement at the tempo used by the physical percussion game.
const Drama:=preload("res://audio/drama.gd")
const Story:=preload("story.gd")
const ROOT:="res://core/zone/audio/"
const EFFECTS:={
	"dish":["spoon",-16.,.81],"rustle":["paper",-16.,1.04],"clip":["wood",-14.,.815],
	"letter":["paper",-12.,.896],"spill":["water",-17.,1.],"select":["tick",-17.,.83],
	"step":["shoe",-21.,1.],"seal":["seal",-10.,1.],"wood":["wood",-10.,.936],
	"bounce":["bounce",-11.,.96],"smash":["wood",-9.,.718],"point":["yes",-12.,1.],
	"pair":["yes",-14.,1.],"drop":["no",-16.,1.],"gate":["bell",-10.,.812],
	"spoon":["spoon",-9.,1.],"tick":["tick",-11.,1.],"brush":["tick",-19.,.72]
}
var last:=""
var caption:=""
var _spoken:=.0
var _sound
var _song:AudioStreamPlayer
var _duet:AudioStreamPlayer
var _pool:Array[AudioStreamPlayer]=[]
var _cursor:=0
var _effects:Dictionary={}
var _enabled:=false
var _variation:=0
var _playing:=false
var _hold:=false
var _owner_voice:=false


func _source(id:String,loop:bool) -> AudioStreamOggVorbis:
	var path:=ROOT+id+".ogg"
	if not ResourceLoader.exists(path):
		return null
	var audio:=load(path) as AudioStreamOggVorbis
	if audio and audio.loop!=loop:
		audio=audio.duplicate() as AudioStreamOggVorbis
		audio.loop=loop
	return audio


func _player(bus:String="SFX") -> AudioStreamPlayer:
	var p:=AudioStreamPlayer.new()
	p.bus=bus if AudioServer.get_bus_index(bus)>=0 else "Master"
	add_child(p)
	return p


func setup(host) -> void:
	name="BrodChamberOrchestra"
	_sound=host.get("sound")
	_enabled=not bool(host.get("muted")) and DisplayServer.get_name()!="headless"
	if not _enabled:
		return
	for family:String in EFFECTS:
		var id:String=EFFECTS[family][0]
		if not _effects.has(id):
			_effects[id]=_source(id,false)
	for i in 7:
		_pool.append(_player())
	_song=_player("Music")
	_song.stream=_source("yard",true)
	_song.volume_db=-49.
	if _song.stream:
		_song.play()
	_duet=_player("Music")
	_duet.volume_db=-24.
	_duet.stream=_source("kitchen",true)


func cue(effect:String) -> void:
	if not _enabled or _hold or effect not in EFFECTS:
		return
	var row:Array=EFFECTS[effect]
	if not _effects.has(row[0]) or not _effects[row[0]]:
		return
	var source:=_pool[_cursor]
	_cursor=(_cursor+1)%_pool.size()
	_variation=(_variation+7)%13
	source.stream=_effects[row[0]]
	source.volume_db=row[1]-(3.13 if _spoken>.0 else .0)
	source.pitch_scale=row[2]*(1.+.008*(_variation-6) if effect in ["spoon","step","wood","spill","clip"] else 1.)
	source.play()


func hush() -> void:
	if _owner_voice and is_instance_valid(_sound) and _sound.has_method("hush"):
		_sound.hush()
	_owner_voice=false
	_spoken=.0
	caption=""


func voice(id:String,actor:Node3D) -> void:
	hush()
	if id=="":
		return
	last=id
	var info:Dictionary=Drama.LINES.get(id,{})
	caption=str(info.get("line",Story.LINE.get(id,"")))
	_spoken=maxf(1.44,float(info.get("seconds",2.91))+.141)
	var mood:="kind" if id in ["zone_home","zone_extra","zone_hit","zone_pair","zone_top","zone_free"] else "curious"
	if _enabled and is_instance_valid(_sound) and _sound.has_method("dialogue") and not info.is_empty():
		_sound.dialogue(id,actor,mood)
		_owner_voice=true
	elif is_instance_valid(actor) and actor.has_method("speaking"):
		actor.call("speaking",_spoken,mood)


func hold(on:bool) -> void:
	_hold=on
	if not _enabled:
		return
	for player:AudioStreamPlayer in get_children():
		player.stream_paused=on
	if _owner_voice and is_instance_valid(_sound) and _sound.get("groups") is Dictionary and _sound.groups.has("Voice"):
		_sound.groups.Voice.stream_paused=on


func advance(ch,dt:float) -> void:
	if _hold:
		return
	_spoken=maxf(.0,_spoken-dt)
	if _spoken<=.0:
		caption=""
	if not _enabled:
		return
	var music:bool=not is_instance_valid(_sound) or _sound.get("score_on")!=false
	var duet:bool=ch.mode=="beat"
	var lively:bool=ch.mode in ["crown","table","tray"]
	var level:=-17.7 if lively else -14.8 if ch.mode in ["closing","result"] else -19.6
	if _spoken>.0:
		level-=8.71
	if duet or not music:
		level=-68.
	_song.volume_db=lerpf(_song.volume_db,level,1.-exp(-dt*7.18))
	_song.pitch_scale=lerpf(_song.pitch_scale,1.085 if lively else 1.,1.-exp(-dt*1.972))
	if duet and not _playing and _duet.stream:
		_duet.play(fposmod(ch.action.clock,_duet.stream.get_length()))
		_playing=true
	if not duet and _playing:
		_duet.stop()
		_playing=false
	if duet:
		_duet.volume_db=-18. if music else -70.


func retire() -> void:
	hold(false)
	hush()
	for player:AudioStreamPlayer in get_children():
		player.stop()
		player.stream=null
	_effects.clear()
	_sound=null

