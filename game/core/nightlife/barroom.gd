extends "room.gd"
## The entire contest runs on a brass pin. Cups and the overhead truss
## share the same coordinates as the fixed-step balance simulation.
const Kitchen:=preload("kitchen.gd")
const Bar:=preload("bar.gd")
const Reach:=preload("res://characters/street_reach.gd")
var tray:Node3D
var target:Node3D
var cursor:Node3D
var truck:Node3D
var incoming:Node3D
var handles:Array[Node3D]=[]
var pointer:Node3D
var red:Array[Node3D]=[]
var mugs:Array[Node3D]=[]
var suds:Array[Node3D]=[]
var foam:Array[Vector3]=[]
var audience:Array[Actor]=[]
var player:Actor
var phone:Actor
var caption:Label3D
var meter:Label3D
var score_board:Label3D
var _last_score:=-1
var _last_word:=""


func furnish(turn:Turn) -> void:
	var r:=turn as Bar
	var b:=Kitchen.new()
	floorboards(b,.0,7.2,9.1)
	b.ceiling(-2.065,Kitchen.INK_GREEN,Kitchen.WALNUT,Kitchen.STRAW)
	b.pub(self,paint,r.book.title,r.book.flavour())
	b.table(Vector3.ZERO,2.966,1.349,Kitchen.TILE)
	for side:float in [-1.,1.]:
		var p:=Vector3(side*2.173,.0,-.821)
		b.rod(p,p+Vector3.UP*1.117,.403,Kitchen.OAK,Kitchen.TIMBER,22)
		# Tall barrels are in the wings, clear of the balance board.
		for j in 5:
			var q:=Vector3(side*2.617,.382+j*.322,-.147)
			b.rod(q-Vector3.BACK*.452,q+Vector3.BACK*.449,.141,Kitchen.WALNUT,Kitchen.TIMBER,12)
		b.saucer(p+Vector3.UP*1.117,.211)
		b.ringbread(p+Vector3.UP*1.174,.131)
	b.bake(self,paint,"MarbleTop")
	_frame(b)
	_scales(b)
	_glasses(b,r)
	_cast(b,r)
	b.finish(self,paint)
	env.ambient_light_color=Color("#d0ddef")
	env.ambient_light_energy=.513
	sun.light_energy=.641
	light(Vector3(.0,2.052,1.172),Kitchen.CLOUD,5.829,.874)
	for s:float in [-1.,1.]:
		light(Vector3(s*1.913,1.917,-.639),Kitchen.STRAW,2.812,.681)


