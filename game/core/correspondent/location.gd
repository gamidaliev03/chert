extends RefCounted

## A temporary visual layer at the real town address. Keep the street camera
## and the player's physical position. Only the editor's portrait is filmed
## separately. All large moving pieces and people share the street World3D.
const Stage := preload("res://core/serial_field_stage.gd")
const Assignment := preload("res://sim/serial_assignment.gd")
const Actor := preload("res://characters/street_skin.gd")
const Wardrobe := preload("res://characters/wardrobe.gd")
const LAYER := 1 << 19
var stage: Stage
var camera: Camera3D
var active := false
var focus := Vector3.ZERO
var editor: Actor
var _old := {}
var _lights := []
var _screen := Vector2(1280, 720)
var _ratio := 1.778
var _reduced := false
var _fresh := true
var _last_event := -1
var _zoom := 1.


func install(game, scene: Stage, at: Vector3, reduced: bool) -> void:
	stage = scene
	_reduced = reduced
	camera = game.camera
	_old = {"t":camera.global_transform, "mask":camera.cull_mask, "keep":camera.keep_aspect,
		"fov":camera.fov, "near":camera.near, "far":camera.far, "env":camera.environment,
		"projection":camera.projection, "size":camera.size, "frustum":camera.frustum_offset,
		"v":camera.v_offset, "h":camera.h_offset}
	# Volumetric effects and an existing headlight should not illuminate a
	# street performance twice. These lights are restored on every exit path.
	for source in game.find_children("*", "Light3D", true, false):
		var light := source as Light3D
		if light.get_world_3d() == game.get_world_3d() and light.light_cull_mask & LAYER:
			_lights.append([light, light.light_cull_mask])
			light.light_cull_mask &= ~LAYER
	stage.eye.reparent(stage.view, false)
	_portrait()
	# Reparent before laying out IK. This also keeps the race in place when
	# the player arrives by train or bus at large world coordinates.
	stage.root.reparent(game, false)
	stage.root.name = "CorrespondentLocation"
	stage.root.top_level = true
	stage.root.global_position = at
	_stamp(stage.root)
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("#95d5de")
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_sky_contribution = .0
	sky.ambient_light_color = Color("#e1edff")
	sky.ambient_light_energy = .52
	camera.environment = sky
	camera.cull_mask = LAYER
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.near = .16
	camera.far = 78.
	camera.v_offset = .0
	camera.h_offset = .0
	camera.fov = 56.
	active = true


func _stamp(node: Node) -> void:
	if node is Light3D:
		node.layers = LAYER
		node.light_cull_mask = LAYER
		node.shadow_caster_mask = LAYER
		node.light_energy = .68
	elif node is VisualInstance3D:
		node.layers = LAYER
	elif node is CollisionObject3D:
		node.collision_layer = 0
		node.collision_mask = 0
	for child in node.get_children():
		_stamp(child)


func _portrait() -> void:
	var inset := stage.view
	inset.size = Vector2i(160, 160)
	inset.transparent_bg = true
	inset.world_3d.environment.ambient_light_energy = .8
	var lamp := DirectionalLight3D.new()
	inset.add_child(lamp)
	lamp.rotation_degrees = Vector3(-24., 23., 0.)
	lamp.light_color = Color("#fff1d9")
	lamp.light_energy = .89
	var anchor := Node3D.new()
	inset.add_child(anchor)
	editor = Actor.new()
	anchor.add_child(editor)
	if stage._staff.size() >= 3:
		var resident: Dictionary = stage._staff[2]
		var look := Wardrobe.look(resident)
		editor.setup(look.model)
		editor.personality(str(resident.id), int(resident.age))
		editor.batch_street_rig(look, false)
	else:
		editor.setup("foreman")
	editor.set_person_solid(false)
	editor.rotation.y = PI-.18
	editor.pose(.0, false, .0)
	var top := editor.find_child("Head_*", true, false) as Node3D
	var height := clampf(top.global_position.y, 1.3, 1.84) if top else 1.57
	var gaze := Vector3(.0, height - .012, .0)
	stage.eye.size = .677
	stage.eye.position = gaze + Vector3(0.,.09,2.6)
	stage.eye.look_at(gaze)
	stage.eye.current = true


func resize(size: Vector2) -> void:
	_screen = size
	_ratio = size.x / maxf(size.y, 1.)
	_fresh = true


