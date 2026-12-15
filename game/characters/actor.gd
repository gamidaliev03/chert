extends CharacterBody3D

const CakeGrip := preload("res://characters/cake_grip.gd")
const TVGrip := preload("res://characters/tv_grip.gd")
const StreetReach := preload("res://characters/street_reach.gd")

const MODELS := {
	"courier": preload("res://characters/meshes/courier.glb"),
	"gardener": preload("res://characters/meshes/gardener.glb"),
	"inspector": preload("res://characters/meshes/inspector.glb"),
	"tenant": preload("res://characters/meshes/tenant.glb"),
	"hero": preload("res://characters/meshes/hero.glb"),
	"sanya": preload("res://characters/meshes/sanya.glb"),
	"timur": preload("res://characters/meshes/timur.glb"),
	"lida": preload("res://characters/meshes/lida.glb"),
	"valentina": preload("res://characters/meshes/valentina.glb"),
	"boss": preload("res://characters/meshes/boss.glb"),
	"olya": preload("res://characters/meshes/olya.glb"),
	"mikhail": preload("res://characters/meshes/mikhail.glb"),
	"rita": preload("res://characters/meshes/rita.glb"),
	"lekha": preload("res://characters/meshes/lekha.glb"),
	"driver_kostya": preload("res://characters/meshes/driver_kostya.glb"),
	"foreman": preload("res://characters/meshes/foreman.glb"),
	"retired": preload("res://characters/meshes/retired.glb"),
	"student": preload("res://characters/meshes/student.glb"),
	"neighbour": preload("res://characters/meshes/neighbour.glb"),
	"officer": preload("res://characters/meshes/officer.glb"),
	"mayor": preload("res://characters/meshes/mayor.glb"),
	"zhenya": preload("res://characters/meshes/zhenya.glb"),
	"petrovich": preload("res://characters/meshes/petrovich.glb"),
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
	"crew_bag": preload("res://characters/meshes/crew_bag.glb"),
	"jacket": preload("res://characters/meshes/jacket.glb"),
	"flowers": preload("res://characters/meshes/flowers.glb"),
	"disc": preload("res://characters/meshes/disc.glb"),
	"star": preload("res://characters/meshes/star.glb"),
}
const Fabric := preload("res://characters/fabric.gdshader")
static var _fabrics := {}
const Stride := preload("res://characters/stride.gd")
const Footwork := preload("res://characters/footwork.gd")
const SHORT_SLEEVES := ["rita","lekha","lida","olya","zhenya","petrovich"]
const SKIRTS := ["valentina","olya","lida","retired"]
const Scooter := preload("res://characters/scooter_rig.gd")
const UMBRELLA := preload("res://characters/meshes/umbrella.glb")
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
var _pastime := ""
var _pastime_mix := .0
var _id := ""
var _gesture_left := 0.0
var _gesture_kind := ""
var _elapsed := 0.0
var _gait := 0.0
var _sit := 0.0
var _motion := 0.0
var _crouch := false
var _stride := Stride.new()
var _footwork: Footwork
var _animation_range := .0
var _coarse_grade := .0
var _scooter: Scooter
var _surface_adaptation := false
var _eyes: Node3D
var _gaze: Node3D
var _brows: Array[Node3D] = []
var _mouth: Node3D
var _lip: Node3D
var _teeth: Node3D
var _manner := .4
var _age := .0
var _blink_period := 3.63
var _talk_left := .0
var _expression := ""
var _mood_left := .0
var _mood := ""
var _watch_weight := .0
var _watch_head := Vector2.ZERO
var _watch_eyes := Vector2.ZERO
var _umbrella: Node3D
var _soaked := 0.0
var _sheltered := false
var _wetness := .0
var _garments: Array[MeshInstance3D] = []
static var _wet_fabrics := {}
var _wet_coat: Material
var _pose_from: Array[Quaternion] = []
var _blend_time := .0
var _blend_span := .0
var _idle_mix := 1.


func locomotion(vertical_speed: float, grounded: bool, turn: float, forward_accel: float) -> void:
	_stride.locomotion(vertical_speed, grounded, turn, forward_accel)


func crouch(enabled: bool) -> void:
	_crouch = enabled


func slide_pose(weight: float) -> void:
	_stride.skid_input = clampf(weight, .0, 1.0)


func scoot_pose(weight: float, speed: float, steer: float, push: float, brake: float, air: float, spin: float) -> void:
	if _id != "hero" or not is_inside_tree():
		return
	if not _scooter:
		if weight <= .0:
			return
		_scooter = Scooter.new(self)
	var dismount := weight <= .0 and _scooter.weight > .0
	_scooter.inputs(weight, speed, steer, push, brake, air, spin)
	_prop.visible = weight <= .0
	if dismount:
		_stride.locomotion(.0, true, .0, .0)
		_stride.skid_input = .0
		pose(0.0, false, 0.0)


const PERSON_LAYER := 8
static var _body_capsule: CapsuleShape3D
var _solid_enabled := false


func _init() -> void:
	collision_layer = 0
	collision_mask = 0


func set_person_solid(enabled: bool) -> void:
	if enabled and not has_node("PersonCapsule"):
		if _body_capsule == null:
			_body_capsule = CapsuleShape3D.new()
			_body_capsule.height = 1.60
			_body_capsule.radius = .28
		var hull := CollisionShape3D.new()
		hull.name = "PersonCapsule"
		hull.shape = _body_capsule
		hull.position.y = .86
		add_child(hull)
	_solid_enabled = enabled
	collision_layer = PERSON_LAYER if enabled and is_visible_in_tree() else 0
	collision_mask = (1 | 2 | 4 | PERSON_LAYER) if enabled else 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and _solid_enabled:
		collision_layer = PERSON_LAYER if is_visible_in_tree() else 0
		collision_mask = (1 | 2 | 4 | PERSON_LAYER) if is_visible_in_tree() else 0


