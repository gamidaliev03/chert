extends SceneTree

class Rig extends "res://core/main.gd":
	func _ready() -> void:
		add_child(player)
		add_child(camera)
		add_child(friday)
		for unused in [car, hud, sound, dressing, traffic, street_games, album, downhill]:
			unused.free()
		camera.near = .1
		camera.fov = 63.0
		camera.make_current()

	func _process(_delta: float) -> void:
		pass

	func _physics_process(_delta: float) -> void:
		pass

var rig := Rig.new()
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	root.size = Vector2i(1280, 720)
	root.add_child(rig)
	_box(Vector3(.69, 1.5, 3.8), Vector3(.24, 3, 2.4))
	_box(Vector3(0, 1.5, 5.05), Vector3(1.4, 3, .2))
	for side in [-1.0, 1.0]:
		_box(Vector3(20 + side * .89, 1.5, 1.6), Vector3(1.0, 3.0, .32))
	_box(Vector3(20, 2.59, 1.6), Vector3(1.0, 2.0, .32))
	_box(Vector3(20, 1.25, 2.4), Vector3(.6, 2.0, .2), 2)
	_box(Vector3(20, 1.25, 3.1), Vector3(.6, 2.0, .2), 4)
	await physics_frame
	await physics_frame

	rig.player.position = Vector3.ZERO
	rig._follow_camera(1.0 / 60.0)
	var aim := Vector3(0, 1.34, 0)
	_check(_near_clear(), "Угол стены попал на ближнюю плоскость")
	_check(rig.camera.position.distance_to(aim) < 3.7, "Камера должна сжаться в углу до касания центра")
	for frame in 32:
		rig.player.heading = frame * .055
		rig._follow_camera(1.0 / 60.0)
		_check(_near_clear(), "Камера пересекла стену при повороте со сглаживанием")

	var doorway := Vector3(20, 1.25, 0)
	var clear_end := doorway + Vector3.BACK * 4.0
	_check(_frame(doorway, clear_end) == clear_end, "В центре прохода камера должна миновать героя и транспорт")
	var jamb := doorway + Vector3.RIGHT * .345
	_check(_frame(jamb, jamb + Vector3.BACK * 3.9).z < 1.44 and _near_clear(), "Боковой край камеры должен обходить косяк")
	var lintel := Vector3(20, 1.55, 0)
	_check(_frame(lintel, lintel + Vector3.BACK * 3.9).z < 1.44 and _near_clear(), "Верхний край камеры должен обходить притолоку")
	var near_jamb := Vector3(20.31, 1.25, 1.49)
	_check(_frame(near_jamb, near_jamb + Vector3.LEFT * .31).x < 20.01 and _near_clear(),
		"Камера должна выйти от косяка в свободную сторону при касании в начале")
	_check(_frame(near_jamb, near_jamb + Vector3.RIGHT * 1.5) == near_jamb,
		"Касание в начале не позволяет камере пройти сквозь косяк")
	if failures == 0:
		print("Камера: угол, 32 поворота, открытая дверь, косяк, притолока и маски коллизий проверены.")
	quit(failures)


func _frame(aim: Vector3, end: Vector3) -> Vector3:
	rig.camera.position = rig._camera_end(aim, end)
	if rig.camera.position.distance_squared_to(aim) > .001:
		rig.camera.look_at(aim)
	return rig.camera.position


func _near_clear() -> bool:
	var space := root.world_3d.direct_space_state
	var viewport := root.get_visible_rect().size
	for corner in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
		var at := rig.camera.project_position(corner * viewport, rig.camera.near)
		var ray := PhysicsRayQueryParameters3D.create(rig.camera.position, at, 1)
		ray.hit_from_inside = true
		if not space.intersect_ray(ray).is_empty():
			return false
	return true


func _box(at: Vector3, size: Vector3, layer := 1) -> void:
	var wall := StaticBody3D.new()
	wall.collision_layer = layer
	root.add_child(wall)
	wall.position = at
	var shape := BoxShape3D.new()
	shape.size = size
	var holder := CollisionShape3D.new()
	holder.shape = shape
	wall.add_child(holder)


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)
