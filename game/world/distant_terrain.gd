extends Node3D
## Rendering-only continuation of the five-by-five board of streamed terrain cells.
## Supply the active region's height sampler and, when available, its ground colors.

const Atlas := preload("res://world/region_atlas.gd")
const Bank := preload("res://world/riverback.gd")
const SURFACE := preload("res://world/distant_terrain.gdshader")

const CELL_SIZE := 240.0
const CAMERA_FAR := 4800.0
const SEA_LEVEL := -0.44
const SIDE_STEPS := 80
const PERIMETER := SIDE_STEPS * 4
# In the browser a synchronous pass over all forest scales used to cost
# an entire frame. Only publish finished buffers together; a border crossing
# cancels a partial build without ever removing the previous horizon.
const TREE_RINGS:=[
	[25,.0,630.,.51],
	[43,606.,1330.,.53],
	[66,1280.,2290.,.43],
	[103,2175.,3090.,.30],
]
const SAMPLE_BUDGET := 320
const MAX_SAMPLE_USEC := 4800
const BACKFILL := 360.0
const SEAM := 600.0
const RADII := [
	BACKFILL, 450.0, 534.0,
	SEAM, 615.0, 630.0, 654.0, 684.0, 720.0, 765.0, 820.0, 885.0, 960.0,
	1050.0, 1155.0, 1280.0, 1420.0, 1580.0, 1760.0, 1970.0, 2220.0,
	2510.0, 2840.0, 3250.0, 3720.0, 4270.0, 4900.0, 5420.0,
]
const IDLE := Vector2i(10000, 10000)
const BROD_SHELTERBELTS := [
	[Vector2(-48, 385), Vector2(151, 409)],
	[Vector2(24, 432), Vector2(179, 457)],
	[Vector2(146, 353), Vector2(219, 386)],
	[Vector2(-152, 305), Vector2(-87, 358)],
	[Vector2(235, -83), Vector2(312, 12)],
]

var _height_at: Callable
var _color_at: Callable
var _outer_height_at: Callable
var _seed := 2451
var _terrain_tint := ShaderMaterial.new()
var _grove_noise := FastNoiseLite.new()
var _terrain: MeshInstance3D
var _conifers: Array[MultiMeshInstance3D] = []
var _broadleaf: Array[MultiMeshInstance3D] = []
var _pine_mesh: QuadMesh
var _round_mesh: QuadMesh
var _roads_by_cell := {}
var _working := IDLE
var _ready_cell := IDLE
var _center := Vector2.ZERO
var _view_cell := IDLE
var _vertices := PackedVector3Array()
var _uv := PackedVector2Array()
var _colors := PackedColorArray()
var _cursor := 0
var _town_sites: Array[Vector2] = []
var _build_begin := 0
var _build_cpu_us := 0
var _source_samples := 0
var _stats := {}
var _indices:=PackedInt32Array()
var _pine_work:=[]
var _leaf_work:=[]
var _band:=0
var _row:=0
var _normal_work:=PackedVector3Array()
var _normal_ring:=0


func _ready() -> void:
	_terrain_tint.shader = SURFACE
	_terrain = MeshInstance3D.new()
	_terrain.name = "OuterTerrainSurface"
	_terrain.material_override = _terrain_tint
	_terrain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_terrain)
	_pine_mesh = _forest_shape(true)
	_round_mesh = _forest_shape(false)
	for side in 4:
		_conifers.append(_forest_batch("DistantConifers%d" % side))
		_broadleaf.append(_forest_batch("DistantCrownGroups%d" % side))
	for town in Atlas.SETTLEMENTS.values():
		_town_sites.append(Atlas.world(town))
	set_process(false)
	set_hour(12.0)


func configure(height_sampler: Callable, color_sampler: Callable = Callable(), world_seed: int = 2451,
		outer_height_sampler: Callable = Callable()) -> void:
	_height_at = height_sampler
	_color_at = color_sampler
	_outer_height_at = outer_height_sampler if outer_height_sampler.is_valid() else height_sampler
	_seed = world_seed
	_grove_noise.seed = world_seed + 8159
	_grove_noise.frequency = 0.0041
	_grove_noise.fractal_octaves = 2
	_working = IDLE
	_ready_cell = IDLE
	_view_cell = IDLE
	_stats.clear()
	_reserve_roads(height_sampler.get_object())
	set_process(false)


