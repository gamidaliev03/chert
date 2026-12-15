extends RefCounted
## Bake the many small opaque paint surfaces of a yard or shelter into one
## indexed surface per object. Keep the imported UVs and a common PBR atlas.
static var _joined := {}


static func apply(scene: Node3D) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for model: MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
		var source := model.mesh as ArrayMesh
		if source == null or source.get_surface_count()<3:
			continue
		if not _joined.has(source):
			_joined[source] = _join(source)
		model.mesh = _joined[source]


static func _join(mesh: ArrayMesh) -> ArrayMesh:
	var atlas: Texture2D
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var coords := PackedVector2Array()
	var response := PackedVector2Array()
	var tints := PackedColorArray()
	var faces := PackedInt32Array()
	for i in mesh.get_surface_count():
		var coat := mesh.surface_get_material(i) as StandardMaterial3D
		if coat == null or coat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			return mesh
		if coat.albedo_texture:
			if atlas != null and atlas != coat.albedo_texture:
				return mesh
			atlas = coat.albedo_texture
		var source := mesh.surface_get_arrays(i)
		if source[Mesh.ARRAY_NORMAL] == null:
			return mesh
		var base := points.size()
		var vertices: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
		points.append_array(vertices)
		normals.append_array(source[Mesh.ARRAY_NORMAL])
		if source[Mesh.ARRAY_TEX_UV] != null:
			coords.append_array(source[Mesh.ARRAY_TEX_UV])
		else:
			coords.resize(points.size())
		var tint := Color(coat.albedo_color,float(coat.albedo_texture!=null))
		var texels := PackedColorArray()
		texels.resize(vertices.size())
		texels.fill(tint)
		tints.append_array(texels)
		var data := PackedVector2Array()
		data.resize(vertices.size())
		data.fill(Vector2(coat.roughness,coat.metallic))
		response.append_array(data)
		if source[Mesh.ARRAY_INDEX] == null:
			for index in vertices.size():
				faces.append(index+base)
		else:
			for index: int in source[Mesh.ARRAY_INDEX]:
				faces.append(index+base)
	var streams := []
	streams.resize(Mesh.ARRAY_MAX)
	streams[Mesh.ARRAY_VERTEX] = points
	streams[Mesh.ARRAY_NORMAL] = normals
	streams[Mesh.ARRAY_TEX_UV] = coords
	streams[Mesh.ARRAY_TEX_UV2] = response
	streams[Mesh.ARRAY_COLOR] = tints
	streams[Mesh.ARRAY_INDEX] = faces
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://world/brod/enamel.gdshader")
	if atlas != null:
		paint.set_shader_parameter("swatch",atlas)
	var single := ArrayMesh.new()
	single.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,streams)
	single.surface_set_material(0,paint)
	return single
