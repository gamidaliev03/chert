extends RefCounted

# The rider owns movement and collisions. Wheel rotation, the tailwhip and
# hand/foot placement are entirely visual and cannot advance the game clock.
const Model := preload("res://characters/meshes/samokat.glb")
const Contact := preload("res://characters/scooter_shadow.gdshader")
const RADIUS := .091
const FRONT := -.455
const REAR := .439
const GRIP := Vector3(.192, .853, .085)
const ANKLE := .081
const TOP := .110
const PUSH_TIME := .55
static var _shade: ShaderMaterial
var _probe: PhysicsRayQueryParameters3D
var _patches: Array[MeshInstance3D] = []
var _chassis: Node3D
var _fork: Node3D
var _bar: Node3D
var _deck: Node3D
var _front: Node3D
var _rear: Node3D
var _slope := .0
var _offset := .0
var _rotation := .0
var _right := Vector3(.198, ANKLE, .10)
var weight := .0
var speed := .0
var steering := .0
var push := .0
var brake := .0
var air := .0
var spin := .0


func _init(visual: Node3D) -> void:
	_chassis = Model.instantiate() as Node3D
	visual.add_child(_chassis)
	_deck = _chassis.find_child("Deck", true, false)
	_fork = _chassis.find_child("Fork", true, false)
	_bar = _chassis.find_child("Bar", true, false)
	_front = _chassis.find_child("FrontWheel", true, false)
	_rear = _chassis.find_child("RearWheel", true, false)
	_probe = PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, 1)
	if _shade == null:
		_shade = ShaderMaterial.new()
		_shade.shader = Contact
	for i in 3:
		var mesh := PlaneMesh.new()
		mesh.size = Vector2(.22, .32) if i < 2 else Vector2(.53, 1.26)
		mesh.material = _shade
		var shade := MeshInstance3D.new()
		shade.name = "Contact%d" % i
		shade.mesh = mesh
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shade.hide()
		visual.add_child(shade)
		_patches.append(shade)


func inputs(blend: float, pace: float, steer: float, thrust: float, stopping: float, floating: float, flip: float) -> void:
	weight = smoothstep(.0, 1., blend)
	speed = clampf(pace, .0, 13.)
	steering = clampf(steer, -1., 1.)
	push = clampf(thrust, .0, 1.)
	brake = clampf(stopping, .0, 1.)
	air = clampf(floating, .0, 1.)
	spin = clampf(flip, .0, 1.)
	_chassis.visible = weight > .0
	if weight <= .0:
		for patch in _patches:
			patch.hide()
		_right = Vector3(.198, ANKLE, .10)
		_offset = .0
		_slope = .0


