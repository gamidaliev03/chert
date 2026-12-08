extends Node3D

const Atlas := preload("res://world/region_atlas.gd")
const LOCAL_RIVER := preload("res://world/riverback.gd")
const WATER := preload("res://world/river_water.gdshader")
const CELL_SIZE := 240.0
const GRID := 16
const STEP := CELL_SIZE / GRID
const LEFT := Atlas.MINIMUM.x
const RIGHT := Atlas.MAXIMUM.x
const TOP := Atlas.MINIMUM.y
const BOTTOM := Atlas.MAXIMUM.y
const SEA := -0.44
const ISLAND := Atlas.ISLAND_WORLD
const LIPKI_GARDEN_OFFSET := Vector2(-71, 67)
const BROD_RISES := [
	[Vector2(89, 366), Vector2(97, 118), 20.0],
	[Vector2(171, 448), Vector2(145, 166), 38.0],
	[Vector2(-251, 461), Vector2(154, 121), 22.0],
]
const LIPKI_FIELDS := [
	[Vector2(-98, 143), Vector2(93, 112), 14.0],
	[Vector2(-207, 184), Vector2(106, 128), 29.0],
	[Vector2(-51, 53), Vector2(53, 62), -2.4],
]

var _height_map := {}
var _towns: Array[Vector2] = []
var _relief := FastNoiseLite.new()
var _detail := FastNoiseLite.new()
var _land := ShaderMaterial.new()
var _water := ShaderMaterial.new()
var _water_tile := PlaneMesh.new()


func configure(towns: Array[Vector2], terrain_seed: int) -> void:
	_towns = towns
	_relief.seed = terrain_seed
	_relief.frequency = 0.0017
	_relief.fractal_octaves = 3
	_detail.seed = terrain_seed + 97
	_detail.frequency = 0.011
	_detail.fractal_octaves = 2
	_land.shader = preload("res://art/canon_sky/season_ground.gdshader")
	_land.set_shader_parameter("soil", preload("res://art/canon_sky/road_verge.webp"))
	_water.shader = WATER
	_water.set_shader_parameter("regional", true)
	_water_tile.size = Vector2(CELL_SIZE, CELL_SIZE)
	_height_map.clear()


func set_weather(season: int, wet: float) -> void:
	_land.set_shader_parameter("snow", float(season == 2))
	_land.set_shader_parameter("autumn", float(season == 1))
	_land.set_shader_parameter("rain", wet)


func set_hour(hour: float) -> void:
	var day := smoothstep(-0.12, 0.36, sin((hour - 6.0) * TAU / 24.0))
	_water.set_shader_parameter("darkness", 1.0 - day)


static func cell(at: Vector2) -> Vector2i:
	return Vector2i(floori(at.x / CELL_SIZE), floori(at.y / CELL_SIZE))


static func world_center(where: Vector2i) -> Vector2:
	return Vector2(float(where.x) + 0.5, float(where.y) + 0.5) * CELL_SIZE


