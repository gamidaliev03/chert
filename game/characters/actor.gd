extends Node3D

const MODELS := {
	"hero": preload("res://characters/meshes/hero.glb"),
	"sanya": preload("res://characters/meshes/sanya.glb"),
	"timur": preload("res://characters/meshes/timur.glb"),
	"lida": preload("res://characters/meshes/lida.glb"),
	"valentina": preload("res://characters/meshes/valentina.glb"),
	"boss": preload("res://characters/meshes/boss.glb"),
	"olya": preload("res://characters/meshes/olya.glb"),
	"mikhail": preload("res://characters/meshes/mikhail.glb"),
}
const HELD_MODELS := {
	"kiosk_wrap": preload("res://props/kiosk_wrap.glb"),
	"stage_popper": preload("res://props/stage_popper.glb"),
	"stage_bar": preload("res://props/stage_bar.glb"),
	"fishers_satchel": preload("res://props/lost_effects/fishers_satchel.glb"),
	"yard_cat_can": preload("res://props/lost_effects/yard_cat_can.glb"),
	"receipt": preload("res://props/receipt.glb"),
	"phone": preload("res://props/chertophone.glb"),
	"keys": preload("res://props/sanya_keys.glb"),
	"parcel": preload("res://props/parcel.glb"),
}
const UPPER_LEG := 0.393
const LOWER_LEG := 0.431
const GESTURE_TIME := 0.74

var _model: Node3D
var _hips: Node3D
var _chest: Node3D
var _head: Node3D
var _arms: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _feet: Array[Node3D] = []
var _prop: Node3D
var _prop_kind := ""
var _id := ""
var _gesture_left := 0.0
var _gesture_kind := ""
var _elapsed := 0.0
var _gait := 0.0
var _sit := 0.0
var _motion := 0.0


func setup(id: String) -> void:
	if is_instance_valid(_model):
		_model.free()
	_id = id if MODELS.has(id) else "hero"
	_model = MODELS[_id].instantiate() as Node3D
	add_child(_model)
	_hips = _joint("Hips")
	_chest = _joint("Chest")
	_head = _joint("Head")
	_arms.assign([_joint("ShoulderL"), _joint("ShoulderR")])
	_elbows.assign([_joint("ElbowL"), _joint("ElbowR")])
	_legs.assign([_joint("ThighL"), _joint("ThighR")])
	_knees.assign([_joint("ShinL"), _joint("ShinR")])
	_feet.assign([_joint("FootL"), _joint("FootR")])
	_prop = Node3D.new()
	_prop.name = "HeldProp"
	_elbows[1].add_child(_prop)
	_prop.position = Vector3(0.011, -0.284, -0.035)
	_prop.rotation = Vector3(-0.12, 0.18, -0.11)
	var old_kind := _prop_kind
	_prop_kind = ""
	hold(old_kind)
	_elapsed = float(abs(_id.hash()) % 661) / 100.0
	pose(0.0, false, 0.0)


