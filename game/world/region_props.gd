extends RefCounted

const PlantBatches := preload("res://world/regional_prop_batches.gd")
const Solids := preload("res://world/prop_solids.gd")
const RegionalHome := preload("res://world/region_home_instances.gd")
const Terrain := preload("res://world/region_terrain.gd")
const BUS_SHELTER := preload("res://world/models/stop_sadovaya.glb")
const AUTHORED_BIRCH := preload("res://art/canon_grove/birch.tscn")
const AUTHORED_PINE := preload("res://art/canon_grove/pine.tscn")
const RURAL := preload("res://world/rural_material.gdshader")
const HOUSE_ATLAS := preload("res://art/canon_home/home_house_atlas.png")
const LOAM := preload("res://art/canon_sky/road_verge.webp")
const RURAL_FINISHES := {"siding": 0, "roof": 1, "masonry": 2, "garden": 3}
const COTTAGE_COATS := ["green", "cottage_blue", "clay", "cottage_ochre", "cottage_gray", "cottage_red"]
const COATS := {
	"slate": "#5e6561", "tin": "#797b73", "forest": "#56674e", "canopy": "#68805a",
	"light_leaf": "#7b8c68", "needle": "#485f54", "reed": "#968958", "bark": "#66594a",
	"birch": "#b5ae95", "plank": "#8b7160", "fence": "#a9916c", "awning": "#b69a79",
	"window": "#bba282", "glass": "#677876", "lime": "#b2a48c", "stove": "#6c7469",
	"clay": "#a27b67", "blue": "#799397", "green": "#8b9378", "oxide": "#785d52",
	"yellow": "#b6a17c", "snow": "#a3a9aa", "lane": "#a99d7e", "sign": "#5b7772",
	"tomato": "#a96a4e", "light_wood": "#ad8864", "paper": "#e2d5b3", "paint": "#827273",
	"dark": "#3f4541", "waterline": "#6b6351", "cow": "#b7a798", "brown": "#806f61",
	"field": "#9b905c", "grape": "#786454", "plaza_paving": "#8e9289",
	"cottage_blue": "#659099", "cottage_ochre": "#b89a68", "cottage_gray": "#9b9d86", "cottage_red": "#986653",
	"roof_rust": "#775348", "roof_pine": "#58685b", "roof_zinc": "#737d79",
	"garden_soil": "#79614a", "seed_row": "#7e674e", "picket": "#988268", "picket_gray": "#777b6f",
	"window_trim": "#cbb792", "window_dark": "#545c58", "window_soft": "#918574",
}
const TOWN_COATS := {
	"yar": "green", "plyos": "snow", "tumannyi_log": "oxide", "bereg": "yellow",
	"berezovka": "blue", "sad": "green", "vyselki": "slate", "kosa": "blue",
}
const FOREST_TYPES := ["forest", "canopy", "light_leaf", "needle"]

var _civic := preload("res://world/brod/civic_places.gd").new()
var _cube := BoxMesh.new()
var _roof := PrismMesh.new()
var _leaf := SphereMesh.new()
var _trunk := CylinderMesh.new()
var _materials := {}
var _plant_batches := PlantBatches.new()
var _common_paint := StandardMaterial3D.new()
var _rural_paints := {}
var _wet_ground := 0.0
var _season := -1
var _yard_ground: SurfaceTool
var _yard_triangles := 0
var _home_scene: PackedScene
var _data := {}
var _rng := RandomNumberGenerator.new()
var _body: StaticBody3D
var _current: Node3D
var _terrain: Terrain


func _init() -> void:
	_common_paint.vertex_color_use_as_albedo = true
	_common_paint.vertex_color_is_srgb = true
	_common_paint.roughness = 1.0
	_leaf.radial_segments = 8
	_leaf.rings = 3
	_trunk.radial_segments = 7
	_trunk.rings = 0
	_trunk.height = 1.0


func build(tile: Vector2i, parent: Node3D, parcels: Array, roads: Array, terrain: Terrain, world_seed: int) -> void:
	_begin_group(parent, terrain)
	_rng.seed = world_seed + tile.x * 2262613 + tile.y * 731999
	_groves(tile, parcels, roads)
	for parcel in parcels:
		var base: Vector3 = parcel.at
		var info: Dictionary = parcel.data
		match str(parcel.kind):
			"home":
				if RegionalHome.includes_household(info.id, info.address.get("residents", [])):
					if not _authored_home(base, info):
						_house(base, info)
			"lavatory":
				_lavatory(base)
			"stop":
				_stop(base, info.name)
			"landmark":
				_landmark(base, info)
			"yard":
				_yard(base, info.name, info.id)
			"venue":
				_venue(base, info)
			"brewery":
				_brewery(base, info.name)
			"notice":
				_post(base, info.name)
			"pier":
				_pier(base, info.name)
			"pasture":
				_pasture(base, info.name)
			"market":
				_market(base, info.name)
			"shelter":
				_shelter(base, info)
			"plaza":
				_plaza(base, info.name)
			"bridge":
				_bridge(base, info)
			"pass":
				_pass(base, info.name)
			"platform":
				_platform(base, info.name)
			"orchard":
				_orchard(base, info.name)
			"promenade":
				_promenade(base, info.name)
			"brod_edge_tree":
				if not _occupied(Vector2(base.x, base.z), [], roads, 4.0):
					_roadside_tree(parent, base, int(info.index))
	_finish_group()


func _roadside_tree(parent: Node3D, at: Vector3, index: int) -> void:
	var tree: Node3D = (AUTHORED_PINE if index % 4 in [1, 2] else AUTHORED_BIRCH).instantiate()
	tree.position = at-Vector3.UP*.126
	tree.rotation.y = float(index) * 1.61
	tree.scale = Vector3.ONE * (0.76 + float(index % 5) * 0.09)
	parent.add_child(tree)


func build_ordinary_homes(parent: Node3D, parcels: Array, terrain: Terrain, active_id: String) -> void:
	if parcels.is_empty():
		return
	_begin_group(parent, terrain)
	for parcel in parcels:
		var data: Dictionary = parcel.data
		var base: Vector3 = parcel.at
		if data.id == active_id and _authored_home(base, data):
			continue
		_house(base, data)
	_finish_group()


