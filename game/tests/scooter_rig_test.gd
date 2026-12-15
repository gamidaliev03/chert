extends SceneTree

const Body := preload("res://characters/actor.gd")
const Rig := preload("res://characters/scooter_rig.gd")
var actor: Body
var floor_body: StaticBody3D
var failures := 0
var worst_grip := 0.0
var worst_plant := 0.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	floor_body = StaticBody3D.new()
	root.add_child(floor_body)
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6, .10, 6)
	collider.shape = box
	collider.position.y = -.05
	floor_body.add_child(collider)
	actor = Body.new()
	root.add_child(actor)
	actor.setup("hero")
	actor.hold("flowers")
	await physics_frame
	await physics_frame
	_mount()
	for rate in [30, 60, 120]:
		for speed in [2.3, 7.0, 10.5, 12.8]:
			for steer in [-1.0, .0, 1.0]:
				_push(rate, speed, steer)
	_brake()
	_whip()
	await _ramp()
	_dismount()
	actor.free()
	floor_body.free()
	if failures == 0:
		print("Самокат · поворот, тормоз, толчок, оборот, склон. Отклонение ладони %.3f мм, подошвы %.3f мм." % [
			worst_grip * 1000, worst_plant * 1000])
	quit(int(failures > 0))


func _mount() -> void:
	_check(actor._scooter == null, "Риг создан до первой поездки")
	actor.scoot_pose(.15, .0, .0, .0, .0, .0, .0)
	actor.pose(.0, false, .02)
	var rig := actor._scooter
	_check(rig._chassis.visible and rig._bar.rotation.x > 1.1, "Руль изначально не сложен")
	_frame(0, 0, 0)
	_check(rig._bar.rotation.x < .001 and not actor._prop.visible, "Не освободились кисти для руля")
	_check(rig._patches.all(func(p: MeshInstance3D) -> bool: return p.visible), "Контактные тени отсутствуют")
	var angle := rig._front.rotation.x
	_frame(6.0, 0, 0)
	var roll := angle_difference(angle, rig._front.rotation.x)
	_check(is_equal_approx(roll, -6.0 / (Rig.RADIUS * 60.0)), "Вращение не совпадает с длиной дуги")
	_check(is_equal_approx(rig._front.rotation.x, rig._rear.rotation.x), "Разный ход колёс")


func _push(rate: int, speed: float, steer: float) -> void:
	var touched := false
	var lifted := false
	var starts_forward := false
	var rig := actor._scooter
	for i in range(ceili(Rig.PUSH_TIME * rate)):
		var progress := float(i) / (Rig.PUSH_TIME * rate)
		_frame(speed, steer, progress, .0, .0, .0, 1.0 / rate)
		var platform := rig._chassis.to_local(actor._feet[0].global_position)
		worst_plant = maxf(worst_plant, absf(platform.y - (Rig.TOP + Rig.ANKLE)))
		var shoe := actor._feet[1].global_position
		if progress > .23 and progress < .39 and shoe.z < -.008:
			starts_forward = true
		if progress >= .28 and progress <= rig._toe_off() and absf(shoe.y - Rig.ANKLE) < .004:
			touched = true
		if progress >= rig._toe_off() and shoe.y > .20 and shoe.z > .40:
			lifted = true
	_check(starts_forward and touched and lifted, "Неполный цикл отталкивания при %.1f м/с и %d Гц" % [speed, rate])
	_check(worst_plant < .004, "Левая нога соскользнула с деки")
	_check(worst_grip < .002, "Потеря руля при отталкивании")
	_check(absf(steer) < .1 or steer * rig._chassis.rotation.z < .0, "Наклон направлен из поворота")


func _brake() -> void:
	for i in 20:
		_frame(8, .0, .0)
	var before := actor._hips.global_position
	for i in 20:
		_frame(8, .0, .0, 1.)
	var after := actor._hips.global_position
	_check(before.y - after.y > .12 and after.z > before.z, "Нет приседа и переноса веса на тормозе")
	_check(actor._feet[1].global_position.z > .39, "Задняя нога не встала на тормоз")


func _whip() -> void:
	var rig := actor._scooter
	actor.position.y = .67
	_frame(7, .0, .0, .0, 1.)
	var stem := rig._fork.global_position
	var axle := rig._rear.global_position
	_check(not rig._patches[0].visible and rig._patches[2].visible, "Тень колёс зависла в воздухе")
	for i in range(1, 21):
		_frame(7, .0, .0, .0, 1., float(i) / 20)
		if i == 10:
			_check(rig._rear.global_position.z < stem.z - .7, "Задняя ось не обошла руль")
			_check(actor._feet[0].global_position.y > rig._deck.global_position.y + .16, "Нет подъёма ног над декой")
	_check(axle.distance_to(rig._rear.global_position) < .002, "Дека не завершила полный оборот")
	_check(worst_grip < .002, "Нет контакта с рулём в воздухе")
	actor.position.y = .0


func _ramp() -> void:
	floor_body.rotation.x = .23
	await physics_frame
	await physics_frame
	for i in 45:
		_frame(6, 0, 0)
	var rig := actor._scooter
	var normal := floor_body.global_basis.y
	for wheel: Node3D in [rig._rear, rig._front]:
		var height := normal.dot(wheel.global_position)
		_check(absf(height - Rig.RADIUS) < .006, "Колесо не следует уклону")
	for patch in rig._patches:
		_check(patch.visible and normal.dot(patch.global_basis.y.normalized()) > .998, "Тень не легла на склон")


func _dismount() -> void:
	actor.scoot_pose(0, 0, 0, 0, 0, 0, 0)
	var rig := actor._scooter
	_check(not rig._chassis.visible and actor._prop.visible and actor._prop_kind == "flowers",
		"Предмет не вернулся в руку")
	_check(not rig._patches.any(func(p: MeshInstance3D) -> bool: return p.visible), "Осталась тень самоката")
	actor.pose(1.63, false, .1)
	_check(actor._stride.motion > .6 and actor._hips.position.y > .81, "После поездки нет шага")


func _frame(speed: float, steer: float, push: float, brake := .0, air := .0, spin := .0, dt := 1.0 / 60.0) -> void:
	actor.scoot_pose(1, speed, steer, push, brake, air, spin)
	actor.locomotion(-5.0 if air > .0 else .0, air == .0, -steer, .0)
	actor.pose(.0, false, dt)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var hand := actor._elbows[i].to_global(Vector3(.010 * side, -.277, -.027))
		var handle := actor._scooter._bar.to_global(Vector3(.192 * side, .853, .085))
		worst_grip = maxf(worst_grip, hand.distance_to(handle))


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)
