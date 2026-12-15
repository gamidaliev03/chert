extends RefCounted

const Freight := preload("res://sim/factory_freight.gd")


static func plan(regions, gate: String) -> Curve3D:
	var demand: Dictionary = Freight.ORDERS[gate]
	var receiver := str(demand.receiver)
	var path := PackedVector3Array()
	if receiver == "liquor_shop":
		path = regions.delivery_route(gate)
	else:
		var town := receiver.trim_prefix("mall_")
		var depot := town + "_station"
		var road := _station_path(regions, str(demand.station), depot)
		if road.is_empty() and str(demand.station) != depot:
			return Curve3D.new()
		path.append_array(regions.route(gate, str(demand.station)))
		path.append_array(road)
		path.append_array(_mall_approach(regions, town))
	return _truck_lane(regions, path)


static func _station_path(regions, from: String, to: String) -> PackedVector3Array:
	var cost := {from: 0.0}
	var came_from := {}
	var waiting := [from]
	while not waiting.is_empty():
		waiting.sort_custom(func(a: String, b: String) -> bool: return float(cost[a]) < float(cost[b]))
		var junction: String = waiting.pop_front()
		if junction == to:
			break
		for id: String in regions._roads:
			var ends := id.split("/")
			if not ends[0].ends_with("_station") or not ends[1].ends_with("_station") or "rail" in id:
				continue
			if junction not in ends:
				continue
			var next := ends[1] if junction == ends[0] else ends[0]
			var distance: float = cost[junction] + float(regions._lengths.get(id, INF))
			if distance < float(cost.get(next, INF)):
				cost[next] = distance
				came_from[next] = junction
				if not waiting.has(next):
					waiting.append(next)
	var route := PackedVector3Array()
	var stops: Array[String] = [to]
	while came_from.has(stops[0]):
		stops.push_front(str(came_from[stops[0]]))
	for i in range(1, stops.size()):
		route.append_array(regions.route(stops[i - 1], stops[i]))
	return route


static func _mall_approach(regions, town: String) -> PackedVector3Array:
	var plot: Dictionary = regions.malls.plot(town)
	if plot.is_empty():
		return PackedVector3Array()
	var position: Vector2 = regions._towns[town]
	var station: Vector3 = regions.stop(town + "_station")
	var dock: Vector3 = plot.approach
	var course := [Vector2(station.x, station.z)]
	if town == "brod":
		course.append_array([Vector2(8.8, 35.6), Vector2(9.2, 102.0), Vector2(9.2, 121.4),
			Vector2(14.15, 124.85), Vector2(21.35, 124.7)])
	else:
		# The passenger stop is on the footway. Start at its carriageway bay
		# and follow the service street around the music shop and club.
		course.clear()
		for offset: Vector2 in preload("res://world/towns/approaches.gd").DOCKS[town]:
			course.append(position + offset)
	course.append(Vector2(dock.x, dock.z))
	var points := PackedVector3Array()
	for i in range(1, course.size()):
		var start: Vector2 = course[i - 1]
		var end: Vector2 = course[i]
		var count := maxi(1, ceili(start.distance_to(end) / 5.0))
		for j in range(count):
			var p := start.lerp(end, float(j) / count)
			points.append(Vector3(p.x, regions.height_at(p.x, p.y) + .07, p.y))
	points.append(dock)
	return points


static func _truck_lane(regions, road: PackedVector3Array) -> Curve3D:
	var curve := Curve3D.new()
	curve.bake_interval = 1.15
	var points := PackedVector3Array()
	for at in road:
		if points.is_empty() or points[-1].distance_squared_to(at) > .08:
			points.append(at)
	if points.size() < 3:
		return curve
	for i in range(1, points.size()):
		if points[i - 1].distance_to(points[i]) > 28.0:
			return curve
	for i in points.size():
		var at := points[i]
		var previous := points[maxi(0, i - 1)]
		var following := points[mini(points.size() - 1, i + 1)]
		var direction := Vector2(following.x - previous.x, following.z - previous.z).normalized()
		var side := direction.orthogonal() * (1.28 if i > 0 and i < points.size() - 1 else .0)
		at += Vector3(side.x, 0, side.y)
		at.y = maxf(at.y, regions.height_at(at.x, at.z) + .05)
		var span := minf(at.distance_to(previous), at.distance_to(following)) * .26
		var tangent := (following - previous).normalized() * span
		curve.add_point(at, -tangent, tangent)
	return curve
