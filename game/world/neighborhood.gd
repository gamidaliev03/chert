extends Node3D

const PlantBatches := preload("res://world/regional_prop_batches.gd")
var _plant_batches := PlantBatches.new()

const Solids := preload("res://world/prop_solids.gd")
const STREET_BIRCH := preload("res://art/canon_grove/birch.tscn")
const RIVER_PINE := preload("res://art/canon_grove/pine.tscn")
const RIVER_LOD := preload("res://world/brod/grove_lod.gdshader")
const RIVER_BIRCH_ATLAS := preload("res://art/canon_grove/birch_far.png")
const RIVER_PINE_ATLAS := preload("res://art/canon_grove/pine_far.png")
const BILL := preload("res://props/check_folder.glb")

const PALETTE := {
	"asphalt": "#485060", "road_patch": "#52596a", "road_line": "#eeb35d",
	"concrete": "#b5aaa0", "curb": "#c2b7aa", "joint": "#747b75", "grass": "#717653",
	"cream": "#c3a78a", "green": "#82917e", "green_dark": "#657865", "green_light": "#97a18c",
	"tile": "#91847e", "tile_light": "#a0938b", "enamel": "#873e39", "tin": "#454948",
	"steel": "#4c5550", "steel_light": "#818681", "glass": "#52615e", "reflection": "#778886",
	"ochre": "#a58764", "terracotta": "#94675b", "panel": "#a3a49e", "panel_dark": "#777f7e",
	"brick": "#8f5f55", "brick_light": "#a87a68", "plaster": "#b7ad9d", "stone": "#746c60",
	"warm_wall": "#b19a82", "apron": "#526d61", "wood": "#734e39", "wood_light": "#9c6542",
	"seat": "#97553d", "linen": "#ae7358", "paper": "#e8d9b6", "pottery": "#cebc9c",
	"trunk": "#625447", "leaf_a": "#6d7650", "leaf_b": "#858255", "leaf_c": "#566342",
	"mountain": "#778287", "ridge": "#899391", "bottle": "#786b48", "gold": "#c39859",
	"soil": "#655947", "bench": "#7a483a", "awning_red": "#924e41", "awning_cream": "#c4a790",
	"roof_green": "#58695d",
}
const FACADE_Z := 6.0
const HOME_Z := 205.0
const RESTAURANT_WIDTH := 12.8
const TABLE_HEIGHT := 0.79
const RIVER := preload("res://world/riverback.gd")
const LAMP_POOL := preload("res://world/lamp_pool.gdshader")
const BUS_SHELTER := preload("res://world/models/stop_sadovaya.glb")
const SADOVAYA_YARD := preload("res://art/sadovaya_yard/yard.tscn")
const Finishes := preload("res://world/brod/finishes.gd")
const FINISH := {
	"concrete": Finishes.PAVING, "apron": Finishes.PAVING, "asphalt": Finishes.ASPHALT,
	"road_patch": Finishes.PATCH, "road_line": Finishes.STRIPE, "brick": Finishes.BRICK,
	"bench": Finishes.TIMBER, "wood": Finishes.TIMBER, "wood_light": Finishes.TIMBER,
	"linen": Finishes.CLOTH
}
const WORN_MATERIALS := {
	"apron": 0.56, "asphalt": 0.48, "concrete": 0.59, "curb": 0.8, "cream": 0.49,
	"green": 0.59, "green_dark": 0.57, "green_light": 0.61, "terracotta": 0.58,
	"grass": 0.47, "ochre": 0.68, "panel": 0.67, "panel_dark": 0.64,
	"stone": 0.54, "tile": 0.62, "tile_light": 0.43,
}

var _garden := preload("res://world/brod/garden_street.gd").new(self)
var _shapes := {}
var _materials := {}
var _mesh_bank := {}
var _physics: StaticBody3D
var _env: Environment
var _sky: ShaderMaterial
var _sun: DirectionalLight3D
var _last_sky_hour := -100.0
var _sun_sample:=-1
var _cloud := 0.0
var _mist:=.0
var _unclouded_fog:=Color.WHITE
var _unclouded_ambient:=Color.WHITE
var _unclouded_sun:=Color.WHITE
var _day:=1.
var _sheet:=Vector2.ZERO
var _drizzle:=-1.
var _season := -1
var _clear_ambient := 1.0
var _clear_sun := 1.0
var _window_colors: Array[StandardMaterial3D] = []
var _bank: Node3D
var _street_lamps: Array[OmniLight3D] = []
var _pool_paint: ShaderMaterial
var _lamp_pools: Array[MeshInstance3D] = []
var _pendant_lamps: Array[OmniLight3D] = []
var _rear_lod: Array[Dictionary] = []
var _food_props: Node3D
var _check_props: Node3D
var _seed := RandomNumberGenerator.new()


var street_footprints: Array = []


func _remember_building(at: Vector3, width: float, depth: float) -> void:
	var center := Vector2(at.x, at.z)
	var half_size := Vector2(width, depth) * .5
	street_footprints.append({"kind":"building", "start":center - half_size, "end":center + half_size})


func _ready() -> void:
	_seed.seed = 102
	_physics = StaticBody3D.new()
	_physics.name = "NeighborhoodCollision"
	add_child(_physics)
	_lighting()
	_bank = RIVER.new()
	add_child(_bank)
	_street()
	_restaurant()
	_distant_landscape()
	preload("res://world/brod/avenue_trees.gd").group(self)
	_flush_meshes()
	_place_table_props()
	set_hour(17.1)


func set_hour(hour: float) -> void:
	var day := Finishes.daylight(hour)
	var dusk := Finishes.dusk(hour)
	var lamplight := 1.0 - smoothstep(.12,.70,day)
	_day=day
	_unclouded_fog = Color("#263755").lerp(Color("#89b6d9"),day).lerp(Color("#c99683"),dusk*.72)
	_unclouded_ambient = Color("#829ddb").lerp(Color("#e6d7c4"), day).lerp(Color("#eda8ad"), dusk * 0.30)
	_clear_ambient = lerpf(.413,.583,day) + dusk * 0.13
	_pool_paint.set_shader_parameter("intensity", lamplight * 0.8)
	for pool in _lamp_pools:
		pool.visible = lamplight>.001
	if is_inside_tree():
		get_tree().call_group("brod_haloes","set_visible",lamplight>.001)
	_garden.set_hour(hour)
	_bank.set_dusk(1.0 - day)
	for key in ["asphalt", "concrete", "road_patch", "road_line"]:
		_material(key).set_shader_parameter("night", lamplight)
	for lamp in _street_lamps:
		lamp.light_energy = lamplight * 1.5
	if absf(hour - _last_sky_hour) >= 0.012:
		_last_sky_hour = hour
		_sky.set_shader_parameter("zenith", Color("#0c183c").lerp(Color("#287ddc"),day).lerp(Color("#644880"),dusk*.66))
		_sky.set_shader_parameter("horizon", Color("#36486a").lerp(Color("#bbdcfb"),day).lerp(Color("#fc9a69"),dusk*.76))
		_sky.set_shader_parameter("daylight", day)
		_sky.set_shader_parameter("dusk", dusk)
	_clear_sun = lerpf(.09,.76,day) + dusk*.085
	_unclouded_sun = Color("#9cabcb").lerp(Color("#ffdfb6"),day).lerp(Color("#ff984c"),dusk*.74)
	_weather_light()
	sun_track(hour)
	if is_inside_tree():
		get_tree().call_group("brod_interiors","daylight",hour)
	for window in _window_colors:
		window.emission_energy_multiplier = lerpf(0.73, 0.21, day)
	for lamp in _pendant_lamps:
		lamp.light_energy = lerpf(1.47, 0.75, day)


# The disc, the directional shadow and the river share one angle.
# Keep this path independent of updating every window and every street lamp.
func sun_track(hour:float) -> void:
	_sun.rotation=Finishes.sun_angles(hour)
	# Changing a sky uniform can invalidate the environment radiance
	# cache on WebGL. At normal clock speed a 1/8 minute interval is
	# under half a screen pixel of travel at the default resolution.
	var sample:=floori(hour*480.)
	if sample!=_sun_sample:
		_sun_sample=sample
		_sky.set_shader_parameter("sun_dir",_sun.basis.z)
	_bank.set_hour(hour)


