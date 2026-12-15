extends RefCounted

# Stops are edges of the *actual* transport network. Transfers between the
# railway station and the local bus are the only links travelled on foot.
const Atlas := preload("res://world/region_atlas.gd")
const Transit := preload("res://sim/transport.gd")
const TRANSFERS := {
	"brod_rail_station": "brod_station", "brod_station": "brod_rail_station",
	"zavodskoe_rail_station": "zavodskoe_station", "zavodskoe_station": "zavodskoe_rail_station",
}
const SHORT := {
	"brod_station": "Автостанция", "brod_sadovaya": "Садовая",
	"brod_market": "Рынок", "brod_pier": "Набережная",
	"brod_rail_station": "Платформа Брода", "zavodskoe_rail_station": "Заводское",
	"advokatura_pier": "Остров адвокатуры",
}
const POSTER_POINTS := {
	"poster_pole": Vector3(9.2, 0, 164.2), "poster_gate": Vector3(9.2, 0, 140),
	"poster_stop": Vector3(9.2, 0, 35.1),
}
# Entrances face south. Follow the bends of the service roads in both
# directions instead of sending pedestrians diagonally through the yard.
const GATE_BEND := {"brewery_west": -17., "brewery_east": -17., "brewery_plyos": 28.}
const RETURN_GATE := {"plotina_station": "brewery_west", "torfyanoe_station": "brewery_east",
	"plyos_station": "brewery_plyos"}

var world
var map
var game
var tickets: Transit
var edges := {}
var route_cost := {}
var walk_to := {}
var stops := {}
var _last_site := ""
var _last_foot := Vector3.INF
var _path := {}


func _init(region) -> void:
	world = region
	map = world.regions
	game = world.game
	tickets = world.friday.missions.transport
	for route: Dictionary in tickets.routes.values():
		for i in range(route.stops.size() - 1):
			var from: String = route.stops[i]
			stops[from] = map.stop(from)
			var legs: Dictionary = edges.get_or_add(from, {})
			for j in range(i + 1, route.stops.size()):
				if route.stops[j] != from:
					var duration := int(route.arrivals[j]) - int(route.departures[i])
					legs[str(route.stops[j])] = 23.0 + duration * .38
	for id: String in TRANSFERS:
		var other := str(TRANSFERS[id])
		edges[id][other] = stops[id].distance_to(stops[other]) / 3.8 + 9.0
	for goal: String in stops:
		_solve(goal)


func _solve(goal: String) -> void:
	var distances := {goal: 0.0}
	var to := {}
	var unvisited := stops.keys()
	while not unvisited.is_empty():
		var best := INF
		var hop := ""
		for id: String in unvisited:
			if float(distances.get(id, INF)) < best:
				hop = id
				best = float(distances[id])
		if hop == "":
			break
		unvisited.erase(hop)
		for id: String in unvisited:
			var cost := float(edges[id].get(hop, INF)) + best
			if cost < float(distances.get(id, INF)):
				distances[id] = cost
				to[id] = hop
	route_cost[goal] = distances
	walk_to[goal] = to


func name_of(stop: String) -> String:
	if SHORT.has(stop):
		return str(SHORT[stop])
	return str(world.friday.population.records.get(stop.trim_suffix("_station"), {}).get("name", stop))


func waypoint(id: String) -> Vector3:
	if id == "quay":
		return preload("res://core/serial_quay.gd").ORIGIN
	if id in ["fish_market", "town.yar.landmark"]:
		# The river marker is below the bluff. Use the level shoulder at
		# the head of the bridge, on the same bank as the station.
		return ground(map.stop("yar_station") + Vector3(5.35, 0, -10.5))
	if id.begins_with("banquet_"):
		return map.banquet_point(id.trim_prefix("banquet_"))
	if id.begins_with("town."):
		var parts := id.split(".")
		if parts[2] == "stop":
			# In Gorki the eastern end of the shelter has low clearance
			# on steeper maps. The western kerb has a clear walk both ways.
			var side := -4.2 if parts[1] == "gorki" else 4.2
			return ground(map.stop(parts[1] + "_station") + Vector3(side, 0, 2.6))
		return ground(map.point(parts[1], parts[2]) + Vector3(0, 0, 3.65))
	if POSTER_POINTS.has(id):
		return ground(POSTER_POINTS[id])
	match id:
		"island_landing":
			# The lawyer meets the charter passengers on the paved approach.
			# Independent consultations remain available at the inland office.
			return ground(map.stop("advokatura_pier") + Vector3(12., 0, -1.5))
		"family_door":
			return ground(world.friday.rooms.door("home") + Vector3(2.70, 0, 1.55))
		"platform":
			return ground(map.stop("zavodskoe_rail_station") + Vector3(-4.30, 0, 2.60))
		"bath_lobby":
			return ground(map.point("lipki") + Vector3(.35, 0, 3.5))
		"bath_bench":
			return ground(map.point("lipki", "neighbors") + Vector3(0, 0, 2.55))
		"garage_stop":
			return ground(map.stop("olkhovka_station") + Vector3(3.1, 0, 1.95))
	return world.point(id)


func ground(at: Vector3) -> Vector3:
	if at.is_finite():
		at.y = map.height_at(at.x, at.z)
	return at


func direct(scene: Dictionary) -> Dictionary:
	if scene.is_empty():
		return {}
	var at := waypoint(str(scene.site))
	if not at.is_finite():
		return {}
	return {"name": str(scene.name), "at": at}


