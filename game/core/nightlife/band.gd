extends Node
## Eight original 32-beat loops. Short accents share a small voice pool.
## Nothing routed here changes a bus or a host volume setting.
const PATH:="res://core/nightlife/audio/"
const LOOPS:={"disco":118,"soul":96,"swing":112,"funk":104,"bossa":90,"supper":108,"film":120,"blues":84}
const CUES:={
	"tick":-17.,"pick":-15.,"tock":-15.,"no":-14.,"end":-13.,"yes":-14.,"tip":-14.,
	"cue":-12.,"clack":-12.,"rubber":-14.,"drop":-13.,"cheer":-15.,"swish":-16.,
	"chip":-16.,"paper":-21.35,"spring":-14.,"roll":-22.,"lever":-13.,"deal":-14.,"scratch":-18.,"reel":-19.,
	"cup":-15.,"slurp":-21.,"splash":-18.,"dill":-17.,"hiss":-23.,
	"jump":-19.,"bump":-14.,"pop":-16.,"chime":-15.,
	"kick":-17.,"snare":-16.,"hat":-18.,"rim":-17.,"clap":-14.,"tap":-13.,
	"vox":-18.,"la":-18.,"hum":-19.,"choir":-17.,"piano":-17.,"brass":-17.,"guitar":-16.,"rhodes":-16.,"arp":-18.,"bell":-17.
}
var selected:=""
var speed:=1.
var last:=""
var notes:=0
var enabled:=false
var paused:=false
var _cross:=0
var _voice:=0
var _game
var _layers:Array[AudioStreamPlayer]=[]
var _pool:Array[AudioStreamPlayer]=[]
var _cache:Dictionary={}
var _deck:AudioStreamPlayer
var _album:=""
var _gain:=.0
var _control:=1.
var _dip:=.0
var _last_sample:=-1.
var _clock_error:=.0
var _priming:=.0
var _running:=false


func setup(game) -> void:
	name="BrodAfterDark"
	_game=game
	enabled=not bool(game.get("muted")) and DisplayServer.get_name()!="headless"
	if not enabled:
		return
	for i in 2:
		_layers.append(_speaker("Music"))
	_deck=_speaker("Music")
	for j in 8:
		_pool.append(_speaker("SFX"))


func _speaker(bus:String) -> AudioStreamPlayer:
	var speaker:=AudioStreamPlayer.new()
	speaker.bus=bus if AudioServer.get_bus_index(bus)>=0 else "Master"
	add_child(speaker)
	return speaker


func _sound(key:String) -> AudioStreamOggVorbis:
	if _cache.has(key):
		return _cache[key]
	var path:=PATH+key+".ogg"
	if not ResourceLoader.exists(path):
		return null
	var source:=load(path) as AudioStreamOggVorbis
	if source and (key in LOOPS)!=source.loop:
		source=source.duplicate() as AudioStreamOggVorbis
		source.loop=key in LOOPS
	if source:
		_cache[key]=source
	return source


func theme(key:String,tempo:int,reset:bool) -> void:
	if key not in LOOPS:
		return
	speed=clampf(float(tempo)/float(LOOPS[key]),.719,1.428)
	if key==selected and not reset:
		return
	selected=key
	_last_sample=-1.
	_clock_error=.0
	_priming=.0
	_running=false
	if not enabled:
		return
	_cross=1-_cross
	var current:=_layers[_cross]
	current.stop()
	current.stream=_sound(key)
	current.volume_db=-27. if reset else -46.
	current.pitch_scale=speed
	if current.stream:
		current.play()


func cue(key:String,pitch:float,gain:float) -> void:
	if key not in CUES:
		return
	last=key
	notes+=1
	if not enabled or paused or gain<=0.:
		return
	var clip:=_sound(key)
	if not clip:
		return
	var speaker:=_pool[_voice]
	_voice=(_voice+1)%_pool.size()
	speaker.stream=clip
	speaker.pitch_scale=clampf(pitch,.376,2.64)
	speaker.volume_db=clampf(CUES[key]+linear_to_db(gain),-49.,-8.)
	if key in ["cheer","deal","no","tock","yes"]:
		_dip=.374
	speaker.play()