func _weather_light() -> void:
	# A cloud softens the warm key and cools the highlights. Diffuse sky
	# light keeps faces readable under an overcast sky and at dusk.
	var veil:=clampf(_cloud*.86+_mist*.51,.0,1.)
	var milk:=Color("#3b485f").lerp(Color("#beccda"),_day)
	_env.fog_light_color=_unclouded_fog.lerp(milk,clampf(.57*_cloud+.91*_mist,.0,1.))
	_env.ambient_light_color=_unclouded_ambient.lerp(Color("#9baacb").lerp(Color("#c9d6ed"),_day),veil*.66)
	_env.ambient_light_energy=_clear_ambient*(1.0-.085*_cloud+.09*_mist)
	_sun.light_color=_unclouded_sun.lerp(Color("#c1d5ee"),veil*.57)
	_sun.light_energy=_clear_sun*(1.0-.585*_cloud)*(1.-.49*_mist)
	_sun.shadow_opacity=(.68+.29*_day)*(1.-.54*_cloud-.24*_mist)
	_bank.air(_cloud,_mist,_drizzle)
	_env.fog_depth_begin=lerpf(lerpf(124.,63.,_cloud),10.,_mist)
	_env.fog_depth_end=lerpf(lerpf(804.,324.,_cloud),81.,sqrt(_mist))
	_env.fog_density=lerpf(lerpf(.46,.81,_cloud),.975,_mist)
	_env.fog_sky_affect=.108+.52*_mist


func set_atmosphere(fog:float,drift:Vector2,rain:float) -> void:
	var mist:=clampf(fog,.0,1.)
	if absf(mist-_mist)>.001 or (mist!=_mist and mist==.0):
		_mist=mist
		_sky.set_shader_parameter("sea_mist",_mist)
		_weather_light()
	# The sky has no animated cloud pass when clear. Keep it cacheable.
	if _sheet.distance_squared_to(drift)>.000002:
		_sheet=drift
		if _cloud>.001:
			_sky.set_shader_parameter("cloud_offset",_sheet)
	if _drizzle!=rain:
		_drizzle=rain
		_bank.air(_cloud,_mist,_drizzle)
		for coating:String in ["asphalt","road_patch","road_line","concrete","curb","bench"]:
			var surface:ShaderMaterial=_material(coating)
			surface.set_shader_parameter("brod_drizzle",rain)


func set_weather(season: int, wetness: Variant, cloud := -1.0) -> void:
	var wet := float(wetness)
	_cloud = wet if cloud < 0.0 else cloud
	_weather_light()
	Solids.rock_material().set_shader_parameter("wet",float(wet))
	_sky.set_shader_parameter("cloud_cover", _cloud)
	_bank.set_weather(season, wet)
	_garden.set_weather(season,wet)
	if is_inside_tree():
		get_tree().call_group("brod_interiors","weather",wet)
	var grass: ShaderMaterial = _material("grass")
	grass.set_shader_parameter("rain", wet)
	for name in ["asphalt", "road_patch", "road_line", "concrete", "curb", "bench"]:
		var surface: ShaderMaterial = _material(name)
		surface.set_shader_parameter("rain", wet)
		surface.set_shader_parameter("snow", float(season == 2))
	if season == _season:
		return
	_season = season
	_sky.set_shader_parameter("autumn", float(season == 1))
	_sky.set_shader_parameter("winter", float(season == 2))
	var turf := [Color(PALETTE.grass), Color("#91805b"), Color("#c7ced1"), Color("#88975d")]
	grass.set_shader_parameter("paint", turf[0] if season == 2 else turf[season])
	grass.set_shader_parameter("snow", float(season == 2))
	var foliage := [Color.WHITE, Color("#eeb66f"), Color("#bfc5b5"), Color("#c9e8ab")]
	var birch: ShaderMaterial = preload("res://art/canon_grove/birch_foliage.tres")
	birch.set_shader_parameter("fall", float(season == 1))
	preload("res://world/brod/avenue_trees.gd").set_season(season)
	birch.set_shader_parameter("snow", float(season == 2))
	var pine: ShaderMaterial = preload("res://art/canon_grove/pine_foliage.tres")
	pine.set_shader_parameter("snow", float(season == 2))
	for tree: Dictionary in _rear_lod:
		var paint: ShaderMaterial = tree.material
		paint.set_shader_parameter("fall", float(season == 1 and not tree.pine))
		paint.set_shader_parameter("snow", float(season == 2))
	for key: String in ["leaf_a", "leaf_b", "leaf_c"]:
		var paint: StandardMaterial3D = _material(key)
		paint.albedo_color = Color(PALETTE[key]) * foliage[season]
		if season == 2:
			paint.albedo_color = paint.albedo_color.lightened(0.32)


func set_table_scene(food: bool, check_on_table: bool) -> void:
	_food_props.visible = food
	_check_props.visible = check_on_table


func _lighting() -> void:
	_env = Environment.new()
	var sky_instance := Sky.new()
	_sky = ShaderMaterial.new()
	_sky.shader = preload("res://world/brod/coast_sky.gdshader")
	_sky.set_shader_parameter("cumulus", Finishes.VIEW)
	_sky.set_shader_parameter("evening_valley", preload("res://art/canon_sky/evening_valley.jpg"))
	_sky.set_shader_parameter("ranges_and_bay", preload("res://art/canon_sky/ranges_and_bay.jpg"))
	sky_instance.sky_material = _sky
	_env.sky = sky_instance
	_env.fog_enabled = true
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_depth_begin = 145.0
	_env.fog_depth_end = 435.0
	_env.fog_density = .51
	_env.fog_sky_affect = .108
	_env.fog_aerial_perspective = .51
	_env.background_mode = Environment.BG_SKY
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_sky_contribution = 0.0
	var environment_node := WorldEnvironment.new()
	environment_node.environment = _env
	add_child(environment_node)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.directional_shadow_max_distance = 44.0
	_sun.directional_shadow_split_1 = 0.26
	_sun.directional_shadow_blend_splits = true
	_sun.directional_shadow_fade_start = .72
	_sun.shadow_bias = .086
	_sun.shadow_normal_bias = 1.36
	add_child(_sun)
	for daylight in [Color("#ad8862"), Color("#c29a6b"), Color("#ac947d")]:
		var window := StandardMaterial3D.new()
		window.albedo_color = daylight
		window.roughness = 0.9
		window.emission_enabled = true
		window.emission = Color("#f2b46c")
		_window_colors.append(window)
	_materials["window_a"] = _window_colors[0]
	_materials["window_b"] = _window_colors[1]
	_materials["window_c"] = _window_colors[2]
	_pool_paint = ShaderMaterial.new()
	_pool_paint.shader = LAMP_POOL


