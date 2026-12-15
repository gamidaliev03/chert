extends Node3D

const Solids := preload("res://world/prop_solids.gd")

const POOL := preload("res://world/lamp_pool.gdshader")
const REFLECTION := preload("res://world/river_reflection.gdshader")
const WATER := -0.42
const COLORS := {
	"timber": "#63594b", "edge": "#8d7a64", "iron": "#45504c", "rust": "#775b43",
	"pebble": "#8e8a73", "sand": "#b2a18a", "wall": "#8b8880", "roof": "#60575a",
	"reed": "#838258", "woodland": "#455c57", "shrub": "#596850", "distant_leaf": "#4e5e57",
	"brass": "#a9916a", "placard": "#4a5953", "iron_red": "#90584b",
}
const TRAIL := [
	Vector2(36.0, 10.6), Vector2(33.9, 9.00), Vector2(33.5, 7.30), Vector2(31.81, 6.00),
	Vector2(30.1, 4.40), Vector2(27.8, 3.58), Vector2(26.0, 2.70),
	Vector2(25.0, 1.54), Vector2(25.0, 0.68),
]
const TRAIL_LEVELS := [-0.118, -0.055, -0.026, -0.043, -0.063, -0.087, -0.113, -0.119, -0.112]

var _footway := StaticBody3D.new()
var _near: Callable
var _far: Callable
var _near_height: Callable
var _far_height: Callable
var _materials := {}
var _batches := {}
var _stock := {}
var _lamps: Array[OmniLight3D] = []
var _markers: Array[StandardMaterial3D] = []
var _reflections: Array[ShaderMaterial] = []
var _lamp_pool := ShaderMaterial.new()
var _pebble := StandardMaterial3D.new()


func configure(near: Callable, far: Callable, near_height: Callable, far_height: Callable) -> void:
	_near = near
	_far = far
	_near_height = near_height
	_far_height = far_height
	_lamp_pool.shader = POOL
	_pebble.vertex_color_use_as_albedo = true
	_pebble.roughness = 0.94
	_trail()
	_post(_bank(33.88, 8.7) + Vector3(1.8, 0.0, 0.0), 2.88, "amber", true)
	_post(_bank(26.92, 1.25), 1.22, "amber", false)
	_post(_bank(23.54, 1.33), 1.22, "amber", false)
	_route_sign(_bank(34.864, 6.88), "К МОСТКАМ", 0.23)
	_route_sign(_bank(21.541, 2.719), "РЕЧНАЯ СТОЯНКА", 0.25)
	_pump_house(55.0)
	_bank_marker(81.0)
	_bank_marker(108.0)
	_buoy(61.0)
	_footslope()
	_flush()
	set_dusk(0.0)


func set_dusk(level: float) -> void:
	var light_amount := smoothstep(0.29, 1.0, level)
	for lamp in _lamps:
		lamp.light_energy = light_amount * 1.19
	for marker in _markers:
		marker.emission_energy_multiplier = light_amount * 0.87 + 0.10
	for reflected in _reflections:
		reflected.set_shader_parameter("light_amount", light_amount)
	_lamp_pool.set_shader_parameter("intensity", light_amount * 0.40)


func _trail() -> void:
	var base := SurfaceTool.new()
	base.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points: Array[Vector3] = []
	for index in TRAIL.size():
		var link: Vector2 = TRAIL[index]
		var at := _bank(link.x, link.y)
		at.y = TRAIL_LEVELS[index]
		points.append(at)
	for index in range(points.size() - 1):
		var a := points[index]
		var b := points[index + 1]
		var center0 := (b - points[maxi(0, index - 1)]).cross(Vector3.UP).normalized()
		var center1 := (points[mini(points.size() - 1, index + 2)] - a).cross(Vector3.UP).normalized()
		var size := lerpf(0.80, 0.65, float(index) / (points.size() - 1))
		var terrace := Color("#837762").lerp(Color("#998c73"), 0.36 + 0.22 * sin(index * 11.0))
		var outside := Color("#78705a")
		var row := [
			a + center0 * size, a + center0 * size * 0.64,
			a - center0 * size * 0.64, a - center0 * size,
			b + center1 * size, b + center1 * size * 0.64,
			b - center1 * size * 0.64, b - center1 * size,
		]
		var gravel := [outside, terrace, terrace, outside]
		for lane in 3:
			_quad(base, [row[lane], row[lane + 1], row[lane + 4], row[lane + 5]],
				[gravel[lane], gravel[lane + 1], gravel[lane], gravel[lane + 1]])
		for pebble_index in 7:
			var drift := sin(index * 12.01 + pebble_index * 3.52) * 0.78
			var placement := a.lerp(b, (pebble_index + 0.45) / 7.0) + center0 * drift * size
			_put("rock", "sand" if pebble_index % 3 == 0 else "edge", placement + Vector3.UP * 0.003,
				Vector3(0.074, 0.018, 0.054), Basis(Vector3.UP, pebble_index * 0.82))
		for side in [-1.0, 1.0]:
			var scatter := _floor_edge(a + center0 * size * (side * 1.29))
			_put("rock", "pebble", scatter + Vector3.UP * 0.027,
				Vector3(0.20 + 0.086 * (index % 3), 0.064, 0.18), Basis(Vector3.UP, index * 0.81))
	base.generate_normals()
	base.index()
	var walkway := base.commit()
	_draw(walkway, _pebble)
	_footway.name = "LandingTrail"
	var support := CollisionShape3D.new()
	support.shape = walkway.create_trimesh_shape()
	_footway.add_child(support)
	add_child(_footway)


