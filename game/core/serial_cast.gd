extends RefCounted

const Street := preload("res://core/passage/street.gd")
const Reach := preload("res://core/interaction_reach.gd")
const Route := preload("res://core/serial_route.gd")
const Serial := preload("res://sim/serial.gd")
const Story := preload("res://sim/serial_scenes.gd")
const PROPS := {
	"sanya": "phone", "driver_kostya": "keys", "rita": "receipt", "lekha": "crew_bag",
	"varya": "receipt", "officer_lavrin": "receipt", "timur": "cash",
	"zhenya": "flowers", "olya": "phone", "petrovich": "keys",
	"mikhailych": "receipt", "bereg.024": "disc", "zavodskoe.024": "receipt",
	"valentina": "kiosk_wrap", "kosa.021": "receipt",
}
const AT := {
	"taxi_stand": [Vector3(.86,0,.55), Vector3(-.63,0,.73)],
	"food_court": [Vector3(-1.,0,.3), Vector3(1.0,0,.34)],
	"brod_market": [Vector3(-1.,0,-.5)],
	"family_door": [Vector3(-.18,0,-.80)],
	"fairground": [Vector3(-.82,0,.57)],
	"bath_lobby": [Vector3(1.04,0,-.63)],
	"platform": [Vector3(.97,0,.15)],
	"fish_market": [Vector3(.66,0,-.76)],
}
const SHOT_GUESTS := ["valentina", "rita", "sanya", "lekha", "olya"]

var cast := {}
var borrowed := {}
var world
var game
var story
var nav: Route
var rules: Serial
var actors_key := ""
var retiring := ""
var pennant: Node3D
var token: Node3D
var signboard: Node3D
var elapsed := 0.0
var _leash: Array[Vector3] = []
var _last_pos := Vector3.INF
var _following := false
var _onboard := false
var _destination := Vector3.INF
var _tick := 0.0


func _init(region, guide: Route, run: Serial) -> void:
	world = region
	game = world.game
	story = region.friday
	nav = guide
	rules = run
	if rules.data.flags.get("sponsor", false):
		_show_sponsor()


