extends Node3D

const K := preload("res://core/council/kit.gd")
const B := K.B
const Paint := K.Paint
const Crest := preload("res://core/council/crest.gd")
const F := preload("res://core/council/flare.gd")
const Player := preload("res://core/council/player.gd")
const Session := preload("res://sim/council/session.gd")
const Seat := preload("res://core/council/seat.gd")
var camera: Camera3D
var sun: DirectionalLight3D
var paint: ShaderMaterial
var flares: F
var cast := {}
var crowd: Array[Dictionary] = []
var objects: Array[Node3D] = []
var plan: Dictionary
var wear: Dictionary
var calm := false
var light := false
var aspect := 1.778
var actor: Player
var deputy: Player
var speaking := ""
var ticks := .0
var _kick := .0
var _last_state := ""
var _end := .0
var _eyes := Vector3.ZERO
var _aim := Vector3.ZERO
var _angle := 51.


func build(run: Session, reduced: bool, budget: bool, apparel: Dictionary = {}) -> void:
	name = run.title.validate_node_name()
	calm = reduced
	light = budget
	plan = run.plan
	wear = apparel
	paint = Paint.frontage()
	light_scene(run.key,not budget)
	flares = F.new()
	add_child(flares)
	flares.build(reduced,run.key=="roofs")
	actor = person("hero")
	deputy = person("smetanin")
	dress(run)
	pose(run,.0)
	camera.make_current()


func light_scene(chapter: String, shadows: bool) -> void:
	var dusk := chapter=="square"
	var rain := chapter=="roofs"
	var room := chapter in ["race","shift"]
	var night := .94 if dusk else (.66 if rain or room else .23)
	paint.set_shader_parameter("night",night)
	paint.set_shader_parameter("wet",.72 if rain else .0)
	camera = Camera3D.new()
	camera.near = .052
	camera.far = 181.
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var palette := ProceduralSkyMaterial.new()
	palette.sky_top_color = Color("#377bc1")
	palette.sky_horizon_color = Color("#ffedcd")
	palette.ground_horizon_color = Color("#ffe8ae")
	palette.ground_bottom_color = Color("#945863")
	if dusk:
		palette.sky_top_color = Color("#665295")
		palette.sky_horizon_color = Color("#ffbb72")
		palette.ground_horizon_color = Color("#ffbf77")
		palette.sky_curve = .225
	if rain:
		palette.sky_top_color = Color("#3a5975")
		palette.sky_horizon_color = Color("#b9d9e4")
		palette.ground_horizon_color = Color("#cce4ea")
	sky.sky_material = palette
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_sky_contribution = .0
	env.ambient_light_color = Color("#dbeaff") if not dusk else Color("#cfd5ff")
	env.ambient_light_energy = .46 if room or dusk else (.516 if rain else .376)
	env.fog_enabled = true
	env.fog_density = .0036 if dusk else (.007 if rain else .00254)
	env.fog_light_color = Color("#ffb374") if dusk else (Color("#a0c7e3") if rain else Color("#ffdcab"))
	camera.environment = env
	add_child(camera)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-36. if dusk else -44.,-47. if not room else 26.,.0)
	sun.light_color = Color("#ffac66") if dusk else (Color("#c3daef") if rain else Color("#ffe2bf"))
	sun.light_energy = .774 if dusk else (.391 if rain else .668)
	sun.shadow_enabled = shadows
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 34.
	sun.directional_shadow_split_1 = .59
	sun.shadow_bias = .062
	sun.shadow_normal_bias = .83
	add_child(sun)
	if room or dusk or rain:
		var fill := DirectionalLight3D.new()
		fill.rotation_degrees = Vector3(-25.,148.,.0)
		fill.light_color = Color("#ffa273") if not rain else Color("#77e0ff")
		fill.light_energy = .252
		add_child(fill)


func person(id: String, at := Vector3.ZERO, yaw := .0, source: Dictionary = {}) -> Player:
	if not cast.has(id):
		var guest := Player.new()
		add_child(guest)
		var info: Dictionary = source if not source.is_empty() else plan.crew.get(id,{"id":id,"name":"Прохожий %d"%cast.size(),"age":24+cast.size()})
		guest.cast(info,paint,wear,float(cast.size())*.41)
		cast[id] = guest
	var named: Player = cast[id]
	named.position = at
	named.rotation.y = yaw
	return named


