extends RefCounted

# The right hand can already be carrying a phone, a shopping bag or a
# receipt. Use the free left hand for an apple, leaving the prop untouched.
const PALM := Vector3(-.012, -.317, -.075)


static func palm(actor) -> Vector3:
	return actor._elbows[0].to_global(PALM)


static func apply(actor, pose: Dictionary) -> void:
	var weight := clampf(float(pose.weight), .0, 1.)
	if weight <= .0:
		return
	var chest: Node3D = actor._chest
	var arm: Node3D = actor._arms[0]
	var elbow: Node3D = actor._elbows[0]
	var free: bool = not actor._sheltered and actor._prop_kind != "parcel"
	match pose.move:
		"gather":
			_gather(actor, pose, weight)
		"call":
			# Actual handset to ear. The wrist should travel outside the face.
			if actor._prop_kind == "phone":
				var ear: Vector3 = actor._head.to_global(Vector3(.128, .081, -.001))
				_aim(actor._arms[1], actor._elbows[1], Vector3(.012, -.28, -.044), ear,
					actor.global_basis * Vector3(.77, -1., -.5), weight)
				actor._head.rotation.z -= .18 * weight
				actor._head.rotation.x += .18 * weight
		"film":
			if actor._prop_kind == "phone":
				actor._arms[1].rotation = actor._arms[1].rotation.lerp(Vector3(1.31, .25, .074), weight)
				actor._elbows[1].rotation = actor._elbows[1].rotation.lerp(Vector3(1.42, .14, -.19), weight)
				if free:
					actor._arms[0].rotation = actor._arms[0].rotation.lerp(Vector3(1.24, -.44, -.09), weight)
					actor._elbows[0].rotation = actor._elbows[0].rotation.lerp(Vector3(1.55, -.42, .49), weight)
		"applaud":
			if free and actor._prop_kind == "":
				var phase := float(pose.time) * (17.2 + 3.8 * float(actor._manner))
				var clap := smoothstep(.08, .96, .5 + .5 * cos(phase))
				var rig: Node3D = actor._hips.get_parent_node_3d()
				for i in 2:
					var side := -1. if i == 0 else 1.
					var grip := rig.to_global(Vector3(side * (.044 + .172 * clap), 1.198 + .045 * sin(phase), -.407))
					var socket := Vector3(side * .012, -.28, -.036)
					_aim(actor._arms[i], actor._elbows[i], socket, grip, actor.global_basis * Vector3(side, -1., .33), weight)
				actor._head.rotation.x += (.041 + .032 * sin(phase)) * weight
		"signal":
			if free:
				var wave := sin(float(pose.time) * 12.4)
				arm.rotation = arm.rotation.lerp(Vector3(1.25, -.09, -1.09 + .23 * wave), weight)
				elbow.rotation = elbow.rotation.lerp(Vector3(1.56, .2, -.58 - .46 * wave), weight)
			chest.rotation.y += .17 * weight
		"halt":
			if free:
				arm.rotation = arm.rotation.lerp(Vector3(1.34, -.15, -.07), weight)
				elbow.rotation = elbow.rotation.lerp(Vector3(.31, .17, -.17), weight)
			chest.rotation.y -= .31 * weight
			actor._head.rotation.x -= .11 * weight
		"shield":
			if free:
				arm.rotation = arm.rotation.lerp(Vector3(1.23, -.27, -.24), weight)
				elbow.rotation = elbow.rotation.lerp(Vector3(1.31, -.29, .32), weight)
			chest.rotation.x += .18 * weight
			chest.rotation.y += .38 * weight
			actor._head.rotation.z -= .21 * weight
		"roll_off":
			_road_pose(actor,pose,weight)
		"tumble":
			# Recoil then sit, with a short push against the pavement to recover.
			var sec:=float(pose.time)
			var pop:=sin(PI*clampf(sec/.34,.0,1.))
			var seat:=smoothstep(.24,.52,sec)*(1.-smoothstep(.79,1.4,sec))
			var bend:=seat*weight
			var bob:=pop*(1.-seat)
			var side:=1. if int(actor.get_instance_id())%2 else -1.
			actor._hips.position.y+=.23*bob-.638*bend
			actor._hips.position.z+=.038*bend
			actor._hips.rotation.z+=side*(.26*bob+.102*bend)
			chest.rotation.x=lerpf(chest.rotation.x,.33-.12*sin(sec*12.),weight)
			chest.rotation.y+=.34*weight*side
			actor._head.rotation.x-=.32*bend
			for j in 2:
				var s:=1. if j else -1.
				actor._legs[j].rotation=actor._legs[j].rotation.lerp(Vector3(1.15+.48*bend,-s*.13,.09*s),maxf(bob,bend))
				actor._knees[j].rotation=actor._knees[j].rotation.lerp(Vector3(-.64-.57*bob,0.,0.),maxf(bob,bend))
				actor._arms[j].rotation=actor._arms[j].rotation.lerp(Vector3(.62+.85*bob-.82*bend,s*.1,s*(1.43-.78*bend)),weight)
				actor._elbows[j].rotation=actor._elbows[j].rotation.lerp(Vector3(.81-.68*bend,-s*.15,.0),weight)
		"laugh":
			var bounce := sin(float(pose.time) * 15.)
			chest.rotation.x += (.035 + .081 * bounce) * weight
			actor._head.rotation.x += (.14 + .08 * bounce) * weight
			if free:
				arm.rotation = arm.rotation.lerp(Vector3(.89, -.22, -.11), weight)
				elbow.rotation = elbow.rotation.lerp(Vector3(1.9, -.39, .59), weight)


