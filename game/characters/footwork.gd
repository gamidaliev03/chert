extends RefCounted

# Grounded steps live in world space. A foot can stay at its last contact
# while the root keeps moving, turns, or shifts its weight onto the other leg.
const Stride := preload("res://characters/stride.gd")
const Reach := preload("res://characters/street_reach.gd")
const SOLE := .0805
const MAX_LENGTH := Stride.THIGH + Stride.SHIN - .0004
const ContactShade := preload("res://characters/scooter_shadow.gdshader")
static var _plane: PlaneMesh
static var _render_patches := DisplayServer.get_name() != "headless"


class Foot:
	var anchor := Vector3.INF
	var facing := Vector3.FORWARD
	var phase := 1.
	var at := Vector3.INF
	var lift := .0
	var toe := .0
	var normal := Vector3.UP
	var plane := Vector3.INF
	var sample_age := .0
	var rest := Vector3.INF
	var rest_lift := .0
	var release := .0
	var delay := .0
	var target := Vector3.ZERO
	var shoe := Basis.IDENTITY


var _feet: Array[Foot] = [Foot.new(), Foot.new()]
var _query: PhysicsRayQueryParameters3D
var _position := Vector3.INF
var _heading := Vector3.FORWARD
var _move_angle := .0
var _rest_heading := Vector3.INF
var _settle := .5
var _dip := .0
var _walking := false
var _sitting := false
var _valid := false
var distance_squared := .0
var grade := .0
var _shadow: MultiMeshInstance3D
# Deliberately monotonic, including across jumps. Street sounds and dust are
# consumed by a render frame which can follow several movement steps.
var strikes := 0
var contact_at := Vector3.INF
var contact_normal := Vector3.UP
var contact_side := 0


func track(actor: Node3D, speed: float, dt: float) -> Vector3:
	var base := actor.global_position
	var moved := base - _position
	_position = base
	if dt <= .0 or dt > .20 or moved.length_squared() > maxf(.13, 3. * (speed * dt) ** 2):
		reset()
		_heading = -actor.global_basis.z.normalized()
		return Vector3.FORWARD
	moved.y = .0
	# In-place animations (previews, chairs, vehicles) have no ground travel.
	if speed > .15 and moved.length_squared() < .00000001:
		reset()
		return Vector3.FORWARD
	_valid = true
	if moved.length_squared() > .00000004 and speed > .045:
		var dir := moved.normalized()
		if _walking:
			# A reversal of input must not flip the legs and shoulders through
			# each other. Turn the step with the pivoting torso first.
			var turn := _heading.signed_angle_to(dir, Vector3.UP)
			if absf(turn) > 2.8:
				var rotation := _heading.signed_angle_to(-actor.global_basis.z, Vector3.UP)
				if absf(rotation) > .087:
					turn = signf(rotation) * absf(turn)
			dir = _heading.rotated(Vector3.UP, clampf(turn * (1. - exp(-54. * dt)), -17. * dt, 17. * dt))
		_heading = dir
	var dir_local := actor.global_basis.orthonormalized().transposed() * _heading
	var angle := atan2(-dir_local.x, -dir_local.z) if speed > .045 else .0
	_move_angle = rotate_toward(_move_angle, angle, 10. * dt) if _walking or speed <= .045 else angle
	return Vector3.FORWARD.rotated(Vector3.UP, _move_angle)


func reset() -> void:
	if not _valid:
		return
	for foot in _feet:
		foot.at = Vector3.INF
		foot.anchor = Vector3.INF
		foot.plane = Vector3.INF
		foot.normal = Vector3.UP
		foot.phase = 1.
		foot.release = .0
		foot.rest = Vector3.INF
	if _shadow:
		_shadow.visible = false
	_settle = .5
	contact_at = Vector3.INF
	_move_angle = .0
	_rest_heading = Vector3.INF
	grade = .0
	_dip = .0
	_walking = false
	_sitting = false
	_valid = false