func _begin_group(parent: Node3D, terrain: Terrain) -> void:
	_current = parent
	_terrain = terrain
	_data.clear()
	_yard_ground = SurfaceTool.new()
	_yard_ground.begin(Mesh.PRIMITIVE_TRIANGLES)
	_yard_triangles = 0
	_body = StaticBody3D.new()
	_body.name = "ParcelCollision"
	parent.add_child(_body)


func _finish_group() -> void:
	_flush()
	if _yard_triangles > 0:
		_yard_ground.generate_normals()
		_yard_ground.index()
		var plots := MeshInstance3D.new()
		plots.mesh = _yard_ground.commit()
		plots.material_override = _rural_paint("garden")
		plots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_current.add_child(plots)
	_current = null
	_body = null


func _groves(tile: Vector2i, parcels: Array, roads: Array) -> void:
	var center := Terrain.world_center(tile)
	if center.x > Terrain.RIGHT + 100 or center.x < Terrain.LEFT - 100 or center.y > Terrain.BOTTOM + 100 or center.y < Terrain.TOP - 100:
		return
	if absf(center.x) < 170 and center.y > -240 and center.y < 210:
		return
	var forest_density := 0.49 + sin(center.x * 0.0036 + center.y * 0.0062) * 0.32
	var near_city := not parcels.is_empty()
	for slot in range(18 if near_city else 68):
		var local := center + Vector2(_rng.randf_range(-117.0, 117.0), _rng.randf_range(-117.0, 117.0))
		var shade := sin(local.x * 0.043 + local.y * 0.026) * cos(local.y * 0.028 - local.x * 0.018)
		if shade + _rng.randf_range(0, 0.78) < 0.71 - forest_density:
			continue
		if local.x > -24.0 and local.x < 112 and local.y > 217 and local.y < 309:
			continue
		var ground := maxf(_terrain.surface(local.x, local.y),Terrain.LOCAL_RIVER.sample(local.x,local.y))
		if Terrain.LOCAL_RIVER.north_town(local) or Terrain.LOCAL_RIVER.near_track(local):
			continue
		if ground < 0.48:
			continue
		if _occupied(local, parcels, roads, 16.4):
			continue
		var tree_pos := Vector3(local.x, ground - 0.045, local.y)
		if _rng.randf() < forest_density:
			var scale_factor := _rng.randf_range(0.76, 2.45)
			_tree(tree_pos-Vector3.UP*(.103*scale_factor), scale_factor, local.y < -1900.0)
		elif not near_city and slot % 9 == 3:
			var variant := floori(float(slot)/9.0) % Solids.ROCK_SIZES.size()
			var yaw := sin(local.x * .13 + local.y * .21) * PI
			_stamp("boulder","slate",tree_pos,Solids.ROCK_SIZES[variant],yaw)
			Solids.rock(_body,tree_pos,yaw,variant)
		else:
			_stamp("leaf", "field" if slot % 2 else "canopy", tree_pos + Vector3.UP * 0.24, Vector3(2.7, 0.58, 2.93), _rng.randf_range(0, 2.0))
	if not near_city and forest_density < 0.44:
		_crop_rows(center, roads)
	for step in roads:
		if int(step[6]) and _rng.randf() < 0.33:
			var a: Vector2 = step[0]
			var flank: Vector2 = step[2]
			var edge := a + flank * (float(step[4]) * 0.58 + 0.92)
			var y := _terrain.surface(edge.x, edge.y)
			if y > 0.55 and not _occupied(edge,parcels,roads,3.8):
				_stamp("leaf", "reed", Vector3(edge.x, y + 0.21, edge.y), Vector3(0.58, 0.54, 0.45), 0.6)


func _crop_rows(center: Vector2, roads: Array) -> void:
	var rows := _rng.randi_range(5, 8)
	var base := center + Vector2(_rng.randf_range(-66.0, 35.0), _rng.randf_range(-65.0, 23.0))
	for row in rows:
		for section in 12:
			var at := base + Vector2(section * 6.5, row * 3.15)
			var y := _terrain.surface(at.x, at.y)
			if y < 2.0 or _occupied(at, [], roads, 13.0):
				continue
			_stamp("leaf", "field", Vector3(at.x, y + 0.09, at.y), Vector3(6.6, 0.28, 1.23), 0.0)


func _occupied(at: Vector2, parcels: Array, roads: Array, distance: float) -> bool:
	for parcel in parcels:
		var base: Vector3 = parcel.at
		if at.distance_squared_to(Vector2(base.x, base.z)) < distance * distance:
			return true
	for road in roads:
		var a: Vector2 = road[0]
		var b: Vector2 = road[1]
		var width := float(road[4]) * 0.5 + 2.5
		var center := a.lerp(b, 0.5)
		if at.distance_squared_to(center) <= width * width + 19.0:
			return true
	return false


func _tree(base: Vector3, size: float, conifer: bool) -> void:
	var foliage: String = "needle" if conifer else FOREST_TYPES[_rng.randi_range(0, 2)]
	var spin := _rng.randf_range(-PI, PI)
	var split := Vector3(0.24, 2.34, 0.13).rotated(Vector3.UP, spin) * size
	var top := Vector3(0.0, 4.27, 0.06).rotated(Vector3.UP, spin) * size
	_beam(base, base + split, size * 0.23, "birch" if not conifer else "bark", true)
	_beam(base + split, base + top, size * 0.141, "birch" if not conifer else "bark", true)
	if conifer:
		for tier in 4:
			var diameter := (2.52 - 0.43 * tier) * size
			_stamp("leaf", foliage, base + Vector3(0, (2.4 + 0.58 * tier) * size, 0), Vector3(diameter, 1.4 * size, diameter), spin)
	else:
		for limb in 4:
			var yaw := spin + limb * TAU / 4.0
			var offset := Vector3(cos(yaw) * 0.61, 1.12 + limb * 0.21, sin(yaw) * 0.82) * size
			var endpoint := base + split + offset
			_beam(base + split * 0.82, endpoint, size * 0.108, "bark")
			_stamp("leaf", foliage, endpoint, Vector3(1.68, 1.98, 1.73) * size, yaw)
		_stamp("leaf", "light_leaf", base + top, Vector3(2.08, 2.03, 1.94) * size, spin)


