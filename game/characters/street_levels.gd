extends Resource

# The index lists refer to the unmodified vertex stream of one imported rig.
# Replacing a GLB before regenerating these lists must fall back to full detail.
@export_storage var models: Dictionary = {}


func levels(id: String, arrays: Array) -> Dictionary:
	var entry: Dictionary = models.get(id, {})
	if entry.get("count", 0) != arrays[Mesh.ARRAY_VERTEX].size():
		return {}
	if entry.get("topology") != hash(arrays[Mesh.ARRAY_INDEX]):
		return {}
	return entry.lods
