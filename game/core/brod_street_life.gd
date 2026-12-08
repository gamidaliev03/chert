extends Node3D

const RuralKiosk := preload("res://sim/rural_kiosk.gd")
const RoadsideStories := preload("res://sim/roadside_stories.gd")
const Outings := preload("res://sim/resident_outings.gd")
const Reach := preload("res://core/interaction_reach.gd")
const Actor := preload("res://characters/street_skin.gd")
const KunisNight := preload("res://world/kunis_night.gd")
const IntercityContacts := preload("res://sim/intercity_contacts.gd")
const Clock := preload("res://sim/world_clock.gd")
const BROD_NEAR := 18
const CITY_NEAR := 12
const VILLAGE_NEAR := 4
const WALK_SPEED := 1.72
const PREFIX := "resident:"
const DISTANCE := 65.0
const VISIBLE_ENTRY_DISTANCE := 28.0
# [origin, destination, sidewalk endpoints]. The central carriageway is at x=9.2.
const BROD := [
	["двора на Садовой", "подстанции скорой", Vector2(.8, 214), Vector2(.8, 145)],
	["аптеки", "остановки на Садовой", Vector2(16.1, 211), Vector2(16.1, 164)],
	["подстанции", "Дома быта", Vector2(1.2, 149), Vector2(1.2, 93)],
	["аптеки", "рынка", Vector2(15.4, 137), Vector2(15.4, 61)],
	["хлебного", "остановки у кафе", Vector2(.45, 64), Vector2(.45, 33)],
	["Дома быта", "хлебного", Vector2(1.55, 96), Vector2(1.55, 53)],
	["остановки", "поворота к рынку", Vector2(15.3, 34), Vector2(15.3, 65)],
	["подъезда на Садовой", "двора за аптекой", Vector2(1.4, 212), Vector2(1.4, 170)],
]
const BROD_STOPS_AND_SHOPS := [
	["магазинного крыльца", "остановки у рынка", [Vector2(16.65, 78.0), Vector2(16.65, 62.2), Vector2(19.5, 62.2)], "stop"],
	["входа в рынок", "столов у ТЦ", [Vector2(17.7, 64.64), Vector2(25.0, 64.64), Vector2(33.0, 64.64)], "shop"],
	["ларьков", "перехода у хлебного", [Vector2(1.2, 60.15), Vector2(-4.4, 60.15), Vector2(-8.9, 60.15)], "shop"],
	["Дома быта", "скамеек на тротуаре", [Vector2(-4.2, 98.2), Vector2(.95, 98.2), Vector2(.95, 105.4)], "shop"],
	["Садовой", "остановки", [Vector2(17.25, 178.0), Vector2(17.25, 165.1), Vector2(16.0, 159.0)], "stop"],
	["подъездов", "аптеки", [Vector2(16.15, 172.0), Vector2(16.15, 149.0), Vector2(20.1, 143.5)], "shop"],
	["остановки у кафе", "автостанции", [Vector2(.90, 24.0), Vector2(.90, 35.2), Vector2(.90, 45.4)], "stop"],
	["торгового ряда", "поворота на остановку", [Vector2(15.75, 56.5), Vector2(15.75, 62.0), Vector2(16.05, 70.7)], "stop"],
	["перекрёстка у ТЦ", "рынка", [Vector2(18.00, 77.3), Vector2(17.4, 69.6), Vector2(19.0, 65.2)], "shop"],
]
const BROD_OLD_COURTS := [
	["старых гаражей", "мастерской", [Vector2(-113, 151.4), Vector2(-85, 151.4), Vector2(-53, 151.4)], "shop"],
	["кирпичного двора", "углового магазина", [Vector2(-109, 140.7), Vector2(-83, 140.7), Vector2(-54, 140.7)], "shop"],
	["дальнего подъезда", "городского перекрёстка", [Vector2(-53.2, 55.0), Vector2(-53.2, 87.0), Vector2(-53.2, 139.0)], "sidewalk"],
	["углового магазина", "двора на бульваре", [Vector2(-72.0, 219.15), Vector2(-93.0, 219.15), Vector2(-113.0, 219.15)], "sidewalk"],
	["старой улицы", "площади", [Vector2(-53.15, 154.0), Vector2(-53.15, 181.0), Vector2(-53.15, 208.0)], "sidewalk"],
]
const TINTS := [Color("#fff3dc"), Color("#cadabd"), Color("#c1d5e9"), Color("#e1bfc0"), Color.WHITE]

var game
var friday
var world
var actors := {}
var routes := {}
var area := ""
var reconsider := 0.0
var memories: Dictionary
var contacts: IntercityContacts
var _talk_sample := 0.0
var _searched_at := Vector3.INF
var _initial_arrival := true
var _qa_sample := 0.0
var _qa_samples := 0