func _frame(b:Kitchen) -> void:
	for s:float in [-1.,1.]:
		var x:=s*1.21
		var spine:=Vector3(x,.746,-.032)
		b.disc(spine+Vector3.UP*.046,.144,.089,Kitchen.COPPER,Kitchen.METAL,18,.099)
		b.rod(spine+Vector3.UP*.089,spine+Vector3.UP*1.465,.043,Kitchen.STOVE,Kitchen.METAL,16)
		for j in 7:
			var p:=spine+Vector3.UP*(.163+j*.209)
			b.disc(p,.058,.023,Kitchen.GOLD,Kitchen.METAL,12)
		var top:=spine+Vector3.UP*1.444
		b.oval(top,Vector3.ONE*.107,Kitchen.HONEY,Kitchen.METAL,14)
		b.star(top+Vector3.BACK*.106,.068,Kitchen.IVORY)
		b.badge(top+Vector3(.0,-.23,.044),.086,.046,Kitchen.RED_CLOTH,Kitchen.GLAZE,14)
		b.rod(Vector3(s*.253,.752,.068),Bar.ORIGIN,.032,Kitchen.GOLD,Kitchen.METAL,14)
	var frame_at:=Vector3(.0,2.185,.0)
	b.box(frame_at,Vector3(2.512,.102,.099),Kitchen.METAL,Kitchen.INK_GREEN)
	b.box(frame_at+Vector3.BACK*.052,Vector3(2.421,.018,.021),Kitchen.METAL,Kitchen.GOLD)
	for i in 21:
		b.badge(frame_at+Vector3((i-10)*.108,.0,.067),.023,.023,
			Kitchen.STRAW if i%2 else Kitchen.IVORY,Kitchen.BULB,8)
	b.box(Vector3(.0,.791,.068),Vector3(.581,.081,.391),Kitchen.TIMBER,Kitchen.WALNUT)
	b.disc(Vector3(.0,.928,.068),.144,.208,Kitchen.COPPER,Kitchen.METAL,16,.086)
	b.badge(Bar.ORIGIN+Vector3.BACK*.231,.088,.092,Kitchen.BRASS,Kitchen.METAL,20)
	b.star(Bar.ORIGIN+Vector3.BACK*.281,.068,Kitchen.IVORY)
	b.box(Vector3(1.117,.671,.722),Vector3(.679,.19,.045),Kitchen.CLOTH,Kitchen.INDIGO)
	b.outline(Vector3(1.117,.671,.754),Vector2(.658,.179),.015,.014,Kitchen.GOLD)
	b.bake(self,paint,"Pivot")
	score_board=Deco.text(self,Vector3(1.117,.677,.766),"0",.118,.561,Kitchen.STRAW)
	truck=Deco.item(self,"RailCar")
	b.box(Vector3.ZERO,Vector3(.22,.104,.172),Kitchen.METAL,Kitchen.COPPER)
	for s:float in [-1.,1.]:
		var q:=Vector3(s*.097,-.032,.0)
		b.badge(q+Vector3.BACK*.073,.046,.076,Kitchen.DARK,Kitchen.METAL,14)
		b.badge(q+Vector3.BACK*.118,.018,.026,Kitchen.GOLD,Kitchen.METAL,12)
		b.rod(q,q+Vector3(.0,-.129,.0),.014,Kitchen.BRASS,Kitchen.METAL)
	b.disc(Vector3.DOWN*.147,.094,.048,Kitchen.GOLD,Kitchen.METAL,18)
	b.bake(truck,paint,"Grabber")
	incoming=Deco.item(self,"NextCup")
	b.mug(0)
	b.bake(incoming,paint,"Foamy")
	cursor=Deco.item(self,"Direction")
	for i in 7:
		b.badge(Vector3(.0,-.112*i,.0),.011,.009,Kitchen.IVORY,Kitchen.BULB,8)
	b.bake(cursor,paint,"DottedLine")


func _scales(b:Kitchen) -> void:
	tray=Deco.item(self,"Tray",Bar.ORIGIN)
	b.box(Vector3.ZERO,Vector3(2.262,.074,.341),Kitchen.TIMBER,Kitchen.WALNUT)
	b.box(Vector3(.0,.034,.0),Vector3(2.274,.024,.36),Kitchen.METAL,Kitchen.GOLD)
	for i in 5:
		var p:=Vector3((i-2.)*Bar.WIDTH,.044,.0)
		b.disc(p,.142,.006,Kitchen.OCEAN if i%2 else Kitchen.RED_CLOTH,Kitchen.GLAZE,22)
		b.rim(p+Vector3.UP*.004,.118,.012,Kitchen.IVORY,Kitchen.CLOTH,false,20)
		b.star(p+Vector3(.0,-.044,.186),.034,Kitchen.STRAW,4)
	b.bake(tray,paint,"TrayInlay")
	for s:float in [-1.,1.]:
		var q:=Vector3(s*1.066,-.003,.193)
		var warning:=Deco.item(tray,"Heavy",q)
		b.badge(Vector3.ZERO,.058,.045,Kitchen.CORAL,Kitchen.NEON,16)
		b.bake(warning,paint,"Warning")
		Deco.bloom(warning,Vector3.BACK*.041,.472,.51,Color(Kitchen.CORAL,.574))
		red.append(warning)
	target=Deco.item(tray,"PlaceHere")
	b.rim(Vector3.ZERO,.145,.019,Kitchen.CYAN,Kitchen.NEON,false,24)
	for s:float in [-1.,1.]:
		var q:=Vector3(s*.146,.027,.12)
		b.rod(q,q+Vector3.UP*.105,.014,Kitchen.CYAN,Kitchen.NEON,8)
	b.bake(target,paint,"Coaster")
	pointer=Deco.item(self,"BeamArrow")
	b.rod(Vector3.UP*.111,Vector3.UP*.018,.022,Kitchen.CYAN,Kitchen.NEON,10)
	b.rod(Vector3.UP*.033,Vector3.DOWN*.051,.062,Kitchen.CYAN,Kitchen.NEON,12,.002)
	b.bake(pointer,paint,"Pointer")
	for s:float in [-1.,1.]:
		var knob:=Deco.item(self,"Handle")
		var q:=Vector3(s*.198,.143,.0)
		b.rod(Vector3.ZERO,q,.027,Kitchen.COPPER,Kitchen.METAL,12)
		b.oval(q,Vector3.ONE*.069,Kitchen.RED_CLOTH,Kitchen.GLAZE,12)
		b.bake(knob,paint,"HandGrip")
		handles.append(knob)


