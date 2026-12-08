extends RefCounted

const PLACED := ["lipki.home.001", "sad.home.003", "olkhovka.home.001"]
const HOME_SCENE := "res://art/canon_home/home.tscn"
const GROUP := &"authored_region_homes"
const PORCH_Z := 4.38


static func includes_household(id: String, residents: Array) -> bool:
	return id in PLACED or "sanya" in residents


static func fits_ordinary_plot(terrain: Node3D, at: Vector3) -> bool:
	var origin := at - Vector3(0, 0, PORCH_Z)
	var low := INF
	var high := -INF
	for z in [-3.55, 0.0, 3.55, 5.73]:
		for x in [-3.08, 0.0, 3.08]:
			var floor_y := float(terrain.call("footing", origin.x + x, origin.z + z))
			low = minf(low, floor_y)
			high = maxf(high, floor_y)
	return low > -0.15 and high - low <= 0.68


static func find(region: Node3D, home_id: String) -> Node3D:
	if not is_instance_valid(region) or not region.is_inside_tree():
		return null
	for instance in region.get_tree().get_nodes_in_group(GROUP):
		if region.is_ancestor_of(instance) and instance.get("home_id") == home_id:
			return instance as Node3D
	return null
