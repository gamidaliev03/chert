extends Node3D

## The set is expressed in course-local metres. The same ribbons can live
## under a remote stage or a normal world transform. They add no physics
## bodies: the cart samples MarketRoad directly, including on a banked turn.
const Road := preload("res://sim/market_road.gd")
const Finishes := preload("res://world/brod/finishes.gd")
const Causeway := preload("res://world/hill/causeway.gd")
const Spectators := preload("res://characters/cart_crowd.gd")
const Skyline := preload("res://world/hill/skyline.gd")
const Port := preload("res://world/hill/port.gd")
const Stock := preload("res://world/hill/stock.gd")
const HOURS := [11.4,15.0,18.4]

var road:Road
var _skyline:Skyline
var _port:Port
var _stock:Stock
var _supporters:Spectators
var _hour := -1.
var _paving := ShaderMaterial.new()
var _bay := ShaderMaterial.new()
var _sky := ShaderMaterial.new()
var _frontage := Finishes.frontage()
var _environment:Environment
var _town:Node3D


func _init() -> void:
	_paving.shader = preload("res://world/hill/paving.gdshader")
	_paving.set_shader_parameter("surfaces",Finishes.SURFACES)
	_paving.set_shader_parameter("fronts",Finishes.FRONTS)
	_bay.shader = preload("res://world/hill/sea.gdshader")
	_sky.shader = preload("res://world/hill/bay.gdshader")
	_sky.set_shader_parameter("ranges_and_bay",preload("res://art/canon_sky/ranges_and_bay.jpg"))
	_sky.set_shader_parameter("evening_valley",preload("res://art/canon_sky/evening_valley.jpg"))
	_sky.set_shader_parameter("silver_clouds",Finishes.VIEW)


func _ready() -> void:
	if road and not is_instance_valid(_supporters):
		_open_grandstand()


func _open_grandstand() -> void:
	_supporters = Spectators.new()
	_supporters.name = "Trackside"
	_town.add_child(_supporters)
	_supporters.build(road,_stock.room_for_person)


func build(course:Road) -> void:
	if is_instance_valid(_town):
		_town.free()
	_town = Node3D.new()
	_town.name = "Descent"
	add_child(_town)
	road = course
	_paving.set_shader_parameter("district",road.id)
	_paving.set_shader_parameter("half_road",road.span)
	_paving.set_shader_parameter("distance_to_port",road.length)
	var sea := MeshInstance3D.new()
	sea.name = "BlueWater"
	var surface := PlaneMesh.new()
	surface.size = Vector2(2420.,2420.)
	sea.mesh = surface
	sea.material_override = _bay
	sea.position = Vector3(.0,Causeway.SEA_LEVEL,-road.length*.61)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_town.add_child(sea)
	Causeway.new().build(_town,road,_paving)
	_stock = Stock.new(_town,road,_frontage)
	preload("res://world/hill/festival.gd").new().build(_stock)
	var fronts := preload("res://world/hill/fronts.gd").new()
	fronts.build(_stock)
	preload("res://world/hill/orchard.gd").new().build(_stock,fronts)
	preload("res://world/hill/bazaar.gd").new().build(_stock,fronts)
	_port = Port.new()
	_port.build(_stock)
	_skyline = Skyline.new()
	_skyline.build(_stock)
	_stock.finish()
	if is_inside_tree():
		_open_grandstand()
	set_hour(_hour if _hour>=.0 else HOURS[road.id])
	advance(.0,.0)


# Rotation in degrees for the external DirectionalLight3D.
func sun_angles(hour:float) -> Vector3:
	var sun_to_port := smoothstep(13.8,18.46,hour)
	var high := 48.8-14.8*smoothstep(9.8,15.6,hour)
	var altitude := lerpf(high,7.1,sun_to_port)
	var yaw := lerpf(298.,192.,smoothstep(11.,18.38,hour))
	return Vector3(-altitude,yaw,.0)


func configure_environment(env:Environment,hour:float) -> void:
	_environment = env
	var sky := Sky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.sky_material = _sky
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 1.
	env.fog_enabled = true
	env.fog_sky_affect = .048
	env.fog_sun_scatter = .04
	set_hour(hour)


func set_hour(hour:float) -> void:
	_hour = hour
	var dusk := smoothstep(14.7,18.51,hour)
	var direct := Basis.from_euler(sun_angles(hour)*(.0174532925199433)).z
	_sky.set_shader_parameter("sun_dir",direct)
	_sky.set_shader_parameter("sunset",dusk)
	_bay.set_shader_parameter("sun_dir",direct)
	_bay.set_shader_parameter("sunset",dusk)
	_paving.set_shader_parameter("sunset",dusk)
	_frontage.set_shader_parameter("night",.042+.644*dusk)
	if _environment:
		_environment.ambient_light_color = Color("#d0e0f1").lerp(Color("#f2c2ac"),dusk)
		_environment.ambient_light_energy = lerpf(.485,.618,dusk)
		_environment.fog_light_color = Color("#85bbde").lerp(Color("#ecaa80"),dusk)
		_environment.fog_density = lerpf(.00236,.00284,dusk)


func advance(s:float,dt:float) -> void:
	if _stock:
		_stock.advance(s)
	if _port:
		_port.advance(dt)
	if _skyline:
		_skyline.advance(dt)
	if is_instance_valid(_supporters):
		_supporters.advance(s,dt)

