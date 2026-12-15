extends Node3D

# Ближние эффекты улицы. Один пул на материал, без пересоздания узлов в движении.
const Grit := preload("res://core/grit.gd")
const LIMIT := 152
const PRIORITY := 12 # leave room to read a hit during a long drift
const DRAG := {"grass": .36, "sand": .54, "wet": .29, "stone": .66, "snow": .28, "spark": .72, "bill": .31}
const BOUNCE := {"grass": .13, "sand": .32, "wet": .16, "stone": .41, "snow": .07, "spark": .48, "bill": .12}
const PALETTE := {
	"grass": [Color("#b2d956"), Color("#568b37"), Color("#dddc68")],
	"sand": [Color("#edc67b"), Color("#b98042"), Color("#f9de98")],
	"wet": [Color("#a5deea"), Color("#ecfcff"), Color("#80cdd8")],
	"snow": [Color("#dcf2ff"), Color("#b4dafa"), Color.WHITE],
	"stone": [Color("#d6b082"), Color("#f1d6af"), Color("#ada4a1")],
	"spark": [Color("#ff6426"), Color("#ffbf36"), Color("#fff68c")],
	"bill": [Color("#6edbb5"), Color("#e1fdae"), Color("#ffd05f")],
	"leaf": [Color("#cf7124"), Color("#f8bc37"), Color("#ffe37c")],
	"pollen": [Color("#fffbd1"), Color("#fce77c"), Color("#fffefa")],
}
const SHAPES := ["chip", "mist", "flash", "star"]
var pools := {}
var active: Array[Dictionary] = []
var random := RandomNumberGenerator.new()
var previous := Vector3.INF
var grounded := false
var distance := 0.0
var airborne := 0.0
var _plant_id := -1
var _shoe := 0
var planted := Vector3.INF
var contacts := 0
var stars := 0
var last_drop := .0
var _descent := .0
var _chime := .0
var _chime_gain := .0
var _chime_cooldown := .0
var _view := Basis.IDENTITY
var _probe := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, 1)
var current_speed := 0.0
var cooldown := 0.0
var ambient_tick := 0.0
var skid := 0.0
var shock := 0.0
var elapsed := 0.0
var reduced := false
var emitted := 0
var footsteps := 0
var ground_kind := ""
var last_strike:=Vector3.ZERO
var last_power:=.0
var impacts:=0
var skidding := false
var slide_dust := 0.0

func _ready() -> void:
	random.randomize()
	for key in SHAPES:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.instance_count = LIMIT
		batch.visible_instance_count = 0
		var model: Mesh
		if key == "star":
			model = Grit.star()
		elif key == "mist":
			model = QuadMesh.new()
			var material := ShaderMaterial.new()
			material.shader = preload("res://core/dust.gdshader")
			model.material = material
		else:
			model = BoxMesh.new()
			var material := StandardMaterial3D.new()
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			material.vertex_color_use_as_albedo = true
			material.vertex_color_is_srgb = true
			model.material = material
		batch.mesh = model
		var drawer := MultiMeshInstance3D.new()
		drawer.multimesh = batch
		drawer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(drawer)
		pools[key] = batch

func reset() -> void:
	previous = Vector3.INF
	_plant_id = -1
	_shoe = 0
	planted = Vector3.INF
	_descent = .0
	_chime = .0
	_chime_gain = .0
	_chime_cooldown = .0
	grounded = false
	ground_kind = ""
	ambient_tick = .0
	skid = .0
	cooldown = .0
	distance = 0
	airborne = 0
	shock = 0
	current_speed = 0
	skidding=false
	slide_dust=0.0
	active.clear()
	for pool: MultiMesh in pools.values():
		pool.visible_instance_count = 0

func _sample(at: Vector3) -> Plane:
	if is_inside_tree():
		_probe.from = at + Vector3.UP * .29
		_probe.to = at - Vector3.UP * 2.4
		var hit := get_world_3d().direct_space_state.intersect_ray(_probe)
		if not hit.is_empty() and hit.normal.y > .42:
			return Plane(hit.normal, hit.position)
	return Plane(Vector3.UP, at - Vector3.UP * .06)