func step_on_foot(target: Vector3, step: float) -> void:
	var motion := position.direction_to(target) * minf(step, position.distance_to(target))
	if motion.length_squared() < .0000001:
		return
	var hit := move_and_collide(motion)
	if hit == null:
		return
	var rest := hit.get_remainder()
	if rest.length_squared() < .000001:
		return
	var body := hit.get_collider() as CollisionObject3D
	if body != null and body.collision_layer & (2 | PERSON_LAYER):
		var right := Vector3(-motion.z, 0, motion.x).normalized()
		var normal := hit.get_normal()
		var tangent := right.slide(normal)
		var avoid := (tangent + normal * .17).normalized() * rest.length()
		if not test_move(global_transform, avoid):
			move_and_collide(avoid)
	else:
		move_and_collide(rest.slide(hit.get_normal()))


func setup(id: String) -> void:
	if _scooter:
		_scooter.inputs(.0, .0, .0, .0, .0, .0, .0)
	if is_instance_valid(_model):
		_model.free()
	_id = id if MODELS.has(id) else "hero"
	_model = MODELS[_id].instantiate() as Node3D
	add_child(_model)
	_garments.clear()
	_wet_coat = null
	_apply_materials()
	if _wetness > .0:
		_dampen()
	_hips = _joint("Hips")
	_chest = _joint("Chest")
	_head = _joint("Head")
	_eyes = _joint("Eyes")
	_gaze = _joint("Gaze")
	_brows.assign([_joint("BrowL"), _joint("BrowR")])
	_mouth = _joint("Mouth")
	_lip = _joint("Lip")
	_teeth = _joint("Teeth")
	_stride = Stride.new()
	_footwork = null
	_animation_range = .0
	_coarse_grade = .0
	_pose_from.clear()
	_idle_mix = 1.
	_surface_adaptation = _id == "hero" and get_parent() is CharacterBody3D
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
	personality(_id, 63 if _id in ["retired", "mikhail", "foreman"] else 32)
	pose(0.0, false, 0.0)


func _apply_materials() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for mesh: MeshInstance3D in _model.find_children("Mesh_*", "MeshInstance3D", true, false):
		# Individual meshes belong to the close-up cast. Street pedestrians
		# replace them with one skinned surface in street_skin.gd.
		if _id != "hero":
			mesh.visibility_range_end = 68.0
			mesh.visibility_range_end_margin = 4.0
		var joint := str(mesh.name).get_slice("_", 1)
		if joint in ["Chest","ShoulderL","ShoulderR","Hips","ThighL","ThighR","Cap"] \
			or (joint.begins_with("Elbow") and not _id in SHORT_SLEEVES) \
			or (joint.begins_with("Shin") and not _id in SKIRTS):
			_garments.append(mesh)
		if joint in ["BrowL", "BrowR", "Eyes", "Gaze", "Mouth", "Lip", "Teeth"]:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mesh.mesh.get_surface_count():
			var material := mesh.mesh.surface_get_material(i) as StandardMaterial3D
			if material == null or material.albedo_texture == null:
				continue
			if not _fabrics.has(material):
				var paint := ShaderMaterial.new()
				paint.shader = Fabric
				paint.set_shader_parameter("cloth", material.albedo_texture)
				_fabrics[material] = paint
			mesh.set_surface_override_material(i, _fabrics[material])