func _glasses(b:Kitchen,r:Bar) -> void:
	for i in 10:
		var glass:=Deco.item(self,"Cup%d"%i)
		b.mug(i+r.book.flavour())
		b.bake(glass,paint,"SoftProp")
		mugs.append(glass)
	for i in (24 if low else 52):
		var p:=Deco.item(self,"Foam")
		b.oval(Vector3.ZERO,Vector3.ONE*(.037+.012*sin(i*3.72)),Kitchen.IVORY,Kitchen.GLAZE,8)
		b.bake(p,paint,"Froth")
		suds.append(p)
		foam.append(Vector3(sin(i*3.372)*2.36,1.487+absf(cos(i*.377))*2.738,cos(i*3.372)*1.373))


func _cast(b:Kitchen,r:Bar) -> void:
	var host:=house_actor(r,Vector3(-1.671,.0,-.019),-2.176)
	player=actor("hero",Vector3(1.716,.0,.092),2.104,Kitchen.RED_CLOTH)
	var viewer:=guest_actor(r,0,"rita",Vector3(-.644,.0,-.811),PI-.169,Kitchen.CORAL,Kitchen.INDIGO,34)
	phone=guest_actor(r,1,"timur",Vector3(.754,.0,-.811),PI+.169,Kitchen.OCEAN,Kitchen.INDIGO,42)
	phone.hold("phone")
	audience=[viewer,phone]
	b.bow(Vector3(.0,.417,-.107),.803)
	b.bake(host._chest,paint,"ContestJudge")
	caption=Deco.text(self,Vector3(-1.681,1.906,.031),"",.067,.868,Kitchen.STRAW,Vector3.ZERO,true)
	meter=Deco.text(self,Vector3(1.656,1.917,.171),"",.084,.712,Kitchen.CYAN,Vector3.ZERO,true)