func pose(speed: float, seated: bool, delta: float) -> void:
	if not is_instance_valid(_model):
		return
	_elapsed += delta
	_gesture_left = maxf(0.0, _gesture_left - delta)
	var smoothing := 1.0 - exp(-12.0 * delta) if delta > 0.0 else 1.0
	_sit = lerpf(_sit, float(seated), smoothing)
	var stride := lerpf(0.51, 1.10, smoothstep(1.0, 5.5, speed))
	var movement := smoothstep(0.04, 1.3, speed) * (1.0 - _sit)
	_motion = lerpf(_motion, movement, smoothing)
	if not seated:
		_gait = fposmod(_gait + speed * delta / (2.0 * stride), 1.0)

	var breath := sin(_elapsed * 1.8)
	var weight := sin(_elapsed * 0.61 + 0.8) * (1.0 - _motion)
	var cycle := _gait * TAU
	var relaxation := 1.0 - _sit
	var hero_slouch := -0.117 if _id == "hero" else -0.038
	var reach := 0.0
	var gesture_time := 1.0 - _gesture_left / GESTURE_TIME
	if _gesture_left > 0.0 and _gesture_kind != "kick":
		reach = smoothstep(0.0, 0.23, gesture_time) * (1.0 - smoothstep(0.47, 1.0, gesture_time))

	_hips.position.y = 0.92 - 0.416 * _sit - 0.028 * _motion + 0.021 * _motion * cos(cycle * 2.0)
	_hips.position.x = 0.014 * weight * relaxation + 0.018 * sin(cycle) * _motion
	_hips.rotation.z = -0.032 * weight * relaxation
	_chest.rotation = Vector3(
		lerpf(hero_slouch - 0.17 * _motion, -0.15, _sit) + 0.015 * breath - 0.105 * reach,
		0.075 * sin(cycle) * _motion - 0.07 * weight - 0.19 * reach,
		0.017 * breath * relaxation + 0.018 * weight,
	)
	_head.rotation = Vector3(
		-0.39 * _chest.rotation.x + 0.021 * sin(_elapsed * 1.31) - 0.13 * reach,
		0.13 * sin(_elapsed * 0.49) * (1.0 - _motion) + 0.11 * reach,
		-0.026 * weight,
	)
	for index in range(2):
		var side := -1.0 if index == 0 else 1.0
		var phase := fposmod(_gait + float(index) * 0.5, 1.0)
		var swing := sin(phase * TAU)
		var closed := 0.19 if _id == "hero" else 0.1
		_arms[index].rotation = Vector3(
			lerpf(-0.052 - 0.45 * _motion * swing, 0.31, _sit),
			0.05 * side,
			-side * lerpf(0.056, 0.041, _sit),
		)
		_elbows[index].rotation = Vector3(
			lerpf(closed + 0.30 * _motion * maxf(0.0, -swing), 0.93, _sit),
			-side * (0.1 + 0.08 * _sit),
			-side * (0.075 + 0.225 * _sit),
		)
		_set_leg(index, phase, stride)
	if _prop_kind != "":
		_arms[1].rotation.x += 0.24 * (1.0 - _sit)
		_elbows[1].rotation.x += 0.36 * (1.0 - _sit)
	if _prop_kind == "phone":
		_arms[1].rotation.x += 0.18 * (1.0 - reach)
		_elbows[1].rotation.x += 0.39 * (1.0 - reach)
		_head.rotation.x -= 0.16 * (1.0 - reach)
	_arms[1].rotation.x = lerpf(_arms[1].rotation.x, 1.16, reach)
	_arms[1].rotation.z += 0.16 * reach
	var extended_elbow := 0.5 if _gesture_kind == "give" else 0.67
	_elbows[1].rotation.x = lerpf(_elbows[1].rotation.x, extended_elbow, reach)
	if _id == "hero" and _gesture_kind == "kick" and _gesture_left > 0.0:
		var windup := relaxation * smoothstep(0.0, 0.19, gesture_time) * (1.0 - smoothstep(0.24, 0.38, gesture_time))
		var hop := relaxation * smoothstep(0.23, 0.43, gesture_time) * (1.0 - smoothstep(0.50, 0.96, gesture_time))
		_hips.position.x -= 0.046 * maxf(windup, hop)
		_chest.rotation.z -= 0.21 * hop
		_chest.rotation.x += 0.20 * hop
		_head.rotation.z += 0.11 * hop
		_legs[1].rotation.x = lerpf(lerpf(_legs[1].rotation.x, -0.32, windup), 0.96, hop)
		_knees[1].rotation.x = lerpf(lerpf(_knees[1].rotation.x, -1.08, windup), -0.22, hop)
		_feet[1].rotation.x = -_legs[1].rotation.x - _knees[1].rotation.x + 0.18 * hop
		_arms[0].rotation.x -= 0.35 * hop
		_arms[1].rotation.z -= 0.36 * hop
	if _prop_kind == "keys" and _prop.get_child_count() > 0 and is_inside_tree():
		var keys := _prop.get_child(0) as Node3D
		var outward := global_basis.x * 0.85 + global_basis.z * 0.55
		outward.y = 0.0
		outward = outward.normalized()
		var grip := _prop.to_global(Vector3(0.001, 0.010, -0.026)) + outward * 0.024 + Vector3.DOWN * 0.016
		var orientation := Basis(outward.cross(Vector3.DOWN), outward, Vector3.DOWN)
		keys.global_transform = Transform3D(orientation, grip - orientation * Vector3(0, 0.008, -0.012))
	if _prop_kind == "parcel" and _prop.get_child_count() > 0 and is_inside_tree():
		_carry_parcel(cycle)


