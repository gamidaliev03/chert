extends Node3D

const Solids := preload("res://world/prop_solids.gd")
const BIRCH := preload("res://art/canon_grove/birch.tscn")
const PINE := preload("res://art/canon_grove/pine.tscn")
const BANK := preload("res://world/riverback.gd")
const POSTER := preload("res://world/textures/radio-brod.webp")
const HORSE := preload("res://world/textures/brewery-horse.webp")
const RAINDROP_COUNT := 192

var precipitation: MultiMeshInstance3D
var neon: OmniLight3D
var nighttime := false
var _last_precipitation := -1.0
var _last_snow := false


func _ready() -> void:
	_poster(Vector3(1.55, 1.83, 6.17), Vector2(0.47, 0.625))
	_billboard(Vector3(17.05, 3.16, 111), -0.28)
	_billboard(Vector3(17.15, 3.33, 26.3), -0.74)
	_make_neon()
	_riverside_grove()
	_make_rain()


func weather(at: Vector3, amount: float, snow := false) -> void:
	if amount != _last_precipitation or snow != _last_snow:
		_last_precipitation = amount
		_last_snow = snow
		var count := roundi(RAINDROP_COUNT * amount)
		precipitation.multimesh.visible_instance_count = count
		precipitation.visible = count > 0
		precipitation.material_override.set_shader_parameter("intensity", amount)
		precipitation.material_override.set_shader_parameter("snow", float(snow))
	if precipitation.visible:
		precipitation.position = Vector3(roundf(at.x), at.y, roundf(at.z))


func set_hour(hour: float) -> void:
	nighttime = hour >= 18.85 or hour < 6.35
	neon.light_energy = 2.8 if nighttime else 0.0


func _billboard(at: Vector3, yaw: float) -> void:
	var board := StaticBody3D.new()
	board.position = at
	board.rotation.y = yaw
	add_child(board)
	_plate(board, Vector3(0, 0, -0.07), Vector3(5.45, 1.87, 0.15), Color("#354139"))
	for x in [-2.34, 2.34]:
		_plate(board, Vector3(x, -at.y * 0.49, -0.17), Vector3(0.14, at.y, 0.20), Color("#48565a"))
	_poster(Vector3(0, 0, 0.02), Vector2(5.26, 1.75), board, HORSE)


func _riverside_grove() -> void:
	var x_positions := [-20.5, -16.7, 22.6, 31.25, 35.4, 41.8]
	for index in x_positions.size():
		var x: float = x_positions[index]
		var setback := 4.6 + float(index % 3) * 3.2
		var at := Vector3(x, BANK.near_height(x, setback), BANK.near_bank(x) + setback)
		var kind := BIRCH if index % 2 == 0 else PINE
		var tree := kind.instantiate() as Node3D
		tree.position = at
		tree.rotation.y = float(index) * 1.63
		tree.scale *= 0.83 + float(index % 3) * 0.09
		add_child(tree)


func _make_neon() -> void:
	neon = OmniLight3D.new()
	neon.position = Vector3(-10.9, 2.83, 80.35)
	neon.light_color = Color("#ff367a")
	neon.omni_range = 5.2
	neon.omni_attenuation = 1.4
	add_child(neon)


func _plate(parent: StaticBody3D, at: Vector3, size: Vector3, color: Color) -> void:
	Solids.box(parent,at,size)
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	instance.material_override = material
	parent.add_child(instance)


func _poster(at: Vector3, size: Vector2, on: Node3D = null, poster: Texture2D = POSTER) -> void:
	var image := QuadMesh.new()
	image.size = size
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = poster
	paper.roughness = 0.97
	var instance := MeshInstance3D.new()
	instance.position = at
	instance.mesh = image
	instance.material_override = paper
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var parent := self if on == null else on
	parent.add_child(instance)


func _make_rain() -> void:
	var strand := BoxMesh.new()
	strand.size = Vector3(0.014, 0.31, 0.014)
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = strand
	multimesh.instance_count = RAINDROP_COUNT
	multimesh.custom_aabb = AABB(Vector3(-11, -1, -11), Vector3(22, 11, 22))
	var rng := RandomNumberGenerator.new()
	rng.seed = 208
	for index in RAINDROP_COUNT:
		var at := Vector3(rng.randf_range(-9, 9), rng.randf_range(0, 9), rng.randf_range(-9, 9))
		multimesh.set_instance_transform(index, Transform3D(Basis.IDENTITY, at))
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float snow = 0.0;
uniform float intensity = 0.0;
void vertex() {
	VERTEX *= mix(vec3(1.),vec3(3.,.13,3.),snow);
	float height = MODEL_MATRIX[3].y;
	VERTEX.y += mod(height - TIME * mix(13.0,2.1,snow), 9.0) - mod(height, 9.0);
	VERTEX.x += VERTEX.y * 0.19 + snow*.32*sin(TIME+MODEL_MATRIX[3].z);
}
void fragment() {
	ALBEDO = mix(vec3(0.55, 0.65, 0.73),vec3(.88,.91,.95),snow);
	float camera_fade = smoothstep(0.8, 2.8, length(VERTEX));
	ALPHA = mix(0.15, 0.62, intensity) * camera_fade;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	precipitation = MultiMeshInstance3D.new()
	precipitation.multimesh = multimesh
	precipitation.material_override = material
	precipitation.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	precipitation.hide()
	add_child(precipitation)