func pose(speed: float, seated: bool, delta: float) -> void:
	if not is_instance_valid(_model):
		return
	_elapsed += delta
	_gesture_left = maxf(0.0, _gesture_left - delta)
	_talk_left = maxf(0.0, _talk_left - delta)
	_mood_left = maxf(.0, _mood_left - delta)
	var riding := _scooter != null and _scooter.weight > .0
	var walking := not riding and _stride.grounded and _stride.skid_input < .001
	walking = walking and _stride.air < .08 and _animation_range < 16. * 16.
	walking = walking and (not seated or (_footwork != null and _footwork._valid))
	walking = walking and is_inside_tree() and (_surface_adaptation or _solid_enabled or _footwork != null
		or speed > .0 or has_meta("resident_id"))
	var travel := Vector3.FORWARD
	if walking:
		if not _footwork:
			_footwork = Footwork.new()
		_footwork.distance_squared = _animation_range
		travel = _footwork.track(self, speed, delta)
	elif _footwork:
		_footwork.reset()
	_stride.grade = _footwork.grade if walking else _coarse_grade
	_stride.advance(speed, seated, _crouch, delta, travel)
	_sit = _stride.sit
	_motion = _stride.motion
	_gait = _stride.phase
	var cycle := _gait * TAU
	var landing := _stride.landing
	var turning := _stride.bank * (.25 + _motion * .75)
	var run := _stride.run
	var crouched := _stride.duck
	var drive := _stride.drive
	var breath := sin(_elapsed * (1.87 + _manner * .28))
	var weight := sin(_elapsed * .71 + .8) * (1.0 - _motion) * (1.0 - _sit)
	var lean := -.115 if _id == "hero" else -.047 - .034 * _manner - .115 * _age
	lean -= .235 * _stride.grade * _motion
	var idle := (1.0 - _motion) * (1.0 - _sit) * (1.0 - _stride.air)
	var reach := 0.0
	var gesture_time := 1.0 - _gesture_left / GESTURE_TIME
	if _gesture_left > 0.0 and _gesture_kind != "kick":
		reach = smoothstep(0.0, 0.23, gesture_time) * (1.0 - smoothstep(0.47, 1.0, gesture_time))
	var extend := reach if _gesture_kind in ["give","receive","swing","stage_pop","point"] else 0.0
	var balance := _stride.air
	var shift := .028 * weight - .028 * sin(cycle) * _motion - turning * .027
	_hips.position = Vector3(shift, _stride.up, _stride.back)
	_hips.rotation = Vector3(0, -.088 * _stride.arm, _stride.roll)
	_chest.rotation = Vector3(
		lerpf(lean - .078 * _motion - .153 * run - .78 * crouched - .23 * landing - .19 * drive, -.15, _sit) + .018 * breath - .105 * extend - .115 * _soaked,
		.21 * _stride.arm - .092 * weight - .21 * extend + turning * .22,
		.019 * breath * idle + .055 * weight - .72 * _stride.roll + turning * .235,
	)
	_head.rotation = Vector3(
		-.57 * _chest.rotation.x + .032 * sin(_elapsed * 1.31) - .13 * extend - .08 * landing,
		.24 * sin(_elapsed * .49) * idle + .11 * extend - .094 * _stride.arm + turning * .26,
		-.065 * weight - .072 * turning,
	)
	for index in 2:
		var side := -1.0 if index == 0 else 1.0
		var leg: Vector3 = _stride.angle[index]
		_legs[index].rotation = Vector3(leg.x, .068 * _stride.arm, -.72 * _stride.roll + side * .064 * crouched)
		_knees[index].rotation = Vector3(leg.y, 0, 0)
		_feet[index].rotation = Vector3(leg.z, -side * (.13 - .08 * _motion), 0)
		var swing := side * _stride.arm
		var closed := .27 if _id == "hero" else .22 + _manner * .12
		var arc := .55 + .24 * run - .17 * crouched
		_arms[index].rotation = Vector3(
			lerpf(.05 - .22 * run + arc * swing + .63 * crouched - .16 * landing, .31, _sit),
			-.12 * side * _motion + .05 * side,
			side * (.076 + .08 * run + .12 * crouched + .19 * landing + .45 * balance),
		)
		_elbows[index].rotation = Vector3(
			lerpf(closed + 1.03 * run + .26 * maxf(0.0, swing) + .73 * crouched, .93, _sit),
			side * (.05 + .11 * _sit + .21 * run),
			-side * (.045 + .225 * _sit),
		)
		if balance > .001:
			var lead := _stride._lead == index
			_arms[index].rotation.x = lerpf(_arms[index].rotation.x, -.89 if lead else .78, balance)
			_elbows[index].rotation.x = lerpf(_elbows[index].rotation.x, .48 if lead else 1.23, balance)
	if walking:
		_footwork.apply(self, speed, travel, delta, seated)
	var free := _gesture_left <= .0 and _talk_left <= .0 and _stride.skid < .001
	_idle_mix = move_toward(_idle_mix, float(free), delta * (4.45 if free else 9.1))
	if _idle_mix > .0:
		_idle_moves(idle * smoothstep(.0, 1., _idle_mix))
	if _stride.skid > .0:
		_slide_balance(_stride.skid)
	if not _prop_kind.is_empty():
		var carry_low := _prop_kind in ["crew_bag","fishers_satchel","jacket"]
		if carry_low:
			_arms[1].rotation.x *= .43
			_arms[1].rotation.z += .15
			_elbows[1].rotation.x *= .42
		else:
			_arms[1].rotation.x = .26 + .14 * _stride.arm + .31 * crouched
			_elbows[1].rotation.x = .81 + .26 * run
		if _prop_kind == "phone":
			_arms[1].rotation.x += .20 * (1.0 - extend)
			_elbows[1].rotation.x += .54 * (1.0 - extend)
			_arms[1].rotation.y = .23
			_head.rotation.x -= .24 * (1.0 - extend)
			_head.rotation.y -= .25
	_arms[1].rotation.x = lerpf(_arms[1].rotation.x, 1.16, extend)
	_arms[1].rotation.z -= .16 * extend
	var extended_elbow := .5 if _gesture_kind == "give" else .67
	_elbows[1].rotation.x = lerpf(_elbows[1].rotation.x, extended_elbow, extend)
	if _id == "sanya" and _prop_kind == "jacket" and _sit > .01:
		# Lift the cuffs over the table, keeping the collar in his hand.
		_arms[1].rotation = _arms[1].rotation.lerp(Vector3(1.54 + .21 * extend, .03, .14), _sit)
		_elbows[1].rotation = _elbows[1].rotation.lerp(Vector3(1.09 - .24 * extend, .13, -.12), _sit)
	if has_meta("street_action") or _pastime_mix > .0:
		_street_pose(delta, idle)
	if _gesture_left > 0.0:
		match _gesture_kind:
			"swing":
				var snap := sin(PI * clampf(gesture_time / .46, 0.0, 1.0))
				_chest.rotation.y -= .39 * snap
				_arms[1].rotation.x += .68 * snap
				_arms[1].rotation.y -= .42 * snap
				_elbows[1].rotation.x -= .43 * snap
				_arms[0].rotation.x += .52 * reach
			"guard":
				for side in range(2):
					_arms[side].rotation.x += .64 * reach
					_elbows[side].rotation.x += 1.05 * reach
			"recoil_scent":
				_head.rotation.y += .52 * reach
				_chest.rotation.x += .24 * reach
				_elbows[0].rotation.x += 1.7 * reach
				_arms[0].rotation.x += .65 * reach
			"shrug":
				for i in 2:
					_arms[i].rotation.z += (.54 * reach) if i == 1 else (-.54 * reach)
					_elbows[i].rotation.x += 1.44 * reach
				_head.rotation.z += .13 * reach
			"point":
				_head.rotation.y -= .26 * reach
				_arms[1].rotation.y -= .39 * reach
			"nod":
				_head.rotation.x -= .22 * sin(gesture_time * PI * 3) * reach
			"shake":
				_head.rotation.y += .31 * sin(gesture_time * PI * 4) * reach
			"wave":
				_arms[0].rotation.z -= (1.58 + .13 * sin(gesture_time * PI * 5)) * reach * (1. - .72 * _sit)
				_elbows[0].rotation.z -= (1.27 + .45 * sin(gesture_time * PI * 5)) * reach * (1. - .66 * _sit)
				_arms[0].rotation.x += .66 * reach * _sit
				_elbows[0].rotation.x += (.28 + .96 * _sit) * reach
				_head.rotation.z += .14 * reach
			"flinch", "stage_pop":
				_chest.rotation.x += .23 * reach
				_head.rotation.z -= .13 * reach
	if _id == "hero" and _gesture_kind == "kick" and _gesture_left > 0.0:
		var windup := (1.0 - _sit) * smoothstep(0.0, 0.19, gesture_time) * (1.0 - smoothstep(0.24, 0.38, gesture_time))
		var hop := (1.0 - _sit) * smoothstep(0.23, 0.43, gesture_time) * (1.0 - smoothstep(0.50, 0.96, gesture_time))
		_hips.position.x -= 0.046 * maxf(windup, hop)
		_chest.rotation.z -= 0.21 * hop
		_chest.rotation.x += 0.20 * hop
		_head.rotation.z += 0.11 * hop
		_legs[1].rotation.x = lerpf(lerpf(_legs[1].rotation.x, -0.32, windup), 0.96, hop)
		_knees[1].rotation.x = lerpf(lerpf(_knees[1].rotation.x, -1.08, windup), -0.22, hop)
		_feet[1].rotation.x = -_legs[1].rotation.x - _knees[1].rotation.x + 0.18 * hop
		_arms[0].rotation.x -= 0.35 * hop
		_arms[1].rotation.z -= 0.36 * hop
	if _prop_kind == "parcel":
		_carry_parcel(cycle)
	if not _pose_from.is_empty():
		_ease_pose(delta)
	if _prop_kind == "keys" and _prop.get_child_count() > 0 and is_inside_tree():
		var keys := _prop.get_child(0) as Node3D
		var outward := global_basis.x * 0.85 + global_basis.z * 0.55
		outward.y = 0.0
		outward = outward.normalized()
		var grip := _prop.to_global(Vector3(0.001, 0.010, -0.026)) + outward * 0.024 + Vector3.DOWN * 0.016
		var orientation := Basis(outward.cross(Vector3.DOWN), outward, Vector3.DOWN)
		keys.global_transform = Transform3D(orientation, grip - orientation * Vector3(0, 0.008, -0.012))
	if _prop_kind == "parcel" and _prop.get_child_count() > 0 and is_inside_tree():
		_settle_parcel(cycle)
	if has_meta("street_response") and is_inside_tree():
		StreetReach.apply(self, get_meta("street_response"))
	if _animation_range < 32. * 32. or _talk_left > .0 or _mood_left > .0:
		_face()
	if _sit > .01 and has_meta("chair_heading"):
		# The camera turns the actor to the visitor. Keep hips on the chair
		# and distribute the look across torso and neck instead.
		var yaw := angle_difference(float(get_meta("chair_heading")), rotation.y) * _sit
		_hips.rotation.y -= yaw
		_chest.rotation.y += clampf(yaw * .48, -.63, .63)
		_head.rotation.y += clampf(yaw * .52, -.78, .78)
	if has_meta("look_at_point") or _watch_weight > .001:
		_track_eyes(delta)
	_steady_prop(cycle)
	if _prop_kind.begins_with("tv/") and _prop.get_child_count()>0 and is_inside_tree():
		TVGrip.apply(self,cycle)
	elif _prop_kind=="cake" and _prop.get_child_count()>0 and is_inside_tree():
		CakeGrip.apply(self,cycle)
	_keep_dry()
	if riding:
		_scooter.apply(self, delta, landing)