func apply(body, dt: float, landing: float) -> void:
	var riding := smoothstep(.0, 2.6, speed)
	var fast := smoothstep(.8, 10.5, speed)
	var trick := smoothstep(.0, .24, spin) * (1.0 - smoothstep(.72, 1., spin))
	var kick := smoothstep(.0, .26, push) * (1.0 - smoothstep(.47, 1., push))
	var turn := steering * (.26 + .74 * fast)
	_ground(body, dt)
	# Wheel spin follows arc length. The front fork steers independently
	# of the deck, which rotates about the actual bearing below the stem.
	_rotation = fposmod(_rotation - speed * dt / RADIUS, TAU)
	_front.rotation.x = _rotation
	_rear.rotation.x = _rotation
	_fork.rotation.y = -steering * lerpf(.42, .17, fast)
	_bar.rotation.x = 1.31 * (1.0 - smoothstep(.0, .72, weight))
	_deck.rotation.y = TAU * smoothstep(.0, 1., spin)
	var tilt := _slope + air * (.09 - .07 * trick)
	var bank := -.17 * turn
	_chassis.rotation = Vector3(tilt, .0, bank)
	_chassis.position = Vector3(-.46 * (1.0 - weight), _offset + .068 * sin(weight * PI), .0)
	_shadows(body)

	var drop := .101 * kick + .156 * brake + .070 * landing
	var hips := Vector3(-.023 - .037 * kick, .861 + .075 * riding - drop, .077 + .094 * brake)
	hips.y += air * .041 + trick * .048
	hips.x += .032 * turn
	hips.z += .032 * kick
	var pose := Vector3(-.314 - .17 * fast - .098 * kick - .17 * brake - .11 * trick, -.064, -.103 * turn)
	var pelvis := Vector3(.0, .055 + .094 * kick, -.03 * turn)
	body._hips.position = Vector3(body._hips.position).lerp(_chassis.transform * hips, weight)
	_blend(body._hips, _chassis.basis * Basis.from_euler(pelvis), weight)
	_blend(body._chest, Basis.from_euler(pose), weight)
	_blend(body._head, Basis.from_euler(Vector3(-.72 * pose.x - .06 * air, -.22 * steering, .11 * turn)), weight)
	var foot := Vector3(-.018, TOP + ANKLE + .057 * air + .184 * trick, -.083 + .126 * trick)
	var target := _pushing_foot(riding, trick)
	_right = _right.lerp(target, 1.0 - exp(-48.0 * dt) if dt > 0 else 1.0)
	var release := _toe_off()
	var touch := smoothstep(.20, .28, push) * (1.0 - smoothstep(release, release + .067, push))
	var stand := (1.0 - riding) * (1.0 - smoothstep(.0, .124, push) + smoothstep(.88, 1., push))
	var contact := maxf(stand, touch) * (1.0 - air)
	var pushed := smoothstep(release, release + (1.0 - release) * .29, push) * (1.0 - smoothstep(.76, 1., push))
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var grip := _bar.to_global(Vector3(GRIP.x * side, GRIP.y, GRIP.z))
		_reach(body._arms[i], body._elbows[i], Vector3(.010 * side, -.277, -.027), grip,
			Vector3(side * .55, -.44, 1.0))
		var shoe: Node3D = body._feet[i]
		var spot := _chassis.to_global(foot if i == 0 else _right)
		var plane := _chassis.global_basis
		if i == 1 and contact > .0:
			# The free foot plants on the pavement even when the board
			# banks away from it. Follow a kerb only within a shoe's reach.
			var hit := _ray(body, spot)
			var normal := Vector3.UP
			var y := _chassis.global_position.y
			if not hit.is_empty() and hit.normal.y > .68 and absf(hit.position.y - y) < .25:
				y = hit.position.y
				normal = hit.normal
			var flat := Basis.looking_at(-_chassis.global_basis.z.slide(normal).normalized(), normal)
			plane = plane.slerp(flat, contact)
			spot.y = lerpf(spot.y, y + ANKLE / normal.y, contact)
		_reach(body._legs[i], body._knees[i], shoe.position, spot,
			Vector3(side * (.143 + .29 * trick), .03, -1.0))
		var orientation := Vector3(-.11 * air, .11, .0) if i == 0 else Vector3(
			-.54 * pushed - .22 * trick - .066 * air, -.12 - .12 * kick - .28 * brake, .0)
		var shoe_basis := plane * Basis.from_euler(orientation)
		_blend(shoe, shoe.get_parent_node_3d().global_basis.inverse() * shoe_basis, weight)


func _toe_off() -> float:
	# The shoe touches at 28% of the push cycle, in time with the sound.
	# At speed it sweeps the same distance in a shorter contact interval.
	return .28 + clampf(.535 / (maxf(2.6, speed) * PUSH_TIME), .081, .36)