func apply(actor, speed: float, travel: Vector3, dt: float, seated: bool) -> void:
	if not _valid:
		return
	var stride: Stride = actor._stride
	var hips: Node3D = actor._hips
	var frame := hips.get_parent_node_3d().global_transform
	var axis := frame.basis.orthonormalized()
	var local := frame.affine_inverse()
	var walking := speed > .045 and not seated
	var pivot := .0
	if not _rest_heading.is_finite() or _walking or walking or seated:
		_rest_heading = -axis.z
	else:
		pivot = _rest_heading.signed_angle_to(-axis.z, Vector3.UP)
	var turn_in_place := absf(pivot) > .43 and _settle > .316
	if (_walking and not walking) or _sitting != seated or turn_in_place:
		# Set down the airborne shoe first. Only then release the support leg
		# and take a small balancing step, instead of sliding both shoes home.
		_settle = .0
		for foot in _feet:
			foot.rest = foot.at
			foot.rest_lift = foot.lift
		var offset := .051 if seated or _sitting else .145
		var left_support := pivot < .0 if turn_in_place else _feet[0].lift <= _feet[1].lift
		_feet[0].delay = offset if left_support else .0
		_feet[1].delay = offset - _feet[0].delay
		_rest_heading = -axis.z
	_settle += dt
	_walking = walking
	_sitting = seated
	var squeeze := .0
	var height := frame.basis.y.length()
	var right := frame.basis.x if walking else _rest_heading.cross(Vector3.UP) * frame.basis.x.length()
	var width := .014 + .091 * absf(travel.x) * stride.motion + .022 * stride.duck
	var yaw := .13 - .08 * stride.motion
	for i in 2:
		var foot := _feet[i]
		var side := -1. if i == 0 else 1.
		var leg: Node3D = actor._legs[i]
		var centre := frame.origin + right * (leg.position.x + side * width)
		var facing := (-axis.z if walking else _rest_heading).rotated(Vector3.UP, -side * yaw)
		if not foot.at.is_finite():
			foot.facing = facing
		var phase := fposmod(stride.phase + .5 * i, 1.)
		var landed := walking and phase < foot.phase and foot.phase < 1. and phase <= stride.contact
		if walking:
			var step := stride.step[i]
			var goal := centre + _heading * step.x * height
			plant(foot, phase, stride.contact, goal, facing, dt, speed)
			foot.lift = maxf(step.y, .075 * foot.release)
			foot.toe = step.z
		else:
			var rear := -.35 if seated else .023 * side
			settle(foot, centre - _rest_heading * frame.basis.z.length() * rear, facing, dt)
		var normal := measure(actor, foot, frame.origin.y, dt)
		if landed and foot.lift < .045:
			strikes += 1
			contact_side = i
			contact_normal = normal
			contact_at = foot.at
		# A scaled rig requires the transpose for normals. Align the actual
		# sole plane, including its outer edge on a cross slope.
		var ground := frame.basis.transposed() * normal
		var up := ground.normalized()
		var forward := (local.basis * foot.facing).slide(up).normalized()
		foot.shoe = Basis.looking_at(forward, up) * Basis(Vector3.RIGHT, foot.toe)
		var ankle := foot.at + Vector3.UP * ((SOLE + foot.lift) * ground.length() / normal.y)
		foot.target = local * ankle
		var relative := foot.target - hips.transform * leg.position
		var limit := sqrt(maxf(.0, MAX_LENGTH ** 2 - relative.x ** 2 - relative.z ** 2))
		squeeze = maxf(squeeze, -relative.y - limit)
	_dip = minf(.18, maxf(squeeze, _dip * exp(-20. * dt)))
	hips.position.y -= _dip
	var ground_normal := (_feet[0].normal + _feet[1].normal).normalized()
	var rise := -ground_normal.dot(_heading) / ground_normal.y if walking else .0
	grade = lerpf(grade, clampf(rise, -.37, .37), 1. - exp(-12. * dt))
	for i in 2:
		var foot := _feet[i]
		var shoe: Node3D = actor._feet[i]
		var knee: Node3D = actor._knees[i]
		var pole := axis * Vector3(.105 if i else -.105, .0, -1.)
		Reach._aim(actor._legs[i], knee, shoe.position, frame * foot.target, pole, 1.)
		var leg_frame := (local.basis * knee.global_basis).orthonormalized()
		shoe.quaternion = (leg_frame.transposed() * foot.shoe).get_rotation_quaternion()
	if _render_patches:
		shade(actor, height)