func setup(owner_game, story) -> void:
	game = owner_game
	friday = story
	memories = game.dinner.state.get_or_add("street_contacts", {})
	contacts = IntercityContacts.new(game.dinner.state, friday.population)


func advance(delta: float, landscape) -> void:
	if not friday.room.is_empty() or game.visit_was_inside or not is_instance_valid(landscape):
		if not actors.is_empty():
			clear_people()
		_initial_arrival = true
		_publish_street_count(delta)
		return
	world = landscape
	var player_at: Vector3 = game.player.global_position
	reconsider -= delta
	if reconsider <= 0.0 or player_at.distance_squared_to(_searched_at) > 144.0:
		reconsider = .9
		var jumped := player_at.distance_squared_to(_searched_at) > 36.0 * 36.0
		_searched_at = player_at
		_initial_arrival = _initial_arrival or jumped
		var next := _district(player_at)
		if next != area or (not next.is_empty() and routes.is_empty()):
			area = next
			routes = _walkways(next)
		_select(player_at)
		if not routes.is_empty():
			_initial_arrival = false
	for id in actors:
		if friday.conflict != null and friday.conflict.covers(id):
			continue
		var item: Dictionary = actors[id]
		var now := float(friday.absolute_minute)
		# Small movements continue between the inexpensive roster updates.
		var fraction := clampf(item.progress + (now - item.sampled) * item.rate, 0.0, 1.0)
		var path: Curve3D = item.path
		var length := path.get_baked_length()
		var distance := fraction * length
		var at := path.sample_baked(distance)
		var actor: Node3D = item.actor
		if preload("res://core/street_attention.gd").pauses(actor, game.player, str(id), now, item.kind == "patrol", delta):
			continue
		var previous := actor.position
		actor.call("step_on_foot", at, WALK_SPEED * delta)
		var actual := actor.position - previous
		var distance_moved := actual.length()
		if distance_moved > .003 and actor.position.distance_squared_to(player_at) < 18.0 * 18.0:
			var proposed := actor.position
			var query := PhysicsRayQueryParameters3D.create(proposed + Vector3.UP * .42, proposed - Vector3.UP * .60, 1)
			var floor_hit := get_world_3d().direct_space_state.intersect_ray(query)
			if not floor_hit.is_empty() and floor_hit.normal.y > .7:
				actor.position.y = float(floor_hit.position.y) + .013
		if distance_moved > .001:
			actor.rotation.y = lerp_angle(actor.rotation.y, atan2(-actual.x, -actual.z), minf(1, delta * 12))
		actor.call("walk_at", minf(WALK_SPEED, distance_moved / maxf(.001, delta)), player_at.distance_squared_to(at), delta)
	_talk_sample -= delta
	if _talk_sample <= 0.0:
		_talk_sample = 1.0
		_resident_meetings()
	_publish_street_count(delta)


func _resident_meetings() -> void:
	var ids: Array = actors.keys()
	var now := int(friday.absolute_minute)
	var changed := false
	for left in range(ids.size() - 1):
		var first: Node3D = actors[ids[left]].actor
		for right in range(left + 1, ids.size()):
			var second: Node3D = actors[ids[right]].actor
			if (first.global_position.distance_squared_to(second.global_position) <= 2.8 * 2.8
				and Reach.clear(get_world_3d(), first.global_position, second.global_position)):
				changed = contacts.exchange(str(ids[left]), str(ids[right]), area, now) or changed
	if changed:
		game._save()


func clear_people() -> void:
	for item: Dictionary in actors.values():
		var actor: Node3D = item.actor
		actor.hide()
		actor.queue_free()
	actors.clear()


func _district(at: Vector3) -> String:
	if at.distance_squared_to(world.site("kunis_night")) < 98.0 * 98.0:
		return "bereg_night"
	if Vector2(at.x, at.z).distance_to(Vector2(-156, 151.65)) < 80:
		return "brod_artel"
	if Vector2(at.x, at.z).distance_to(Vector2(-311, 274.45)) < 80:
		return "brod_foundry"
	if absf(at.x) <= 48.0 and at.z >= -16.0 and at.z <= 262.0:
		return "brod"
	if at.x >= -357.0 and at.x <= -48.0 and at.z >= 34.0 and at.z <= 286.0:
		if at.x <= -267.0:
			return "brod_foundry"
		if at.x <= -122.0:
			return "brod_artel"
		return "brod_old_courts"
	for id: String in friday.population.records:
		if at.distance_squared_to(world.stop(id + "_station")) < 105.0 * 105.0:
			return id
	for item in friday.population.FOREST:
		var id := str(item[0])
		if at.distance_squared_to(world.home("forest." + id)) < 50.0 * 50.0:
			return "forest." + id
	return ""


