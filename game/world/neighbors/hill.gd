extends "res://world/market_hill.gd"

## Use the racing district's real terrain, architecture, atlas and distance
## culling. On foot the railings and carts are packed away. Garden beds and
## lamps move to the outside of the pavement, leaving a continuous path on
## either side of the road for the visitor.
const Facades := preload("res://world/neighbors/facades.gd")
const Kit := preload("res://world/neighbors/kit.gd")
const Urban := preload("res://world/brod/urban_mesh.gd")
const Performer := preload("res://world/neighbors/performer.gd")
const Decoration := preload("res://world/hill/festival.gd")
const Hours := preload("res://core/neighbors/hours.gd")
const WIDTH := [8.07,8.91,8.05]
const START := -18.
const STOP := 39.
var windows: Facades
var camera: Camera3D
var sun: DirectionalLight3D
var hero: Performer
var glow: OmniLight3D
var entries: Array
var spot := Vector2.ZERO # Across and along the course, in metres.
var to_door := {}
var chosen := {}
var elapsed := .0
var pace := .0
var direction := 1.
var clock := 0
var _face := .0
var _lamp_age := 0
var _look := Vector3.ZERO
var _eye := Vector3.ZERO
var _velocity := Vector2.ZERO
var _count := 0
var _minutes := -1
var _light_points: Array[Vector3] = []


class Pavement extends "res://world/hill/stock.gd":
	func street(id:String,s:float,x:float,height:float,angle:=.0,
			size:=Vector3.ONE,sight:=MIDDLE,banked:=false) -> void:
		if id in ["Apple","Blossom","Cypress","Bed"]:
			x = signf(x)*(10.19 if id!="Bed" else 10.089)
		super.street(id,s,x,height,angle,size,sight,banked)


func prepare(in_time:int) -> void:
	clock = in_time
	camera = Camera3D.new()
	camera.name = "Terraces"
	camera.near = .11
	camera.far = 820.
	camera.environment = Environment.new()
	add_child(camera)
	configure_environment(camera.environment,11.2)
	camera.make_current()
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = false
	add_child(sun)
	glow = OmniLight3D.new()
	glow.light_color = Color("#ffd49b")
	glow.omni_range = 9.4
	glow.shadow_enabled = false
	add_child(glow)
	hero = Performer.new()
	add_child(hero)
	hero.hero({"coat":Kit.paint(),"shadow":Kit.penumbra()})


func set_course(index:int,doors:Array,position_on_hill:Vector2,way:float) -> void:
	entries = doors
	direction = way
	spot = position_on_hill
	if not spot.is_finite():
		# Begin a few paces above a doorway, even on the orchard road
		# where the first row on the left only starts near the bend.
		var door: Dictionary = entries[0]
		spot = Vector2(signf(door.offset)*3.2,maxf(START,door.meters-5.))
	_velocity = Vector2.ZERO
	to_door = {}
	chosen = {}
	_light_points.clear()
	if is_instance_valid(windows):
		windows.free()
	windows = Facades.new()
	add_child(windows)
	build(Road.new(index))
	_minutes = -1
	_time()
	_face = -road.yaw(spot.y) + (PI if direction<.0 else .0)
	simulate(.0,Vector2.ZERO,false)


func build(course:Road) -> void:
	if is_instance_valid(_town):
		_town.free()
	_town = Node3D.new()
	_town.name = "Terraces"
	add_child(_town)
	road = course
	_paving.set_shader_parameter("district",road.id)
	_paving.set_shader_parameter("half_road",road.span)
	_paving.set_shader_parameter("distance_to_port",road.length)
	var sea := MeshInstance3D.new()
	var surface := PlaneMesh.new()
	surface.size = Vector2(2420.,2420.)
	sea.mesh = surface
	sea.material_override = _bay
	sea.position = Vector3(.0,Causeway.SEA_LEVEL,-road.length*.61)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_town.add_child(sea)
	Causeway.new().build(_town,road,_paving)
	_stock = Pavement.new(_town,road,_frontage)
	var fronts := preload("res://world/hill/fronts.gd").new()
	fronts.build(_stock)
	preload("res://world/hill/orchard.gd").new().build(_stock,fronts)
	_lanterns()
	_port = Port.new()
	_port.build(_stock)
	_skyline = Skyline.new()
	_skyline.build(_stock)
	_stock.finish()
	advance(spot.y,.0)


