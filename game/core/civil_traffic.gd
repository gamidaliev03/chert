extends Node3D

const Duties := preload("res://sim/road_duties.gd")
const Routes := preload("res://world/civil_routes.gd")
const Vehicle := preload("res://vehicles/traffic/road_vehicle.gd")
const Transport := preload("res://sim/transport.gd")
const VISIBLE := 142.0
const REMOVE := 174.0
const SAFE_SPAWN := 32.0
const TRAFFIC_BUFFER := .9
const MAX_ACTIVE := 4
var fleet := {}
var _curves := {}
var _game
var _world
var _schedules: Transport
var _check := 0.
var _clock := -1.
var _tracks: Dictionary
var _sensor := BoxShape3D.new()
var _calls := {}
var event_lane := false
const COURSE := Rect2(1.2,11.5,15.4,213.)


func divert(closed: bool) -> void:
	if event_lane==closed:
		return
	event_lane=closed
	_check=.0
	if event_lane:
		for id in fleet.keys():
			var car:Vector3=fleet[id].body.position
			if _detour(car):
				_remove(id,true)


func _detour(pos:Vector3) -> bool:
	return event_lane and COURSE.has_point(Vector2(pos.x,pos.z))


func reset(game) -> void:
	event_lane=false
	for id in fleet.keys():
		_remove(id, false)
	_curves.clear()
	_calls.clear()
	_game = game
	_world = null
	_tracks = game.dinner.state.get_or_add("road_traffic", {})
	_schedules = Transport.new(game.dinner.state)
	_check = 0.
	_clock = -1.


func _physics_process(delta: float) -> void:
	if _game == null or _game.mode not in ["play","unpaid"]:
		return
	var story = _game.friday
	var landscape = story.region.regions if story.region != null else story.landscape
	if not is_instance_valid(landscape):
		return
	var now: float = story.absolute_minute if story.active else _game.minutes
	if not story.room.is_empty() or _game.visit_was_inside:
		for id in fleet.keys():
			_remove(id, true)
		_check = 0.
		_clock = now
		return
	if (
		not is_instance_valid(_world)
		or _world != landscape
		or (_clock >= 0 and absf(now - _clock) > 8.)
	):
		for id in fleet.keys():
			_remove(id, false)
		_curves.clear()
		_calls.clear()
		_world = landscape
		_check = 0.
	_clock = now
	var hero: Vector3 = _game.player.global_position
	_check -= delta
	if _check <= 0.:
		_check = .48
		_select(hero, now)
	for id: String in fleet.keys():
		_move(fleet[id], delta, hero)


func _remove(id: String, remember: bool) -> void:
	var run: Dictionary = fleet[id]
	if remember:
		_remember(id, run)
	var body: Vehicle = run.body
	fleet.erase(id)
	body.collision_layer = 0
	body.hide()
	if body.get_parent() == self:
		remove_child(body)
	body.queue_free()


func _remember(id: String, item: Dictionary) -> void:
	_tracks[id] = {
		"at": item.at,
		"speed": item.speed,
		"minute": _clock,
		"leg": item.leg,
		"stop": item.stop,
		"hold": item.hold
	}