func follow(position: Vector3, immediate := false) -> void:
	if not is_node_ready() or not _height_at.is_valid() or not position.is_finite():
		return
	var target := Vector2i(floori(position.x / CELL_SIZE), floori(position.z / CELL_SIZE))
	if target != _view_cell:
		_view_cell = target
		var live_center := (Vector2(target) + Vector2(0.5, 0.5)) * CELL_SIZE
		_terrain_tint.set_shader_parameter("live_center", live_center)
	if target == _ready_cell:
		if _working != IDLE:
			_working = IDLE
			set_process(false)
		return
	if target != _working:
		_prepare(target)
	if immediate:
		_advance(PERIMETER * RADII.size(), true)
	else:
		set_process(true)


func set_hour(hour: float) -> void:
	var light := preload("res://world/brod/finishes.gd").daylight(hour)
	var twilight := 1.0 - smoothstep(0.0, 1.08, minf(absf(hour - 6.22), absf(hour - 18.67)))
	_terrain_tint.set_shader_parameter("daylight", light)
	_terrain_tint.set_shader_parameter("twilight", twilight)


func set_season(season: int) -> void:
	if _round_mesh == null:
		return
	_round_mesh.material.set_shader_parameter("fall",1. if season == 1 else 0.)
	for mesh in [_pine_mesh,_round_mesh]:
		mesh.material.set_shader_parameter("snow",1. if season == 2 else 0.)


func stats() -> Dictionary:
	return _stats.duplicate()


func _process(_delta: float) -> void:
	_advance(SAMPLE_BUDGET)


func _prepare(target: Vector2i) -> void:
	_working = target
	_center = (Vector2(target) + Vector2(0.5, 0.5)) * CELL_SIZE
	_cursor = 0
	_pine_work=[[],[],[],[]]
	_leaf_work=[[],[],[],[]]
	_band=0
	_row=0
	_normal_ring=0
	_normal_work=PackedVector3Array()
	var count := PERIMETER * RADII.size()
	_vertices.resize(count)
	_uv.resize(count)
	_colors.resize(count)
	_build_begin = Time.get_ticks_usec()
	_build_cpu_us = 0
	_source_samples = 0


func _advance(budget: int, immediate := false) -> void:
	if _working == IDLE:
		set_process(false)
		return
	var run_begin := Time.get_ticks_usec()
	var count := _vertices.size()
	var finish := mini(count, _cursor + budget)
	while _cursor < finish:
		var ring := floori(float(_cursor) / PERIMETER)
		var local_index := _cursor % PERIMETER
		var stride := _stride(ring)
		if local_index % stride == 0:
			var radius: float = RADII[ring]
			var at := _center + _axis(local_index) * radius
			var sampler := _height_at if radius in [600.0, 615.0] else _outer_height_at
			var height := float(sampler.call(at.x, at.y))
			_vertices[_cursor] = Vector3(at.x, maxf(height, SEA_LEVEL - 0.018), at.y)
			_uv[_cursor] = Vector2(height, radius)
			_colors[_cursor] = _ground_color(at, height)
			_source_samples += 1
		_cursor += 1
		if local_index == PERIMETER - 1 and stride > 1:
			_interpolate_ring(ring, stride)
		if not immediate and _cursor % 8 == 0 and Time.get_ticks_usec() - run_begin >= MAX_SAMPLE_USEC:
			break
	if _cursor == count:
		if _indices.is_empty():
			_indices=_make_indices()
		_finish_parts(immediate,run_begin)
	_build_cpu_us += Time.get_ticks_usec() - run_begin
	if _band>TREE_RINGS.size():
		_publish()


func _finish_parts(immediate:bool,started:int) -> void:
	if _normal_work.is_empty():
		_normal_work.resize(_vertices.size())
	while _normal_ring<RADII.size():
		if not immediate and Time.get_ticks_usec()-started>=MAX_SAMPLE_USEC:
			return
		_normals(_normal_ring)
		_normal_ring+=1
	while _band<TREE_RINGS.size():
		if not immediate and Time.get_ticks_usec()-started>=MAX_SAMPLE_USEC:
			return
		var spec:Array=TREE_RINGS[_band]
		var done:=_woods_at_scale(_pine_work,_leaf_work,spec[0],spec[1],spec[2],spec[3],_row,8)
		_row+=8
		if done:
			_band+=1
			_row=0
	if _band==TREE_RINGS.size() and (immediate or Time.get_ticks_usec()-started<MAX_SAMPLE_USEC):
		_plant_shelterbelts(_pine_work,_leaf_work)
		_band+=1


func _stride(ring: int) -> int:
	var radius: float = RADII[ring]
	if radius < SEAM:
		return 4
	if radius <= 630.0:
		return 1
	if radius <= 960.0:
		return 2
	if radius <= 1970.0:
		return 4
	return 8