func _street_pose(delta: float, idle: float) -> void:
	var request := str(get_meta("street_action", ""))
	if _gesture_left > .0 or _talk_left > .0 or _sheltered:
		request = ""
	if _pastime_mix <= .0:
		_pastime = request
	_pastime_mix = move_toward(_pastime_mix, idle if _pastime == request and request != "" else .0, 3.7 * delta)
	var w := smoothstep(.0, 1., _pastime_mix)
	if w <= .0:
		return
	var swing := sin(_elapsed * (4.8 + _manner * 1.47))
	var beat := .5 + .5 * sin(_elapsed * 11.3 + _manner * 3.)
	if _pastime == "photo":
		_head.rotation.x = lerpf(_head.rotation.x, .11 + .048 * swing, w)
		_head.rotation.y = lerpf(_head.rotation.y, -.07, w)
		_arms[1].rotation = _arms[1].rotation.lerp(Vector3(1.35 + .04 * swing,.23,.044),w)
		_elbows[1].rotation = _elbows[1].rotation.lerp(Vector3(1.51,.12,-.18),w)
		_arms[0].rotation = _arms[0].rotation.lerp(Vector3(1.32,-.47,-.11),w)
		_elbows[0].rotation = _elbows[0].rotation.lerp(Vector3(1.53,-.42,.47),w)
	elif _pastime == "shade":
		var scan := sin(_elapsed * 1.7)
		_chest.rotation.y += scan * .23 * w
		_head.rotation.x += .19 * w
		_head.rotation.y += scan * .17 * w
		_arms[0].rotation = _arms[0].rotation.lerp(Vector3(1.63,-.11,-.64),w)
		_elbows[0].rotation = _elbows[0].rotation.lerp(Vector3(1.94,-.87,.42),w)
	elif _pastime in ["cheer", "dance"]:
		var cheer := _pastime == "cheer"
		var bend := (.17 + .22 * beat) * w
		_hips.position.y -= .39 * bend * bend
		_hips.position.x += swing * (.022 if cheer else .053) * w
		_chest.rotation.z += (.072 if cheer else .155) * swing * w
		_chest.rotation.x += .11 * beat * w
		_head.rotation.z -= .13 * swing * w
		_head.rotation.x += (.12 - .115 * beat) * w
		for i in 2:
			var side := -1. if i == 0 else 1.
			_legs[i].rotation.x += bend
			_knees[i].rotation.x -= 2. * bend
			_feet[i].rotation.x += bend
			_legs[i].rotation.z -= swing * (.027 if cheer else .064) * w
			if i == 1 and not _prop_kind.is_empty():
				continue
			var lift := (1.98 + .27 * beat) if cheer else .86 + side * swing * .42
			_arms[i].rotation = _arms[i].rotation.lerp(Vector3(.56, side * .04, side * lift), w)
			_elbows[i].rotation = _elbows[i].rotation.lerp(Vector3(.61 + .41 * (1. - beat), 0., side * (.72 if cheer else .26)),w)