func _walkways(town: String) -> Dictionary:
	var paths := {}
	if town.is_empty():
		return paths
	if town == "bereg_night":
		var walks := KunisNight.walks()
		_bake(paths, 0, "городской набережной", "касс вечернего квартала", Array(walks[0]))
		_bake(paths, 1, "проулка у винной", "пирса", Array(walks[1]))
		return paths
	if town in ["brod_artel", "brod_foundry"]:
		if town == "brod_artel":
			_bake(
				paths,
				0,
				"Артельного двора",
				"ателье",
				[
					Vector2(-182, 151.65),
					Vector2(-165, 151.65),
					Vector2(-148, 151.65),
					Vector2(-130, 151.65)
				]
			)
		else:
			_bake(
				paths,
				0,
				"Литейных мастерских",
				"табельной",
				[
					Vector2(-340, 274.45),
					Vector2(-320, 274.45),
					Vector2(-300, 274.45),
					Vector2(-281, 274.45)
				]
			)
			_employer_path(paths, "brod")
		return paths
	if town == "brod":
		for i in BROD.size():
			var route: Array = BROD[i]
			var side := Vector2(.98, 0)
			_bake(paths, i * 2, route[0], route[1], [route[2] - side, route[3] - side])
			_bake(paths, i * 2 + 1, route[0], route[1], [route[2] + side, route[3] + side])
		for i in BROD_STOPS_AND_SHOPS.size():
			var route: Array = BROD_STOPS_AND_SHOPS[i]
			_bake(paths, BROD.size() * 2 + i, route[0], route[1], route[2], route[3])
		return paths
	if town == "brod_old_courts":
		for i in BROD_OLD_COURTS.size():
			var route: Array = BROD_OLD_COURTS[i]
			_bake(paths, i, route[0], route[1], route[2], route[3])
		return paths
	if town.begins_with("forest."):
		var at: Vector3 = world.home(town)
		var id: String = town.trim_prefix("forest.")
		var near_town: String = world.FOREST_SITES[id][0]
		var station: Vector3 = world.stop(near_town + "_station")
		var forest_home := Vector2(at.x, at.z - 3.05)
		var town_center := Vector2(station.x - 4.6, station.z - 4.9)
		if near_town == "brod":
			town_center = Vector2.ZERO
		var junction := town_center.lerp(forest_home, .53) + Vector2(-7, 8)
		var entrance := forest_home + Vector2(0, 3.4)
		var along := entrance.direction_to(junction)
		_bake(
			paths, 0, "калитки", "лесной тропы", [entrance + along * 1.1, entrance + along * 31.0]
		)
		return paths
	# The same surveyed junction and bends as the two pedestrian tracks in Regions._town_grid.
	var station: Vector3 = world.stop(town + "_station")
	var base := Vector2(station.x - 4.6, station.z - 4.9)
	var fork := base + Vector2(3.8, 3.7)
	var arms := [Vector2(-29, 17), Vector2(38, 17), Vector2(-18, -21), Vector2(30, -19)]
	var labels := ["жилой улицы", "магазинного двора", "районного ориентира", "дальнего ряда"]
	for i in arms.size():
		var end: Vector2 = base + arms[i]
		var across := end.direction_to(fork).orthogonal() * .64
		_bake(paths, i, labels[i], "остановки", [end + across, fork + across])
	_employer_path(paths, town)
	return paths


func _employer_path(paths: Dictionary, town: String) -> void:
	var entry: Vector3 = world.site("employer_" + town)
	if not entry.is_finite():
		return
	var end := Vector2(entry.x, entry.z)
	var middle := end + Vector2(0, 8)
	var start := middle + Vector2(11, 0)
	if town == "brod":
		middle = end + Vector2(-12, 0)
		start = end + Vector2(-26, 0)
	_bake(paths, -1, "рабочей улицы", "проходной", [start, middle, end])


