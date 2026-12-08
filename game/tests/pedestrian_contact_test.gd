extends SceneTree

const Person := preload("res://characters/actor.gd")
const Walker := preload("res://core/walker.gd")
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var first := Person.new()
	var second := Person.new()
	var walker := Walker.new()
	root.add_child(first)
	root.add_child(second)
	root.add_child(walker)
	first.position = Vector3(-1.8, 0, 0)
	second.position = Vector3.ZERO
	walker.position = Vector3(0, 0, 2)
	first.set_person_solid(true)
	second.set_person_solid(true)
	var wall := StaticBody3D.new()
	root.add_child(wall)
	wall.position = Vector3(2.0, 1, 0)
	var shape := BoxShape3D.new()
	shape.size = Vector3(.3, 2, 20)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	wall.add_child(collider)
	await physics_frame
	await physics_frame
	var closest := INF
	for i in 180:
		first.step_on_foot(Vector3(5, 0, 0), .05)
		closest = minf(closest, first.position.distance_to(second.position))
	check(closest > .54, "resident bodies crossed")
	check(first.position.x > 1.1 and first.position.x < 1.60, "resident did not go around person and stop at facade")
	var hit := walker.move_and_collide(Vector3.FORWARD * 4.0)
	check(hit != null and hit.get_collider() == second, "walker passed through standing person")
	var stopped := walker.position.z
	second.hide()
	await physics_frame
	check(walker.move_and_collide(Vector3.FORWARD * 1.5) == null, "invisible actor blocks walking")
	print("PEDESTRIAN_CONTACT minimum centres %.3f m, facade x %.3f, walker stopped %.3f m; failures %d" % [closest, first.position.x, stopped, failures])
	for object in [first, second, walker, wall]:
		object.free()
	quit(int(failures > 0))


func check(ok: bool, step: String) -> void:
	if not ok:
		failures += 1
		push_error(step)