func _slide_balance(weight: float) -> void:
	_hips.rotation = _hips.rotation.lerp(Vector3(.0, .056, .0), weight)
	_hips.position.x = lerpf(_hips.position.x, -.034, weight)
	_chest.rotation = _chest.rotation.lerp(Vector3(.55, .28, .122), weight)
	_head.rotation = _head.rotation.lerp(Vector3(-.48, -.31, -.08), weight)
	_arms[0].rotation = _arms[0].rotation.lerp(Vector3(-1.09, -.12, -.25), weight)
	_elbows[0].rotation = _elbows[0].rotation.lerp(Vector3(.19, .0, .022), weight)
	_arms[1].rotation = _arms[1].rotation.lerp(Vector3(.43, .04, .26), weight)
	_elbows[1].rotation = _elbows[1].rotation.lerp(Vector3(.58, .14, -.12), weight)
	_legs[0].rotation.y = lerpf(_legs[0].rotation.y, .34, weight)
	_legs[0].rotation.z = lerpf(_legs[0].rotation.z, -.14, weight)


func proportions(height: float, width: float, depth: float) -> void:
	_model.scale = Vector3(width, height, depth)


func personality(key: String, age := 32) -> void:
	var code := absi((key + "/personality").hash())
	_age = smoothstep(43.0, 78.0, float(age))
	_manner = float(code % 173) / 173.0
	_stride.tempo = lerpf(.95, 1.06, _manner) - .04 * _age
	_stride.stride_scale = _hips.get_parent_node_3d().scale.y * _model.scale.y * scale.y
	_elapsed = float(code % 887) / 93.0
	_blink_period = 2.47 + float(code % 93) / 64.0


func speaking(duration: float, expression := "curious") -> void:
	_talk_left = duration
	_expression = expression


func silent_reaction(duration: float, expression: String) -> void:
	_mood_left = duration
	_mood = expression


func eye_target() -> Vector3:
	return _eyes.global_position if is_instance_valid(_eyes) else global_position + Vector3.UP * 1.52


func _track_eyes(delta: float) -> void:
	# The pupils find a moving focus first. The neck catches up, leaving
	# only a small angle to the eyes. Let go gently after a line or cut.
	var point: Vector3 = get_meta("look_at_point", Vector3.INF)
	var focus := point.is_finite() and is_inside_tree()
	var angles := Vector2.ZERO
	if focus:
		var local := _head.global_basis.orthonormalized().inverse() * (point - eye_target())
		if local.length_squared() > .001:
			var horizontal := Vector2(local.x, local.z).length()
			angles = Vector2(atan2(local.y, horizontal), atan2(-local.x, -local.z))
	_watch_weight = lerpf(_watch_weight, 1.0 if focus else .0, 1.0 - exp(-15.0 * delta))
	# A cap peak can hide both eyes in a close shot. For a glance down at a
	# ticket or phone, let the pupils finish the turn under the peak.
	var down := -.21 if _id == "hero" else -.38
	var turn := Vector2(clampf(angles.x * .71, down, .32), clampf(angles.y * .76, -.73, .73))
	_watch_head = _watch_head.lerp(turn, 1.0 - exp(-9.0 * delta))
	_head.rotation.x += _watch_head.x
	_head.rotation.y += _watch_head.y
	var rest := angles - _watch_head
	var shift := Vector2(clampf(-rest.y * .017, -.0042, .0042), clampf(rest.x * .015, -.0024, .0023))
	_watch_eyes = _watch_eyes.lerp(shift, 1.0 - exp(-32.0 * delta))
	_gaze.position.x = lerpf(_gaze.position.x, _watch_eyes.x, .94 * _watch_weight)
	_gaze.position.y = lerpf(_gaze.position.y, _watch_eyes.y, .93 * _watch_weight)


