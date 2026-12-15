extends "res://characters/actor.gd"

# Original node hands still carry props. Static clothing details move with their
# original parent joint through one shared GPU skin. Hospital staff and Artyom
# use a second surface for interchangeable coats and the team's windbreaker.
static var _library := {}
static var _outfits := {}
const Levels := preload("res://characters/street_levels.res")
const OUTFIT_LIMIT := 192
var _skeleton: Skeleton3D
var _drivers: Array[Node3D] = []
var _pose_elapsed := 0.0
var _pose_credit := -1.
var _pose_point := Vector3.INF
var _body: MeshInstance3D
var _far_shadow := false


func setup(id: String) -> void:
	_skeleton = null
	_body = null
	_far_shadow = false
	_drivers.clear()
	_pose_elapsed = .0
	_pose_credit = -1.
	_pose_point = Vector3.INF
	super.setup(id)
	if _id == "hero":
		_batch({}, true)


func batch_street_rig(look: Dictionary = {}, separate_coat := false) -> void:
	if _skeleton != null or _id == "hero":
		return
	_batch(look, separate_coat)


func _batch(look: Dictionary, separate_coat: bool) -> void:
	var pieces := _model.find_children("Mesh_*", "MeshInstance3D", true, false)
	var body_parts: Array[MeshInstance3D] = []
	var fabric_piece: MeshInstance3D
	var chest_piece: MeshInstance3D
	var coat_material: Material
	var nylon: Material
	for node in pieces:
		if _prop.is_ancestor_of(node):
			continue
		var piece := node as MeshInstance3D
		if _id == "hero" and str(piece.name) in ["Mesh_Hair_hero", "Mesh_Cap_hero"]:
			# The salon interchanges these pieces without changing the rig.
			continue
		body_parts.append(piece)
		_drivers.append(piece.get_parent_node_3d())
		if str(piece.name).begins_with("Mesh_Head"):
			fabric_piece = piece
		elif str(piece.name).begins_with("Mesh_Chest"):
			chest_piece = piece
	if body_parts.is_empty():
		return
	# Exporters can reorder material slots after sewing on a new collar.
	# The face uses the atlas exclusively. Its material must never take the
	# printed jacket even if the torso happens to export nylon first.
	if not fabric_piece:
		fabric_piece = body_parts[0]
	if _id == "hero":
		var atlas := fabric_piece.mesh.surface_get_material(0)
		for surface in chest_piece.mesh.get_surface_count():
			var source := chest_piece.mesh.surface_get_material(surface)
			if source != atlas:
				nylon = source
				coat_material = chest_piece.get_active_material(surface)
				break
	elif chest_piece:
		coat_material = chest_piece.get_active_material(0)
	var key := _id + ("/hospital" if separate_coat and _id != "hero" else "")
	if not _library.has(key):
		_library[key] = _pack(body_parts, separate_coat, nylon)
	var shared: Dictionary = _library[key]
	_skeleton = Skeleton3D.new()
	_skeleton.name = "StreetSkeleton"
	_model.add_child(_skeleton)
	for i in _drivers.size():
		_skeleton.add_bone("Part%d" % i)
	var combined := MeshInstance3D.new()
	_body = combined
	if _id == "hero":
		combined.name = "ArtyomBody"
	elif not separate_coat:
		combined.lod_bias = .52
	combined.mesh = shared.mesh
	combined.skin = shared.skin
	_skeleton.add_child(combined)
	combined.skeleton = NodePath("..")
	var fabric := fabric_piece.get_active_material(0)
	if look.has("coat") and DisplayServer.get_name() != "headless":
		var source := fabric_piece.mesh.surface_get_material(0) as StandardMaterial3D
		if source != null and source.albedo_texture != null:
			fabric = _outfit(source.albedo_texture, look)
	if separate_coat:
		combined.set_surface_override_material(0, fabric)
		combined.set_surface_override_material(1, coat_material)
	else:
		combined.material_override = fabric
	combined.custom_aabb = AABB(Vector3(-.7, -.25, -.72), Vector3(1.4, 2.45, 1.45))
	_garments.assign([combined])
	if _wetness > .0:
		_dampen()
	for piece in body_parts:
		if piece.get_child_count() == 0:
			piece.free()
		else:
			piece.hide()
	_sync_pose()


