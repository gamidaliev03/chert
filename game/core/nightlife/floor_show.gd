extends "revue.gd"
const Rally:=preload("commotion.gd")
const Event:=preload("aftermath.gd")
const Local:=preload("chaos_set.gd")
const SPOT:=Vector3(.353,1.893,2.668)
const POS:=[Vector3(-1.19,.01,2.0),Vector3(.0,.01,2.0),Vector3(1.19,.01,2.0)]
var marshal:Actor
var filming:Actor
var scattering:Array[Actor]=[]
var stars:Node3D
var flying:Node3D
var cushion:Node3D
var tube:Node3D
var puff:Node3D
var arc:Node3D
var landing:Node3D
var debris:Array[Node3D]=[]
var fragments:Array[Node3D]=[]
var shade_h:MeshInstance3D
var shade_p:MeshInstance3D
var paper:MultiMesh
var sparks:MultiMesh
var cone:Node3D
var origin_pop:=SPOT
var impacts:=PackedFloat32Array()
var contacts:=PackedFloat32Array()
var _printed:=PackedByteArray()
var speeds:Array[Vector3]=[]
var _exit:=[]
var game:=""
var host_person:Actor
var host_tag:Label3D
var host_voice:Label3D
var target_go:Node3D
var target_warn:Node3D
var shield:Node3D
var tray:Node3D
var intact:Array[Node3D]=[]
var soft:Node3D
var glow_hit:Node3D
var friendly:bool


func furnish(turn:Turn) -> void:
	var r:=turn as Rally
	game=r.game
	friendly=game==Event.TRAY
	var b:=Local.new()
	if r.id in Turn.Listings.SHOWS:
		super.furnish(turn)
	else:
		b.backdrop(self,paint,r.id,r.book.title)
		_guests(r)
	for prop in props:
		prop.hide()
	# Move the same floor out into the audience. Brass piping delineates
	# three landing places; soft props change colour with the dance floor.
	var club:=r.id=="club"
	_wings(b)
	b.box(Vector3(.0,-.084,2.437),Vector3(10.7,.178,4.899),Deco.TIMBER if friendly else Deco.CLOTH,Deco.WALNUT if friendly else Deco.PLUM)
	for i in 3:
		var center:Vector3=POS[i]
		var tint:=Stage.TONES[i] as Color
		for j in 7:
			var at:=Vector3(center.x,.012,.672+j*.491)
			b.box(at,Vector3(1.151,.027,.463),Deco.FLOOR if club else Deco.CLOTH,tint if club else Local.CLOVER_BAIZE if game==Event.RETURN else Local.OCEAN if friendly else Stage.RED_VELVET)
		b.rim(Vector3(center.x,.031,Rally.GUEST),.474,.027,Stage.BEADS[i],Deco.NEON,false,42)
		b.star(Vector3(center.x,.031,Rally.GUEST),.287,Stage.BEADS[i],5,false,.0,Deco.METAL)
	for i in 2:
		var side:=i*2.-1.
		var p:=Vector3(2.381*side,.021,1.897)
		b.disc(p+Vector3.UP*.736,.349,.093,Deco.CORAL,Deco.CLOTH,36)
		b.disc(p+Vector3.UP*.681,.356,.035,Deco.GOLD,Deco.METAL,32)
		b.disc(p+Vector3.UP*.37,.046,.708,Deco.GOLD,Deco.METAL,16)
		b.disc(p+Vector3.UP*.04,.202,.071,Deco.WALNUT,Deco.TIMBER,18,.157)
		b.rim(p+Vector3.UP*.785,.303,.021,Deco.IVORY,Deco.CLOTH)
		b.box(Vector3(side*1.796,.021,2.278),Vector3(.031,.016,3.694),Deco.NEON,Deco.STRAW)
	b.bake(self,paint,"FloorShow")
	landing=Deco.item(self,"HereComes")
	b.box(Vector3.ZERO,Vector3(1.107,.006,2.639),Deco.NEON,Color("#b54341"))
	for i in 4:
		b.arrow(Vector3(.0,.006,i*.54-.836),1,.191,Deco.IVORY)
	b.bake(landing,paint,"Move")
	arc=Deco.item(self,"Jump")
	for i in 3:
		var c:Vector3=POS[i]
		b.arrow(Vector3(c.x,.0,.0),2,.269,Deco.STRAW)
		b.rim(Vector3(c.x,-.003,.0),.387,.036,Stage.CYAN,Deco.NEON,false,26)
	b.bake(arc,paint,"Leap")
	for actor_node:Actor in cast:
		if actor_node==hero:
			if hero.stage_shadow:
				hero.stage_shadow.hide()
				hero.stage_shadow=null
			for child:Node in actor_node.get_children():
				if child is MeshInstance3D:
					child.hide()
			continue
		if actor_node==lead:
			filming=actor_node
			filming.hold("phone")
			continue
		if actor_node==dj or actor_node==emcee:
			continue
		scattering.append(actor_node)
		var p:Vector3=actor_node.get_meta("home")
		_exit.append(p)
	if scattering.is_empty():
		for side:float in [-1.,1.]:
			var at:=Vector3(side*1.14,.033,-.137)
			scattering.append(actor("timur" if side>0. else "valentina",at,PI,Deco.BLUE if side>0. else Deco.CORAL))
			_exit.append(at)
	if friendly:
		marshal=house_actor(r,Vector3(3.14,.021,.348),PI)
	else:
		marshal=actor("inspector",Vector3(3.14,.021,.348),PI,Color("#263756"),Deco.DARK,44,false,1.074)
	b.box(Vector3(.0,.191,-.159),Vector3(.343,.161,.035),Deco.CLOTH,Deco.INDIGO)
	b.oval(Vector3(.0,.248,.023),Vector3(.154,.069,.142),Deco.INDIGO,Deco.CLOTH,12)
	b.bake(marshal._chest,paint,"Crew")
	Deco.text(marshal._chest,Vector3(.0,.2,-.183),r.book.host if friendly else "ОХРАНА",.048,.317,Deco.STRAW,Vector3(.0,PI,.0))
	host_person=marshal
	if not friendly:
		host_person=emcee if is_instance_valid(emcee) else house_actor(r,Vector3(-2.319,.028,.211),-2.297)
		host_person.position=Vector3(-2.319,.028,.211)
		host_person.rotation.y=-2.297
	host_tag=Deco.text(self,Vector3.ZERO,r.book.host,.116,.885,Stage.CYAN,Vector3.ZERO,true)
	host_voice=Deco.text(self,Vector3.ZERO,r.host_comment,.114,2.389,Deco.STRAW,Vector3.ZERO,true)
	_accident(b,r)
	_variation(b,r)
	b.finish(self,paint)
	light(Vector3(.0,2.185,3.528),Deco.IVORY,4.577,1.282)