func _face() -> void:
	if not is_instance_valid(_eyes):
		return
	var blink := fposmod(_elapsed, _blink_period)
	var lid := smoothstep(.0, .053, blink) * (1.0 - smoothstep(.073, .128, blink))
	var emotion := _expression if _talk_left > 0. else _mood
	var strength := 1. if _talk_left > .0 else smoothstep(.0, .23, _mood_left)
	var tension := strength if emotion == "anger" else .0
	var pleased := strength if emotion in ["kind","relief"] else .0
	var doubt := strength if emotion in ["guard","scent"] else .0
	var curious := strength if emotion == "curious" else .0
	var alarm := strength if emotion == "alarm" else .0
	var alert := minf(1.0, _stride.air + float(_gesture_kind == "flinch" and _gesture_left > .21) + alarm)
	var speech := 1.0 - smoothstep(.0, .16, maxf(.0, .16 - _talk_left)) if _talk_left > 0 else 0.0
	var jaw := speech * clampf(.48 + .37 * sin(_elapsed * 25) + .24 * sin(_elapsed * 13.67), .0, 1.0)
	var voice_jaw := float(get_meta("voice_jaw", -1.0))
	if voice_jaw >= .0 and speech > .0:
		jaw = clampf(voice_jaw, .0, 1.0) * speech
	_eyes.scale.y = maxf(.04, (1.0 - lid) * (1.0 - tension * .25 - .12 * pleased + .22 * alert))
	_mouth.scale = Vector3(1.0 + .14 * pleased - .14 * tension, 1.0 + jaw * 1.85 + alert, 1)
	_mouth.position.y = .056 - .0026 * jaw
	_mouth.rotation.z = .029 * pleased - .042 * tension + .018 * speech * sin(_elapsed * 9.7)
	if is_instance_valid(_gaze):
		# Shift the pupils together. In speech, hold eye contact between
		# two short glances and let the lower lip follow the jaw.
		var glance := smoothstep(.80, .985, sin(_elapsed * 1.53)) - smoothstep(.86, .98, cos(_elapsed * 2.3))
		_gaze.position.x = .0025 * glance + .0012 * _stride.bank
		_gaze.position.y = .00055 * sin(_elapsed * 4.7) + .0012 * alert
		_head.rotation.y *= 1.0 - .67 * speech
		_lip.scale.x = _mouth.scale.x
		_lip.position.y = .056 - .0087 * jaw - .0024 * alert
		_lip.rotation.z = _mouth.rotation.z
		_teeth.scale.x = _mouth.scale.x
		_teeth.scale.y = .15 + .94 * smoothstep(.18, .66, jaw)
		_teeth.position.y = .0548 - .0032 * jaw
		_teeth.position.z = lerpf(-.076, -.088, smoothstep(.07, .32, jaw))
		_teeth.rotation.z = _mouth.rotation.z
	# Raise the inner ends to a relaxed arc. A sceptical listener lifts
	# one brow while holding the other still. The lead side varies by person.
	var arch := .216 if _id in ["hero","lekha","officer","boss","petrovich","driver_kostya"] else .126
	var emphasis := .5 + .5 * sin(_elapsed * 5.7 + _manner * 3.1)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var lead := float((i == 1) == (_manner > .45))
		var lift := lead * (.0014 * sin(_elapsed * 2.11) + maxf(speech, .85 * strength) * (.0079 * doubt + .0035 * curious) * (.68 + .32 * emphasis))
		_brows[i].position.y = .135 + .005 * alert - .003 * tension + lift + .0018 * jaw + .0014 * pleased - .0014 * lid
		_brows[i].rotation.z = side * (-arch + .33 * tension - .017 * pleased - .078 * alert - .012 * jaw + .089 * doubt * (1.0 - lead))
		_brows[i].scale.y = 1.0 + .09 * jaw - .11 * pleased + .065 * emphasis * doubt
	_head.rotation.z += .052 * doubt * strength * (.56 + .44 * emphasis)
	_head.rotation.x += speech * (.038 * sin(_elapsed * 6.3) + .027 * sin(_elapsed * 3.2))


func _idle_moves(idle: float) -> void:
	if idle <= .001:
		return
	# Every person gets their own rhythm. Checking a cuff, shifting weight or
	# tugging at a lapel should never interrupt a handshake or a carried load.
	var loop := fposmod(_elapsed, 7.8 + _manner * 3.1)
	var beat := smoothstep(.32, .94, loop) * (1.0 - smoothstep(1.73, 2.32, loop)) * idle
	var pocket := smoothstep(3.14, 3.88, loop) * (1.0 - smoothstep(5.91, 6.65, loop)) * idle
	if _prop_kind.is_empty() and _id in ["hero","lekha","boss","timur","officer","rita"]:
		_arms[1].rotation.x -= .26 * pocket
		_arms[1].rotation.z += .06 * pocket
		_elbows[1].rotation.z -= .23 * pocket
		_elbows[1].rotation.x += .47 * pocket
		_chest.rotation.y += .087 * pocket
		_head.rotation.y -= .37 * pocket
	if _prop_kind == "parcel" or beat <= .001:
		return
	match _id:
		"hero", "sanya", "foreman", "driver_kostya":
			_arms[0].rotation.x += 1.17 * beat
			_arms[0].rotation.y -= .25 * beat
			_elbows[0].rotation.x += 1.87 * beat
			_elbows[0].rotation.z += .22 * beat
			_head.rotation.x -= .14 * beat
		"rita", "timur", "lida", "officer", "boss":
			_arms[0].rotation.x += .35 * beat
			_elbows[0].rotation.x += 1.51 * beat
			_elbows[0].rotation.z += .41 * beat
			_chest.rotation.y += .12 * beat
			_head.rotation.x -= .36 * beat
			_head.rotation.y += .18 * beat
		_:
			_head.rotation.y -= .56 * beat
			_chest.rotation.y -= .18 * beat
			_head.rotation.z += .09 * beat