func _house(base: Vector3, entry: Dictionary) -> void:
	var address: Dictionary = entry.address
	var name: String = address.settlement
	var index := int(entry.index)
	var paint: String = COTTAGE_COATS[(index + int(index / 5)) % COTTAGE_COATS.size()]
	if index % 5 == 3 and TOWN_COATS.has(name):
		paint = str(TOWN_COATS[name])
	var width := 6.42 + fmod(float(index), 4.0) * 0.38
	var depth := 7.42
	var height := 2.82 + fmod(float(entry.index), 3.0) * 0.19
	_cabin(base, width, depth, height, paint, true, index)
	_text("%s, %d" % [address.street, int(address.number)], base + Vector3(0.97, 1.84, depth * 0.5 + 0.064), 0.0067, 14, "#eadcb9")
	if int(entry.index) % 4 == 0:
		_box("light_wood", base + Vector3(-width * 0.37, 0.45, depth * 0.56), Vector3(0.81, 0.58, 0.42))
	_cottage_yard(base, width, depth, index)


func _authored_home(base: Vector3, parcel: Dictionary) -> bool:
	if _home_scene == null and ResourceLoader.exists(RegionalHome.HOME_SCENE):
		_home_scene = load(RegionalHome.HOME_SCENE) as PackedScene
	if _home_scene == null:
		return false
	var heights := _footprint_heights(base, Vector2(6.44, 7.38))
	var knock_y := _terrain.footing(base.x, base.z + RegionalHome.PORCH_Z)
	base.y = maxf(base.y, heights.y - 0.080)
	var skirt_depth := maxf(0.12, base.y - heights.x + 0.04)
	_box("oxide", base + Vector3.DOWN * skirt_depth * 0.5, Vector3(6.44, skirt_depth, 7.38), true)
	var home := _home_scene.instantiate() as Node3D
	home.position = base
	var address: Dictionary = parcel.address
	home.call("configure_home", parcel.id, address, address.get("residents", []))
	_current.add_child(home)
	home.add_to_group(RegionalHome.GROUP)
	var knock_spot := home.get_node("KnockSpot") as Marker3D
	knock_spot.position.y = knock_y - base.y
	_home_path(base)
	return true


func _home_path(base: Vector3) -> void:
	const START_Z := 4.60
	const END_Z := 5.73
	var top := base.y + 0.099
	var bottom := _terrain.footing(base.x, base.z + END_Z)
	var slope := atan2(top - bottom, END_Z - START_Z)
	var center := Vector3(base.x, lerpf(top, bottom, 0.50) - 0.041, base.z + (START_Z + END_Z) * 0.50)
	var size := Vector3(1.28, 0.087, (END_Z - START_Z) / cos(slope))
	var pitch := Basis(Vector3.RIGHT, slope)
	_record("box", "lane", center, size, pitch)
	var shape := CollisionShape3D.new()
	var block := BoxShape3D.new()
	block.size = size
	shape.shape = block
	shape.transform = Transform3D(pitch, center)
	_body.add_child(shape)


func _cabin(base: Vector3, width: float, depth: float, height: float, paint: String, collision := true, variant := 0) -> void:
	var footing := Vector2(width * 1.041, depth * 1.031)
	var heights := _footprint_heights(base, footing)
	var top := base.y + 0.205
	var bottom := minf(base.y - 0.105, heights.x - 0.075)
	_box("oxide", Vector3(base.x, (top + bottom) * 0.5, base.z), Vector3(footing.x, top - bottom, footing.y), collision, "masonry")
	_box(paint, base + Vector3(0, height * 0.48, 0), Vector3(width, height, depth), collision, "siding")
	var roof_colors := ["roof_zinc", "roof_rust", "roof_pine", "slate"]
	var roof_color: String = roof_colors[(variant + 1) % roof_colors.size()]
	var rise := 1.34 + float(variant % 3) * 0.13
	_stamp("roof", roof_color, base + Vector3(0, height - .24 + rise * .5, 0), Vector3(width * 1.12, rise, depth * 1.11), 0.0, "roof")
	_box("tin", base + Vector3(0, height - 0.089, 0), Vector3(width * 1.09, 0.11, depth * 1.09), false, "siding")
	_box(roof_color, base + Vector3(0, height - .22 + rise, 0), Vector3(0.21, 0.081, depth * 1.12), false, "roof")
	var chimney := base + Vector3(width * (-.24 if variant % 2 else .25), height + .86 + float(variant % 3) * .13, -depth * .23)
	_box("oxide", chimney, Vector3(0.52, 1.25, 0.65), false, "masonry")
	_box("dark", chimney + Vector3.UP * .64, Vector3(0.64, .12, .77), false, "roof")
	_box("plank", base + Vector3(0, 1.04, depth * 0.5 + 0.048), Vector3(1.08, 2.08, 0.091))
	_box("dark", base + Vector3(0, 1.13, depth * 0.5 + 0.099), Vector3(0.88, 1.86, 0.047))
	_box("lane", base + Vector3(0.36, 0.94, depth * 0.5 + 0.133), Vector3(0.069, 0.11, 0.061))
	for side in [-1.0, 1.0]:
		var x: float = side * width * 0.33
		var window := base + Vector3(x, height * 0.56, depth * 0.5 + 0.076)
		_box("window_trim", window, Vector3(1.25, 1.16, .092), false, "siding")
		_box("window_dark", window + Vector3(0.0, 0.0, .056), Vector3(1.04, .96, .035))
		_box("window_soft", window + Vector3(.28, 0.0, .081), Vector3(.45, .91, .018))
		_box("window_trim", window + Vector3(-.012, .0, .095), Vector3(.047, .97, .058), false, "siding")
		_box("window_trim", window + Vector3(0.0, .59, .043), Vector3(1.33, .104, .11), false, "siding")
		_box("light_wood", window + Vector3(0.0, -.60, .064), Vector3(1.34, .12, .18), false, "siding")
		if variant % 3 == 1:
			_box("cottage_gray", window + Vector3(side * .73, 0, .05), Vector3(.22, 1.01, .10), false, "siding")
	_box("light_wood", base + Vector3(0.0, 2.14, depth * .5 + .10), Vector3(1.26, .095, .12), false, "siding")


func _footprint_heights(base: Vector3, size: Vector2) -> Vector2:
	var center := Vector2(base.x, base.z)
	var half := size * 0.5
	var outline := PackedVector2Array([center - half, center + Vector2(half.x, -half.y),
		center + half, center + Vector2(-half.x, half.y)])
	var heights := Vector2(base.y, base.y)
	for piece: PackedVector2Array in Terrain.ground_facets(outline):
		for point: Vector2 in piece:
			var y := _terrain.footing(point.x, point.y)
			heights.x = minf(heights.x, y)
			heights.y = maxf(heights.y, y)
	return heights


