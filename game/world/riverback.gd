extends Node3D

const LANDING := preload("res://world/river_landing.gd")
const LAND := preload("res://world/river_terrain.gdshader")
const WATER := preload("res://world/river_water.gdshader")
const LOAM := preload("res://art/canon_sky/road_verge.webp")
const NEAR_DEPTH := [69.0, 42.0, 29.0, 20.0, 13.0, 8.0, 4.0, 1.0, 0.0, -2.0, -4.50]
const WATER_LEVEL := -0.42

var _water_mat := ShaderMaterial.new()
var _riverbank := StandardMaterial3D.new()
var _hills := ShaderMaterial.new()
var _landing := LANDING.new()


func _ready() -> void:
	_riverbank.vertex_color_use_as_albedo = true
	_riverbank.roughness = 1.0
	_water_mat.shader = WATER
	_hills.shader = LAND
	_hills.set_shader_parameter("loam", LOAM)
	_add_surface(_shore(false), _riverbank, true)
	_add_surface(_shore(true), _hills, true)
	_add_surface(_water(WATER_LEVEL), _water_mat, false)
	# The ford rests on a bed collision beneath the actual water surface.
	_collider(_water(-1.29))
	_riverside_road()
	add_child(_landing)
	_landing.configure(near_bank, far_bank, near_height, far_surface_height)


func set_dusk(darkness: float) -> void:
	_water_mat.set_shader_parameter("darkness", darkness)
	_hills.set_shader_parameter("darkness", darkness)
	_landing.set_dusk(darkness)


func set_weather(season: int, wet: float) -> void:
	_hills.set_shader_parameter("autumn", float(season == 1))
	_hills.set_shader_parameter("snow", float(season == 2))
	_hills.set_shader_parameter("wet", wet)
	_riverbank.albedo_color = Color.WHITE.darkened(wet * .22)
	_riverbank.roughness = 1.0 - wet * .24


static func near_bank(x: float) -> float:
	var bend := exp(-pow((x - 28.0) / 27.0, 2.0))
	return -29.0 + 11.4 * bend + sin((x - 12.0) * 0.048) * 5.2


static func far_bank(x: float) -> float:
	return near_bank(x) - (23.5 + cos(x * 0.032) * 4.55 + sin(x * 0.011) * 2.2)


static func far_height(x: float, depth: float) -> float:
	var shoulder := exp(-pow((x + 89.0) / 77.0, 2.0)) * 30.0
	var headland := exp(-pow((x - 113.0) / 66.0, 2.0)) * 36.0
	var outer := exp(-pow((x - 287.0) / 89.0, 2.0)) * 18.0
	var hills := 3.0 + shoulder + headland + outer + 2.8 * sin(x * 0.036 + cos(depth * 0.017))
	var apron := smoothstep(8.0, 50.0 + 14.0 * sin(x * 0.018), depth)
	var crest := exp(-pow((depth - 79.0 - sin(x * 0.023) * 20.0) / 69.0, 2.0))
	var back := exp(-pow((depth - 220.0 - sin(x * 0.016) * 18.0) / 90.0, 2.0))
	var distant := back * (25.0 + 12.4 * cos(x * 0.021) + 6.2 * sin(x * 0.047)) * smoothstep(72.0, 158.0, depth)
	var rolls := sin(x * 0.051 + depth * 0.028) * 2.3 + sin(depth * 0.086 - x * 0.023) * 1.62
	return lerpf(WATER_LEVEL, 0.17, smoothstep(0.0, 8.0, depth)) + hills * apron * crest + distant + rolls * smoothstep(4.0, 40.0, depth)


static func far_surface_height(x: float, depth: float) -> float:
	# Both the visible bank and its collision mesh use this raised seam.
	var blend_across := 1.0 - smoothstep(147.0, 226.0, absf(x))
	var blend_behind := 1.0 - smoothstep(105.0, 152.0, depth)
	var rail := 1.0 - smoothstep(3.6, 12.7, absf(x - 42.6))
	rail *= 1.0 - smoothstep(28.0, 48.0, depth)
	var lift := 1.47 * smoothstep(8.0, 25.0, depth) * blend_across * blend_behind * (1.0 - rail)
	return far_height(x, depth) + lift


static func near_height(x: float, depth: float) -> float:
	var relief := (sin(x * 0.18 + depth * 0.42) * 0.13 + cos(x * 0.31 + depth * 0.29) * 0.17)
	var ground := -0.18 + relief * smoothstep(0.7, 9.0, depth)
	# Ground is level next to the restaurant foundation.
	if near_bank(x) + depth > -12.0:
		ground = minf(ground, -0.18)
	return lerpf(WATER_LEVEL, ground, smoothstep(0.0, 4.4, depth))