static func _gather(actor, pose: Dictionary, weight: float) -> void:
	var bend := clampf(float(pose.bend), .0, 1.) * weight
	var lift := clampf(float(pose.wind), .0, 1.) * weight
	var throw := clampf(float(pose.cast), .0, 1.) * weight
	var basis: Basis = actor.global_basis
	if bend + lift + throw > .0001:
		var planted := [actor._feet[0].global_transform, actor._feet[1].global_transform]
		actor._hips.position.x += .05 * bend + .032 * (lift - throw)
		actor._hips.position.y -= .484 * bend + .068 * lift + .032 * throw
		actor._hips.position.z += .078 * bend + .04 * lift - .037 * throw
		actor._chest.rotation = actor._chest.rotation.lerp(Vector3(-1.21, -.225, .174), bend)
		actor._chest.rotation.x += .083 * lift - .233 * throw
		actor._chest.rotation.y += .29 * lift - .297 * throw
		actor._head.rotation.x += .24 * bend + .097 * throw
		# Keep both feet planted through the squat and the throwing arc.
		for i in 2:
			var foot: Node3D = actor._feet[i]
			var side := -1. if i == 0 else 1.
			_aim(actor._legs[i], actor._knees[i], foot.position, planted[i].origin,
				basis * Vector3(side * .67, .0, -1.), 1.)
			foot.global_basis = planted[i].basis
		if actor._prop_kind.is_empty():
			actor._arms[1].rotation.x -= .59 * bend + .37 * throw
			actor._arms[1].rotation.z += .33 * bend + .41 * lift
		elif actor._prop_kind in ["crew_bag", "fishers_satchel", "jacket"]:
			actor._arms[1].rotation.z += .72 * bend
			actor._elbows[1].rotation.x += .68 * bend
	var pole := basis * Vector3(-.85, -.66, .89)
	_aim(actor._arms[0], actor._elbows[0], PALM, pose.target, pole, weight)