func _pillow(b:Stage,tint:Color) -> void:
	b.oval(Vector3.ZERO,Vector3(.332,.221,.144),tint,Deco.CLOTH,14)
	for s:float in [-1.,1.]:
		for h:float in [-1.,1.]:
			var q:=Vector3(.237*s,.138*h,.0)
			b.oval(q,Vector3(.093,.076,.079),tint,Deco.CLOTH,10)
			b.rod(q,q+Vector3(.079*s,.061*h,.0),.053,tint,Deco.CLOTH,8,.018)
			b.oval(Vector3(.119*s,.086*h,.127),Vector3.ONE*.012,Deco.IVORY,Deco.BULB,8)
	b.star(Vector3(.0,.0,.146),.132,Deco.STRAW,5)


func _accident(b:Stage,r:Rally) -> void:
	cone=Deco.item(self,"PartyCone")
	b.rod(Vector3.DOWN*.079,Vector3.UP*.33,.048,Deco.INDIGO,Deco.CLOTH,16,.149)
	for i in 6:
		var radius:=.052+.0168*i
		var h:=-.073+.0665*i
		b.rod(Vector3.UP*h,Vector3.UP*(h+.028),radius,Stage.CYAN if i%2 else Stage.MAGENTA,Deco.NEON,16,radius+.008)
	b.disc(Vector3.UP*.333,.156,.039,Deco.STRAW,Deco.METAL)
	b.star(Vector3(.0,.202,.127),.089,Deco.STRAW,5)
	b.bake(cone,paint,"Stripes")
	stars=Deco.item(self,"Pop",SPOT)
	b.star(Vector3.ZERO,.961,Stage.MAGENTA,13,true,.0,Deco.BULB,.46)
	b.star(Vector3.BACK*.047,.769,Deco.STRAW,11,true,.081,Deco.BULB,.49)
	b.star(Vector3.BACK*.083,.498,Deco.IVORY,5)
	b.bake(stars,paint,"Starburst")
	Deco.bloom(stars,Vector3.BACK*.083,3.258,3.258,Color(Deco.STRAW,.434))
	flying=Deco.item(self,"TheirPillow")
	_pillow(b,Stage.MAGENTA)
	b.bake(flying,paint,"Suzani")
	cushion=Deco.item(self,"SoftLanding")
	_pillow(b,Stage.CYAN)
	b.bake(cushion,paint,"Tapestry")
	puff=Deco.item(self,"Pouf")
	b.oval(Vector3.ZERO,Vector3(.49,.271,.424),Stage.HAZE,Deco.CLOTH,18)
	b.rim(Vector3.UP*.158,.367,.028,Deco.GOLD,Deco.METAL,false,28)
	b.bake(puff,paint,"Round")
	tube=Deco.item(self,"PoolNoodle")
	for i in 12:
		var x:=(i-6)*.287
		var color:=Deco.STRAW if i%2 else Stage.MAGENTA
		b.rod(Vector3(x,.0,.0),Vector3(x+.287,.0,.0),.189,color,Deco.GLAZE,18)
		b.rod(Vector3(x,.0,.0),Vector3(x+.022,.0,.0),.192,Deco.IVORY,Deco.CLOTH,18)
	for s:float in [-1.,1.]:
		b.oval(Vector3(1.728*s,.0,.0),Vector3.ONE*.209,Stage.CYAN,Deco.GLAZE,14)
	b.bake(tube,paint,"SoftArc")
	for i in r.utensils.size():
		var dish:=Deco.item(self,"FlyingDish%d"%i)
		var food:=i%3
		match food:
			0:
				b.disc(Vector3.ZERO,.064,.029,Deco.IVORY,Deco.GLAZE,20,.146)
				b.rim(Vector3.UP*.016,.123,.013,Deco.BLUE,Deco.GLAZE,false,22)
				b.oval(Vector3.UP*.032,Vector3(.061,.024,.047),Deco.OAK,Deco.CLOTH,10)
			1: b.glass(Vector3.ZERO,Deco.CORAL)
			2:
				b.oval(Vector3.ZERO,Vector3(.097,.093,.094),Stage.ORANGE,Deco.GLAZE,12)
				b.rod(Vector3.UP*.082,Vector3(.047,.132,.0),.024,Deco.CLOVER)
		b.bake(dish,paint,"Fruit")
		debris.append(dish)
		var pieces:=Deco.item(self,"Pieces%d"%i)
		for j in 6:
			var dir:=Vector3(sin(j*1.04),.0,cos(j*1.04))
			var q:=dir*(.089+.086*(j%2))
			b.disc(q+Vector3.UP*float(j%2)*.017,.056,.023,Deco.IVORY if j%2 else Stage.CYAN,Deco.GLAZE,8)
			b.star(q+Vector3.UP*.026,.035,Deco.STRAW,4,false)
		b.bake(pieces,paint,"Gag")
		fragments.append(pieces)
	_paper(b)
	shade_h=Deco.shade(self,Vector3.ZERO,1.046,.641)
	shade_p=Deco.shade(self,Vector3.ZERO,.693,.487)