func _route_sign(at: Vector3, caption: String, yaw: float) -> void:
	_box("timber", at + Vector3.UP * 0.53, Vector3(0.089, 1.06, 0.091))
	Solids.box(_footway,at+Vector3.UP*.53,Vector3(.089,1.06,.091))
	var mount := Basis(Vector3.UP, yaw)
	Solids.box(_footway,at+Vector3.UP*1.14,Vector3(1.22,.25,.088),mount)
	_put("box", "placard", at + Vector3.UP * 1.14, Vector3(1.22, 0.25, 0.088), mount)
	var label := Label3D.new()
	label.position = at + Vector3.UP * 1.143 + mount * Vector3(0, 0, 0.049)
	label.rotation.y = yaw
	label.font_size = 41
	label.pixel_size = 1.13 / (maxi(caption.length(), 10) * 23.0)
	label.text = caption
	label.modulate = Color("#f1dcc0")
	label.outline_size = 0
	add_child(label)


func _post(at: Vector3, height: float, tint: String, street: bool) -> void:
	var post_color := "iron" if street else "timber"
	_box("pebble", at + Vector3.UP * 0.063, Vector3(0.25, 0.127, 0.25))
	_box(post_color, at + Vector3.UP * height * 0.5, Vector3(0.092, height, 0.10))
	Solids.box(_footway,at+Vector3.UP*height*.5,Vector3(.092,height,.10))
	var center := at + Vector3.UP * height
	if street:
		var holder := at + Vector3(-0.45, height + 0.12, -0.12)
		_beam("iron", center - Vector3.UP * 0.18, holder, 0.075)
		center = holder
	_box("iron", center + Vector3.UP * 0.16, Vector3(0.402, 0.09, 0.346))
	_box(tint, center + Vector3.UP * 0.064, Vector3(0.235, 0.139, 0.221))
	_box("iron", center - Vector3.UP * 0.022, Vector3(0.27, 0.044, 0.27))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_box("iron", center + Vector3(sx * 0.11, 0.069, sz * 0.104), Vector3(0.023, 0.157, 0.023))
	if street or at.x > 26.0:
		var lamp := OmniLight3D.new()
		lamp.position = center + Vector3.DOWN * 0.105
		lamp.light_color = Color("#ffc891")
		lamp.omni_range = 5.72 if street else 4.02
		lamp.omni_attenuation = 1.25
		add_child(lamp)
		_lamps.append(lamp)
	if street:
		var mesh := PlaneMesh.new()
		mesh.size = Vector2(5.85, 4.80)
		var glow := MeshInstance3D.new()
		glow.mesh = mesh
		glow.position = Vector3(center.x - 0.31, maxf(at.y, -0.009) + 0.042, center.z)
		glow.material_override = _lamp_pool
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(glow)