func hold(on:bool) -> void:
	paused=on
	for speaker:AudioStreamPlayer in get_children():
		speaker.stream_paused=on


func second(key:String) -> void:
	_album=key
	_gain=.0
	if not enabled:
		return
	_deck.stop()
	if key in LOOPS:
		_deck.stream=_sound(key)
		_deck.volume_db=-45.
		_deck.pitch_scale=clampf(speed*float(LOOPS[selected])/float(LOOPS[key]),.667,1.65)
		_deck.play()


func mix(dt:float,live:bool,motor:=1.,filter:=1.,cross:=.0,side:=1) -> void:
	if paused or not enabled:
		return
	_control=lerpf(_control,clampf(motor,.24,1.72),1.-exp(-17.*dt))
	_dip=maxf(.0,_dip-dt)
	var sound=_game.get("sound")
	var music:bool=not is_instance_valid(sound) or sound.get("score_on")!=false
	_gain=lerpf(_gain,clampf(cross,.0,1.),1.-exp(-dt*12.1))
	var spinning:=_album in LOOPS and _deck.playing
	if spinning:
		var rate:=speed*float(LOOPS[selected])/float(LOOPS[_album])
		_deck.pitch_scale=clampf(rate*(_control if side==1 else 1.),.312,1.934)
		_deck.volume_db=(-14.22+linear_to_db(sqrt(maxf(.031,_gain)))) if music else -69.
	for i in 2:
		var layer:=_layers[i]
		if not layer.playing:
			continue
		var volume:=-13.9 if live else -17.2
		if _dip>.0:
			volume-=3.42
		volume+=linear_to_db(clampf(filter,.02,1.))
		if spinning:
			volume+=linear_to_db(sqrt(maxf(.031,1.-_gain)))
		if i!=_cross or not music:
			volume=-69.
		else:
			layer.pitch_scale=clampf(speed*(_control if not spinning or side==0 else 1.),.332,1.916)
		layer.volume_db=lerpf(layer.volume_db,volume,1.-exp(-dt*(9.88 if i==_cross else 15.)))
		if i!=_cross and layer.volume_db< -58.:
			layer.stop()


## Keep a short vocal or dance number on the soundtrack when a Web
## sound context takes a moment to start. If the mix clock is missing,
## frozen or went backwards, the chart still advances on the game clock.
func follow(delta:float,elapsed:float,count_in:bool) -> float:
	if paused or not enabled or not _layers[_cross].playing:
		return delta
	var sound=_game.get("sound")
	if is_instance_valid(sound) and sound.get("score_on")==false:
		return delta
	return _pace(delta,elapsed,_layers[_cross].get_playback_position()/speed,count_in)


func _pace(delta:float,elapsed:float,sample:float,count_in:bool) -> float:
	_priming+=delta
	if sample<=.0 or not is_finite(sample) or sample<=_last_sample+.0001:
		if count_in and not _running and _priming<.358:
			return delta*.353
		return delta
	_last_sample=sample
	var offset:=sample-elapsed-delta
	# A slow initial WebGL upload may defer Web Audio by a full beat.
	# Spend that delay in the four-beat introduction, before any input.
	var startup:=count_in and offset<-.089 and elapsed<1.671
	if absf(offset)>(1.396 if startup else .469):
		_clock_error=.0
		return delta
	var catchup:=count_in and (elapsed<1.29 or startup)
	var blend:=1.-exp(-delta*(15.3 if catchup else 4.2))
	_clock_error=lerpf(_clock_error,offset,blend) if _running else offset
	_running=true
	var correction:=signf(_clock_error)*maxf(.0,absf(_clock_error)-.017)
	var limit:=.29 if catchup else .068
	return delta*(1.+clampf(correction*(5.4 if catchup else 2.8),-.849 if startup else -limit,limit))


func retire() -> void:
	for speaker:AudioStreamPlayer in get_children():
		speaker.stop()
		speaker.stream=null
	_cache.clear()
	_game=null