func raw_height(x: float, z: float) -> float:
	var at := Vector2(x, z)
	var uv := Atlas.normalized(at)
	var edge := Atlas.coastline(at)
	var peak := exp(-pow((uv.x - 0.510) / 0.175, 2.0) - pow((uv.y - 0.077) / 0.137, 2.0))
	var western_highland := exp(-pow((uv.x - 0.149) / 0.139, 2.0) - pow((uv.y - 0.274) / 0.210, 2.0))
	var ridge := exp(-pow((uv.x - 0.553) / 0.166, 2.0) - pow((uv.y - 0.405) / 0.152, 2.0))
	var crown := 17.0 + peak * 166.0 + 87.0 * western_highland + 44.0 * ridge
	var waves := _relief.get_noise_2d(x, z)
	var hill := crown + waves * (26.0 + peak * 74.0 + western_highland * 33.0) + _detail.get_noise_2d(x, z) * 7.4
	for town in _towns:
		var distance := town.distance_squared_to(at)
		if distance > 251.0 * 251.0:
			continue
		var sample := Atlas.normalized(town)
		var grade := smoothstep(120.0, 251.0, sqrt(distance))
		var around := exp(-pow((sample.x - 0.510) / 0.159, 2.0) - pow((sample.y - 0.077) / 0.147, 2.0))
		var plateau := 13.5 + 142.0 * around
		hill = lerpf(plateau + _detail.get_noise_2d(x, z) * 1.35, hill, grade)
		break
	var marsh := Atlas.marsh_mask(uv) * smoothstep(42.0, 185.0, edge)
	var ponds := sin(x * 0.025 + cos(z * 0.018)) * cos(z * 0.026 - sin(x * 0.016))
	hill = lerpf(hill, 2.05 + ponds * 4.25 + _detail.get_noise_2d(x, z) * 2.1, marsh * 0.96)
	var island := Atlas.island_margin(at)
	if island > 0.0:
		hill = 4.0 + smoothstep(0.0, 110.0, island) * 21.0
	var land := lerpf(-26.0, maxf(hill, 2.1) if marsh < 0.85 else hill, smoothstep(-105.0, 105.0, edge))
	var water_margin := Atlas.river_margin(at)
	if water_margin < 132.0:
		var channel := smoothstep(-7.0, 132.0, water_margin)
		land = minf(land, lerpf(-4.0, 390.0, pow(channel, 2.69)))
	var plaza := Atlas.world(Atlas.LANDMARKS.brod_plaza.uv)
	var plaza_gradient := smoothstep(15.0, 59.0, at.distance_to(plaza))
	land = lerpf(0.11, land, plaza_gradient)
	# Preserve the already playable block and its local water run-off.
	var local_weight := 1.0 - maxf(smoothstep(37.0, 225.0, absf(x)), smoothstep(238.0, 462.0, z))
	if z <= -13.0:
		var rear := LOCAL_RIVER.far_bank(x) - z
		var near := z - LOCAL_RIVER.near_bank(x)
		var local_height := -1.08
		if rear >= 0.0:
			local_height = LOCAL_RIVER.far_height(x, rear) - 0.55
		elif near >= 0.0:
			local_height = LOCAL_RIVER.near_height(x, near) - 0.22
		var backdrop := 1.0 - maxf(smoothstep(148.0, 385.0, absf(x)), smoothstep(246.0, 478.0, -z))
		return lerpf(land, local_height, backdrop)
	var level := lerpf(land, -0.19, local_weight)
	if x > -780.0 and x < 370.0 and z > 240.0 and z < 930.0:
		level += _shaped_ground(at, BROD_RISES, Vector2.ZERO)
		var village := Atlas.world(Atlas.SETTLEMENTS.lipki)
		level += _shaped_ground(at, LIPKI_FIELDS, village)
		var yard := at.distance_to(village + LIPKI_GARDEN_OFFSET)
		level = lerpf(14.7, level, smoothstep(11.0, 34.0, yard))
	return level


func _shaped_ground(at: Vector2, hills: Array, origin: Vector2) -> float:
	var offset := 0.0
	for hill: Array in hills:
		var normalized: Vector2 = (at - origin - hill[0]) / hill[1]
		offset += (1.0 - smoothstep(0.0, 1.0, normalized.length())) * float(hill[2])
	return offset

func surface(x: float, z: float) -> float:
	var ix := floori(x / STEP)
	var iz := floori(z / STEP)
	var dx := x / STEP - ix
	var dz := z / STEP - iz
	var a := _height_at(Vector2i(ix, iz))
	var b := _height_at(Vector2i(ix + 1, iz))
	var c := _height_at(Vector2i(ix, iz + 1))
	var d := _height_at(Vector2i(ix + 1, iz + 1))
	if dx + dz < 1.0:
		return a + (b - a) * dx + (c - a) * dz
	return d + (c - d) * (1.0 - dx) + (b - d) * (1.0 - dz)


func footing(x: float, z: float) -> float:
	if absf(x) <= 22.5 and z >= -12.5 and z <= 238.5:
		return maxf(0.0, surface(x, z))
	return surface(x, z)


static func ground_facets(outline: PackedVector2Array) -> Array[PackedVector2Array]:
	# Split overlays at the exact edges of the same height-field triangles as the ground.
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for corner: Vector2 in outline:
		bounds = bounds.expand(corner)
	var fragments: Array[PackedVector2Array] = []
	for row in range(floori(bounds.position.y / STEP), ceili(bounds.end.y / STEP)):
		for column in range(floori(bounds.position.x / STEP), ceili(bounds.end.x / STEP)):
			var a := Vector2(column, row) * STEP
			var b := a + Vector2(STEP, 0.0)
			var c := a + Vector2(0.0, STEP)
			var d := a + Vector2.ONE * STEP
			fragments.append_array(Geometry2D.intersect_polygons(outline, PackedVector2Array([a, b, c])))
			fragments.append_array(Geometry2D.intersect_polygons(outline, PackedVector2Array([b, d, c])))
	return fragments


