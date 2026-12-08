extends SceneTree

const Regions := preload("res://world/regions.gd")
const Population := preload("res://sim/population.gd")
const Terrain := preload("res://world/region_terrain.gd")
const Walker := preload("res://core/walker.gd")
const Catalog := preload("res://world/malls/catalog.gd")

class Avatar extends Node3D:
	func pose(_speed: float, _seated: bool, _delta: float) -> void:
		pass


var failures := 0
var regions := Regions.new()
var walker := Walker.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for name: String in ["move_forward", "move_back", "move_left", "move_right", "run", "jump"]:
		if not InputMap.has_action(name):
			InputMap.add_action(name)
	regions.configure(Population.new({"population_seed": 2481}))
	root.add_child(regions)
	root.add_child(walker)
	walker.visual = Avatar.new()
	walker.add_child(walker.visual)
	for town: String in Catalog.TOWNS:
		var plot: Dictionary = regions.malls.plot(town)
		var origin: Vector3 = plot.origin
		var start: Vector3 = plot.approach
		if town == "brod":
			start = Vector3(14.29, regions.height_at(14.29, 130.85) + .10, 130.85)
		regions.follow(start, true)
		walker.position = start + Vector3.UP * .13
		walker.stop()
		await physics_frame
		await physics_frame
		var center := Terrain.cell(Vector2(origin.x, origin.z))
		_check(regions._cells[center].has_node("Mall_" + town), town + " streamed mall")
		_check(regions.malls.shelters(origin) and regions.malls.shelters(origin + Vector3.UP * Catalog.UPPER)
			and not regions.malls.shelters(plot.approach), town + " shelter covers both floors only under the roof")
		for suffix: String in Catalog.POINTS:
			var marker := regions.site("mall_" + town + suffix)
			var ground := _hit(marker + Vector3.UP * .20, marker - Vector3.UP * .24)
			_check(marker.is_finite() and not ground.is_empty() and absf(ground.position.y - marker.y) < .2, town + " grounded marker " + suffix)
		var entrance := true
		if town == "brod":
			entrance = await _walk_to(Vector3(21.35, start.y, 131.2))
			entrance = await _walk_to(plot.approach) and entrance
		entrance = await _walk_to(regions.site("mall_" + town)) and entrance
		entrance = await _walk_to(_at(plot, Vector3(0, 0, 10.95))) and entrance
		_check(entrance, town + " walks from street into lobby")
		var floor := _hit(_at(plot, Vector3(15, 1.62, 2)), _at(plot, Vector3(18.9, 1.62, 2)))
		_check(not floor.is_empty() and floor.collider.name == "BrodStreetCollision", town + " solid side walls")
		var ramp := await _walk_to(_at(plot, Vector3(6.85, 0, 10.25)))
		ramp = await _walk_to(_at(plot, Vector3(6.85, 4.1, -5.3))) and ramp
		_check(ramp and absf(walker.position.y - origin.y - Catalog.UPPER) < .17, town + " climbs open ramp to +4.1 m")
		_check(await _walk_to(regions.site("mall_" + town + "_electronics")), town + " electronics reachable")
		var across := await _walk_to(_at(plot, Vector3(10.8, 4.1, -6.5)))
		across = await _walk_to(_at(plot, Vector3(-10.85, 4.1, -6.5))) and across
		across = await _walk_to(regions.site("mall_" + town + "_homeware")) and across
		across = await _walk_to(regions.site("mall_" + town + "_wear")) and across
		_check(across, town + " crosses balcony to homeware and clothing")
		var return_path := await _walk_to(_at(plot, Vector3(-10.85, 4.1, -6.5)))
		return_path = await _walk_to(_at(plot, Vector3(6.85, 4.1, -6.5))) and return_path
		return_path = await _walk_to(_at(plot, Vector3(6.85, 0, 10.24))) and return_path
		_check(return_path and absf(walker.position.y - origin.y) < .17, town + " descends without crossing the rail")
		var ground_path := await _walk_to(_at(plot, Vector3(6.85, 0, 11.04)))
		ground_path = await _walk_to(regions.site("mall_" + town + "_cash")) and ground_path
		ground_path = await _walk_to(_at(plot, Vector3(-4.0, 0, 7.0))) and ground_path
		ground_path = await _walk_to(regions.site("mall_" + town + "_food")) and ground_path
		ground_path = await _walk_to(_at(plot, Vector3(-4.4, 0, .0))) and ground_path
		ground_path = await _walk_to(regions.site("mall_" + town + "_crew")) and ground_path
		ground_path = await _walk_to(regions.site("mall_" + town + "_dispatch")) and ground_path
		ground_path = await _walk_to(_at(plot, Vector3(12.88, 0, -15.72))) and ground_path
		_check(ground_path, town + " cash, food, crew and rear loading doorway accessible")
	var plyos: Dictionary = regions.malls.plot("plyos")
	var heli_pad := regions.site("employer_plyos") + Vector3(20, 0, -22)
	_check(absf(heli_pad.x - plyos.origin.x) - Catalog.WIDTH * .5 - 18.0 > 100.0, "Plyos preserves the landing, takeoff and loading corridor")
	quit(failures)


func _at(plot: Dictionary, local: Vector3) -> Vector3:
	return Vector3(plot.origin) + Basis(plot.basis) * local


func _hit(start: Vector3, end: Vector3) -> Dictionary:
	return regions.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(start, end, 1))


func _walk_to(target: Vector3) -> bool:
	var goal := Vector2(target.x, target.z)
	Input.action_press("move_forward")
	for elapsed in range(550):
		var from := Vector2(walker.position.x, walker.position.z)
		if from.distance_to(goal) <= .115:
			Input.action_release("move_forward")
			walker.stop()
			return true
		var heading := goal - from
		walker.heading = atan2(-heading.x, -heading.y)
		walker.walk(1.0 / 60.0)
		if elapsed % 48 == 0:
			await physics_frame
	Input.action_release("move_forward")
	print("BLOCKED ", walker.position, " while walking to ", target)
	walker.stop()
	return false


func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS ", message)
	else:
		failures += 1
		push_error(message)
