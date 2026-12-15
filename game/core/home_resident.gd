extends RefCounted

const Homes := preload("res://world/region_home_instances.gd")
const Reach := preload("res://core/interaction_reach.gd")
const NEAR_DISTANCE := 38.0

var at_home := false
var _actor: Node3D
var _address: String
var _prior_transform: Transform3D
var _prior_seated := false
var _seat_transform: Transform3D
var host: Node3D
var host_id := ""
var _name := ""
var _night := -1
var _host_heading := .0
var _house: Node3D
var _welcomed := false
var _served := false


func _init(game, population) -> void:
	_actor = game.people.sanya
	_address = population.people.sanya.home_id


func update(game, friday, regions: Node3D) -> void:
	_update_host(game, friday, regions)
	if not friday.room.is_empty() or game.visit_was_inside or not game.sanya_path.is_empty():
		_restore_sanya()
		return
	var porch: Vector3 = regions.home(_address)
	if not porch.is_finite() or game.player.global_position.distance_squared_to(porch) > NEAR_DISTANCE * NEAR_DISTANCE:
		_restore_sanya()
		return
	var schedule: Dictionary = friday.population.at(int(friday.absolute_minute), "sanya")
	if (schedule.get("activity") != "home" or friday.street_people._reserved.has("sanya")
		or friday.street_people._unavailable("sanya")):
		_restore_sanya()
		return
	var house := Homes.find(regions, _address)
	if not is_instance_valid(house) or not house.is_visible_in_tree():
		_restore_sanya()
		return
	if at_home:
		return
	# ChairA is opposite the visitor, leaving the kitchen action and the aisle clear.
	var chair := house.get_node("Fixed/ChairA") as Node3D
	var floor_shape := house.get_node("Fixed/Floor") as CollisionShape3D
	var floor_box := floor_shape.shape as BoxShape3D
	var seat := chair.position
	seat.y = floor_shape.position.y + floor_box.size.y * 0.5
	_prior_transform = _actor.transform
	_prior_seated = not game.sanya_at_stop
	_actor.global_transform = house.global_transform * Transform3D(Basis(Vector3.UP, PI), seat)
	_seat_transform = _actor.transform
	_actor.call("pose", 0.0, true, 0.0)
	at_home = true


func restore() -> void:
	_release_host()
	_restore_sanya()


func _restore_sanya() -> void:
	if not at_home:
		return
	at_home = false
	# Starting or loading a campaign can already have reassigned the shared actor.
	if is_instance_valid(_actor) and _actor.transform.is_equal_approx(_seat_transform):
		_actor.transform = _prior_transform
		_actor.call("pose", 0.0, _prior_seated, 0.0)


func _release_host() -> void:
	if is_instance_valid(host) and host != _actor:
		host.hide()
		host.queue_free()
	host = null
	_house = null
	host_id = ""
	_name = ""
	_night = -1
	_welcomed = false
	_served = false


func _update_host(game, friday, regions: Node3D) -> void:
	var region = friday.region
	var visit: Dictionary = region.state.get("guest_visit", {})
	var now := int(friday.absolute_minute)
	var id := str(visit.get("host", ""))
	var street = friday.street_people
	if (id.is_empty() or now >= int(visit.until) or not friday.room.is_empty()
		or game.visit_was_inside or game.driving or region.in_transit()
		or street._unavailable(id) or street._reserved.has(id) or friday.conflict.covers(id)
		or region.pursuit.cast.has(id)):
		_release_host()
		return
	var address := str(visit.address)
	var porch: Vector3 = regions.home(address)
	if not porch.is_finite() or game.player.global_position.distance_squared_to(porch) >= 13 * 13:
		_release_host()
		return
	if id == host_id and is_instance_valid(host) and host.is_visible_in_tree() and _night == int(visit.until):
		return
	_release_host()
	var house := Homes.find(regions, address)
	var profile: Dictionary = friday.population.current_profile(id)
	if not is_instance_valid(house) or not house.is_visible_in_tree() or profile.is_empty():
		return
	if id == "sanya":
		if not at_home or not _actor.is_visible_in_tree():
			return
		host = _actor
	else:
		street.withdraw([id])
		host = street.create_resident(profile)
		host.reparent(house, false)
		var chair := house.get_node("Fixed/ChairB" if address == _address else "Fixed/ChairA") as CollisionShape3D
		var floor_shape := house.get_node("Fixed/Floor") as CollisionShape3D
		var seat := chair.position
		seat.y = floor_shape.position.y + (floor_shape.shape as BoxShape3D).size.y * .5
		host.position = seat
		host.rotation.y = .0 if address == _address else PI
		host.set_meta("chair_heading", host.rotation.y)
		host.call("hold", "")
		host.call("pose", .0, true, .0)
		host.set_meta("seated", true)
	_house = house
	host_id = id
	_name = str(profile.name)
	_night = int(visit.until)
	_host_heading = host.rotation.y
	_served = bool(visit.meal)


func speaker(name: String) -> Node3D:
	if name in [host_id, _name] and is_instance_valid(host) and host.is_visible_in_tree():
		return host
	return null


func nearby(game) -> String:
	if not _welcomed or not is_instance_valid(host) or not host.is_visible_in_tree():
		return ""
	var at: Vector3 = game.player.global_position
	var there := host.global_position
	if (at.distance_squared_to(there) < 2.28 * 2.28
		and game.camera.is_position_in_frustum(there + Vector3.UP * 1.17)
		and Reach.clear(game.get_world_3d(), at, there)):
		return host_id
	return ""


func animate(game, friday, delta: float) -> void:
	if not is_instance_valid(host) or not host.is_visible_in_tree() or not is_instance_valid(_house):
		return
	var visit: Dictionary = friday.region.state.get("guest_visit", {})
	if visit.get("host", "") != host_id or int(friday.absolute_minute) >= _night:
		_release_host()
		return
	var street = friday.street_people
	if not _welcomed and visit.entered:
		_welcomed = true
		var line: String = ["Садись, пока картошка горячая.", "Чай будешь? Кружка на столе.",
			"С дивана только газету убери.", "Свет в прихожей оставь."][posmod(host_id.hash(), 4)]
		if host_id == "sanya":
			line = "Проездной под кружкой не намочи!"
		street._say(host, line, "wave", "kind")
		street.circle.introduce(host_id, str(visit.address), int(friday.absolute_minute))
		street.memories[host_id].address_known = true
		game._save()
	elif not _served and visit.meal:
		_served = true
		street._say(host, "Ещё хлеба? Я рядом положу.", "give", "kind")
	# The shared Sanya already receives a seated pose in the main cast.
	if host == _actor:
		return
	var offset: Vector3 = _house.to_local(game.player.global_position) - host.position
	if offset.length_squared() > .05:
		var yaw := atan2(-offset.x, -offset.z)
		var turn := clampf(angle_difference(_host_heading, yaw), -.62, .62)
		host.rotation.y = rotate_toward(host.rotation.y, _host_heading + turn, delta * 2.41)
	host.call("pose", .0, true, delta)