func _cottage_yard(base: Vector3, width: float, depth: float, variant: int) -> void:
	var xz := Vector2(base.x, base.z)
	var porch := xz + Vector2(0.0, depth * 0.5 + 1.05)
	_yard_patch(porch, Vector2(.72, 1.36), Color("#aa9575"))
	if variant % 6 == 5:
		return
	var paint := "picket" if variant % 3 != 0 else "picket_gray"
	var fence_z := depth * 0.5 + 1.04 + sin(variant * 1.71) * .34
	for side in [-1.0, 1.0]:
		if variant % 4 == 2 and side < 0.0:
			continue
		var from := xz + Vector2(side * 1.46, fence_z)
		var to := xz + Vector2(side * (width * 0.63), fence_z + .19 * side)
		_yard_fence(from, to, variant, paint)
	if variant % 4 != 1:
		var beds := xz - Vector2(.39 * sin(float(variant)), depth * .5 + 2.48)
		_yard_patch(beds, Vector2(2.14, 1.59), Color(COATS.garden_soil))
		for row in 3:
			var row_z := beds.y - 1.04 + row * .98
			_yard_patch(Vector2(beds.x, row_z), Vector2(1.91, .26), Color(COATS.seed_row))
			for seed_index in 8:
				if (variant + row * 3 + seed_index) % 11 == 0:
					continue
				var plant_x := beds.x - 1.65 + seed_index * .46
				var ground := _terrain.footing(plant_x, row_z)
				var size := .13 + .043 * float((variant + seed_index * 3) % 4)
				_stamp("leaf", "field" if row == 1 else "canopy", Vector3(plant_x, ground + size * .48, row_z), Vector3(size * 1.68, size, size * 1.42), seed_index * 1.39)
	if variant % 3 == 0:
		var rear := xz - Vector2(0, depth * .5 + 4.16)
		_yard_fence(rear + Vector2(-width * .48, .14), rear + Vector2(width * .51, -.33), variant + 3, paint)
		var side := xz + Vector2(-width * .65, -.36)
		_yard_patch(side, Vector2(.63, 1.95), Color(COATS.garden_soil))
		for row in 5:
			var z := side.y - 1.58 + row * .78
			var y := _terrain.footing(side.x, z)
			_stamp("leaf", "light_leaf", Vector3(side.x, y + .11, z), Vector3(.46, .25, .36), float(row))
	if variant % 7 == 5:
		var tree_at := xz + Vector2(-width - 2.2, -depth * .9)
		var tree: Node3D = AUTHORED_BIRCH.instantiate()
		tree.get_node("TrunkBody").free()
		tree.position = Vector3(tree_at.x, _terrain.footing(tree_at.x, tree_at.y) - .055, tree_at.y)
		tree.scale = Vector3.ONE * (.49 + float(variant % 3) * .06)
		tree.rotation.y = variant * 1.11
		_current.add_child(tree)


func _yard_fence(from: Vector2, to: Vector2, variant: int, paint: String) -> void:
	var count := maxi(2, ceili(from.distance_to(to) / .36))
	for index in range(count + 1):
		if (index + variant) % 9 == 6:
			continue
		var plan := from.lerp(to, float(index) / float(count))
		var ground := _terrain.footing(plan.x, plan.y)
		var height := .52 + sin(float(variant + index * 2)) * .11
		var yaw := sin(float(index * 3 + variant)) * .14
		var point := Vector3(plan.x, ground + height * .49, plan.y)
		var tilt := Basis(Vector3.UP, yaw) * Basis(Vector3.FORWARD, .06 * sin(float(index * 2 + variant)))
		_record("box", paint, point, Vector3(.161, height, .061), tilt, "siding")
		if index % 3 == 0 and index < count:
			var end := from.lerp(to, float(mini(index + 3, count)) / float(count))
			var target := Vector3(end.x, _terrain.footing(end.x, end.y) + .31, end.y)
			_beam(point + Vector3.UP * (.31 - height * .49), target, .052, paint)


func _yard_patch(center: Vector2, half: Vector2, tint: Color) -> void:
	var outline := PackedVector2Array([center - half, center + Vector2(half.x, -half.y),
		center + half, center + Vector2(-half.x, half.y)])
	for piece: PackedVector2Array in Terrain.ground_facets(outline):
		var indices := Geometry2D.triangulate_polygon(piece)
		_yard_triangles += floori(indices.size() / 3.0)
		for index: int in indices:
			var plan := piece[index]
			_yard_ground.set_color(tint)
			_yard_ground.add_vertex(Vector3(plan.x, _terrain.footing(plan.x, plan.y) + .024, plan.y))


func _window(at: Vector3, width: float, height: float) -> void:
	_box("birch", at, Vector3(width + 0.11, height + 0.11, 0.091))
	_box("glass", at + Vector3(0, 0, 0.054), Vector3(width, height, 0.039))
	_box("window", at + Vector3(0.25 * width, 0, 0.076), Vector3(width * 0.44, height * 0.91, 0.012))
	_box("birch", at + Vector3(0, 0, 0.085), Vector3(0.050, height, 0.038))


func _stop(at: Vector3, name: String) -> void:
	var shell: Node3D = BUS_SHELTER.instantiate()
	preload("res://world/brod/enamel.gd").apply(shell)
	shell.position = at + Vector3(2.3, -0.04, -0.72)
	_current.add_child(shell)
	_box("lane", at + Vector3(2.31, -0.091, -0.65), Vector3(2.41, 0.071, 3.81))
	_box("sign", at + Vector3(2.30, 2.12, 0.84), Vector3(1.19, 0.26, 0.047), true)
	_text(name, at + Vector3(2.30, 2.12, 0.870), 0.009, 21, "#ebddbc")
	_post(at + Vector3(1.72, 0, 2.10), "ОСТАНОВКА")


