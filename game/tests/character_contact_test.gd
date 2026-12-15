extends SceneTree

## Real world movement, including different actor proportions. An animation
## preview that walks on the spot cannot catch yaw drift or a tilted outsole.
const Rig := preload("res://characters/street_skin.gd")
const Grip := preload("res://characters/tv_grip.gd")
const PADS := [Vector3(-.042,-.0805,-.154), Vector3(.042,-.0805,-.154),
		Vector3(-.042,-.0805,.073), Vector3(.042,-.0805,.073)]
var errors := 0
var samples := 0
var worst_slide := .0
var worst_gap := .0
var peak_hand := .0
var surface := Vector2.ZERO


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ground := StaticBody3D.new()
	root.add_child(ground)
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(120., .4, 120.)
	collision.shape = box
	collision.position.y = -.2
	ground.add_child(collision)
	var player := CharacterBody3D.new()
	root.add_child(player)
	var hero := Rig.new()
	player.add_child(hero)
	hero.setup("hero")
	var neighbour := Rig.new()
	root.add_child(neighbour)
	neighbour.setup("tenant")
	neighbour.set_meta("resident_id", "brod.034")
	neighbour.proportions(1.054, 1.071, .94)
	neighbour.personality("brod.034", 58)
	neighbour.batch_street_rig()
	neighbour.set_person_solid(true)
	for slope: Vector2 in [Vector2(.14, -.19), Vector2(.04, .25), Vector2.ZERO]:
		surface = slope
		var normal := Vector3(-slope.x, 1., -slope.y).normalized()
		ground.basis = Basis(Quaternion(Vector3.UP, normal))
		await physics_frame
		await physics_frame
		for rate: int in [30, 60, 120]:
			for actor: Rig in [hero, neighbour]:
				_travel(actor, rate, 1.63, Vector3.FORWARD)
				_travel(actor, rate, 6.25, Vector3.FORWARD)
				if slope == Vector2.ZERO:
					_travel(actor, rate, 3.25, Vector3.FORWARD, 2.58)
					_travel(actor, rate, 1.65, Vector3.RIGHT)
					_travel(actor, rate, 2.4, Vector3.BACK)
	_transition(hero)
	_transition(neighbour)
	_contact(hero)
	_materials(hero)
	_lod(neighbour)
	_check(samples > 700 and worst_slide < .002 and worst_gap < .003, "Нарушен контакт подошвы с покрытием")
	print("Опора · 30/60/120 Гц · %d отсчётов · сдвиг %.3f мм · зазор %.3f мм · кисть %.2f м/с · ошибок %d" %
		[samples, worst_slide * 1000., worst_gap * 1000., peak_hand, errors])
	neighbour.free()
	player.free()
	ground.free()
	quit(errors)


func _travel(actor: Rig, rate: int, speed: float, direction: Vector3, turn := .0) -> void:
	var dt := 1. / rate
	var body: Node3D = actor.get_parent_node_3d() if actor._id == "hero" else actor
	var at := Vector3(.0, .0, 6.)
	actor.rotation = Vector3.ZERO
	actor.pose(.0, false, .0)
	var support: Array[Vector3] = [Vector3.INF, Vector3.INF]
	for frame in rate * 3:
		actor.rotation.y += dt * turn
		at += direction.rotated(Vector3.UP, actor.rotation.y) * speed * dt
		at.y = at.x * surface.x + at.z * surface.y
		body.global_position = at
		actor.locomotion(.0, true, turn / 6., .0)
		actor.walk_at(speed, 4., dt)
		if frame < rate:
			continue
		for i in 2:
			var phase := fposmod(actor._gait + i * .5, 1.) / actor._stride.contact
			if phase < .2 or phase > .73:
				support[i] = Vector3.INF
				continue
			var foot: Node3D = actor._feet[i]
			if not support[i].is_finite():
				support[i] = foot.global_position
			samples += 1
			worst_slide = maxf(worst_slide, support[i].distance_to(foot.global_position))
			for pad: Vector3 in PADS:
				var p := foot.to_global(pad)
				worst_gap = maxf(worst_gap, absf(p.y - surface.x * p.x - surface.y * p.z))