func _wings(b:Stage) -> void:
	for side:float in [-1.,1.]:
		b.box(Vector3(4.526*side,.612,.0),Vector3(.102,4.133,7.182),Deco.CLOTH,Deco.PLUM)
		for j in 8:
			var pos:=Vector3(4.291*side,.291,(j-4)*.704)
			b.rod(pos+Vector3.DOWN*.628,pos+Vector3.UP*2.186,.068,Deco.GOLD,Deco.METAL,8)
			b.rod(pos+Vector3.DOWN*.028,pos+Vector3.UP*1.976,.073,Stage.MAGENTA if j%2 else Stage.SKY,Deco.NEON,8)
		b.frame(Vector3(side*3.633,.0,1.071),-side*PI*.5)
		b.box(Vector3(.0,.19,.024),Vector3(3.614,.415,.639),Deco.CLOTH,Deco.BURGUNDY)
		b.box(Vector3(.0,.673,-.276),Vector3(3.641,.711,.171),Deco.CLOTH,Deco.BURGUNDY)
		for j in 9:
			b.oval(Vector3((j-4)*.389,.744,-.214),Vector3(.193,.247,.082),Stage.RED_VELVET,Deco.CLOTH,8)
		b.frame(Vector3.ZERO)
	b.bake(self,paint,"SideLounge")


