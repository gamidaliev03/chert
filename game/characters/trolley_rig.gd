extends RefCounted

const Person := preload("res://characters/street_skin.gd")
const BAR := Vector3(.269, 1.036, .65)
const FOOT := Vector3(.237, .297, .77)
const THUMB := Vector3(.010, -.277, -.027)
const PUSH_SECONDS := .55
const CONTACT := .27
var _bank := .0
var _load := .0
var _roll := .0
var _clock := .0
var _shock := .0
var soles := [Vector3.ZERO, Vector3.ZERO]


func animate(cart: Node3D, hero: Person, dt: float, speed: float, steer: float, push: float,
		brake: float, air: float, impact: float, lift: float, turn: float) -> void:
	_clock += dt
	var fast := smoothstep(1.2, 16., absf(speed))
	var release := CONTACT + clampf(.405 / (maxf(2.2, absf(speed)) * PUSH_SECONDS), .037, .315)
	var kick := smoothstep(.012, .247, push) * (1.0 - smoothstep(release, .89, push))
	kick *= 1.0 - maxf(air, lift)
	var follow := (1.0 - exp(-12.0 * dt)) if dt > .0 else 1.0
	_bank = lerpf(_bank, clampf(turn * .8 + steer * .20, -1., 1.), follow)
	_load = lerpf(_load, brake, follow)
	_shock = maxf(impact, _shock * exp(-8.0 * dt))
	_roll += dt * speed
	var lean := _bank * (.5 + .5 * fast) * (1.0 - kick * .8)
	var shake := (sin(_roll * 6.1) + .47 * sin(_roll * 13.1)) * .004 * fast * (1. - air)
	var bob := .006 * sin(_clock * 3.21) + shake
	var drop := .094 * _load + .132 * _shock + .055 * absf(lean) + .060 * air
	var pelvis := Vector3(.174 * lean, 1.038 - .045 * fast - drop + bob, .921 + .034 * fast + .108 * _load + .078 * lift)
	pelvis = pelvis.lerp(Vector3(-.104, .776, .994 + .051 * smoothstep(CONTACT, release, push)), kick)
	var crouch := -.434 - .279 * fast + .134 * _load - .176 * _shock + .163 * lift + .122 * kick
	hero.pose(.0, false, dt)
	hero._hips.position = pelvis - hero.position
	hero._hips.rotation = Vector3(.0, -.067 * lean + .122 * kick, -.052 * lean)
	hero._chest.rotation = Vector3(crouch + .5 * bob, -.079 * lean - .131 * kick, -.16 * lean - .129 * kick)
	var grin := smoothstep(.20, .51, push) * (1.0 - smoothstep(.68, .97, push)) * (1.0 - air)
	hero._head.rotation = Vector3(-.76 * crouch + .04 * sin(_clock * 4.2) - .12 * _shock + .09 * grin,
		-.293 * _bank - .37 * grin, .085 * lean + shake - .16 * grin)
	if grin > .01:
		hero._mouth.scale = Vector3(1.0 + grin * .19, 1.0 + grin * 1.56, 1.0)
		hero._teeth.scale.y = .15 + .81 * grin
		hero._teeth.position.z = lerpf(-.076, -.088, smoothstep(.08, .34, grin))
		hero._lip.position.y -= grin * .008
		hero._eyes.scale.y *= 1.0 - .17 * grin
	if air > .05 or _shock > .15:
		hero._mouth.scale.y = 1.0 + 1.7 * air + _shock
		hero._eyes.scale.y *= 1.0 + .24 * air - .69 * _shock
		for brow: Node3D in hero._brows:
			brow.position.y += .006 * air - .002 * _shock
	var free := _free_foot(push, release)
	var weight := maxf(air, lift)
	free = free.lerp(FOOT, weight)
	free.y += .128 * sin(weight * PI)
	soles[0] = Vector3(-free.x, free.y, free.z)
	soles[1] = FOOT
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var hand := Vector3(BAR.x * side, BAR.y, BAR.z)
		var thumb := Vector3(THUMB.x * side, THUMB.y, THUMB.z)
		_reach(hero._arms[i],hero._elbows[i],thumb,cart.to_global(hand),cart.global_basis * Vector3(side*.76, -.25, 1.))
		var shoe: Node3D = hero._feet[i]
		_reach(hero._legs[i],hero._knees[i],shoe.position,cart.to_global(soles[i]),cart.global_basis * Vector3(side*.52, .0, -1.))
		var toe := .0
		if i == 0:
			toe = -.62 * smoothstep(release, release + .13, push) * (1.0 - smoothstep(.74,.99,push)) * (1.0 - weight)
		shoe.global_basis = cart.global_basis * Basis.from_euler(Vector3(toe, -.046 * side, .0))
	hero._sync_pose()


func _free_foot(push: float, release: float) -> Vector3:
	if push <= .0 or push >= 1.:
		return FOOT
	var far_side := Vector3(.45, .376, .77)
	var plant := Vector3(.448, .081, .833)
	var toe := Vector3(.446, .081, 1.238)
	var high := Vector3(.469, .693, 1.493)
	var swing := release + (1.0 - release) * .425
	if push < .14:
		return FOOT.lerp(far_side, smoothstep(.0, .14, push))
	if push < CONTACT:
		return far_side.lerp(plant, smoothstep(.14, CONTACT, push))
	if push < release:
		return plant.lerp(toe, (push - CONTACT) / (release - CONTACT))
	if push < swing:
		var t := (push - release) / (swing - release)
		return toe.lerp(high, t * (2.0 - t))
	var back := smoothstep(swing, 1.0, push)
	var foot := high.lerp(FOOT, back)
	foot.y += .12 * sin(PI * back)
	return foot


func _reach(upper: Node3D, lower: Node3D, socket: Vector3, target: Vector3, pole: Vector3) -> void:
	var parent := upper.get_parent_node_3d()
	var aim := parent.to_local(target) - upper.position
	var line := aim.normalized()
	var bend := (parent.global_basis.inverse() * pole).slide(line).normalized()
	var a := lower.position.length()
	var b := socket.length()
	var length := clampf(aim.length(), absf(a-b) + .0001, a + b - .0001)
	var axial := (a*a - b*b + length*length) / (2.0 * length)
	var joint := line * axial + bend * sqrt(maxf(.0, a*a - axial*axial))
	upper.quaternion = Quaternion(lower.position.normalized(), joint.normalized())
	var axis := upper.basis.inverse() * (line * length - joint)
	lower.quaternion = Quaternion(socket.normalized(), axis.normalized())