func _shore(far_side: bool) -> ArrayMesh:
	var path: Array = NEAR_DEPTH
	if far_side:
		# Denser rows absorb the difference between the scenery and regional height grids.
		path = [-4.5, -2.0, 0.0, 2.5]
		for depth in range(5, 132, 4):
			path.append(float(depth))
		for depth in range(132, 260, 8):
			path.append(float(depth))
		path.append_array([266.0, 284.0, 302.0, 324.0, 352.0])
	var columns := 112 if far_side else 80
	var half_width := 381.0 if far_side else 145.0
	var rows: Array[PackedVector3Array] = []
	for depth_variant in path:
		var depth: float = depth_variant
		var strip := PackedVector3Array()
		for column in range(columns + 1):
			var x := lerpf(-half_width, half_width, float(column) / columns)
			if column != 0 and column != columns:
				x += sin(column * 8.237 + depth * 1.17) * (0.88 if far_side else 0.75)
			var z := far_bank(x) - depth if far_side else near_bank(x) + depth
			var y := far_surface_height(x, depth) if far_side else near_height(x, depth)
			if depth < 0.0:
				y = WATER_LEVEL + depth * 0.174
			strip.append(Vector3(x, y, z))
		rows.append(strip)
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(rows.size() - 1):
		for column in range(columns):
			var a := rows[row][column]
			var b := rows[row][column + 1]
			var c := rows[row + 1][column]
			var d := rows[row + 1][column + 1]
			for vertex in [a, c, b, c, d, b]:
				mesh.set_color(_strata(vertex, far_side))
				mesh.add_vertex(vertex)
	mesh.generate_normals()
	mesh.index()
	return mesh.commit()


func _strata(vertex: Vector3, far_side: bool) -> Color:
	var depth := far_bank(vertex.x) - vertex.z if far_side else vertex.z - near_bank(vertex.x)
	var grass := Color("#747757")
	var muted := Color("#636d53")
	var shade := 0.50 + 0.18 * sin(vertex.x * 0.045 + vertex.z * 0.06) + 0.18 * cos(vertex.x * 0.086 - vertex.z * 0.039)
	var canopy := grass.lerp(muted, clampf(shade, 0.0, 1.0))
	var sand := Color("#9c8d6b").lerp(Color("#777261"), shade)
	if far_side:
		var height_fade := smoothstep(1.0, 54.0, vertex.y)
		canopy = canopy.lerp(Color("#667476"), height_fade * 0.62)
	var tone := sand.lerp(canopy, smoothstep(0.0, 6.8, depth))
	return tone.srgb_to_linear() if far_side else tone.darkened(0.12)


func _water(level: float) -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns := 82
	for column in columns:
		var x0 := lerpf(-151.0, 151.0, float(column) / columns)
		var x1 := lerpf(-151.0, 151.0, float(column + 1) / columns)
		_water_vertex(mesh, x0, level, near_bank(x0) + 0.18, 0.0)
		_water_vertex(mesh, x0, level, far_bank(x0) - 0.18, 1.0)
		_water_vertex(mesh, x1, level, near_bank(x1) + 0.18, 0.0)
		_water_vertex(mesh, x0, level, far_bank(x0) - 0.18, 1.0)
		_water_vertex(mesh, x1, level, far_bank(x1) - 0.18, 1.0)
		_water_vertex(mesh, x1, level, near_bank(x1) + 0.18, 0.0)
	mesh.generate_normals()
	mesh.index()
	return mesh.commit()


func _water_vertex(mesh: SurfaceTool, x: float, y: float, z: float, edge: float) -> void:
	mesh.set_uv(Vector2(x * 0.012, edge))
	mesh.add_vertex(Vector3(x, y, z))


func _riverside_road() -> void:
	var road_points := [Vector3(9.2, -0.029, -12.7), Vector3(9.8, -0.025, -13.4),
		Vector3(10.7, -0.024, -14.1), Vector3(14.1, -0.023, -14.16),
		Vector3(18.7, -0.022, -13.55), Vector3(24.1, -0.02, -11.6),
		Vector3(29.9, -0.020, -8.5), Vector3(36.9, -0.021, -4.9),
		Vector3(43.1, -0.022, -4.19)]
	var dark := Color("#4c5050").srgb_to_linear()
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in range(road_points.size() - 1):
		var start: Vector3 = road_points[index]
		var next: Vector3 = road_points[index + 1]
		var before: Vector3 = road_points[maxi(0, index - 1)]
		var after: Vector3 = road_points[mini(road_points.size() - 1, index + 2)]
		var left := (next - before).normalized().cross(Vector3.UP) * 4.91
		var right := (after - start).normalized().cross(Vector3.UP) * 4.91
		for vertex in [start - left, start + left, next - right, start + left, next + right, next - right]:
			mesh.set_color(dark)
			mesh.add_vertex(vertex)
	mesh.generate_normals()
	mesh.index()
	_add_surface(mesh.commit(), _riverbank, false)


func _add_surface(mesh: ArrayMesh, material: Material, collide: bool) -> void:
	var patch := MeshInstance3D.new()
	patch.mesh = mesh
	patch.material_override = material
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(patch)
	if collide:
		_collider(mesh)


func _collider(mesh: ArrayMesh) -> void:
	var terrain := StaticBody3D.new()
	var bathymetry := CollisionShape3D.new()
	var surface := mesh.create_trimesh_shape()
	surface.backface_collision = true
	bathymetry.shape = surface
	terrain.add_child(bathymetry)
	add_child(terrain)
