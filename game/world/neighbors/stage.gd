extends Node3D

const Ginger := preload("res://world/neighbors/ginger.gd")
const Apartment := preload("res://world/neighbors/apartment.gd")
const Items := preload("res://world/neighbors/items.gd")
const Run := preload("res://core/neighbors/run.gd")
const Plan := preload("res://core/neighbors/plan.gd")
const Kit := preload("res://world/neighbors/kit.gd")
const Landing := preload("res://world/neighbors/landing.gd")
const Performer := preload("res://world/neighbors/performer.gd")
const Television := preload("res://world/neighbors/television.gd")
var camera: Camera3D
var sun: DirectionalLight3D
var hero: Performer
var landings := {}
var cast := {}
var units := {}
var palette := {}
var reduced := false
var touch := false
var _env: Environment
var _focus := Vector3.ZERO
var _eye := Vector3.ZERO
var _angle := 48.
var _hour := -1
var _busy := false
var _cat: Ginger
var _cat_flat := -1
var _held: Node3D
var _held_kind := ""
var _prop: Node3D
var _prop_kind := ""
var _shade := .0


static func _lamp(color: Color,light: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = light
	return mat


func build(run: Run,calm: bool,tactile: bool) -> void:
	reduced = calm
	touch = tactile
	var shine := ShaderMaterial.new()
	shine.shader = preload("res://world/brod/window_light.gdshader")
	palette = {"sunlight":shine,"coat":Kit.paint(),"shadow":Kit.penumbra(),"view":Kit.glass(),
		"sleeping":_lamp(Color("#428ca4"),.533),
		"active":_lamp(Color("#ffcd74"),1.43),"dormant":_lamp(Color("#215755"),.104)}
	_camera_setup()
	hero = Performer.new()
	add_child(hero)
	hero.hero(palette)
	_level(run.level,run)
	pose(run,.0)
	camera.make_current()


func _camera_setup() -> void:
	camera = Camera3D.new()
	camera.name = "PorchCamera"
	camera.near = .063
	camera.far = 38.
	camera.fov = _angle
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color("#56454a")
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_sky_contribution = .0
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	camera.environment = _env
	add_child(camera)
	sun = DirectionalLight3D.new()
	sun.name = "Diffuse"
	sun.rotation_degrees = Vector3(-37.,-28.,.0)
	sun.shadow_enabled = false
	add_child(sun)


func _time(run: Run) -> void:
	if _hour==run.now():
		return
	_hour = run.now()
	var n := run.darkness
	palette.coat.set_shader_parameter("night",n)
	palette.sunlight.set_shader_parameter("brightness",.768*(1.-n))
	palette.sunlight.set_shader_parameter("warmth",n)
	palette.view.set_shader_parameter("daylight",1.-n)
	palette.view.set_shader_parameter("dusk",sin(n*PI))
	_env.ambient_light_color = Color("#f0dfcd").lerp(Color("#b5c6ec"),n)
	_env.ambient_light_energy = lerpf(.486,.302,n)
	sun.light_color = Color("#ffebca").lerp(Color("#a7bfec"),n)
	sun.light_energy = lerpf(.643,.287,n)


func _level(i: int,run: Run) -> Landing:
	if not landings.has(i):
		var main := Landing.new()
		add_child(main)
		landings[i] = main
		main.build(i,run.home,palette)
	return landings[i]


func _camera_pose(run: Run,dt: float) -> void:
	var p := run.position
	var hand := signf(p.x)
	var opening: float = smoothstep(.037,.986,run.swing[run.flat_at(int(hand))])
	var outside := lerpf(smoothstep(2.166,4.066,absf(p.x)),smoothstep(1.119,3.943,absf(p.x)),opening)
	var interior := lerpf(4.734,6.157,smoothstep(3.76,7.33,absf(p.x)))
	var target_x := lerpf(p.x*.496,interior*hand,outside)
	var face_x := lerpf(p.x*.237,hand*5.79,outside)
	var h := 2.046+.387*outside
	var desired := Vector3(target_x,p.y+1.03,p.z-.845-.127*outside)
	var eye := Vector3(face_x,p.y+h,p.z+4.63)
	var angle := lerpf(48.,50.,outside)
	if run.state=="steps":
		var t := run.flight
		var approach := smoothstep(.0,.126,t)*(1.-smoothstep(.876,1.,t))
		var slope := t if run.rising else 1.-t
		var high := smoothstep(.244,.578,slope)
		eye = eye.lerp(Vector3(p.x*.863,p.y+1.995+high*1.298,p.z+3.612),approach)
		desired = desired.lerp(p+Vector3(.0,1.103,-.381),approach)
		angle += 6.*approach
	if run.state=="knock" or run.state=="pick_ready":
		var t := smoothstep(.0,.312,run.age)*(1.-smoothstep(.27,.931,opening))
		eye.x = lerpf(eye.x,-hand*.405,t)
		eye.z -= t*.488
		desired.x = lerpf(desired.x,hand*1.92,t)
		desired.y += t*.212
	if run.favor:
		var side_ := run.favor.hand
		match run.favor.kind:
			"leak":
				desired = Vector3(Plan.DROP.x*side_,p.y+1.602,.584)
				eye = Vector3(3.48*side_,p.y+2.821,4.672)
				angle = 45.
			"disc":
				desired = Vector3(6.047*side_,p.y+1.156,.427)
				eye = Vector3(4.169*side_,p.y+2.63,4.481)
				angle = 43.
			"post":
				desired = Vector3(.0,p.y+1.34,.636)
				eye = Vector3(-1.619,p.y+2.384,4.87)
				angle = 41.
			"pick":
				desired = Vector3(2.146*side_,p.y+1.315,Plan.Z)
				eye = Vector3(-.674*side_,p.y+2.061,5.416)
				angle = 42.
	if run.state=="lift":
		desired = Vector3(7.324*hand,p.y+1.032,2.005)
		eye = Vector3(5.556*hand,p.y+2.119,5.167)
		angle = 43.
	var viewport := get_viewport().get_visible_rect().size
	var ratio := viewport.x/maxf(1.,viewport.y)
	if ratio<1.46:
		angle += minf(17.,(1.46-ratio)*33.)
	var snap := 1. if dt<=.0 else 1.-exp(-dt*(15.61 if run.state=="steps" else 10.793))
	_eye = _eye.lerp(eye,snap)
	_focus = _focus.lerp(desired,snap)
	_angle = lerpf(_angle,angle,snap)
	camera.position = _eye
	camera.fov = _angle
	camera.look_at(to_global(_focus),Vector3.UP)


func pose(run: Run,dt: float) -> void:
	_time(run)
	_level(run.level,run)
	if run.state in ["approach","steps"]:
		_level(run.to_level,run)
	_camera_pose(run,dt)
	for landing: Landing in landings.values():
		landing.pose(run,_eye.x)
	hero.move_player(run,dt)
	for index in run.opened.size():
		if not run.opened[index]:
			if cast.has(index):
				cast[index].hide()
			continue
		if not units.has(index):
			var landing := _level(index/2,run)
			var room := Apartment.new()
			landing.wings[index%2].add_child(room)
			room.build(index,run.home,palette)
			units[index] = room
		units[index].pose(run)
		var face: Dictionary = run.home.data(index)
		if not face.away and not cast.has(index):
			var guest := Performer.new()
			add_child(guest)
			guest.tenant(face,palette)
			cast[index] = guest
		if cast.has(index):
			cast[index].live(run,dt)
	_objects(run)
	_ginger(run,dt)


func _ginger(run: Run,dt: float) -> void:
	if run.carrying()=="cat" and not _cat:
		_cat = Ginger.new()
		add_child(_cat)
		_cat.build(palette)
		_cat_flat = run.cargo.origin
	if _cat:
		if run.carrying()=="cat":
			if _cat_flat!=run.cargo.origin:
				_cat_flat = run.cargo.origin
			_cat.show()
			_cat.pose(run.cargo.cat,run.cargo.cat_v,run.feet,run.level,
				run.cargo.scared,false,dt)
		elif run.helped.has(_cat_flat) and _cat_flat/2==run.level:
			_cat.show()
			var mat := Plan.mirror(Plan.MAT,Plan.side(_cat_flat))
			_cat.pose(mat,Vector2.ZERO,run.feet,run.level,.0,true,dt)
			_cat.position.y += .157
		else:
			_cat.hide()


func _objects(run: Run) -> void:
	var holding := run.carrying()
	var flying := ""
	if run.favor and run.favor.kind in ["leak","post"]:
		holding = run.favor.kind
		if holding=="post" and run.favor.flying:
			flying = "mail"
		if holding=="leak" and run.favor.drip>.0:
			flying = "drop"
	if holding!=_held_kind:
		if is_instance_valid(_held):
			_held.hide()
			_held.queue_free()
			_held = null
		_held_kind = holding
		if holding!="":
			_held = Television.make(run.cargo.receiver.model,run.cargo.durability) if holding=="tv" else Items.make(holding,palette.coat)
			hero.item.add_child(_held)
			if holding=="tv":
				_held.rotation.y = PI
	if holding=="tv":
		Television.set_condition(_held,run.cargo.durability)
		# Follow the real cabinet and both hand joints through the lift.
		# The idle receiver is hidden by Apartment.pose on the same frame.
		if run.state=="lift" and units.has(run.flat):
			var shelf: Node3D = units[run.flat].receiver
			if is_instance_valid(shelf):
				var start := hero.item.global_transform.affine_inverse()*shelf.global_transform
				var end := Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)
				var u := smoothstep(.645,1.10,run.age)
				_held.transform = start.interpolate_with(end,u)
				_held.position.y += .088*sin(PI*u)
		else:
			_held.transform = Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)
	if flying!=_prop_kind and not flying.is_empty():
		if _prop:
			_prop.queue_free()
		_prop = Items.make(flying,palette.coat)
		add_child(_prop)
		_prop_kind = flying
	if _prop:
		_prop.visible = not flying.is_empty()
		if _prop.visible:
			_prop.position = run.favor.marker+Vector3.UP*run.level*Plan.STORY
			if flying=="mail":
				_prop.rotation = Vector3(-.26*sin(run.favor.flight*PI),run.favor.flight*TAU,.0)


func point(at: Vector3) -> Vector2:
	return camera.unproject_position(to_global(at))


func on_screen(at: Vector3) -> bool:
	return not camera.is_position_behind(to_global(at))


func actor(index: int) -> Node3D:
	return cast.get(index,hero)


func react(_run: Run,_ev: Dictionary) -> void:
	pass

