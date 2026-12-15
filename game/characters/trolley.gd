extends Node3D

# The race controls this node's transform. Everything below it is visual.
const Model := preload("res://characters/meshes/trolley.glb")
const Rider := preload("res://characters/trolley_rig.gd")
const Person := preload("res://characters/street_skin.gd")
const Salon := preload("res://art/barber/hero_groom.gd")
const Shadow := preload("res://characters/scooter_shadow.gdshader")
const Enamel := preload("res://characters/trolley_enamel.gdshader")
const RADIUS := .128
const AXLES := [
	Vector3(-.33, RADIUS, -.485), Vector3(.33, RADIUS, -.485),
	Vector3(-.33, RADIUS, .485), Vector3(.33, RADIUS, .485)
]
const FLOOR := .535
const BOTTOM := Rect2(-.328, -.56, .656, .965)
const RIM := Rect2(-.368, -.609, .736, 1.054)
const EDGE := 1.005
static var _shadow: ShaderMaterial
static var _paint: ShaderMaterial
var hero: Person
var rider := Rider.new()
var _body: Node3D
var _flag: Node3D
var _token: Node3D
var _cord: Node3D
var _cuff: Node3D
var _wheels: Array[Node3D] = []
var _forks: Array[Node3D] = []
var _patches: Array[MeshInstance3D] = []
var _clock := .0
var _yaw := .0
var _swing := .0
var _speed := .0
var _pending: Dictionary
var _requested := false


func _ready() -> void:
	_body = Model.instantiate()
	add_child(_body)
	_flag = _body.find_child("Flag", true, false)
	_token = _body.find_child("Token", true, false)
	_cord = _body.find_child("BrakeCord", true, false)
	_cuff = _body.find_child("Cuff", true, false)
	if _cord and _cuff:
		_cord.hide()
		_cuff.hide()
	if DisplayServer.get_name() != "headless":
		if _paint == null:
			_paint = ShaderMaterial.new()
			_paint.shader = Enamel
		for piece: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
			piece.material_override = _paint
	for suffix in ["FrontL", "FrontR", "RearL", "RearR"]:
		var wheel := _body.find_child("Wheel" + suffix, true, false) as Node3D
		_wheels.append(wheel)
		if suffix.begins_with("Front"):
			_forks.append(wheel.get_parent_node_3d())
		if DisplayServer.get_name() != "headless":
			_patch(AXLES[_wheels.size()-1])
	if _requested:
		driver(_pending)


func driver(look: Dictionary) -> void:
	if not is_instance_valid(_body):
		_pending = look
		_requested = true
		return
	_requested = false
	_pending = {}
	if not is_instance_valid(hero):
		hero = Person.new()
		hero.name = "Driver"
		hero.position.z = .92
		hero.collision_layer = 0
		hero.collision_mask = 0
		add_child(hero)
		hero.setup("hero")
	Salon.apply(hero, look.get("grooming", {}))
	Salon.outfit(hero, look.get("horse_malls", {}))
	rig(.0,.0,.0,.0,.0,.0,.0,.0,.0)


func _patch(at: Vector3) -> void:
	if _shadow == null:
		_shadow = ShaderMaterial.new()
		_shadow.shader = Shadow
	var plane := PlaneMesh.new()
	plane.size = Vector2(.27, .36)
	plane.material = _shadow
	var shade := MeshInstance3D.new()
	shade.mesh = plane
	shade.position = Vector3(at.x, .009, at.z)
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shade)
	_patches.append(shade)


func rig(dt: float, speed: float, steer: float, push: float, brake: float,
		air: float, impact: float, lift: float, turn: float) -> void:
	if not is_instance_valid(_body):
		return
	_clock += dt
	var fast := smoothstep(.0, 16.0, absf(speed))
	var steering := -clampf(steer, -1., 1.) * lerpf(.50, .21, fast)
	_yaw = lerpf(_yaw, steering, 1.0 - exp(-23.0 * dt))
	for i in _wheels.size():
		var side := -1.0 if i % 2 == 0 else 1.0
		var arc := speed * dt * (1.0 - .069 * turn * side)
		_wheels[i].rotation.x = wrapf(_wheels[i].rotation.x - arc / RADIUS, -PI, PI)
		if i < 2:
			_forks[i].rotation.y = _yaw * (1.0 + side * steer * .14)
	for i in _patches.size():
		var opacity := .62 * (1.0 - air) * (1.0 - lift if i < 2 else 1.0)
		_patches[i].visible = opacity > .01
		_patches[i].scale.y = maxf(.001, opacity)
	var gust := sin(_clock * 15.2) * .036 + sin(_clock * 27.6) * .016
	_flag.rotation = Vector3(.17 * fast + gust * fast - .14 * brake, .43 * turn,
		.17 * turn + .068 * impact + .025 * sin(_clock * 7.4))
	# A damped pendulum hangs below the coin lock.
	var wanted := clampf(-.55 * turn + impact * .29, -.90, .90)
	var step := minf(.05, dt)
	_speed += (wanted - _swing) * step * 74.0
	_speed *= exp(-4.4 * step)
	_swing += _speed * step
	_token.rotation = Vector3(.54 * brake - .29 * fast + .083 * sin(_clock * 7.1), .22 * _swing, _swing)
	if is_instance_valid(hero):
		rider.animate(self, hero, dt, speed, steer, push, brake, air, impact, lift, turn)
		_safety_lead()


func _safety_lead() -> void:
	if not _cord or not _cuff:
		return
	_cord.show()
	_cuff.show()
	var arm: Node3D = hero._elbows[0]
	_cuff.global_transform = arm.global_transform.translated_local(Vector3(-.012, -.217, -.012))
	var socket := _cuff.to_global(Vector3(-.048, .0, .0))
	var span := socket - _cord.global_position
	var up := span.normalized()
	var cross := up.cross(global_basis.z).normalized()
	if cross.is_zero_approx():
		cross = global_basis.x
	_cord.global_basis = Basis(cross, span / .14, cross.cross(up))
