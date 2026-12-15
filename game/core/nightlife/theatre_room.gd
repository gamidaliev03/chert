extends "room.gd"
const Set:=preload("projector.gd")
const Film:=preload("cinema.gd")
const Reach:=preload("res://characters/street_reach.gd")
const Rig:=preload("res://characters/scooter_rig.gd")
const ROAD:=1.064
const DEPTH:=-.861
const SIZE:=.387
const SEATS:=[-2.487,-1.713,-.816,.0,.816,1.713,2.487]
var hero:Actor
var bike:Node3D
var bar:Node3D
var front:Node3D
var rear:Node3D
var spectators:Array[Actor]=[]
var paths:Array[Node3D]=[]
var layers:Array[Node3D]=[]
var highlights:Array[Node3D]=[]
var price:Label3D
var marquee:Label3D
var credits:Label3D
var reel:Node3D
var sparkle:Node3D
var road_shadow:MeshInstance3D
var crates:Array[Node3D]=[]
var tickets:Array[Node3D]=[]
var banners:Array[Node3D]=[]
var leader:Node3D
var cover:Node3D
var tear:Node3D
var stamp:Node3D
var slide:Node3D
var _last:=""
var _old_tickets:=-1
var _old_total:=-1


func furnish(turn:Turn) -> void:
	var r:=turn as Film
	sun.light_energy=.497
	env.ambient_light_color=Color("#d2cbe2")
	env.ambient_light_energy=.502
	var b:=Set.new()
	b.auditorium(self,paint,r.garage,r.aisle)
	b.box(Vector3(.0,ROAD-.084,-1.122),Vector3(9.108,.168,1.344),Set.CLOTH,Set.SHADOW)
	b.bake(self,paint,"Pavement")
	for k in 3:
		var sky:=Deco.item(self,"Sky%d"%k)
		b.sky(sky,paint,k)
		layers.append(sky)
		for j in 2:
			var coach:=Deco.item(self,"Passing%d_%d"%[k,j])
			b.railcar(coach,paint,k)
			highlights.append(coach)
	for j in 2:
		var markings:=Deco.item(self,"Street%d"%j)
		b.road_markers(markings,paint)
		paths.append(markings)
	for i in 4:
		var crate:=Deco.item(self,"Obstacle%d"%i)
		b.citrus_box(Vector3.ZERO)
		b.bake(crate,paint,"Lemons")
		crates.append(crate)
		var ticket:=Deco.item(self,"Ticket%d"%i)
		b.ticket()
		b.bake(ticket,paint,"TearOff")
		tickets.append(ticket)
		var streamer:=Deco.item(self,"Flag%d"%i)
		b.flag(Vector3.ZERO)
		b.bake(streamer,paint,"Flag")
		banners.append(streamer)
	_labels(b,r)
	_lights(b)
	_audience(b,r)
	_courier()
	b.finish(self,paint)


func _labels(b:Set,r:Film) -> void:
	var p:=Vector3(.0,2.678,-.898)
	cover=Deco.item(self,"FeatureTitle",p)
	b.box(Vector3.ZERO,Vector3(3.841,.516,.058),Set.CLOTH,Set.INDIGO)
	b.outline(Vector3.BACK*.041,Vector2(3.799,.466),.022,.019,Set.STRAW)
	b.bake(cover,paint,"ScreenTitle")
	marquee=Deco.text(cover,Vector3.BACK*.052,r.heading.to_upper(),.301,3.539,Set.IVORY)
	credits=Deco.text(self,Vector3(.0,2.038,-.889),"",.137,3.644,Set.IVORY,Vector3.ZERO,true)
	reel=Deco.item(self,"Rolling",Vector3(2.459,2.695,-.628))
	b.reel(Vector3.ZERO,.246)
	b.bake(reel,paint,"Reel")
	price=Deco.text(self,Vector3(-2.262,2.765,-.838),"",.173,1.061,Set.STRAW,Vector3.ZERO,true)
	leader=Deco.item(self,"Clapper",Vector3(.0,2.146,-.732))
	b.box(Vector3.ZERO,Vector3(.707,.372,.062),Set.PAGE,Set.SHADOW)
	for j in 7:
		b.box(Vector3((j-3.)*.101,.198,.0),Vector3(.104,.089,.067),Set.PAGE,Set.IVORY if j%2 else Set.DARK)
	b.bake(leader,paint,"Slate")
	Deco.text(leader,Vector3(.0,.0,.037),"МОТОР",.102,.611,Set.STRAW)
	sparkle=Deco.item(self,"Star")
	for j in 8:
		var angle:=TAU*j/8.
		b.star(Vector3(.174*sin(angle),.179*cos(angle),.0),.059,Set.STRAW if j%2 else Set.IVORY,4)
	b.bake(sparkle,paint,"TicketStars")
	tear=Deco.item(self,"Impact")
	b.star(Vector3.ZERO,.351,Set.MAGENTA,10)
	b.star(Vector3.BACK*.03,.286,Set.STRAW,9)
	b.bake(tear,paint,"Bump")
	Deco.text(tear,Vector3.BACK*.041,"ОЙ!",.144,.424,Set.INDIGO)
	stamp=Deco.item(self,"Bell")
	b.rim(Vector3.ZERO,.232,.021,Set.STRAW,Set.NEON,true,26)
	b.bake(stamp,paint,"Horn")
	Deco.text(stamp,Vector3.BACK*.007,"ДЗЫНЬ",.083,.433,Set.IVORY,Vector3.ZERO,true)
	slide=Deco.item(self,"NextFrame",Vector3(.0,2.639,-.627))
	b.rim(Vector3.ZERO,.299,.027,Set.CYAN,Set.NEON,true,28)
	b.bake(slide,paint,"Frame")
	Deco.text(slide,Vector3.ZERO,"КАДР",.124,.448,Set.IVORY,Vector3.ZERO,true)


