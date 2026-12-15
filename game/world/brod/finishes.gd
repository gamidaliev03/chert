extends RefCounted

## Shared 3D finishes. Atlas quadrants are sampled in world metres, never stretched
## to fit a whole block. Keep the original signs and window variations in paint.
const SURFACES := preload("res://art/city_detail/surfaces.png")
const FRONTS := preload("res://art/city_detail/fronts.png")
const VIEW := preload("res://art/city_detail/view.png")
const FRONTAGE := preload("res://world/brod/frontage.gdshader")
const WEAR := preload("res://world/worn_surface.gdshader")
const ASPHALT := 0
const PAVING := 1
const PLASTER := 2
const BRICK := 3
const TIMBER := 4
const METAL := 5
const CLOTH := 6
const GRASS := 7
const PATCH := 8
const CARPET := 9
const PLANKS := 10
const STRIPE := 11
const ROAD_NETWORK := 12
const GRAVEL := 13

static func frontage() -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = FRONTAGE
	paint.set_shader_parameter("paint", preload("res://world/brod/facades.webp"))
	paint.set_shader_parameter("surfaces", SURFACES)
	paint.set_shader_parameter("fronts", FRONTS)
	return paint

static func surface(tint: Color, kind: int, wear := .62) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = WEAR
	paint.set_shader_parameter("paint", tint)
	paint.set_shader_parameter("surface_id", kind)
	paint.set_shader_parameter("weathering", wear)
	paint.set_shader_parameter("surfaces", SURFACES)
	paint.set_shader_parameter("fronts", FRONTS)
	return paint

static func meadow(painted := false) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://world/brod/meadow.gdshader")
	paint.set_shader_parameter("surfaces", SURFACES)
	paint.set_shader_parameter("painted_base", painted)
	return paint

static func daylight(hour: float) -> float:
	return smoothstep(-.34,.27,sin((hour-6.22)*TAU/24.))


static func dusk(hour: float) -> float:
	return 1. - smoothstep(.0,1.86,minf(absf(hour-18.64),absf(hour-6.06)))


static func sun_angles(hour: float) -> Vector3:
	var elevation := 6. + 52.*maxf(.0,sin((hour-6.22)*TAU/24.))
	elevation += 24.*(1.-smoothstep(.0,.16,daylight(hour)))
	# The moon takes the same arc across midnight. Match both value
	# and tangent at 20:00 and 04:00, without a 48-degree jump at 00:00.
	var azimuth:=72.-(hour-8.)*13.
	azimuth-=48.*smoothstep(20.,28.,hour+24. if hour<4. else hour)
	if hour<4.:
		azimuth+=48.
	return Vector3(deg_to_rad(-elevation),deg_to_rad(azimuth),.0)


static func sun_position(hour: float) -> Vector3:
	return Basis.from_euler(sun_angles(hour)).z


static func water_light(paint: ShaderMaterial,hour: float) -> void:
	paint.set_shader_parameter("darkness",1.-daylight(hour))
	paint.set_shader_parameter("dusk",dusk(hour))
	paint.set_shader_parameter("sun_dir",sun_position(hour))