func _height_at(index: Vector2i) -> float:
	if not _height_map.has(index):
		_height_map[index] = raw_height(index.x * STEP, index.y * STEP)
	return _height_map[index]


func cell_mesh(where: Vector2i, parent: Node3D) -> void:
	var tile_origin := Vector2(where) * CELL_SIZE
	var lowest := INF
	var surface_tool := SurfaceTool.new()
	surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var samples := PackedVector3Array()
	var palettes := PackedColorArray()
	for row in range(GRID + 1):
		for col in range(GRID + 1):
			var point := tile_origin + Vector2(col * STEP, row * STEP)
			var elevation := _height_at(where * GRID + Vector2i(col, row))
			lowest = minf(lowest, elevation)
			samples.append(Vector3(point.x, elevation, point.y))
			palettes.append(_color(point.x, elevation, point.y))
	for row in GRID:
		for col in GRID:
			var a := row * (GRID + 1) + col
			var b := a + 1
			var c := a + GRID + 1
			var d := c + 1
			for vertex in [a, b, c, b, d, c]:
				surface_tool.set_color(palettes[vertex])
				surface_tool.add_vertex(samples[vertex])
	surface_tool.generate_normals()
	surface_tool.index()
	var mesh := surface_tool.commit()
	var terrain_visual := MeshInstance3D.new()
	terrain_visual.name = "Ground"
	terrain_visual.mesh = mesh
	terrain_visual.material_override = _land
	terrain_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(terrain_visual)
	var body := StaticBody3D.new()
	body.name = "GroundCollision"
	var collision := CollisionShape3D.new()
	collision.shape = mesh.create_trimesh_shape()
	body.add_child(collision)
	parent.add_child(body)
	if lowest < SEA:
		var water_visual := MeshInstance3D.new()
		water_visual.name = "Water"
		water_visual.mesh = _water_tile
		water_visual.material_override = _water
		water_visual.position = Vector3(tile_origin.x + CELL_SIZE / 2.0, SEA, tile_origin.y + CELL_SIZE / 2.0)
		water_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(water_visual)


func _color(x: float, y: float, z: float) -> Color:
	var grain := _detail.get_noise_2d(x, z) * 0.75 + 0.50
	var coast := Color("#9a875f").lerp(Color("#716e54"), grain)
	var inland := Color("#7d855a").lerp(Color("#68764f"), grain)
	var winter := Color("#c1beb3").lerp(Color("#88919a"), grain)
	if x > 1800 and z > 280:
		inland = inland.lerp(Color("#9c986d"), smoothstep(280.0, 1470.0, z) * 0.76)
	if z < -2300:
		inland = inland.lerp(winter, smoothstep(112.0, 165.0, y) * 0.87)
	return coast.lerp(inland, smoothstep(-0.75, 3.8, y))


func areas() -> Dictionary:
	const MEASURE := 10.0
	var land_count := 0
	var water_count := 0
	var walkable := 0
	var slope := tan(deg_to_rad(48.0))
	for mz in range(ceili((BOTTOM - TOP) / MEASURE)):
		var z := TOP + (float(mz) + 0.5) * MEASURE
		for mx in range(ceili((RIGHT - LEFT) / MEASURE)):
			var x := LEFT + (float(mx) + 0.5) * MEASURE
			var y := surface(x, z)
			if y < SEA:
				water_count += 1
				continue
			land_count += 1
			var dx := (surface(x + 2.0, z) - surface(x - 2.0, z)) / 4.0
			var dz := (surface(x, z + 2.0) - surface(x, z - 2.0)) / 4.0
			if Vector2(dx, dz).length_squared() <= slope * slope:
				walkable += 1
	return {
		"area_km2": (land_count + water_count) * 0.0001,
		"land_km2": land_count * 0.0001,
		"water_km2": water_count * 0.0001,
		"walkable_km2": walkable * 0.0001,
		"interval_m": MEASURE,
	}