func _landmark(at: Vector3, info: Dictionary) -> void:
	var name: String = info.name
	var id: String = info.id
	var base := at + Vector3(0, 0, -4.55)
	match id:
		"klyuchi", "vyselki":
			_water_tower(base, id)
		"yar", "plotina", "kosa", "bukhta", "kamyshi":
			_walkway(base)
		"sad":
			_greenhouse(base)
		"berezovka":
			_market(base, "ГРИБНОЙ РЫНОК")
		"krutoy_log", "zavodskoe", "torfyanoe", "gorki", "olkhovka":
			_cabin(base, 8.1, 6.9, 3.28, "oxide")
			_box("tin", base + Vector3(-0.05, 1.58, 3.52), Vector3(2.85, 2.97, 0.10))
		_:
			_cabin(base, 9.3 if info.city else 6.8, 7.2, 3.8 if info.city else 2.94, TOWN_COATS.get(id, "green"))
	_post(at + Vector3(-1.18, 0, 0.30), name)


func _yard(at: Vector3, name: String, id: String) -> void:
	var house := at + Vector3(0, 0, -5.92)
	_cabin(house, 5.76, 7.76, 2.77, TOWN_COATS.get(id, "blue"))
	_post(at + Vector3(0.89, 0, -1.56), name)
	_bench(at + Vector3(-1.69, 0, -0.62))
	_box("lane", at + Vector3(0, 0.020, -0.52), Vector3(4.31, 0.031, 3.15))


func _venue(at: Vector3, info: Dictionary) -> void:
	if info.id in ["precinct","casino"]:
		_civic.address(_current,at,info.id)
		return
	if info.id == "greenhouse":
		_greenhouse(at)
	elif info.id == "island_office":
		_cabin(at, 9.6, 7.5, 4.03, "paper")
	elif info.id == "kunis_hall":
		_cabin(at, 11.8, 7.6, 5.31, "paper")
		for x in [-3.74, -1.72, 1.72, 3.74]:
			_box("lime", at + Vector3(x, 1.97, 3.896), Vector3(0.35, 3.88, 0.28))
		_box("lime", at + Vector3(0, 3.95, 3.94), Vector3(8.69, 0.34, 0.62))
	else:
		_cabin(at, 9.24, 7.81, 3.67, "blue" if info.id == "hotel" else "oxide")
	_box("sign", at + Vector3(0, 2.62, 4.02), Vector3(4.94, 0.46, 0.071))
	_text(info.name, at + Vector3(0, 2.61, 4.062), 0.010, 29, "#efdfbf")


func _brewery(at: Vector3, label: String) -> void:
	_box("oxide", at + Vector3(0, 2.66, 0), Vector3(17.6, 5.32, 11.2), true)
	_box("slate", at + Vector3(0, 5.37, 0), Vector3(18.18, 0.20, 11.71))
	_box("dark", at + Vector3(0, 0.29, 5.96), Vector3(6.38, 0.58, 1.74), true)
	_box("plank", at + Vector3(0, 2.27, 5.63), Vector3(5.65, 3.56, 0.091))
	_box("slate", at + Vector3(0, 4.37, 5.70), Vector3(12.7, 0.57, 0.19))
	_text("ПУЗЫРЧАТЫЙ КОНЬ", at + Vector3(0, 4.39, 5.816), 0.013, 42, "#eadab5")
	_text(label, at + Vector3(0, 3.92, 5.705), 0.0086, 22, "#e5d1b8")
	for x in [-7.23, 7.23]:
		_window(at + Vector3(x, 2.14, 5.628), 1.92, 1.41)
	for k in 3:
		var tank_at := at + Vector3(11.1 + k * 3.54, 0, -2.49)
		_stamp("trunk", "tin", tank_at + Vector3.UP * 3.12, Vector3(2.95, 6.25, 2.92), 0.0)
		_stamp("leaf", "snow", tank_at + Vector3.UP * 6.35, Vector3(2.92, 1.23, 2.91), 0.35)
		_box("slate", tank_at + Vector3(0, 0.20, 0), Vector3(3.11, 0.41, 3.15))
	for i in 5:
		_box("plank", at + Vector3(-3.51 - (i % 3) * 0.56, 0.27 + int(i / 3) * 0.44, 6.13), Vector3(0.50, 0.43, 0.57))


func _water_tower(at: Vector3, id: String) -> void:
	for x in [-0.87, 0.87]:
		for z in [-0.82, 0.82]:
			_beam(at + Vector3(x * 1.6, 0, z * 1.6), at + Vector3(x, 5.5, z), 0.21, "dark")
	_box("slate", at + Vector3(0, 2.30, 0), Vector3(2.53, 0.073, 2.37))
	_box("plank", at + Vector3(0, 5.53, 0), Vector3(2.91, 0.17, 2.74))
	_stamp("trunk", "tin" if id == "klyuchi" else "snow", at + Vector3(0, 6.64, 0), Vector3(2.49, 2.34, 2.48), 0.0)
	_stamp("leaf", "slate", at + Vector3(0, 7.79, 0), Vector3(2.67, 1.02, 2.64), 0.0)


func _greenhouse(at: Vector3) -> void:
	_box("green", at + Vector3(0, 1.19, 0), Vector3(8.26, 2.38, 7.38), true)
	_stamp("roof", "glass", at + Vector3(0, 2.82, 0), Vector3(8.63, 1.11, 7.63), 0.0)
	for column in 8:
		var x := -3.87 + column * 1.11
		_box("birch", at + Vector3(x, 1.18, 3.727), Vector3(0.043, 2.29, 0.097))
	_box("birch", at + Vector3(0, 1.29, 3.732), Vector3(8.28, 0.091, 0.11))
	_box("dark", at + Vector3(0, 1.023, 3.763), Vector3(1.16, 2.05, 0.126))
	for row in 4:
		var x := -3.6 + row * 2.42
		_box("light_wood", at + Vector3(x, 0.26, 4.55), Vector3(0.83, 0.52, 0.71))
		_stamp("leaf", "grape", at + Vector3(x, 0.60, 4.55), Vector3(0.71, 0.44, 0.62), 0.42)


func _walkway(at: Vector3) -> void:
	for column in 13:
		_box("plank", at + Vector3(-2.98 + column * 0.50, 0.11, 0), Vector3(0.473, 0.17, 2.15))
	_box("plank", at + Vector3(0, 0.08, 0), Vector3(6.49, 0.15, 2.10), true)
	_fence(at + Vector3(0, 0.19, -1.05), 6.45, false)
	_fence(at + Vector3(0, 0.19, 1.05), 6.45, false)