func _particle(kind: String, at: Vector3, speed: Vector3, gravity: float, life: float, size: Vector3, color: Color,
		bed := Plane(), surface := "") -> void:
	if active.size() >= LIMIT - (0 if kind == "star" else PRIORITY):
		return
	if bed.normal.y > .0:
		# Keep the finite-sized sprite above the support plane, including
		# when a sloping road comes up toward it at speed.
		bed.d += minf(.085, size.length() * (.32 if kind == "star" else .42))
		at += bed.normal * maxf(.0, -bed.distance_to(at))
	active.append({"type":kind, "pos":at, "v":speed, "gravity":gravity, "ttl":life, "life":life,
		"size":size, "color":color, "seed":random.randf_range(0, TAU), "bed":bed, "rest":false,
		"elastic":BOUNCE.get(surface, .33), "glide":DRAG.get(surface, .45), "bounces":0})
	emitted += 1
	if kind == "star":
		stars += 1


func _tone(kind: String) -> Color:
	return PALETTE[kind][random.randi_range(0,2)]

func _burst(at: Vector3, kind: String, count: int, force: float, drag := Vector3.ZERO, bed := Plane()) -> void:
	if active.size() >= LIMIT - PRIORITY or count <= 0:
		return
	if bed.normal.length_squared() < .5:
		bed = _sample(at)
	if reduced:
		count = maxi(1, count / 2)
	var shiny := kind in ["spark","bill"]
	for _i in count:
		var vel := Vector3(random.randf_range(.15, 1.25),random.randf_range(.5, 2.4),0).rotated(Vector3.UP, random.randf_range(0,TAU)) * force
		var r := random.randf_range(.011, .042) * clampf(force, .7, 1.6)
		var shape := Vector3(.112,.008,.057) if kind == "bill" else Vector3(r, r * .67, r * (3.7 if shiny else 1.4))
		if kind == "grass":
			shape = Vector3(r * .68, r * .21, r * 2.55)
			vel.y *= .84
		elif kind == "sand":
			shape = Vector3(r * .84, r * .77, r * 1.19)
		var ttl := random.randf_range(.24, .48)
		if shiny:
			ttl += .18
		_particle("flash" if kind == "spark" else "chip", at, vel + drag, 9.81, ttl, shape, _tone(kind), bed, kind)
	if kind not in ["bill","wet","spark","grass"]:
		for _i in clampi(count / 3, 1, 5):
			var vel := Vector3(random.randf_range(-.44,.44), random.randf_range(.25,.62), random.randf_range(-.44,.44))
			var shade := _tone(kind)
			shade.a = .30 if kind == "stone" else .55
			_particle("mist", at + Vector3.UP*.07, vel + drag * .28, -.15, random.randf_range(.30,.63), Vector3.ONE*.52*force, shade)

func celebrate(at: Vector3, money: bool) -> void:
	_burst(at + Vector3.UP * 1.08, "bill" if money else "spark", 12, 1.14)

func impact(at: Vector3, magnitude: float, heavy := false, direction := Vector3.ZERO) -> void:
	if not at.is_finite() or not is_finite(magnitude) or magnitude <= .0:
		return
	impacts += 1
	last_strike = at
	var force := clampf(magnitude, .25, 2.65)
	last_power = clampf(force * (.49 if heavy else .43), .11, 1.)
	var bed := _sample(at)
	var flow := direction.normalized() * minf(force * .83, 1.45)
	if _chime_cooldown <= .0 and last_power >= .24:
		_chime = .067
		_chime_gain = maxf(last_power, _chime_gain)
	var n := (3 if heavy else 2) + roundi(2.0 * last_power)
	var angle := random.randf_range(.0, TAU)
	for i in (1 if reduced else n):
		var side := Vector3.RIGHT.rotated(Vector3.UP, angle + i * TAU / n)
		var r := (.088 + last_power * .104) * random.randf_range(.87, 1.13)
		var kick := (side * random.randf_range(.81, 1.32) + Vector3.UP * random.randf_range(1.65,2.33)) * (.71 + last_power)
		_particle("star", at + Vector3.UP * .04, kick + flow, 9.81, .48 + .19 * last_power,
			Vector3.ONE * r, Color("#fff570") if i % 2 else Color("#ffbb32"), bed, "stone")
	_burst(at, "spark", (11 if heavy else 5) + roundi(13. * last_power), force, flow, bed)
	if heavy:
		_burst(at, "stone", 5 + roundi(7. * last_power), minf(1.87, force), flow * .81, bed)
	shock = maxf(shock, minf(1.0, magnitude * .48))