func _lanterns() -> void:
	var lights := Decoration.new()
	lights.stock = _stock
	lights.road = road
	lights._lamp()
	var silk := ShaderMaterial.new()
	silk.shader = preload("res://world/hill/pennants.gdshader")
	var y := -7.23
	var r := 0
	while y<road.length-27.:
		var left := Vector3.ZERO
		var right := Vector3.ZERO
		for side: int in [-1,1]:
			var offset: float = (WIDTH[road.id]+.618)*side
			# Keep lamp bases beside the entrance, never on its steps.
			var drift := y+side*1.99
			for e: Dictionary in entries:
				if signf(e.offset)==side and absf(e.meters-drift)<1.68:
					drift = e.meters+1.81
			_stock.street("QuayLantern",drift,offset,Causeway.WALK,-side*PI*.5)
			var top := road.pos(drift,offset,Causeway.WALK)+Vector3.UP*4.386
			_light_points.append(top-road.frame(drift).x*side*.78)
			if side==-1:
				left = top
			else:
				right = top
		if r%2==0:
			var metal := Urban.new()
			var flags := Urban.new()
			var point := left
			for i in 28:
				var t := (i+1)/28.
				var next := left.lerp(right,t)-Vector3.UP*sin(PI*t)*.773
				metal.beam(point,next,.017,Stock.IRON)
				var v := point.lerp(next,.17)
				var w := next.lerp(point,.17)
				var q := v.lerp(w,.5)-Vector3.UP*(.512+.06*cos(i))
				var tint: Color = Decoration.PENNANTS[(r+i)%Decoration.PENNANTS.size()]
				flags.quad(v,w,q,q,Vector3.BACK,Urban.SOLID,Vector2.ONE,tint)
				var n := flags.uv.size()
				flags.uv[n-4] = Vector2.ZERO
				flags.uv[n-3] = Vector2.RIGHT
				flags.uv[n-2] = Vector2(.5,1.)
				flags.uv[n-1] = Vector2(.5,1.)
				point = next
			var root := _stock.group(floori(y/Stock.STRETCH),Stock.MIDDLE)
			metal.finish(root,_stock.paint)
			flags.finish(root,silk)
		y += 18.61+1.86*cos(r*1.57)
		r += 1


func minutes() -> int:
	return mini(45,int(elapsed/4.))


func _time() -> void:
	var m := clock+minutes()
	if m==_minutes:
		return
	_minutes = m
	var night := Hours.night(m)
	var h := posmod(m,1440)/60.
	set_hour(lerpf(h,18.52,night))
	sun.rotation_degrees = sun_angles(_hour)
	sun.light_energy = lerpf(1.048,.212,night)
	sun.light_color = Color("#fff5dd").lerp(Color("#bbc8ff"),night)
	_environment.ambient_light_color = _environment.ambient_light_color.lerp(Color("#afc3ff"),night)
	_environment.ambient_light_energy = lerpf(.516,.349,night)
	_environment.fog_light_color = _environment.fog_light_color.lerp(Color("#515682"),night)
	_environment.background_energy_multiplier = lerpf(1.,.186,night)
	_frontage.set_shader_parameter("night",maxf(.041,night))
	glow.visible = night>.21
	glow.light_energy = night*1.46


func limit() -> float:
	return WIDTH[road.id]


func target(entry:Dictionary) -> Vector2:
	return Vector2(signf(entry.offset)*(limit()-.084),entry.meters)


func travel(entry:Dictionary) -> void:
	to_door = entry
	if entry.is_empty():
		return
	if spot.distance_to(target(entry))<.434:
		chosen = entry
		return
	if (entry.meters-spot.y)*direction< -2.54:
		direction = -direction