func target_hop(scene: Dictionary, from: String) -> String:
	var goal := str(scene.get("stop", ""))
	if goal == "" or from == goal:
		return ""
	var hop := str(walk_to.get(goal, {}).get(from, ""))
	if hop == TRANSFERS.get(from, ""):
		return ""
	return hop


func reserved() -> Dictionary:
	return tickets.state.tickets.get("hero", {})


func _applies(trip: Dictionary, scene: Dictionary) -> bool:
	return trip.to == scene.stop or trip.to == target_hop(scene, str(trip.from))


func next_stop(scene: Dictionary, enabled: bool) -> Dictionary:
	if not enabled or scene.is_empty() or game.driving:
		return {}
	var goal := str(scene.get("stop", ""))
	if not stops.has(goal):
		return {}
	var position: Vector3 = game.player.global_position
	if not world.friday.room.is_empty():
		position = world.friday.rooms.door(world.friday.room)
	if tickets.state.riders.has("hero"):
		var drop := str(tickets.state.riders.hero.to)
		var prompt := "Выход" if int(tickets.state.riders.hero.arrive) <= world.friday.absolute_minute else "Доехать"
		return {"from": drop, "to": "", "name": prompt + " · " + name_of(drop), "at": stops[drop], "riding": true}
	var trip := reserved()
	if not trip.is_empty() and _applies(trip, scene):
		# A lift, a taxi or a walk can already have brought the passenger to
		# the requested town. Keep the ticket refundable without routing back.
		var start: Vector3 = stops[trip.from]
		if position.distance_to(start) < 450. and position.distance_to(stops[goal]) > 210.:
			return {"from": trip.from, "to": trip.to, "name": "Билет · " + name_of(trip.to),
				"at": start, "purchased": true}
	if _last_site == str(scene.site) and position.distance_squared_to(_last_foot) < 4.0:
		return _path
	_last_site = str(scene.site)
	_last_foot = position
	_path = {}
	var at := waypoint(_last_site)
	# Within the destination neighbourhood continue on foot.
	if position.distance_squared_to(at) < 450.0 * 450.0 or position.distance_to(stops[goal]) < 210.0:
		return {}
	var best := INF
	var start := ""
	var to := ""
	for id: String in stops:
		if id == goal or walk_to[goal].get(id, "") == TRANSFERS.get(id, ""):
			continue
		var walk := position.distance_to(stops[id])
		# Crossing the strait on foot is impossible.
		if (id == "advokatura_pier") != (Atlas.island_margin(Vector2(position.x, position.z)) > 0.0):
			continue
		var cost := walk / 3.8 + float(route_cost[goal].get(id, INF))
		if cost < best:
			start = id
			to = str(walk_to[goal].get(id, ""))
			best = cost
	if start == "" or to == "":
		return {}
	var vehicle := "Автобус"
	if start.ends_with("_rail_station"):
		vehicle = "Электричка"
	elif to.ends_with("_pier") and start.ends_with("_pier"):
		vehicle = "Паром"
	_path = {"from": start, "to": to, "name": "%s → %s" % [vehicle, name_of(to)], "at": stops[start]}
	return _path


func marker(scene: Dictionary, enabled: bool) -> Dictionary:
	var stop := next_stop(scene, enabled)
	if not game.driving and scene.get("public", false) and not stop.has("riding"):
		var gate := str(scene.site) if stop.is_empty() else str(RETURN_GATE.get(stop.from, ""))
		if GATE_BEND.has(gate):
			var here: Vector3 = game.player.global_position
			var door := waypoint(gate)
			var dx := float(GATE_BEND[gate])
			var bend := door + Vector3(dx, 0, .417)
			var going_in := stop.is_empty() and here.z < bend.z - 2. and here.distance_to(door) < 110.
			var going_out := not stop.is_empty() and (bend.x-here.x) * signf(dx) > 2. and here.distance_to(door) < 36.
			if going_in or going_out:
				return {"name": "Поворот у проходной", "at": ground(bend)}
	return direct(scene) if stop.is_empty() else stop


func instruction(scene: Dictionary, enabled: bool) -> String:
	var stop := next_stop(scene, enabled)
	if stop.is_empty():
		return ""
	if stop.has("riding"):
		return "%s · F" % stop.name
	if not reserved().is_empty() and not stop.get("purchased", false):
		return "Билет на другой рейс · сдать в J"
	return str(stop.name)


func text(scene: Dictionary, enabled: bool) -> String:
	var stop := next_stop(scene, enabled)
	if stop.has("riding"):
		return "Нажми F в пути, чтобы доехать. После прибытия ещё раз нажми F для выхода."
	var trip := reserved()
	if stop.has("purchased"):
		var exchange := int(trip.depart) < int(world.friday.absolute_minute)
		var action := "Рейс ушёл. Обменяй билет бесплатно." if exchange else "У кассы можно дождаться посадки."
		return "Билет «%s» → «%s». %s" % [name_of(stop.from), name_of(stop.to), action]
	if not trip.is_empty():
		return "Остался билет «%s» → «%s». Сдай его здесь, чтобы выбрать другой рейс." % [name_of(trip.from), name_of(trip.to)]
	if stop.is_empty():
		return ""
	var offer := tickets.next_trip(str(stop.from), str(stop.to), int(world.friday.absolute_minute))
	var label := "Иди к остановке «%s». Выбери ◆ до «%s»." % [name_of(stop.from), name_of(stop.to)]
	if offer.is_empty():
		return label
	var cost := tickets.fare("hero", offer)
	if cost > tickets.ledger.balance("hero"):
		return label + " Вместо платы можно отвезти почту."
	if cost == 0:
		return label + " Проезд уже оплачен."
	return label + " Билет %d ₽." % cost