func set_wetness(amount: float) -> void:
	# A wet wardrobe must not consume an instance uniform slot for every
	# resident and every hidden piece of clothing on the WebGL renderer.
	var wet := roundf(clampf(amount, .0, 1.) * 10.) * .1
	if is_equal_approx(_wetness, wet):
		return
	_wetness = wet
	_dampen()


func _dampen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for mesh in _garments:
		if mesh.material_override:
			mesh.material_override = _rain_material(mesh.material_override)
		else:
			for index in mesh.mesh.get_surface_count():
				var coat := _rain_material(mesh.get_active_material(index))
				mesh.set_surface_override_material(index, coat)
				if _id == "hero" and index == 1:
					_wet_coat = coat


func _rain_material(current: Material) -> Material:
	if not current is ShaderMaterial or current.shader != Fabric:
		return current
	var source: ShaderMaterial = current.get_meta("dry_cloth", current)
	# A newly bought top can be a duplicate of the previous, wet one.
	if current != source and current.get_shader_parameter("fabric_print") != source.get_shader_parameter("fabric_print"):
		current.remove_meta("dry_cloth")
		current.set_shader_parameter("rain", .0)
		source = current
	if _wetness <= .0:
		return source
	var key := [source, roundi(10. * _wetness)]
	var fabric: ShaderMaterial = _wet_fabrics.get(key)
	if fabric == null:
		fabric = source.duplicate() as ShaderMaterial
		fabric.set_meta("dry_cloth", source)
		fabric.set_shader_parameter("rain", _wetness)
		if _wet_fabrics.size() >= 256:
			_wet_fabrics.erase(_wet_fabrics.keys()[0])
		_wet_fabrics[key] = fabric
	return fabric


func shelter(wet: bool, owns_umbrella: bool, tint := Color.WHITE) -> void:
	_soaked = .0 if not wet or owns_umbrella else 1.0
	_sheltered = wet and owns_umbrella
	set_wetness(.18 if _sheltered else _soaked)
	if not wet or not owns_umbrella:
		if is_instance_valid(_umbrella):
			_umbrella.hide()
		return
	if not is_instance_valid(_umbrella):
		_umbrella = UMBRELLA.instantiate() as Node3D
		add_child(_umbrella)
		for mesh: MeshInstance3D in _umbrella.find_children("*", "MeshInstance3D", true, false):
			var original := mesh.get_active_material(0) as StandardMaterial3D
			if original:
				var canopy := original.duplicate() as StandardMaterial3D
				canopy.albedo_color = tint
				mesh.set_surface_override_material(0, canopy)
	_umbrella.visible = _prop_kind not in ["parcel","cake"] and not _prop_kind.begins_with("tv/")


func _keep_dry() -> void:
	if _prop_kind in ["parcel","cake"] or _prop_kind.begins_with("tv/"):
		return
	if _soaked > .0:
		_head.rotation.x -= .18
		_arms[0].rotation.x += 1.05
		_elbows[0].rotation.x += 1.57
		_elbows[0].rotation.z += .22
	if not is_instance_valid(_umbrella) or not _umbrella.visible or not is_inside_tree():
		return
	_arms[0].rotation = Vector3(.27, -.06, -.13)
	_elbows[0].rotation = Vector3(1.93, .14, .19)
	var grip := _elbows[0].to_global(Vector3(-.012, -.268, -.034))
	var rot := Basis.from_euler(Vector3(.176, .05, -.18 + .031 * sin(_gait * TAU)))
	_umbrella.global_transform = Transform3D(global_basis.orthonormalized() * rot, grip)


func _steady_prop(cycle: float) -> void:
	if not is_inside_tree() or not _prop_kind in ["flowers","disc","star","crew_bag","jacket"] or _prop.get_child_count() == 0:
		return
	var item := _prop.get_child(0) as Node3D
	var rotation := Vector3(-.27, .18, -.18)
	if _prop_kind == "crew_bag":
		rotation = Vector3(.10 * _motion * sin(cycle), 1.47, .041)
	elif _prop_kind == "jacket":
		rotation = Vector3(.14 * _motion * sin(cycle) - .056, .48, .11)
	elif _prop_kind == "disc":
		rotation = Vector3(.04, .29, -.17)
	var basis_hand := global_basis.orthonormalized() * Basis.from_euler(rotation)
	item.global_transform = Transform3D(basis_hand, _prop.global_position)