func _paper(b:Stage) -> void:
	var node:=MultiMeshInstance3D.new()
	paper=MultiMesh.new()
	paper.transform_format=MultiMesh.TRANSFORM_3D
	paper.use_colors=true
	paper.instance_count=79 if low else 139
	var stamp:=BoxMesh.new()
	stamp.size=Vector3(.083,.144,.012)
	var paint_chip:=StandardMaterial3D.new()
	paint_chip.vertex_color_use_as_albedo=true
	paint_chip.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	stamp.material=paint_chip
	paper.mesh=stamp
	node.multimesh=paper
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var glints:=MultiMeshInstance3D.new()
	sparks=MultiMesh.new()
	sparks.transform_format=MultiMesh.TRANSFORM_3D
	sparks.instance_count=13 if low else 26
	b.star(Vector3.ZERO,.132,Deco.STRAW,5,true,.0,Deco.BULB)
	b.star(Vector3.BACK*.003,.068,Deco.IVORY,5,true,.0,Deco.BULB)
	var shape:=b.bake(self,paint,"Pattern")
	sparks.mesh=shape.mesh
	shape.free()
	glints.multimesh=sparks
	glints.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glints)
	var rng:=RandomNumberGenerator.new()
	rng.seed=287396
	for i in paper.instance_count+sparks.instance_count:
		if i<paper.instance_count:
			paper.set_instance_color(i,[Stage.CYAN,Deco.STRAW,Deco.CORAL,Stage.MAGENTA,Deco.IVORY][i%5])
		speeds.append(Vector3(rng.randf_range(-6.44,5.978),rng.randf_range(-.62,4.078),rng.randf_range(-3.67,1.837)))


func _paper_position(i:int,t:float) -> Vector3:
	var speed:=speeds[i]
	var gravity:=3.176 if not reduced else 4.92
	var projected:=origin_pop+speed*(1.-exp(-t*1.813))*.56
	projected.y=origin_pop.y+speed.y*t*.841-gravity*t*t*.5
	projected.x+=(sin(t*5.227+i)-sin(i))*.074
	return projected


func _landing_time(i:int,level:float) -> float:
	var gravity:=3.176 if not reduced else 4.92
	var vy:=speeds[i].y*.841
	return (vy+sqrt(vy*vy+2.*gravity*(origin_pop.y-level)))/gravity


func _compute_impact() -> void:
	# Solve the ballistic arc against each horizontal support just once.
	# A low render rate can never send paper through a table or make it
	# shimmer sideways after the corner has settled.
	for i in speeds.size():
		var thickness:=.006 if i<paper.instance_count else .0
		var surface:=.805+thickness
		var time_at:=_landing_time(i,surface)
		var p:=_paper_position(i,time_at)
		if Vector2(absf(p.x)-2.381,p.z-1.897).length()>.327:
			p=_paper_position(i,_landing_time(i,.03))
			surface=(.032 if absf(p.x)<1.787 and p.z>=.417 else .007)+thickness
			if absf(p.x)>3.276 and p.z<2.868:
				surface=.398+thickness
			time_at=_landing_time(i,surface)
		impacts.append(time_at)
		contacts.append(surface)
		_printed.append(0)


