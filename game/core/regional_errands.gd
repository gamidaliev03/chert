extends RefCounted

const Errands := preload("res://sim/regional_errands.gd")
const Reach := preload("res://core/interaction_reach.gd")
const PREFIX := "errand:"
const NOTICE_DISTANCE := 32.0
const REACH := 1.85
const HAND_PROPS := {
	"keys": preload("res://props/sanya_keys.glb"),
	"receipt": preload("res://props/receipt.glb"),
	"parcel": preload("res://props/parcel.glb"),
}

var world
var game
var story
var rules: Errands
var _scenes := {}
var _places := {}
var _built_minute := -1
var _carried: Node3D
var _prop_kind := ""


func _init(district) -> void:
	world = district
	game = district.game
	story = district.friday
	rules = Errands.new(game.dinner.state, story.population)


func dispose() -> void:
	if is_instance_valid(_carried):
		_carried.get_parent().remove_child(_carried)
		_carried.queue_free()


func update(delta: float) -> void:
	_refresh()
	_update_cargo()
	var player_at: Vector3 = game.player.global_position
	var nearby := {}
	if story.room.is_empty() and not world.in_transit():
		for id: String in _places:
			var info: Dictionary = _places[id]
			if info.available and player_at.distance_squared_to(info.at) <= NOTICE_DISTANCE * NOTICE_DISTANCE:
				nearby[id] = info
	for id: String in _scenes.keys():
		var scene: Dictionary = _scenes[id]
		if not is_instance_valid(scene.actor):
			_scenes.erase(id)
			continue
		if not nearby.has(id) or nearby[id].phase != scene.phase:
			if story.conflict != null and story.conflict.covers(scene.person):
				continue
			scene.actor.hide()
			scene.actor.queue_free()
			_scenes.erase(id)
	for id: String in nearby:
		if not _scenes.has(id):
			_spawn(id, nearby[id])
		var current: Dictionary = _scenes.get(id, {})
		if not current.is_empty():
			story.street_people.withdraw([current.person])
			if story.conflict == null or not story.conflict.covers(current.person):
				current.actor.call("pose", 0.0, false, delta)


func spot(at: Vector3) -> String:
	_refresh()
	var closest := REACH * REACH
	var selected := ""
	for id: String in _scenes:
		var info: Dictionary = _places.get(id, {})
		if info.is_empty() or not info.available:
			continue
		var scene: Dictionary = _scenes[id]
		if scene.phase != info.phase or not is_instance_valid(scene.actor):
			continue
		var distance := at.distance_squared_to(info.at)
		if distance < closest and Reach.clear(game.get_world_3d(), at, info.at):
			closest = distance
			selected = PREFIX + id
	return selected


func prompt(key: String) -> String:
	var info: Dictionary = _places.get(key.trim_prefix(PREFIX), {})
	return "" if info.is_empty() else "E · " + str(info.caption)


func interact(key: String) -> bool:
	if key != spot(game.player.global_position):
		return false
	var id := key.trim_prefix(PREFIX)
	var info: Dictionary = _places[id]
	var actor: Node3D = _scenes[id].actor
	var toward: Vector3 = game.player.global_position - actor.global_position
	if Vector2(toward.x, toward.z).length_squared() > .01:
		actor.rotation.y = atan2(-toward.x, -toward.z)
	var resident: Dictionary = story.population.people[info.person]
	var rows := []
	for option: Dictionary in info.options:
		rows.append([option.label, _act.bind(id, info.phase, option.id)])
	rows.append(["Отойти", game._close])
	game._open("errand", str(info.title), str(resident.name), str(info.line), rows)
	return true


func pins() -> Array:
	_refresh()
	var result := []
	for id: String in _places:
		var info: Dictionary = _places[id]
		result.append({"id": id, "title": info.title, "summary": info.summary, "at": info.at,
			"town": info.town, "status": info.phase})
	return result


