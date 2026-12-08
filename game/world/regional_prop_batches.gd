extends RefCounted

# A matched pair shares a culling origin even when the coarse mesh has a slightly
# different outline. The extra radius leaves every plant within 50 m at full detail.
const FULL_DETAIL_METRES := 50.0

var simple_crown := SphereMesh.new()
var simple_branch := CylinderMesh.new()


func _init() -> void:
	simple_crown.radial_segments = 6
	simple_crown.rings = 1
	simple_branch.radial_segments = 5
	simple_branch.rings = 0
	simple_branch.height = 1.0


func add(
	parent: Node3D,
	mesh: Mesh,
	far_mesh: Mesh,
	transforms: Array,
	colors: Array,
	material: Material,
	shadows: bool
) -> void:
	if transforms.is_empty():
		return
	var near_draw := _batch(mesh, transforms, colors, material, shadows)
	parent.add_child(near_draw)
	if far_mesh == null:
		return
	# Both detail levels fit a local 1.4 m cube. Compute the shared world bounds
	# from the actual poses: upload and GPU AABB creation can occur on a later frame.
	var first: Transform3D = transforms[0]
	var bounds := AABB(first.origin, Vector3.ZERO)
	for pose: Transform3D in transforms:
		var extent := (pose.basis.x.abs() + pose.basis.y.abs() + pose.basis.z.abs()) * 0.7
		bounds = bounds.expand(pose.origin - extent).expand(pose.origin + extent)
	var distance := FULL_DETAIL_METRES + bounds.size.length() * 0.5
	near_draw.multimesh.custom_aabb = bounds
	near_draw.visibility_range_end = distance
	near_draw.visibility_range_end_margin = 0.0
	var far_draw := _batch(far_mesh, transforms, colors, material, false)
	far_draw.multimesh.custom_aabb = bounds
	far_draw.visibility_range_begin = distance
	far_draw.visibility_range_begin_margin = 0.0
	parent.add_child(far_draw)


func _batch(
	mesh: Mesh, transforms: Array, colors: Array, material: Material, shadows: bool
) -> MultiMeshInstance3D:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = not colors.is_empty()
	batch.mesh = mesh
	batch.instance_count = transforms.size()
	for index in transforms.size():
		batch.set_instance_transform(index, transforms[index])
		if batch.use_colors:
			batch.set_instance_color(index, colors[index])
	var output := MultiMeshInstance3D.new()
	output.multimesh = batch
	output.material_override = material
	output.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if shadows
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	return output
