extends MeshInstance3D

# The three posters on the restaurant wall share one print atlas and one draw call.
const PRINT := preload("res://art/canon_print/town_posters.jpg")

func _ready() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = PRINT
	paper.roughness = 1.0
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.set_material(paper)
	var centers := [-4.1, -1.7, 0.7]
	for i in centers.size():
		var z: float = centers[i]
		var low := 1.57
		var high := 2.99
		var x := 6.075
		var vertices := [Vector3(x, high, z - 0.355), Vector3(x, high, z + 0.355),
			Vector3(x, low, z + 0.355), Vector3(x, low, z - 0.355)]
		var left := (i + 0.008) / 3.0
		var right := (i + 0.992) / 3.0
		var uv := [Vector2(left, 0), Vector2(right, 0), Vector2(right, 1), Vector2(left, 1)]
		for corner in [0, 1, 2, 0, 2, 3]:
			surface.set_normal(Vector3.LEFT)
			surface.set_uv(uv[corner])
			surface.add_vertex(vertices[corner])
	mesh = surface.commit()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