func _surface(game, p: Vector3) -> String:
	if not game.friday.room.is_empty() or game.visit_was_inside:
		return "wood"
	if float(game.weather.ground) >= .14:
		return "snow" if game.snow_season else "wet"
	if (p.x>44. and p.x<76. and p.z>164. and p.z<210.) or (absf(p.z-192.85)<1.8 and p.x>15. and p.x<47.):
		return "stone"
	# The original block mixes an asphalt lane, two pavements, planted
	# strips and a diagonal dirt path across the grass.
	if p.z > -12. and p.z < 230.:
		if p.x > -2.75 and p.x < 19.25:
			return "stone"
		if p.x < -3. and p.x > -20. and absf(p.z - 47.) < 1.2:
			return "sand"
		if p.x < -2.75 and p.x > -11. and (absf(p.z - 60.19) < 1. or absf(p.z-208.4)<1.31):
			return "stone"
	var here := Vector2(p.x, p.z)
	for row: Dictionary in game.hud.radar.geometry:
		if row.kind in ["water","building","rail"]:
			continue
		var reach := float(row.get("width",5.)) * .535
		var a: Vector2 = row.start
		var b: Vector2 = row.end
		if absf(a.x - here.x) > absf(b.x - a.x) + reach or absf(a.y - here.y) > absf(b.y - a.y) + reach:
			continue
		var near := Geometry2D.get_closest_point_to_segment(here, a, b)
		if here.distance_squared_to(near) < reach * reach:
			return "sand" if row.kind in ["dirt","trail"] else "stone"
	return "grass"


func _step(game, p: Vector3, motion: Vector3, speed: float, dt: float) -> void:
	var on_ground: bool = game.player.is_on_floor()
	var flying: float = game.player.velocity.y
	if not on_ground:
		if grounded and flying > 2.0:
			game.sound.cue("swoop", -17)
			ground_kind = _surface(game, p)
			if ground_kind != "wood":
				_burst(p, "stone" if ground_kind.is_empty() else ground_kind, 8, 1.16)
		_descent = maxf(_descent, -flying)
		airborne += dt
	elif not grounded and airborne >= .24:
		ground_kind = _surface(game,p)
		last_drop = clampf(maxf(_descent * .115, airborne * .65), .2, 1.)
		game.sound.cue("land", -18. + 8. * last_drop)
		if ground_kind != "wood":
			_burst(p, ground_kind, 6 + roundi(13. * last_drop), .58 + .83 * last_drop, motion.normalized() * speed * .083)
		shock = maxf(.33 * last_drop, shock)
		distance = 0
	if on_ground:
		_descent = .0
	if game.scooter.active:
		_scooter(game,p,motion,speed,dt,on_ground)
		if on_ground:
			airborne=.0
		grounded=on_ground
		return
	if on_ground and game.player.slide_remaining>0.0:
		airborne=0
		grounded=true
		slide_dust-=dt
		if not skidding:
			skidding=true
			distance=0
			game.sound.cue("rush",-9)
			game._rumble(.22,.12)
		if slide_dust<=0:
			slide_dust=.052
			ground_kind=_surface(game,p)
			if ground_kind!="wood":
				var trail:=motion.normalized()
				_burst(p+Vector3.UP*.055-trail*.25,ground_kind,8,.88,-trail*speed*.34)
				if ground_kind=="stone":
					_burst(p+Vector3.UP*.08-trail*.15,"spark",2,.38,-trail*speed*.39)
		return
	skidding=false
	if on_ground:
		airborne = 0
		_tread(game, p, motion, speed)
	if cooldown <= 0 and speed > 5.3 and current_speed < 5.3:
		game.sound.cue("rush",-21)
		cooldown = 2.4
	grounded = on_ground