func update(delta: float, scene: Dictionary) -> void:
	elapsed += delta
	var at: Vector3 = game.player.global_position
	var current := "" if scene.is_empty() else str(scene.site)
	var outside: bool = story.room.is_empty() and not game.visit_was_inside
	var point := nav.waypoint(current) if not current.is_empty() else Vector3.INF
	var near: bool = outside and point.is_finite() and point.distance_squared_to(at) < 48.0 * 48.0
	var bakery:bool=current=="store" and rules.data.phase=="deliver"
	var ids: Array = scene.get("people", []).duplicate() if near and (current!="store" or bakery) else []
	_following = outside and rules.data.flags.get("escort") == "escort" and rules.data.phase == "reckoning" and not near
	if _following and not world.in_transit():
		ids.append("valentina")
	if near and current == "banquet_horn" and rules.data.flags.get("guest", "") != "alone":
		ids.append_array(["valentina", "rita", "sanya", "lekha"])
		if rules.data.flags.get("guest_olya", false):
			ids.append("olya")
	elif near and current in ["banquet_desk", "banquet_horn"]:
		ids.append_array(SHOT_GUESTS)
	if near and current == "family_door" and rules.data.phase == "pickup" and rules.data.cases.get("garage", {}).get("outcome") == "garage_honest":
		ids.append("petrovich")
	if near and current.begins_with("banquet_") and rules.data.flags.get("sponsor", false) and not is_instance_valid(signboard):
		_show_sponsor()
	for id: String in ids.duplicate():
		if _occupied(id):
			ids.erase(id)
	var key := current + "/" + ",".join(ids) if near or not ids.is_empty() else ""
	if key != actors_key:
		_reset(ids)
		actors_key = key
		for i in ids.size():
			var id: String = ids[i]
			var slot: int = scene.get("people", []).find(id)
			var foot := _stand(current, point, id, i if slot < 0 else slot, at)
			_spawn(id, foot)
			if i == 0 and scene.has("prop") and cast.has(id):
				cast[id].call("hold", scene.prop)
		if near and bakery:
			var desk := point+Vector3(.0,.0,1.09)
			pennant=Street.scale_counter(world.regions,_floor(desk,desk))
		elif near and current.begins_with("poster_"):
			_poster(point, int(rules.data.flags.posted))
		elif near and current in ["bath_bench", "garage_stop"]:
			_parcel(point, current == "garage_stop")
	if is_instance_valid(pennant) and not game.hud.reduced:
		var mark := pennant.get_node_or_null("Target") as Node3D
		if mark:
			mark.rotation.y=elapsed*2.31
			mark.scale=Vector3.ONE*(1.+.055*sin(elapsed*4.71))
	if cast.is_empty():
		return
	_tick -= delta
	var animate := _tick <= 0.0
	if animate:
		_tick = .125
	for id: String in cast.keys():
		var actor := cast[id] as Node3D
		if not is_instance_valid(actor) or not actor.is_inside_tree() or story.conflict.covers(id):
			continue
		if _following and id == "valentina":
			_follow(actor, at, delta)
			continue
		var distance := actor.global_position.distance_squared_to(at)
		if distance > 625.0 and not animate:
			continue
		var subject := at if distance < 27.0 or not current.begins_with("banquet_") else nav.waypoint("banquet_table")
		var diff := subject - actor.global_position
		if diff.length_squared() > .12:
			actor.rotation.y = lerp_angle(actor.rotation.y, atan2(-diff.x, -diff.z), minf(1.0, delta * 6.0))
		if current.begins_with("poster_") and distance < 155. and not actor.has_meta("waved"):
			actor.call("gesture", "wave")
			actor.set_meta("waved", true)
		elif animate and distance < 10.0 and posmod(int(elapsed * 8.0) + id.length() * 17, 47) == 2:
			actor.call("gesture", "receive" if id == "rita" else "give")
		actor.call("pose", 0.0, false, delta if distance <= 625.0 else .125)


func talk(id: String) -> void:
	var actor: Node3D = cast.get(id)
	if not is_instance_valid(actor) or story.conflict.covers(id):
		return
	var diff: Vector3 = game.player.global_position - actor.global_position
	if diff.length_squared() > .01:
		actor.rotation.y = atan2(-diff.x, -diff.z)
	actor.call("gesture", "give")
	actor.call("pose", 0.0, false, .04)


func _occupied(id: String) -> bool:
	if not story.population.people.has(id):
		return true
	if world.pursuit.cast.has(id) or story.conflict.covers(id):
		return true
	if id == "lekha" and is_instance_valid(world.crew.partner):
		return true
	if id == "driver_kostya" and is_instance_valid(world.taxi.driver):
		return true
	if id == "sanya" and (world.home_resident.at_home or not game.sanya_path.is_empty()):
		return true
	return false


func _spawn(id: String, at: Vector3) -> void:
	if not at.is_finite() or not is_instance_valid(story.street_people):
		return
	if game.people.has(id) and is_instance_valid(game.people[id]) and game.people[id].visible:
		game.people[id].hide()
		borrowed[id] = game.people[id]
	var person: Dictionary = story.population.current_profile(id)
	var actor: Node3D = story.street_people.create_resident(person)
	actor.reparent(world.regions, false)
	actor.global_position = at
	actor.call("set_person_solid", id!="brod.195")
	var direction: Vector3 = at.direction_to(game.player.global_position)
	actor.rotation.y = atan2(-direction.x,-direction.z)
	var prop := str(PROPS.get(id, ""))
	if rules.data.phase == "posters":
		prop = "receipt"
	if id == "lekha" and rules.data.phase == "load":
		prop = "parcel"
	if id == "mikhailych" and rules.data.phase == "route":
		prop = "fishers_satchel"
	var flowers: Dictionary = rules.data.cases.get("flowers", {})
	if not flowers.is_empty() and rules.data.phase in ["reckoning", "table", "cashier", "shore", "horn"]:
		var holder := "valentina" if int(flowers.pocket) == 0 or rules.data.flags.get("resolved_flowers", false) else "olya"
		if id == holder:
			prop = "flowers"
	actor.call("hold", prop)
	if id=="valentina":
		preload("res://core/passage/treats.gd").accessory(rules,actor)
	cast[id] = actor


