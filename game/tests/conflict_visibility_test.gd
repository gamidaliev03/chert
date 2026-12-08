extends SceneTree

const Conflict := preload("res://core/conflict_play.gd")
const Incidents := preload("res://sim/incidents.gd")
const Walker := preload("res://core/walker.gd")

class Feedback extends RefCounted:
	func message(_text: String) -> void:
		pass
	func speak(_line: String) -> void:
		pass

class Game extends Node3D:
	var dinner := {"state": {"population_seed": 2451}}
	var player := Walker.new()
	var hud := Feedback.new()
	var sound := Feedback.new()
	func _ready() -> void:
		add_child(player)
		player.visual = Node3D.new()
		player.add_child(player.visual)
	func _actor(_model: String, parent: Node, at: Vector3, yaw: float) -> Node3D:
		var actor := Node3D.new()
		parent.add_child(actor)
		actor.global_position = at
		actor.rotation.y = yaw
		return actor
	func _update_props() -> void:
		pass
	func _save() -> void:
		pass

class Ground extends Node3D:
	func height_at(_x: float, _z: float) -> float:
		return 0.0

class StreetPeople extends Node3D:
	var actors := {}

class Memories extends RefCounted:
	var last := []
	func observe(_kind: String, _site: String, _minute: int, observers: Array, _details: Dictionary) -> void:
		last = observers

class Story extends Node3D:
	var game: Game
	var campaign := preload("res://sim/campaign.gd").new({})
	var region: Node
	var landscape := Ground.new()
	var street_people := StreetPeople.new()
	var population := Memories.new()
	var cast := {}
	var room := ""
	var rooms: Node
	var absolute_minute := 600
	func _ready() -> void:
		add_child(landscape)
		add_child(street_people)
	func _change_room(place: String, _entering: bool) -> void:
		room = place

var failures := 0
var game := Game.new()
var story := Story.new()
var conflict: Conflict


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	root.add_child(game)
	story.game = game
	game.add_child(story)
	conflict = Conflict.new(story)
	await _street_witnesses()
	await _club_and_patrol()
	if failures == 0:
		print("Свидетели и патруль: обзор, физическое укрытие, сумерки, комната и задержание проверены.")
	quit(failures)


func _street_witnesses() -> void:
	_witness("front", Vector3(0, 0, 3), 0.0)
	_witness("back", Vector3(2, 0, 3), PI)
	_witness("wall", Vector3(-3, 0, 0), -PI / 2.0)
	_witness("distant", Vector3(0, 0, 8.5), 0.0)
	_wall(Vector3(-1.6, 1.2, 0), Vector3(.24, 2.4, 2.7))
	await physics_frame
	await physics_frame
	_finish("test-street", [.5, 0.0, 0.0], [])
	var observations: Dictionary = conflict.incidents.data.events[Incidents.incident_id("test-street", "victim")].observations
	_check(observations.has("front") and observations.has("distant"), "Днём открытая улица видна до края группы")
	_check(not observations.has("back") and not observations.has("wall"), "Спина и стена исключают очевидца")
	_check(story.population.last == ["victim", "front", "distant"], "Память района получает только очевидцев")
	story.absolute_minute = 1400
	_finish("test-street-dark", [.5, 0.0, 0.0], [])
	_check(conflict.incidents.memory("test-street-dark", "distant").is_empty(), "В темноте дальний очевидец не различает героя")