func _carry_parcel(cycle: float) -> void:
	var sway := 0.026 * sin(cycle) * _motion
	_arms[0].rotation = Vector3(0.65 - sway, -0.07, 0.03)
	_arms[1].rotation = Vector3(0.67 + sway, 0.07, -0.03)
	_elbows[0].rotation = Vector3(0.96 + sway, 0.15, 0.22)
	_elbows[1].rotation = Vector3(0.95 - sway, -0.15, -0.23)
	var tilt := Basis.from_euler(Vector3(-0.031, 0.06, sway))
	var orientation := global_basis.orthonormalized() * tilt
	var grip := _prop.global_position + orientation * Vector3(-0.10, 0.017, 0.011)
	var parcel := _prop.get_child(0) as Node3D
	parcel.global_transform = Transform3D(orientation, grip)


func hold(kind: String) -> void:
	if kind == _prop_kind:
		return
	_prop_kind = kind
	if not is_instance_valid(_prop):
		return
	for child in _prop.get_children():
		child.free()
	if kind == "jacket":
		_box(_prop, Vector3(0.147, 0.211, 0.088), Vector3(0.04, -0.089, 0.0),
			Color("#414647"))
		_box(_prop, Vector3(0.087, 0.244, 0.045), Vector3(-0.011, -0.055, 0.035),
			Color("#565d5b"))
		_box(_prop, Vector3(0.009, 0.165, 0.004), Vector3(-0.01, -0.097, 0.061),
			Color("#969083"))
	elif HELD_MODELS.has(kind):
		var item := HELD_MODELS[kind].instantiate() as Node3D
		_prop.add_child(item)
		match kind:
			"fishers_satchel":
				item.position = Vector3(0.045, -0.245, -0.015)
				item.rotation.y = 1.2
			"kiosk_wrap":
				item.position = Vector3(0.008, -0.036, -0.012)
				item.rotation = Vector3(0.2, 0.05, -0.25)
			"yard_cat_can":
				item.position = Vector3(0.009, -0.066, -0.030)
			"receipt":
				item.position = Vector3(0.003, 0.010, -0.005)
				item.rotation = Vector3(1.35, 0.03, 0.15)
			"phone":
				item.position = Vector3(0.002, -0.019, -0.037)
				item.rotation = Vector3(0.22, -0.14, -0.09)
			"keys":
				item.position = Vector3(0.001, -0.008, -0.014)
				item.rotation = Vector3(1.43, 0.14, 0.17)
			"parcel":
				if is_inside_tree():
					_carry_parcel(_gait * TAU)


func gesture(kind: String) -> void:
	_gesture_kind = kind
	_gesture_left = GESTURE_TIME


func _set_leg(index: int, phase: float, stride: float) -> void:
	var forward := lerpf(stride * 0.5, -stride * 0.5, phase * 2.0)
	var lift := 0.0
	if phase >= 0.5:
		var swing_progress := (phase - 0.5) * 2.0
		forward = lerpf(-stride * 0.5, stride * 0.5, smoothstep(0.0, 1.0, swing_progress))
		lift = sin(swing_progress * PI) * lerpf(0.10, 0.21, _motion)
	forward *= _motion
	var bounce := 0.021 * cos(_gait * TAU * 2.0) - 0.028
	var down := 0.824 + (bounce - lift) * _motion
	var distance := minf(Vector2(forward, down).length(), UPPER_LEG + LOWER_LEG - 0.001)
	var hip_angle := atan2(forward, down)
	hip_angle += acos(clampf((UPPER_LEG ** 2 + distance ** 2 - LOWER_LEG ** 2)
		/ (2.0 * UPPER_LEG * distance), -1.0, 1.0))
	var knee_angle := acos(clampf((UPPER_LEG ** 2 + LOWER_LEG ** 2 - distance ** 2)
		/ (2.0 * UPPER_LEG * LOWER_LEG), -1.0, 1.0)) - PI
	_legs[index].rotation.x = lerpf(hip_angle, 1.48, _sit)
	_knees[index].rotation.x = lerpf(knee_angle, -1.54, _sit)
	_feet[index].rotation.x = -_legs[index].rotation.x - _knees[index].rotation.x
	_feet[index].rotation.y = (-0.09 if index == 0 else 0.09) * (1.0 - _motion)


func _joint(bone: String) -> Node3D:
	return _model.find_child("%s_%s" % [bone, _id], true, false) as Node3D


func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	parent.add_child(instance)