func _select(hero: Vector3, now: float) -> void:
	var bus_ride := ""
	if _game.friday.region != null and _game.friday.region.transport != null:
		var t = _game.friday.region.transport
		if (
			t.vehicle_kind == "bus"
			and is_instance_valid(t.vehicle)
			and t.vehicle.get_meta("driver_id", "") == "brod.198"
		):
			bus_ride = "brod_loop"
	for id: String in Duties.RUNS:
		var run: Dictionary = Duties.RUNS[id]
		var possible: bool = _world._population.people.has(id) and Duties.on_shift(id, now)
		if run.kind == "bus" and bus_ride == "brod_loop":
			possible = false
		if fleet.has(id):
			var current: Dictionary = fleet[id]
			var at: Vector3 = current.body.global_position
			var far_away := hero.distance_squared_to(at) > REMOVE * REMOVE
			if (not possible or far_away) and not _visible_from_camera(at):
				_remove(id, true)
				continue
			_remember(id, current)
			continue
		if not possible or fleet.size() >= MAX_ACTIVE:
			continue
		var near := (
			Rect2(-390, -24, 450, 340)
			if run.town == "brod"
			else Rect2(_world._towns.lipki - Vector2(260, 260), Vector2(520, 520))
		)
		if run.kind == "bus":
			near = Rect2(-32, 24, 455, 1600)
		if not near.grow(VISIBLE).has_point(Vector2(hero.x, hero.z)):
			continue
		var path := _path(run, now)
		if path.is_empty():
			continue
		var curve: Curve3D = path.curve
		var length := curve.get_baked_length()
		if length < .5:
			continue
		var at := float(path.at)
		var speed := float(run.pace) * .8
		var previous: Dictionary = _tracks.get(id, {})
		var age := now - float(previous.get("minute", -20000))
		var recovered: bool = age >= 0 and age < 8 and previous.get("leg", "") == path.leg
		if recovered:
			at = float(previous.at) + age * float(previous.speed) / 1.6
			speed = float(previous.speed)
		at = clampf(at, 0., length) if run.kind == "bus" else fposmod(at, length)
		var point := curve.sample_baked(at)
		var d2 := point.distance_squared_to(hero)
		if (
			d2 > VISIBLE * VISIBLE
			or d2 < SAFE_SPAWN * SAFE_SPAWN
			or _detour(point)
			or _visible_from_camera(point)
			or not _spawn_clear(point, curve, at, run)
		):
			continue
		var body := Vehicle.new()
		body.name = "Road_" + id.replace(".", "_")
		var person: Dictionary = _world._population.people[id]
		body.build(id, run, str(person.name).get_slice(" ", 0) in _world._population.FEMALE)
		add_child(body)
		var travel: Dictionary = {
			"body": body,
			"curve": curve,
			"at": at,
			"leg": path.leg,
			"index": path.get("index", 0),
			"depart": path.get("depart", 0.),
			"base": path.get("base", 0.),
			"speed": speed,
			"sensor": 0.,
			"clearance": 36.,
			"halt": "",
			"hold": float(previous.get("hold", 0.)) if recovered else 0.,
			"stop": int(previous.get("stop", -1)) if recovered else -1,
			"calls": PackedFloat32Array()
		}
		if run.kind != "bus":
			if not _calls.has(run.line):
				_calls[run.line] = Routes.calls(run.line, curve)
			travel.calls = _calls[run.line]
		fleet[id] = travel
		_place(travel, at)