func ahead() -> Array[Dictionary]:
	var first := [{},{}]
	var best := Vector2(INF,INF)
	for item: Dictionary in entries:
		var offset: float = (item.meters-spot.y)*direction
		if offset< -4.7 or offset>20.8:
			continue
		var hand := int(item.offset>0.)
		var d: float = spot.distance_squared_to(target(item))
		if d<best[hand]:
			first[hand] = item
			best[hand] = d
	var result: Array[Dictionary] = []
	for i in 2:
		if not first[i].is_empty():
			result.append(first[i])
	if result.size()==2 and best.y<best.x:
		result.reverse()
	return result


func toward() -> Dictionary:
	if not to_door.is_empty():
		return to_door
	var front := ahead()
	if not front.is_empty():
		return front[0]
	var best := {}
	var distance := INF
	for entry: Dictionary in entries:
		var d := spot.distance_squared_to(target(entry))
		if d<distance:
			distance = d
			best = entry
	return best


func flip() -> void:
	to_door = {}
	direction = -direction
	_velocity = Vector2.ZERO
	_face = -road.yaw(spot.y)+(PI if direction<.0 else .0)
	_frame(.0)


func _surface(x:float) -> float:
	var d := absf(x)-road.span
	var curb := smoothstep(-.219,.031,d)
	return curb*lerpf(Causeway.KERB,Causeway.WALK,smoothstep(.229,.478,d))


func simulate(dt:float,motion:Vector2,fast:bool) -> bool:
	elapsed += dt
	_time()
	var left := dt
	var walked := .0
	while left>.0:
		var step := minf(left,1./70.)
		left -= step
		var intent := Vector2(motion.x,-motion.y)*direction
		if motion.length_squared()>.019:
			to_door = {}
		var rush := fast
		if not to_door.is_empty():
			var path := target(to_door)-spot
			if path.length()<.158:
				chosen = to_door
				break
			intent = path.normalized()
			rush = path.length()>4.92
		var drift := clampf(1.-road.curvature(spot.y)*spot.x,.713,1.52)
		var speed := 6.55 if rush else 3.178
		_velocity = _velocity.move_toward(intent*speed,step*(16.3 if rush else 21.6))
		var old := spot
		spot.x = clampf(spot.x+step*_velocity.x,-limit(),limit())
		spot.y = clampf(spot.y+step*_velocity.y/drift,START,road.length-STOP)
		var diff := spot-old
		walked += diff.length()
		if diff.length_squared()>.0000005:
			var aim := atan2(-diff.x,diff.y*drift)-road.yaw(spot.y)
			_face = lerp_angle(_face,aim,1.-exp(-step*15.45))
	pace = walked/maxf(.001,dt)
	hero.position = road.pos(spot.y,spot.x,_surface(spot.x))
	hero.rotation.y = _face
	hero.pose(pace,false,dt)
	hero.shadow.basis = Basis(Vector3.UP,-_face)*road.frame(spot.y)
	_frame(dt)
	advance(spot.y,dt)
	windows.hillside(hero.position,_minutes,entries,dt)
	_count += int(walked*1000.)
	var foot := _count/817
	var sound := foot!=_lamp_age
	_lamp_age = foot
	return sound


func _frame(dt:float) -> void:
	if glow.visible:
		var dist := INF
		for point:Vector3 in _light_points:
			var d := point.distance_squared_to(hero.position)
			if d<dist:
				glow.position = point
				dist = d
	var place := hero.position
	var axis := road.frame(spot.y)
	var distance := 5.84
	var back := road.pos(spot.y-distance*direction,spot.x*.711,_surface(spot.x))
	var focus := place+Vector3.UP*1.21-axis.z*1.97*direction
	var eye := back+Vector3.UP*3.367
	var blend := 1.-exp(-dt*15.67) if dt>.0 else 1.
	_eye = _eye.lerp(eye,blend)
	_look = _look.lerp(focus,blend)
	camera.fov = 56.08 if get_viewport().get_visible_rect().size.aspect()>1.05 else 69.
	camera.position = _eye
	camera.look_at(to_global(_look),Vector3.UP)


func project(entry:Dictionary) -> Vector2:
	var p := to_global(entry.at+entry.normal*.22+Vector3.UP*1.85)
	if camera.is_position_behind(p):
		return Vector2.INF
	return camera.unproject_position(p)

