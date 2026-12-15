extends Node3D

const Grades := preload("res://world/north/grades.gd")
const LANDING := preload("res://world/river_landing.gd")
const LAND := preload("res://world/river_terrain.gdshader")
const WATER := preload("res://world/river_water.gdshader")
const SURFACES := preload("res://art/city_detail/surfaces.png")
const NEAR_DEPTH := [69.0, 42.0, 29.0, 20.0, 13.0, 8.0, 4.0, 1.0, 0.0, -2.0, -4.50]
const WATER_LEVEL := -0.42
const RAIL_CONTROLS := [Vector2(43.,126.),Vector2(42.6,34.),Vector2(41.8,-64.),
	Vector2(12.4,-165.),Vector2(-107.1,-277.6),Vector2(-338.1,-392.6),Vector2(-562.7,-505.2)]
static var _rail: Curve2D
static var _has_quay := ResourceLoader.exists("res://world/industrial_quay.gd")

var _water_mat := ShaderMaterial.new()
var _riverside := preload("res://world/brod/riverside.gd").new()
var _hills := ShaderMaterial.new()
var _landing := LANDING.new()


func _ready() -> void:
	add_to_group("brod_water")
	_water_mat.shader = WATER
	_hills.shader = LAND
	_hills.set_shader_parameter("surfaces",SURFACES)
	_add_surface(_shore(true), _hills, true)
	_add_surface(_shore(false), _hills, true)
	_add_surface(_water(WATER_LEVEL), _water_mat, false)
	# The ford rests on a bed collision beneath the actual water surface.
	_collider(_water(-1.29))
	_riverside.build(self,near_bank,near_height)
	add_child(_landing)
	_landing.configure(near_bank, far_bank, near_height, far_surface_height)


func north_houses(strips:Texture2D)->void:
	_water_mat.set_shader_parameter("houses",strips)


func air(cloud:float,fog:float,rain:float)->void:
	_water_mat.set_shader_parameter("air_mass",Vector3(cloud,fog,rain))


func set_dusk(darkness: float) -> void:
	_water_mat.set_shader_parameter("darkness", darkness)
	_hills.set_shader_parameter("darkness", darkness)
	_landing.set_dusk(darkness)
	_riverside.set_dusk(darkness)


func set_hour(hour: float) -> void:
	preload("res://world/brod/finishes.gd").water_light(_water_mat,hour)


func set_weather(season: int, wet: float) -> void:
	_water_mat.set_shader_parameter("rain",wet)
	_hills.set_shader_parameter("autumn", float(season == 1))
	_hills.set_shader_parameter("snow", float(season == 2))
	_hills.set_shader_parameter("wet", wet)
	_riverside.set_weather(season,wet)


# Keep tree trunks out of the swept path of the railcar, including the
# bend that crosses the ridge on its way to Zavodskoe.
static func near_track(at:Vector2,clearance:=3.85) -> bool:
	if at.y< -414. or at.y>132. or at.x>59. or at.x< -385.:
		return false
	if _rail==null:
		_rail = Curve2D.new()
		_rail.bake_interval = 8.5
		var last := RAIL_CONTROLS.size()-1
		for i in RAIL_CONTROLS.size():
			var p:Vector2 = RAIL_CONTROLS[i]
			var a:Vector2 = RAIL_CONTROLS[maxi(0,i-1)]
			var b:Vector2 = RAIL_CONTROLS[mini(last,i+1)]
			var tangent := (b-a).normalized()*minf(p.distance_to(a),p.distance_to(b))*.33
			_rail.add_point(p,-tangent,tangent)
	return _rail.get_closest_point(at).distance_squared_to(at)<clearance*clearance


# The built-up north quay and the bridge approach have designed planting.
static func north_town(at:Vector2) -> bool:
	if not _has_quay:
		return false
	return (at.x>=-169. and at.x<=153. and at.y>=-171. and at.y<=-63.) or (
			at.x>=-133. and at.x<=-51. and at.y>=-63. and at.y<=-57.) or (
			at.x>=-99. and at.x<=-91. and at.y>=-57. and at.y<=-42.) or (
			at.x>=-54. and at.x<=-35. and at.y>=-66. and at.y<=-10.)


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
	var natural := lerpf(WATER_LEVEL, 0.17, smoothstep(0.0, 8.0, depth)) + hills * apron * crest + distant + rolls * smoothstep(4.0, 40.0, depth)
	if _has_quay and depth>8. and depth<138. and x> -178. and x<163.:
		return Grades.grade(x,far_bank(x)-depth,natural,depth)
	return natural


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


