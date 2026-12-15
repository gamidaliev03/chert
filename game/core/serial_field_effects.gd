extends RefCounted

# The newspaper has a private audio and particle track. Nothing is attached
# to the player's body or to the street. All randomness stays local here.
const Assignment := preload("res://sim/serial_assignment.gd")
const Stage := preload("res://core/serial_field_stage.gd")
const RATE := 16000
const SAMPLES := 8000
const LIMIT := 52
const WATER := [Color("#c5efff"), Color("#86d0e3"), Color("#fbffef")]
const DUST := [Color("#d59e71"), Color("#f4d19d")]
const LIGHT := [Color("#ffdc6f"), Color("#ff9736"), Color("#fff9c1")]
const FLAKES := [Color("#fff9d2"), Color("#f46041"), Color("#78d7c0"), Color("#ffcc51")]
static var _beds := {}
var scene: Stage
var run: Assignment
var loop: AudioStreamPlayer
var voice
var flecks: MultiMesh
var scraps := []
var _random := RandomNumberGenerator.new()
var _hits := 0
var _attempts := 0
var _previous := "ready"
var _last_x := .0
var _distance := .0
var _stroke := 0
var _last_press := -1.
var _dust := .0
var _last_speed := .0
var _bump := .0


func _init(parent: Control, stage: Stage, audio, reduced: bool) -> void:
	scene = stage
	run = scene.run
	voice = audio
	_last_x = run.x
	if DisplayServer.get_name() != "headless":
		loop = AudioStreamPlayer.new()
		loop.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
		loop.volume_db = -68.
		loop.stream = tone(_motor())
		parent.add_child(loop)
	if not reduced:
		var batch := MultiMeshInstance3D.new()
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		batch.material_override = material
		flecks = MultiMesh.new()
		flecks.mesh = BoxMesh.new()
		flecks.transform_format = MultiMesh.TRANSFORM_3D
		flecks.use_colors = true
		flecks.instance_count = LIMIT
		flecks.visible_instance_count = 0
		batch.multimesh = flecks
		scene.root.add_child(batch)


func _motor() -> String:
	if run.prop in ["rail","cabin"]:
		return "cable"
	return run.mode


# Each harmonic completes an integral number of cycles per half-second.
# The filtered noise is faded at the edges to prevent a loop click.
static func tone(mode: String) -> AudioStreamWAV:
	if _beds.has(mode):
		return _beds[mode]
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = RATE
	sample.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sample.loop_end = SAMPLES
	var bytes := PackedByteArray()
	bytes.resize(SAMPLES*2)
	var source := RandomNumberGenerator.new()
	source.seed = 453810
	var noise := .0
	for i in SAMPLES:
		var phase := TAU*float(i)/SAMPLES
		noise = lerpf(noise,source.randf_range(-1.,1.),.17)
		var wind := noise * minf(1.,mini(i,SAMPLES-i)*.008)
		var value := .0
		match mode:
			Assignment.ROAD:
				var crank := 24.*phase + .13*sin(4.*phase)
				value = (.51*sin(crank)+.28*sin(crank*2.)+.15*sin(crank*5.))*(.77+.23*cos(crank*.5)) + .23*wind
			Assignment.MAGNET:
				value = .23*sin(52.*phase) + .22*sin(109.*phase+.42*cos(7.*phase)) + .06*sin(411.*phase) + .44*wind
			Assignment.TRAY:
				value = (.16*sin(43.*phase)+wind)*(.57+.43*pow(cos(5.*phase),8.))
			Assignment.RIVER:
				value = wind*(.77+.14*sin(phase)+.09*cos(3.*phase))+.14*sin(34.*phase)
			"cable":
				value = .25*sin(44.*phase)+.16*sin(92.*phase+.57*cos(8.*phase))+.43*wind
		bytes.encode_s16(2*i,int(clampf(value,-1.,1.)*28200.))
	sample.data = bytes
	_beds[mode] = sample
	return sample


func _mix(dt: float) -> void:
	if not is_instance_valid(loop):
		return
	var motion := clampf(absf(run.speed)*.18,.0,1.)
	if run.mode == Assignment.RIVER:
		motion = maxf(motion,.23 if run.brake else .64)
	elif run.stage in ["down","up"]:
		motion = .88 if run.stage=="up" else .59
	if run.stage in ["ready","done"]:
		motion = .0
	var db := -66. if motion < .04 else lerpf(-26.,-15.,motion)
	loop.volume_db = move_toward(loop.volume_db,db,dt*175.)
	loop.pitch_scale = lerpf(loop.pitch_scale,.78+.92*motion,minf(1.,dt*8.))
	if motion >= .04 and not loop.playing:
		loop.play()
	elif motion < .04 and loop.volume_db <= -65.:
		loop.stop()


func _cue(clip: String, db := -18.) -> void:
	if voice.has_method("cue"):
		voice.cue(clip,db)
	else:
		voice.effect("brod_"+clip)


func press() -> void:
	if run.elapsed - _last_press < .19:
		return
	_last_press = run.elapsed
	match run.mode:
		Assignment.ROAD:
			_cue("rush" if absf(run.speed)>1.4 else "latch")
		Assignment.MAGNET:
			_cue("latch")
		Assignment.RIVER:
			_cue("wet0",-23.)
		Assignment.TRAY:
			_cue("wood1",-20.)


