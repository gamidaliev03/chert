extends RefCounted

const Catalog := preload("res://world/estate/catalog.gd")
const Building := preload("res://world/estate/building.gd")
const Terrain := preload("res://world/region_terrain.gd")
var _plots: Dictionary = {}
var _active: Dictionary = {}
var _mat := ShaderMaterial.new()


func _init() -> void:
	_mat.shader = preload("res://world/estate/interior.gdshader")
	_mat.set_shader_parameter("atlas", preload("res://art/canon_home/home_house_atlas.png"))


func install(regions) -> void:
	_plots.clear()
	_active.clear()
	for id: String in Catalog.DATA:
		var data: Dictionary = Catalog.DATA[id]
		var at: Vector2 = data.at
		var yaw: float = data.yaw
		var size: Vector2 = {
			"room": Vector2(2.72, 2.92), "cottage": Vector2(3.18, 3.65), "loft": Vector2(4.65, 3.48)
		}[id]
		var highest := -INF
		for x: float in [-size.x, 0., size.x]:
			for z: float in [-size.y, 0., size.y]:
				var v := at + Vector2(x, z).rotated(-yaw)
				highest = maxf(highest, regions.height_at(v.x, v.y))
		var distance: float = {"room": 7.57, "cottage": 8.09, "loft": 13.08}[id]
		var porch := at + Vector2(0, distance).rotated(-yaw)
		var access: Vector3 = regions._surface_point(porch)
		var site := "estate_" + id
		regions._sites[site] = access
		regions._markers[data.town].append({"kind": site, "name": data.title, "at": access})
		regions._stamp("estate_plot", at, {})
		regions._stamp("estate_entrance", porch, {})
		_plots[id] = {"origin": Vector3(at.x, highest + .016, at.y), "tile": Terrain.cell(at)}


func build_cell(regions, where: Vector2i, tile: Node3D) -> void:
	for id: String in _plots:
		var plot: Dictionary = _plots[id]
		if plot.tile != where:
			continue
		var house := Building.new()
		house.name = "Property_" + id
		house.position = plot.origin
		house.rotation.y = Catalog.DATA[id].yaw
		tile.add_child(house)
		house.furnish(id, regions.height_at, _mat)
		house.set_owned(
			regions._population.state.get("estate_registry", {}).get("deeds", {}).has(id)
		)
		_active[id] = house


func house(id: String) -> Building:
	var entry: Variant = _active.get(id)
	if is_instance_valid(entry) and not entry.is_queued_for_deletion() and entry.is_inside_tree():
		return entry as Building
	return null
