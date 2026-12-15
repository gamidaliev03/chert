extends SceneTree

const Rig := preload("res://tests/camera_collision_test.gd").Rig
var rig := Rig.new()
var errors := 0
var frames := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.add_child(rig)
	# A thin sign next to a pavement, a low passage, two walls in a room.
	_box(Vector3(-.07, 1.55, -.47), Vector3(.18, 3.1, .17))
	_box(Vector3(10, 1.60, 1.3), Vector3(3.2, .77, 2.65))
	_box(Vector3(20, 1.45, .51), Vector3(5.7, 2.9, .26))
	_box(Vector3(20.57, 1.45, -.78), Vector3(.25, 2.9, 2.5))
	await physics_frame
	await physics_frame
	var player = rig.player
	player.heading = PI
	rig.reset_camera = true
	for i in 48:
		player.position = Vector3(.73 - float(i) * .026, 0, 0)
		player.pitch = -.18 + .06 * sin(i * .14)
		_frame("знак")
	rig.reset_camera = true
	player.heading = 0
	player.pitch = -.26
	player.set_crouched(true)
	player.camera_lower = .39
	for i in 60:
		player.position = Vector3(10, 0, 3.4 - float(i) * .084)
		_frame("низкий проход")
	player.set_crouched(false)
	player.camera_lower = 0
	player.position = Vector3(20, 0, 0)
	rig.visit_was_inside = true
	rig.reset_camera = true
	for i in 128:
		player.heading = i * TAU / 128
		player.pitch = -.27 + sin(i * .10) * .29
		_frame("угол комнаты")
	if not errors:
		print("Камера за плечом · %d кадров у знака, под навесом и в тесном углу." % frames)
	quit(int(errors > 0))


func _frame(place: String) -> void:
	rig._follow_camera(1.0 / 60.0)
	frames += 1
	var point := rig.camera.global_position
	var focus: Vector3 = rig.player.position + Vector3.UP * (
		1.34 - rig.player.camera_lower - (.19 if rig.visit_was_inside else 0.0))
	_check(point.distance_to(focus) > .72, place + " · камера внутри героя")
	var ray := PhysicsRayQueryParameters3D.create(focus, point, 1)
	ray.hit_from_inside = true
	_check(root.world_3d.direct_space_state.intersect_ray(ray).is_empty(), place + " · перекрыт вид")
	for corner in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
		ray.from = point
		ray.to = rig.camera.project_position(corner * root.get_visible_rect().size, rig.camera.near)
		_check(root.world_3d.direct_space_state.intersect_ray(ray).is_empty(), place + " · край камеры в стене")


func _box(at: Vector3, size: Vector3) -> void:
	var node := StaticBody3D.new()
	root.add_child(node)
	node.position = at
	var shape := BoxShape3D.new()
	shape.size = size
	var child := CollisionShape3D.new()
	child.shape = shape
	node.add_child(child)


func _check(ok: bool, context: String) -> void:
	if not ok:
		errors += 1
		if errors < 7:
			push_error(context + " · кадр %d" % frames)