func _confetti(t:float) -> void:
	stars.visible=t<.719
	var amount:=.174+.814*smoothstep(.0,.108,t)*(1.-smoothstep(.212,.683,t))
	stars.scale=Vector3.ONE*amount
	stars.rotation.z=t*.85
	if impacts.is_empty():
		_compute_impact()
	if t>3.5:
		return
	for i in speeds.size():
		if _printed[i]:
			continue
		var hit:=t>=impacts[i]
		var projected:=_paper_position(i,minf(t,impacts[i]))
		var pitch:=i*.427+t*8.62
		var basis:=Basis.from_euler(Vector3(sin(t*3.+i)*.743,pitch*.77,pitch))
		if hit:
			projected.y=contacts[i]
			basis=Basis.from_euler(Vector3(-PI*.5,i*2.347,.0))
			_printed[i]=1
		if i<paper.instance_count:
			paper.set_instance_transform(i,Transform3D(basis,projected))
		else:
			sparks.set_instance_transform(i-paper.instance_count,Transform3D(basis,projected))


func _public(r:Rally,t:float,dt:float) -> void:
	for i in scattering.size():
		var guest:=scattering[i]
		var p:Vector3=_exit[i]
		var side:=1. if p.x>.0 else -1.
		var ready_at:=.153+.264*guest._manner+.064*i
		var away:=maxf(.0,t-ready_at)
		guest.visible=away<1.506 and absf(p.x+side*away*2.14)<3.168
		if guest.visible:
			guest.position=p+Vector3(side*away*2.14,.014,(.217*guest._manner+.061)*away)
			guest.rotation.y=PI+side*smoothstep(ready_at-.135,ready_at+.203,t)*PI*.5
			guest.pose(1.88,false,dt)
			guest._head.rotation.y-=side*.433*(1.-smoothstep(.08,.611,away))
			if away<.083:
				guest.silent_reaction(.619,"alarm")
			if away<.16:
				Reach.apply(guest,{"move":"signal","time":t,"weight":1.})
				guest._sync_pose()
	var sway:=.0 if reduced else .046*sin(t*2.711)
	filming.position=Vector3(2.421+sway,.021,.954-.063*smoothstep(.0,.386,t))
	filming.rotation.y=2.248+.188*r.x+sway
	if t<.336:
		filming.silent_reaction(.526,"alarm")
	elif r.spark>.08:
		filming.speaking(.357,"kind")
	elif r.knock>.096:
		filming.silent_reaction(.588,"curious")
	if t>.216:
		Reach.apply(filming,{"move":"film","time":t,"weight":smoothstep(.2,.628,t)})
		filming._sync_pose()
	if is_instance_valid(dj) and dj!=host_person:
		Reach.apply(dj,{"move":"signal","time":t,"weight":.646})
		dj._sync_pose()
	if r.mode in ["fall","end"]:
		marshal.rotation.y=PI


func _characters(r:Rally) -> void:
	var landing_weight:=smoothstep(.0,.345,r.knock)
	if r.remaining<=0:
		landing_weight=maxf(landing_weight,smoothstep(.0,.45,r.fall))
	var y:=r.leap-.241*landing_weight
	hero.position=Vector3(r.x,.053+y,Rally.GUEST)
	hero.rotation=Vector3(.09*landing_weight,.115*clampf(-r.vx,-1.,1.)+r.drift*.649,r.drift*.567)
	hero._chest.rotation.z+=clampf(-r.vx*.083,-.381,.381)
	for j in 2:
		var side:=j*2.-1.
		hero._legs[j].rotation.x+=r.leap*.813+1.033*landing_weight
		hero._knees[j].rotation.x-=r.leap*.867+.928*landing_weight
		hero._arms[j].rotation.z=side*(.394+.366*r.leap+.561*landing_weight)
		hero._arms[j].rotation.x=.368+.455*r.leap
		hero._elbows[j].rotation.x=.467
	if r.leap<=.0:
		_plant(hero,.046)
	hero._sync_pose()
	puff.visible=landing_weight>.044
	puff.position=Vector3(r.x,.317,Rally.GUEST+.091)
	puff.scale=Vector3(1.,.307+.517*landing_weight,1.)
	shade_h.position=Vector3(r.x,.033,Rally.GUEST)
	var serve_now:=friendly or r.mode=="pop"
	cone.visible=r.time<.598
	cushion.visible=not serve_now and not cone.visible
	tray.visible=serve_now and not cone.visible
	if cone.visible:
		var grip:=hero.position+Vector3(.42,1.359,-.288)
		_grip(hero,1,grip,1.)
		cone.position=to_local(hero._elbows[1].to_global(Vector3(.012,-.291,-.037)))
		cone.rotation.z=-.221
		if impacts.is_empty():
			origin_pop=cone.position+cone.basis.y*.385
			stars.position=origin_pop
	else:
		var lifted:=smoothstep(.0,.071,r.counter)
		if r.was_caught:
			lifted=1.
		var p:=Vector3(r.x,1.171+r.leap+.095*lifted,Rally.CONTACT+.101*(1.-lifted))
		if serve_now:
			tray.position=p-Vector3.UP*.056
			for j in 2:
				_grip(hero,j,tray.position+Vector3.RIGHT*(j*2.-1.)*.329,1.)
		else:
			cushion.position=p
			cushion.rotation=Vector3(.123*sin(r.time*4.),PI+.163*r.drift,.073*sin(r.time*4.61))
			for j in 2:
				_grip(hero,j,cushion.position+Vector3((j*2.-1.)*.219,.0,.098),1.)
	marshal.position=Vector3(r.guard_x,.023,.338)
	marshal.rotation.y=PI-.123*(r.x-r.guard_x)
	_plant(marshal,.029)
	var toss:=1.-smoothstep(.0,.37,r.air)
	if r.reflected:
		toss=smoothstep(.316,.49,r.air-r.launch)
	if r.mode=="windup":
		toss=1.
	if r.mode in ["windup","air"]:
		var p:=Vector3(r.guard_x,1.348,Rally.START)
		_grip(marshal,0,p+Vector3.RIGHT*.212,toss)
		_grip(marshal,1,p-Vector3.RIGHT*.212,toss)
	else:
		Reach.apply(marshal,{"move":"applaud" if r.remaining>0 and r.ended else "signal","weight":.75,"time":r.time})
		marshal._sync_pose()