func _lights(_b:Set) -> void:
	light(Vector3(.0,2.024,.428),Set.CLOUD,4.769,.992)
	for s:float in [-1.,1.]:
		light(Vector3(2.978*s,2.267,.611),Set.LILAC,3.026,.483)


func _audience(b:Set,r:Film) -> void:
	for i in SEATS.size():
		b.frame(Vector3(SEATS[i],-.312,1.048),PI)
		b.seat(Vector3.ZERO,Set.OCEAN if r.aisle else Set.RED_CLOTH)
		b.frame(Vector3.ZERO)
	b.bake(self,paint,"Seats")
	var roles:=["mikhail","olya","rita","timur","lida","valentina","sanya"]
	var costumes:=[Set.INK_BLUE,Set.RED_CLOTH,Set.OCEAN,Set.INDIGO,Set.GOLD,Set.SEA,Set.RED_CLOTH]
	for i in SEATS.size():
		if i in [0,3] or low and i==6:
			continue
		var k:=0 if i==2 else 1 if i==4 else 2 if i==1 else 3
		var p:=Vector3(SEATS[i],-.349,1.038)
		var patron:=guest_actor(r,k,roles[i],p,.0,costumes[i],Deco.DARK,36,true)
		patron.scale=Vector3.ONE*.681
		spectators.append(patron)
	var w:=house_actor(r,Vector3(-2.609,-.302,.929),-1.318,true)
	w.scale=Vector3.ONE*.714
	chairs.erase(cast.size()-1)
	b.box(Vector3(.0,.221,-.163),Vector3(.383,.199,.038),Set.CLOTH,Set.INDIGO)
	b.bake(w._chest,paint,"Staff")
	Deco.text(w._chest,Vector3(.0,.219,-.186),"КИНО",.076,.318,Set.STRAW,Vector3(.0,PI,.0))


func _courier() -> void:
	hero=actor("hero",Vector3(Film.X,ROAD,DEPTH),-PI*.5,Deco.CORAL,Deco.INDIGO,31,true)
	chairs.erase(cast.size()-1)
	hero.scale=Vector3.ONE*SIZE
	bike=Rig.Model.instantiate() as Node3D
	hero.add_child(bike)
	bar=bike.find_child("Bar",true,false)
	front=bike.find_child("FrontWheel",true,false)
	rear=bike.find_child("RearWheel",true,false)
	road_shadow=Deco.shade(self,Vector3(.0,ROAD+.004,DEPTH),.623,.23)


func _ride(r:Film) -> void:
	var air:=clampf(r.y/.533,.0,1.)
	var lean:=r.crouch
	var z:=DEPTH
	hero.position=Vector3(r.x,ROAD+r.y,z)
	var scatter:=sin(r.thud*22.)*r.thud*.371
	hero.rotation=Vector3(.0,-PI*.5+.012*sin(elapsed*2.336)+scatter,.0)
	bike.rotation.x=.061*air
	var rotation_x:=-r.reel/(SIZE*Rig.RADIUS)
	front.rotation.x=rotation_x
	rear.rotation.x=rotation_x
	var walk:=sin(r.reel*3.19)*.021
	hero._hips.position=Vector3(.0,.944+walk-.339*lean+.052*air,.111+.098*lean)
	hero._chest.rotation=Vector3(-.437-.889*lean-.112*air,.0,scatter)
	hero._head.rotation=Vector3(.338+.822*lean,-.151*float(r.mode=="credits"),.0)
	for i in 2:
		var side:=i*2.-1.
		var grip:=bar.to_global(Vector3(Rig.GRIP.x*side,Rig.GRIP.y,Rig.GRIP.z))
		Reach._aim(hero._arms[i],hero._elbows[i],Vector3(side*.01,-.277,-.027),grip,hero.global_basis*Vector3(side*.542,-.43,1.),1.)
		var local:=Vector3(.022*side,.191+.032*air,-.1 if i==0 else .211)
		var knee_plane:=hero.global_basis*Vector3(side*.216,.026,-1.)
		var shoe:Node3D=hero._feet[i]
		Reach._aim(hero._legs[i],hero._knees[i],shoe.position,bike.to_global(local),knee_plane,1.)
		shoe.basis=(shoe.get_parent_node_3d().global_basis.inverse()*bike.global_basis).orthonormalized()
	hero._sync_pose()
	road_shadow.position.x=r.x
	road_shadow.scale=Vector3.ONE*(1.-.317*air)


