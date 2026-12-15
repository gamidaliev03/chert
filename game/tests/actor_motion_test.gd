extends SceneTree

const Actor := preload("res://characters/actor.gd")
const Walker := preload("res://characters/street_skin.gd")
const Wardrobe := preload("res://characters/wardrobe.gd")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var actor := Actor.new()
	root.add_child(actor)
	for id: String in Actor.MODELS:
		actor.setup(id)
		_check(actor._id == id and is_instance_valid(actor._eyes) and is_instance_valid(actor._mouth)
			and is_instance_valid(actor._gaze) and is_instance_valid(actor._lip) and is_instance_valid(actor._teeth),
			"Неполная модель " + id)
		actor.speaking(2.0, "kind")
		actor.gesture("wave")
		var jaw := .0
		var blink := 1.0
		for i in 270:
			actor.pose(.0, false, 1.0 / 60.0)
			jaw = maxf(jaw, actor._mouth.scale.y)
			blink = minf(blink, actor._eyes.scale.y)
		_check(jaw > 2.0 and blink < .18 and is_equal_approx(actor._mouth.scale.y, 1.0),
			"Реплика или моргание зависли у " + id)
	for rate in [30, 60, 120]:
		_walk(actor, 1.63, rate)
		_walk(actor, 3.84, rate)
		_walk(actor, 6.18, rate)
		_walk(actor, 1.91, rate, true)
	_jump_and_slide(actor)
	_hands(actor)
	actor.free()
	_appearance()
	_face_and_skin()
	await _pavement()
	if failures == 0:
		print("Походка · %d моделей, 30/60/120 Гц, шаг, бег, присед, прыжок, подкат, жесты, реквизит, бордюр." % Actor.MODELS.size())
	quit(int(failures > 0))


func _walk(actor: Actor, speed: float, rate: int, crouched := false) -> void:
	actor.setup("hero")
	actor.crouch(crouched)
	var dt := 1.0 / rate
	var previous := .0
	var planted := false
	var max_slip := .0
	var contact_error := .0
	var samples := 0
	var highest := .0
	var lowest := 2.0
	for step in rate * 3:
		actor.pose(speed, false, dt)
		if step < rate:
			continue
		var phase := actor._stride.phase / actor._stride.contact
		var at := actor._feet[0].global_position
		var contact := phase >= .19 and phase <= .75
		if planted and contact:
			# In mid-stance the ankle travels backwards at ground speed.
			max_slip = maxf(max_slip, absf((at.z - previous) / dt - speed))
			contact_error = maxf(contact_error, absf(at.y - .0805))
			samples += 1
		planted = contact
		previous = at.z
		highest = maxf(highest, at.y)
		lowest = minf(lowest, at.y)
	var detail := " · %.2f м/с, %d Гц" % [speed, rate]
	_check(samples > 2 and max_slip < .16, "Стопа скользит в опорной фазе" + detail)
	_check(contact_error < .009 and lowest >= .073 and highest > .16, "Ошибочная высота стопы" + detail)


func _jump_and_slide(actor: Actor) -> void:
	actor.setup("hero")
	actor.crouch(false)
	var dt := 1.0 / 60
	for i in 12:
		actor.locomotion(0, true, -.78, 1.0)
		actor.pose(3.0, false, dt)
	_check(actor._chest.rotation.z < -.09 and actor._stride.drive > .87, "Корпус не ответил на поворот и разгон")
	for i in 12:
		actor.locomotion(4.9, false, .0, .0)
		actor.pose(3.0, false, dt)
	var spread := absf(actor._legs[0].rotation.x - actor._legs[1].rotation.x)
	_check(actor._stride.air >= .98 and spread > 1.0, "Нет выноса колена при отрыве")
	for i in 12:
		actor.locomotion(-5.4, false, .0, .0)
		actor.pose(3.0, false, dt)
	_check(absf(actor._legs[0].rotation.x - actor._legs[1].rotation.x) < .55, "Нет подготовки к опоре в падении")
	for i in 4:
		actor.locomotion(.0, true, .0, -1.0)
		actor.pose(1.5, false, dt)
	_check(actor._stride.landing >= .9 and actor._hips.position.y < .81 and actor._stride.drive < -.5,
		"Отсутствуют перенос веса на ноги и торможение")
	for i in 30:
		actor.crouch(true)
		actor.slide_pose(float(i + 1) / 30.0)
		actor.locomotion(.0, true, .0, .0)
		actor.pose(4.5, false, dt)
	var brace := actor._elbows[0].to_global(Vector3(.012, -.282, -.025))
	_check(brace.z > .48 and absf(brace.y) < .07, "При подкате ладонь не опирается сзади")
	_check(actor._feet[1].global_position.z < -.6 and actor._feet[0].global_position.z > -.1,
		"При подкате ноги не разведены")
	for i in 35:
		actor.crouch(false)
		actor.slide_pose(1.0 - float(i + 1) / 15.0)
		actor.pose(.0, false, dt)
	_check(actor._hips.position.y > .9 and actor._stride.skid == 0, "Нет выхода из подката")