func _street() -> void:
	# Continuous ground under the sidewalk, forecourt and traffic lane.
	_block("grass", Vector3(0, -0.56, 113), Vector3(45, 1, 251), true)
	_collider(Vector3(0, -0.42, 113), Vector3(45, 0.84, 251))
	_grade_verges()
	_block("asphalt", Vector3(9.2, -0.11, 109), Vector3(10.1, 0.14, 243))
	_block("concrete", Vector3(0.6, -0.11, 108), Vector3(6.7, 0.22, 244))
	_block("concrete", Vector3(17.0, -0.10, 108), Vector3(4.5, 0.20, 244))
	_block("joint", Vector3(3.91, -0.012, 109), Vector3(0.08, 0.02, 242))
	_block("curb", Vector3(4.06, -0.016, 109), Vector3(0.17, 0.03, 242))
	_block("curb", Vector3(14.65, -0.016, 109), Vector3(0.17, 0.03, 242))
	for index in 82:
		var z := 8.4 + float(index) * 2.63
		_block("joint", Vector3(0.57, 0.001, z), Vector3(6.65, 0.003, 0.021))
		_block("joint", Vector3(1.3 if index % 2 else -0.2, 0.002, z - 1.31), Vector3(0.019, 0.004, 2.63))
		_block("joint", Vector3(4.065, 0.002, z), Vector3(0.16, 0.004, 0.019))
		if index % 3 == 0 and absf(z-60.2)>3. and absf(z-192.85)>3.:
			_block("road_line", Vector3(9.20, -0.037, z), Vector3(0.10, 0.004, 3.60))
		if index % 5 == 0:
			_block("road_patch", Vector3(8.3, -0.038, z + 0.2), Vector3(3.7, 0.004, _seed.randf_range(1.2, 3.1)))
	for index in 7:
		_block("road_line", Vector3(4.90 + index * 1.32, -0.034, 22.8), Vector3(0.72, 0.008, 2.9))
		_block("road_line", Vector3(4.90 + index * 1.32, -0.034, 60.20), Vector3(0.72, 0.008, 1.94))
		for crossing: float in [130.83,152.91,192.85]:
			_block("road_line", Vector3(5.163 + index * 1.357, -.031, crossing), Vector3(.753,.009,2.612))
	_block("concrete", Vector3(-6.42, 0.004, 60.19), Vector3(7.75, 0.007, 1.96))
	_block("road_line", Vector3(6.36, -0.033, 15.2), Vector3(0.09, 0.007, 4.2))
	_block("road_line", Vector3(9.55, -0.033, 15.2), Vector3(0.09, 0.007, 4.2))
	_block("road_line", Vector3(7.96, -0.033, 13.1), Vector3(3.22, 0.007, 0.09))
	_stop(Vector3(3.48, 0, 35.0))
	_stop(Vector3(16.65, 0, 164.0))
	_garden.shop(Vector3(-7.5, 0, 55.0), Vector3(8.0, 3.45, 8.0), "apron", "ХЛЕБ", "СВЕЖИЙ  •  8–20")
	_garden.shop(Vector3(-10.5, 0, 92.0), Vector3(13.0, 4.1, 9.5), "cream", "ДОМ БЫТА", "КЛЮЧИ  •  РЕМОНТ")
	_garden.shop(Vector3(22.0, 0, 136.0), Vector3(11.0, 4.0, 9.0), "ochre", "АПТЕКА", "С 8:00 ДО 21:00")
	_garden.house(Vector3(-18.4, 0, 6.50), 4, 5, "terracotta")
	_garden.house(Vector3(-11.6, 0, 19), 4, 5, "panel")
	_garden.house(Vector3(25.0, 0, 45), 5, 6, "panel_dark", PI)
	_garden.house(Vector3(26.0, 0, 74), 4, 5, "cream", PI)
	_garden.house(Vector3(-13.0, 0, 116), 5, 6, "panel")
	_garden.house(Vector3(-9.2, 0, 162), 4, 4, "cream")
	_garden.house(Vector3(25.0, 0, 183), 4, 5, "panel", PI)
	_garden.house(Vector3(-8.0, 0, HOME_Z + 8.6), 5, 5, "panel_dark")
	_garden.street()
	var yard := SADOVAYA_YARD.instantiate() as Node3D
	add_child(yard)
	preload("res://world/brod/enamel.gd").apply(yard)
	yard.position = Vector3(-22.5, .012, 197.3)
	yard.rotation.y = PI * .5
	_block("concrete", Vector3(-9.5, -.040, 197.3), Vector3(14.6, .100, 3.92), true)
	for z in [11.9, 31.0, 71.91, 83.0, 110.0, 151.0, 175.5, 194.0, 214.0]:
		_street_birch(Vector3(-3.5, 0, z))
	for z in [21.0, 53.7, 77.88, 107.0, 129.92, 190.06, 221.0]:
		_street_birch(Vector3(19.6, 0, z))
	for z in [6.82, 21.1, 48.0, 80.0, 112.0, 144.0, 176.0, 216.5]:
		_streetlamp(Vector3(3.82,.0,z))
	_streetlamp(Vector3(14.90, 0.0, 4.5), -1.0)
	for z in [28.,49.,74.,101.,137.,157.,179.,203.,222.]:
		_streetlamp(Vector3(14.90,0.,z),-1.)
	_streetlamp(Vector3(23.541, -.143, -6.174), -1.0)
	for index in 43:
		var x := -3.15 if index % 2 else 18.65
		var z := _seed.randf_range(10.0, 220.0)
		_tuft(Vector3(x + _seed.randf_range(-0.4, 0.4), 0, z), _seed.randf_range(0.45, 0.90))
	_fence(Vector3(-4,0,74.85),7.30,.82,true)
	_fence(Vector3(-4, 0, 137), 12.0, 0.82, true)
	_bench(Vector3(-2.2, 0, 43.0), PI * 0.5, false)
	_bench(Vector3(-2.2, 0, 199.2), PI * 0.5, false)
	_street_sign(Vector3(3.14, 0, 26.6), "СОЛНЕЧНЫЙ БРОД")


func _grade_verges() -> void:
	# Sadovaya stands 19 cm above the streamed grass. Join both surfaces
	# with traversable slopes, including the corners at either end.
	var strip := preload("res://world/brod/block_mesh.gd").new()
	var center := Vector3(0.,0.,113.)
	var corners := [Vector3(-1.,0.,-1.),Vector3(1.,0.,-1.),Vector3(1.,0.,1.),Vector3(-1.,0.,1.)]
	var inner := Vector3(22.499,0.,125.499)
	var outer := Vector3(24.,0.,127.)
	for i in 4:
		var c: Vector3 = corners[i]
		var d: Vector3 = corners[(i+1)%4]
		var a := center+c*inner-Vector3.UP*.003
		var b := center+d*inner-Vector3.UP*.003
		var z := center+d*outer-Vector3.UP*.194
		var w := center+c*outer-Vector3.UP*.194
		var n := (b-a).cross(z-a).normalized()
		strip.quad(a,b,z,w,n,0,Vector2.ONE,Color.WHITE,.0,true)
	strip.finish(self,_material("grass"))


func _restaurant() -> void:
	_tile_floor()
	var walls := [
		[Vector3(-6.40, 2.02, -1.06), Vector3(0.28, 4.04, 14.36)],
		[Vector3(6.40, 2.02, -1.06), Vector3(0.28, 4.04, 14.36)],
		[Vector3(0, 2.02, -8.12), Vector3(RESTAURANT_WIDTH, 4.04, 0.26)],
		[Vector3(0, 3.62, FACADE_Z), Vector3(RESTAURANT_WIDTH, 0.86, 0.28)],
	]
	for wall in walls:
		_block("green", wall[0], wall[1], true, true)
	_block("tin", Vector3(0, 4.18, -1.04), Vector3(13.61, 0.26, 14.91), false, true)
	_block("green_dark", Vector3(0, 4.04, 6.16), Vector3(13.21, 0.20, 0.33), false, true)
	_block("steel", Vector3(0, 3.88, 6.16), Vector3(13.05, 0.055, 0.29))
	_place_front_windows()
	_install_facade_sign()
	_awning(-3.9, 3.75)
	_awning(3.9, 3.75)
	_block("apron", Vector3(-1.16, 1.40, 6.05), Vector3(0.13, 2.79, 0.31), false, true)
	_block("apron", Vector3(1.16, 1.40, 6.05), Vector3(0.13, 2.79, 0.31), false, true)
	_block("apron", Vector3(0, 2.81, 6.05), Vector3(2.4, 0.12, 0.31))
	_block("tin", Vector3(0, 0.014, 6.05), Vector3(2.16, 0.016, 0.49))
	_open_door()
	_sign("СТОЛОВАЯ  /  ЛЕТНЯЯ ВЕРАНДА", Vector3(0, 3.06, 6.155), 0.0072, Color("#d3cca9"), 33)

	_block("stone", Vector3(6.40, 0.32, -1.0), Vector3(0.31, 0.64, 14.2))
	_block("cream", Vector3(6.56, 0.66, -1.0), Vector3(0.05, 0.08, 14.2))
	_block("terracotta", Vector3(-6.06, 4.63, -5.18), Vector3(0.74, 1.24, 0.77), false, true)
	_block("tin", Vector3(-6.06, 5.28, -5.18), Vector3(0.91, 0.13, 0.93))
	_downpipe(Vector3(6.25, 0, 6.24))
	_mural()
	_veranda()
	_interior()
	# Outdoor planters frame the entry while keeping the X=0 walkway clear.
	_flowerbox(Vector3(5.04, 0.39, 6.52), 1.76)
	_flowerbox(Vector3(2.84, 0.34, 6.57), 1.35)


func _tile_floor() -> void:
	var floor_material := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 world_p;
