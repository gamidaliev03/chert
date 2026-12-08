extends SceneTree
# Run from the game project with --script ../tools/bake_traffic.gd. Gameplay uses shared meshes.
const FOLDER := "res://vehicles/traffic/"


func _initialize() -> void:
	call_deferred("build")


func build() -> void:
	for kind in ["sedan", "minibus"]:
		var model: Node3D = load("res://vehicles/" + kind + ".glb").instantiate()
		root.add_child(model)
		for part in ["body", "left", "right"]:
			var pivot := (
				(
					model
					if part == "body"
					else model.find_child("Wheel_LF" if part == "left" else "Wheel_RF", true, false)
				)
				as Node3D
			)
			var streams := [SurfaceTool.new(), SurfaceTool.new()]
			var counts := [0, 0]
			for stream in streams:
				stream.begin(Mesh.PRIMITIVE_TRIANGLES)
			for piece: MeshInstance3D in pivot.find_children("*", "MeshInstance3D", true, false):
				if part == "body" and str(piece.get_path()).contains("Wheel_"):
					continue
				var xf := pivot.global_transform.affine_inverse() * piece.global_transform
				for surface in piece.mesh.get_surface_count():
					var mat := piece.get_active_material(surface) as StandardMaterial3D
					if mat == null:
						continue
					var glass := mat.resource_name.contains("Дымчатое стекло")
					var slot := int(glass)
					var color := mat.albedo_color
					if glass:
						color = Color(.32, .50, .52, .40)
					var data := piece.mesh.surface_get_arrays(surface)
					var idx: PackedInt32Array = data[Mesh.ARRAY_INDEX]
					var pos: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
					var norm: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
					for j in idx.size() if not idx.is_empty() else pos.size():
						var k := j if idx.is_empty() else idx[j]
						streams[slot].set_normal((xf.basis * norm[k]).normalized())
						streams[slot].set_color(color)
						streams[slot].add_vertex(xf * pos[k])
						counts[slot] += 1
			var combined := ArrayMesh.new()
			for index in 2:
				if counts[index] == 0:
					continue
				var shader := StandardMaterial3D.new()
				shader.vertex_color_use_as_albedo = true
				shader.roughness = .69 if index == 0 else .34
				if index == 1:
					shader.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				streams[index].set_material(shader)
				streams[index].index()
				streams[index].commit(combined)
			var path: String = FOLDER + kind + "_" + part + ".res"
			var importer := ImporterMesh.new()
			for surface in combined.get_surface_count():
				importer.add_surface(
					Mesh.PRIMITIVE_TRIANGLES,
					combined.surface_get_arrays(surface),
					[],
					{},
					combined.surface_get_material(surface)
				)
			importer.generate_lods(30., 60., [])
			var levels: Array = []
			for surface in importer.get_surface_count():
				var sub: Array = []
				for lod in importer.get_surface_lod_count(surface):
					sub.append(importer.get_surface_lod_indices(surface, lod).size() / 3)
				levels.append(sub)
			print("  LOD triangle counts ", levels)
			var err := ResourceSaver.save(importer.get_mesh(), path, ResourceSaver.FLAG_COMPRESS)
			print(
				path,
				" surfaces ",
				combined.get_surface_count(),
				" triangles ",
				(counts[0] + counts[1]) / 3,
				" result ",
				err
			)
			if err != OK:
				quit(1)
				return
		model.free()
	for variant: String in ["sedan", "bus", "bread"]:
		var far := _far(variant)
		print("far ", variant, " ", far.surface_get_array_index_len(0) / 3, " triangles")
		ResourceSaver.save(far, FOLDER + variant + "_far.res", ResourceSaver.FLAG_COMPRESS)
	quit()


