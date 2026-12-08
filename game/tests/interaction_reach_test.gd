extends SceneTree

const Reach := preload("res://core/interaction_reach.gd")
const Venues := preload("res://world/venue_anchors.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var venues := Venues.new()
	root.add_child(venues)
	var wall := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.12, 2.4, 2.8)
	collision.shape = shape
	wall.position = Vector3(0, 1.2, 0)
	wall.add_child(collision)
	root.add_child(wall)
	await physics_frame
	await physics_frame
	var hero := Vector3(-0.5, 0, 0)
	venues._active["gym"] = {}
	venues._venues["gym"] = {"point": Vector3(0.45, 0, 0), "inside": Vector3(0.9, 0, 0)}
	var ok := venues.nearest(hero, 2.2, true).is_empty() and venues.nearest(hero, 2.2) == "gym"
	venues._venues["theatre"] = {"point": Vector3(-1.8, 0, 0), "inside": Vector3(-1.9, 0, 0)}
	venues._active["theatre"] = {}
	ok = ok and venues.nearest(hero, 2.2, true) == "theatre"
	wall.queue_free()
	await physics_frame
	await physics_frame
	ok = ok and venues.nearest(hero, 2.2, true) == "gym"
	venues._active.clear()
	venues.queue_free()
	await process_frame
	print("Interaction reach: wall blocks action, visible alternative, open passage: ", ok)
	quit(0 if ok else 1)
