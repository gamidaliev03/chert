extends "res://characters/actor.gd"

# Original node hands still carry props. Static clothing details move with their
# original parent joint through a single shared two-surface GPU skin.
static var _library := {}
var _skeleton: Skeleton3D
var _drivers: Array[Node3D] = []
var _pose_elapsed := 0.0


func batch_street_rig() -> void:
	var pieces := _model.find_children("Mesh_*", "MeshInstance3D", true, false)
	var body_parts: Array[MeshInstance3D] = []
	var coat_material: Material
	for node in pieces:
		if _prop.is_ancestor_of(node):
			continue
		var piece := node as MeshInstance3D
		body_parts.append(piece)
		_drivers.append(piece.get_parent_node_3d())
		if str(piece.name).begins_with("Mesh_Chest"):
			coat_material = piece.get_active_material(0)
	if body_parts.is_empty():
		return
	if not _library.has(_id):
		_library[_id] = _pack(body_parts)
	var shared: Dictionary = _library[_id]
	_skeleton = Skeleton3D.new()
	_skeleton.name = "StreetSkeleton"
	_model.add_child(_skeleton)
	for i in _drivers.size():
		_skeleton.add_bone("Part%d" % i)
	var combined := MeshInstance3D.new()
	combined.mesh = shared.mesh
	combined.skin = shared.skin
	_skeleton.add_child(combined)
	combined.skeleton = NodePath("..")
	combined.set_surface_override_material(0, body_parts[0].mesh.surface_get_material(0))
	combined.set_surface_override_material(1, coat_material)
	combined.custom_aabb = AABB(Vector3(-.7, -.25, -.72), Vector3(1.4, 2.45, 1.45))
	for piece in body_parts:
		piece.hide()
	_sync_pose()


func _pack(pieces: Array[MeshInstance3D]) -> Dictionary:
	var baked := ArrayMesh.new()
	var skin := Skin.new()
	var body_space := _model.global_transform.affine_inverse()
	var streams: Array[SurfaceTool] = [SurfaceTool.new(), SurfaceTool.new()]
	for stream in streams:
		stream.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pieces.size():
		var node := pieces[i]
		var driver: Node3D = node.get_parent_node_3d()
		var xf := body_space * node.global_transform
		var inverse_rest := (body_space * driver.global_transform).affine_inverse()
		skin.add_bind(i, inverse_rest)
		var garment := (
			str(node.name).begins_with("Mesh_Chest") or str(node.name).begins_with("Mesh_Shoulder")
		)
		var stream := streams[1 if garment else 0]
		for surface in node.mesh.get_surface_count():
			var data := node.mesh.surface_get_arrays(surface)
			var position: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
			var uvs: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
			var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
			var normal_xf := xf.basis.inverse().transposed()
			stream.set_bones(PackedInt32Array([i, 0, 0, 0]))
			stream.set_weights(PackedFloat32Array([1, 0, 0, 0]))
			for index in indices:
				stream.set_normal((normal_xf * normals[index]).normalized())
				stream.set_uv(uvs[index])
				stream.add_vertex(xf * position[index])
	for stream in streams:
		stream.index()
		stream.commit(baked)
	return {"mesh": baked, "skin": skin}


func walk_at(speed: float, distance_squared: float, delta: float) -> void:
	# Translation and turning remain frame-accurate. Beyond conversational range
	# a pedestrian's small arm and foot movements can update at animation cadence.
	_pose_elapsed += delta
	if distance_squared > 16.0 * 16.0 and _pose_elapsed < 1.0 / (12.0 if distance_squared > 34.0 * 34.0 else 20.0):
		return
	pose(speed, false, _pose_elapsed)
	_pose_elapsed = 0.0


func pose(speed: float, seated: bool, delta: float) -> void:
	super.pose(speed, seated, delta)
	if _skeleton != null:
		_sync_pose()


func _sync_pose() -> void:
	var inverse := _model.global_transform.affine_inverse()
	for i in _drivers.size():
		_skeleton.set_bone_pose(i, inverse * _drivers[i].global_transform)
