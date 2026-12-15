extends RefCounted

## Street trees share two distant draws per block. The tree scene still owns
## its detailed wood, moving leaves and trunk collision, including in winter.
const NEEDLES := "res://art/canon_grove/pine.tscn"
const LEAVES := "res://art/canon_grove/birch.tscn"
static var _paints := {}
static var _season := 0


static func group(parent: Node3D) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var pines: Array[Transform3D] = []
	var birches: Array[Transform3D] = []
	for tree in parent.get_children():
		var path := tree.scene_file_path
		if path != NEEDLES and path != LEAVES:
			continue
		var canopy: MeshInstance3D = tree.get_node_or_null("DistantCanopy")
		if canopy == null:
			continue
		var pose: Transform3D = tree.transform*canopy.transform
		var group := pines if path == NEEDLES else birches
		group.append(pose)
		# Match the atlas and both meshes at their common visual centre. The
		# more distant camera needed by a taller pine scales with its height.
		var shift := clampf(pose.basis.y.length()*49.,28.,41.)
		var center := canopy.position
		var extent := Vector3.ONE
		for model in tree.get_children():
			if model is MeshInstance3D and model != canopy:
				var box: AABB = model.transform*model.get_aabb()
				extent = extent.max((box.position-center).abs()).max((box.end-center).abs())
		canopy.free()
		var volume := AABB(center-extent,extent*2.)
		for model in tree.get_children():
			if model is MeshInstance3D:
				model.custom_aabb = model.transform.affine_inverse()*volume
				model.visibility_range_end = shift
				model.lod_bias = .72
	_install(parent,pines,true)
	_install(parent,birches,false)


static func set_season(season: int) -> void:
	_season = season
	for pine: bool in _paints:
		_paints[pine].set_shader_parameter("snow",float(_season==2))
		_paints[pine].set_shader_parameter("fall",float(_season==1 and not pine))


static func _install(parent: Node3D,poses: Array[Transform3D],pine: bool) -> void:
	if poses.is_empty():
		return
	if not _paints.has(pine):
		var finish := ShaderMaterial.new()
		finish.shader = preload("res://world/brod/grove_lod.gdshader")
		var dark := preload("res://art/canon_grove/pine_far.png")
		var pale := preload("res://art/canon_grove/birch_far.png")
		finish.set_shader_parameter("atlas",dark if pine else pale)
		finish.set_shader_parameter("avenue",true)
		_paints[pine] = finish
		set_season(_season)
	var billboard := QuadMesh.new()
	billboard.size = Vector2.ONE*(16.8 if pine else 15.6)
	billboard.material = _paints[pine]
	var forest := MultiMesh.new()
	forest.transform_format = MultiMesh.TRANSFORM_3D
	forest.mesh = billboard
	forest.instance_count = poses.size()
	for i in poses.size():
		forest.set_instance_transform(i,poses[i])
	var draw := MultiMeshInstance3D.new()
	draw.name = "PineAvenue" if pine else "BirchAvenue"
	draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	draw.multimesh = forest
	draw.extra_cull_margin = 9.
	parent.add_child(draw)