func _pier(at: Vector3, name: String) -> void:
	_walkway(at)
	_post(at + Vector3(3.18, 0, -1.51), name)
	_box("sign", at + Vector3(-2.82, 0.41, 0.36), Vector3(0.52, 0.82, 0.54))
	for x in [-2.2, 2.2]:
		_stamp("trunk", "dark", at + Vector3(x, 0.40, 0.95), Vector3(0.23, 0.76, 0.24), 0.0)


func _orchard(at: Vector3, name: String) -> void:
	_post(at + Vector3(-2.1, 0.0, 8.5), name)
	for row in 5:
		for column in 7:
			var spread := Vector3(column * 3.57 - 11.1, 0, row * 3.12 - 8.8)
			var base := at + spread
			base.y = _terrain.footing(base.x, base.z)
			_stamp("trunk", "bark", base + Vector3(0, 0.54, 0.0), Vector3(0.138, 1.08, 0.138), 0.0)
			Solids.segment(_body,base,base+Vector3.UP*1.08,.138)
			_stamp("leaf", "canopy", base + Vector3(0, 1.46, 0.0), Vector3(1.64, 1.65, 1.75), 0.6)
			for shift in [-0.38, 0.39]:
				_stamp("leaf", "paper", base + Vector3(shift, 1.90, 0.22), Vector3(0.68, 0.57, 0.74), 0.40)
	_fence(at + Vector3(-13.3, 0, -2.11), 15.72, true)
	_fence(at + Vector3(12.4, 0, -2.11), 15.72, true)


func _promenade(at: Vector3, name: String) -> void:
	_post(at + Vector3(2.2, 0.0, 2.04), name)
	for k in 9:
		var point := at + Vector3(-16.2 + k * 4.1, 0, 2.41)
		point.y = _terrain.footing(point.x, point.z)
		_box("lime", point + Vector3.UP * 0.28, Vector3(0.36, 0.55, 0.38))
		_stamp("trunk", "slate", point + Vector3.UP * 0.583, Vector3(0.40, 0.076, 0.41), 0.0)
	for k in 4:
		var seat := at + Vector3(-12.3 + k * 8.52, 0, -0.68)
		seat.y = _terrain.footing(seat.x, seat.z)
		_bench(seat)


func _platform(at: Vector3, name: String) -> void:
	if at.distance_to(Vector3(39.74,.0,126.))<1.:
		_civic.platform(_current,at)
		return
	_box("lane", at + Vector3(0, 0.06, 0), Vector3(1.92, 0.012, 15.56))
	_box("paper", at + Vector3(0.88, 0.09, 0), Vector3(0.086, 0.025, 15.66))
	_box("slate", at + Vector3(-0.68, 2.64, -1.2), Vector3(1.72, 0.13, 6.46))
	for z in [-3.79, 1.20]:
		_box("stove", at + Vector3(-1.18, 1.29, z), Vector3(0.089, 2.58, 0.091), true)
	_box("sign", at + Vector3(-0.68, 2.43, 2.086), Vector3(2.11, 0.39, 0.083), true)
	_text(name, at + Vector3(-0.68, 2.441, 2.137), 0.009, 24, "#f0e6cb")
	_bench(at + Vector3(-0.79, 0, -0.72))


func _plaza(at: Vector3, name: String) -> void:
	_stamp("trunk", "plaza_paving", at + Vector3.UP * 0.044, Vector3(25.2, 0.096, 25.2), 0.0)
	_stamp("trunk", "lime", at + Vector3.UP * 0.25, Vector3(4.89, 0.32, 4.88), 0.0)
	var basin := CollisionShape3D.new()
	var basin_shape := CylinderShape3D.new()
	basin_shape.radius = 2.44
	basin_shape.height = 0.48
	basin.shape = basin_shape
	basin.position = at + Vector3.UP * 0.24
	_body.add_child(basin)
	_stamp("trunk", "blue", at + Vector3.UP * 0.445, Vector3(4.37, 0.124, 4.36), 0.0)
	_stamp("trunk", "lime", at + Vector3.UP * 0.66, Vector3(0.92, 0.64, 0.92), 0.0)
	_stamp("trunk", "lime", at + Vector3.UP * 1.13, Vector3(1.42, 0.32, 1.42), 0.0)
	_stamp("trunk", "blue", at + Vector3.UP * 1.309, Vector3(1.15, 0.060, 1.15), 0.0)
	for place in range(8):
		var rad := place * TAU / 8.0 + 0.18
		var side := Vector3(cos(rad), 0, sin(rad))
		var planter := at + side * 10.93
		_stamp("trunk", "lime", planter + Vector3.UP * 0.23, Vector3(2.27, 0.46, 2.27), rad)
		_stamp("trunk", "forest", planter + Vector3.UP * 0.48, Vector3(1.97, 0.109, 1.98), rad)
		_tree(planter + Vector3.UP * 0.48, 0.73, false)
		_bench(at + side * 7.91)
	_post(at + Vector3(12.4, 0, 2.91), name)


func _bridge(at: Vector3, info: Dictionary) -> void:
	var span: float = info.span
	var columns := ceili(span / 4.2)
	for index in range(columns + 1):
		var x := at.x - span * 0.50 + span * index / columns
		for side in [-1.0, 1.0]:
			var z: float = at.z + side * 3.46
			var y := maxf(Terrain.SEA + 1.0, _terrain.surface(x, z) + 0.06)
			var point := Vector3(x, y, z)
			_box("lime", point + Vector3.UP * 0.44, Vector3(0.23, 0.89, 0.22))
			if index < columns:
				var next := span / columns
				var forward_height := maxf(Terrain.SEA + 1.0, _terrain.surface(x + next, z) + 0.06)
				_beam(point + Vector3.UP * 0.83, Vector3(x + next, forward_height + 0.83, z), 0.13, "slate")
			if index % 5 == 0:
				_box("oxide", point - Vector3.UP * 2.25, Vector3(0.84, 4.35, 0.94))
	_post(Vector3(at.x - span * 0.5 - 2.4, maxf(Terrain.SEA + 1.0, _terrain.surface(at.x - span * 0.5 - 2.4, at.z + 4.6)), at.z + 4.6), info.name)


func _pass(at: Vector3, name: String) -> void:
	for side in [-1.0, 1.0]:
		_box("oxide", at + Vector3(side * 3.56, 2.11, 0), Vector3(1.35, 4.22, 1.12), true)
		for row in 5:
			_box("slate", at + Vector3(side * 3.56, 0.32 + row * 0.71, 0.604), Vector3(1.31, 0.135, 0.123))
	_box("slate", at + Vector3(0, 4.27, 0.015), Vector3(8.47, 0.54, 1.14), true)
	_box("tin", at + Vector3(0, 4.66, 0.015), Vector3(8.81, 0.27, 1.37))
	_text(name, at + Vector3(0, 4.25, 0.627), 0.013, 32, "#e0d4b5")


