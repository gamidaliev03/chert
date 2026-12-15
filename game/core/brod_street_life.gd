extends Node3D

const RuralKiosk := preload("res://sim/rural_kiosk.gd")
const RoadsideStories := preload("res://sim/roadside_stories.gd")
const Outings := preload("res://sim/resident_outings.gd")
const Destinations := preload("res://sim/street_destinations.gd")
const Walks := preload("res://core/neighborhood_walks.gd")
const North := preload("res://world/north/survey.gd")
const Attention := preload("res://core/street_attention.gd")
const Wire := preload("res://sim/street_wire.gd")
const Reactions := preload("res://core/street_reactions.gd")
const Parking := preload("res://core/street_parking.gd")
const Reach := preload("res://core/interaction_reach.gd")
const Actor := preload("res://characters/street_skin.gd")
const KunisNight := preload("res://world/kunis_night.gd")
const Circle := preload("res://sim/neighbor_circle.gd")
const Conversations := preload("res://core/neighbor_play.gd")
const IntercityContacts := preload("res://sim/intercity_contacts.gd")
const Clock := preload("res://sim/world_clock.gd")
const BROD_NEAR := 34
const CITY_NEAR := 28
const VILLAGE_NEAR := 10
const WALK_SPEED := 1.72
const PREFIX := "resident:"
const DISTANCE := 74.0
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
# Keep the through route to the station open along x = 2.42.
const SADOVAYA := [
	["своего подъезда", "поворота к аптеке", [Vector2(-.41,207.28), Vector2(-.41,159.4)]],
	["углового двора", "остановки у подстанции", [Vector2(1.18,206.1), Vector2(1.18,158.5)]],
	["садовой аллеи", "угла у подстанции", [Vector2(3.48,206.4), Vector2(3.48,158.3)]],
	["третьего подъезда", "углового дома", [Vector2(.46,199.1), Vector2(.46,161.3)]],
	["поворота к остановке", "дома на Садовой", [Vector2(-.39,197.2), Vector2(-.39,157.5)]],
	["аптеки", "остановки на Садовой", [Vector2(16.5,207.2), Vector2(16.5,165.3)]],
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
const Wardrobe := preload("res://characters/wardrobe.gd")

var game
var friday
var world
var actors := {}
var routes := {}
var wire: Wire
var area := ""
var reconsider := 0.0
var memories: Dictionary
var contacts: IntercityContacts
var circle: Circle
var conversations: Conversations
var reactions: Reactions
var parking := Parking.new()
var _last_minute := -1
var _talk_sample := 0.0
var _searched_at := Vector3.INF
var _initial_arrival := true
var _qa_sample := 0.0
var _qa_samples := 0
var _reserved := {}
var _room_actor := ""
var _bubble: Label3D
var _bubble_time := .0
var _silence := .0
var _weather_tick := .0
var _roster: Array[String] = []
var _roster_day := -100
var _roster_area := ""
var _frame := 0
var _last_news_save := -100


func reserve_serial(ids: Array) -> void:
	_reserved.clear()
	for id in ids:
		_reserved[str(id)] = true
	var leaving := ids.filter(func(id: String) -> bool:
		return friday.conflict == null or not friday.conflict.covers(id))
	withdraw(leaving)


func directory() -> void:
	conversations.directory()


func dismiss_bubble() -> void:
	if is_instance_valid(_bubble):
		_bubble.queue_free()
		_bubble = null
	_bubble_time = .0


func at_door(id: String, home_id: String) -> bool:
	if id == "hero" or _unavailable(id) or _reserved.has(id) or actors.has(id):
		return false
	if friday.population.people.get(id, {}).get("home_id") != home_id:
		return false
	if friday.region != null and friday.region.pursuit != null and friday.region.pursuit.cast.has(id):
		return false
	return friday.population.at(int(friday.absolute_minute), id).get("activity") == "home"


func household(home_id: String, occupants: Array) -> void:
	var rows := []
	for id: String in occupants:
		if at_door(id, home_id):
			rows.append([str(friday.population.current_profile(id).name), friday.region._knock.bind(home_id, id)])
	rows.append(["Отойти", game._close])
	game._open("neighbors_at_home", "ПОДЪЕЗД", "Кого позвать?", "У двери слышно несколько голосов.", rows)


func setup(owner_game, story) -> void:
	if reactions != null:
		reactions.clear()
	game = owner_game
	friday = story
	memories = game.dinner.state.get_or_add("street_contacts", {})
	circle = Circle.new(friday.population, friday.campaign)
	contacts = circle.contacts
	conversations = Conversations.new(self, circle)
	wire = Wire.new(game.dinner.state)
	reactions = Reactions.new(self)


# at is the footprint of the event, data.height its focal point above it.
# Only direct witnesses are returned. Hearing alone can never identify anyone.
func react(kind: String, at: Vector3, data: Dictionary = {}) -> Array[String]:
	if reactions == null or not is_inside_tree():
		return []
	return reactions.react(kind, at, data)


func offer_fruit(node: Node3D, velocity: Vector3, toss_back: Callable, gravity: float = 14.0) -> bool:
	return reactions != null and is_inside_tree() and reactions.offer_fruit(node, velocity, toss_back, gravity)


func fruit_received(id: String) -> int:
	return reactions.received(id) if reactions != null else 0


func _exit_tree() -> void:
	if reactions != null:
		reactions.clear()


func advance(delta: float, landscape) -> void:
	if int(friday.absolute_minute) != _last_minute:
		_last_minute = int(friday.absolute_minute)
		var carrying: bool = not circle.state.active.is_empty()
		if circle.check_clock(_last_minute):
			if carrying and circle.state.active.is_empty():
				game.hud.message("За конвертом так и не пришли. Соседи сверили сумму. Остаток можно донести.")
			game._save()
	if game.mode == "play":
		_indoor(delta)
		if friday.region != null and friday.region.home_resident != null:
			friday.region.home_resident.animate(game, friday, delta)
	if is_instance_valid(_bubble):
		_align_bubble()
	_bubble_time -= delta
	_silence -= delta
	if _bubble_time <= 0.0 and is_instance_valid(_bubble):
		_bubble.queue_free()
		_bubble = null
	if not friday.room.is_empty() or game.visit_was_inside or not is_instance_valid(landscape):
		if not actors.is_empty() or not reactions.active.is_empty():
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
			Walks.build(self, next, routes)
		parking.update(self, player_at)
		_select(player_at)
		if not routes.is_empty():
			_initial_arrival = false
	_weather_tick -= delta
	if _weather_tick <= .0:
		_weather_tick = .53
		_dress_for_weather()
	reactions.advance(delta)
	_frame += 1
	var now := float(friday.absolute_minute)
	var eye: Vector3 = game.camera.global_position
	for id in actors:
		if friday.conflict != null and friday.conflict.covers(id):
			continue
		var item: Dictionary = actors[id]
		var actor: Node3D = item.actor
		var separation := actor.position.distance_squared_to(player_at)
		var frames := 6 if separation > 45. * 45. else (3 if separation > 24. * 24. else 1)
		var elapsed := delta + float(item.get("lag", .0))
		if frames > 1 and posmod(_frame + id.hash(), frames) != 0:
			item.lag = elapsed
			continue
		item.lag = .0
		if actor is Actor:
			actor.street_distance(eye, player_at, separation)
		if reactions.step(id, elapsed, separation):
			continue
		# Small movements continue between the inexpensive roster updates.
		var fraction := clampf(item.progress + (now - item.sampled) * item.rate, 0.0, 1.0)
		var path: Curve3D = item.path
		var length := path.get_baked_length()
		var distance := fraction * length
		var at := parking.correct(path, distance, path.sample_baked(distance))
		if separation <= 42. and Attention.pauses(actor, game.player, str(id), now, item.kind == "patrol", elapsed):
			if actor.has_meta("glance"):
				actor.remove_meta("glance")
				_notice(id, item)
			continue
		# The cart uses the vehicle's time of arrival. Applying a walker's
		# auto sidestep as well would make every close encounter impossible.
		if (separation <= 32. or actor.has_meta("yield_shift")) and not game.scooter.get("basket") and not game.driving:
			at = Attention.yield_space(actor, game.player, at, elapsed)
		var previous := actor.position
		var pace := 3.81 if item.get("jog", false) else float(actor.get_meta("pace", WALK_SPEED))
		if actor.get_meta("soaked", false):
			pace += .33
		actor.call("step_on_foot", at, pace * elapsed)
		var actual := actor.position - previous
		var distance_moved := actual.length()
		if distance_moved > .003 and separation < 18.0 * 18.0:
			var proposed := actor.position
			var query := PhysicsRayQueryParameters3D.create(proposed + Vector3.UP * .42, proposed - Vector3.UP * .60, 1)
			var floor_hit := get_world_3d().direct_space_state.intersect_ray(query)
			if not floor_hit.is_empty() and floor_hit.normal.y > .7:
				actor.position.y = float(floor_hit.position.y) + .013
		var turn := 0.0
		if distance_moved > .001:
			var yaw := actor.rotation.y
			actor.rotation.y = rotate_toward(yaw, atan2(-actual.x, -actual.z), elapsed * 4.25)
			turn = angle_difference(yaw, actor.rotation.y) / maxf(.001, elapsed * 6.0)
		var speed := minf(pace, distance_moved / maxf(.001, elapsed))
		var acceleration := (speed - float(actor.get_meta("speed", speed))) / maxf(.001, elapsed * 17.0)
		actor.set_meta("speed", speed)
		actor.call("locomotion", 0.0, true, turn, acceleration)
		if separation < 35. * 35.:
			Attention.pastime(actor, item, now, speed, elapsed)
		actor.call("walk_at", speed, separation, elapsed)
	_talk_sample -= delta
	if _talk_sample <= 0.0:
		_talk_sample = 1.0
		_resident_meetings()
	_publish_street_count(delta)


func _resident_meetings() -> void:
	var ids: Array = actors.keys()
	var now := int(friday.absolute_minute)
	var news_changed := false
	var busy := {}
	var conversations_left := 4
	for left in range(ids.size() - 1):
		if conversations_left == 0:
			break
		var first: Node3D = actors[ids[left]].actor
		if busy.has(ids[left]) or reactions.active.has(ids[left]) or first.global_position.distance_squared_to(game.player.global_position) > 31. * 31.:
			continue
		for right in range(left + 1, ids.size()):
			if busy.has(ids[right]) or reactions.active.has(ids[right]):
				continue
			var second: Node3D = actors[ids[right]].actor
			if (first.global_position.distance_squared_to(second.global_position) <= 2.8 * 2.8
				and Reach.clear(get_world_3d(), first.global_position, second.global_position)):
				var a := str(ids[left])
				var b := str(ids[right])
				if friday.conflict.covers(a) or friday.conflict.covers(b) or float(first.get_meta("next_greeting", -1)) > now or float(second.get_meta("next_greeting", -1)) > now:
					continue
				var familiar: bool = circle.people.met_between(a, b) or b in circle.people.people[a].acquaintances
				var before: int = circle.shared.region_memories.get(b, []).size() + circle.shared.region_memories.get(a, []).size()
				var heard := circle.exchange(a, b, area, now)
				var news: bool = circle.shared.region_memories.get(b, []).size() + circle.shared.region_memories.get(a, []).size() > before
				if familiar and not reactions.memory.records.is_empty():
					var relayed := reactions.memory.tell(a, b, now)
					relayed = reactions.memory.tell(b, a, now) or relayed
					heard = heard or relayed
					news = news or relayed
				news_changed = news_changed or news
				if not heard or first.global_position.distance_squared_to(second.global_position) < .72:
					continue
				if not news and not familiar and posmod((a + b).hash(), 4) != 0:
					continue
				Attention.greet(first, second, now)
				busy[b] = true
				conversations_left -= 1
				if _silence <= 0 and first.global_position.distance_squared_to(game.player.global_position) < 81.0 and _in_view(first.global_position):
					var remark := "Слышали, что Артём учудил?" if news else Attention.remark(actors[a], now)
					_say(first, remark, "wave")
				break
	# Routine encounters are covered by the normal autosave. In a busy
	# square dozens of pairwise introductions can happen in a single minute.
	if news_changed and now - _last_news_save >= 4:
		_last_news_save = now
		game._save()


func clear_people() -> void:
	if reactions != null:
		reactions.clear()
	for item: Dictionary in actors.values():
		var actor: Node3D = item.actor
		actor.hide()
		actor.queue_free()
	actors.clear()
	dismiss_bubble()


func _district(at: Vector3) -> String:
	var map := Vector2(at.x, at.z)
	var kunis: Vector3 = world.site("kunis_night")
	if at.x > kunis.x - 42. and at.distance_squared_to(kunis + Vector3.RIGHT * 34.) < 100.0 * 100.0:
		return "bereg_night"
	if Rect2(-203.,-195.,243.,158.).has_point(map) or Rect2(-107.,-45.,77.,64.).has_point(map):
		return "brod_north"
	if Rect2(-48.,-37.,168.,331.).has_point(map):
		return "brod"
	if at.x >= -357.0 and at.x <= -48.0 and at.z >= 34.0 and at.z <= 286.0:
		if at.x <= -239.0:
			return "brod_foundry"
		if at.x <= -120.0:
			return "brod_artel"
		return "brod_old_courts"
	for key: String in ["brod_pier", "advokatura_pier"]:
		if at.distance_squared_to(world.stop(key)) < 90.0 * 90.0:
			return key
	for key: String in ["south_promenade", "island_office", "marsh_yard"]:
		if at.distance_squared_to(world.site(key)) < 90.0 * 90.0:
			return key
	for id: String in friday.population.records:
		if at.distance_squared_to(world.stop(id + "_station")) < 136.0 * 136.0:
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
		var walks := KunisNight.walks(true)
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
		for i in SADOVAYA.size():
			var run: Array = SADOVAYA[i]
			_bake(paths, 30 + i, run[0], run[1], run[2], "courtyard")
		for i in BROD.size():
			var route: Array = BROD[i]
			var side := Vector2(.64 if i == 0 else (1.99 if i == 7 else .98), 0)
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
	if not friday.population.records.has(town):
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
	paths: Dictionary, index: int, origin: String, destination: String, points: Array,
	flow := "sidewalk", beat := ""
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
			var estimate := North.walk_height(world, p.x, p.y) if area == "brod_north" else North.earth(world, p.x, p.y)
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
	paths[index] = {"path": curve, "origin": origin, "destination": destination, "flow": flow, "beat": beat}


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


func _candidates(day: int) -> Array[String]:
	if day == _roster_day and area == _roster_area:
		return _roster
	_roster_day = day
	_roster_area = area
	_roster.clear()
	if area.begins_with("forest."):
		_roster.append(area.trim_prefix("forest."))
		return _roster
	for origin: String in Destinations.origins(area):
		for id: String in friday.population.records[origin].residents:
			if not id.begins_with(origin + "."):
				continue
			var person: Dictionary = friday.population.current_profile(id)
			var beat := Destinations.place(person, day)
			if Destinations.district(person, beat) == area or (area == "brod" and Outings.MORNING.has(id)):
				_roster.append(id)
	return _roster


func _circuit(person: Dictionary, trip: Dictionary, lane: Dictionary, now: float) -> void:
	if not trip.has("phase") or trip.kind in ["forest", "to_work", "off_shift"]:
		return
	var path: Curve3D = lane.path
	var seed_value := hash(str(person.id).hash() ^ 0x74923)
	var jogging: bool = str(trip.beat) in ["park", "quay", "promenade", "crossing"] and seed_value % 4 == 1 and int(person.age) < 57 and trip.kind != "regular"
	var pace := (3.06 if jogging else 1.09) + float(seed_value % 25) * .013
	pace -= .25 * smoothstep(54., 77., float(person.age))
	var travel := maxf(2.5, path.get_baked_length() * Clock.GAME_MINUTES_PER_SECOND / pace)
	var watching := str(trip.beat) in ["park", "evening", "quay", "fair", "hill", "club", "landmark"]
	var wait := 1.3 + float(seed_value % 4) * .6
	if watching and not jogging:
		wait += 3.2 + float(seed_value % 4)
	var phase := fposmod(now + float(seed_value % 307), (travel + wait) * 2.)
	trip.reverse = phase >= travel + wait
	phase = fposmod(phase, travel + wait)
	trip.progress = minf(1., phase / travel)
	trip.rate = 1.0 / travel if phase < travel else 0.
	trip.jog = jogging
	if trip.kind == "regular":
		trip.prop = Destinations.REGULARS[person.id][4]
	elif jogging:
		trip.prop = ""
	elif seed_value % 3 != 0:
		match str(trip.beat):
			"market", "shops", "mall":
				trip.prop = ["crew_bag", "flowers", "receipt", "kiosk_wrap", "parcel"][seed_value % 5]
			"fair", "hill", "promenade":
				trip.prop = ["phone", "kiosk_wrap", "star", ""][seed_value % 4]
			"park", "evening":
				trip.prop = "phone" if seed_value % 4 == 0 else ""
			"quay", "pier", "island":
				trip.prop = ["fishers_satchel", "phone", "crew_bag", ""][seed_value % 4]


func _select(at: Vector3) -> void:
	var claimed := _elsewhere()
	for id: String in actors.keys():
		if friday.conflict != null and friday.conflict.covers(id):
			continue
		if _reserved.has(id) or claimed.has(id) or _unavailable(id):
			withdraw([id])
	if routes.is_empty():
		for id: String in actors.keys():
			if not reactions.active.has(id) and not _protected(at, actors[id].actor.position) and not friday.conflict.covers(id):
				withdraw([id])
		return
	var now := float(friday.absolute_minute)
	var available := _candidates(Destinations.day_of(now))
	var lanes: Array = routes.keys()
	lanes.erase(-1)
	if lanes.is_empty():
		return
	var local_lanes := {}
	var regular_lanes := {}
	for key in lanes:
		var beat: String = routes[key].beat
		var family: Array = local_lanes.get_or_add(beat, [])
		family.append(key)
		if routes[key].has("regular"):
			regular_lanes[routes[key].regular] = key
	var choices := []
	var town_center: bool = friday.population.records.has(area) and area != "brod"
	var city_center: bool = town_center and friday.population.records[area].city
	for id: String in available:
		if _reserved.has(id) or claimed.has(id) or _unavailable(id):
			continue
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
		if not RuralKiosk.reservation(game.dinner.state,id,int(now)).is_empty():
			continue
		if not RoadsideStories.reservation(game.dinner.state,id,int(now)).is_empty():
			continue
		var trip := Outings.at(person, now)
		if trip.is_empty() or Destinations.district(person, trip.beat) != area:
			continue
		var lane_index := hash(id.hash() ^ 0x20907) + Destinations.day_of(now)
		var relevant: Array = local_lanes.get(trip.beat, lanes)
		var lane: Dictionary = routes[regular_lanes.get(id, relevant[posmod(lane_index, relevant.size())])]
		if trip.get("sadovaya", false):
			lane = routes.get(int(trip.lane), lane)
		var commute := (
			person.has("employer") and str(trip.kind) in ["to_work", "off_shift"] and routes.has(-1)
		)
		if commute:
			lane = routes[-1]
			trip.reverse = trip.kind == "off_shift"
		else:
			_circuit(person, trip, lane, now)
		var path: Curve3D = lane.path
		var fraction := 1.0 - float(trip.progress) if trip.reverse else float(trip.progress)
		var metres := path.get_baked_length() * fraction
		var pos := parking.correct(path, metres, path.sample_baked(metres))
		var distance := at.distance_squared_to(pos)
		if distance > DISTANCE * DISTANCE:
			continue
		var factor := -1.0 if trip.reverse else 1.0
		var in_frame: bool = game.camera.is_position_in_frustum(pos + Vector3.UP)
		# Spread arrivals between the square, the shops and the station.
		# A closest-first sort packs an entire town under one bus shelter.
		var rank := distance
		if town_center:
			var span := 22. if city_center else 15.
			var preferred := 3. + span * float(posmod(lane_index, 17)) / 16.
			rank = (sqrt(distance) - preferred) ** 2
		if trip.kind in ["patrol", "regular"] or trip.get("sadovaya", false):
			rank -= 310.
		if actors.has(id):
			rank -= 160.
		if commute:
			rank -= 150.
		if in_frame:
			rank -= 32. if town_center else 165.
		var info := {
			"id": id,
			"at": pos,
			"path": path,
			"progress": fraction,
			"reverse": trip.reverse,
			"sampled": now,
			"rate": factor * float(trip.rate),
			"rank": rank,
			"kind": trip.kind,
			"beat": trip.beat,
			"prop": trip.get("prop"),
			"jog": trip.get("jog", false),
			"morning": trip.get("sadovaya", false),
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
		if reactions.active.has(id) or _protected(at, current) or friday.conflict.covers(id):
			keep[id] = old
			surroundings.append(current)
	var desired := _local_budget()
	for item: Dictionary in choices:
		var old: Dictionary = actors.get(item.id, {})
		if not old.is_empty() and reactions.active.has(item.id):
			continue
		if not old.is_empty() and old.path == item.path:
			item.actor = old.actor
			item.lag = old.get("lag", .0)
			if old.get("prop") != item.prop and item.prop != null:
				item.actor.call("hold", item.prop)
			if not keep.has(item.id) and keep.size() < desired:
				surroundings.append(item.actor.position)
				keep[item.id] = item
		if keep.has(item.id):
			# Do not snap a visible person to another trip when their shift changes.
			if old.path == item.path:
				keep[item.id] = item
			continue
		if keep.size() >= desired:
			continue
		var personal_space := 3.7 if town_center else 1.6
		if surroundings.any(func(p: Vector3): return p.distance_squared_to(item.at) < personal_space):
			continue
		var distance := at.distance_squared_to(item.at)
		if distance < (4. if town_center else 1.45):
			continue
		if area == "brod" and Vector2(item.at.x - 19.2, item.at.z - 63.9).length_squared() < 1.6:
			continue
		if not _initial_arrival and distance < VISIBLE_ENTRY_DISTANCE * VISIBLE_ENTRY_DISTANCE and _protected(at, item.at):
			continue
		if Parking.occupied(self, item.at):
			continue
		item.actor = old.get("actor")
		if not is_instance_valid(item.actor):
			item.actor = create_resident(friday.population.people[item.id])
			item.actor.call("set_person_solid", true)
			_weather_tick = .0
		if item.prop != null:
			item.actor.call("hold", item.prop)
		item.actor.position = item.at
		var path: Curve3D = item.path
		var t := path.get_baked_length() * float(item.progress)
		var along := path.sample_baked(t + .16) - path.sample_baked(t - .16)
		if item.reverse:
			along = -along
		item.actor.rotation.y = atan2(-along.x, -along.z)
		if item.morning and item.id == "brod.026" and item.progress == .0:
			# She checks the receipt by her front entrance before setting off.
			item.actor.rotation.y = 1.83
		keep[item.id] = item
		surroundings.append(item.at)
	for id: String in actors.keys():
		if not keep.has(id):
			withdraw([id])
	actors = keep


func _local_budget() -> int:
	if area.begins_with("forest."):
		return 1
	var clock := fposmod(float(friday.absolute_minute), 1440.)
	var weekend := posmod(Destinations.day_of(float(friday.absolute_minute)) + 4, 7) in [5, 6]
	if area == "bereg_night":
		return 32 if clock < 240. or clock > 1030. else 16
	if clock < 357. or clock > 1305.:
		if friday.population.records.has(area) and not friday.population.records[area].city:
			return 4
		return 18 if clock >= 1305. or clock < 120. else 9
	if area in ["brod", "brod_old_courts", "bereg_night", "brod_north"]:
		return BROD_NEAR
	if area in ["brod_artel", "brod_foundry", "marsh_yard", "brod_pier", "south_promenade", "advokatura_pier", "island_office"]:
		return CITY_NEAR
	if friday.population.records.get(area, {}).get("city", false):
		return CITY_NEAR + (4 if weekend else 0)
	return VILLAGE_NEAR if weekend else VILLAGE_NEAR - 2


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
	reactions.release(id)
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
	if actor.get_parent() != self:
		actor.reparent(self, true)
	actors[id] = {"id":id, "actor":actor, "path":path, "progress":0.0,
		"rate":WALK_SPEED / maxf(1.0, path.get_baked_length()) / Clock.GAME_MINUTES_PER_SECOND, "sampled":float(friday.absolute_minute),
		"reverse":false, "kind":"off_shift", "flow":"sidewalk", "destination":"дома"}


func withdraw(people: Array) -> void:
	for id: String in people:
		if actors.has(id):
			reactions.release(id)
			actors[id].actor.hide()
			actors[id].actor.queue_free()
			actors.erase(id)


func create_resident(person: Dictionary) -> Node3D:
	var id: String = person.id
	if friday.population.people.has(id):
		person = friday.population.current_profile(id)
	var look := Wardrobe.look(person)
	var body := Actor.new()
	body.name = "Resident_" + id.replace(".", "_")
	body.set_meta("resident_id", id)
	add_child(body)
	body.add_to_group("conflict_residents")
	body.setup(str(look.model))
	if look.has("height"):
		body.proportions(look.height, look.width, look.build)
		body.set_meta("canopy", look.coat)
		body.set_meta("owns_umbrella", look.umbrella)
		if look.uniform:
			body.hold("phone")
		elif look.pack in [0, 1, 2]:
			body.hold("phone")
		elif look.pack in [3, 4]:
			body.hold("receipt")
		elif look.pack == 5:
			body.hold("parcel")
		elif look.pack == 6:
			body.hold("crew_bag")
	var age := int(person.get("age", 32))
	body.set_meta("pace", WALK_SPEED + float(posmod((id + "#step").hash(), 21)) * .01 - .28 * smoothstep(55, 77, age))
	body.set_meta("familiar", memories.get(id, {}).has("met"))
	body.personality(id, age)
	body.batch_street_rig(look, friday.room == "hospital")
	body.set_person_solid(true)
	return body


func near() -> String:
	if friday.region != null and friday.region.home_resident != null:
		var host: String = friday.region.home_resident.nearby(game)
		if not host.is_empty():
			return PREFIX + host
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
	if not actors.has(id) and not _is_host(id):
		return ""
	return "E  ·  Поговорить · %s" % str(friday.population.current_profile(id).name).get_slice(" ", 0)


func talk(key: String) -> bool:
	if key.is_empty() or key != near():
		return false
	var id := key.trim_prefix(PREFIX)
	if _is_host(id):
		return conversations.open(id, str(friday.population.people[id].home_id), {}, true)
	return conversations.open(id, area, actors[id])


func _is_host(id: String) -> bool:
	return (not id.is_empty() and friday.region != null and friday.region.home_resident != null
		and friday.region.home_resident.host_id == id)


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
	var women := Wardrobe.is_woman(person)
	var voices := ["baya", "kseniya"] if women else ["aidar", "eugene"]
	return voices[posmod(id.hash(), voices.size())]


func _debt(id: String) -> Dictionary:
	for debt: Dictionary in friday.phone.registry():
		if debt.creditor == id and debt.kind == "contract" and int(debt.amount) > 0:
			return debt
	return {}


func _elsewhere() -> Dictionary:
	var busy := {}
	for body: Node3D in get_tree().get_nodes_in_group("conflict_residents"):
		if body.is_queued_for_deletion() or not body.is_visible_in_tree():
			continue
		var id := str(body.get_meta("resident_id", ""))
		if not id.is_empty() and actors.get(id, {}).get("actor") != body:
			busy[id] = true
	return busy


func _unavailable(id: String) -> bool:
	return friday.conflict != null and friday.conflict.incidents.unavailable(id)


func _indoor(delta: float) -> void:
	var local := str({"home": "valentina", "office": "boss", "club": "olya"}.get(friday.room, ""))
	if local.is_empty() or not friday.cast.has(local):
		_room_actor = ""
		return
	var actor: Node3D = friday.cast[local]
	var id := str(actor.get_meta("resident_id", local))
	if not actor.is_visible_in_tree() or _unavailable(id) or friday.conflict.covers(id):
		return
	var offset: Vector3 = game.player.global_position - actor.global_position
	offset.y = .0
	var first := _room_actor != local
	_room_actor = local
	if first:
		actor.call("hold", {"boss": "receipt", "olya": "phone"}.get(local, ""))
		actor.call("gesture", {"valentina": "wave", "boss": "nod", "olya": "shrug"}[local])
		actor.call("personality", id, {"valentina": 54, "boss": 51, "olya": 28}[local])
	if offset.length_squared() > .09 and offset.length_squared() < 32.0:
		var target := atan2(-offset.x, -offset.z)
		actor.rotation.y = rotate_toward(actor.rotation.y, target, delta * (2.3 if local == "boss" else 3.55))
	actor.call("pose", .0, false, delta)


func _dress_for_weather() -> void:
	var rain: bool = game.raining and not game.snow_season
	for id: String in actors:
		var person: Node3D = actors[id].actor
		if bool(person.get_meta("rain", false)) == rain or friday.conflict.covers(id):
			continue
		var umbrella: bool = bool(person.get_meta("owns_umbrella", false)) and person.get("_prop_kind") != "parcel"
		person.set_meta("rain", rain)
		person.set_meta("soaked", rain and not umbrella)
		person.call("shelter", rain, umbrella, person.get_meta("canopy", Color("#d1894c")))


func echo_report() -> Dictionary:
	var nearby := {}
	for id: String in reactions.active:
		var x: Dictionary = reactions.active[id]
		if x.has("report"):
			nearby[id]=[x.action,x.report.why,x.report.source]
	return {"near":nearby,"area":Wire.neighbourhood(area,game.player.position),"public":wire.public_face(),"barred":wire.infamous(),"probation":wire.probation(),"speech":str(_bubble.text) if is_instance_valid(_bubble) else ""}


func recognition(id: String, actor: Node3D) -> Dictionary:
	if not wire.has_news() or not actors.has(id):
		return {}
	var district := Wire.neighbourhood(area, actor.global_position)
	var news:=wire.reaction(id,district,Wardrobe.is_woman(friday.population.current_profile(id)))
	if news.get("action","")=="film" and actor.get("_prop_kind")!="phone":
		news.action="suspect" if actor.get("_prop_kind")=="parcel" else "alert"
	return news


func remark(actor: Node3D, note: Dictionary, gesture: String, expression: String) -> void:
	if _silence>0:
		return
	var voice := str(note.get("voice",""))
	var line := str(note.line)
	if not voice.is_empty() and game.sound.LINES.has(voice):
		line=str(game.sound.LINES[voice].line)
		if game.sound.line_id.is_empty():
			game.sound.dialogue(voice,actor,expression)
	_say(actor,line,gesture,expression)


func _notice(id: String, item: Dictionary) -> void:
	var actor: Node3D = item.actor
	if _silence > 0 or not _in_view(actor.global_position) or game.driving or game.mode != "play":
		return
	var line := ""
	var gesture := "nod"
	var familiar := bool(actor.get_meta("familiar", false))
	var report := recognition(id,actor)
	if familiar and memories.get(id, {}).get("fought", false):
		line = "Обходи меня стороной."
		gesture = "guard"
	elif familiar and not _debt(id).is_empty():
		line = "Артём, деньги с собой?"
		gesture = "point"
	elif familiar and circle.state.active.get("recipient") == id:
		line = "Ты с конвертом?"
		gesture = "point"
	elif familiar and not circle.repair_for(id).is_empty():
		line = "А недостачу кто вернёт?"
		gesture = "shake"
	elif familiar and circle.angry(id):
		line = "Не до тебя мне, Тёма."
		gesture = "shake"
	elif not report.is_empty():
		if Reach.clear(actor.get_world_3d(),actor.global_position,game.player.global_position):
			var mood: Array = Reactions.EXPRESSIONS[report.action]
			remark(actor,report,mood[0],mood[1])
		return
	elif familiar:
		line = "О, Тёма! Как сам?"
		gesture = "wave"
	elif actor.get_meta("soaked", false):
		line = "Может, у вас зонт есть?"
		gesture = "shrug"
	elif item.kind == "patrol":
		line = "На переходе смотрите по сторонам."
	elif id == "brod.026":
		line = "На подстанцию? Прямо и налево."
		gesture = "point"
	elif item.kind == "regular" and Destinations.REGULARS.has(id):
		line = Destinations.REGULARS[id][5]
		gesture = "wave" if actor.get("_prop_kind") != "" else "point"
	elif item.get("morning", false):
		line = "Доброе утро!"
	elif item.kind in ["night", "early"]:
		line = "Вы тоже на первый рейс?" if item.kind == "early" else "А время не подскажете?"
	elif item.get("jog", false):
		line = "Два круга со мной?"
		gesture = "wave"
	if not line.is_empty():
		_say(actor, line, gesture)


func _align_bubble() -> void:
	# Fixed-size labels are measured in font pixels. Shift long lines back
	# onto the visible canvas without changing the 3D speaker or depth test.
	var camera: Camera3D=game.camera
	var viewport:=get_viewport().get_visible_rect().size
	var source:=_bubble.global_position
	if camera.is_position_behind(source):
		_bubble.visible=false
		return
	var point:=camera.unproject_position(source)
	_bubble.visible=Rect2(Vector2.ZERO,viewport).has_point(point) and _in_view(_bubble.get_parent_node_3d().global_position)
	if not _bubble.visible:
		return
	var unit:=maxf(.01,viewport.y*_bubble.pixel_size)
	var margin:=minf(viewport.x*.47,float(_bubble.get_meta("half_width",100.))*unit+9.)
	var desired:=clampf(point.x,margin,viewport.x-margin)
	var marker:Control=game.hud.marker
	if marker.is_visible_in_tree():
		var badge:Rect2=marker.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,marker.size)
		var above:=39. if _bubble.text.contains("\n") else 21.
		if badge.grow_individual(margin,above*unit+6.,margin,above*unit+6.).has_point(Vector2(desired,point.y)):
			var left:=badge.position.x-margin
			var right:=badge.end.x+margin
			if left>=margin and (right>viewport.x-margin or desired<badge.get_center().x):
				desired=left
			elif right<=viewport.x-margin:
				desired=right
	_bubble.offset=Vector2((desired-point.x)/unit,0)


func _say(actor: Node3D, words: String, gesture: String, expression := "curious") -> void:
	if _silence > 0 or words.is_empty():
		return
	_bubble = Label3D.new()
	var lines:=words
	if words.length()>23:
		var split:=-1
		for at in range(5,words.length()-4):
			if words[at]==" " and (split<0 or absf(at-words.length()*.5)<absf(split-words.length()*.5)):
				split=at
		if split>=0:
			lines=words.left(split)+"\n"+words.substr(split+1)
	_bubble.text = lines
	_bubble.no_depth_test = true
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.fixed_size = true
	_bubble.font=preload("res://ui/fonts/GolosText.ttf")
	_bubble.font_size = 27
	var longest:=.0
	for row in lines.split("\n"):
		longest=maxf(longest,_bubble.font.get_string_size(row,HORIZONTAL_ALIGNMENT_LEFT,-1,27).x)
	_bubble.set_meta("half_width",longest*.5+10.)
	_bubble.outline_size = 9
	_bubble.pixel_size = .00154
	_bubble.modulate = Color("#fff2cc")
	_bubble.outline_modulate = Color("#102b35")
	_bubble.position.y = 1.82 if actor.get_meta("seated", false) else 2.46 if actor.get_meta("rain", false) else 2.26
	actor.add_child(_bubble)
	_align_bubble()
	_bubble_time = clampf(1.1 + words.length() * .06, 1.95, 3.6)
	_silence = _bubble_time + 3.8
	actor.call("speaking", _bubble_time * .77, expression)
	actor.call("gesture", gesture)
