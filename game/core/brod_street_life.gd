extends Node3D

const RuralKiosk := preload("res://sim/rural_kiosk.gd")
const RoadsideStories := preload("res://sim/roadside_stories.gd")
const Outings := preload("res://sim/resident_outings.gd")
const Reach := preload("res://core/interaction_reach.gd")
const Actor := preload("res://characters/street_skin.gd")
const KunisNight := preload("res://world/kunis_night.gd")
const MAX_NEAR := 8
const PREFIX := "resident:"
const DISTANCE := 56.0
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
const TINTS := [Color("#fff3dc"), Color("#cadabd"), Color("#c1d5e9"), Color("#e1bfc0"), Color.WHITE]

var game
var friday
var world
var actors := {}
var routes := {}
var area := ""
var reconsider := 0.0
var memories: Dictionary
var _searched_at := Vector3.INF


func setup(owner_game, story) -> void:
	game = owner_game
	friday = story
	memories = game.dinner.state.get_or_add("street_contacts", {})


func advance(delta: float, landscape) -> void:
	if not friday.room.is_empty() or game.visit_was_inside or not is_instance_valid(landscape):
		if not actors.is_empty():
			clear_people()
		return
	world = landscape
	var player_at: Vector3 = game.player.global_position
	reconsider -= delta
	if reconsider <= 0.0 or player_at.distance_squared_to(_searched_at) > 144.0:
		reconsider = .9
		_searched_at = player_at
		var next := _district(player_at)
		if next != area or (not next.is_empty() and routes.is_empty()):
			clear_people()
			area = next
			routes = _walkways(next)
		_select(player_at)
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
		var tangent := (
			path.sample_baked(minf(length, distance + .30))
			- path.sample_baked(maxf(0.0, distance - .30))
		)
		if item.reverse:
			tangent = -tangent
		var actor: Node3D = item.actor
		actor.position = at
		if tangent.length_squared() > .0001:
			actor.rotation.y = atan2(-tangent.x, -tangent.z)
		actor.call("walk_at", minf(2.3, absf(item.rate) * length * 1.6), player_at.distance_squared_to(at), delta)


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
	paths: Dictionary, index: int, origin: String, destination: String, points: Array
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
	paths[index] = {"path": curve, "origin": origin, "destination": destination}


func _select(at: Vector3) -> void:
	if routes.is_empty():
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
	var choices := []
	var now := float(friday.absolute_minute)
	for id: String in available:
		if not friday.population.running_venue(id, int(now)).is_empty():
			continue
		if friday.conflict != null and friday.conflict.covers(id):
			continue
		if friday.region != null and friday.region.trade != null and id == friday.region.trade.clerk_id:
			continue
		var person: Dictionary = friday.population.current_profile(id)
		if str(person.settlement) == "brod":
			# Each resident belongs to one district even while the player changes cells.
			var subdistrict := absi(id.hash()) % 6
			var assigned := (
				"brod_artel"
				if subdistrict == 0
				else ("brod_foundry" if subdistrict == 1 else "brod")
			)
			if person.has("employer"):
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
		var lane: Dictionary = routes[lanes[lane_index % lanes.size()]]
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
		var info := {
			"id": id,
			"at": pos,
			"path": path,
			"progress": fraction,
			"reverse": trip.reverse,
			"sampled": now,
			"rate": factor * float(trip.rate),
			"rank": distance - (36.0 if actors.has(id) else 0.0) - (150.0 if commute else 0.0),
			"kind": trip.kind,
			"destination": lane.origin if trip.reverse else lane.destination
		}
		choices.append(info)
	choices.sort_custom(func(a, b): return a.rank < b.rank)
	var keep := {}
	var surroundings: Array[Vector3] = []
	for item: Dictionary in choices:
		if keep.size() >= MAX_NEAR:
			break
		if surroundings.any(func(p: Vector3): return p.distance_squared_to(item.at) < 2.25):
			continue
		surroundings.append(item.at)
		var person: Dictionary = friday.population.people[item.id]
		var old: Dictionary = actors.get(item.id, {})
		item.actor = old.get("actor")
		if not is_instance_valid(item.actor):
			item.actor = create_resident(person)
		keep[item.id] = item
	for id in actors:
		if friday.conflict != null and friday.conflict.covers(id):
			keep[id] = actors[id]
		elif not keep.has(id):
			actors[id].actor.hide()
			actors[id].actor.queue_free()
	actors = keep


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
	var chest := body.find_children("Mesh_Chest*", "MeshInstance3D", true, false)
	if not chest.is_empty():
		var mat: Material = chest[0].get_active_material(0)
		if mat is StandardMaterial3D:
			var coat: StandardMaterial3D = mat.duplicate()
			coat.albedo_color *= TINTS[(seed_value / 7) % TINTS.size()]
			for part in ["Mesh_Chest*", "Mesh_Shoulder*"]:
				for mesh in body.find_children(part, "MeshInstance3D", true, false):
					mesh.set_surface_override_material(0, coat)
	if seed_value % 3 == 0:
		body.hold("receipt")
	elif seed_value % 3 == 1:
		body.hold("phone")
	elif seed_value % 2 == 0:
		body.hold("parcel")
	body.batch_street_rig()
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
	var memory: Dictionary = memories.get_or_add(
		id, {"met": int(friday.absolute_minute), "visits": 0, "last_help": -1}
	)
	var familiar := int(memory.visits) > 0
	if not familiar:
		friday.population.observe("street_introduction", area, int(friday.absolute_minute), [id])
		friday.campaign.apply("meet", id)
	memory.visits += 1
	var greeting := (
		"А, знакомое лицо. Здорово!" if familiar else "Здорово. Мы, кажется, раньше не встречались."
	)
	var contact: String = person.acquaintances[0] if not person.acquaintances.is_empty() else ""
	var kin := str(friday.population.people.get(contact, {}).get("name", "сосед"))
	var work := str(person.job)
	var line := ""
	match str(trip.kind):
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


func _story(id: String) -> void:
	var p: Dictionary = friday.population.current_profile(id)
	game._open(
		"street_story",
		str(p.address),
		str(p.name),
		str(p.past) + " " + str(p.concern),
		[["Попрощаться", game._close]]
	)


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
			game.dinner.state.get_or_add("npc_phone_names", {})[id] = person.name
			friday.phone.advance(now)
			friday.population.observe("street_credit_issued", area, now, [id])
			reply = "Держи пятьсот. Забей мой номер, сейчас тебе наберу. Через два дня вернёшь."
	game._open("street_credit", "НА УЛИЦЕ", person.name, reply, [["До встречи", game._close]])
	game._save()
