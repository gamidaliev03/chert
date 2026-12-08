extends SceneTree

const Block := preload("res://world/neighborhood.gd")
const River := preload("res://world/riverback.gd")
const Ground := preload("res://world/region_terrain.gd")
const Regions := preload("res://world/regions.gd")
const Population := preload("res://sim/population.gd")
const Props := preload("res://world/region_props.gd")
const Walker := preload("res://core/walker.gd")

class Pose extends Node3D:
	func pose(_speed: float, _seated: bool, _delta: float) -> void:
		pass

var failures := 0
var feet: Walker
var field: Ground
var surface: Array[Vector3] = []
var rear_bank: float


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for action in ["move_forward", "move_back", "move_left", "move_right", "run", "jump"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	var block := Block.new()
	root.add_child(block)
	field = Ground.new()
	field.configure([], 2451)
	root.add_child(field)
	for cell in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]:
		field.cell_mesh(cell, field)
	feet = Walker.new()
	root.add_child(feet)
	feet.visual = Pose.new()
	feet.add_child(feet.visual)
	_capture_river_surface(block._bank)
	rear_bank = River.far_bank(-45.0)
	await _walk_bank(-45.0, rear_bank - 19.0, "move_forward", "Вверх по дальнему берегу")
	await _walk_bank(-45.0, rear_bank - 42.0, "move_back", "Вниз по дальнему берегу")
	await _walk_into_wall(55.0, River.far_bank(55.0) - 6.8 + 2.235, "Фасад насосной")
	await _walk_into_wall(-7.5, 59.0, "Фасад хлебного магазина")
	await _walk_into_wall(-7.0, 206.7, "Фасад дома на Садовой")
	_regional_streets()
	quit(failures)


func _capture_river_surface(bank: Node3D) -> void:
	for child in bank.get_children():
		if not child is MeshInstance3D or not child.material_override is ShaderMaterial:
			continue
		var material: ShaderMaterial = child.material_override
		if material.shader.resource_path != "res://world/river_terrain.gdshader":
			continue
		var arrays: Array = child.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var lift := 1.47 if "VERTEX.y += UV.x * 1.47" in material.shader.code else 0.0
		for index in arrays[Mesh.ARRAY_INDEX]:
			var vertex: Vector3 = points[index]
			if not uvs.is_empty():
				vertex.y += uvs[index].x * lift
			surface.append(child.to_global(vertex))
		return


func _walk_bank(x: float, z: float, direction: String, title: String) -> void:
	await physics_frame
	var floor := _floor_height(x, z)
	feet.position = Vector3(x, floor + 0.04, z)
	feet.stop()
	feet.heading = 0.0
	Input.action_press(direction)
	var max_render_gap := 0.0
	var max_buried := 0.0
	for frame in 360:
		await physics_frame
		feet.walk(1.0 / 60.0)
		if frame % 15 != 0:
			continue
		var at := feet.position
		var rendered := _rendered_height(at.x, at.z)
		max_render_gap = maxf(max_render_gap, absf(rendered - _floor_height(at.x, at.z)))
		max_buried = maxf(max_buried, rendered - at.y)
	Input.action_release(direction)
	var stride := absf(feet.position.z - z)
	print("%s | проход %.2f м | геометрия–опора %.3f м | ноги под видимым склоном %.3f м" % [
		title, stride, max_render_gap, max_buried,
	])
	_check(stride > 12.0 and max_render_gap < .035 and max_buried < .10, title)


func _walk_into_wall(x: float, wall: float, title: String) -> void:
	await physics_frame
	var start := wall + 1.0
	feet.position = Vector3(x, _floor_height(x, start) + 0.04, start)
	feet.stop()
	feet.heading = 0.0
	Input.action_press("move_forward")
	for frame in 72:
		await physics_frame
		feet.walk(1.0 / 60.0)
	Input.action_release("move_forward")
	var clearance := feet.position.z - wall
	print("%s | ноги перед плоскостью фасада %.3f м" % [title, clearance])
	_check(clearance > 0.20 and clearance < 0.60, title)


func _regional_streets() -> void:
	var region := Regions.new()
	region.configure(Population.new({}))
	root.add_child(region)
	region.follow(Vector3(146.366, 18.0, 239.877), true)
	var min_clearance := INF
	var max_clearance := -INF
	var samples := 0
	for cell in [Vector2i(0, 0), Vector2i(0, 1)]:
		var roads: Node3D = region._cells[cell].get_node("RoadCollision")
		var shape: ConcavePolygonShape3D = roads.get_child(0).shape
		var vertices := shape.get_faces()
		for index in range(0, vertices.size(), 3):
			var a := vertices[index]
			var b := vertices[index + 1]
			var c := vertices[index + 2]
			var center := (a + b + c) / 3.0
			if not Rect2(115, 216, 85, 48).has_point(Vector2(center.x, center.z)):
				continue
			var clearance := center.y - region._terrain.surface(center.x, center.z)
			min_clearance = minf(min_clearance, clearance)
			max_clearance = maxf(max_clearance, clearance)
			samples += 1
	print("Улица у Центральной, 3 | %d треугольников | просвет над грунтом %.3f…%.3f м" % [samples, min_clearance, max_clearance])
	_check(samples > 15 and min_clearance > .055 and max_clearance < .086, "Покрытие у Центральной, 3 лежит поверх грунта")
	var door := region.home("brod.home.013")
	var tile := Ground.cell(Vector2(door.x, door.z))
	var parcels: Array = region._ordinary_parcels_by_cell[tile]
	var house: Dictionary = parcels.filter(func(p: Dictionary) -> bool: return p.data.id == "brod.home.013")[0]
	var plot := Node3D.new()
	root.add_child(plot)
	Props.new().build_ordinary_homes(plot, [house], region._terrain, "")
	var foundation: CollisionShape3D = plot.get_node("ParcelCollision").get_child(0)
	var size: Vector3 = foundation.shape.size
	var bottom := foundation.position.y - size.y * 0.5
	var former_bottom := float(house.at.y) - 0.105
	var former_gap := 0.0
	var min_overlap := INF
	for x in [-0.5, 0.5]:
		for z in [-0.5, 0.5]:
			var at := foundation.position + Vector3(x * size.x, 0.0, z * size.z)
			var dirt := region._terrain.surface(at.x, at.z)
			former_gap = maxf(former_gap, former_bottom - dirt)
			min_overlap = minf(min_overlap, dirt - bottom)
	print("Цоколь Центральной, 3 | старый зазор %.3f м | вход в грунт по углам не менее %.3f м" % [former_gap, min_overlap])
	_check(min_overlap >= 0.066, "Цоколь того же дома имеет опору по краям, включая низ склона")
	plot.queue_free()
	region.queue_free()


func _floor_height(x: float, z: float) -> float:
	var start := Vector3(x, 105.0, z)
	var query := PhysicsRayQueryParameters3D.create(start, start - Vector3.UP * 123.0, 1)
	var hit := root.world_3d.direct_space_state.intersect_ray(query)
	return float(hit.position.y) if not hit.is_empty() else -INF


func _rendered_height(x: float, z: float) -> float:
	var height := field.surface(x, z)
	var start := Vector3(x, 105.0, z)
	for index in range(0, surface.size(), 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(start, Vector3.DOWN, surface[index], surface[index + 1], surface[index + 2])
		if hit != null:
			height = maxf(height, hit.y)
	return height


func _check(condition: bool, title: String) -> void:
	if not condition:
		failures += 1
		push_error(title)