func spectator(id: String, at: Vector3, yaw: float, prop := "", activity := "") -> Player:
	var who := person(id,at,yaw)
	who.hold(prop)
	F.shadow(who,1.08,.78)
	crowd.append({"who":who,"activity":activity,"base":at})
	return who


func face(id: String) -> Player:
	return cast.get(id)


func group(clock: float, dt: float) -> void:
	for extra in crowd:
		var who: Player = extra.who
		var dst := who.position.distance_squared_to(camera.position)
		var near := dst<361. or speaking==who.identity
		if who.visible!=near:
			who.visible = near
		if not near:
			continue
		if extra.activity=="dance" and not calm:
			who.dance((clock+who.phase)*1.83,who.phase>3.)
		elif extra.activity=="chant":
			who.picket(clock,dt,.0,.625,false)
		else:
			who.walk_at(.0,dst,dt)


func yaw_to(p: Vector3, focus: Vector3) -> float:
	var delta := focus-p
	return atan2(-delta.x,-delta.z)


func shot(from: Vector3, target: Vector3, opening := 50., span := 1.412) -> void:
	_eyes = from
	_aim = target
	_angle = opening
	if aspect<span:
		var size := tan(deg_to_rad(opening*.5))*span/aspect
		var y := minf(size,1.093)
		_angle = rad_to_deg(atan(y))*2.
		_eyes = _aim+(_eyes-_aim)*(size/y)


func closeup(who: Player, relative: Vector3, angle := 43., tilt := .0) -> void:
	var sight := to_local(who.face())+Vector3.UP*tilt
	shot(sight+relative,sight,angle,1.057)


func set_camera() -> void:
	camera.position = _eyes
	if _kick>.0 and not calm:
		camera.position += _kick*Vector3(.077*sin(ticks*77.),.073*cos(ticks*86.),.048*cos(ticks*57.))
	if camera.position.distance_squared_to(_aim)>.0001:
		camera.look_at(to_global(_aim))
	camera.fov = _angle


func project(local: Vector3) -> Vector2:
	var at := to_global(local)
	if camera.is_position_behind(at):
		return Vector2(-400.,-400.)
	return camera.unproject_position(at)


func dress(_run: Session) -> void:
	pass


func animate(_run: Session, _dt: float) -> void:
	pass


func frame(_run: Session, _dt: float) -> void:
	pass


func signal_event(_run: Session, _cue: Dictionary) -> void:
	pass


func react(run: Session, cue: Dictionary) -> void:
	match cue.kind:
		"voice":
			speaking = str(cue.id)
			var who := face(speaking)
			if who:
				who.gesture("point" if who==deputy else "give")
		"phase":
			speaking = ""
			if cue.text=="live":
				_end = .0
				flares.items.clear()
		"miss","spill","archive":
			_kick = .859
			flares.spray(cue.at+Vector3.UP*.435,K.ROSE,21,"paper" if cue.kind=="archive" else "burst")
		"gate","home","private","boost","stamp","key","mic":
			_kick = .148
			flares.spray(cue.at+Vector3.UP*.293,K.MINT if cue.kind in ["gate","home","mic"] else K.GOLD,23)
		"land":
			_kick = .366
			flares.spray(cue.at,K.CREAM,11,"wake")
		"win":
			var focus := Vector3(run.act.target) if run.key in ["shift","roofs","flash"] else Vector3(cue.at)
			for sign_value: float in [-1.,1.]:
				flares.spray(focus+Vector3.RIGHT*1.638*sign_value,K.AMBER,48,"firework")
	signal_event(run,cue)


func pose(run: Session, dt: float) -> void:
	aspect = get_viewport().get_visible_rect().size.aspect()
	ticks += dt
	_kick = maxf(.0,_kick-dt*3.48)
	animate(run,dt)
	frame(run,dt)
	set_camera()
	group(ticks,dt)
	flares.advance(dt,camera.position)
	_last_state = run.state


func summary() -> Dictionary:
	return {"cast":cast.keys(),"spectators":crowd.size(),"particles":flares.items.size(),"speaker":speaking}

