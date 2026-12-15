extends "res://core/council/tableau.gd"

const Route := preload("res://sim/council/chair.gd")
const Parade := preload("res://core/council/parade.gd")
var park := Parade.new()
var pram: Seat
var arches: Array[Dictionary] = []
var rollers: Array[Dictionary] = []
var front: Node3D
var marker: MeshInstance3D
var paths: Array[MeshInstance3D] = []
var flags: Array[Dictionary] = []
var brake := .0


func dress(_run: Session) -> void:
	K.flooring(self,Vector3(.0,-.004,-41.),Vector2(103.,159.),K.CREAM,Paint.PAVING)
	K.flooring(self,Vector3(.0,.003,-41.),Vector2(9.05,115.),Color("#cb9473"),Paint.BRICK)
	var b := B.new()
	for j in range(-2,3):
		K.home(b,Vector3(8.55*j,.0,14.047+abs(j)*.44),PI,2+abs(j),K.AREAS[abs(j)])
		K.tree(b,Vector3(5.273*j+2.63,.0,10.037),5.317+.722*abs(j),j%2==0,j+2)
	K.pennants(b,Vector3(-11.7,8.272,5.291),Vector3(11.7,8.272,5.291),1.219,32,.541)
	for side: float in [-1.,1.]:
		Parade.booth(b,Vector3(side*6.312,.0,3.156),-side,2 if side>.0 else 3)
		spectator("fair_host"+str(side),Vector3(3.854*side,.0,4.315),side*.514,"phone","")
		spectator("fair_visitor"+str(side),Vector3(2.748*side,.0,5.624),side*.564,"","dance")
	for s: float in [-1.,1.]:
		b.box(Vector3(s*4.46,.038,-43.),Vector3(.142,.102,97.),B.PLASTER,K.PAPER)
		for i in 23:
			var p := Vector3(s*4.812,.0,3.126-4.329*i)
			b.box(p+Vector3.UP*.316,Vector3(.193,.676,.18),B.METAL,K.INK)
			b.oval(p+Vector3.UP*.657,Vector3.ONE*.15,K.GOLD,B.METAL,6)
			if i!=22:
				K.pennants(b,p+Vector3.UP*.643,p+Vector3(.0,.643,-4.33),.123,7,.201)
			if i%3==2:
				var at := p+Vector3(2.71*s,.0,.24)
				Parade.booth(b,at,-s,i+(1 if s<.0 else 3))
				var guest := ["timur","olya","zhenya","rita","mikhailych","driver_kostya","petrovich","sanya","lida","lekha","arsen","officer_lavrin","valentina","ambulance_chief"]
				var index := int(i/3)*2+(1 if s>.0 else 0)
				var id := str(guest[index]) if index<guest.size() else "fair"+str(index)
				spectator(id,p+Vector3(.834*s,.0,2.741),s*PI*.457,"phone" if i%2 else "","dance" if i%2==0 else "")
			elif i%3==1:
				K.tree(b,p+Vector3(s*3.415,.0,.126),4.621+sin(i)*1.85,i%2==1,i)
			if i%4==0:
				var pos := p+Vector3(s*.542,3.165,.0)
				flags.append({"item":K.balloon(self,paint,K.PALETTE[i%K.PALETTE.size()]),"at":pos})
			if s<.0 and i%4==0:
				for q: float in [-1.,1.]:
					b.rod(Vector3(6.21*q,.0,p.z),Vector3(6.21*q,7.427,p.z),.051,K.INK,B.METAL,8)
				K.pennants(b,Vector3(-6.21,7.37,p.z),Vector3(6.21,7.37,p.z),.63,17)
		# Group repeating building sections into shared mesh instances.
		for j in 4:
			var row := B.new()
			K.home(row,Vector3.ZERO,-s*PI*.5,2+(j%3),K.AREAS[(j+int(s+1.))%4])
			var block := K.node(self,Vector3(s*12.745,.0,7.76-j*8.39))
			row.finish(block,paint)
			for multiple in [1,2,3]:
				if j+4*multiple>12:
					continue
				var copy := block.duplicate() as Node3D
				copy.position.z -= 33.56*multiple
				add_child(copy)
	b.sign_text(self,Vector3(.0,4.633,-97.86),"Д Е Н Ь   Б Р О Д А",.557,K.PAPER)
	b.box(Vector3(.0,4.604,-98.0),Vector3(11.803,1.52,.211),B.CLOTH,K.TEAL)
	for s: float in [-1.,1.]:
		b.beam(Vector3(s*5.486,.0,-98.),Vector3(s*5.486,5.17,-98.),.171,K.INK)
		K.home(b,Vector3(8.576*s,.0,-102.61),.0,2,K.BRICK)
		K.tree(b,Vector3(3.71*s,.0,-96.281),6.345,true)
	b.finish(self,paint)
	park.wheel(self,paint,Vector3(1.47,.0,-108.13),1.246,.043)
	pram = Seat.new()
	add_child(pram)
	pram.build(paint,"toilet")
	pram.crown.hide()
	F.shadow(pram,1.946,1.866)
	F.shadow(actor,1.483,.782)
	marker = F.disc(self,2.988,K.MINT,.972,1,2.346)
	for i in Route.GATES.size():
		_arch(i)
	for i in Route.ROLLS.size():
		var item := Parade.ring_roll(self,paint,i)
		var shadow := F.disc(self,1.788,K.ROSE,.824,0,1.388,.58)
		rollers.append({"roll":item,"mark":shadow})
	front = Parade.passages(self,paint,-Route.END)
	for s: float in [-1.,1.]:
		var path := F.disc(self,3.782,K.MINT if s<.0 else K.GOLD,.93,2,9.21)
		path.position = Vector3(s*2.322,.072,-Route.END+4.664)
		paths.append(path)