static func _aim(upper: Node3D, lower: Node3D, socket: Vector3, target: Vector3, pole: Vector3, w: float) -> void:
	# Work in the parent frame so a tall/short resident and a broad coat
	# still meet the same physical target. Do not stretch unreachable bones.
	var parent := upper.get_parent_node_3d()
	var offset := parent.to_local(target) - upper.position
	var axis := offset.normalized()
	var bend := (parent.global_basis.inverse() * pole).slide(axis).normalized()
	if axis.is_zero_approx() or bend.is_zero_approx():
		return
	var a := lower.position.length()
	var b := socket.length()
	var d := clampf(offset.length(), absf(a - b) + .0001, a + b - .0001)
	var axial := (a * a - b * b + d * d) / (2. * d)
	var joint := axis * axial + bend * sqrt(maxf(.0, a * a - axial * axial))
	var first := Quaternion(lower.position.normalized(), joint.normalized())
	var second := Quaternion(socket.normalized(), first.inverse() * (axis * d - joint).normalized())
	upper.quaternion = upper.quaternion.slerp(first, w)
	lower.quaternion = lower.quaternion.slerp(second, w)

static func _road_pose(actor,pose:Dictionary,w:float) -> void:
	var t:=float(pose.time)
	var side:=float(pose.side)
	var force:=float(pose.force)
	var length:=.46+force*.225
	var life:=float(pose.life)
	var k:=clampf(t/length,.0,1.)
	var arc:=4.*k*(1.-k)
	var landing:=smoothstep(length-.22,length+.135,t)*(1.-smoothstep(life-.97,life-.22,t))
	var brace:=smoothstep(.0,.086,t)*(1.-smoothstep(.21,.61,t))
	var rest:=smoothstep(length+.09,length+.67,t)
	var turn:=sin(k*TAU*.62)*arc
	var engage:=clampf(.46+force*.54,.0,1.)
	var hip:Node3D=actor._hips
	# Separate the centre of gravity from the floor capsule. The soles
	# tuck in the air and the far palm braces against the pavement.
	hip.position.y=lerpf(hip.position.y,.89+arc*(.16+.47*force)-.633*landing,w)
	hip.rotation.x=lerpf(hip.rotation.x,-.10-.66*arc+.23*landing,w)
	hip.rotation.z=lerpf(hip.rotation.z,side*(turn*.53-.22*landing),w)
	hip.rotation.y+=side*turn*w
	actor._chest.rotation.x=lerpf(actor._chest.rotation.x,.66*brace+.11*arc-.235*landing,w)
	actor._chest.rotation.z=lerpf(actor._chest.rotation.z,side*(.25*brace+.12*landing),w)
	actor._head.rotation.x-=w*(.255*landing+.16*arc)
	actor._head.rotation.y+=w*clampf(sin(t*5.)*.25*rest,-.315,.315)
	for i:int in 2:
		var dir:=1. if i else -1.
		var support:=dir==side
		var lift:=arc*engage
		var leg:=Vector3(.12+(.94+dir*.32)*lift+1.38*landing,dir*.18,dir*(.05+.17*lift))
		var knee:=Vector3(-.09-1.12*lift-(.89 if support else .41)*landing,.0,.0)
		var arm:=Vector3(.42*brace+.52*lift,dir*.25,dir*(.23+1.54*lift+.72*brace))
		var elbow:=Vector3(.73*brace+.44*lift,.0,.0)
		if support:
			arm=arm.lerp(Vector3(-.56,.15*dir,.43*dir),landing)
			elbow.x+=.29*landing
		else:
			arm=arm.lerp(Vector3(.79,-.29*dir,.32*dir),landing)
			elbow.x+=1.39*landing
		actor._legs[i].rotation=actor._legs[i].rotation.lerp(leg,w)
		actor._knees[i].rotation=actor._knees[i].rotation.lerp(knee,w)
		actor._arms[i].rotation=actor._arms[i].rotation.lerp(arm,w)
		actor._elbows[i].rotation=actor._elbows[i].rotation.lerp(elbow,w)