func _stand(site: String, anchor: Vector3, id: String, index: int, at: Vector3) -> Vector3:
	if _following and id == "valentina":
		_leash.clear()
		_last_pos = at
		return _floor(at + game.player.visual.global_basis.z * 1.7, at)
	if site.begins_with("banquet_"):
		if id == "mikhailych" and site != "banquet_table":
			return world.regions.banquet_point("crew" if site == "banquet_horn" else "captain")
		var slot := index if site in ["banquet_horn", "banquet_desk"] else index + 1
		return world.regions.banquet_point("guest" + str(maxi(slot, 1)))
	if site=="store":
		var place := anchor+Vector3(-.601,.0,1.09)
		return _floor(place,place)
	if site.begins_with("poster_"):
		# Even in a car these witnesses stay on the pavement.
		var offset := 6.3 if site == "poster_pole" else -6.5
		var apron:=nav.ground(anchor+Vector3(offset-signf(offset)*1.096,.0,.394))
		apron=_floor(apron,Vector3.INF)
		if apron.is_finite() and _free(apron):
			return apron
		for z in [-1.08, 1.08, 2.1, -2.1]:
			var stand := nav.ground(anchor + Vector3(offset, 0, z))
			stand = _floor(stand, Vector3.INF)
			if stand.is_finite() and _free(stand):
				return stand
		return nav.ground(anchor + Vector3(offset, 0, -1.08))
	var suggestions: Array = AT.get(site, [])
	var shift: Vector3 = suggestions[index] if index < suggestions.size() else Vector3(.85 if index % 2 == 0 else -.85, 0, .62 + index*.15)
	var fallback := nav.ground(anchor + shift)
	for i in 8:
		var test := anchor + shift.rotated(Vector3.UP, float(i) * TAU / 8.)
		var value := _floor(test, Vector3.INF)
		if not value.is_finite() or not Reach.clear(game.get_world_3d(), value, anchor):
			continue
		if not _free(value) or value.distance_squared_to(at) < .65:
			continue
		var occupied := false
		for other: Node3D in cast.values():
			if other.global_position.distance_squared_to(value) < .72:
				occupied = true
				break
		if not occupied:
			return value
	return fallback


func _floor(at: Vector3, fallback: Vector3) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * .72, at - Vector3.UP * 1.2, 1)
	var floor_hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(ray)
	if floor_hit.is_empty() or floor_hit.normal.y < .64 or absf(floor_hit.position.y - at.y) > .46:
		return fallback
	return floor_hit.position + Vector3.UP * .016


func _free(where: Vector3) -> bool:
	var test := PhysicsShapeQueryParameters3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .3
	capsule.height = 1.69
	test.shape = capsule
	test.transform = Transform3D(Basis.IDENTITY, where + Vector3.UP * .90)
	test.collision_mask = 1 | 4
	return game.get_world_3d().direct_space_state.intersect_shape(test, 1).is_empty()


