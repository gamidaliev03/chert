extends "score.gd"
## The square has its own twelve-bar waltz. During the duet the arrangement
## falls silent and only the two live parts play in call and response.
const SOUNDS:={
	"note1":["glass0",-10.83],"note2":["glass1",-10.83],"note3":["glass2",-10.83],
	"spill":["lemonade",-13.2],"solve":["courtyard",-16.147]
}


func prepare(host)->void:
	name="Три карася"
	_voices=host.get("sound")
	_enabled=DisplayServer.get_name()!="headless" and not bool(host.get("muted"))
	if not _enabled:
		return
	_route=_add_player("Music")
	for code:String in ["door","click","clip","step","ding","wood","miss","bonk","puff","wrong","coin","swish","hint1","hint2","hint3"]:
		var clip:String=CUE[code][0]
		if not _fx.has(clip):
			_fx[clip]=_get_stream(clip,false)
	for spec:Array in SOUNDS.values():
		_fx[spec[0]]=_get_stream(spec[0],false)
	for i in 7:
		_group.append(_add_player("SFX"))
	_route.stream=_get_stream("pendulum",true)
	_route.volume_db=-51.
	if _route.stream:
		_route.play()


func perform(code:String)->void:
	if not SOUNDS.has(code):
		cue(code)
		return
	produced+=1
	if _paused or not _enabled:
		return
	var info:Array=SOUNDS[code]
	var p:=_group[_index]
	_index=(_index+1)%_group.size()
	p.stream=_fx.get(info[0])
	p.volume_db=float(info[1])
	p.pitch_scale=1.
	if p.stream:
		p.play()


func tempo(r,dt:float)->void:
	if _paused:
		return
	_clock=maxf(.0,_clock-dt)
	if _clock<=.0:
		caption=""
	if not _enabled:
		return
	var music:bool=not is_instance_valid(_voices) or _voices.get("score_on")!=false
	var level:=-22.563
	if r.state=="won":
		level=-18.946
	if _clock>.0:
		level-=7.614
	if not music or r.kind=="concert" and r.state=="play":
		level=-67.
	var mix:=1.-exp(-dt*7.2)
	_route.volume_db=lerpf(_route.volume_db,level,mix)
	_route.pitch_scale=lerpf(_route.pitch_scale,1.122 if r.kind=="rematch" and r.state=="play" else 1.,mix)