static var _shore_cache := {}


static func _bank_grid(far_side:bool) -> Dictionary:
	if _shore_cache.has(far_side):
		return _shore_cache[far_side]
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
	var depths := PackedFloat32Array()
	for depth:float in path:
		depths.append(depth if far_side else -depth)
	var data := {"rows":rows,"depths":depths,"width":half_width,"columns":columns}
	_shore_cache[far_side] = data
	return data


## The earth at the far landing is a second, finer triangulation over the
## regional height field. Match its rendered triangles and actual collision
## faces exactly, including the uneven banks and their irregular grid spacing.
## -INF means no local ground (outside the shores or in the ford).
static func sample(x:float,z:float) -> float:
	if absf(x)>381. or z>71. or z< -431.:
		return -INF
	var far_side := z < (far_bank(x)+near_bank(x))*.5
	if not far_side and absf(x)>145.:
		return -INF
	var data := _bank_grid(far_side)
	var width:float = data.width
	var columns:int = data.columns
	var depths:PackedFloat32Array = data.depths
	var rows:Array[PackedVector3Array] = data.rows
	var depth := (far_bank(x) if far_side else near_bank(x))-z
	var index := clampi(depths.bsearch(depth)-1,0,depths.size()-2)
	var col := clampi(floori((x+width)*columns/(2.*width)),0,columns-1)
	# A column moves at most .88 m. Neighbouring rows can only be crossed
	# close to a join. In the usual case the first triangle pair suffices.
	for offset:int in [0,-1,1,-2,2]:
		var r := index+offset
		if r<0 or r+1>=rows.size():
			continue
		var above := rows[r]
		var below := rows[r+1]
		for across:int in [0,-1,1]:
			var c := col+across
			if c<0 or c>=columns:
				continue
			var height := _face_height(x,z,above[c],below[c],above[c+1])
			if height!=-INF:
				return height
			height = _face_height(x,z,below[c],below[c+1],above[c+1])
			if height!=-INF:
				return height
	return -INF


static func _face_height(x:float,z:float,a:Vector3,b:Vector3,c:Vector3) -> float:
	var ab := b-a
	var ac := c-a
	var det := ab.x*ac.z-ac.x*ab.z
	if absf(det)<.000001:
		return -INF
	var u := ((x-a.x)*ac.z-(z-a.z)*ac.x)/det
	var v := ((z-a.z)*ab.x-(x-a.x)*ab.z)/det
	if u< -.000001 or v< -.000001 or u+v>1.000001:
		return -INF
	return a.y+ab.y*u+ac.y*v


func _shore(far_side: bool) -> ArrayMesh:
	var data := _bank_grid(far_side)
	var columns:int = data.columns
	var rows:Array[PackedVector3Array] = data.rows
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
	# Continue the river to where the regional ground rises above the water.
	# At the ends of the detailed near bank a wider seam covers the coarser
	# triangulation, avoiding a dry cut across the river from the high street.
	var columns := 112
	for column in columns:
		var x0 := lerpf(-206.0, 206.0, float(column) / columns)
		var x1 := lerpf(-206.0, 206.0, float(column + 1) / columns)
		var near0 := near_bank(x0) + 0.18 + 11.0*smoothstep(141.,164.,absf(x0))
		var near1 := near_bank(x1) + 0.18 + 11.0*smoothstep(141.,164.,absf(x1))
		_water_vertex(mesh, x0, level, near0, 0.0)
		_water_vertex(mesh, x0, level, far_bank(x0) - 0.18, 1.0)
		_water_vertex(mesh, x1, level, near1, 0.0)
		_water_vertex(mesh, x0, level, far_bank(x0) - 0.18, 1.0)
		_water_vertex(mesh, x1, level, far_bank(x1) - 0.18, 1.0)
		_water_vertex(mesh, x1, level, near1, 0.0)
	mesh.generate_normals()
	mesh.index()
	return mesh.commit()


func _water_vertex(mesh: SurfaceTool, x: float, y: float, z: float, edge: float) -> void:
	mesh.set_uv(Vector2(x * 0.012, edge))
	mesh.add_vertex(Vector3(x, y, z))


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