func _bake(
	paths: Dictionary, index: int, origin: String, destination: String, points: Array, flow := "sidewalk"
) -> void:
	# Keep a continuous, physically clear portion. Loaded scenery, hills, and close street
	# furniture can differ by lot. Sampling both shoulders prevents body-width clipping.
	var best := PackedVector3Array()
	var section := PackedVector3Array()
	for leg in range(1, points.size()):
		var a: Vector2 = points[leg - 1]
		var b: Vector2 = points[leg]
		var amount := maxi(1, ceili(a.distance_to(b) / 2.0))
		var side := a.direction_to(b).orthogonal() * .29
		var margin := Vector3(side.x, 0, side.y)
		for n in range(0 if leg == 1 else 1, amount + 1):
			var p := a.lerp(b, float(n) / amount)
			var estimate: float = world.height_at(p.x, p.y)
			var pos := Vector3(p.x, estimate, p.y)
			var query := PhysicsRayQueryParameters3D.create(
				pos + Vector3.UP * .75, pos - Vector3.UP * 1.05, 1
			)
			var hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(query)
			var clear: bool = (
				not hit.is_empty() and hit.normal.y >= cos(game.player.floor_max_angle)
			)
			if clear:
				pos.y = hit.position.y + .013
				if not section.is_empty():
					var last := section[-1]
					var horizontal := Vector2(pos.x - last.x, pos.z - last.z).length()
					clear = (
						absf(pos.y - last.y) <= horizontal * tan(game.player.floor_max_angle) + .02
						and Reach.clear(game.get_world_3d(), last + margin, pos + margin)
						and Reach.clear(game.get_world_3d(), last - margin, pos - margin)
					)
			if not clear:
				if section.size() > best.size():
					best = section
				section = PackedVector3Array()
			else:
				section.append(pos)
	if section.size() > best.size():
		best = section
	if best.size() < 4:
		return
	var curve := Curve3D.new()
	for p in best:
		curve.add_point(p)
	paths[index] = {"path": curve, "origin": origin, "destination": destination, "flow": flow}


