extends Node

## A sixteen-bar reed and nylon-string arrangement, a separate wheel loop,
## and small foley cues. The shared voice player retains its normal lip sync.
const Drama:=preload("res://audio/drama.gd")
const ROOT:="res://core/minibus/audio/"
const CUE:={
	"door":["door",-16.,1.],"brake":["door",-15.,.847],
	"click":["clip",-18.,1.11],"clip":["card",-18.,1.],"step":["wood",-23.,.65],
	"wood":["wood",-17.,.83],"spill":["wood",-14.,.72],"ding":["bell",-19.,1.08],
	"punch":["clip",-13.,1.],"miss":["clip",-15.,.742],"wrong":["bark",-20.,1.41],
	"shutter":["shutter",-17.,.978],"photo":["shutter",-12.,1.],
	"alarm":["bark",-11.,1.18],"croak":["pocket",-13.,1.163],"sprout":["pocket",-15.,.822],
	"coin":["coin",-15.,1.],"bonk":["puff",-11.,.822],"puff":["puff",-10.,1.09],
	"solve":["tune",-16.,1.],"swish":["wind",-17.,.966],
	"note1":["do",-12.,1.],"note2":["mi",-12.,1.],"note3":["sol",-12.,1.],
	"hint1":["do",-21.,.5],"hint2":["mi",-21.,.5],"hint3":["sol",-21.,.5]
}
var caption:=""
var last:=""
var produced:=0
var _enabled:=false
var _paused:=false
var _voices
var _clock:=.0
var _fx:={}
var _group:Array[AudioStreamPlayer]=[]
var _route:AudioStreamPlayer
var _wheels:AudioStreamPlayer
var _owned:=false
var _variation:=0
var _index:=0


func _get_stream(key:String,loop:bool)->AudioStreamOggVorbis:
	var path:=ROOT+key+".ogg"
	if not ResourceLoader.exists(path):
		return null
	var song:=load(path) as AudioStreamOggVorbis
	if song and song.loop!=loop:
		song=song.duplicate() as AudioStreamOggVorbis
		song.loop=loop
	return song


func _add_player(group:String)->AudioStreamPlayer:
	var p:=AudioStreamPlayer.new()
	p.bus=group if AudioServer.get_bus_index(group)>=0 else "Master"
	add_child(p)
	return p


func setup(host)->void:
	name="TwoStopTango"
	_voices=host.get("sound")
	_enabled=DisplayServer.get_name()!="headless" and not bool(host.get("muted"))
	if not _enabled:
		return
	_route=_add_player("Music")
	_wheels=_add_player("Ambience")
	for source:Array in CUE.values():
		var clip:String=source[0]
		if not _fx.has(clip):
			_fx[clip]=_get_stream(clip,false)
	for i in 6:
		_group.append(_add_player("SFX"))
	_route.stream=_get_stream("route",true)
	_wheels.stream=_get_stream("rattle",true)
	for loop in [_route,_wheels]:
		loop.volume_db=-51.
		if loop.stream:
			loop.play()


func voice(key:String,actor:Node3D)->void:
	hush()
	last="minibus_"+key
	var line:Dictionary=Drama.LINES.get(last,{})
	caption=str(line.get("line",""))
	_clock=maxf(1.39,float(line.get("seconds",2.07))+.11)
	var face:="kind"
	if key in ["lost","report","call","call_m","dare","dare_f"]:
		face="angry"
	if key in ["intro","turn","nap","empty"]:
		face="curious"
	if _enabled and is_instance_valid(_voices) and _voices.has_method("dialogue") and not line.is_empty():
		_voices.dialogue(last,actor,face)
		_owned=true
	elif is_instance_valid(actor) and actor.has_method("speaking"):
		actor.call("speaking",_clock,face)


func cue(code:String)->void:
	if not CUE.has(code):
		return
	produced+=1
	if not _enabled or _paused:
		return
	var key:Array=CUE[code]
	var stream:AudioStreamOggVorbis=_fx.get(key[0])
	if not stream:
		return
	var p:=_group[_index]
	_index=(_index+1)%_group.size()
	p.stream=stream
	_variation=(_variation+5)%11
	p.pitch_scale=float(key[2])*(1.+.011*(_variation-5) if code in ["punch","clip","step","puff","croak","bonk"] else 1.)
	p.volume_db=float(key[1])-(3.74 if _clock>.0 else .0)
	p.play()


func tick(r,velocity:float,dt:float)->void:
	if _paused:
		return
	_clock=maxf(.0,_clock-dt)
	if _clock<=.0:
		caption=""
	if not _enabled:
		return
	var ensemble:bool=r.mode=="play" and r.view.kind=="song"
	var tune:bool=not is_instance_valid(_voices) or _voices.get("score_on")!=false
	var volume:=-22.884 if r.mode not in ["intro","exit","slip"] else -17.45
	if _clock>.0:
		volume-=8.452
	if not tune or ensemble:
		volume=-61.
	var k:=1.-exp(-dt*6.184)
	_route.volume_db=lerpf(_route.volume_db,volume,k)
	_wheels.volume_db=lerpf(_wheels.volume_db,-40.+clampf(velocity,.0,6.)*1.788,k)
	_wheels.pitch_scale=lerpf(_wheels.pitch_scale,.817+velocity*.048,k)


func hold(on:bool)->void:
	_paused=on
	if not _enabled:
		return
	for p:AudioStreamPlayer in get_children():
		p.stream_paused=on
	if _owned and is_instance_valid(_voices) and _voices.get("groups") is Dictionary and _voices.groups.has("Voice"):
		_voices.groups.Voice.stream_paused=on


func hush()->void:
	if _owned and is_instance_valid(_voices) and _voices.has_method("hush"):
		_voices.hush()
	_owned=false
	_clock=.0
	caption=""


func retire()->void:
	hold(false)
	hush()
	for p:AudioStreamPlayer in get_children():
		p.stop()
		p.stream=null
	_fx.clear()
	_group.clear()
	_voices=null