func _pump_house(x: float) -> void:
	var base := _far_ground(x, 6.8)
	_box("wall", base + Vector3.UP * 1.38, Vector3(5.86, 2.76, 4.47), true)
	_box("pebble", base + Vector3.UP * 0.23, Vector3(6.02, 0.46, 4.64), true)
	_put("roof", "roof", base + Vector3.UP * 3.11, Vector3(6.24, 1.23, 4.85), Basis.IDENTITY)
	_box("iron", base + Vector3(-2.12, 3.44, -0.82), Vector3(0.28, 1.11, 0.31))
	for offset in [-1.67, 1.67]:
		_box("timber", base + Vector3(offset, 1.70, 2.254), Vector3(0.98, 0.71, 0.13))
		_box("amber", base + Vector3(offset, 1.70, 2.333), Vector3(0.83, 0.55, 0.031))
		_box("iron", base + Vector3(offset, 1.69, 2.362), Vector3(0.047, 0.601, 0.025))
	_box("timber", base + Vector3(0, 1.02, 2.265), Vector3(0.88, 2.02, 0.107))
	var landing := Vector3(x - 0.13, WATER + 0.27, float(_far.call(x)) + 0.46)
	_box("timber", landing, Vector3(2.5, 0.11, 4.39), true)
	for side in [-1, 1]:
		for z in [-1.79, 1.67]:
			_box("iron", landing + Vector3(side * 1.10, 0.07, z), Vector3(0.109, 0.73, 0.115))
	_post(landing + Vector3(-1.18, 0.0, 1.42), 2.39, "amber", false)
	_reflection(Vector3(x - 0.83, WATER + 0.016, float(_far.call(x)) + 6.0), Vector2(4.0, 9.0), "#ffc685", 0.11)


func _bank_marker(x: float) -> void:
	var base := _far_ground(x, 1.8)
	Solids.box(_footway,base+Vector3.UP*.76,Vector3(.12,1.47,.136))
	_box("pebble", base + Vector3.UP * 0.14, Vector3(0.89, 0.28, 0.73))
	_box("timber", base + Vector3.UP * 0.76, Vector3(0.12, 1.47, 0.136))
	_box("iron", base + Vector3.UP * 1.52, Vector3(0.25, 0.11, 0.24))
	_box("brass", base + Vector3.UP * 1.55, Vector3(0.165, 0.077, 0.155))
	_box("amber", base + Vector3(0, 1.52, 0.09), Vector3(0.12, 0.09, 0.035))


func _buoy(x: float) -> void:
	var center := Vector3(x, WATER, lerpf(float(_near.call(x)), float(_far.call(x)), 0.47))
	_put("cylinder", "iron_red", center + Vector3.UP * 0.154, Vector3(0.62, 0.309, 0.62), Basis.IDENTITY)
	_put("shade", "iron_red", center + Vector3.UP * 0.49, Vector3(0.49, 0.49, 0.49), Basis.IDENTITY)
	_box("iron", center + Vector3.UP * 0.78, Vector3(0.047, 0.43, 0.047))
	_box("red", center + Vector3.UP * 1.01, Vector3(0.106, 0.114, 0.105))
	_box("iron", center + Vector3.UP * 1.077, Vector3(0.14, 0.039, 0.141))
	_reflection(center + Vector3(0, 0.014, 3.30), Vector2(1.62, 4.68), "#ed9c6e", -0.21)


func _footslope() -> void:
	for east in [false, true]:
		for i in 28:
			var x := (63.0 + i * 4.16 + sin(i * 6.1) * 1.7) * (1.0 if east else -1.0)
			var depth := 7.0 + sin(i * 0.73 + float(east)) * 5.7
			var center := _far_ground(x, depth)
			var height := 1.29 + sin(i * 0.71) * 0.59 + i * 0.026
			_put("rock", "woodland", center + Vector3.UP * height * 0.29,
				Vector3(3.11, height * 1.33, 2.29), Basis(Vector3.UP, i * 2.03))
			if i % 4 == 1:
				_put("rock", "distant_leaf", center + Vector3(0.75, height * 0.67, 0.34),
					Vector3(2.22, height * 1.53, 2.15), Basis(Vector3.UP, i * 1.78))
	# The river bend merges into riparian reeds instead of an exposed mesh end.
	for i in 24:
		var x := lerpf(92.0, 148.3, i / 23.0)
		var near := float(_near.call(x))
		var tail := smoothstep(105.0, 149.0, x)
		var at := Vector3(x, WATER + 0.18, near - tail * (1.0 + 5.6 * maxf(0.0, sin(i * 0.67))))
		var stems := 0.42 + tail * 0.56
		_put("rock", "shrub", at, Vector3(1.72 + tail * 1.11, stems * 0.58, 0.38 + tail * 1.01), Basis(Vector3.UP, i * 0.32))
		for branch in 3:
			_put("shade", "reed", at + Vector3(branch * 0.22, stems * 0.23, 0.08),
				Vector3(0.042, stems, 0.051), Basis(Vector3.FORWARD, sin(i + branch) * 0.25))


