extends Node3D

const POSTER := preload("res://world/textures/radio-brod.webp")
const RAINDROP_COUNT := 108

var precipitation: MultiMeshInstance3D


func _ready() -> void:
	_poster(Vector3(1.55, 1.83, 6.17), Vector2(0.47, 0.625))
	_make_rain()


func weather(at: Vector3, raining: bool) -> void:
	precipitation.visible = raining
	if raining:
		precipitation.position = Vector3(roundf(at.x), at.y, roundf(at.z))


func _poster(at: Vector3, size: Vector2) -> void:
	var image := QuadMesh.new()
	image.size = size
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = POSTER
	paper.roughness = 0.97
	var instance := MeshInstance3D.new()
	instance.position = at
	instance.mesh = image
	instance.material_override = paper
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


func _make_rain() -> void:
	var strand := BoxMesh.new()
	strand.size = Vector3(0.012, 0.31, 0.014)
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
void vertex() {
	float height = MODEL_MATRIX[3].y;
	VERTEX.y += mod(height - TIME * 13.0, 9.0) - mod(height, 9.0);
	VERTEX.x += VERTEX.y * 0.19;
}
void fragment() {
	ALBEDO = vec3(0.61, 0.67, 0.70);
	ALPHA = 0.55;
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