func animate(turn:Turn,_dt:float) -> void:
	var r:=turn as Rally
	var t:=r.time
	pose(Vector3(.0,3.926,7.017),Vector3(.0,.89,1.567),42.84)
	_public(r,t,_dt)
	_characters(r)
	_respond(r,t)
	_confetti(t)
	for i in debris.size():
		var dish:Dictionary=r.utensils[i]
		var node:=debris[i]
		node.visible=not dish.gone or not dish.fragile or dish.saved
		node.position=dish.p
		node.rotation=Vector3(dish.az,.0,dish.az*.446)
		if dish.saved:
			var side:=float(dish.seat)*2.-3.
			var elapsed_dish:=smoothstep(.0,.712,dish.fallen)
			var q:=Vector3(side*(2.37+.096*(dish.color-.5)),.82,1.837+.145*dish.color)
			node.position=Vector3(dish.p).lerp(q,elapsed_dish)+Vector3.UP*.377*sin(elapsed_dish*PI)
			node.rotation*=1.-elapsed_dish
		var pieces:=fragments[i]
		pieces.visible=dish.gone and dish.fragile and not dish.saved
		if pieces.visible:
			pieces.position=dish.p+Vector3.UP*.139*maxf(.0,sin(minf(PI,dish.fallen*11.)))
			pieces.scale=Vector3.ONE*(.15+.85*smoothstep(.0,.196,dish.fallen))
	var air:=r.mode=="air"
	var wind:=r.mode=="windup"
	var expect:=wind or (air and not r.passed)
	var take:=r.segment in [Rally.CATCH,Rally.BANK,Rally.DISC]
	arc.visible=expect and r.segment==Rally.BOUNCE
	arc.position=Vector3(.0,.041,2.048)
	landing.visible=expect and r.segment in [Rally.THROW,Rally.AVOID]
	landing.position=Vector3(r.to.x,.041,1.926)
	target_go.position=Vector3(r.to.x,.047,Rally.GUEST)
	target_go.visible=expect and take
	target_go.scale=Vector3.ONE*(1.+.133*pulse)
	target_warn.position=Vector3(r.rail*1.879,1.247,1.797)
	target_warn.visible=expect and r.segment==Rally.BANK
	tube.visible=air and r.segment==Rally.BOUNCE
	var local_prop:=take or r.id=="cinema"
	var airborne:=(air or wind) and r.segment!=Rally.BOUNCE
	flying.visible=airborne and not local_prop
	soft.visible=airborne and local_prop
	if tube.visible:
		tube.position=r.projectile
		tube.rotation.x=r.spin
	if airborne:
		var item:=soft if local_prop else flying
		item.position=r.projectile if air else Vector3(r.guard_x,1.367,Rally.START)
		item.rotation=Vector3(.0,.0,r.spin if air else .0)
		if r.passed and not r.reflected and not r.was_caught:
			item.position.x+=signf(item.position.x+.001)*.791*smoothstep(.0,.261,r.air-r.launch)
			item.position.y=maxf(.241,item.position.y-.643*smoothstep(.0,.285,r.air-r.launch))
	shade_p.visible=air and r.segment!=Rally.BOUNCE
	shade_p.position=Vector3(r.projectile.x,.04,r.projectile.z)
	glow_hit.visible=r.spark>.0
	glow_hit.position=Vector3(r.x,1.384+r.leap,Rally.CONTACT+.11)
	glow_hit.scale=Vector3.ONE*(1.-smoothstep(.19,.38,r.spark))*(.43+.67*smoothstep(.0,.115,r.spark))
	glow_hit.rotation.z=3.*r.spark