func _arch(i: int) -> void:
	var middle := Vector3(Route.PATH[i],.0,-Route.GATES[i])
	var arch := K.node(self,middle)
	var wood := B.new()
	var rope := K.node(arch)
	var silk := B.new()
	for s: float in [-1.,1.]:
		var foot := Vector3(s*1.279,.0,.0)
		wood.rod(foot,foot+Vector3.UP*2.337,.077,K.TEAL,B.METAL,8)
		wood.rod(foot,foot+Vector3.UP*.23,.19,K.GILT,B.METAL,8,.151)
		for j in 4:
			wood.box(foot+Vector3.UP*(.624+j*.408),Vector3(.152,.148,.15),B.METAL,K.LIGHT)
		silk.beam(foot+Vector3.UP*.914,Vector3.UP*.807,.241,K.MINT,.055,B.CLOTH)
		silk.rod(Vector3(.0,.815,.032),Vector3(s*.314,.837,.107),.047,K.RED,B.CLOTH,6,.163)
	silk.finish(rope,paint)
	K.arc(wood,Vector3.UP*2.259,Vector2(1.274,.647),.171,K.TEAL,.0,PI,14)
	for j in 11:
		var theta := j*PI*.1
		wood.oval(Vector3(1.274*cos(theta),2.259+.64*sin(theta),.117),Vector3.ONE*.073,K.LIGHT,B.BULB,6)
	wood.finish(arch,paint)
	var badge := Crest.badge(arch,paint,"star",.337,K.MINT)
	badge.position = Vector3(.0,2.966,.1)
	arches.append({"item":arch,"silk":rope})


func animate(run: Session, dt: float) -> void:
	var a: Route = run.act
	var last := run.state=="ending"
	var open := run.state=="opening"
	var turn := a.sideways*-.051
	var bump := .078*sin(ticks*33.)*a.upset
	brake = move_toward(brake,1. if a.secondary else .0,dt*6.)
	actor.position = a.official+Vector3.BACK.rotated(Vector3.UP,turn)*1.066
	actor.rotation.y = turn
	actor.push(dt,a.forward if not last else .0,a.tilt)
	pram.position = a.official
	pram.rotation.y = turn
	pram.drive(a.spin,a.tilt+bump)
	actor.grips(pram.body.to_global(Seat.GRIP+Vector3.LEFT*.227),pram.body.to_global(Seat.GRIP+Vector3.RIGHT*.227))
	deputy.position = pram.position+Vector3(.0,pram.rider_height+bump,-.083)
	deputy.rotation.y = turn
	deputy.wheel(ticks,dt,.0,a.tilt*.841,.472 if open else absf(a.tilt)*1.47,brake>.5)
	if open:
		deputy.glance(actor.face())
	actor.glance(deputy.face())
	front.visible = not last
	for i in arches.size():
		var d := float(Route.GATES[i])-a.distance
		arches[i].item.visible = d<42. and d>-.537
		arches[i].silk.visible = i>=a.gates
	for i in rollers.size():
		var d := float(Route.ROLLS[i])-a.distance
		var rolling: Node3D = rollers[i].roll
		var shade: MeshInstance3D = rollers[i].mark
		rolling.visible = not a.shocks.has(i) and d>=-1.63 and d<=31.
		shade.visible = rolling.visible
		var x := a.roller(i)
		rolling.position = Vector3(x,.7+.024*sin(ticks*13.),-Route.ROLLS[i])
		rolling.rotation = Vector3(.0,.126*sin(ticks*2.),-x*1.491)
		shade.position = Vector3(x,.054,-Route.ROLLS[i])
		F.glow(shade,ticks,.267)
	marker.visible = a.gates<Route.GATES.size()
	marker.position = a.target+Vector3.UP*.038
	F.glow(marker,ticks,.44)
	for path in paths:
		path.visible = not last
		F.glow(path,-ticks,.69)
	park.turn(ticks)
	for i in flags.size():
		flags[i].item.position = flags[i].at+Vector3(.133*sin(ticks+i),.192*sin(ticks*1.286+i),.0)
	if a.forward>4. and not calm and not last and not open and int(ticks*12.)!=int((ticks-dt)*12.):
		flares.spray(a.official+Vector3(.0,.09,.247),K.GOLD,2,"wake")


func frame(run: Session, _dt: float) -> void:
	var a: Route = run.act
	var z := -a.distance
	var power := clampf(a.forward/6.,.0,1.)
	if run.state=="opening":
		var t := run.intro if not calm else .0
		if run.phase<5.526:
			shot(Vector3(1.706-t*.968,1.564-t*.64,-2.103-t*.684),Vector3(.0,1.114,.083),41.,1.23)
		else:
			shot(Vector3(-2.673,1.55,-.907),Vector3(.0,1.323,.773),39.,1.21)
	elif run.state=="ending":
		var eye := Vector3(-2.181+run.finale*.863,2.076,-3.136)
		shot(a.official+eye,a.official+Vector3(.0,.939,.276),42.,1.223)
	else:
		var x := a.x*.521
		shot(Vector3(x,4.93,z+6.625),Vector3(x*.69,.674,z-2.172),45.6+2.4*power,1.336)


func signal_event(_run: Session, cue: Dictionary) -> void:
	if cue.kind=="spill":
		flares.spray(cue.at+Vector3.UP*1.054,K.GOLD,24,"burst")