func reset() -> void:
	_zoom = 1.
	_last_event = -1
	_fresh = true


func frame(dt: float, t: float, idle: float, steer: float, done: float) -> void:
	if not active:
		return
	var run := stage.run
	var nudge := .0 if _reduced else clampf(run.speed*.062+steer*.15, -.45, .45)
	var centre := Vector3.ZERO
	var width := 18.
	var height := 8.5
	var angle := 18.
	var side := .0
	match run.mode:
		Assignment.ROAD:
			centre = Vector3(run.x*.20+nudge, 2.46 if run.prop=="cabin" else 1.61, .0)
			side = .19
			width = 18.2
			height = 8.4
			angle = 18.5
		Assignment.RIVER:
			centre = Vector3(run.x*.19+nudge,.12,lerpf(2.43,-2.45,run.progress / Assignment.RUNWAY))
			side = .06
			width = 19.45
			height = 10.6
			angle = 36.
		Assignment.MAGNET:
			centre = Vector3(run.x*.14+nudge, 3.62, .0)
			width = 18.15
			height = 10.19
			angle = 14.
		Assignment.TRAY:
			centre = Vector3(run.x*.12+nudge, 2.96, .08)
			width = 18.15
			height = 9.2
			angle = 16.
	if _reduced:
		centre.x = .0
		if run.mode == Assignment.RIVER:
			centre.z = 1.47
	var outro := smoothstep(.08, .9, done) if not _reduced else .0
	if run.result >= 0:
		centre.x = lerpf(centre.x, run.x*.76, outro)
		side = lerpf(side,.32,outro)
	var lag := 1.-exp(-dt*6.)
	var aim_scale := 1.-.18*outro
	if idle > 0. and not _reduced:
		side += .018*sin(idle*.72)
	if _fresh:
		focus = centre
		_zoom = aim_scale
	else:
		focus = focus.lerp(centre, lag)
		_zoom = lerpf(_zoom,aim_scale,lag)
	_fresh = false
	# Keep both destinations on screen on 4:3 and on wide phones.
	var span := maxf(width, height * _ratio)
	var dist := span * _zoom / (2.*tan(deg_to_rad(camera.fov*.5)))
	var pitch := deg_to_rad(angle)
	var delta := Vector3(sin(side)*cos(pitch),sin(pitch),cos(side)*cos(pitch))*dist
	var goal := stage.root.to_global(focus)
	camera.global_position = goal + delta
	camera.look_at(goal)
	if run.event != _last_event:
		editor.gesture("receive" if run.result == 1 else "wave")
		_last_event = run.event
	editor.rotation.y = PI-.12 + (.0 if _reduced else .11*sin(t*1.75))
	editor.pose(.0, false, dt)


func project(where: Vector3) -> Vector2:
	return camera.unproject_position(stage.root.to_global(where))


func world_x(pixel: float, run: Assignment) -> float:
	# Resolve a drag against the rail or waterline actually under the object.
	var z := Stage.START_Z - run.progress if run.mode == Assignment.RIVER else .0
	var y := 3.4 if run.mode == Assignment.MAGNET else .85
	var a := project(Vector3(-6.,y,z))
	var b := project(Vector3(6.,y,z))
	var point := Vector2(pixel,lerpf(a.y,b.y,(pixel-a.x)/maxf(1.,b.x-a.x)))
	var ray := camera.project_ray_normal(point)
	if absf(ray.z) < .001:
		return run.x
	var origin := stage.root.to_local(camera.project_ray_origin(point))
	return clampf(origin.x + ray.x*(z-origin.z)/ray.z, -8., 8.)


func release() -> void:
	if not active:
		return
	active = false
	if is_instance_valid(camera) and camera.is_inside_tree():
		camera.cull_mask = _old.mask
		camera.projection = _old.projection
		camera.keep_aspect = _old.keep
		camera.near = _old.near
		camera.far = _old.far
		camera.environment = _old.env
		camera.h_offset = _old.h
		camera.v_offset = _old.v
		camera.fov = _old.fov
		camera.size = _old.size
		camera.frustum_offset = _old.frustum
		camera.global_transform = _old.t
	for pair in _lights:
		if is_instance_valid(pair[0]):
			pair[0].light_cull_mask = pair[1]
	_lights.clear()
	if is_instance_valid(stage.root):
		stage.root.hide()
		stage.root.queue_free()