func _pushing_foot(riding: float, trick: float) -> Vector3:
	var parked := Vector3(.198, ANKLE, .10)
	var glide := Vector3(.023, ANKLE + TOP, .208)
	var rest := parked.lerp(glide, riding)
	rest.y += .117 * sin(PI * riding)
	var pedal := Vector3(.035, ANKLE + .21, .406)
	rest = rest.lerp(pedal, brake * riding)
	if push > .0:
		var release := _toe_off()
		var plant := Vector3(.194, ANKLE, -.213)
		var toe := Vector3(.191, ANKLE + .012, .322)
		var high := Vector3(.198, .286, .588)
		var launch := release + (1.0 - release) * .34
		if push < .28:
			var swing := smoothstep(.0, .28, push)
			rest = rest.lerp(plant, swing)
			rest.y += sin(swing * PI) * .136
		elif push < release:
			rest = plant.lerp(toe, (push - .28) / (release - .28))
		elif push < launch:
			var toe_off := (push - release) / (launch - release)
			rest = toe.lerp(high, toe_off * (2.0 - toe_off))
		else:
			rest = high.lerp(rest, smoothstep(launch, 1., push))
	return rest.lerp(Vector3(.048 + .18 * trick, .264 + .173 * trick, .227 + .153 * trick), air)


func _reach(upper: Node3D, lower: Node3D, end: Vector3, world: Vector3, pole: Vector3) -> void:
	# Two-bone inverse kinematics in the parent's space. The pole selects
	# the bending plane independently for elbows (back) and knees (front).
	var aim := upper.get_parent_node_3d().to_local(world) - upper.position
	var along := aim.normalized()
	var normal := pole.slide(along).normalized()
	var a := lower.position.length()
	var b := end.length()
	var length := clampf(aim.length(), absf(a-b) + .0001, a + b - .0001)
	var axial := (a*a - b*b + length*length) / (2.0 * length)
	var joint := along * axial + normal * sqrt(maxf(.0, a*a - axial*axial))
	var first := Basis(Quaternion(lower.position.normalized(), joint.normalized()))
	var toward := first.inverse() * (along * length - joint)
	var second := Basis(Quaternion(end.normalized(), toward.normalized()))
	_blend(upper, first, weight)
	_blend(lower, second, weight)


static func _blend(node: Node3D, target: Basis, amount: float) -> void:
	node.quaternion = node.quaternion.slerp(target.orthonormalized().get_rotation_quaternion(), amount)


func _ground(body: Node3D, dt: float) -> void:
	var nose := _ray(body, body.to_global(Vector3(.0, .0, FRONT)))
	var tail := _ray(body, body.to_global(Vector3(.0, .0, REAR)))
	var pitch := .0
	var rise := .0
	if not nose.is_empty() and not tail.is_empty():
		var dy := float(nose.position.y - tail.position.y)
		pitch = clampf(atan2(dy, REAR - FRONT), -.49, .49)
		rise = clampf(.5 * (nose.position.y + tail.position.y) - body.global_position.y, -.10, .16)
	var t := 1.0 - exp(-31.0 * dt) if dt > .0 else 1.0
	_slope = lerpf(_slope, pitch * (1.0 - air), t)
	_offset = lerpf(_offset, rise * (1.0 - air), t)


func _ray(body: Node3D, at: Vector3) -> Dictionary:
	_probe.from = at + Vector3.UP * .34
	_probe.to = at - Vector3.UP * 1.43
	return body.get_world_3d().direct_space_state.intersect_ray(_probe)


func _shadows(body: Node3D) -> void:
	for i in 3:
		var at := _front.global_position if i == 0 else _rear.global_position
		if i == 2:
			at = _deck.to_global(Vector3(.0, -.024, .426))
		var hit := _ray(body, at)
		var patch := _patches[i]
		if hit.is_empty() or hit.normal.y < .51:
			patch.hide()
			continue
		var gap := maxf(.0, at.y - hit.position.y - RADIUS)
		var strength := weight * (1.0 - smoothstep(.0, 1.28 if i == 2 else .43, gap))
		if strength < .018:
			patch.hide()
			continue
		patch.show()
		var up: Vector3 = hit.normal
		var axis := _fork.global_basis if i == 0 else _deck.global_basis
		var forward := -axis.z.slide(up).normalized()
		var size := 1.0 + .51 * gap
		var density := strength * (.28 if i == 2 else .63)
		var basis := Basis.looking_at(forward, up).scaled_local(Vector3(size, density, size))
		patch.global_transform = Transform3D(basis, hit.position + up * (.006 if i == 2 else .009))