func plant(foot: Foot, phase: float, contact: float, goal: Vector3, facing: Vector3, dt: float, speed: float) -> void:
	var t := phase / contact
	var engaged := t <= 1.
	if engaged and (phase < foot.phase or not foot.anchor.is_finite()):
		foot.anchor = goal
		foot.facing = facing
		foot.release = .0
	var at := goal
	if foot.anchor.is_finite():
		var weight := 1. - smoothstep(.75, 1.15, t)
		var centre := Vector3(_position.x, goal.y, _position.z)
		var anchor := Vector3(foot.anchor.x, goal.y, foot.anchor.z)
		# If the direction reverses while the toe is down, unweight the
		# trailing shoe before it reaches the leg's extension limit.
		if centre.distance_squared_to(anchor) > .51 * .51 or foot.release > .0:
			foot.release = minf(1., foot.release + 15. * dt)
			weight *= 1. - smoothstep(.1, 1., foot.release)
		at = goal.lerp(centre.move_toward(anchor, .56), weight)
		if t > 1.15:
			foot.anchor = Vector3.INF
			foot.release = .0
	if t > .75:
		foot.facing = turn_shoe(foot.facing, facing, dt)
	foot.phase = phase
	if foot.at.is_finite():
		var old := Vector3(foot.at.x, at.y, foot.at.z)
		at = old.move_toward(at, maxf(5.5, speed * 1.75 + 1.78) * dt)
	foot.at = at


func settle(foot: Foot, centre: Vector3, facing: Vector3, dt: float) -> void:
	foot.anchor = Vector3.INF
	foot.phase = 1.
	foot.toe = move_toward(foot.toe, .0, 4.5 * dt)
	foot.facing = turn_shoe(foot.facing, facing, dt)
	if _settle > .347 or not foot.rest.is_finite():
		foot.at = centre
		foot.lift = .0
		return
	var t := clampf((_settle - foot.delay) / .20, .0, 1.)
	var blend := smoothstep(.0, 1., t)
	foot.at = foot.rest.lerp(centre, blend)
	var drop := foot.rest_lift * (1. - smoothstep(.0, .109, _settle))
	foot.lift = drop + minf(.071, foot.rest.distance_to(centre) * .33) * sin(PI * t)


func turn_shoe(previous: Vector3, facing: Vector3, dt: float) -> Vector3:
	var turn := previous.signed_angle_to(facing, Vector3.UP)
	return previous.rotated(Vector3.UP, clampf(turn, -14. * dt, 14. * dt))


func measure(actor: Node3D, foot: Foot, base: float, dt: float) -> Vector3:
	foot.sample_age += dt
	var p := Vector3(foot.at.x, base, foot.at.z)
	var period := .18 if not _walking and _settle > .36 else (.103 if distance_squared > 144. else .0)
	if not foot.plane.is_finite() or foot.sample_age >= period or p.distance_squared_to(foot.plane) > .22:
		if not _query:
			_query = PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, 1)
		_query.from = p + Vector3.UP * .31
		_query.to = p - Vector3.UP * .38
		var hit := actor.get_world_3d().direct_space_state.intersect_ray(_query)
		if not hit.is_empty() and hit.normal.y > .62:
			foot.normal = hit.normal
			foot.plane = hit.position
		else:
			foot.normal = Vector3.UP
			foot.plane = p
		foot.sample_age = .0
	var rise := (foot.plane - p).dot(foot.normal) / foot.normal.y
	foot.at.y = base + clampf(rise, -.18, .2)
	return foot.normal


func shade(actor, height: float) -> void:
	# Both contacts share a single transparent draw and an existing shader.
	# Their planes sit on the local slope, even with world shadows disabled.
	if distance_squared >= 81.:
		if _shadow:
			_shadow.visible = false
		return
	if not _shadow:
		if not _plane:
			_plane = PlaneMesh.new()
			_plane.size = Vector2.ONE
			var material := ShaderMaterial.new()
			material.shader = ContactShade
			_plane.material = material
		_shadow = MultiMeshInstance3D.new()
		_shadow.name = "FootContact"
		_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shadow.multimesh = MultiMesh.new()
		_shadow.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		_shadow.multimesh.mesh = _plane
		_shadow.multimesh.instance_count = 2
		_shadow.custom_aabb = AABB(Vector3(-1., -.48, -1.), Vector3(2, 1, 2))
		actor._model.add_child(_shadow)
	_shadow.visible = true
	var local := _shadow.global_transform.affine_inverse()
	var fade := .37 * (1. - smoothstep(36., 81., distance_squared))
	for i in 2:
		var foot := _feet[i]
		var forward := foot.facing.slide(foot.normal).normalized()
		var shade_at := foot.at + foot.normal * .014 + forward * .042 * height
		var opacity := fade * (1. - smoothstep(.0, .265, foot.lift))
		var scale := Vector3(.328 * height, maxf(.0001, opacity), .529 * height)
		var plane := Basis.looking_at(forward, foot.normal) * Basis.from_scale(scale)
		_shadow.multimesh.set_instance_transform(i, local * Transform3D(plane, shade_at))