func _shelter(at: Vector3, info: Dictionary) -> void:
	_cabin(at, 4.7, 5.01, 2.44, "stove")
	_post(at + Vector3(-2.10, 0, 2.80), info.name)
	for x in [-1.22, 1.18]:
		_box("plank", at + Vector3(x, 0.31, 3.21), Vector3(0.46, 0.61, 0.51))
	_bench(at + Vector3(-2.68, 0, 1.87))


func _pasture(at: Vector3, name: String) -> void:
	# The gate opens into two joined paddocks with a clear dirt route.
	_post(at + Vector3(-8.82, 0, -13.92), name)
	_fence(at + Vector3(-11.1, 0, -11.0), 22.0, false)
	_fence(at + Vector3(11.5, 0, -11.0), 14.8, false)
	_fence(at + Vector3(19.0, 0, 3.1), 27.95, true)
	_fence(at + Vector3(-22.0, 0, 3.1), 28.0, true)
	_fence(at + Vector3(-1.44, 0, 17.1), 41.1, false)
	_fence(at + Vector3(-1.07, 0, -9.15), 3.54, true)
	_fence(at + Vector3(3.22, 0, -9.15), 3.54, true)
	var barn_at := at + Vector3(-12.8, 0, 11.0)
	barn_at.y = _terrain.footing(barn_at.x, barn_at.z)
	_cabin(barn_at, 7.02, 5.58, 3.38, "plank")
	for k in range(9):
		var hay := at + Vector3(-19.0 + (k % 3) * 1.0, 0.29 + floori(float(k) / 3.0) * 0.55, 8.1)
		_box("reed", hay, Vector3(0.91, 0.52, 0.71))
	_cow(at + Vector3(4.2, 0, 6.1), 0.24, true)
	_cow(at + Vector3(-9.3, 0, -2.1), -1.01, false)
	_cow(at + Vector3(12.67, 0, 9.2), 1.88, true)
	for i in 55:
		var spot := at + Vector3(_rng.randf_range(-20, 17), 0.0, _rng.randf_range(-9.8, 16))
		spot.y = _terrain.footing(spot.x, spot.z)
		_stamp("leaf", "reed" if i % 4 == 0 else "canopy", spot + Vector3.UP * 0.12, Vector3(0.48, 0.28, 0.45), 0.4)


func _cow(at: Vector3, yaw: float, pale: bool) -> void:
	at.y = _terrain.footing(at.x, at.z)
	var rot := Basis(Vector3.UP, yaw)
	var color := "cow" if pale else "brown"
	_stamp("leaf", color, at + Vector3(0, 1.09, 0), Vector3(0.87, 0.96, 2.05), yaw)
	_stamp("leaf", "brown", at + rot * Vector3(-0.28, 1.2, -0.29), Vector3(0.51, 0.55, 1.07), yaw)
	_stamp("leaf", color, at + rot * Vector3(0, 1.00, 0.88), Vector3(0.48, 0.57, 0.81), yaw)
	_stamp("leaf", "brown", at + rot * Vector3(0, 0.68, 1.31), Vector3(0.43, 0.45, 0.68), yaw)
	_stamp("leaf", "cow", at + rot * Vector3(0, 0.59, 1.56), Vector3(0.45, 0.23, 0.31), yaw)
	for x in [-0.27, 0.27]:
		for z in [-0.67, 0.64]:
			_beam(at + rot * Vector3(x, 0.08, z), at + rot * Vector3(x * 0.92, 0.93, z * 0.95), 0.14, "brown")
		_stamp("leaf", "brown", at + rot * Vector3(x, 0.88, 1.27), Vector3(0.28, 0.098, 0.16), yaw)


func _market(at: Vector3, name: String) -> void:
	_post(at + Vector3(2.93, 0, 3.06), name)
	_box("lane", at + Vector3(0, 0.025, 0.65), Vector3(12.1, 0.028, 7.42))
	for column in range(3):
		var center := at + Vector3(-3.88 + column * 3.54, 0, -0.64)
		_market_stall(center, ["oxide", "awning", "blue"][column])
	_box("blue", at + Vector3(-6.2, 1.30, 0), Vector3(2.91, 2.63, 4.91), true)
	_box("slate", at + Vector3(-6.2, 2.70, 0), Vector3(3.16, 0.16, 5.06))
	_window(at + Vector3(-6.2, 1.82, 2.49), 1.99, 1.14)


func _market_stall(at: Vector3, cover: String) -> void:
	for x in [-1.28, 1.28]:
		for z in [-0.87, 0.88]:
			_box("plank", at + Vector3(x, 1.24, z), Vector3(0.10, 2.46, 0.11))
	_box(cover, at + Vector3(0, 2.46, 0), Vector3(2.85, 0.12, 2.06))
	_box("light_wood", at + Vector3(0, 0.84, 0.46), Vector3(2.4, 0.16, 0.81), true)
	for k in 3:
		var crate := at + Vector3(-0.76 + k * 0.75, 0.98, 0.46)
		_box("plank", crate, Vector3(0.69, 0.22, 0.50))
		for i in 6:
			_stamp("leaf", "tomato" if k % 2 else "canopy", crate + Vector3(-0.24 + (i % 3) * 0.24, 0.17, -0.11 + floori(float(i) / 3.0) * 0.20), Vector3(0.17, 0.15, 0.17), 0.0)


func _bench(at: Vector3) -> void:
	_box("plank", at + Vector3(0, 0.48, 0), Vector3(1.67, 0.05, 0.39))
	_box("plank", at + Vector3(0, 0.75, -0.19), Vector3(1.67, 0.18, 0.075))
	for x in [-0.68, 0.68]:
		_box("dark", at + Vector3(x, 0.24, 0), Vector3(0.075, 0.48, 0.37))