func _scroll(r:Film) -> void:
	for i in layers.size():
		layers[i].visible=i==r.variant
	for i in highlights.size():
		var row:=highlights[i]
		row.visible=floori(i*.5)==r.variant
		if row.visible:
			row.position.x=-3.91+(i%2)*7.423-fposmod(r.reel*.287,7.423)
	for i in 2:
		paths[i].position.x=-3.949+i*8.064-fposmod(r.reel,8.064)
	for i in 4:
		crates[i].visible=false
		tickets[i].visible=false
		banners[i].visible=false
	var loaded:=0
	if r.phase=="ready":
		tickets[0].scale=Vector3.ONE*(1.271+.139*pulse)
		crates[0].position=Vector3(.613,ROAD,DEPTH)
		crates[0].visible=true
		tickets[0].position=Vector3(.613,ROAD+.852,DEPTH)
		tickets[0].visible=true
		if r.variant>0:
			banners[1].position=Vector3(1.927,ROAD+Film.LOW,DEPTH)
			banners[1].visible=true
		return
	for o:Dictionary in r.obstacles:
		var at:=r.road(o)
		if at< -3.848 or at>3.854 or loaded==4:
			continue
		var offset:=Vector3(at,ROAD,DEPTH)
		var crate:=crates[loaded]
		var flag:=banners[loaded]
		var ticket:=tickets[loaded]
		crate.visible=o.kind==Film.BAGS
		flag.visible=o.kind==Film.BANNER
		crate.position=offset
		flag.position=offset+Vector3.UP*Film.LOW
		crate.scale.y=float(o.h)/.203
		crate.rotation.z=sin(r.thud*17.)*.32 if o.hit else .0
		flag.rotation.z=-sin(r.thud*15.)*.429 if o.hit else .0
		ticket.visible=not o.taken
		ticket.position=offset+Vector3(.0,o.ticket,.048)
		ticket.rotation.z=.224*sin(elapsed*6.388+o.index)
		ticket.scale=Vector3.ONE*(1.239+.168*pulse)
		loaded+=1


func _crowd(r:Film) -> void:
	var excited:=r.glow>.0 or r.phase=="result"
	var face:=1. if excited else .38
	var event:=r.tickets*11+r.misses+int(r.phase=="result")*181
	for i in spectators.size():
		var a:=spectators[i]
		a.attend(hero._chest.global_position,spectators[i-1],event,r.thud<=.0,reduced,r.book.rng.seed)
		if a.response>.0:
			Reach.apply(a,{"move":"applaud" if a._agree else "signal","time":elapsed+a._manner*.521,"weight":maxf(.551,face)*a.response})
		a._sync_pose()
	emcee.rotation.y=-1.247-.269*float(r.phase=="play")
	Reach.apply(emcee,{"move":"signal","time":elapsed,"weight":.637 if r.phase=="ready" else .227})
	emcee._sync_pose()


func animate(turn:Turn,_dt:float) -> void:
	var r:=turn as Film
	_scroll(r)
	_ride(r)
	_crowd(r)
	cover.visible=r.phase!="play"
	reel.visible=cover.visible
	reel.rotation.z=elapsed*1.234
	if _last!=r.heading:
		_last=r.heading
		marquee.text=r.heading.to_upper()
		Deco.size_text(marquee,.301,3.548)
	credits.visible=r.phase=="result"
	if credits.visible:
		credits.text="В главной роли  ·  Артём"
	price.visible=r.phase=="play"
	if r.tickets!=_old_tickets or r.total!=_old_total:
		_old_tickets=r.tickets
		_old_total=r.total
		price.text="%d / %d"%[r.tickets,r.total]
	leader.visible=r.mode=="count" and r.time<.743
	leader.rotation.z=-.06+.136*sin(elapsed*9.214)
	sparkle.visible=r.glow>.0
	sparkle.position=Vector3(r.ticket_at.x,ROAD+r.ticket_at.y,DEPTH+.108)
	sparkle.rotation.z=r.glow*3.647
	sparkle.scale=Vector3.ONE*maxf(.04,sin(r.glow*PI/.35))
	stamp.visible=r.stamp>.0
	stamp.position=hero.position+Vector3(-.043,.846,.152)
	tear.visible=r.thud>.0
	tear.position=hero.position+Vector3(.283,.513,.171)
	tear.rotation.z=.21*sin(r.thud*21.7)
	slide.visible=r.stopped
	if r.phase=="play":
		pose(Vector3(.0,2.213,4.611),Vector3(.0,1.874,-.114),39.431)
	else:
		pose(Vector3(.0,2.388,5.213),Vector3(.0,1.642,-.207),39.091)


func interaction(p:Vector2) -> Vector2:
	var origin:=camera.project_ray_origin(p)
	var direction:=camera.project_ray_normal(p)
	if absf(direction.z)<.001:
		return Vector2.ZERO
	var t:=(global_position.z+DEPTH-origin.z)/direction.z
	var q:=to_local(origin+direction*t)
	return Vector2(q.x,q.y-ROAD)