func _follow(actor: Node3D, at: Vector3, delta: float) -> void:
	if game.driving:
		actor.call("set_person_solid", false)
		actor.global_transform = game.car.passenger_seat()
		if world.crew.job.state.get("passenger_car", "") != "":
			actor.global_position += game.car.global_basis.z * .85
		actor.call("pose", 0.0, true, delta)
		_onboard = true
		_leash.clear()
		return
	if _onboard:
		_onboard = false
		var exit: Vector3 = game.car.safe_exit_point(true, at)
		actor.global_position = exit if exit.is_finite() else at + Vector3(.9,0,0)
		actor.call("set_person_solid", true)
	if _last_pos.distance_squared_to(at) > 1:
		_leash.append(at)
		_last_pos = at
		if _leash.size() > 45:
			_leash.pop_front()
	if actor.global_position.distance_squared_to(at) > 30 * 30 and not _leash.is_empty():
		var midway := _leash[maxi(0, _leash.size() - 10)]
		if _free(midway):
			actor.global_position = midway
			_leash = _leash.slice(maxi(0, _leash.size() - 9))
	while not _leash.is_empty() and actor.global_position.distance_to(_leash.front()) < 1.0:
		_leash.pop_front()
	if _leash.is_empty() or actor.global_position.distance_squared_to(at) < 2.45:
		actor.call("pose", 0.0, false, delta)
		return
	var aim: Vector3 = _leash.front()
	var speed := clampf(actor.global_position.distance_to(at) * .91, 2.4, 7.1)
	var was := actor.global_position
	actor.call("step_on_foot", aim, speed * delta)
	var movement := actor.global_position - was
	if movement.length_squared() > .00001:
		actor.rotation.y = lerp_angle(actor.rotation.y, atan2(-movement.x, -movement.z), minf(1, delta * 9.0))
	actor.call("pose", minf(speed, movement.length() / maxf(.001, delta)), false, delta)


func _poster(at: Vector3, index: int) -> void:
	var foot := nav.ground(at + Vector3(6.3 if index == 0 else -6.5, 0, 0))
	pennant = Street.billboard(world.regions,_floor(foot,foot),index)


func _show_sponsor() -> void:
	var boat: Node3D = world.regions.get_node_or_null("SouthernQuay/Avans")
	if not is_instance_valid(boat):
		return
	signboard = Node3D.new()
	signboard.name = "Midnight"
	boat.add_child(signboard)
	for side in [-1., 1.]:
		var placement := Node3D.new()
		signboard.add_child(placement)
		placement.position = Vector3(side*1.515,.46,-2.04)
		placement.rotation.y = side * PI*.5
		_mesh(placement, Vector3.ZERO, Vector3(2.43,.52,.033), "#591a49")
		for stripe in [-.219,.219]:
			_mesh(placement, Vector3(0,stripe,.022), Vector3(2.34,.032,.017), "#f2b652")
		var sign := Label3D.new()
		sign.text = "КЛУБ  «ПОЛНОЧЬ»"
		sign.pixel_size = .0046
		sign.font_size = 52
		sign.font = preload("res://ui/fonts/GolosText.ttf")
		sign.outline_size = 0
		sign.modulate = Color("#ffe6ac")
		sign.position.z = .039
		placement.add_child(sign)


func _mesh(root: Node3D, at: Vector3, dims: Vector3, html: String) -> void:
	var item := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dims
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(html)
	box.material = mat
	item.mesh = box
	item.position = at
	root.add_child(item)


func _parcel(at: Vector3, bag: bool) -> void:
	if bag:
		token = preload("res://props/lost_effects/fishers_satchel.glb").instantiate()
	else:
		token = preload("res://props/parcel.glb").instantiate()
	world.regions.add_child(token)
	token.global_position = _floor(at, at) + Vector3.UP*.15
	token.rotation.y = -.45


func _reset(reserved: Array) -> void:
	if is_instance_valid(story.street_people) and story.street_people.has_method("reserve_serial"):
		story.street_people.reserve_serial(reserved if retiring.is_empty() else reserved+[retiring])
	for actor: Node3D in cast.values():
		if is_instance_valid(actor):
			actor.hide()
			actor.queue_free()
	cast.clear()
	for actor: Node3D in borrowed.values():
		if is_instance_valid(actor):
			actor.show()
	borrowed.clear()
	for item in [pennant, token]:
		if is_instance_valid(item):
			item.hide()
			item.queue_free()
	pennant = null
	token = null
	_onboard = false


func dispose() -> void:
	_reset([])
	actors_key = ""