func _transition(actor: Rig) -> void:
	var dt := 1. / 60.
	actor.locomotion(.0, true, .0, .0)
	var hand := actor._prop.global_position
	var feet: Array[Vector3] = [actor._feet[0].global_position, actor._feet[1].global_position]
	var fastest := .0
	for frame in 210:
		match frame:
			24: actor.hold("phone")
			52: actor.hold("parcel")
			83: actor.hold("")
			109: actor.gesture("nod")
		actor.pose(.0, frame >= 8 and frame < 78, dt)
		peak_hand = maxf(peak_hand, hand.distance_to(actor._prop.global_position) / dt)
		hand = actor._prop.global_position
		for i in 2:
			var ankle := actor._feet[i].global_position
			fastest = maxf(fastest, ankle.distance_to(feet[i]) / dt)
			if frame > 157:
				_check(ankle.distance_to(feet[i]) < .001, "Стопа смещается при дыхании")
			feet[i] = ankle
	_check(fastest < 7.5 and peak_hand < 9., "Рывок при остановке, посадке или смене предмета")
	var arrays := actor._body.mesh.surface_get_arrays(0)
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var hinges := 0
	for i in range(1, weights.size(), 4):
		if weights[i] > .03:
			hinges += 1
	_check(hinges > 35, "Нет перехода ткани на локтях и коленях")


func _contact(actor: Rig) -> void:
	actor.shelter(true, false)
	actor.hold("tv/1/92")
	for i in 20:
		actor.pose(.0, false, 1./60.)
	var box := actor._prop.get_child(0) as Node3D
	_check(box.global_basis.y.dot(Vector3.UP) > .99, "Корпус телевизора унаследовал поворот кисти")
	for i in 2:
		var target := box.to_global(Vector3(.363 if i == 0 else -.363, .110, -.093))
		var palm := actor._elbows[i].to_global(Grip.PALMS[i])
		_check(palm.distance_to(target) < .03, "Ладонь потеряла опору под телевизором")
	actor.hold("")
	actor.shelter(false, false)
	actor.set_wetness(.57)
	_check(is_equal_approx(actor._wetness, .6) and actor._soaked == .0, "Дождь занял свободную руку")
	actor.set_wetness(.0)


func _materials(actor: Rig) -> void:
	# The first torso surface is not guaranteed to be the skin atlas.
	# Exercise both imported and GPU-batched material orders.
	var source := Rig.MODELS.hero.instantiate() as Node3D
	var head := source.find_child("Mesh_Head_hero", true, false) as MeshInstance3D
	var skin := head.mesh.surface_get_material(0) as StandardMaterial3D
	var face := actor._body.get_active_material(0)
	var coat := actor._body.get_active_material(1)
	if face is ShaderMaterial:
		_check(face.get_shader_parameter("cloth") == skin.albedo_texture, "Кожа потеряла атлас")
		actor.set_wetness(1.)
		var wet := actor._body.get_active_material(1) as ShaderMaterial
		_check(wet != coat and wet.get_shader_parameter("rain") == 1., "Нет отдельной намокшей ткани")
		actor.set_wetness(.0)
		_check(actor._body.get_active_material(1) == coat, "Сухая одежда не вернулась")
	else:
		_check(face == skin and coat != skin, "Олимпийка перепутана с кожей")
	source.free()


func _lod(actor: Rig) -> void:
	for distance: float in [6., 13., 25., 40.]:
		var steps := 0
		for i in 120:
			var previous := actor._gait
			actor.global_position.z -= 1.65 / 60.
			actor.walk_at(1.65, distance * distance, 1./60.)
			steps += int(not is_equal_approx(previous, actor._gait))
		var expected := 120 if distance < 9. else 48 if distance < 19. else 32 if distance < 34. else 22
		_check(absi(steps - expected) <= 1, "Неверная частота шагов на расстоянии %s м" % distance)


func _check(condition: bool, reason: String) -> void:
	if not condition:
		errors += 1
		if errors < 6:
			push_error(reason)
