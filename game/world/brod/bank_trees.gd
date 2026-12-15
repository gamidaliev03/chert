extends MultiMeshInstance3D

## Keep the distant tree atlas for the whole shoreline. In walking range
## its closest entries are replaced by the actual wind-animated meshes.
## Both use the same root transform, with no second set of collisions.
const CAPACITY := 22
var _model: PackedScene
var _roots: Array[Transform3D] = []
var _pool: Array[Node3D] = []
var _active: Array[int] = []
var _last := Vector3.INF


func configure(model:PackedScene,canopy:QuadMesh,paint:ShaderMaterial,poses:Array) -> void:
	_model = model
	paint.set_shader_parameter("riverside",true)
	var sheets := MultiMesh.new()
	sheets.transform_format = MultiMesh.TRANSFORM_3D
	sheets.use_custom_data = true
	sheets.mesh = canopy
	sheets.instance_count = poses.size()
	for i in poses.size():
		var pose:Transform3D = poses[i]
		sheets.set_instance_transform(i,pose)
		sheets.set_instance_custom_data(i,Color.BLACK)
		pose.origin -= pose.basis.y*(canopy.size.y*.5)
		_roots.append(pose)
	multimesh = sheets
	material_override = paint
	extra_cull_margin = 9.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(_dt:float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var at := to_local(camera.global_position)
	if at.distance_squared_to(_last)<.81:
		return
	_last = at
	var close: Array[int] = []
	if at.z< -14. and at.z> -365. and absf(at.x)<287.:
		for i in _roots.size():
			var root := _roots[i]
			var d := root.origin.distance_squared_to(at)
			var radius := 11.+root.basis.y.length()*13.
			if _active.has(i):
				radius += 1.7
			if d < radius*radius:
				close.append(i)
	if close.size()>CAPACITY:
		close.sort_custom(func(a:int,b:int)->bool:
			return _roots[a].origin.distance_squared_to(at)<_roots[b].origin.distance_squared_to(at))
		close.resize(CAPACITY)
	if close==_active:
		return
	for i in _active:
		if not close.has(i):
			multimesh.set_instance_custom_data(i,Color.BLACK)
	for slot in close.size():
		var i := close[slot]
		if slot>=_pool.size():
			var tree := _model.instantiate() as Node3D
			tree.get_node("DistantCanopy").free()
			tree.get_node("TrunkBody").free()
			for part in tree.get_children():
				if part is MeshInstance3D:
					part.visibility_range_end = .0
					part.lod_bias = .76
			add_child(tree)
			_pool.append(tree)
		_pool[slot].transform = _roots[i]
		_pool[slot].visible = true
		if not _active.has(i):
			multimesh.set_instance_custom_data(i,Color.WHITE)
	for slot in range(close.size(),_pool.size()):
		_pool[slot].hide()
	_active = close

