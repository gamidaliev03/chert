extends Node3D

const Atlas := preload("res://world/region_atlas.gd")
const LOCAL_RIVER := preload("res://world/riverback.gd")
const WATER := preload("res://world/river_water.gdshader")
const CELL_SIZE := 240.0
const PARK := Rect2(45.,165.,30.,45.)
const PARK_WALK := Rect2(19.12,191.24,25.88,3.22)
const BOARDWALK := Rect2(366.411,1537.0,24.961,8.5)
const MARKET_PLOT := Rect2(19.14,50.6,21.,19.2)
const GRID := 16
const STEP := CELL_SIZE / GRID
const LEFT := Atlas.MINIMUM.x
const RIGHT := Atlas.MAXIMUM.x
const TOP := Atlas.MINIMUM.y
const BOTTOM := Atlas.MAXIMUM.y
const SEA := -0.44
const ISLAND := Atlas.ISLAND_WORLD
# Industrial loading docks sit on a terrace cut into the hills. Each entry
# is the marker at the gate. Geometry extends 18 m east and 14 m north.
const BREWERIES := {
	"brewery_brod":["zavodskoe",Vector2(148,-104),"ТОВАРНАЯ ВАРКА"],
	"brewery_plyos":["plyos",Vector2(-132,113),"СОЛОД ПЕРЕВАЛА"],
	"brewery_yar":["yar",Vector2(124,-110),"РЕЧНОЙ РОЗЛИВ"],
	"brewery_west":["plotina",Vector2(117,91),"ЗАПАДНАЯ ПИВОВАРНЯ"],
	"brewery_east":["torfyanoe",Vector2(217,113),"ВОСТОЧНАЯ ПИВОВАРНЯ"],
}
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

# 384 pages cover 22 km² of terrain with 768 KiB of double precision
# samples. A once-visited village no longer pins thousands of dictionary keys.
const MAX_PAGES := 384
class HeightPage:
	var samples := PackedFloat64Array()
	func _init() -> void:
		samples.resize(256)
		samples.fill(INF)
var _height_map := {}
var _height_ring: Array[Vector2i] = []
var _last_page: HeightPage
var _last_address := Vector2i(999999, 999999)
var _terraces: Array[Vector3] = []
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
	_land = preload("res://world/brod/finishes.gd").meadow()
	_water.shader = WATER
	_water.set_shader_parameter("regional", true)
	_water_tile.size = Vector2(CELL_SIZE, CELL_SIZE)
	_height_map.clear()
	_height_ring.clear()
	_last_page = null
	_last_address = Vector2i(999999, 999999)
	_terraces.clear()
	for site: Array in BREWERIES.values():
		var town := Atlas.world(Atlas.SETTLEMENTS[site[0]])
		var entry: Vector2 = town+site[1]
		var level := lerpf(raw_height(town.x,town.y),raw_height(entry.x,entry.y),.34)
		_terraces.append(Vector3(entry.x+5.,maxf(2.,level),entry.y-5.))


func set_weather(season: int, wet: float) -> void:
	_land.set_shader_parameter("snow", float(season == 2))
	_land.set_shader_parameter("autumn", float(season == 1))
	_land.set_shader_parameter("rain", wet)
	_water.set_shader_parameter("rain",wet)


func set_hour(hour: float) -> void:
	preload("res://world/brod/finishes.gd").water_light(_water,hour)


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
	if z<0.:
		for yard in _terraces:
			if absf(x-yard.x)>114. or absf(z-yard.z)>112.:
				continue
			var slope := maxf(smoothstep(31.,114.,absf(x-yard.x)),smoothstep(26.,112.,absf(z-yard.z)))
			land = lerpf(yard.y,land,slope)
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
			# A 15 m regional triangle can bridge a hollow in the much denser
			# river mesh. Lower the buried layer, avoiding the rail embankment.
			var covered := 1.-maxf(smoothstep(99.,167.,absf(x)),smoothstep(86.,128.,rear))
			local_height -= 2.63*covered*smoothstep(6.,17.,absf(x-42.6))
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
	# Grade the sports terrace on the same grid as the streamed terrain,
	# allowing the neighbouring plots to meet it over the next 15 metres.
	if x>=45. and x<=75. and z>=165. and z<=210.:
		level = -.135
	# The ferry berths are graded on the same 15 m lattice as physical
	# ground. Keep the loft on the west bank, with a dredged channel to sea.
	if absf(x - 360.) <= 86. and z > 1480. and z < 1650.:
		var quay := 1. - maxf(smoothstep(32.,86.,absf(x-360.)),smoothstep(42.,88.,absf(z-1562.)))
		var ramp := lerpf(.447,-.40,smoothstep(1530.,1545.,z))
		var basin := lerpf(ramp,-1.58,smoothstep(1545.,1560.,z))
		var loft := lerpf(.08,1.12,smoothstep(1545.,1560.,z))
		basin = lerpf(loft,basin,smoothstep(345.,360.,x))
		basin = lerpf(basin,-4.4,smoothstep(1560.,1575.,z))
		level = lerpf(level,basin,quay)
	elif absf(x-3896.) < 75. and z > 1340. and z < 1515.:
		var quay := 1. - maxf(smoothstep(25.,75.,absf(x-3896.)),smoothstep(35.,86.,absf(z-1425.)))
		level = lerpf(level,lerpf(.08,-3.15,smoothstep(1410.,1425.,z)),quay)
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
	# Navigation and spawns must use the exposed surface. The coarse mesh
	# continues below the river hills only to seal the seam with the atlas.
	if z< -13. and z> -431. and absf(x)<=381.:
		return maxf(surface(x,z),LOCAL_RIVER.sample(x,z))
	if PARK.has_point(Vector2(x,z)) or PARK_WALK.has_point(Vector2(x,z)):
		return .0
	if BOARDWALK.has_point(Vector2(x,z)):
		return .10
	if MARKET_PLOT.has_point(Vector2(x,z)):
		return maxf(0.0, surface(x, z))
	var shoulder := maxf(absf(x)-22.5,absf(z-113.)-125.5)
	if shoulder<=1.5:
		return maxf(-.19*clampf(shoulder/1.5,.0,1.),surface(x,z))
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
	var page := Vector2i(index.x >> 4, index.y >> 4)
	if page != _last_address or _last_page == null:
		_last_address = page
		_last_page = _height_map.get(page)
		if _last_page == null:
			if _height_ring.size() >= MAX_PAGES:
				_height_map.erase(_height_ring.pop_front())
			_last_page = HeightPage.new()
			_height_ring.append(page)
			_height_map[page] = _last_page
	var slot := ((index.y & 15) << 4) | (index.x & 15)
	var elevation := _last_page.samples[slot]
	if elevation == INF:
		elevation = raw_height(index.x * STEP, index.y * STEP)
		_last_page.samples[slot] = elevation
	return elevation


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