func reset() -> void:
	if is_instance_valid(loop):
		loop.stop()
		loop.volume_db = -66.
	if flecks:
		flecks.visible_instance_count = 0
	scraps.clear()
	_previous = "ready"
	_hits = 0
	_attempts = 0
	_last_x = run.x
	_distance = .0
	_stroke = 0
	_last_press = -1.
	_last_speed = .0
	_dust = .0
	_bump = .0


func update(delta: float) -> void:
	var dt := clampf(delta,.0,.24)
	_mix(dt)
	_advance(dt)
	if _previous == "done" or run.stage == "ready":
		return
	_distance += absf(run.x - _last_x)
	if run.bump > _bump and absf(_last_speed) > 1. and absf(run.x)>7.1:
		_cue("bonk",-16.)
	match run.mode:
		Assignment.ROAD:
			_road(dt)
		Assignment.RIVER:
			_river()
		Assignment.MAGNET:
			if run.stage == "up" and _previous == "down":
				var won := run.picked >= 0
				_cue("clatter" if won else "land",-13.)
				var contact := Vector3(run.magnet_head(),1.66,.27)
				_burst(contact,LIGHT if won else DUST,14 if won else 6,.052,2.26,13.)
		Assignment.TRAY:
			if _attempts != run.attempts:
				var caught := _hits != run.hits
				_cue(("wood2" if run.prop in ["vote","bath","mushroom"] else "clatter") if caught else "land",-14.)
				var crumbs := FLAKES if run.prop=="vote" else LIGHT
				var impact := Vector3(run.impact_x,.82 if caught else .37,.22)
				_burst(impact,crumbs if caught else DUST,10 if caught else 5,.072,2.72,11.)
	if run.stage == "done":
		_cue("earn",-14.)
		for witness in scene.actors:
			if witness.get_parent()==scene.root:
				_burst(witness.position+Vector3(0.,1.34,.44),FLAKES,15,.105,3.98,6.2)
	_previous = run.stage
	_last_x = run.x
	_last_speed = run.speed
	_bump = run.bump
	_attempts = run.attempts
	_hits = run.hits


func _road(dt: float) -> void:
	_dust -= dt
	if run.prop == "rail" and _distance > 1.78:
		_distance = fmod(_distance,1.78)
		_cue("latch",-21.)
	elif run.prop == "cabin" and _distance > 3.15:
		_distance = fmod(_distance,3.15)
		_cue("clatter",-25.)
	if run.brake and _dust<=.0 and absf(run.speed) > .25 and run.prop!="cabin":
		_dust = .06
		var rail := run.prop == "rail"
		for side: float in [-1.,1.]:
			var tread := Vector3(run.x+1.27*side,.26 if rail else .07,.88)
			_burst(tread,LIGHT if rail else DUST,5,.062,1.92 if rail else 1.32,8.,-.29*run.speed)


func _river() -> void:
	var stroke := floori((run.elapsed*Stage.STROKE+5.3)/TAU)
	if _hits!=run.hits:
		_cue("wet2",-10.)
		_cue("bonk",-15.)
		var strike := scene.body.position + Vector3(-.43*signf(run.speed),.0,-.76)
		_burst(strike,WATER,21,.087,3.42,10.)
	elif not run.brake and run.stage=="play" and _stroke!=stroke:
		_cue("wet%d"%posmod(stroke,3),-20.)
		for j in scene.wheels.size():
			var blade := scene.wheels[j].global_transform*Vector3(-.86 if j==0 else .86,-.55,.0)
			_burst(blade,WATER,7,.067,1.78,7.)
	_stroke = stroke


# One draw call for spray, sparks, crumbs and confetti. A closed-form
# trajectory keeps the arcs stable even on a phone rendering at 20 fps.
func _burst(point: Vector3, colors: Array, count: int, size: float, force: float, gravity: float, bias := .0) -> void:
	if not flecks:
		return
	for i in mini(count,LIMIT-scraps.size()):
		var velocity := Vector3(_random.randf_range(-.74,.74), _random.randf_range(.56,1.08), _random.randf_range(-.31,.62))*force
		velocity.x += bias
		var life := 2.*velocity.y/gravity
		scraps.append({"point":point,"velocity":velocity,"gravity":gravity,"t":.0,"life":life,
			"color":colors[_random.randi_range(0,colors.size()-1)],
			"size":Vector3(size,size*.62,size*1.64),"spin":_random.randf_range(-11.,11.)})


func _advance(dt: float) -> void:
	if not flecks:
		return
	for i in range(scraps.size()-1,-1,-1):
		var p: Dictionary = scraps[i]
		p.t += dt
		if p.t >= p.life:
			scraps.remove_at(i)
	flecks.visible_instance_count = scraps.size()
	for i in scraps.size():
		var p: Dictionary = scraps[i]
		var t: float = p.t
		var at: Vector3 = p.point + p.velocity*t + Vector3.DOWN*(p.gravity*.5*t*t)
		var factor := 1.-smoothstep(.69,1.,t/float(p.life))
		var pose := Basis(Vector3(.48,.8,.36).normalized(),p.spin*t).scaled_local(p.size*factor)
		flecks.set_instance_color(i,p.color)
		flecks.set_instance_transform(i,Transform3D(pose, at))
