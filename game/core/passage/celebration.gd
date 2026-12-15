extends RefCounted

## Lightweight ribbons and a short original waltz. Their lifetime belongs
## to the existing boat shot. Skipping the shot stops the sound immediately.
const Treats:=preload("res://core/passage/treats.gd")
const COUNT:=118
const BEATS:=[60,64,67,72,71,67,65,69,72,76,72,69,67,71,74,72,67,60]
const BASS:=[36,36,41,41,43,36]
var paper:MultiMeshInstance3D
var band:AudioStreamPlayer
var quiet:=false
var _fall:=[]
static var _song:AudioStreamWAV


func start(film) -> void:
	var stage=film.world.serial
	if stage==null:
		return
	var orders:Dictionary=stage.rules.data.get("orders",{})
	quiet=bool(film.reduced)
	if orders.has("speakers") and film.game.sound.score_on and DisplayServer.get_name()!="headless":
		band=AudioStreamPlayer.new()
		film.add_child(band)
		band.bus="Music" if AudioServer.get_bus_index("Music")>=0 else "Master"
		band.volume_db=-20.
		band.stream=tune()
		band.play()
	if not orders.has("streamers"):
		return
	var mesh:=BoxMesh.new()
	mesh.size=Vector3(.058,.132,.009)
	var paper_mat:=StandardMaterial3D.new()
	paper_mat.vertex_color_use_as_albedo=true
	paper_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material=paper_mat
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.mesh=mesh
	batch.instance_count=COUNT
	paper=MultiMeshInstance3D.new()
	film.add_child(paper)
	paper.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paper.multimesh=batch
	var random:=RandomNumberGenerator.new()
	random.seed=58713
	for i in COUNT:
		var x:=1. if i%2 else -1.
		var launch:=Vector3(x*1.892,1.36+random.randf()*.625,random.randf_range(-1.7,1.62))
		var velocity:=Vector3(-x*random.randf_range(.9,3.03),random.randf_range(3.28,5.36),random.randf_range(-1.,1.))
		var angular:=Vector3(random.randf_range(1.2,5.54),random.randf_range(-3.4,7.01),random.randf_range(-6.1,-.13))
		_fall.append([launch,velocity,angular,random.randf()*2.51])
		batch.set_instance_color(i,Treats.LAMPS[i%6])


func move(anchor:Vector3,elapsed:float,progress:float) -> void:
	if is_instance_valid(band):
		band.volume_db=-19.+4.*smoothstep(.09,.317,progress)-25.*smoothstep(.79,1.,progress)
	if not is_instance_valid(paper):
		return
	paper.global_position=anchor
	var t:=.426 if quiet else elapsed
	for i in COUNT:
		var arm:Array=_fall[i]
		var born:=fposmod(t+arm[3],2.53)
		var turn:=Vector3(arm[2])
		var flutter:=sin(turn.x*4.2*born+i)
		var pos:=Vector3(arm[0])+Vector3(arm[1])*born
		pos.y-=2.155*born*born
		pos.x+=.11*flutter
		pos.z+=.109*cos(7.*born+i)
		var scale:=maxf(.001,smoothstep(.0,.113,born)*(1.-smoothstep(1.747,2.351,born)))
		var orientation:=Basis.from_euler(turn*born+Vector3(.122*flutter,.0,.207*flutter))
		paper.multimesh.set_instance_transform(i,Transform3D(orientation.scaled(Vector3.ONE*scale),pos))


func stop() -> void:
	if is_instance_valid(band):
		band.stop()
		band.stream=null


static func tune() -> AudioStreamWAV:
	if _song!=null:
		return _song
	var wave:=AudioStreamWAV.new()
	wave.format=AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate=12000
	var beat:=3612
	var bar:=3*beat
	var bytes:=PackedByteArray()
	bytes.resize(beat*BEATS.size()*2)
	for i in BEATS.size():
		var hz:=440.*pow(2.,(BEATS[i]-69.)/12.)
		var bass:=440.*pow(2.,(BASS[i/3]-69.)/12.)
		for j in beat:
			var t:=float(j)/beat
			var tick:=i*beat+j
			var chord:=float(tick%bar)/bar
			var x:=TAU*hz*float(j)/wave.mix_rate
			var low:=TAU*bass*float(tick%bar)/wave.mix_rate
			var envelope:=smoothstep(.0,.053,t)*(1.-smoothstep(.58,1.,t))
			var reed:=(.47*sin(x)+.161*sin(x*2.003)+.09*sin(x*3.011))*envelope
			var thump:=(.25*sin(low)+.089*sin(low*2.))*smoothstep(.0,.023,chord)*(1.-smoothstep(.015,.87,chord))
			var sample:=clampf(reed+thump,-1.,1.)
			bytes.encode_s16(tick*2,int(sample*30100.))
	wave.data=bytes
	_song=wave
	return _song