func interaction(p:Vector2) -> Vector2:
	return floor_point(p,.0)


func effect(kind:String) -> void:
	marshal.speaking(.524,"kind" if kind=="won" else "curious")



func _guests(r:Rally) -> void:
	hero=actor("hero",Vector3(.0,.0,Rally.GUEST),.0,Deco.CORAL)
	lead=guest_actor(r,0,"lida",Vector3(2.337,.0,.823),2.513,Stage.MAGENTA,Deco.INDIGO,38)
	for i in 2:
		var side:=i*2.-1.
		var person:=guest_actor(r,i+1,["olya","rita"][i],Vector3(side*1.119,.0,-.147),PI+side*.174,
			[Stage.CYAN,Stage.SKY][i],Deco.INDIGO,29+i*4)
		trio.append(person)
	light(Vector3(.0,1.792,.941),Deco.IVORY,4.231,.741)


func _variation(b:Local,r:Rally) -> void:
	tray=Deco.item(self,"ServingTray")
	b.tray()
	b.bake(tray,paint,"RoundTray")
	target_go=Deco.item(self,"Receive")
	b.rim(Vector3.ZERO,.531,.046,Stage.CYAN,Deco.NEON,false,36)
	b.arrow(Vector3(.0,.005,.0),2,.231,Deco.IVORY)
	b.bake(target_go,paint,"Ring")
	target_warn=Deco.item(self,"BankRail")
	b.star(Vector3.ZERO,.226,Deco.STRAW,7)
	b.rim(Vector3.ZERO,.277,.036,Stage.CYAN,Deco.NEON,true,28)
	b.bake(target_warn,paint,"Rail")
	soft=Deco.item(self,"VenueProp")
	if r.game==Event.RETURN:
		b.soft_token(r.id)
	else:
		b.soft_food(r.id)
	b.bake(soft,paint,"Toss")
	glow_hit=Deco.item(self,"Bounce")
	for i in 7:
		var a:=i*TAU/7.
		b.star(Vector3(.317*cos(a),.323*sin(a),.0),.091,Deco.STRAW if i%2 else Stage.CYAN,4)
	b.bake(glow_hit,paint,"Pompom")


func _respond(r:Rally,t:float) -> void:
	var talking:=t>.619 and (t<3.227 or r.ended)
	if host_person!=marshal:
		var move:="applaud" if r.ended and r.remaining>0 else "signal"
		host_person.rotation.y=-2.35-.246*r.x
		Reach.apply(host_person,{"move":move,"weight":.71 if talking else .456,"time":t})
		host_person._sync_pose()
	if talking and host_voice.text!=r.host_comment:
		host_voice.text=r.host_comment
		Deco.size_text(host_voice,.105,2.373)
	host_voice.visible=talking and t<3.227
	var q:=host_person.position+Vector3(.0,1.928,.0)
	host_tag.position=q
	host_tag.visible=t>.618 and not friendly
	host_voice.position=q+Vector3(-q.x*.294,.157,.032)
	if talking:
		host_person.speaking(.133,"curious")
	if is_instance_valid(marshal):
		_plant(marshal,.03)

