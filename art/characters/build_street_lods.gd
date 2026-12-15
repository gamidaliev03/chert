extends SceneTree

# Run in the editor build after importing the GLBs. No mesh simplification
# runs on the player's device when a new district comes into view.
const Pedestrian := preload("res://characters/street_skin.gd")
const OUTPUT := "res://characters/street_levels.res"
const THRESHOLDS := [.016, .034, .067]


func _initialize() -> void:
	_bake.call_deferred()


func _bake() -> void:
	# Load the script only after Godot has finished resolving the previous
	# edition of the resource preloaded by the street rig.
	var result = load("res://characters/street_levels.gd").new()
	var actor := Pedestrian.new()
	root.add_child(actor)
	for id: String in Pedestrian.MODELS:
		if id == "hero":
			continue
		actor.setup(id)
		actor.batch_street_rig()
		var combined := actor._skeleton.get_child(0) as MeshInstance3D
		var arrays := combined.mesh.surface_get_arrays(0)
		var lods := _simplify(arrays)
		if lods.size() != THRESHOLDS.size():
			push_error("Could not build street levels for " + id)
			actor.free()
			quit(1)
			return
		result.models[id] = {
			"count": arrays[Mesh.ARRAY_VERTEX].size(),
			"topology": hash(arrays[Mesh.ARRAY_INDEX]),
			"lods": lods,
		}
		var sizes := [arrays[Mesh.ARRAY_INDEX].size() / 3]
		for level: PackedInt32Array in lods.values():
			sizes.append(level.size() / 3)
		print(id, " triangles ", sizes)
	actor.free()
	var error := ResourceSaver.save(result, OUTPUT, ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		push_error(error_string(error))
	quit(error)


func _simplify(data: Array) -> Dictionary:
	var positions: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
	var bones: PackedInt32Array = data[Mesh.ARRAY_BONES]
	var source: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var welded := {}
	var vertices := PackedVector3Array()
	var triangles := PackedInt32Array()
	var mapped := PackedInt32Array()
	var original := PackedInt32Array()
	# Each flat swatch has individual UV corners. Collapse duplicate corners
	# only within one swatch and one joint. The lower half of the atlas has
	# continuous colour maps for faces and garments.
	for i in positions.size():
		var tile := Vector2i(uvs[i] * 32.0) if uvs[i].y < .5 else Vector2i(-1, -1)
		var key := [positions[i].snapped(Vector3.ONE * .00025), bones[i * 4], tile]
		if not welded.has(key):
			welded[key] = vertices.size()
			vertices.append(positions[i])
			original.append(i)
		mapped.append(welded[key])
	for index in source:
		triangles.append(mapped[index])
	var stream := []
	stream.resize(Mesh.ARRAY_MAX)
	stream[Mesh.ARRAY_VERTEX] = vertices
	stream[Mesh.ARRAY_INDEX] = triangles
	var generator := ImporterMesh.new()
	generator.add_surface(Mesh.PRIMITIVE_TRIANGLES, stream)
	generator.generate_lods(60.0, 25.0, [])
	if generator.get_surface_arrays(0)[Mesh.ARRAY_VERTEX] != vertices:
		return {}
	var lods := {}
	for j in generator.get_surface_lod_count(0):
		var indices := generator.get_surface_lod_indices(0, j)
		if indices.size() > source.size() * .71:
			continue
		for k in indices.size():
			if indices[k] < 0 or indices[k] >= original.size():
				return {}
			indices[k] = original[indices[k]]
			if k % 3 and bones[indices[k] * 4] != bones[indices[k - 1] * 4]:
				return {}
		lods[THRESHOLDS[lods.size()]] = indices
		if lods.size() == THRESHOLDS.size():
			break
	return lods
