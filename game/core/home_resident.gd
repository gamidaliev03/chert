extends RefCounted

const Homes := preload("res://world/region_home_instances.gd")
const NEAR_DISTANCE := 38.0

var at_home := false
var _actor: Node3D
var _address: String
var _prior_transform: Transform3D
var _prior_seated := false
var _seat_transform: Transform3D


func _init(game, population) -> void:
	_actor = game.people.sanya
	_address = population.people.sanya.home_id


func update(game, friday, regions: Node3D) -> void:
	if not friday.room.is_empty() or game.visit_was_inside or not game.sanya_path.is_empty():
		restore()
		return
	var porch: Vector3 = regions.home(_address)
	if not porch.is_finite() or game.player.global_position.distance_squared_to(porch) > NEAR_DISTANCE * NEAR_DISTANCE:
		restore()
		return
	var schedule: Dictionary = friday.population.at(int(friday.absolute_minute), "sanya")
	if schedule.get("activity") != "home":
		restore()
		return
	var house := Homes.find(regions, _address)
	if not is_instance_valid(house) or not house.is_visible_in_tree():
		restore()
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
	if not at_home:
		return
	at_home = false
	# Starting or loading a campaign can already have reassigned the shared actor.
	if is_instance_valid(_actor) and _actor.transform.is_equal_approx(_seat_transform):
		_actor.transform = _prior_transform
		_actor.call("pose", 0.0, _prior_seated, 0.0)