func _hands(actor: Actor) -> void:
	for prop: String in ["disc", "flowers", "star", "crew_bag", "jacket", "parcel", "keys", "phone", "receipt"]:
		actor.hold(prop)
		actor.pose(2.5, false, .1)
		_check(actor._prop.get_child_count() == 1, "Нет реквизита или остался старый предмет " + prop)
	actor.shelter(true, true, Color.CORAL)
	_check(actor._umbrella.visible, "Не раскрыт зонт")
	actor.hold("parcel")
	_check(not actor._umbrella.visible, "Коробка и зонт заняли одну ладонь")
	actor.hold("")
	_check(actor._umbrella.visible and actor._prop.get_child_count() == 0, "Зонт не вернулся после доставки")
	actor.shelter(false, true)
	_check(not actor._umbrella.visible, "Зонт остался после дождя")


func _appearance() -> void:
	var citizen := {"id": "brod.034", "age": 28, "name": "Иван Алексеев"}
	var look := Wardrobe.look(citizen)
	_check(look == Wardrobe.look(citizen.duplicate()), "Одежда сменилась при загрузке района")
	var walker := Walker.new()
	root.add_child(walker)
	walker.setup(look.model)
	walker.proportions(look.height, look.width, look.build)
	walker.personality(citizen.id, citizen.age)
	walker.batch_street_rig(look)
	var combined := walker._skeleton.get_child(0) as MeshInstance3D
	_check(combined.mesh.get_surface_count() == 1, "Лишняя поверхность у прохожего")
	walker.walk_at(1.6, 9.0, .05)
	_check(walker._skeleton.get_bone_count() > 15, "При объединении модели потеряны суставы")
	var before := walker._gait
	walker.walk_at(1.6, 1600.0, .016)
	_check(walker._gait == before, "Дальний прохожий обновлён вне очереди")
	walker.walk_at(1.6, 1600.0, .081)
	_check(walker._gait != before, "Застыло движение дальнего прохожего")
	walker.setup(look.model)
	walker.batch_street_rig(look, true)
	combined = walker._skeleton.get_child(0) as MeshInstance3D
	_check(combined.mesh.get_surface_count() == 2 and combined.material_override == null,
		"Дежурному врачу нельзя выдать форменный халат")
	walker.free()


func _face_and_skin() -> void:
	var walker := Walker.new()
	root.add_child(walker)
	walker.setup("hero")
	var body := walker.find_child("ArtyomBody", true, false) as MeshInstance3D
	_check(body != null and body.mesh.get_surface_count() == 2, "Потерян атлас олимпийки")
	walker.hold("receipt")
	walker.speaking(.75, "relief")
	walker.gesture("give")
	walker.set_meta("voice_jaw", .0)
	walker.pose(.0, false, .04)
	_check(is_equal_approx(walker._mouth.scale.y, 1.0), "Не закрывает рот на паузе")
	walker.set_meta("voice_jaw", 1.)
	walker.set_meta("look_at_point", Vector3(.74, 1.54, -.95))
	for step in 12:
		walker.pose(.0, false, .015)
	_check(walker._gaze.position.x > .001 and walker._watch_head.y < -.12, "Не следит за собеседником")
	_check(walker._mouth.scale.y > 2.7 and walker._prop.get_child_count() == 1, "Стоп-кадр передачи билета")
	walker.remove_meta("voice_jaw")
	walker.remove_meta("look_at_point")
	walker.speaking(1.0, "guard")
	var raised := .0
	for step in 60:
		walker.pose(.0, false, .016)
		raised = maxf(raised, absf(walker._brows[0].position.y - walker._brows[1].position.y))
	_check(walker._watch_weight < .002 and raised > .005, "Застыл взгляд или не приподнялась бровь")
	walker.hold("")
	for id: String in Actor.MODELS:
		if id == "hero":
			continue
		walker.setup(id)
		walker.batch_street_rig()
		var combined := walker._skeleton.get_child(0) as MeshInstance3D
		var arrays := combined.mesh.surface_get_arrays(0)
		var levels: Dictionary = Walker.Levels.levels(id, arrays)
		_check(levels.size() == 3, "Устарели данные уличной модели " + id)
		var previous: int = arrays[Mesh.ARRAY_INDEX].size()
		for indices: PackedInt32Array in levels.values():
			_check(indices.size() % 3 == 0 and indices.size() < previous, "Лишние треугольники " + id)
			previous = indices.size()
			for index in indices:
				if index < 0 or index >= arrays[Mesh.ARRAY_VERTEX].size():
					_check(false, "Повреждён индекс уличной модели " + id)
					break
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([1, 0, 2])
		_check(Walker.Levels.levels(id, arrays).is_empty(), "Применены данные от другой сборки " + id)
	walker.free()


func _pavement() -> void:
	var walker := CharacterBody3D.new()
	root.add_child(walker)
	var actor := Actor.new()
	walker.add_child(actor)
	actor.setup("hero")
	var curb := StaticBody3D.new()
	root.add_child(curb)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(.4, .1, 2.0)
	shape.shape = box
	shape.position = Vector3(.2, .05, .0)
	curb.add_child(shape)
	await physics_frame
	await physics_frame
	for i in 30:
		actor.pose(.0, false, 1.0 / 60)
	var rise := actor._feet[1].global_position.y - actor._feet[0].global_position.y
	_check(absf(rise - .1) < .012, "Не учтена разница высоты бордюра под стопами")
	curb.free()
	walker.free()


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)