func _tread(game, p: Vector3, motion: Vector3, speed: float) -> void:
	var feet = game.player.visual._footwork
	var at := p
	var normal := Vector3.UP
	var dir := motion.normalized()
	if feet != null and feet._valid:
		if _plant_id == feet.strikes:
			return
		_plant_id = feet.strikes
		if not feet.contact_at.is_finite() or p.distance_squared_to(feet.contact_at) > 1.0:
			return
		at = feet.contact_at
		normal = feet.contact_normal
		_shoe = feet.contact_side
		distance = .0
	else:
		# Preview rigs without foot IK still have a distance-based fallback.
		distance += motion.length()
		var span := .67 if game.player.crouched else (.99 if speed < 4.35 else 1.42)
		if distance < span:
			return
		distance = fmod(distance, span)
		_shoe = 1 - _shoe
		at = p - dir * .19 + dir.cross(Vector3.UP) * (.106 if _shoe else -.106)
	if speed < .14 or not grounded or motion.length_squared() < .00000001:
		return
	planted = at
	footsteps += 1
	ground_kind = _surface(game, at)
	game.sound.cue(ground_kind + str(random.randi_range(0, 2)), -26 if game.player.crouched else lerpf(-21, -12, minf(1., speed / 6.25)))
	if ground_kind == "wood" or game.player.crouched:
		return
	var pace := smoothstep(.0, 6.0, speed)
	var heel := at - dir.slide(normal) * .051 + normal * .026
	var amount := (2 if ground_kind == "stone" else 4) + roundi(4. * pace)
	_burst(heel, ground_kind, amount, .35 + .57 * pace, -dir.slide(normal) * speed * .14, Plane(normal, at))


func _scooter(game,p:Vector3,motion:Vector3,speed:float,dt:float,on_ground:bool) -> void:
	var ride = game.scooter
	skid -= dt
	if speed<1.7 or skid>0:
		return
	var dir := motion.normalized()
	var at := p - dir*.33 + Vector3.UP*.09
	skid = .049
	if on_ground:
		ground_kind = _surface(game,p)
	if not on_ground:
		if ride.deck and ride.spin<1:
			var tip:=Vector3(.0,.0,.48).rotated(Vector3.UP,ride.spin*TAU+ride.yaw)
			_burst(p+Vector3.UP*.22+tip,"spark",2,.54,tip*.57)
		return
	if ride.brake>.37 or absf(ride.slip)>.22:
		if not skidding:
			skidding=true
			game.sound.cue("rush",-18)
		_burst(at,ground_kind,6,.76,-dir*speed*.25)
		if ground_kind=="stone":
			_burst(at,"spark",3,.49,-dir*speed*.29)
	else:
		skidding=false
		if ground_kind!="stone":
			_burst(at,ground_kind,5,.82,-dir*speed*.16)
	if ride.boost>.01:
		_burst(at,"spark",4,.76,-dir*speed*.31)


func _drive(game, p: Vector3, dt: float) -> void:
	var car = game.car
	var speed := absf(car.speed)
	skid -= dt
	if speed < 2 or skid > 0 or car.grounded_wheels < 1:
		return
	ground_kind = _surface(game,p)
	var soft := ground_kind in ["grass","sand","wet","snow"]
	skid = .066 if soft else .115
	if car.rush_time>.0:
		skid=.047
		for side:float in [-.58,.58]:
			var at:Vector3=p+car.global_basis*Vector3(side,.32,1.94)
			var fly:Vector3=car.global_basis*Vector3(side*.73,.33,speed*.215)
			_particle("flash",at,fly,.0,.19,Vector3(.051,.05,.32),Color("#74ffda"))
			_particle("mist",at-Vector3.UP*.12,fly*.24,-.31,.42,Vector3.ONE*.17,Color("#b9f0df93"))
	if not soft and not car.braking:
		return
	for side: float in [-.75, .75]:
		var pos: Vector3 = p + car.global_basis * Vector3(side,.13,1.26)
		_burst(pos, ground_kind, 8 if car.braking else 4, clampf(speed*.13,.45,1.55), car.global_basis.z*car.speed*.13)