func _interpolate_ring(ring: int, stride: int) -> void:
	var row := ring * PERIMETER
	for anchor in range(0, PERIMETER, stride):
		var next := row + (anchor + stride) % PERIMETER
		var start := row + anchor
		for gap in range(1, stride):
			var t := float(gap) / stride
			var index := start + gap
			var sample := lerpf(_uv[start].x, _uv[next].x, t)
			_vertices[index] = _vertices[start].lerp(_vertices[next], t)
			_vertices[index].y = maxf(sample, SEA_LEVEL - 0.018)
			_uv[index] = Vector2(sample, RADII[ring])
			_colors[index] = _colors[start].lerp(_colors[next], t)

func _axis(index: int) -> Vector2:
	var across := (index % SIDE_STEPS) * 2.0 / SIDE_STEPS - 1.0
	if index < SIDE_STEPS:
		return Vector2(across, -1.0)
	if index < SIDE_STEPS * 2:
		return Vector2(1.0, across)
	if index < SIDE_STEPS * 3:
		return Vector2(-across, 1.0)
	return Vector2(-1.0, -across)


func _ground_color(at: Vector2, height: float) -> Color:
	if _color_at.is_valid():
		return Color(_color_at.call(at.x, height, at.y))
	var region := _grove_noise.get_noise_2d(at.x, at.y) * 0.45 + 0.52
	var low := Color("#8b8a64").lerp(Color("#68764f"), region)
	var coast := Color("#998762").lerp(Color("#716e54"), region)
	var high := Color("#bfc0af").lerp(Color("#8a9199"), region)
	if at.y < -2300.0:
		low = low.lerp(high, smoothstep(111.0, 162.0, height) * 0.85)
	return coast.lerp(low, smoothstep(-0.75, 3.8, height))


func _make_indices() -> PackedInt32Array:
	var indices := PackedInt32Array()
	indices.resize((RADII.size() - 1) * PERIMETER * 6)
	var write := 0
	for ring in range(RADII.size() - 1):
		for i in PERIMETER:
			var a := ring * PERIMETER + i
			var next := ring * PERIMETER + (i + 1) % PERIMETER
			indices[write] = a
			indices[write + 1] = a + PERIMETER
			indices[write + 2] = next
			indices[write + 3] = next
			indices[write + 4] = a + PERIMETER
			indices[write + 5] = next + PERIMETER
			write += 6
	return indices


func _publish() -> void:
	var finish_begin:=Time.get_ticks_usec()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normal_work
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_INDEX] = _indices
	var continuous := ArrayMesh.new()
	continuous.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_terrain.mesh = continuous
	for side in 4:
		_install_groves(_conifers[side], _pine_work[side], _pine_mesh)
		_install_groves(_broadleaf[side], _leaf_work[side], _round_mesh)
	_pine_work.clear()
	_leaf_work.clear()
	_normal_work=PackedVector3Array()
	_stats = {
		"cell": _working, "vertices": _vertices.size(), "terrain_triangles": _indices.size() / 3,
		"trees": _instance_count(_conifers) + _instance_count(_broadleaf),
		"forest_draw_groups": 8, "terrain_samples": _source_samples,
		"sample_cpu_ms": _build_cpu_us * 0.001,
		"publish_cpu_ms": (Time.get_ticks_usec() - finish_begin) * 0.001,
		"construction_wall_ms": (Time.get_ticks_usec() - _build_begin) * 0.001,
		"inner_radius_m": SEAM, "backfill_radius_m": BACKFILL, "outer_radius_m": RADII[-1],
	}
	_ready_cell = _working
	_working = IDLE
	set_process(false)


func _normals(r:int) -> void:
	var low:=maxi(r-1,0)*PERIMETER
	var high:=mini(r+1,RADII.size()-1)*PERIMETER
	var row:=r*PERIMETER
	for i:int in PERIMETER:
		var tangent:=_vertices[row+(i+1)%PERIMETER]-_vertices[row+(i-1+PERIMETER)%PERIMETER]
		var outward:=_vertices[high+i]-_vertices[low+i]
		_normal_work[row+i]=tangent.cross(outward).normalized()