func _in_view(feet: Vector3) -> bool:
	if not game.camera.is_inside_tree():
		return false
	var center := feet + Vector3.UP * .95
	if not game.camera.is_position_in_frustum(center):
		return false
	var eye: Vector3 = game.camera.global_position
	var ray := PhysicsRayQueryParameters3D.create(eye, center.move_toward(eye, .20), 1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _protected(at: Vector3, pos: Vector3) -> bool:
	return at.distance_squared_to(pos) < 7.0 * 7.0 or (at.distance_squared_to(pos) < 90.0 * 90.0 and _in_view(pos))


func _select(at: Vector3) -> void:
	if routes.is_empty():
		for id: String in actors.keys():
			if not _protected(at, actors[id].actor.position) and not friday.conflict.covers(id):
				withdraw([id])
		return
	var available: Array = (
		[area.trim_prefix("forest.")]
		if area.begins_with("forest.")
		else friday.population.records[area.trim_suffix("_night") if area == "bereg_night"
			else ("brod" if area.begins_with("brod_") else area)].residents
	)
	var lanes: Array = routes.keys()
	lanes.erase(-1)
	if lanes.is_empty():
		return
	var local_lanes := {}
	for key in lanes:
		var flow: String = routes[key].flow
		var family: Array = local_lanes.get_or_add(flow, [])
		family.append(key)
	var choices := []
	var now := float(friday.absolute_minute)
	for id: String in available:
		if friday.region != null and friday.region.lavatory != null and friday.region.lavatory.booked(id):
			continue
		if id == "bereg.199" and friday.region != null and friday.region.mayor_street != null and friday.region.mayor_street.on_shift():
			continue
		if friday.region != null and friday.region.malls != null and friday.region.malls.booked(id):
			continue
		if not friday.population.running_venue(id, int(now)).is_empty():
			continue
		if friday.conflict != null and friday.conflict.covers(id):
			continue
		if friday.region != null and friday.region.pursuit != null and friday.region.pursuit.cast.has(id):
			continue
		if friday.region != null and friday.region.trade != null and id == friday.region.trade.clerk_id:
			continue
		var person: Dictionary = friday.population.current_profile(id)
		if str(person.settlement) == "brod":
			# Each resident belongs to one district even while the player changes cells.
			var subdistrict := absi(id.hash()) % 6
			var assigned: String = ["brod_artel", "brod_foundry", "brod_old_courts", "brod", "brod", "brod"][subdistrict]
			if person.get("patrol", false):
				assigned = "brod"
			elif person.has("employer"):
				assigned = "brod_foundry"
			if assigned != area:
				continue
		if not RuralKiosk.reservation(game.dinner.state,id,int(now)).is_empty():
			continue
		if not RoadsideStories.reservation(game.dinner.state,id,int(now)).is_empty():
			continue
		var trip := Outings.at(person, now)
		if trip.is_empty():
			continue
		var lane_index := int(trip.lane)
		if area == "brod":
			lane_index = lane_index * 2 + posmod(absi(id.hash()) / 13, 2)
		var flow := "sidewalk"
		if trip.kind == "bus" or (trip.kind == "visit" and lane_index % 4 == 0):
			flow = "stop"
		elif trip.kind in ["market", "work_errand"] or (trip.kind == "visit" and lane_index % 4 in [1, 2]):
			flow = "shop"
		var relevant: Array = local_lanes.get(flow, lanes)
		var lane: Dictionary = routes[relevant[lane_index % relevant.size()]]
		var commute := (
			person.has("employer") and str(trip.kind) in ["to_work", "off_shift"] and routes.has(-1)
		)
		if commute:
			lane = routes[-1]
			trip.reverse = trip.kind == "off_shift"
		var path: Curve3D = lane.path
		var fraction := 1.0 - float(trip.progress) if trip.reverse else float(trip.progress)
		var pos := path.sample_baked(path.get_baked_length() * fraction)
		var distance := at.distance_squared_to(pos)
		if distance > DISTANCE * DISTANCE:
			continue
		var factor := -1.0 if trip.reverse else 1.0
		var in_frame: bool = game.camera.is_position_in_frustum(pos + Vector3.UP)
		var info := {
			"id": id,
			"at": pos,
			"path": path,
			"progress": fraction,
			"reverse": trip.reverse,
			"sampled": now,
			"rate": factor * float(trip.rate),
			"rank": distance - (180.0 if trip.kind == "patrol" else 0.0) - (36.0 if actors.has(id) else 0.0) - (150.0 if commute else 0.0) - (165.0 if in_frame else 0.0),
			"kind": trip.kind,
			"flow": lane.flow,
			"destination": lane.origin if trip.reverse else lane.destination
		}
		choices.append(info)
	choices.sort_custom(func(a, b): return a.rank < b.rank)
	var keep := {}
	var surroundings: Array[Vector3] = []
	for id: String in actors:
		var old: Dictionary = actors[id]
		var current: Vector3 = old.actor.position
		if _protected(at, current) or friday.conflict.covers(id):
			keep[id] = old
			surroundings.append(current)
	var desired := _local_budget()
	for item: Dictionary in choices:
		var old: Dictionary = actors.get(item.id, {})
		if keep.has(item.id):
			# Do not snap a visible person to another trip when their shift changes.
			if old.path == item.path and old.actor.position.distance_squared_to(item.at) < 2.25:
				item.actor = old.actor
				keep[item.id] = item
			continue
		if keep.size() >= desired:
			continue
		if surroundings.any(func(p: Vector3): return p.distance_squared_to(item.at) < 1.6):
			continue
		var distance := at.distance_squared_to(item.at)
		if distance < 1.45:
			continue
		if not _initial_arrival and distance < VISIBLE_ENTRY_DISTANCE * VISIBLE_ENTRY_DISTANCE and _protected(at, item.at):
			continue
		item.actor = old.get("actor")
		if not is_instance_valid(item.actor):
			item.actor = create_resident(friday.population.people[item.id])
			item.actor.call("set_person_solid", true)
		item.actor.position = item.at
		keep[item.id] = item
		surroundings.append(item.at)
	for id: String in actors.keys():
		if not keep.has(id):
			withdraw([id])
	actors = keep


func _local_budget() -> int:
	if area.begins_with("forest."):
		return 1
	if area in ["brod", "brod_old_courts", "bereg_night"]:
		return BROD_NEAR
	if area in ["brod_artel", "brod_foundry"]:
		return CITY_NEAR
	return CITY_NEAR if friday.population.records.get(area, {}).get("city", false) else VILLAGE_NEAR


func _publish_street_count(delta: float) -> void:
	if not OS.has_feature("web") or not game.qa:
		return
	_qa_sample -= delta
	if _qa_sample > 0.0:
		return
	_qa_sample = .55
	_qa_samples += 1
	var flows := {}
	var visible_residents := 0
	for item: Dictionary in actors.values():
		var actor: Node3D = item.actor
		if actor.is_visible_in_tree() and _in_view(actor.global_position):
			visible_residents += 1
			var flow := str(item.get("flow", "sidewalk"))
			flows[flow] = int(flows.get(flow, 0)) + 1
	var report := {"samples": _qa_samples, "area": area, "spawned": actors.size(),
		"visible": visible_residents, "flows": flows}
	JavaScriptBridge.eval("window.chertStreetQA = " + JSON.stringify(report))


func take_actor(id: String) -> Node3D:
	var item: Dictionary = actors.get(id, {})
	actors.erase(id)
	return item.get("actor")


func release_walker(id: String, actor: Node3D, toward: Vector3) -> void:
	var start := actor.global_position
	var end := start.move_toward(toward, 47.0)
	var best := INF
	for lane: Dictionary in routes.values():
		var street: Curve3D = lane.path
		var t := street.get_closest_offset(start)
		var street_at := street.sample_baked(t)
		var dist := start.distance_squared_to(street_at)
		if dist >= best:
			continue
		best = dist
		var first := street.sample_baked(0)
		var last := street.sample_baked(street.get_baked_length())
		end = last if first.distance_squared_to(start) < last.distance_squared_to(start) else first
	var path := Curve3D.new()
	path.add_point(start)
	path.add_point(end)
	actor.reparent(self, true)
	actors[id] = {"id":id, "actor":actor, "path":path, "progress":0.0,
		"rate":WALK_SPEED / maxf(1.0, path.get_baked_length()) / Clock.GAME_MINUTES_PER_SECOND, "sampled":float(friday.absolute_minute),
		"reverse":false, "kind":"off_shift", "destination":"домой"}


func withdraw(people: Array) -> void:
	for id: String in people:
		if actors.has(id):
			actors[id].actor.hide()
			actors[id].actor.queue_free()
			actors.erase(id)


func create_resident(person: Dictionary) -> Node3D:
	var id: String = person.id
	var seed_value := absi(id.hash())
	var first := str(person.name).get_slice(" ", 0)
	var is_woman: bool = (
		first in friday.population.FEMALE or first in ["Галина", "Мария", "Варвара"]
	)
	var models := (
		["valentina", "olya", "lida"] if is_woman else ["timur", "mikhail", "boss", "sanya"]
	)
	var body = Actor.new()
	body.name = "Resident_" + id.replace(".", "_")
	body.set_meta("resident_id", id)
	add_child(body)
	body.add_to_group("conflict_residents")
	body.setup(models[seed_value % models.size()])
	body.scale = Vector3.ONE * (.93 + float(seed_value % 14) * .01)
	var officer: bool = friday.population.current_profile(id).get("patrol", false)
	var chest := body.find_children("Mesh_Chest*", "MeshInstance3D", true, false)
	if not chest.is_empty():
		var mat: Material = chest[0].get_active_material(0)
		if mat is StandardMaterial3D:
			var coat: StandardMaterial3D = mat.duplicate()
			coat.albedo_color = Color("#293852") if officer else coat.albedo_color * TINTS[(seed_value / 7) % TINTS.size()]
			for part in ["Mesh_Chest*", "Mesh_Shoulder*"]:
				for mesh in body.find_children(part, "MeshInstance3D", true, false):
					mesh.set_surface_override_material(0, coat)
	if officer:
		var patch := Label3D.new()
		patch.text = "ПОЛИЦИЯ"
		patch.font_size = 30
		patch.pixel_size = .00165
		patch.outline_size = 5
		patch.modulate = Color("#dce3d6")
		body.add_child(patch)
		patch.position = Vector3(0, 1.40, .181)
		body.hold("phone")
	elif seed_value % 3 == 0:
		body.hold("receipt")
	elif seed_value % 3 == 1:
		body.hold("phone")
	elif seed_value % 2 == 0:
		body.hold("parcel")
	body.batch_street_rig()
	body.set_person_solid(true)
	return body


func near() -> String:
	var pos: Vector3 = game.player.global_position
	var best := 2.05 * 2.05
	var result := ""
	for id in actors:
		var body: Node3D = actors[id].actor
		var at := body.global_position
		var dist := at.distance_squared_to(pos)
		if (
			dist < best
			and body.is_visible_in_tree()
			and game.camera.is_position_in_frustum(at + Vector3.UP * 1.3)
			and Reach.clear(game.get_world_3d(), pos, at)
		):
			best = dist
			result = PREFIX + str(id)
	return result


func prompt(key: String) -> String:
	var id := key.trim_prefix(PREFIX)
	if not actors.has(id):
		return ""
	return "E   ·   Поговорить: %s" % str(friday.population.current_profile(id).name)


func talk(key: String) -> bool:
	if key != near():
		return false
	var id := key.trim_prefix(PREFIX)
	var person: Dictionary = friday.population.current_profile(id)
	var trip: Dictionary = actors[id]
	friday.campaign.ledger.state.wallets.get_or_add(id, int(person.wallet))
	var now := int(friday.absolute_minute)
	var introduced := contacts.introduce(id, area, now)
	if introduced:
		friday.campaign.apply("meet", id)
	var memory: Dictionary = memories[id]
	var greeting := contacts.visit_line(id, introduced, now)
	var contact: String = person.acquaintances[0] if not person.acquaintances.is_empty() else ""
	var kin := str(friday.population.people.get(contact, {}).get("name", "сосед"))
	var work := str(person.job)
	var line := ""
	match str(trip.kind):
		"patrol":
			line = "Я на обходе. Дойду до %s, сверюсь с дежурной частью и пойду обратно." % trip.destination
		"to_work":
			line = "Тороплюсь на смену. Моё место работы — %s." % work
		"off_shift":
			line = "Смена закончилась. Завтра обратно. Место работы — %s." % work
		"work_errand":
			line = "С работы отпустили ненадолго. В журнале записано, откуда послали: %s." % work
		"visit":
			line = "Сегодня встречаемся. В телефоне записано: %s." % kin
		"forest":
			line = str(person.past)
		"market":
			line = "За покупками. Список на обороте вчерашнего чека."
		_:
			line = "До автобуса ещё успеваю. Если он опять раньше не ушёл."
	line += " Дойду до %s." % trip.destination
	var local := contacts.local_line(str(person.settlement))
	if introduced and not local.is_empty():
		line += " " + local
	if memory.has("road_bump"):
		greeting = "Знакомая куртка. Бампер-то мой помнишь?"
		line += " С ремонтом пришлось возиться после нашей встречи на дороге."
	if memory.has("kiosk_wage"):
		var wage: Dictionary = game.dinner.state.contracts.get(memory.kiosk_wage,{})
		greeting = "Ты мою смену в киоске помнишь? Я свою помню. Впереди денег больше не даю." if wage.get("closed","").is_empty() else "Деньги за ту смену вернул. А как касса у тебя вдруг опустела, я тоже запомнил."
	if memory.get("roadside_word", "")=="done":
		line += " Про тот случай у дороги помню. Ты тогда выручил."
	elif memory.get("roadside_word", "")=="broken":
		greeting = "Привет. Мы у дороги договаривались, а ты так и не вернулся."
	var rows := []
	if int(memory.last_help) != floori(float(friday.absolute_minute) / 1440.0):
		var bus: bool = trip.kind in ["bus", "to_work", "off_shift"]
		rows.append(
			[
				"Помочь с проездом · 40 ₽" if bus else "Дать телефон для короткого звонка",
				_help.bind(id, bus, kin)
			]
		)
	else:
		line += " За сегодняшнюю помощь спасибо."
	var owed := _debt(id)
	if not owed.is_empty():
		line += (
			" И про мои %d ₽ помнишь? Договаривались до %s."
			% [owed.amount, friday._deadline(owed.due)]
		)
		rows.append(
			["Вернуть %d ₽ лично" % owed.amount, _repay.bind(id, owed.id, int(owed.amount))]
		)
	else:
		rows.append(["Попросить 500 ₽ на два дня", _borrow.bind(id)])
	rows.append(["Спросить, чем живёт", _story.bind(id)])
	rows.append(["До встречи", game._close])
	if friday.conflict != null and not bool(memory.get("fought", false)):
		rows.append(["Спровоцировать ссору", _start_conflict.bind(id)])
	if friday.campaign.reputation.denied_greeting(person.settlement,id):
		greeting = "В ответ на «здорово» он отворачивается. Историю с местной кассой здесь ещё помнят."
	if bool(memory.get("fought", false)) or (friday.conflict != null and friday.conflict.state.get("remembered_by", {}).has(id)):
		greeting = "Я помню, как мы разговаривали в прошлый раз. Держись подальше."
	var voice := _local_voice(id)
	var response := ""
	var pose := ""
	if bool(memory.get("fought", false)) or (friday.conflict != null and friday.conflict.state.get("remembered_by", {}).has(id)):
		response = "anger"
		pose = "guard"
	elif friday.hygiene.refuses_credit():
		response = "scent"
		pose = "recoil_scent"
		line = "От него до тебя уже два шага. «Поговорим в другой раз»."
	elif float(friday.hygiene.body.intoxication) >= 45.0:
		response = "drunk"
		line = "Он замечает, что тебя качает. «Присядь. Разговаривать будем спокойно»."
	elif int(game.dinner.state.get("relations", {}).get(id, {}).get("trust", 0)) >= 3 and owed.is_empty():
		response = "kind"
		pose = "wave"
	if not pose.is_empty():
		trip.actor.call("gesture", pose)
		trip.actor.call("pose", 0.0, false, .13)
	if not response.is_empty():
		game.sound.speak("neighbor_%s_%s" % [response, voice])
	elif not friday.campaign.reputation.denied_greeting(person.settlement, id):
		var cue := str({"to_work":"work", "work_errand":"work", "off_shift":"home", "visit":"visit"}.get(trip.kind, "street"))
		game.sound.speak("walk_%s_%s" % [voice, "debt" if not owed.is_empty() else cue])
	game._open("street_talk", "НА УЛИЦЕ", person.name, greeting + " " + line, rows)
	game._save()
	return true


func _start_conflict(id: String) -> void:
	if not actors.has(id) or friday.conflict == null:
		return
	var spot: Vector3 = actors[id].actor.position
	friday.conflict.begin(id, area, spot, not _debt(id).is_empty(), actors[id].actor)
	if friday.conflict.covers(id):
		memories[id].fought = true
		game._save()


func _local_voice(id: String) -> String:
	var person: Dictionary = friday.population.current_profile(id)
	var first := str(person.name).get_slice(" ", 0)
	var women: bool = first in friday.population.FEMALE or first in ["Галина", "Мария", "Варвара"]
	var voices := ["baya", "kseniya"] if women else ["aidar", "eugene"]
	return voices[posmod(id.hash(), voices.size())]


func _story(id: String) -> void:
	var p: Dictionary = friday.population.current_profile(id)
	var place := str(p.settlement)
	if place not in ["brod", "yar", "plyos", "log", "bereg"]:
		place = "village"
	if place == "plyos":
		place = "ples"
	var lines: Array = preload("res://audio/neighbourhood_lines.json").data[place]
	var voice := _local_voice(id)
	var index := 0 if voice in ["aidar", "baya"] else 1
	var crew := PackedStringArray()
	for contact: String in p.acquaintances.slice(0, 2):
		var known: Dictionary = friday.population.current_profile(contact)
		if not known.is_empty():
			crew.append(str(known.name))
	var body := str(p.past) + " " + str(p.concern) + "\n\n«" + str(lines[index]) + "»"
	if not crew.is_empty():
		body += "\nС кем видится: " + ", ".join(crew)
	game.sound.speak("neighbor_%s_%s" % [place, voice])
	game._open("street_story", str(p.address), str(p.name), body, [["Попрощаться", game._close]])


func _help(id: String, bus: bool, kin: String) -> void:
	var now := int(friday.absolute_minute)
	var day := floori(float(now) / 1440.0)
	var memory: Dictionary = memories[id]
	if int(memory.last_help) == day:
		return
	if bus and not friday.campaign.ledger.transfer("hero", id, 40, "bus_fare"):
		game.hud.message("На проезд не хватило денег.")
		return
	var kind := "street_fare" if bus else "street_phone"
	memory.last_help = day
	friday.population.observe(kind, area, now, [id])
	var relations: Dictionary = game.dinner.state.get_or_add("relations", {})
	var relation: Dictionary = relations.get_or_add(
		id, {"trust": 0, "resentment": 0, "fear": 0, "obligation": 0}
	)
	relation.trust = int(relation.get("trust", 0)) + 3
	var reply := (
		"Теперь на автобус хватит. Спасибо, вернусь домой засветло."
		if bus
		else "Гудки. «Это я. Жди, скоро подойду». На экране имя: %s." % kin
	)
	game._open(
		"street_help",
		"НА УЛИЦЕ",
		friday.population.current_profile(id).name,
		reply,
		[["До встречи", game._close]]
	)
	game._save()


func _debt(id: String) -> Dictionary:
	for debt: Dictionary in friday.phone.registry():
		if debt.creditor == id and debt.kind == "contract" and int(debt.amount) > 0:
			return debt
	return {}


func _repay(id: String, contract: String, amount: int) -> void:
	var now := int(friday.absolute_minute)
	var paid: int = friday.campaign.ledger.repay(contract, "hero", amount, now)
	var reply := "Пересчитай ещё раз. Тут не хватает."
	if paid > 0:
		friday.phone.advance(now)
		friday.population.observe("street_debt_repaid", area, now, [id])
		reply = "Все на месте, спасибо. Снимаю напоминание."
		game._save()
	game._open(
		"street_credit",
		"НА УЛИЦЕ",
		friday.population.current_profile(id).name,
		reply,
		[["До встречи", game._close]]
	)


func _borrow(id: String) -> void:
	var person: Dictionary = friday.population.current_profile(id)
	var now := int(friday.absolute_minute)
	var relation: Dictionary = game.dinner.state.get("relations", {}).get(id, {})
	var reply: String
	if not _debt(id).is_empty():
		reply = "Сперва верни предыдущие."
	elif friday.hygiene.refuses_credit():
		reply = "Давай сперва домой, в душ. О деньгах потом поговорим."
	elif (
		friday.campaign.progress.distrust.has(id)
		or game.dinner.state.get("personal_distrust", {}).has(id)
		or friday.campaign.reputation.denied_greeting(person.settlement, id)
		or contacts.heard_trouble(id, now)
	):
		reply = "После твоих историй даже не спрашивай."
	elif friday.campaign.ledger.balance(id) < 500:
		reply = "Я бы рад. До получки у самого меньше пятисот."
	elif int(relation.get("trust", 0)) < 3 and absi(id.hash()) % 3 != 0:
		reply = "Мы только поздоровались. Сначала познакомимся нормально."
	else:
		var contract: String = friday.campaign.ledger.issue(
			id, "hero", "neighbor", 500, now, {"site": area}
		)
		if contract.is_empty():
			reply = "Сегодня деньгами не выручу."
		else:
			friday.campaign.ledger.state.contracts[contract].meeting = str(person.home_id)
			game.dinner.state.get_or_add("npc_phone_names", {})[id] = person.name
			friday.phone.advance(now)
			var where: Vector3 = game.player.global_position
			friday.phone.remember_where(id, area, id, "last_seen", [where.x, where.y, where.z])
			friday.population.observe("street_credit_issued", area, now, [id])
			reply = "Держи пятьсот. Забей мой номер, сейчас тебе наберу. Через два дня вернёшь."
	game._open("street_credit", "НА УЛИЦЕ", person.name, reply, [["До встречи", game._close]])
	game._save()