void vertex() {
	world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = world_p.xz * 2.08;
	vec2 cell = floor(p);
	vec2 seam = min(fract(p), 1.0 - fract(p));
	float fade = max(fwidth(p.x), fwidth(p.y));
	float tile = smoothstep(0.016, 0.029 + fade, min(seam.x, seam.y));
	float random_tone = fract(sin(dot(cell, vec2(31.421, 45.163))) * 7148.21);
	vec3 tone = mix(vec3(0.44, 0.28, 0.21), vec3(0.58, 0.44, 0.34), mod(cell.x + cell.y, 2.0));
	float mottling = sin(world_p.x * 120.6 + sin(world_p.z * 41.2)) * sin(world_p.z * 113.7) * (1.0 - smoothstep(0.04, 0.2, fade));
	ALBEDO = mix(vec3(0.29, 0.25, 0.22), tone * (mix(0.86, 1.09, random_tone) + mottling * 0.03), tile);
	ROUGHNESS = 0.73;
}
"""
	floor_material.shader = shader
	_materials["hall_floor"] = floor_material
	_block("hall_floor", Vector3(0, -0.119, -1.06), Vector3(RESTAURANT_WIDTH, 0.24, 14.15))


func _place_front_windows() -> void:
	for side in [-1.0, 1.0]:
		var mid: float = side * 3.82
		_block("green", Vector3(mid, 0.53, FACADE_Z), Vector3(5.14, 1.06, 0.26), true, true)
		_block("green_light", Vector3(mid, 2.97, FACADE_Z), Vector3(5.14, 0.44, 0.26), true, true)
		_block("green", Vector3(side * 6.08, 1.97, FACADE_Z), Vector3(0.63, 2.02, 0.26), true, true)
		_block("green_dark", Vector3(side * 3.85, 1.96, FACADE_Z), Vector3(0.24, 1.94, 0.26), true, true)
		_block("green_dark", Vector3(side * 1.57, 1.92, FACADE_Z), Vector3(0.67, 2.4, 0.26), true, true)
		for bay in [2.73, 4.95]:
			var x: float = side * bay
			# Open window reveals real furniture. The invisible plane keeps the sill impassable.
			_collider(Vector3(x, 1.91, FACADE_Z), Vector3(1.96, 1.77, 0.11))
			_block("steel", Vector3(x, 1.90, 6.031), Vector3(0.07, 1.76, 0.10))
			_block("steel_light", Vector3(x, 1.05, 6.15), Vector3(2.01, 0.10, 0.22))
			_block("steel", Vector3(x, 2.76, 6.05), Vector3(2.02, 0.08, 0.13))
			_block("steel", Vector3(x, 2.29, 6.05), Vector3(1.94, 0.055, 0.09))
			_block("steel", Vector3(x - 0.93, 1.92, 6.05), Vector3(0.08, 1.72, 0.12))
			_block("steel", Vector3(x + 0.93, 1.92, 6.05), Vector3(0.08, 1.72, 0.12))
		for column in 9:
			for row in 2:
				var x: float = side * (1.47 + column * 0.54)
				var paint := "tile_light" if (column * 3 + row) % 5 == 0 else "tile"
				_block(paint, Vector3(x, 0.153 + row * 0.30, 6.15), Vector3(0.523, 0.282, 0.055))
		for index in 5:
			var x: float = side * (1.44 + index * 1.075)
			_block("green_dark", Vector3(x, 3.36, 6.144), Vector3(0.034, 0.22, 0.026))
		_block("green_dark", Vector3(mid, 0.64, 6.160), Vector3(5.08, 0.035, 0.23))


func _install_facade_sign() -> void:
	_block("steel", Vector3(0, 3.63, 6.27), Vector3(7.24, 0.79, 0.26), false, true)
	_block("enamel", Vector3(0, 3.64, 6.431), Vector3(7.11, 0.71, 0.13))
	for x in [-3.39, 3.39]:
		for y in [3.39, 3.89]:
			_block("steel_light", Vector3(x, y, 6.505), Vector3(0.065, 0.065, 0.042))
	_sign("ДО ПОЛУЧКИ", Vector3(0, 3.637, 6.509), 0.0078, Color("#f3dfb5"), 99)
	for index in 8:
		var x := _seed.randf_range(-3.51, 3.51)
		var paint_height := _seed.randf_range(0.035, 0.087)
		_block("steel_light", Vector3(x, 3.30 + paint_height / 2.0, 6.498), Vector3(_seed.randf_range(0.05, 0.21), paint_height, 0.016))


func _open_door() -> void:
	var basis := Basis(Vector3.UP, deg_to_rad(-84.0))
	var hinge := Vector3(1.1, 0, 6.05)
	for face in [
		[Vector3(-0.545, 0.46, 0), Vector3(1.04, 0.92, 0.10), "apron"],
		[Vector3(-1.06, 1.82, 0), Vector3(0.09, 1.82, 0.11), "apron"],
		[Vector3(-0.045, 1.82, 0), Vector3(0.09, 1.82, 0.11), "apron"],
		[Vector3(-0.545, 2.70, 0), Vector3(1.04, 0.09, 0.11), "apron"],
		[Vector3(-0.545, 1.8, 0), Vector3(1.05, 0.08, 0.10), "apron"],
		[Vector3(-0.96, 1.05, 0.1), Vector3(0.052, 0.22, 0.06), "gold"],
	]:
		_mesh_stamp("box", face[2], hinge + basis * face[0], face[1], basis)
	_collider(hinge + basis * Vector3(-0.55, 1.35, 0), Vector3(1.04, 2.68, 0.10), basis)
	# Chalkboard needs a deliberate approach, out of the travel path.
	_block("wood_light", Vector3(-1.57, 1.22, 6.31), Vector3(0.50, 0.76, 0.25))
	_block("tin", Vector3(-1.57, 1.23, 6.451), Vector3(0.41, 0.665, 0.05))
	_sign("СЕГОДНЯ\nСУП\nЖАРКОЕ\nКОМПОТ", Vector3(-1.57, 1.23, 6.48), 0.008, Color("#e6dec6"), 17)


func _awning(x: float, width: float) -> void:
	const SLATS := 11
	var pitch := Basis(Vector3.RIGHT, deg_to_rad(15.0))
	for index in SLATS:
		var center := x - width * 0.5 + (0.5 + index) * width / float(SLATS)
		var fabric := "awning_red" if index % 2 == 0 else "awning_cream"
		_mesh_stamp("box", fabric, Vector3(center, 2.83, 6.77), Vector3(width / float(SLATS), 0.035, 1.45), pitch, true)
		_block(fabric, Vector3(center, 2.58, 7.474), Vector3(width / float(SLATS), 0.20, 0.048), false, true)
	_beam(Vector3(x - width * 0.43, 2.33, 6.14), Vector3(x - width * 0.43, 2.69, 7.42), 0.056, "steel")
	_beam(Vector3(x + width * 0.43, 2.33, 6.14), Vector3(x + width * 0.43, 2.69, 7.42), 0.056, "steel")


func _veranda() -> void:
	_block("stone", Vector3(-4.29, -0.029, 9.02), Vector3(3.72, 0.30, 3.84), true)
	# Lower tread is low enough for the controller's normal curb clearance.
	_block("curb", Vector3(-4.23, 0.035, 11.16), Vector3(2.03, 0.071, 0.54), true)
	_mesh_stamp("box", "curb", Vector3(-4.23, 0.067, 10.94), Vector3(2.03, 0.11, 0.54), Basis(Vector3.RIGHT, 0.15))
	for slat in 16:
		_block("wood", Vector3(-4.29, 0.124, 7.23 + slat * 0.233), Vector3(3.67, 0.027, 0.215))
	_fence(Vector3(-6.06, 0.13, 9.08), 3.63, 0.87, true)
	_fence(Vector3(-2.48, 0.13, 9.08), 3.63, 0.87, true)
	_fence(Vector3(-5.62, 0.13, 10.88), 0.86, 0.87, false)
	_fence(Vector3(-2.92, 0.13, 10.88), 0.86, 0.87, false)
	_table(Vector3(-4.15, 0.138, 9.06), Vector2(1.04, 0.86), false)
	_chair(Vector3(-5.03, 0.138, 9.05), PI * 0.5)
	_chair(Vector3(-3.28, 0.138, 9.05), -PI * 0.5)


func _interior() -> void:
	for side in [-1.0, 1.0]:
		_block("apron", Vector3(side * 6.246, 0.60, -1.13), Vector3(0.055, 1.2, 13.89))
		_block("cream", Vector3(side * 6.25, 2.48, -1.13), Vector3(0.06, 2.56, 13.89))
		_block("wood", Vector3(side * 6.195, 1.2, -1.13), Vector3(0.08, 0.08, 13.89))
		_block("wood", Vector3(side * 6.19, 0.06, -1.13), Vector3(0.08, 0.12, 13.89))
	_block("cream", Vector3(0, 2.13, -7.969), Vector3(12.40, 3.79, 0.08))
	_block("apron", Vector3(0, 0.55, -7.907), Vector3(12.4, 1.1, 0.07))
	_block("wood", Vector3(0, 1.1, -7.861), Vector3(12.4, 0.11, 0.06))
	_block("warm_wall", Vector3(0, 4.02, -1.06), Vector3(12.74, 0.08, 14.07))
	for z in [3.6, -0.8, -5.2]:
		_block("wood", Vector3(0, 3.94, z), Vector3(12.6, 0.13, 0.20))

	_table(Vector3(3.15, 0, -1.78), Vector2(0.91, 1.48), true)
	_chair(Vector3(2.30, 0, -1.60), PI * 0.5, false)
	_chair(Vector3(4.00, 0, -1.60), -PI * 0.5, false)
	_chair(Vector3(3.10, 0, -3.40), 0.0, false)
	_table(Vector3(4.30, 0, 3.19), Vector2(1.35, 0.86), true)
	_chair(Vector3(4.3, 0, 4.09), PI)
	_chair(Vector3(3.16, 0, 3.19), PI * 0.5)
	_table(Vector3(4.03, 0, -6.20), Vector2(1.34, 0.86), true)
	_chair(Vector3(4.03, 0, -7.14), 0.0)
	_chair(Vector3(5.14, 0, -6.20), -PI * 0.5)
	_table(Vector3(-3.49, 0, 3.57), Vector2(1.25, 0.87), true)
	_chair(Vector3(-4.57, 0, 3.57), PI * 0.5)
	_chair(Vector3(-2.42, 0, 3.57), -PI * 0.5)

	_block("wood", Vector3(-5.61, 0.54, -2.66), Vector3(0.83, 1.08, 4.14), true)
	_block("wood_light", Vector3(-5.59, 1.071, -2.66), Vector3(1.02, 0.095, 4.24))
	for index in 14:
		_block("wood_light", Vector3(-5.175, 0.50, -4.57 + index * 0.273), Vector3(0.014, 0.88, 0.048))
	_block("tin", Vector3(-5.54, 1.25, -1.25), Vector3(0.49, 0.26, 0.39))
	_block("glass", Vector3(-5.28, 1.30, -1.24), Vector3(0.025, 0.12, 0.26))
	_block("paper", Vector3(-5.49, 1.387, -1.37), Vector3(0.16, 0.016, 0.105))
	_block("wood",Vector3(-6.174,2.36,-.621),Vector3(.134,.559,1.727))
	_block("green_dark",Vector3(-6.103,2.36,-.621),Vector3(.022,.498,1.654))
	var desk := _sign("КАССА",Vector3(-6.078,2.36,-.621),.011,Color("#ffeed2"),31)
	desk.rotation.y = PI*.5
	desk.double_sided = false
	_service_window()
	_coat_rack(Vector3(-1.37, 0, 5.28))
	_menu_board()
	_pendant(Vector3(3.15, 3.20, -1.78))
	_pendant(Vector3(4.30, 3.20, 3.19))
	_pendant(Vector3(-3.49, 3.27, 3.55))
	_pendant(Vector3(-4.64, 3.26, -2.96))
	_pendant(Vector3(4.1, 3.20, -6.12), false)
	_frame(Vector3(4.44, 2.33, -7.792), 1.82, 0.88)
	_frame(Vector3(2.14, 2.23, -7.794), 0.80, 0.59)
	_side_wall_detail()


func _side_wall_detail() -> void:
	add_child(preload("res://art/canon_print/prints.gd").new())
	for z in [-4.1, -1.7, 0.7]:
		_block("wood", Vector3(6.165, 2.28, z), Vector3(0.15, 1.49, 0.78))
	for z in [2.45, -5.72]:
		var base := Vector3(6.04, 0.25, z)
		_block("wood", base, Vector3(0.30, 0.50, 0.57))
		_block("paper", base + Vector3(0, 0.20, 0), Vector3(0.29, 0.055, 0.54))
		for index in 6:
			var spread := _seed.randf_range(-0.26, 0.26)
			_mesh_stamp("crown", "leaf_c" if index % 2 else "leaf_a", base + Vector3(-0.18, 0.51 + index * 0.038, spread), Vector3(0.25, 0.58, 0.31), Basis(Vector3.RIGHT, spread))


func _service_window() -> void:
	var center := Vector3(-3.88, 2.07, -7.76)
	_block("wood", center, Vector3(3.28, 1.62, 0.36))
	_block("glass", center + Vector3(0, 0, 0.201), Vector3(3.02, 1.39, 0.13))
	_block("window_b", center + Vector3(0, 0.335, 0.292), Vector3(2.78, 0.62, 0.045))
	_block("steel_light", center + Vector3(0, -0.70, 0.34), Vector3(3.31, 0.09, 0.48))
	_block("steel_light", center + Vector3(0, -0.15, 0.313), Vector3(2.78, 0.046, 0.053))
	_block("steel_light", center + Vector3(0, 0.08, 0.311), Vector3(0.045, 1.21, 0.053))
	_sign("КУХНЯ", center + Vector3(0.03, 1.00, 0.211), 0.012, Color("#583c2f"), 31)
	for i in 5:
		_mesh_stamp("cylinder", "pottery", center + Vector3(0.82, -0.624 + i * 0.016, 0.42), Vector3(0.33, 0.015, 0.33))
	_block("wood", Vector3(-0.51, 1.61, -7.12), Vector3(1.33, 0.085, 0.57))
	for i in 7:
		_bottle(Vector3(-1.07 + 0.18 * i, 1.65, -7.05), _seed.randf_range(0.75, 1.15))


func _menu_board() -> void:
	_block("wood", Vector3(-1.35, 2.35, -7.777), Vector3(1.52, 0.91, 0.11))
	_block("tin", Vector3(-1.35, 2.35, -7.708), Vector3(1.41, 0.81, 0.05))
	_sign("КОМПЛЕКСНЫЙ ОБЕД\nСалат  /  первое  /  горячее\nЧАЙ  •  КОМПОТ", Vector3(-1.35, 2.36, -7.68), 0.008, Color("#f2e3cd"), 17)


func _table(point: Vector3, top: Vector2, indoors: bool) -> void:
	var surface := "linen" if indoors else "wood_light"
	_block(surface, point + Vector3(0, TABLE_HEIGHT - 0.038, 0), Vector3(top.x, 0.081, top.y), true)
	if indoors:
		for column in floori(top.x * 7.0):
			_block("cream", point + Vector3(-top.x / 2.0 + (column + 0.5) / 7.0, TABLE_HEIGHT + 0.004, 0), Vector3(0.026, 0.005, top.y))
		for row in floori(top.y * 7.0):
			_block("cream", point + Vector3(0, TABLE_HEIGHT + 0.008, -top.y / 2.0 + (row + 0.5) / 7.0), Vector3(top.x, 0.005, 0.017))
		_block("linen", point + Vector3(0, TABLE_HEIGHT - 0.113, -top.y / 2.0), Vector3(top.x, 0.15, 0.021))
		_block("linen", point + Vector3(0, TABLE_HEIGHT - 0.113, top.y / 2.0), Vector3(top.x, 0.15, 0.021))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_block("wood", point + Vector3(x * (top.x / 2.0 - 0.11), 0.37, z * (top.y / 2.0 - 0.095)), Vector3(0.074, 0.73, 0.078))
	if indoors:
		_block("paper", point + Vector3(0.20, TABLE_HEIGHT + 0.007, 0.05), Vector3(0.19, 0.014, 0.29))
		_mesh_stamp("cylinder", "gold", point + Vector3(0.02, TABLE_HEIGHT + 0.06, 0.25), Vector3(0.13, 0.12, 0.13))


func _chair(point: Vector3, yaw: float, solid := true) -> void:
	var spin := Basis(Vector3.UP, yaw)
	for part in [
		[Vector3(0, 0.455, 0), Vector3(0.51, 0.085, 0.49), "seat"],
		[Vector3(0, 0.86, -0.205), Vector3(0.48, 0.13, 0.073), "wood"],
		[Vector3(0, 0.683, -0.205), Vector3(0.44, 0.077, 0.053), "wood_light"],
	]:
		_mesh_stamp("box", part[2], point + spin * part[0], part[1], spin)
	for x in [-0.192, 0.192]:
		_mesh_stamp("box", "wood", point + spin * Vector3(x, 0.454, -0.192), Vector3(0.062, 0.908, 0.065), spin)
		_mesh_stamp("box", "wood", point + spin * Vector3(x, 0.225, 0.192), Vector3(0.062, 0.45, 0.065), spin)
	if solid:
		_collider(point + Vector3(0, 0.4, 0), Vector3(0.49, 0.80, 0.46), spin)


func _pendant(point: Vector3, with_light := true) -> void:
	_beam(point + Vector3(0, 0.72, 0), point + Vector3(0, 0.17, 0), 0.034, "wood")
	_mesh_stamp("shade", "gold", point + Vector3(0, 0.04, 0), Vector3(0.88, 0.27, 0.88))
	_mesh_stamp("cylinder", "window_b", point + Vector3(0, -0.085, 0), Vector3(0.65, 0.045, 0.65))
	if with_light:
		var lamp := OmniLight3D.new()
		lamp.position = point + Vector3.DOWN * 0.25
		lamp.light_color = Color("#ffc27f")
		lamp.omni_range = 4.9
		lamp.omni_attenuation = 1.45
		lamp.shadow_enabled = false
		add_child(lamp)
		_pendant_lamps.append(lamp)


func _coat_rack(point: Vector3) -> void:
	_mesh_stamp("cylinder", "wood", point + Vector3(0, 0.99, 0), Vector3(0.11, 1.98, 0.11))
	_mesh_stamp("cylinder", "wood", point + Vector3(0, 0.05, 0), Vector3(0.41, 0.10, 0.41))
	for arm in 3:
		var direction := Vector3.FORWARD.rotated(Vector3.UP, TAU * arm / 3.0)
		_beam(point + Vector3(0, 1.7, 0), point + Vector3(0, 1.96, 0) + direction * 0.24, 0.048, "wood_light")


func _frame(point: Vector3, width: float, height: float) -> void:
	_block("wood", point, Vector3(width, height, 0.10))
	_block("ridge", point + Vector3(0, 0, 0.060), Vector3(width - 0.11, height - 0.11, 0.02))
	_block("leaf_c", point + Vector3(0, -0.16 * height, 0.075), Vector3(width - 0.11, height * 0.44, 0.012))
	_mesh_stamp("cone", "mountain", point + Vector3(width * 0.16, 0.028, 0.077), Vector3(width * 0.51, height * 0.72, 0.024))


func _place_table_props() -> void:
	_food_props = Node3D.new()
	_food_props.name = "ServedDinner"
	add_child(_food_props)
	for x in [2.92, 3.38]:
		var point := Vector3(x, TABLE_HEIGHT + 0.022, -1.733)
		_prop(_food_props, "cylinder", "pottery", point, Vector3(0.32, 0.033, 0.32))
		_prop(_food_props, "cylinder", "ochre", point + Vector3(0, 0.041, 0), Vector3(0.24, 0.045, 0.23))
		_prop(_food_props, "box", "leaf_c", point + Vector3(0.048, 0.069, 0.04), Vector3(0.085, 0.024, 0.061))
	_prop(_food_props, "cylinder", "pottery", Vector3(3.28, TABLE_HEIGHT + 0.09, -2.25), Vector3(0.12, 0.18, 0.12))
	_check_props = Node3D.new()
	_check_props.name = "DinnerBill"
	add_child(_check_props)
	var bill := BILL.instantiate() as Node3D
	bill.position = Vector3(2.87, TABLE_HEIGHT + 0.012, -1.22)
	bill.rotation.y = 0.5
	_check_props.add_child(bill)
	set_table_scene(false, false)


func _bottle(point: Vector3, scale_factor: float) -> void:
	_mesh_stamp("cylinder", "bottle", point + Vector3(0, 0.13 * scale_factor, 0), Vector3(0.12, 0.26, 0.12) * scale_factor)
	_mesh_stamp("cylinder", "bottle", point + Vector3(0, 0.282 * scale_factor, 0), Vector3(0.054, 0.09, 0.054) * scale_factor)


func _flowerbox(point: Vector3, width: float) -> void:
	_block("seat", point, Vector3(width, 0.35, 0.52))
	_block("wood", point + Vector3(0, 0.175, 0), Vector3(width + 0.08, 0.095, 0.57))
	_block("soil", point + Vector3(0, 0.239, 0), Vector3(width - 0.1, 0.049, 0.45))
	for index in ceili(width * 12.0):
		var x := _seed.randf_range(-width * 0.45, width * 0.45)
		var z := _seed.randf_range(-0.19, 0.19)
		var y := _seed.randf_range(0.23, 0.46)
		var bloom := "terracotta" if index % 3 == 0 else "leaf_a"
		_mesh_stamp("crown", "leaf_c", point + Vector3(x, y - 0.07, z), Vector3(0.22, 0.27, 0.23))
		_mesh_stamp("crown", bloom, point + Vector3(x, y + 0.06, z), Vector3(0.121, 0.081, 0.127))


func _mural() -> void:
	_block("green_light", Vector3(-6.567, 2.19, -1.72), Vector3(0.07, 0.90, 2.30))
	var decal := _sign("ЛЕТНЯЯ ВЕРАНДА", Vector3(-6.62, 2.19, -1.72), 0.010, Color("#414e41"), 32)
	decal.rotation_degrees.y = -90.0


func _downpipe(point: Vector3) -> void:
	_beam(point + Vector3(0, 0.42, 0.21), point + Vector3(0, 0.60, 0), 0.090, "steel")
	_beam(point + Vector3(0, 0.56, 0), point + Vector3(0, 4.08, 0), 0.086, "steel")
	for y in [0.93, 2.72, 3.80]:
		_block("steel_light", point + Vector3(0, y, 0.015), Vector3(0.13, 0.061, 0.13))


func _stop(point: Vector3) -> void:
	var shelter: Node3D = BUS_SHELTER.instantiate()
	preload("res://world/brod/enamel.gd").apply(shelter)
	shelter.position = point
	add_child(shelter)
	_collider(point + Vector3(0.63, 1.15, 0), Vector3(0.11, 2.30, 2.85))
	_collider(point + Vector3(0.12, 0.27, 0), Vector3(0.50, 0.54, 2.48))
	for z in [-1.4, 1.4]:
		_collider(point + Vector3(-0.64, 1.19, z), Vector3(0.07, 2.38, 0.07))
	var caption := "АВТОСТАНЦИЯ" if point.z < 60. else "САДОВАЯ"
	_sign(caption,point+Vector3(.02,2.145,1.505),.007,Color("#ffefd8"),25)

func _streetlamp(point: Vector3, direction := 1.0) -> void:
	_garden.lamp_post(point,direction)
	Solids.segment(_physics,point,point+Vector3.UP*3.91,.139)
	var lamp := OmniLight3D.new()
	lamp.position = point + Vector3(direction*1.42,3.61,.0)
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 28.
	lamp.distance_fade_length = 13.
	lamp.light_color = Color("#ffc38d")
	lamp.omni_range = 6.9
	lamp.omni_attenuation = 1.31
	add_child(lamp)
	_street_lamps.append(lamp)
	var pool := MeshInstance3D.new()
	var shape := PlaneMesh.new()
	shape.size = Vector2(8.5, 7.2)
	pool.mesh = shape
	pool.material_override = _pool_paint
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.position = point + Vector3(direction * 1.67, 0.013, 0.08)
	add_child(pool)
	_lamp_pools.append(pool)

func _street_sign(point: Vector3, title: String) -> void:
	_beam(point, point + Vector3(0, 2.59, 0), 0.065, "steel",false,true)
	_block("apron", point + Vector3(0, 2.42, 0.04), Vector3(1.41, 0.29, 0.07),true)
	_sign(title, point + Vector3(0, 2.425, 0.08), 0.0065, Color("#e6ddc1"), 19)


func _fence(point: Vector3, length: float, height: float, along_z: bool) -> void:
	var spin := Basis(Vector3.UP, PI / 2.0 if along_z else 0.0)
	var intervals := maxi(1, roundi(length / 1.26))
	for index in intervals + 1:
		var x := -length * 0.5 + index * length / float(intervals)
		_mesh_stamp("box", "steel", point + spin * Vector3(x, height * 0.48, 0), Vector3(0.053, height * 0.96, 0.061), spin)
	for y in [height * 0.37, height * 0.88]:
		_mesh_stamp("box", "steel", point + Vector3(0, y, 0), Vector3(length + 0.049, 0.059, 0.054), spin)


func _bench(point: Vector3, yaw: float, collide: bool) -> void:
	var spin := Basis(Vector3.UP, yaw)
	for z in [-0.19, -0.067, 0.067, 0.19]:
		_mesh_stamp("box", "bench", point + spin * Vector3(0, 0.49, z), Vector3(1.82, 0.068, 0.096), spin)
	for y in [0.76, 0.92]:
		_mesh_stamp("box", "bench", point + spin * Vector3(0, y, -0.228), Vector3(1.82, 0.10, 0.060), spin)
	for x in [-0.7, 0.7]:
		for z in [-0.19, 0.19]:
			_mesh_stamp("box", "steel", point + spin * Vector3(x, 0.24, z), Vector3(0.064, 0.48, 0.066), spin)
		_mesh_stamp("box", "steel", point + spin * Vector3(x, 0.60, -0.23), Vector3(0.052, 0.66, 0.049), spin)
	if collide:
		_collider(point + Vector3(0, 0.48, 0), Vector3(1.81, 0.95, 0.56), spin)


func _street_birch(at: Vector3) -> void:
	var tree := STREET_BIRCH.instantiate() as Node3D
	tree.position = at
	tree.rotation.y = fposmod(at.z * 1.71, TAU)
	tree.scale = Vector3.ONE * (.62 + .08 * sin(at.z))
	add_child(tree)


func _tree(point: Vector3, size: float) -> void:
	var tree := (RIVER_PINE if point.x<.0 else STREET_BIRCH).instantiate() as Node3D
	tree.position = point - Vector3.UP*.072
	tree.rotation.y = _seed.randf_range(-PI,PI)
	tree.scale = Vector3.ONE * (.64*size)
	add_child(tree)


func _tuft(point: Vector3, size: float) -> void:
	var heading:=point.x*.273+point.z*3.081
	var upright:=Basis(Vector3.UP,heading)
	_mesh_stamp("sprig","leaf_b",point,Vector3.ONE*size,upright)


func _sprig() -> ArrayMesh:
	# Each leaf narrows and bows out from a rooted clump. Two-sided
	# triangles stay legible against the sand even at a grazing angle.
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	for i in 9:
		var phase:=i*2.398
		var reach:=Vector3(cos(phase),0.,sin(phase))
		var side:=reach.cross(Vector3.UP)*(.019+.005*sin(phase*3.))
		var width:=.092+.063*sin(i*1.92)
		var root:=reach*width*.24-Vector3.UP*.055
		var height:=.147+.105*cos(i*1.85)+width*.36
		var bend:=root+reach*(width*.33)+Vector3.UP*(height*.61+.055)
		var tip:=root+reach*width+Vector3.UP*(height+.055)
		var a:=root+side*.7
		var b:=root-side*.7
		var c:=bend+side
		var d:=bend-side
		for p:Vector3 in [a,b,c,c,b,d,c,d,tip,a,c,b,c,d,b,c,tip,d]:
			s.add_vertex(p)
	s.generate_normals()
	s.index()
	return s.commit()


func _distant_landscape() -> void:
	# Glacial boulders sit on the verge outside the market and on the riverbank.
	_boulder(Vector3(-19.9,-.115,72.4),.57,0)
	_boulder(Vector3(-17.7,-.115,73.6),-.55,1)
	for x: float in [-6.5,43.0]:
		var setback := 3.7
		_boulder(Vector3(x,RIVER.near_height(x,setback)-.13,RIVER.near_bank(x)+setback),x*.2,2)
	# Trees frame the water rather than hiding the bank from the street.
	for position in [Vector3(20.61, 0, -7.179), Vector3(39.2, 0, -10.4), Vector3(47.8, 0, -6.5), Vector3(-12.6, 0, -9.3)]:
		var x: float = position.x
		position.y = RIVER.sample(x,position.z)
		_tree(position, _seed.randf_range(0.9, 1.33))
	_river_grove()
	for index in 28:
		var x := -8.0 + index * 2.35
		var depth := _seed.randf_range(1.1, 4.4)
		var z := RIVER.near_bank(x) + depth
		_tuft(Vector3(x, RIVER.sample(x,z), z), _seed.randf_range(1.0, 1.75))
	_dock(25.0)


func _river_grove() -> void:
	var birches := []
	var pines := []
	var plants: Array[Dictionary] = []
	for index in 99:
		var x := _seed.randf_range(-224.0, 224.0)
		var depth := _seed.randf_range(13.0, 93.0)
		# Keep the river trail and the railway free of trunk collisions.
		if absf(x+45.)<3.51 or absf(x-42.6)<6.51:
			x += 7.618 if x>0. else -4.77
		var z := RIVER.far_bank(x) - depth
		var former_scale := _seed.randf_range(0.71, 1.65)
		if RIVER.north_town(Vector2(x,z)) or RIVER.near_track(Vector2(x,z)):
			continue
		var y := RIVER.sample(x,z)-.96
		Solids.segment(_physics, Vector3(x, y, z), Vector3(x - 0.31, y + 3.19 * former_scale, z), 0.15 * former_scale)
		var pine := index % 5 in [1, 4]
		var planted := Vector3(x, y + 0.76, z)
		var scale_factor := clampf(former_scale * (0.61 if pine else 0.67), 0.49, 0.94)
		var pose := Transform3D(Basis(Vector3.UP, index * 1.61).scaled(Vector3.ONE * scale_factor), planted)
		var trail_distance := Vector2(x, z).distance_squared_to(Vector2(-45.0, -90.0))
		plants.append({"near": trail_distance, "pine": pine, "pose": pose})
	plants.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.near < b.near)
	for index in plants.size():
		var tree: Dictionary = plants[index]
		var pine: bool = tree.pine
		var pose: Transform3D = tree.pose
		if index < 13 and float(tree.near) < 90.0 * 90.0:
			var art: Node3D = (RIVER_PINE if pine else STREET_BIRCH).instantiate()
			art.get_node("TrunkBody").free()
			art.transform = pose
			var canopy: MeshInstance3D = art.get_node("DistantCanopy")
			_track_river_lod(canopy.mesh.material, pine)
			add_child(art)
		else:
			pose.origin.y += (8.4 if pine else 7.8) * pose.basis.y.length()
			var group: Array = pines if pine else birches
			group.append(pose)
	_ridge_groups(birches,pines)
	_river_tree_billboards(birches, false)
	_river_tree_billboards(pines, true)


func _ridge_groups(birches: Array,pines: Array) -> void:
	# Use the surveyed ridge, rather than a second, opaque mountain shell.
	# Mipmapped tree silhouettes share the two existing draws along the river.
	var grove := RandomNumberGenerator.new()
	grove.seed = 41871
	for i in 54:
		var middle := grove.randf_range(-217.,218.)
		var band := grove.randf_range(69.,241.)
		for j in 11:
			var x := middle+grove.randfn(.0,11.48)
			var depth := band+grove.randfn(.0,8.24)
			if absf(x-42.6)<8.7 or absf(x+45.)<3.5 or depth<56.:
				continue
			var z := RIVER.far_bank(x)-depth
			var ground := RIVER.sample(x,z)
			var pine := i%4!=0 or j%3==1
			var size := grove.randf_range(.477,.998) if j<5 else grove.randf_range(.257,.548)
			var base := Vector3(x,ground-.253,z)
			var height := 8.4 if pine else 7.8
			var at := base+Vector3.UP*height*size
			var pose := Transform3D(Basis(Vector3.UP,grove.randf_range(.0,TAU)).scaled(Vector3.ONE*size),at)
			if RIVER.north_town(Vector2(x,z)) or RIVER.near_track(Vector2(x,z)):
				continue
			if j<5 and size>.65:
				Solids.segment(_physics,base,base+Vector3.UP*3.12,.23*size)
			if pine:
				pines.append(pose)
			else:
				birches.append(pose)


func _river_tree_billboards(poses: Array, pine: bool) -> void:
	if poses.is_empty():
		return
	var paint := ShaderMaterial.new()
	paint.shader = RIVER_LOD
	paint.set_shader_parameter("atlas", RIVER_PINE_ATLAS if pine else RIVER_BIRCH_ATLAS)
	_track_river_lod(paint, pine)
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * (16.8 if pine else 15.6)
	var batch := preload("res://world/brod/bank_trees.gd").new()
	batch.name = "RiverPines" if pine else "RiverBirches"
	batch.configure(RIVER_PINE if pine else STREET_BIRCH,mesh,paint,poses)
	add_child(batch)


func _track_river_lod(paint: ShaderMaterial, pine: bool) -> void:
	for material: Dictionary in _rear_lod:
		if material.material == paint:
			return
	_rear_lod.append({"material": paint, "pine": pine})


func _boulder(at: Vector3,yaw: float,variant: int) -> void:
	_mesh_stamp("boulder","ridge",at,Solids.ROCK_SIZES[variant],Basis(Vector3.UP,yaw),true)
	Solids.rock(_physics,at,yaw,variant)

func _dock(x: float) -> void:
	var bank := RIVER.near_bank(x)
	_block("wood", Vector3(x, -0.21, bank - 1.32), Vector3(1.87, 0.13, 4.39), true)
	for slat in 13:
		_block("wood_light" if slat % 4 else "wood", Vector3(x, -0.134, bank + 0.64 - slat * 0.322), Vector3(1.91, 0.055, 0.30))
	for x_side in [-0.94, 0.94]:
		for z in [-3.52, -1.35, 0.71]:
			_beam(Vector3(x + x_side, -1.03, bank + z), Vector3(x + x_side, 0.16, bank + z), 0.116, "wood")
	for x_side in [-0.82, 0.82]:
		_beam(Vector3(x + x_side, -0.12, bank - 3.48), Vector3(x + x_side, -0.12, bank + 0.76), 0.054, "wood")

func _beam(start: Vector3, finish: Vector3, width: float, coat: String, shadow := false, solid := false) -> void:
	var axis := finish - start
	var direction := axis.normalized()
	var basis := Basis(Quaternion(Vector3.UP,direction))
	_mesh_stamp("cylinder", coat, start.lerp(finish, 0.5), Vector3(width, axis.length(), width), basis, shadow)
	if solid:
		Solids.segment(_physics,start,finish,width)


func _sign(title: String, point: Vector3, scale_factor: float, tint: Color, font_size: int) -> Label3D:
	var label := Label3D.new()
	label.font = preload("res://ui/fonts/GolosText.ttf")
	# The lettering falls below a few screen pixels at this range.
	label.visibility_range_end = maxf(30.,scale_factor*font_size*154.)
	label.position = point
	label.font_size = font_size
	label.pixel_size = scale_factor
	label.outline_size = 0
	label.modulate = tint
	label.text = title
	add_child(label)
	return label


func _block(coat: String, point: Vector3, size: Vector3, collide := false, shadow := false) -> void:
	_mesh_stamp("box", coat, point, size, Basis.IDENTITY, shadow)
	if collide:
		_collider(point, size)


func _collider(point: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collision.shape = box
	collision.transform = Transform3D(basis, point)
	_physics.add_child(collision)


func _mesh_stamp(primitive: String, coat: String, point: Vector3, size: Vector3, basis := Basis.IDENTITY, shadow := false) -> void:
	var key := "%s|%s|%s" % [primitive, coat, str(shadow)]
	# Nearby street trees keep their complete crown and shadows. Separate clumps let
	# the renderer drop entire groves outside the camera instead of drawing a city-wide AABB.
	if primitive == "crown" or coat == "trunk":
		key += "|%d,%d" % [floori(point.x / 110.0), floori(point.z / 110.0)]
	if not _shapes.has(key):
		_shapes[key] = { "mesh": primitive, "coat": coat, "shadow": shadow, "poses": [] }
	var poses: Array = _shapes[key]["poses"]
	poses.append(Transform3D(Basis(basis.x * size.x, basis.y * size.y, basis.z * size.z), point))


func _flush_meshes() -> void:
	for pack in _shapes.values():
		var origin_mesh := _mesh(pack.mesh)
		var far_mesh: Mesh
		if pack.mesh == "crown":
			far_mesh = _mesh("distant_crown")
		elif pack.coat == "trunk":
			far_mesh = _plant_batches.simple_branch
		var material := Solids.rock_material() if pack.mesh == "boulder" else _material(pack.coat)
		_plant_batches.add(self, origin_mesh, far_mesh, pack.poses, [], material, pack.shadow)
	_shapes.clear()


func _prop(parent: Node3D, primitive: String, coat: String, point: Vector3, size: Vector3) -> void:
	var prop := MeshInstance3D.new()
	prop.mesh = _mesh(primitive)
	prop.material_override = _material(coat)
	prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	prop.position = point
	prop.scale = size
	parent.add_child(prop)


func _material(coat: String) -> Material:
	if _materials.has(coat):
		return _materials[coat]
	if coat == "grass":
		_materials[coat] = Finishes.meadow(true)
	elif WORN_MATERIALS.has(coat) or FINISH.has(coat):
		_materials[coat] = Finishes.surface(Color(PALETTE[coat]), FINISH.get(coat, Finishes.PLASTER), WORN_MATERIALS.get(coat, .64))
	else:
		var surface := StandardMaterial3D.new()
		surface.albedo_color = Color(PALETTE[coat])
		surface.roughness = 0.93
		_materials[coat] = surface
	return _materials[coat]


func _mesh(primitive: String) -> Mesh:
	if _mesh_bank.has(primitive):
		return _mesh_bank[primitive]
	var mesh: Mesh
	match primitive:
		"boulder":
			mesh = Solids.rock_mesh()
		"box":
			mesh = BoxMesh.new()
		"sprig":
			mesh = _sprig()
		"crown":
			mesh = _faceted_crown(5, 10)
		"distant_crown":
			mesh = _faceted_crown(3, 6)
		_:
			var drum := CylinderMesh.new()
			drum.height = 1.0
			drum.radial_segments = 8
			drum.rings = 0
			drum.top_radius = 0.5
			drum.bottom_radius = 0.5
			if primitive == "cone" or primitive == "hill":
				drum.top_radius = 0.0
				drum.radial_segments = 7
			elif primitive == "shade":
				drum.top_radius = 0.19
				drum.radial_segments = 10
			mesh = drum
	_mesh_bank[primitive] = mesh
	return mesh


func _faceted_crown(rings: int, segments: int) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for ring in rings:
		for segment in segments:
			var a := _crown_point(ring, segment, rings, segments)
			var b := _crown_point(ring, segment + 1, rings, segments)
			var c := _crown_point(ring + 1, segment, rings, segments)
			var d := _crown_point(ring + 1, segment + 1, rings, segments)
			if ring > 0:
				for vertex in [a, c, b]:
					surface.add_vertex(vertex)
			if ring < rings - 1:
				for vertex in [b, c, d]:
					surface.add_vertex(vertex)
	surface.generate_normals()
	surface.index()
	return surface.commit()


func _crown_point(ring: int, segment: int, rings: int, segments: int) -> Vector3:
	var t := PI * ring / float(rings)
	var a := TAU * (segment % segments) / float(segments) + (ring % 2) * 0.19
	var radius := sin(t) * (0.48 + 0.050 * sin(3.0 * a + t * 1.53) + 0.034 * cos(7.0 * a - t))
	var y := cos(t) * 0.56 + radius * 0.089 * sin(a * 3.0 + t)
	return Vector3(cos(a) * radius + 0.059 * sin(t), y, sin(a) * radius)