func _fence(at: Vector3, length: float, follow_z: bool) -> void:
	var segments := maxi(1, ceili(length / 1.72))
	var axis := Vector3.BACK if follow_z else Vector3.RIGHT
	for index in segments + 1:
		var p := at + axis * (-length * 0.50 + index * length / segments)
		p.y = maxf(at.y, _terrain.footing(p.x, p.z))
		_box("plank", p + Vector3(0, 0.45, 0), Vector3(0.085, 0.95, 0.091))
		if index == segments:
			continue
		var next := p + axis * (length / segments)
		next.y = maxf(at.y, _terrain.footing(next.x, next.z))
		for y in [0.35, 0.71]:
			_beam(p + Vector3.UP * y, next + Vector3.UP * y, 0.067, "fence")


func _lavatory(base: Vector3) -> void:
	# The open porch sits beside the solid tiled room and ticket window.
	_box("lime",base+Vector3(-.87,1.26,0),Vector3(2.08,2.52,2.75),true,"masonry")
	_box("green",base+Vector3(.64,1.27,-1.32),Vector3(1.2,2.54,.18),true,"siding")
	_box("slate",base+Vector3(0,2.64,0),Vector3(4,.24,3.23),true,"roof")
	_box("blue",base+Vector3(-.84,1.43,1.39),Vector3(1.22,.82,.085))
	_box("light_wood",base+Vector3(-.84,1.01,1.5),Vector3(1.42,.12,.4))
	_box("green",base+Vector3(1.56,1.2,1.35),Vector3(.12,2.4,.12),true)
	_box("sign",base+Vector3(.1,2.19,1.43),Vector3(3.15,.53,.12))
	_text("ТУАЛЕТ   ·   30 ₽",base+Vector3(.1,2.2,1.51),.009,33,"#f1e8ce")

func _post(at: Vector3, title: String) -> void:
	_box("dark", at + Vector3(0, 0.96, 0), Vector3(0.054, 1.94, 0.068), true)
	_box("sign", at + Vector3(0, 1.82, 0.032), Vector3(2.31, 0.35, 0.073), true)
	_text(title, at + Vector3(0, 1.83, 0.078), 0.0066, 22, "#ecdebd")


func _text(title: String, at: Vector3, scale_factor: float, size: int, tint: String) -> void:
	var label := Label3D.new()
	# At 720p a smaller glyph has no readable vertical pixel left past this distance.
	label.visibility_range_end = maxf(30.0, scale_factor * size * 620.0)
	label.text = title
	label.position = at
	label.modulate = Color(tint)
	label.pixel_size = scale_factor
	label.font_size = size
	label.outline_size = 0
	_current.add_child(label)


func _box(paint: String, at: Vector3, size: Vector3, collision := false, finish := "") -> void:
	_stamp("box", paint, at, size, 0.0, finish)
	if collision:
		var shape := CollisionShape3D.new()
		var block := BoxShape3D.new()
		block.size = size
		shape.shape = block
		shape.position = at
		_body.add_child(shape)


func _beam(a: Vector3, b: Vector3, width: float, coat: String, solid := false) -> void:
	var travel := b - a
	var up := travel.normalized()
	var cross := Vector3.RIGHT.cross(up).normalized()
	if cross.length_squared() < 0.01:
		cross = Vector3.FORWARD.cross(up).normalized()
	var twist := Basis(cross, up, cross.cross(up))
	_record("trunk", coat, a.lerp(b, 0.50), Vector3(width, travel.length(), width), twist)
	if solid:
		Solids.segment(_body,a,b,width)


func _stamp(kind: String, paint: String, at: Vector3, size: Vector3, yaw: float, finish := "") -> void:
	_record(kind, paint, at, size, Basis(Vector3.UP, yaw), finish)


func _record(kind: String, paint: String, at: Vector3, size: Vector3, basis: Basis, finish := "") -> void:
	var seasonal: bool = paint in ["forest", "canopy", "light_leaf", "needle", "field"]
	var surface := paint if seasonal else ""
	var key := kind + "|" + surface + "|" + finish
	var record: Dictionary = _data.get_or_add(key, {"kind": kind, "paint": surface, "poses": [], "colors": [], "finish": finish})
	record.poses.append(Transform3D(Basis(basis.x * size.x, basis.y * size.y, basis.z * size.z), at))
	if not seasonal:
		record.colors.append(Color(COATS[paint]))


func _flush() -> void:
	for record: Dictionary in _data.values():
		var mesh: Mesh = _cube
		var far_mesh: Mesh
		match str(record.kind):
			"boulder":
				mesh = Solids.rock_mesh()
			"roof":
				mesh = _roof
			"leaf":
				mesh = _leaf
				far_mesh = _plant_batches.simple_crown
			"trunk":
				mesh = _trunk
		var paint: Material = _common_paint if str(record.paint).is_empty() else _material(record.paint)
		if not str(record.finish).is_empty():
			paint = _rural_paint(str(record.finish))
		if record.kind == "boulder":
			paint = Solids.rock_material()
		_plant_batches.add(_current, mesh, far_mesh, record.poses, record.colors, paint, false)


func set_hour(hour: float) -> void:
	_civic.set_hour(hour)


func set_weather(season: int, wet: float) -> void:
	_civic.set_weather(season,wet)
	if not is_equal_approx(_wet_ground, wet):
		_wet_ground = wet
		for paint: ShaderMaterial in _rural_paints.values():
			paint.set_shader_parameter("wet", wet)
	if season == _season:
		return
	_season = season
	for key: String in ["forest", "canopy", "light_leaf", "needle", "field"]:
		var original := Color(COATS[key])
		var value := original
		if season == 1 and key != "needle":
			value = original.lerp(Color("#bd8844"), 0.65)
		elif season == 2:
			value = original.lerp(Color("#c4cccb"), 0.30 if key == "needle" else 0.55)
		elif season == 3:
			value = original.lerp(Color("#8baa65"), 0.34)
		_material(key).albedo_color = value


func _material(name: String) -> StandardMaterial3D:
	if not _materials.has(name):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(COATS[name])
		mat.roughness = 1.0
		_materials[name] = mat
	return _materials[name]


func _rural_paint(finishing: String) -> ShaderMaterial:
	if not _rural_paints.has(finishing):
		var material := ShaderMaterial.new()
		material.shader = RURAL
		material.set_shader_parameter("atlas", HOUSE_ATLAS)
		material.set_shader_parameter("loam", LOAM)
		material.set_shader_parameter("finish", RURAL_FINISHES[finishing])
		material.set_shader_parameter("wet", _wet_ground)
		_rural_paints[finishing] = material
	return _rural_paints[finishing]