func track(id: String) -> bool:
	if not rules.track(id):
		return false
	game._save()
	return true


func journal() -> Array:
	_refresh()
	return rules.journal(int(story.absolute_minute))


func marker() -> Dictionary:
	_refresh()
	var chosen: Dictionary = _places.get(str(rules.data.tracked), {})
	if chosen.is_empty() or chosen.phase == "resolved":
		return {}
	return {"name": str(chosen.caption), "at": chosen.at}


func _act(id: String, phase: String, verb: String) -> void:
	if spot(game.player.global_position) != PREFIX + id:
		return
	var ok := rules.act(id, phase, verb, int(story.absolute_minute))
	if not rules.last_line.is_empty():
		game.hud.message(rules.last_line)
	if not ok:
		return
	_built_minute = -1
	_refresh()
	game._save()
	if _places.get(id, {}).get("phase") != phase or not interact(PREFIX + id):
		game._close()


func _update_cargo() -> void:
	var kind := rules.cargo()
	if kind == _prop_kind and (kind.is_empty() or is_instance_valid(_carried)):
		return
	if is_instance_valid(_carried):
		_carried.get_parent().remove_child(_carried)
		_carried.queue_free()
	_carried = null
	_prop_kind = kind
	if not HAND_PROPS.has(kind) or not is_instance_valid(game.player.visual):
		return
	var hand: Node3D = game.player.visual.find_child("ElbowL_hero", true, false)
	if not is_instance_valid(hand):
		return
	_carried = HAND_PROPS[kind].instantiate()
	_carried.name = "ErrandProp"
	hand.add_child(_carried)
	_carried.position = Vector3(-.03, -.29, .05)
	_carried.rotation.y = -PI / 2.0


func _refresh() -> void:
	var minute := int(story.absolute_minute)
	if minute == _built_minute:
		return
	_built_minute = minute
	var changed := rules.advance(minute)
	_places.clear()
	for id: String in rules.ids():
		var info := rules.view(id, minute)
		if info.is_empty() or not story.population.people.has(info.person):
			continue
		var at := _anchor(info.anchor, info.offset)
		if at.is_finite():
			info.at = at
			_places[id] = info
	if changed:
		game._save()


func _anchor(key: String, offset: Vector2) -> Vector3:
	var parts := key.split(":")
	var at := Vector3.INF
	match parts[0]:
		"site":
			at = world.regions.site(parts[1])
		"town":
			at = world.regions.point(parts[1], parts[2])
		"stop":
			at = world.regions.stop(parts[1])
	if at.is_finite() and offset != Vector2.ZERO:
		at += Vector3(offset.x, 0, offset.y)
		at.y = world.regions.height_at(at.x, at.z)
	return at


func _spawn(id: String, info: Dictionary) -> void:
	if not is_instance_valid(story.street_people):
		return
	var resident: Dictionary = story.population.people[info.person]
	story.street_people.withdraw([info.person])
	var actor: Node3D = story.street_people.create_resident(resident)
	actor.reparent(world.regions, false)
	var stand: Vector3 = info.at + Vector3(0, 0, -0.68)
	stand.y = world.regions.height_at(stand.x, stand.z)
	var ray := PhysicsRayQueryParameters3D.create(stand + Vector3.UP, stand - Vector3.UP * .6, 1)
	var floor: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(ray)
	if not floor.is_empty() and floor.normal.y > .64 and absf(floor.position.y - stand.y) < .4:
		stand.y = floor.position.y
	actor.global_position = stand
	actor.rotation.y = PI
	actor.call("hold", str(info.prop))
	var sign := Label3D.new()
	sign.text = str(info.caption)
	sign.position.y = 2.10
	sign.font_size = 24
	sign.pixel_size = .007
	sign.modulate = Color("#f6e2a8")
	sign.outline_size = 6
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	actor.add_child(sign)
	_scenes[id] = {"actor": actor, "phase": info.phase, "person": info.person}