func _outfit(texture: Texture2D, look: Dictionary) -> ShaderMaterial:
	# A single material covers both surfaces. Keep recently used palettes
	# alive while the renderer finishes freeing the previous street's meshes.
	var palette := [_id, look.coat, look.jeans, look.hair, look.uniform]
	var outfit: ShaderMaterial = _outfits.get(palette)
	if outfit == null:
		outfit = ShaderMaterial.new()
		outfit.shader = Fabric
		outfit.set_shader_parameter("personal", true)
		outfit.set_shader_parameter("cloth", texture)
		outfit.set_shader_parameter("jacket", look.coat)
		outfit.set_shader_parameter("trousers", look.jeans)
		outfit.set_shader_parameter("hair", look.hair)
		outfit.set_shader_parameter("uniformed", look.uniform)
		if _outfits.size() >= OUTFIT_LIMIT:
			_outfits.erase(_outfits.keys()[0])
	else:
		_outfits.erase(palette)
	_outfits[palette] = outfit
	return outfit


func _pack(pieces: Array[MeshInstance3D], separate_coat: bool, nylon: Material) -> Dictionary:
	var baked := ArrayMesh.new()
	var skin := Skin.new()
	var body_space := _model.global_transform.affine_inverse()
	var streams: Array[SurfaceTool] = [SurfaceTool.new()]
	if separate_coat:
		streams.append(SurfaceTool.new())
	var base := PackedInt32Array([0, 0])
	var short_sleeves := _id in SHORT_SLEEVES
	var skirt := _id in SKIRTS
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
		var name_start := str(node.name).trim_prefix("Mesh_").get_slice("_", 0)
		var dye := Color.BLACK
		if garment or name_start.begins_with("Elbow"):
			dye = Color.RED
		elif (name_start == "Hair" and not _id in ["foreman", "retired", "courier"]) or name_start.begins_with("Brow"):
			dye = Color.BLUE
		elif name_start == "Hips" or name_start.begins_with("Thigh") or (name_start.begins_with("Shin") and _id != "retired"):
			dye = Color.GREEN
		var local := driver.global_transform.affine_inverse() * node.global_transform
		var hand := name_start.begins_with("Elbow")
		var neck := name_start == "Chest"
		# Shared outer loops follow the neighbouring bone a little. Keep the
		# cuff, palms, shoes and real attachment nodes rigid for prop contacts.
		var sleeve := name_start.begins_with("Shoulder")
		var thigh := name_start.begins_with("Thigh")
		var shin := name_start.begins_with("Shin")
		var side := 1 if name_start.ends_with("R") else 0
		var parent_bone := _drivers.find(driver.get_parent_node_3d()) if hand or shin or sleeve else -1
		var child := _elbows[side] if sleeve else _knees[side]
		var child_bone := _drivers.find(child) if sleeve or thigh else -1
		var skinned := parent_bone >= 0 or child_bone >= 0
		var rig_space := (body_space * driver.global_transform).basis
		for surface in node.mesh.get_surface_count():
			var part := 1 if separate_coat and garment else 0
			if nylon != null:
				part = int(node.mesh.surface_get_material(surface) == nylon)
			var stream := streams[part]
			var data := node.mesh.surface_get_arrays(surface)
			var position: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
			var uvs: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
			var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
			var normal_xf := xf.basis.inverse().transposed()
			stream.set_bones(PackedInt32Array([i, 0, 0, 0]))
			stream.set_weights(PackedFloat32Array([1, 0, 0, 0]))
			# Preserve imported indexing. Expanding every triangle and
			# deduplicating the resulting stream stalls the first encounter.
			for index in position.size():
				var at: Vector3 = local * position[index]
				var skin_only := (hand and (short_sleeves or at.y < -.205)) or (neck and at.y > .481)
				skin_only = skin_only or (short_sleeves and sleeve and at.y < -.147) or (shin and skirt)
				var normal := (normal_xf * normals[index]).normalized()
				if skinned:
					var upper := parent_bone >= 0 and (child_bone < 0 or at.y > -.143)
					var adjacent := parent_bone if upper else child_bone
					var at_joint := at if upper else at - child.position
					var influence := smoothstep(-.086, .036, at_joint.y if upper else -at_joint.y)
					var weight := influence * (.41 if sleeve and upper else .32)
					stream.set_bones(PackedInt32Array([i, adjacent, 0, 0]))
					stream.set_weights(PackedFloat32Array([1. - weight, weight, 0, 0]))
					# The caps overlap at knees and elbows. Match their lighting
					# across the bend rather than exposing a black horizontal rim.
					if influence > .02 and not (sleeve and upper):
						var radial := Vector3(at_joint.x, .0, at_joint.z)
						if radial.length_squared() > .0016:
							normal = normal.lerp((rig_space * radial).normalized(), .68 * influence).normalized()
				stream.set_color(Color.BLACK if skin_only else dye)
				stream.set_normal(normal)
				stream.set_uv(uvs[index])
				stream.add_vertex(xf * position[index])
			for index in indices:
				stream.add_index(base[part] + index)
			base[part] += position.size()
	for stream in streams:
		var arrays := stream.commit_to_arrays()
		var lods: Dictionary = {} if separate_coat else Levels.levels(_id, arrays)
		baked.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
	return {"mesh": baked, "skin": skin}