func dance(beat: float, mirrored: bool) -> void:
	if not is_instance_valid(_model):
		return
	var cycle := beat * TAU
	var direction := -1.0 if mirrored else 1.0
	var sway := direction * sin(cycle * .5)
	var drop := .5 - .5 * cos(cycle)
	_hips.position.y = .92 - .055 * drop
	_hips.position.x = .076 * sway
	_hips.rotation = Vector3(0, .16 * sway, -.18 * sway)
	_chest.rotation = Vector3(-.055 - .11 * drop, -.23 * sway, .13 * sway)
	_head.rotation = Vector3(.13 * drop, .15 * sway, -.07 * sway)
	for index in 2:
		var side := -1.0 if index == 0 else 1.0
		var reach := .5 + .5 * sway
		if index == 0:
			reach = 1.0 - reach
		_arms[index].rotation = Vector3(.30 + .30 * reach, .08 * side, side * (.24 + .68 * reach))
		_elbows[index].rotation = Vector3(.53 + .39 * (1.0 - reach), -.12 * side, .03 * side)
		_legs[index].rotation = Vector3(.20 * drop, .04 * side, side * .11 + .05 * sway)
		_knees[index].rotation.x = -.32 * drop
		_feet[index].rotation.x = .12 * drop


func _carry_parcel(cycle: float) -> void:
	var sway := 0.026 * sin(cycle) * _motion
	_arms[0].rotation = Vector3(0.65 - sway, -0.07, 0.03)
	_arms[1].rotation = Vector3(0.67 + sway, 0.07, -0.03)
	_elbows[0].rotation = Vector3(0.96 + sway, 0.15, 0.22)
	_elbows[1].rotation = Vector3(0.95 - sway, -0.15, -0.23)


func _settle_parcel(cycle: float) -> void:
	var sway := 0.026 * sin(cycle) * _motion
	var tilt := Basis.from_euler(Vector3(-0.031, 0.06, sway))
	var orientation := global_basis.orthonormalized() * tilt
	var grip := _prop.global_position + orientation * Vector3(-0.10, 0.017, 0.011)
	var parcel := _prop.get_child(0) as Node3D
	parcel.global_transform = Transform3D(orientation, grip)


func hold(kind: String) -> void:
	if kind == _prop_kind:
		return
	_begin_blend(.206 if kind == "parcel" or _prop_kind == "parcel" else .162)
	_prop_kind = kind
	if is_instance_valid(_umbrella):
		_umbrella.visible = _sheltered and kind not in ["parcel","cake"] and not kind.begins_with("tv/")
	if not is_instance_valid(_prop):
		return
	for child in _prop.get_children():
		child.free()
	if kind.begins_with("tv/"):
		TVGrip.put(self,_prop,kind)
	elif kind=="cake":
		CakeGrip.put(self)
	elif kind in ["cash", "bank_card"]:
		var card := kind == "bank_card"
		_box(_prop, Vector3(.087 if card else .14, .003 if card else .009, .055 if card else .069), Vector3(.02, -.015, -.024), Color("#437980") if card else Color("#99ad87"))
		_box(_prop, Vector3(.021 if card else .016, .002, .034 if card else .067), Vector3(.038, -.009, -.024), Color("#e6cf8e"))
	elif HELD_MODELS.has(kind):
		var item := HELD_MODELS[kind].instantiate() as Node3D
		_prop.add_child(item)
		if kind in ["phone", "receipt", "parcel"]:
			_prop_detail(item, kind)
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
				# Pinch the top edge at the thumb and keep the printed end
				# in front of the curled fingertips as the elbow straightens.
				var slip := Transform3D(Basis.from_euler(Vector3(1.92, -.19, -.21)), Vector3(.004, -.27, -.057))
				item.transform = _prop.transform.affine_inverse() * slip
			"phone":
				item.position = Vector3(0.002, -0.019, -0.037)
				item.rotation = Vector3(0.22, -0.14, -0.09)
			"keys":
				item.position = Vector3(0.001, -0.008, -0.014)
				item.rotation = Vector3(1.43, 0.14, 0.17)
			"parcel":
				if is_inside_tree():
					_carry_parcel(_gait * TAU)


func _prop_detail(item: Node3D, kind: String) -> void:
	# Stickers, tape, buttons and screen icons disappear into a few pixels
	# across the street. Keep the silhouette of the object in the hand.
	for mesh: MeshInstance3D in item.find_children("*", "MeshInstance3D", true, false):
		var shell := str(mesh.name).ends_with("корпус")
		mesh.visibility_range_end = 12.0
		if shell:
			mesh.visibility_range_end = 55.0 if kind == "parcel" else 24.0
		mesh.visibility_range_end_margin = 1.0
		if not shell or kind != "parcel":
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func gesture(kind: String) -> void:
	if kind not in ["kick","swing","flinch","guard"]:
		_begin_blend(.11)
	_gesture_kind = kind
	_gesture_left = GESTURE_TIME


func _begin_blend(seconds: float) -> void:
	if not is_instance_valid(_prop) or not is_inside_tree():
		return
	_blend_time = .0
	_blend_span = seconds
	_pose_from.assign([_arms[0].quaternion, _arms[1].quaternion, _elbows[0].quaternion, _elbows[1].quaternion,
		_chest.quaternion, _head.quaternion])


func _ease_pose(dt: float) -> void:
	# Interruptions start at the visible pose. Apply the blend before
	# attaching the item or solving a two-handed grip, never afterwards.
	_blend_time += dt
	if dt <= .0 or _blend_time >= _blend_span or _stride.skid > .01:
		_pose_from.clear()
		return
	var t := smoothstep(.0, _blend_span, _blend_time)
	for i in 2:
		_arms[i].quaternion = _pose_from[i].slerp(_arms[i].quaternion, t)
		_elbows[i].quaternion = _pose_from[i + 2].slerp(_elbows[i].quaternion, t)
	if _sit < .1:
		_chest.quaternion = _pose_from[4].slerp(_chest.quaternion, t)
		if _watch_weight < .01 and not has_meta("look_at_point"):
			_head.quaternion = _pose_from[5].slerp(_head.quaternion, t)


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