func _reflection(at: Vector3, size: Vector2, tint: String, yaw: float) -> void:
	var sheen := ShaderMaterial.new()
	sheen.shader = REFLECTION
	sheen.set_shader_parameter("lamp_tint", Color(tint))
	_reflections.append(sheen)
	var plane := PlaneMesh.new()
	plane.size = size
	var patch := _draw(plane, sheen)
	patch.position = at
	patch.rotation.y = yaw


func _bank(x: float, setback: float) -> Vector3:
	var at := Vector3(x, float(_near_height.call(x, setback)), float(_near.call(x)) + setback)
	if at.z > -12.0:
		at.y = maxf(-0.12, at.y)
	return at


func _far_ground(x: float, depth: float) -> Vector3:
	return Vector3(x, float(_far_height.call(x, depth)), float(_far.call(x)) - depth)


func _floor_edge(at: Vector3) -> Vector3:
	var y := _bank(at.x, at.z - float(_near.call(at.x))).y
	at.y = y + 0.036
	if at.z >= -10.8:
		at.y = maxf(0.015, at.y)
	return at


func _quad(mesh: SurfaceTool, vertices: Array, colors: Array) -> void:
	var a: Vector3 = vertices[0]
	var b: Vector3 = vertices[1]
	var c: Vector3 = vertices[2]
	var order := [0, 1, 2, 2, 1, 3] if (b - a).cross(c - a).y < 0.0 else [0, 2, 1, 2, 3, 1]
	for index in order:
		mesh.set_color(colors[index])
		mesh.add_vertex(vertices[index])


func _beam(paint: String, first: Vector3, last: Vector3, thickness: float) -> void:
	var normal := (last - first).normalized()
	var side := Vector3.FORWARD.cross(normal).normalized()
	var turn := Basis(side, normal, side.cross(normal))
	_put("box", paint, first.lerp(last, 0.50), Vector3(thickness, first.distance_to(last), thickness), turn)


func _box(paint: String, at: Vector3, size: Vector3, solid := false) -> void:
	_put("box", paint, at, size, Basis.IDENTITY)
	if solid:
		Solids.box(_footway, at, size)


func _put(shape: String, paint: String, at: Vector3, size: Vector3, orientation: Basis) -> void:
	var key := shape + "|" + paint
	if not _batches.has(key):
		_batches[key] = {"shape": shape, "paint": paint, "poses": []}
	_batches[key].poses.append(Transform3D(Basis(orientation.x * size.x, orientation.y * size.y, orientation.z * size.z), at))


func _flush() -> void:
	for record in _batches.values():
		var batch := MultiMeshInstance3D.new()
		var mesh := MultiMesh.new()
		mesh.transform_format = MultiMesh.TRANSFORM_3D
		mesh.mesh = _primitive(record.shape)
		mesh.instance_count = record.poses.size()
		for index in record.poses.size():
			mesh.set_instance_transform(index, record.poses[index])
		batch.multimesh = mesh
		batch.material_override = _mat(record.paint)
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(batch)
	_batches.clear()


func _draw(mesh: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _mat(paint: String) -> StandardMaterial3D:
	if not _materials.has(paint):
		var material := StandardMaterial3D.new()
		material.roughness = 0.92
		if paint in ["amber", "red"]:
			material.albedo_color = Color("#dca15e") if paint == "amber" else Color("#d76c54")
			material.emission_enabled = true
			material.emission = material.albedo_color
			_markers.append(material)
		else:
			material.albedo_color = Color(COLORS[paint])
		_materials[paint] = material
	return _materials[paint]


func _primitive(kind: String) -> Mesh:
	if not _stock.has(kind):
		match kind:
			"box":
				_stock[kind] = BoxMesh.new()
			"roof":
				_stock[kind] = PrismMesh.new()
			"rock":
				var rock := SphereMesh.new()
				rock.radial_segments = 7
				rock.rings = 3
				_stock[kind] = rock
			_:
				var drum := CylinderMesh.new()
				drum.top_radius = 0.09 if kind == "shade" else 0.50
				drum.bottom_radius = 0.50
				drum.rings = 0
				drum.radial_segments = 7
				drum.height = 1.0
				_stock[kind] = drum
	return _stock[kind]
