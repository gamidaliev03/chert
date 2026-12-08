extends SceneTree
## Godot 4.5.1: --headless --path game --script res://tests/region_world_test.gd

const Neighborhood := preload("res://world/neighborhood.gd")
const Friday := preload("res://world/friday_places.gd")
const Regions := preload("res://world/regions.gd")
const Transport := preload("res://sim/transport.gd")

var _issues: Array[String] = []
var _map: Regions


func _initialize() -> void:
	call_deferred("_test")


func _test() -> void:
	root.add_child(Neighborhood.new())
	root.add_child(Friday.new())
	_map = Regions.new()
	root.add_child(_map)
	var coverage := _map.areas()
	print("Площадь и шаг замера: ", JSON.stringify(coverage))
	_check(coverage.area_km2 == 52.0, "Габарит региона")
	_check(coverage.walkable_km2 >= 36.0, "Ходовая суша ≥36 км²")
	var atlas := _map.map_data()
	_check(atlas.coast.size() > 20 and atlas.rivers.size() == 2, "Контуры атласа")
	var city_count := 0
	var meeting_count := 0
	for row in atlas.settlements:
		city_count += int(row.city)
		var id: String = row.id
		await _station(id + "_station")
		for meeting in _map.meeting_sites(id):
			_map.follow(meeting.at, true)
			await physics_frame
			await physics_frame
			_check(_standing(meeting.at), "%s, точка %s" % [id, meeting.kind])
			meeting_count += 1
	_check(city_count == 5 and atlas.settlements.size() == 20, "Пять городов и пятнадцать сёл")
	_check(meeting_count >= 40, "Две точки разговоров на поселение")
	for stop in ["brod_pier", "advokatura_pier", Regions.RAIL_FROM, Regions.RAIL_TO]:
		await _station(stop)
	var legs := 0
	var transit := Transport.new({})
	for route_plan in transit.routes.values():
		for leg in range(route_plan.stops.size() - 1):
			var from: String = route_plan.stops[leg]
			var to: String = route_plan.stops[leg + 1]
			_check(_map.route(from, to).size() >= 3, "Маршрут %s → %s" % [from, to])
			legs += 1
	var ferry := _map.route("brod_pier", "advokatura_pier")
	for mark in ferry:
		_check(_map.height_at(mark.x, mark.z) < 0.25, "Паром пересекает сушу: %s" % mark)
	var railway := _map.rail_route(Regions.RAIL_FROM, Regions.RAIL_TO)
	var return_rail := _map.rail_route(Regions.RAIL_TO, Regions.RAIL_FROM)
	return_rail.reverse()
	_check(railway.size() > 35 and railway == return_rail, "Непрерывная железная дорога в обе стороны")
	for brewery in ["brewery_west", "brewery_east"]:
		_check(_map.delivery_route(brewery).size() > 20, "Грузовой маршрут %s" % brewery)
	for id in ["brod_pasture", "brod_market", "brod_night", "brewery_west", "brewery_east", "kunis_hall",
			"liquor_shop", "island_office", "forest_galya", "taxi_stand", "food_court", "fairground", "store",
			"precinct", "casino", "river_camp", "brod_plaza", "bridge_north", "bridge_south", "snow_pass"]:
		var at: Vector3 = _map.site(id)
		_map.follow(at, true)
		await physics_frame
		await physics_frame
		_check(_standing(at), "Доступность точки %s" % id)
	print("Проверено: 24 станции и причала, %d точек разговоров, %d плеч автобуса и парома, железная дорога и две грузовые трассы." % [meeting_count, legs])
	print("Длины плеч в метрах: ", JSON.stringify(_map.lengths()))
	for issue in _issues:
		printerr(issue)
	quit(0 if _issues.is_empty() else 1)


func _station(id: String) -> void:
	var at := _map.stop(id)
	_map.follow(at, true)
	await physics_frame
	await physics_frame
	_check(_standing(at), "%s: подход к остановке" % id)


func _standing(at: Vector3) -> bool:
	if not at.is_finite():
		return false
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.2, at + Vector3.DOWN * 1.2)
	var contact := root.world_3d.direct_space_state.intersect_ray(ray)
	return contact.has("position") and absf(contact.position.y - at.y) < 0.73


func _check(condition: bool, context: String) -> void:
	if not condition:
		_issues.append(context)