func _plant_shelterbelts(pine: Array, broad: Array) -> void:
	if _center.distance_squared_to(Atlas.BROD_WORLD) > 1000.0 * 1000.0:
		return
	for belt_index in BROD_SHELTERBELTS.size():
		var belt: Array = BROD_SHELTERBELTS[belt_index]
		var beginning: Vector2 = belt[0]
		var ending: Vector2 = belt[1]
		var side := (ending - beginning).normalized().orthogonal()
		var span := ceili(beginning.distance_to(ending) / 10.0)
		for row in 2:
			for column in range(span + 1):
				var noise_cell := Vector2i(belt_index * 7 + row, column)
				var variation := _hash(noise_cell, 407)
				if variation < 0.15:
					continue
				var at := beginning.lerp(ending, float(column) / span)
				at += side * (row * 10.6 + variation * 6.1 + sin(column * 0.65) * 5.42)
				at += (ending - beginning).normalized() * (_hash(noise_cell, 256) - 0.5) * 6.0
				if _on_road(at) or Bank.north_town(at) or Bank.near_track(at):
					continue
				var delta := at - _center
				var radius := maxf(absf(delta.x), absf(delta.y))
				var height := _display_height(delta) if radius >= SEAM else float(_height_at.call(at.x, at.y))
				if height < 1.43:
					continue
				var pick: Array = pine[_quarter(delta)] if _hash(noise_cell, 531) > 0.46 else broad[_quarter(delta)]
				var size := lerpf(0.83, 1.44, _hash(noise_cell, 853))
				var shade := Color("#b4c2a5").lerp(Color("#93a492"), variation)
				pick.append([Vector3(at.x, height - 0.19 * size, at.y), TAU * _hash(noise_cell, 939), size, shade])


func _quarter(delta: Vector2) -> int:
	if absf(delta.x) > absf(delta.y):
		return 1 if delta.x > 0.0 else 3
	return 0 if delta.y < 0.0 else 2


func _woods_at_scale(pine: Array, broad: Array, spacing: int, low: float, high: float, occupancy: float, offset_z:int,rows:int) -> bool:
	var low_cell := Vector2i(((_center - Vector2.ONE * high) / float(spacing)).floor())
	var high_cell := Vector2i(((_center + Vector2.ONE * high) / float(spacing)).floor())
	for z in range(low_cell.y+offset_z,mini(high_cell.y+1,low_cell.y+offset_z+rows)):
		for x in range(low_cell.x, high_cell.x + 1):
			var grid := Vector2i(x, z)
			var spin := _hash(grid, 11)
			var offset := Vector2(_hash(grid, 31), _hash(grid, 61)) * 0.76 + Vector2.ONE * 0.12
			var at := (Vector2(grid) + offset) * spacing
			var delta := at - _center
			var range_xz := maxf(absf(delta.x), absf(delta.y))
			if range_xz < low or range_xz > high or _hash(grid, 22) > occupancy:
				continue
			if at.x < Atlas.MINIMUM.x - 30.0 or at.x > Atlas.MAXIMUM.x + 30.0 or at.y < Atlas.MINIMUM.y - 30.0 or at.y > Atlas.MAXIMUM.y + 30.0:
				continue
			var grove := _grove_noise.get_noise_2d(at.x, at.y)
			if grove < (0.015 if spacing == 25 else 0.05) and (_hash(grid, 94) > 0.079 or grove < -0.29):
				continue
			if _near_settlement(at) or _on_road(at) or Bank.north_town(at) or Bank.near_track(at):
				continue
			var height := _display_height(delta) if range_xz >= SEAM else float(_height_at.call(at.x, at.y))
			if height < 1.44 or height > 181.0:
				continue
			var variance := _hash(grid, 135)
			var size := lerpf(0.64, 1.36, variance)
			if spacing >= 66:
				size *= 1.47
			if spacing >= 103:
				size *= 1.24
			var tint := Color("#b4c2a5").lerp(Color("#8b9e91"), _hash(grid, 568))
			var foot := Vector3(at.x, height - 0.23 * size, at.y)
			var side := _quarter(delta)
			var variant: Array = pine[side] if grove > 0.12 or at.y < -1820.0 else broad[side]
			variant.append([foot, float(spin) * TAU, size, tint])
	return low_cell.y+offset_z+rows>high_cell.y


func _reserve_roads(provider: Object) -> void:
	_roads_by_cell.clear()
	if not is_instance_valid(provider) or not provider.has_method("map_data"):
		return
	var atlas: Dictionary = provider.call("map_data")
	var ways: Array = atlas.get("roads", []).duplicate()
	ways.append_array(atlas.get("rail", []))
	for way in ways:
		for point in range(way.size() - 1):
			var a := Atlas.world(way[point])
			var b := Atlas.world(way[point + 1])
			var segment := [a, b]
			var cell0 := _road_cell(Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2.ONE * 13.0)
			var cell1 := _road_cell(Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2.ONE * 13.0)
			for x in range(cell0.x, cell1.x + 1):
				for z in range(cell0.y, cell1.y + 1):
					var bucket: Array = _roads_by_cell.get_or_add(Vector2i(x, z), [])
					bucket.append(segment)