func _far(kind: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sedan := kind == "sedan"
	var paint := Color("#b4af8d") if sedan else Color("#a4aa93")
	var glass := Color("#657d7c")
	var radius := .29 if sedan else .4
	var half_width := .83 if sedan else 1.06
	var z_front := -1.89 if sedan else -3.14
	var z_back := -z_front
	var sill := .85 if sedan else 1.23
	_block(
		st,
		Vector3(0, .30 + (sill - .30) / 2., 0),
		Vector3(half_width * 2., sill - .30, z_back - z_front),
		paint
	)
	var belt: float = .94 if sedan else 1.35
	var roof: float = 1.43 if sedan else 2.45
	var base_z := Vector2(-.89, 1.13) if sedan else Vector2(-3.1, 3.10)
	var top_z := Vector2(-.32, .65) if sedan else Vector2(-2.92, 3.0)
	var w0 := half_width * .95
	var w1 := half_width * .83
	var a := Vector3(-w0, belt, base_z.x)
	var b := Vector3(w0, belt, base_z.x)
	var c := Vector3(w1, roof, top_z.x)
	var d := Vector3(-w1, roof, top_z.x)
	var e := Vector3(-w0, belt, base_z.y)
	var f := Vector3(w0, belt, base_z.y)
	var g := Vector3(w1, roof, top_z.y)
	var h := Vector3(-w1, roof, top_z.y)
	_face(st, a, b, c, d, glass)
	_face(st, f, e, h, g, glass)
	_face(st, e, a, d, h, glass)
	_face(st, b, f, g, c, glass)
	_face(st, d, c, g, h, paint)
	for side: int in [-1, 1]:
		for axle: float in [-1.131, 1.156] if sedan else [-2.098, 1.958]:
			_tyre(st, side * half_width, radius, axle, radius, side)
		if kind == "bread":
			_block(
				st,
				Vector3(side * (half_width + .018), 1.77, .85),
				Vector3(.09, 1.15, 4.2),
				Color("#e2af59")
			)
		elif not sedan:
			for z in [-1.25, 0., 1.3]:
				_block(
					st, Vector3(side * (half_width * .92), 1.8, z), Vector3(.13, 1.1, .10), paint
				)
		_block(
			st,
			Vector3(side * (half_width * .69), sill - .13, z_front - .018),
			Vector3(.35, .16, .035),
			Color("#ebdbb5")
		)
		_block(
			st,
			Vector3(side * (half_width * .71), sill - .13, z_back + .018),
			Vector3(.31, .14, .035),
			Color("#a94b40")
		)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = .82
	st.set_material(mat)
	st.index()
	return st.commit()


func _tyre(st: SurfaceTool, x: float, y: float, z: float, r: float, side: int) -> void:
	var black := Color("#383834")
	for i in 8:
		var a := TAU * i / 8.
		var b := TAU * (i + 1) / 8.
		var v := Vector3(0, sin(a), cos(a)) * r
		var w := Vector3(0, sin(b), cos(b)) * r
		var edge := Vector3(x + side * .075, y, z)
		var inset := Vector3(x - side * .11, y, z)
		_face(st, edge + v, edge + w, inset + w, inset + v, black)
		_face(st, edge, edge + v, edge + w, edge, black)
		var rim := edge + Vector3.RIGHT * side * .015
		_face(st, rim, rim + v * .53, rim + w * .53, rim, Color("#bbb9a9"))


func _block(st: SurfaceTool, at: Vector3, size: Vector3, color: Color) -> void:
	var l := at - size * .5
	var h := at + size * .5
	var a := Vector3(l.x, l.y, l.z)
	var b := Vector3(h.x, l.y, l.z)
	var c := Vector3(h.x, h.y, l.z)
	var d := Vector3(l.x, h.y, l.z)
	var e := Vector3(l.x, l.y, h.z)
	var f := Vector3(h.x, l.y, h.z)
	var g := Vector3(h.x, h.y, h.z)
	var k := Vector3(l.x, h.y, h.z)
	_face(st, a, b, c, d, color)
	_face(st, f, e, k, g, color)
	_face(st, e, a, d, k, color)
	_face(st, b, f, g, c, color)
	_face(st, d, c, g, k, color)


func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	var n := -(b - a).cross(c - a).normalized()
	for tri: Vector3 in [a, b, c]:
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(tri)
	if a.is_equal_approx(d):
		return
	for tri: Vector3 in [a, c, d]:
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(tri)