func street_distance(eye: Vector3, feet: Vector3, distance_squared: float) -> void:
	_animation_range = distance_squared
	# A pedestrian passing behind the player may cross the boom of the
	# shoulder camera. Keep the collision and interaction anchors in place.
	var clear := true
	if distance_squared < 36.0:
		var face := global_position + Vector3.UP * 1.4
		var axis := feet + Vector3.UP * 1.37 - eye
		var t := clampf((face - eye).dot(axis) / maxf(.01, axis.length_squared()), .0, 1.)
		var closest := eye + axis * t
		var radius := .48 if _model.visible else .63
		clear = t >= .91 or Vector2(face.x - closest.x, face.z - closest.z).length_squared() > radius * radius
		clear = clear and face.distance_squared_to(eye) > 1.25
	if _model.visible != clear:
		_model.visible = clear
	if _body == null:
		return
	var far := distance_squared > (17. if _far_shadow else 21.) ** 2
	if _far_shadow != far:
		_far_shadow = far
		_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if far else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func walk_at(speed: float, distance_squared: float, delta: float) -> void:
	# Translation and turning remain frame-accurate. Beyond conversational range
	# a pedestrian's small arm and foot movements can update at animation cadence.
	_animation_range = distance_squared
	_pose_elapsed += delta
	if distance_squared > 9.0 * 9.0:
		# Keep the fractional remainder. A whole crowd starting on the same
		# frame otherwise wakes together and misses its target cadence.
		var interval := 1. / (11. if distance_squared > 34. * 34. else (16. if distance_squared > 19. * 19. else 24.))
		if _pose_credit < .0:
			_pose_credit = interval * _manner * .79
		_pose_credit += delta
		if _pose_credit < interval:
			return
		_pose_credit = fmod(_pose_credit, interval)
	else:
		_pose_credit = -1.
	if distance_squared >= 16. * 16.:
		# Distant pedestrians infer the grade from their path. They still
		# climb and pitch their shoes without casting two rays per step.
		var drift := global_position - _pose_point
		var horizontal := Vector2(drift.x, drift.z).length()
		if horizontal > 1.6:
			_coarse_grade = .0
		elif horizontal > .005:
			var grade := clampf(drift.y / horizontal, -.37, .37)
			_coarse_grade = lerpf(_coarse_grade, grade, 1. - exp(-15. * _pose_elapsed))
	else:
		_coarse_grade = .0
	_pose_point = global_position
	pose(speed, false, _pose_elapsed)
	_pose_elapsed = 0.0


func pose(speed: float, seated: bool, delta: float) -> void:
	super.pose(speed, seated, delta)
	if _skeleton != null:
		_sync_pose()


func dance(beat: float, mirrored: bool) -> void:
	super.dance(beat, mirrored)
	if _skeleton != null:
		_sync_pose()


func _sync_pose() -> void:
	if _id == "hero" and _wetness > .0 and _body.get_active_material(1) != _wet_coat:
		_dampen()
	var inverse := _model.global_transform.affine_inverse()
	for i in _drivers.size():
		_skeleton.set_bone_pose(i, inverse * _drivers[i].global_transform)