func animate(turn:Turn,_dt:float) -> void:
	var r:=turn as Bar
	pose(Vector3(.0,1.936,3.797),Vector3(.0,1.406,.0),38.62)
	tray.rotation.z=r.tilt
	incoming.visible=r.mode in ["target",""]
	truck.visible=incoming.visible
	incoming.position=Vector3(r.throw_x,Bar.RELEASE,Bar.ORIGIN.z)
	truck.position=Vector3(r.throw_x,2.204,Bar.ORIGIN.z)
	cursor.visible=r.mode=="target"
	cursor.position=incoming.position-Vector3.UP*.068
	target.visible=incoming.visible
	target.position=Vector3((r.target-2)*Bar.WIDTH,.061+r.heights[r.target]*Bar.HEIGHT,.0)
	target.scale=Vector3.ONE*(1.+.104*pulse)
	pointer.visible=target.visible
	pointer.position=to_local(target.global_position)+Vector3(.0,.177+.036*pulse,.183)
	for i in 2:
		red[i].visible=(r.meter if i==0 else -r.meter)>.55
	for i in mugs.size():
		var node:=mugs[i]
		node.visible=i<r.cups.size()
		if not node.visible:
			continue
		var motion:Dictionary=r.cups[i]
		node.position=motion.p
		if motion.state in ["roll","rest"]:
			node.position-=Vector3.UP.rotated(Vector3.BACK,motion.angle)*.084
		node.rotation.z=motion.angle
	for i in suds.size():
		var visible_now:=r.scatter>.0
		var p:=Bar.ORIGIN
		var t:=(1.-r.scatter)*1.786-.17*float(i%5)*.25
		if not visible_now and r.steam>.0 and i<12:
			p=r.slot(r.rack)
			t=.437-r.steam
			visible_now=true
		var spot:=p+foam[i]*t+Vector3.DOWN*4.905*t*t
		var floor_here:=Bar.TABLE if absf(spot.x)<1.476 and absf(spot.z)<.641 else .0
		suds[i].visible=visible_now and t>.0 and spot.y>floor_here+.016
		if suds[i].visible:
			suds[i].position=spot
			suds[i].scale=Vector3.ONE*maxf(.02,1.-.484*t)
	if _last_score!=r.rally:
		_last_score=r.rally
		score_board.text="%d очк."%r.rally
		Deco.size_text(score_board,.111,.556)
	if r.host_word!=_last_word:
		_last_word=r.host_word
		caption.text=_last_word
		Deco.size_text(caption,.069,.831)
	meter.visible=r.phase=="play"
	meter.text="%d / %d"%[r.secured,r.limit]
	_people(r)


func _people(r:Bar) -> void:
	player._chest.rotation.z+=sin(elapsed*3.673)*(.096+.217*r.wobble)
	player._head.rotation.x-=.181
	player._head.rotation.z+=.097*sin(elapsed*3.671)
	player._arms[1].rotation.x+=.471+r.lever*.361
	player._elbows[1].rotation.x+=.583
	if r.annoyed:
		player._arms[0].rotation.z=-1.652
		player._elbows[0].rotation.x+=1.097
	player._sync_pose()
	var happy:=r.flash>.0 and not r.missed or r.status=="won"
	var action:=r.secured*17+r.misses*113+int(r.annoyed)*1024
	var focus:=incoming.position
	if r.annoyed:
		focus=player.position+Vector3.UP*1.46
	elif not incoming.visible:
		focus=r.cups.back().p if not r.cups.is_empty() else Bar.ORIGIN
	var sight:=to_global(focus)
	emcee.attend(sight,player,action,not r.annoyed and not r.missed,reduced,r.book.rng.seed)
	player.attend(sight,emcee,action,not r.missed,reduced,r.book.rng.seed)
	Reach.apply(emcee,{"move":"applaud" if happy else "signal","time":elapsed,"weight":.687 if happy or r.annoyed else .338})
	emcee._sync_pose()
	for i in 2:
		var person:=emcee if i==0 else player
		var side:=i*2.-1.
		handles[i].position=Bar.ORIGIN+Vector3(side*1.116,.0,.136).rotated(Vector3.BACK,r.tilt)
		var q:=handles[i].position+Vector3(side*.198,.143,.0)
		if not r.annoyed:
			var elbow_pole:=person.global_basis*Vector3(side,-1.,.182)
			Reach._aim(person._arms[i],person._elbows[i],Vector3(side*.012,-.291,-.037),to_global(q),elbow_pole,1.)
			person._sync_pose()
	for guest in audience:
		guest.attend(sight,emcee if guest==phone else phone,action,not r.missed and not r.annoyed,reduced,r.book.rng.seed)
		if guest==phone and (r.annoyed or r.misses>0):
			Reach.apply(guest,{"move":"film","time":elapsed,"weight":1.})
		else:
			Reach.apply(guest,{"move":"signal" if r.annoyed else "applaud","time":elapsed+guest._manner*.28,"weight":.083+.576*guest.response})
		guest._sync_pose()


func interaction(p:Vector2) -> Vector2:
	return floor_point(p,Bar.ORIGIN.y)