func _road_cell(at: Vector2) -> Vector2i:
	return Vector2i((at / 100.0).floor())


func _on_road(at: Vector2) -> bool:
	for segment in _roads_by_cell.get(_road_cell(at), []):
		var a: Vector2 = segment[0]
		var b: Vector2 = segment[1]
		var edge := Geometry2D.get_closest_point_to_segment(at, a, b)
		if at.distance_squared_to(edge) < 13.0 * 13.0:
			return true
	return false


func _instance_count(batches: Array[MultiMeshInstance3D]) -> int:
	var result := 0
	for batch in batches:
		result += batch.multimesh.instance_count
	return result

func _display_height(local: Vector2) -> float:
	var radius := maxf(absf(local.x), absf(local.y))
	var outer := RADII.bsearch(radius)
	outer = clampi(outer, 1, RADII.size() - 1)
	var side := 0
	var along := 0.0
	if absf(local.y) >= absf(local.x):
		side = 0 if local.y < 0 else 2
		along = local.x / radius if side == 0 else -local.x / radius
	else:
		side = 1 if local.x > 0 else 3
		along = local.y / radius if side == 1 else -local.y / radius
	var corner := mini(SIDE_STEPS - 1, floori((along + 1.0) * SIDE_STEPS * 0.5))
	var start := side * SIDE_STEPS + corner
	var next := (start + 1) % PERIMETER
	var inner_row := (outer - 1) * PERIMETER
	var outer_row := outer * PERIMETER
	var a := _vertices[inner_row + start]
	var b := _vertices[outer_row + start]
	var c := _vertices[inner_row + next]
	var d := _vertices[outer_row + next]
	var at := local + _center
	var sample := _height_in_triangle(at, a, b, c, true)
	if is_inf(sample):
		sample = _height_in_triangle(at, c, b, d, false)
	return sample


func _height_in_triangle(at: Vector2, a: Vector3, b: Vector3, c: Vector3, inside_only: bool) -> float:
	var base := Vector2(a.x, a.z)
	var dx := Vector2(b.x, b.z) - base
	var dz := Vector2(c.x, c.z) - base
	var offset := at - base
	var determinant := dx.cross(dz)
	if absf(determinant) < 0.0001:
		return a.y
	var beta := offset.cross(dz) / determinant
	var gamma := dx.cross(offset) / determinant
	var alpha := 1.0 - beta - gamma
	if inside_only and minf(alpha, minf(beta, gamma)) < -0.0001:
		return INF
	return alpha * a.y + beta * b.y + gamma * c.y


func _near_settlement(at: Vector2) -> bool:
	if at.x > -92.0 and at.x < 148.0 and at.y > -118.0 and at.y < 239.0:
		return true
	for site in _town_sites:
		if at.distance_squared_to(site) < 162.0 * 162.0:
			return true
	return false


func _hash(grid: Vector2i, salt: int) -> float:
	var number := hash(Vector3i(grid.x, grid.y, _seed + salt)) & 0xFFFF
	return float(number) / 65535.0


func _forest_batch(label: String) -> MultiMeshInstance3D:
	var batch := MultiMeshInstance3D.new()
	batch.name = label
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)
	return batch


func _install_groves(batch: MultiMeshInstance3D, instances: Array, model: QuadMesh) -> void:
	var forests := MultiMesh.new()
	forests.transform_format = MultiMesh.TRANSFORM_3D
	forests.use_colors = true
	forests.mesh = model
	forests.instance_count = instances.size()
	for index in instances.size():
		var point: Array = instances[index]
		var size: float = point[2]
		var turn := Basis(Vector3.UP, point[1]).scaled(Vector3.ONE * size)
		forests.set_instance_transform(index, Transform3D(turn, point[0]))
		forests.set_instance_color(index, point[3])
	batch.multimesh = forests


# These are the outer forest belts, visible only beyond the detailed tree zone.
# Their four-sided atlas is baked from the same birches and pines along the river.
func _forest_shape(pine: bool) -> QuadMesh:
	var canopy := QuadMesh.new()
	var side := 7.85 if pine else 7.06
	canopy.size = Vector2(side,side)
	canopy.center_offset = Vector3(0.,side*.5,0.)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://world/brod/grove_lod.gdshader")
	var needles := preload("res://art/canon_grove/pine_far.png")
	var leaves := preload("res://art/canon_grove/birch_far.png")
	paint.set_shader_parameter("atlas", needles if pine else leaves)
	paint.set_shader_parameter("horizon",true)
	canopy.material = paint
	return canopy