func _advance(dt: float) -> void:
	var counts := {"chip":0,"flash":0,"mist":0,"star":0}
	for i in range(active.size()-1,-1,-1):
		var f := active[i]
		f.ttl -= dt
		if f.ttl <= 0:
			active[i] = active.back()
			active.pop_back()
			continue
		var t := 1.0 - float(f.ttl) / float(f.life)
		contacts += Grit.fly(f, dt)
		var dims: Vector3 = f.size
		var color: Color = f.color
		var basis := Basis.IDENTITY
		if f.type == "mist":
			dims *= t * 1.8 + .35
			color.a *= 1.0 - t
		elif f.type == "star":
			var pulse := .5 + .5 * cos(t * TAU * 2.)
			dims *= (1. + .22 * pulse) * (1. - smoothstep(.58, 1., t))
			basis = _view * Basis(Vector3.BACK, f.seed + (3.6 if f.seed < PI else -3.6) * t)
		elif f.type == "flash":
			dims *= pow(1-t,.75)
			if f.v.length_squared() > .000001 and absf(f.v.normalized().y)<.999:
				basis = Basis.looking_at(f.v,Vector3.UP)
		else:
			dims *= 1.0 - t*t
			if f.rest:
				var axis: Vector3 = f.bed.normal
				basis = Basis.looking_at(Vector3.FORWARD.slide(axis), axis) * Basis(Vector3.UP, f.seed)
			else:
				basis = Basis.from_euler(Vector3(t*5.0,f.seed+t*2,f.seed+t*9))
		var batch: MultiMesh = pools[f.type]
		var j := int(counts[f.type])
		batch.set_instance_transform(j, Transform3D(basis * Basis.from_scale(dims),f.pos))
		batch.set_instance_color(j,color)
		counts[f.type] = j+1
	for kind: String in pools:
		pools[kind].visible_instance_count = counts[kind]

func drive_camera(game, delta: float) -> void:
	var dt := minf(delta, .09)
	var pos: Vector3 = game.player.position
	var move := pos-previous
	var valid_motion := previous.is_finite() and move.length() < 4.0
	previous = pos
	move.y = 0
	elapsed += dt
	cooldown -= dt
	ambient_tick -= dt
	_chime_cooldown = maxf(.0, _chime_cooldown - dt)
	if _chime > .0:
		_chime = maxf(.0, _chime - dt)
		if _chime == .0:
			game.sound.cue("glint",lerpf(-26., -18., _chime_gain))
			_chime_cooldown = .31
			_chime_gain = .0
	var speed: float = absf(game.car.speed) if game.driving else Vector2(game.player.velocity.x, game.player.velocity.z).length()
	if not valid_motion:
		reset()
		previous = pos
		grounded = game.player.is_on_floor()
	elif game.driving:
		_drive(game,pos,dt)
	elif not game.player.seated and game.player.visible:
		_step(game,pos,move,speed,dt)
	if ambient_tick <= 0 and game.friday.room.is_empty() and not game.visit_was_inside and not game.raining:
		ambient_tick = .25 if game.quiet else .14
		var at: Vector3 = pos+Vector3(random.randf_range(-6,6),random.randf_range(.29,4),random.randf_range(-6,6))
		var leaf: bool = game.weather.season == 1
		var r := .062 if leaf else .014
		_particle("chip", at, Vector3(.48,-.73 if leaf else .11,-.3), 0, 3.0, Vector3(r,r*.56,r), _tone("leaf" if leaf else "pollen"))
	_view = game.camera.global_basis.orthonormalized()
	_advance(dt)
	current_speed = speed
	shock = move_toward(shock,0.0,dt*2.85)
	var accel := smoothstep(4.30, 6.25, speed)*4.8 if not game.driving else smoothstep(3,15,speed)*9.0
	if game.driving:
		accel+=smoothstep(.0,.5,game.car.rush_time)*5.
	elif game.scooter.active:
		accel=smoothstep(1.,12.,speed)*8.1+game.scooter.boost*1.9
	elif not game.driving:
		accel+=game.player.slide_weight*2.17+game.player.flow_bonus*2.15
	var cam: Camera3D = game.camera
	cam.fov = lerpf(cam.fov,63.0 + (0.0 if reduced else accel),1.0-exp(-dt*5.5))

	# Inertia and impacts now rotate about the optical centre.
	cam.h_offset=.0
	cam.v_offset=.0