func _club_and_patrol() -> void:
	var inside := Vector3(0, 0, -12000)
	var entrance := Vector3(70, 0, 80)
	game.player.global_position = inside
	story.room = "club"
	story.cast["olya"] = game._actor("", story, inside + Vector3.BACK * 3, 0.0)
	story.cast["boss"] = game._actor("", story, inside + Vector3.BACK * 4, 0.0)
	_witness("street_at_same_coords", inside + Vector3.BACK * 2, 0.0)
	var encounter := _reportable_encounter()
	_finish(encounter, [.5, 0.0, inside.z], [entrance.x, entrance.y, entrance.z])
	var id := Incidents.incident_id(encounter, "victim")
	_check(not conflict.incidents.memory(id, "olya").is_empty(), "Очевидец в той же комнате запомнил героя")
	_check(conflict.incidents.memory(id, "ambulance_chief").is_empty()
		and conflict.incidents.memory(id, "street_at_same_coords").is_empty(), "Наблюдатели из другой комнаты и с улицы исключены")
	var report: Dictionary = conflict.state.reports.get(id, {})
	_check(report.get("point") == [entrance.x, entrance.y, entrance.z], "Заявление указывает на вход с улицы")
	conflict._advance_reports(story.absolute_minute + 7)
	_check(report.get("status") == "waiting", "Заявление не появляется сразу")
	conflict._advance_reports(story.absolute_minute + 8)
	_check(report.get("status") == "called", "Вызов через восемь игровых минут")
	conflict._advance_reports(story.absolute_minute + 20)
	_check(report.get("status") == "filed", "Заявление через двенадцать минут после вызова")

	story.absolute_minute += 20
	story.room = ""
	game.player.global_position = entrance + Vector3.BACK * 5.0
	_tick(4)
	if not is_instance_valid(conflict.officer):
		_check(false, "Патруль должен появиться у входа даже до открытия региона")
		return
	_check(conflict.officer.global_position.distance_to(entrance) < 3.0
		and not conflict._last_seen.is_finite(), "Патруль у входа не видит героя за спиной")

	game.player.global_position = entrance
	game.player.visual.rotation.y = PI
	var high := _wall(entrance + Vector3(0, 1.3, 1.3), Vector3(2.5, 2.6, .25))
	await physics_frame
	await physics_frame
	_tick(18)
	_check(not conflict._last_seen.is_finite() and conflict.noticed == 0.0, "Сплошная стена перекрывает обзор при готовом заявлении")
	high.queue_free()
	await physics_frame
	await physics_frame
	conflict.officer.rotation.y = 0.0
	_tick(5)
	_check(conflict._last_seen == entrance and conflict.noticed > 0.0, "Открытая линия к лицу запускает опознание")
	var low := _wall(entrance + Vector3(0, .57, .48), Vector3(2.5, 1.14, .18))
	game.player.global_position = entrance + Vector3.RIGHT * .36
	game.player.set_crouched(true)
	await physics_frame
	await physics_frame
	_tick(6)
	_check(conflict._last_seen == entrance and conflict.noticed == 0.0
		and str(conflict.incidents.data.active).is_empty(), "Присед за низкой стеной прерывает опознание, патруль хранит прежнюю точку")
	low.queue_free()
	await physics_frame
	await physics_frame
	game.player.set_crouched(false)
	_tick(14)
	_check(story.room.is_empty(), "После укрытия прежнее время опознания не переносится")
	_tick(4)
	_check(story.room == "custody" and conflict.incidents.data.active == id, "Непрерывное опознание завершает задержание")


func _reportable_encounter() -> String:
	var preview := Incidents.new({"population_seed": 2451})
	for n in range(100):
		var encounter := "test-club-%d" % n
		if preview.finish_fight("victim", encounter, [], {}, story.absolute_minute).will_report:
			return encounter
	push_error("Не найдена контрольная запись с заявлением")
	return ""


func _finish(encounter: String, point: Array, exterior: Array) -> void:
	conflict.state.active = {"id": encounter, "victim": "victim", "room": story.room,
		"site": "test", "point": point, "street_point": exterior, "named": true, "last_action": "reply"}
	conflict._finish(true)


func _tick(count: int) -> void:
	for n in count:
		conflict._watch(.10, story.absolute_minute)


func _witness(id: String, at: Vector3, yaw: float) -> void:
	story.street_people.actors[id] = {"actor": game._actor("", story.street_people, at, yaw)}


func _wall(at: Vector3, size: Vector3) -> StaticBody3D:
	var obstacle := StaticBody3D.new()
	game.add_child(obstacle)
	obstacle.global_position = at
	var box := BoxShape3D.new()
	box.size = size
	var collision := CollisionShape3D.new()
	collision.shape = box
	obstacle.add_child(collision)
	return obstacle


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