func _visible_from_camera(at: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or at.distance_squared_to(camera.global_position) > 350.0 * 350.0:
		return false
	# Check the roof and centre independently so a fence or turn cannot hide a visible cab.
	var space := get_world_3d().direct_space_state
	for height in [1.05, 1.95]:
		var target := at + Vector3.UP * float(height)
		if not camera.is_position_in_frustum(target):
			continue
		var ray := PhysicsRayQueryParameters3D.create(camera.global_position, target, 1)
		if space.intersect_ray(ray).is_empty():
			return true
	return false


func _path(run: Dictionary, now: float) -> Dictionary:
	if run.kind != "bus":
		if not _curves.has(run.line):
			_curves[run.line] = Routes.make(_world, run.line)
		return {
			"curve": _curves[run.line],
			"leg": run.line,
			"at": (fposmod(now, 1440.) - 480.) * float(run.pace) / 1.6 + float(run.offset)
		}
	var timetable: Dictionary = _schedules.routes.brod_loop
	var day := floorf(now / 1440.) * 1440.
	var local := now - day
	var base := -1.
	for start: int in timetable.starts:
		if start > local:
			break
		base = day + start
	if base < 0 or now - base > int(timetable.arrivals[-1]):
		return {}
	var i := 0
	while i + 1 < timetable.stops.size() - 1 and now >= base + float(timetable.departures[i + 1]):
		i += 1
	var p := _bus_path(i)
	var elapsed := now - base - float(timetable.departures[i])
	var duration := float(timetable.arrivals[i + 1]) - float(timetable.departures[i])
	var curve: Curve3D = p.curve
	p.at = curve.get_baked_length() * clampf(elapsed / maxf(1., duration), 0., 1.)
	p.base = base
	p.depart = base + float(timetable.departures[i])
	return p


func _bus_path(index: int) -> Dictionary:
	var schedule: Dictionary = _schedules.routes.brod_loop
	var leg: String = "brod_loop/" + str(index)
	if not _curves.has(leg):
		_curves[leg] = Routes.bus_leg(_world, schedule.stops[index], schedule.stops[index + 1])
	return {"curve": _curves[leg], "leg": leg, "index": index}


func _spawn_clear(pos: Vector3, curve: Curve3D, at: float, run: Dictionary) -> bool:
	var length := 6.45 if run.kind != "sedan" else 3.8
	var box := BoxShape3D.new()
	box.size = Vector3(2.08 if run.kind != "sedan" else 1.66, 1.15, length)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.transform = Transform3D(
		Basis.looking_at(_direction(curve, at), Vector3.UP), pos + Vector3.UP * 1.0
	)
	q.collision_mask = 7
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _direction(curve: Curve3D, at: float) -> Vector3:
	var length := curve.get_baked_length()
	var d := curve.sample_baked(minf(length, at + .4)) - curve.sample_baked(maxf(0., at - .4))
	return Vector3.FORWARD if d.length_squared() < .00001 else d.normalized()


func _place(item: Dictionary, at: float) -> void:
	var curve: Curve3D = item.curve
	var body: Vehicle = item.body
	body.transform = Transform3D(
		Basis.looking_at(_direction(curve, at), Vector3.UP), curve.sample_baked(at)
	)


func _move(item: Dictionary, delta: float, hero: Vector3) -> void:
	var body: Vehicle = item.body
	var curve: Curve3D = item.curve
	var length := curve.get_baked_length()
	var speed := float(item.speed)
	item.sensor -= delta
	if item.sensor <= 0.:
		item.sensor = .16 if hero.distance_squared_to(body.position) < 1800. else .28
		item.clearance = _gap(item)
	var target := minf(body.pace, sqrt(2. * 4.6 * maxf(0., float(item.clearance) - TRAFFIC_BUFFER)))
	if body.kind == "bus":
		target = minf(target, sqrt(2. * 4.2 * maxf(0., length - float(item.at))))
		if _clock < float(item.depart):
			target = 0.
	if event_lane:
		var closure:=_direction(curve,float(item.at))
		for m:float in [1.,3.,6.,9.,13.]:
			if _detour(body.position+closure*m):
				target=minf(target,sqrt(2.*4.5*maxf(0,m-3.)))
				break
	var remaining := INF
	if not item.calls.is_empty():
		if item.stop < 0:
			var best := INF
			for i in item.calls.size():
				var until := fposmod(float(item.calls[i]) - float(item.at), length)
				if until < best:
					best = until
					item.stop = i
		remaining = fposmod(float(item.calls[item.stop]) - float(item.at), length)
		if _clock < item.hold:
			item.halt = "delivery"
			target = 0.
		else:
			target = minf(target, sqrt(2. * 4.1 * remaining))
	var after := move_toward(speed, target, (8. if target < speed else 2.15) * delta)
	var old_at := float(item.at)
	var hop := minf(after * delta, maxf(0., float(item.clearance) - TRAFFIC_BUFFER))
	var docking := false
	if not item.calls.is_empty() and remaining <= maxf(.08, hop):
		docking = remaining <= float(item.clearance) - TRAFFIC_BUFFER
		if docking:
			hop = remaining
	var next := minf(length, old_at + hop) if body.kind == "bus" else fposmod(old_at + hop, length)
	if hop > 0.0 and (_detour(curve.sample_baked(next)) or not _can_occupy(body, curve, next)):
		item.halt = "queue"
		next = old_at
		hop = 0.
		after = 0.
		docking = false
	if docking:
		item.hold = _clock + (7. if body.kind == "bread" else 4.)
		item.stop = (int(item.stop) + 1) % item.calls.size()
		after = 0.
	if body.kind == "bus":
		next = minf(length, next)
		if length - next < .08:
			next = length
			after = 0.
			var route: Dictionary = _schedules.routes.brod_loop
			var ix := int(item.index) + 1
			if (
				ix < route.stops.size() - 1
				and _clock >= float(item.base) + float(route.departures[ix])
			):
				var follow := _bus_path(ix)
				item.curve = Routes.after_stop(_world, body.position, -body.basis.z, follow.curve)
				item.index = ix
				item.leg = follow.leg
				item.depart = float(item.base) + float(route.departures[ix])
				next = 0.
			elif (
				ix >= route.stops.size() - 1
				and _clock >= float(item.base) + float(route.arrivals[-1]) + 1.
			):
				# At the terminus the same driver waits in the bay for the next scheduled trip.
				for depart: int in route.starts:
					var base := floorf(_clock / 1440.) * 1440. + depart
					if base < float(item.base) + float(route.arrivals[-1]):
						continue
					var follow := _bus_path(0)
					item.curve = Routes.after_stop(
						_world, body.position, -body.basis.z, follow.curve
					)
					item.index = 0
					item.leg = follow.leg
					item.base = base
					item.depart = base
					next = 0.
					break
	else:
		next = fposmod(next, length)
	item.at = next
	item.speed = after
	item.clearance = maxf(0., float(item.clearance) - hop)
	_place(item, next)
	body.animate(hop, hero.distance_to(body.position), target < .4 or after < speed - .02)


func _can_occupy(body: Vehicle, curve: Curve3D, along: float) -> bool:
	var at := curve.sample_baked(along)
	var axis := _direction(curve, along)
	var forward := Vector2(axis.x, axis.z).normalized()
	for entry: Dictionary in fleet.values():
		var other: Vehicle = entry.body
		if other == body or at.distance_squared_to(other.position) > 8.0 * 8.0:
			continue
		var offset := other.position - at
		if absf(offset.y) > 1.7:
			continue
		var other_axis := -other.basis.z
		var other_forward := Vector2(other_axis.x, other_axis.z).normalized()
		if _footprints_touch(Vector2(offset.x, offset.z), body, forward, other, other_forward):
			return false
	return true


func _footprints_touch(
	offset: Vector2, first: Vehicle, forward: Vector2, second: Vehicle, other_forward: Vector2
) -> bool:
	var side := forward.orthogonal()
	var other_side := other_forward.orthogonal()
	for axis: Vector2 in [forward, side, other_forward, other_side]:
		var first_radius := absf(axis.dot(forward)) * first.length_m * .5 + absf(axis.dot(side)) * first.half_width
		var second_radius := (
			absf(axis.dot(other_forward)) * second.length_m * .5 + absf(axis.dot(other_side)) * second.half_width
		)
		if absf(axis.dot(offset)) >= first_radius + second_radius + .08:
			return false
	return true


func _gap(item: Dictionary) -> float:
	var body: Vehicle = item.body
	var forward: Vector3 = -body.basis.z
	var reach := maxf(
		7.5, 3. + float(item.speed) * 1.4 + float(item.speed) * float(item.speed) / 9.
	)
	var origin := body.position + forward * (body.length_m * .5 - .06) + Vector3.UP * .94
	var space := get_world_3d().direct_space_state
	_sensor.size = Vector3(body.half_width * 1.85, .9, .22)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _sensor
	q.transform = Transform3D(body.basis, origin)
	q.collision_mask = 7
	var excluded: Array[RID] = [body.get_rid()]
	# Curves already follow the terrain. At a crest a straight brake sensor otherwise sees the hill itself.
	var end := origin + forward * reach
	var start_tile := preload("res://world/region_terrain.gd").cell(Vector2(origin.x, origin.z))
	var end_tile := preload("res://world/region_terrain.gd").cell(Vector2(end.x, end.z))
	for cx in range(mini(start_tile.x, end_tile.x), maxi(start_tile.x, end_tile.x) + 1):
		for cz in range(mini(start_tile.y, end_tile.y), maxi(start_tile.y, end_tile.y) + 1):
			var tile: Node3D = _world._cells.get(Vector2i(cx, cz))
			if is_instance_valid(tile):
				for surface: NodePath in [^"GroundCollision", ^"RoadCollision"]:
					var ground := tile.get_node_or_null(surface) as StaticBody3D
					if ground != null:
						excluded.append(ground.get_rid())
	q.exclude = excluded
	var gap := reach
	item.halt = ""
	q.motion = Vector3.ZERO
	if not space.intersect_shape(q, 1).is_empty():
		item.halt = "obstacle"
		return 0.
	q.motion = forward * reach
	var hit := space.cast_motion(q)
	if hit.size() > 0 and hit[0] < 1.:
		gap = reach * hit[0]
		item.halt = "obstacle"
	var following := _following_gap(body, forward, reach)
	if following <= gap + .15 and following < reach:
		gap = minf(gap, following)
		item.halt = "queue"
	# Most NPCs use visual rigs without physics bodies. Only the nearby active roster is relevant.
	var walkers = _game.friday.street_people
	if is_instance_valid(walkers):
		for row in walkers.actors.values():
			var actor: Node3D = row.actor
			if not is_instance_valid(actor):
				continue
			var allowed := _pedestrian_gap(
				origin, forward, body.half_width, actor.global_position, reach
			)
			if allowed < gap:
				gap = allowed
				item.halt = "pedestrian"
	var region = _game.friday.region
	if region != null and region.transport != null:
		var transit = region.transport
		if transit.vehicle_kind == "bus" and is_instance_valid(transit.vehicle):
			var offset: Vector3 = transit.vehicle.position - body.position
			var other_axis: Vector3 = -transit.vehicle.global_basis.z
			var right: Vector3 = body.basis.x
			var along := forward.dot(offset)
			var across := absf(right.dot(offset))
			var span := (
				3.2 * absf(right.dot(other_axis))
				+ 1.1 * absf(right.dot(transit.vehicle.global_basis.x))
			)
			if along > 0. and across < span + body.half_width and absf(offset.y) < 2.65:
				var clear := maxf(
					0.,
					(
						along
						- body.length_m * .5
						- 3.2 * absf(forward.dot(other_axis))
						- 1.1 * absf(forward.dot(transit.vehicle.global_basis.x))
					)
				)
				if clear < gap:
					gap = clear
					item.halt = "bus"
	return gap


func _following_gap(body: Vehicle, forward: Vector3, reach: float) -> float:
	var gap := reach
	for row: Dictionary in fleet.values():
		var leader: Vehicle = row.body
		if leader == body or forward.dot(-leader.basis.z) < .85:
			continue
		var relative := leader.position - body.position
		var advance := forward.dot(relative)
		if advance <= 0.0 or absf(relative.y) > 1.45:
			continue
		if absf(body.basis.x.dot(relative)) > body.half_width + leader.half_width + .16:
			continue
		var centre_clearance := advance - (body.length_m + leader.length_m) * .5
		gap = minf(gap, maxf(0.0, centre_clearance))
	return gap


func _pedestrian_gap(
	origin: Vector3, fwd: Vector3, width: float, feet: Vector3, reach: float
) -> float:
	var relative := feet + Vector3.UP * .92 - origin
	var along := fwd.dot(relative)
	if along < -.3 or along > reach or absf(relative.y) > 1.65:
		return reach
	var across := absf(relative.dot(Vector3(-fwd.z, 0, fwd.x)))
	return maxf(0., along - .52) if across < width + .4 else reach


func report() -> Array:
	var rows: Array = []
	for id: String in fleet:
		var row: Dictionary = fleet[id]
		var body: Vehicle = row.body
		rows.append(
			{
				"id": id,
				"kind": body.kind,
				"at": [snappedf(body.position.x, .01), snappedf(body.position.z, .01)],
				"dir": [snappedf(-body.basis.z.x, .001), snappedf(-body.basis.z.z, .001)],
				"speed": snappedf(row.speed, .01),
				"halt": row.halt,
				"leg": row.leg
			}
		)
	return rows


func claim_ticket_bus(bus: Node3D, route: String) -> void:
	if route != "brod_loop" or bus.has_meta("driver_id"):
		return
	var id := "brod.198"
	if fleet.has(id):
		_remove(id, true)
	bus.set_meta("driver_id", id)
	var population = _game.friday.population
	var person: Dictionary = population.people[id]
	Vehicle.seat_driver(bus, id, str(person.name).get_slice(" ", 0) in population.FEMALE, true)


func taxi_gap(at: Vector3, forward: Vector3) -> float:
	var room := 40.
	for entry: Dictionary in fleet.values():
		var other: Vehicle = entry.body
		if at.distance_squared_to(other.position) > 2300.:
			continue
		var delta := other.position - at
		var side := Vector3(-forward.z, 0, forward.x)
		var across := absf(delta.dot(side))
		var other_axis: Vector3 = -other.global_basis.z
		var radius_side := (
			absf(side.dot(other_axis)) * other.length_m * .5
			+ absf(side.dot(other.global_basis.x)) * other.half_width
		)
		var radius_forward := (
			absf(forward.dot(other_axis)) * other.length_m * .5
			+ absf(forward.dot(other.global_basis.x)) * other.half_width
		)
		var along := delta.dot(forward)
		if along <= 0. or absf(delta.y) > 2.6 or across > radius_side + .90:
			continue
		room = minf(room, maxf(0., along - radius_forward - 2.45))
	return room


func witness_impact(driver_id: String) -> String:
	if driver_id.is_empty() or _game == null:
		return ""
	var pop = (
		_game.friday.population
		if _game.friday.active
		else preload("res://sim/population.gd").new(_game.dinner.state)
	)
	if pop == null or not pop.people.has(driver_id):
		return ""
	var person: Dictionary = pop.people[driver_id]
	var minute := int(_clock)
	var contact: Dictionary = _game.dinner.state.get_or_add("street_contacts", {}).get_or_add(
		driver_id, {"met": minute, "visits": 0, "last_help": -1}
	)
	var event_id: int = pop.observe(
		"road_collision", str(person.settlement), minute, [driver_id], {"driver": driver_id}
	)
	contact.road_bump = event_id
	var relation: Dictionary = _game.dinner.state.get_or_add("relations", {}).get_or_add(
		driver_id, {"trust": 0, "resentment": 0, "fear": 0, "obligation": 0}
	)
	relation.trust = int(relation.get("trust", 0)) - 1
	return str(person.name)
