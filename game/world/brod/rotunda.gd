extends Node3D

## A streamed circular court in Solnechny Brod. The original parcel marks
## the fountain. brod_plaza is the southern meeting point five metres on.
const B := preload("res://world/brod/urban_mesh.gd")
const Finish := preload("res://world/brod/finishes.gd")
const Spring := preload("res://world/brod/rotunda_spring.gd")
const Garden := preload("res://world/brod/rotunda_garden.gd")
const MOSAIC := preload("res://world/brod/rotunda_tiles.gdshader")
const RISE := .278
const RADIUS := 11.682
const OUTSIDE := 13.64
const SECTORS := 96
var _frontage: ShaderMaterial
var _stone: ShaderMaterial
var _pool: ShaderMaterial
var _bulbs: Array[OmniLight3D] = []
var _next := .0
var _night := -1.
var _wet := -1.
var _cold := -1.


func build(parent: Node3D, body: StaticBody3D, at: Vector3, title: String) -> void:
	name = "BrodRotunda"
	position = at+Vector3.UP*RISE
	parent.add_child(self)
	var palette = null
	var terrain = null
	# Reuse the streamed civic materials, including the same weather clock
	# as the station. No copy of the texture atlas or global scene lookup.
	var regions := parent.get_parent()
	if is_instance_valid(regions) and regions.get("_dress")!=null:
		palette = regions._dress._civic
		terrain = regions._terrain
	if palette==null:
		palette = preload("res://world/brod/civic_places.gd").new()
	_frontage = palette._paint
	var b := B.new()
	_court(b,terrain)
	_pool = Spring.new().build(self,b)
	var planting := Garden.new()
	planting.build(self,b,title)
	b.flush_draw(self,_frontage,"Bronze, lime and summer beds")
	# Keep colliders in the parcel's regular static body. This preserves
	# both its collision masks and the teardown order on stream-out.
	for child: CollisionShape3D in b.body.get_children():
		b.body.remove_child(child)
		child.position += position
		child.set_meta("rotunda",true)
		body.add_child(child)
	b.body.free()
	B.haloes(self,b.bulbs,1.116,palette._halo)
	if DisplayServer.get_name()!="headless":
		for spot: Vector3 in planting.lanterns:
			_glow(spot,Color("#ffdb91"),5.66,.91)
		_glow(Vector3.UP*1.763,Color("#85f6ff"),4.75,.75)
	refresh()


func _court(b: B, terrain) -> void:
	# A low-angle apron meets the existing terrain under the grass and
	# sidewalks. Its physical triangles follow the edge of the paving.
	var points := PackedVector3Array([Vector3.ZERO])
	var normals := PackedVector3Array([Vector3.UP])
	var indices := PackedInt32Array()
	var faces := PackedVector3Array()
	for i in SECTORS:
		var angle := i*TAU/SECTORS
		var out := Vector3(cos(angle),.0,sin(angle))
		var rim := out*OUTSIDE
		if terrain!=null:
			var p := position+rim
			rim.y = float(terrain.footing(p.x,p.z))-position.y-.023
		else:
			rim.y = -RISE
		points.append(out*RADIUS)
		points.append(rim)
		normals.append(Vector3.UP)
		normals.append((Vector3.UP-out*rim.y/(OUTSIDE-RADIUS)).normalized())
		var a := i*2+1
		var c := ((i+1)%SECTORS)*2+1
		indices.append_array(PackedInt32Array([0,a,c,a,a+1,c+1,a,c+1,c]))
	# An unbroken top gives a player returning on an old save one upward
	# contact normal. A fan of collision triangles can push a capsule
	# sideways along spoke edges if the old terrain was lower.
	var slab := CylinderShape3D.new()
	slab.radius = RADIUS
	slab.height = .371
	var pad := CollisionShape3D.new()
	pad.name = "Inlaid paving"
	pad.shape = slab
	pad.position.y = -.5*slab.height
	b.body.add_child(pad)
	for i in SECTORS:
		for k in range(3,9):
			faces.append(points[indices[9*i+k]])
	var ground := ConcavePolygonShape3D.new()
	ground.set_faces(faces)
	var hull := CollisionShape3D.new()
	hull.name = "Sloping edge"
	hull.shape = ground
	b.body.add_child(hull)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	_stone = ShaderMaterial.new()
	_stone.shader = MOSAIC
	_stone.set_shader_parameter("surfaces",Finish.SURFACES)
	_stone.set_shader_parameter("fronts",Finish.FRONTS)
	var court := MeshInstance3D.new()
	court.name = "Sun and river mosaic"
	court.mesh = mesh
	court.material_override = _stone
	court.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(court)


func _glow(spot: Vector3, shade: Color, span: float, power: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.light_color = shade
	lamp.light_energy = power
	lamp.shadow_enabled = false
	lamp.position = spot
	lamp.omni_range = span
	lamp.omni_attenuation = 1.128
	lamp.set_meta("watts",power)
	lamp.hide()
	add_child(lamp)
	_bulbs.append(lamp)


func _factor(field: String) -> float:
	var value: Variant = _frontage.get_shader_parameter(field)
	return .0 if value==null else float(value)


func refresh() -> void:
	var dark := _factor("night")
	var wet := _factor("wet")
	var cold := 1. if _factor("season")==2. else .0
	if dark!=_night or wet!=_wet or cold!=_cold:
		_night = dark
		_wet = wet
		_cold = cold
		_stone.set_shader_parameter("night",dark)
		_stone.set_shader_parameter("wet",wet)
		_stone.set_shader_parameter("winter",cold)
		_pool.set_shader_parameter("night",dark)
		_pool.set_shader_parameter("winter",cold)
	if _bulbs.is_empty():
		return
	var camera := get_viewport().get_camera_3d()
	var near := is_instance_valid(camera) and camera.global_position.distance_squared_to(global_position)<44.*44.
	for light: OmniLight3D in _bulbs:
		var intensity := .0
		if near and dark>.012:
			var reach := camera.global_position.distance_to(light.global_position)
			intensity = (1.-smoothstep(14.,27.,reach))*dark*float(light.get_meta("watts"))
		light.visible = intensity>.009
		if light.visible:
			light.light_energy = intensity


func _process(delta: float) -> void:
	_next -= delta
	if _next<=.0:
		_next = .173
		refresh()

