extends "room.gd"
const Meal:=preload("meal.gd")
const Kitchen:=preload("kitchen.gd")
const Reach:=preload("res://characters/street_reach.gd")
const COLORS:=[Color("#cb3d4a"),Color("#209581"),Color("#7051bc")]
const INK:=[Color("#8a1e38"),Color("#f5c150"),Color("#d32b4c")]
var guests:Array[Actor]=[]
var flying:Array[Node3D]=[]
var plates:Array[Node3D]=[]
var prepared:Array[MeshInstance3D]=[]
var warm:Array[MeshInstance3D]=[]
var meals:Array[Mesh]=[]
var herb:Node3D
var sprig:Node3D
var tray:Node3D
var marker:Node3D
var spot:Node3D
var guide:Node3D
var shade:MeshInstance3D
var shadow:MeshInstance3D
var comment:Label3D
var glove:Node3D
var sleeve:Node3D
var upper_arm:Node3D
var elbow:Node3D
var tags:Array[Label3D]=[]
var bottles:Array[Node3D]=[]
var wines:Array[Node3D]=[]
var splat:Node3D
var fill:MeshInstance3D
var pour:MultiMesh
var tint:StandardMaterial3D
var wrong:Label3D
var correct:Label3D
var fluid_ring:Node3D
var hint:Label3D
var _line:=""
var _herb:=.0
var _old:=false
var _last_course:=-1


func furnish(turn:Turn) -> void:
	var r:=turn as Meal
	var b:=Kitchen.new()
	floorboards(b,.0,8.,9.)
	if r.id=="canteen":
		b.ceiling(-1.961,Kitchen.CERAMIC,Kitchen.INK_GREEN,Kitchen.GOLD)
		b.cafeteria(self,paint,r.book.title)
		_lunch_counter(b,r)
	else:
		b.porch(self,paint,r.id=="wine")
		if r.id=="dinner":
			_terrace(b,r)
		else:
			_cellar(b,r)
	_herbs(b)
	sun.light_energy=.557
	env.ambient_light_energy=.547 if r.id!="canteen" else .582
	var bright:=Kitchen.IVORY if r.id=="canteen" else Kitchen.MOON
	for s:float in [-1.,1.]:
		light(Vector3(s*1.718,1.949,-.394),bright,3.864,.681 if r.id=="canteen" else 1.036)
	light(Vector3(.0,1.658,1.557),Kitchen.IVORY,3.744,.738)
	b.finish(self,paint)


func _herbs(b:Kitchen) -> void:
	herb=Deco.item(self,"Dill")
	b.jug(Vector3.ZERO,.873,Kitchen.INK_BLUE)
	b.dill(Vector3.UP*.169,1.137)
	b.bake(herb,paint,"Forest")
	sprig=Deco.item(self,"Stem")
	b.dill(Vector3.ZERO,.734)
	b.bake(sprig,paint,"Garnish")


func _lunch_counter(b:Kitchen,r:Meal) -> void:
	b.table(Vector3.ZERO,3.179,1.365,Kitchen.OCEAN)
	for side:float in [-1.,1.]:
		b.box(Vector3(side*1.384,.841,-.056),Vector3(.329,.19,.727),Kitchen.TIMBER,Kitchen.HONEY)
		b.box(Vector3(side*1.384,.948,-.056),Vector3(.347,.027,.739),Kitchen.METAL,Kitchen.CERAMIC)
		for i in 7:
			b.saucer(Vector3(side*1.404,.962+.02*i,-.182),.142,Kitchen.RED_CLOTH)
	b.box(Vector3(.0,.767,.358),Vector3(2.374,.024,.476),Kitchen.TIMBER,Kitchen.WALNUT)
	for i in 13:
		var x:=(i-6)*.179
		b.box(Vector3(x,.782,.352),Vector3(.17,.006,.456),Kitchen.METAL,Kitchen.BRASS)
		b.box(Vector3(x,.786,.352),Vector3(.138,.009,.421),Kitchen.TIMBER,Kitchen.OAK)
	for i in 3:
		var p:=Vector3((i-1.)*.451,.751,-.214)
		b.saucer(p,.189,Kitchen.RED_CLOTH)
		b.food(i,p+Vector3.UP*.089,.891)
	b.bake(self,paint,"Buffet")
	for j in 5:
		var item:=Deco.item(self,"Dish%d"%j)
		b.food(j,Vector3.ZERO,1.086)
		b.bake(item,paint,"Pastry")
		flying.append(item)
	tray=Deco.item(self,"Plate")
	b.saucer(Vector3.DOWN*.006,.263,Kitchen.INK_BLUE)
	b.rim(Vector3.UP*.021,.258,.016,Kitchen.CYAN,Kitchen.NEON,false,24)
	b.bake(tray,paint,"Saucer")
	spot=Deco.item(self,"Land")
	b.rim(Vector3.ZERO,.235,.024,Kitchen.CYAN,Kitchen.NEON,false,24)
	for s:float in [-1.,1.]:
		var q:=Vector3(s*.269,.0,.0)
		b.rod(q,q+Vector3.UP*.119,.013,Kitchen.CYAN,Kitchen.NEON)
		b.rod(q+Vector3.UP*.116,q+Vector3(.0,.014,.0),.033,Kitchen.CYAN,Kitchen.NEON,12,.007)
	b.bake(spot,paint,"Hotspot")
	shade=Deco.shade(self,Vector3.ZERO,.581,.447)
	shadow=Deco.shade(self,Vector3.ZERO,.326,.263)
	house_actor(r,Vector3(-.224,.0,-.839),PI)
	comment=Deco.text(self,Vector3(.0,1.821,-.716),r.book.host,.099,1.274,Kitchen.STRAW,Vector3.ZERO,true)
	for i in 2:
		var side:=i*2.-1.
		var watcher:=guest_actor(r,i,["rita","driver_kostya"][i],Vector3(side*1.717,.0,-.456),PI-.633*side,
			COLORS[i],Kitchen.INDIGO,37)
		guests.append(watcher)


func _terrace(b:Kitchen,r:Meal) -> void:
	b.table(Vector3.ZERO,3.313,1.629,Kitchen.RED_CLOTH)
	b.frame(Vector3(.0,.0,.187))
	b.rotation=Basis.from_scale(Vector3(1.232,1.,.754))
	b.disc(Vector3(.0,.779,.0),.691,.062,Kitchen.WALNUT,Kitchen.TIMBER,38,.756)
	b.disc(Vector3(.0,.811,.0),.728,.017,Kitchen.OAK,Kitchen.TIMBER,38)
	b.rim(Vector3(.0,.82,.0),.683,.012,Kitchen.GOLD,Kitchen.METAL,false,36)
	b.frame(Vector3.ZERO)
	for i in 3:
		var p:Vector3=Meal.SLOTS[i]
		b.chair(Vector3(p.x,.0,-1.061),r.book.company.coat(i,COLORS[i]))
		b.saucer(p,.173,r.book.company.coat(i,COLORS[i]))
		for j in 2:
			var q:=p+Vector3((j*2.-1.)*.198,.014,.0)
			b.rod(q-Vector3.BACK*.117,q+Vector3.BACK*.132,.009,Kitchen.PLATINUM,Kitchen.METAL,6)
			b.oval(q-Vector3.BACK*.088,Vector3(.024,.008,.043),Kitchen.PLATINUM,Kitchen.METAL,8)
	for s:float in [-1.,1.]:
		var q:=Vector3(s*1.196,.747,.336)
		b.saucer(q,.194)
		b.teacup(q+Vector3.UP*.031,1.181,Kitchen.INK_BLUE,true)
		b.jug(Vector3(s*1.428,.748,-.446),1.067,Kitchen.GOLD)
	b.flowers(Vector3(-1.451,.753,.087))
	b.bake(self,paint,"Courtyard")
	for i in 3:
		var person:=guest_actor(r,i,["lida","olya","rita"][i],
			Vector3(Meal.SLOTS[i].x,.021,-1.065),PI+.156*(i-1.),COLORS[i],Kitchen.INDIGO,31+i*4,true)
		guests.append(person)
		var dish:=Deco.item(self,"Turntable%d"%i)
		b.saucer(Vector3.ZERO,.207,COLORS[i])
		b.bake(dish,paint,"Saucer")
		plates.append(dish)
		var main:=MeshInstance3D.new()
		main.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dish.add_child(main)
		warm.append(main)
		var share:=MeshInstance3D.new()
		share.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		share.position=Meal.SLOTS[i]
		share.scale=Vector3.ONE*.878
		add_child(share)
		prepared.append(share)
	for j in Meal.MENU.size():
		b.food(j,Vector3.UP*.091,1.177)
		var template:=b.bake(self,paint,"Meal")
		meals.append(template.mesh)
		template.free()
	house_actor(r,Vector3(-1.697,.014,-.613),-2.47)
	marker=Deco.item(self,"Serve")
	b.rim(Vector3.UP*.009,.224,.018,Kitchen.CYAN,Kitchen.NEON,false,28)
	b.bake(marker,paint,"Selected")
	guide=Deco.item(self,"Guest")
	b.rim(Vector3.ZERO,.229,.019,Kitchen.STRAW,Kitchen.NEON,false,26)
	b.bake(guide,paint,"Expecting")
	comment=Deco.text(self,Vector3.ZERO,"",.087,1.283,Kitchen.STRAW,Vector3.ZERO,true)
	spot=Deco.item(self,"TurnHere")
	b.rod(Vector3(.0,.186,.0),Vector3.UP*.057,.017,Kitchen.CYAN,Kitchen.NEON,10)
	b.rod(Vector3.UP*.088,Vector3.ZERO,.061,Kitchen.CYAN,Kitchen.NEON,12,.001)
	b.bake(spot,paint,"Point")



func _cellar(b:Kitchen,r:Meal) -> void:
	b.table(Vector3.ZERO,3.307,1.392,Kitchen.OCEAN)
	for j in 2:
		var p:Vector3=Meal.STORE[j]
		var side:=j*2.-1.
		b.disc(p,.239,.019,Kitchen.WALNUT,Kitchen.TIMBER,24)
		b.rim(p+Vector3.UP*.009,.211,.014,Kitchen.GOLD,Kitchen.METAL,false,24)
		if r.book.venue.ends_with("_sedmoy_yaschik"):
			for x:float in [-1.,1.]:
				for k in 4:
					b.box(p+Vector3(x*.204,.036+k*.079,.0),Vector3(.034,.069,.398),Kitchen.TIMBER,Kitchen.OAK)
			b.box(p+Vector3(.0,.044,.181),Vector3(.434,.067,.048),Kitchen.TIMBER,Kitchen.WALNUT)
		b.oval(Vector3(side*1.178,.825,-.226),Vector3(.233,.074,.172),Kitchen.WALNUT,Kitchen.TIMBER,16)
		for i in 19:
			var q:=Vector3(side*1.178+.16*sin(i*2.36),.886+.069*sin(i*2.718),-.226+.116*cos(i*3.369))
			b.oval(q,Vector3.ONE*.052,Kitchen.GRAPE.lightened(.053*(i%3)),Kitchen.GLAZE,8)
		b.bench_seat(Vector3(side*1.509,.0,-1.147),.884)
	var center:=Meal.PITCHER
	b.disc(center-Vector3.UP*.047,.216,.046,Kitchen.WALNUT,Kitchen.TIMBER,28)
	b.disc(center-Vector3.UP*.013,.146,.022,Kitchen.CERAMIC,Kitchen.GLAZE,24)
	b.disc(center+Vector3.UP*.083,.023,.171,Kitchen.PLATINUM,Kitchen.GLAZE,16)
	b.disc(center+Vector3.UP*.173,.121,.018,Kitchen.PLATINUM,Kitchen.GLAZE,24)
	b.rim(center+Vector3.UP*.181,.145,.012,Kitchen.GOLD,Kitchen.METAL,false,28)
	b.rim(center+Vector3.UP*.492,.151,.009,Kitchen.IVORY,Kitchen.GLAZE,false,28)
	for s:float in [-1.,1.]:
		var q:=center+Vector3.RIGHT*s*.146
		b.rod(q+Vector3.UP*.187,q+Vector3.UP*.491,.005,Kitchen.PLATINUM,Kitchen.GLAZE,8)
		b.rod(q+Vector3(.0,.192,.021),q+Vector3(.0,.248,.021),.009,Kitchen.IVORY,Kitchen.GLAZE,8)
	b.bake(self,paint,"Terrace")
	var clear:=StandardMaterial3D.new()
	clear.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.albedo_color=Color(.749,.854,.952,.176)
	clear.roughness=.22
	var stem:=MeshInstance3D.new()
	var goblet:=CylinderMesh.new()
	goblet.top_radius=.15
	goblet.bottom_radius=.148
	goblet.height=.313
	goblet.radial_segments=22
	goblet.material=clear
	stem.mesh=goblet
	stem.position=center+Vector3.UP*.335
	stem.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stem)
	tint=StandardMaterial3D.new()
	tint.roughness=.216
	tint.albedo_color=INK[0]
	tint.metallic=.084
	b.disc(Vector3.UP*.1575,.142,.315,Kitchen.CERAMIC,Kitchen.GLAZE,24)
	fill=b.bake(self,tint,"Juice")
	fill.position=center+Vector3.UP*.173
	splat=Deco.item(self,"Spill",center-Vector3.UP*.068)
	b.disc(Vector3.ZERO,.183,.009,Kitchen.JAM,Kitchen.SOLID,18)
	b.disc(Vector3(.058,.001,.185),.104,.009,Kitchen.JAM,Kitchen.SOLID,14)
	b.bake(splat,tint,"Spilled")
	var droplets:=MultiMeshInstance3D.new()
	pour=MultiMesh.new()
	pour.transform_format=MultiMesh.TRANSFORM_3D
	pour.instance_count=48
	var shp:=SphereMesh.new()
	shp.height=.056
	shp.radius=.011
	shp.radial_segments=8
	shp.rings=5
	shp.material=tint
	pour.mesh=shp
	droplets.multimesh=pour
	droplets.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(droplets)
	for j in 2:
		var flask:=Deco.item(self,"Bottle%d"%j)
		b.disc(Vector3.UP*.151,.108,.299,Kitchen.INK_GREEN,Kitchen.GLAZE,24)
		b.disc(Vector3.UP*.353,.108,.114,Kitchen.INK_GREEN,Kitchen.GLAZE,22,.044)
		b.disc(Vector3.UP*.478,.043,.141,Kitchen.INK_GREEN,Kitchen.GLAZE,20)
		b.disc(Vector3.UP*.536,.051,.032,Kitchen.GOLD,Kitchen.METAL,20)
		b.disc(Vector3.UP*.196,.111,.178,Kitchen.IVORY,Kitchen.PAGE,26)
		for i in 2:
			b.rim(Vector3.UP*(.115+i*.164),.112,.008,Kitchen.GOLD,Kitchen.METAL,false,24)
		b.bake(flask,paint,"Label")
		var label:=Deco.text(flask,Vector3(.0,.206,.129),"00",.076,.151,Kitchen.DARK)
		tags.append(label)
		bottles.append(flask)
		for k in 3:
			var color:=Deco.item(flask,"Vine%d"%k)
			b.disc(Vector3.UP*.437,.044,.085,INK[k],Kitchen.GLAZE,20)
			b.disc(Vector3.UP*.066,.111,.059,INK[k],Kitchen.GLAZE,22)
			b.star(Vector3(.0,.344,.091),.046,INK[k],4,true,.0,Kitchen.CLOTH,.721)
			b.bake(color,paint,"Stamp")
			wines.append(color)
	guidance(b)
	_hand(b)
	house_actor(r,Vector3(-1.191,.0,-.824),-2.258)
	var guest:=guest_actor(r,0,"olya",Vector3(1.262,.0,-.756),2.328,Kitchen.RED_CLOTH,Kitchen.INDIGO,32)
	guests.append(guest)
	hint=Deco.text(self,Vector3(.0,1.864,-.729),"",.159,1.094,Kitchen.STRAW,Vector3.ZERO,true)
	shadow=Deco.shade(self,Vector3.ZERO,.431,.307)


func guidance(b:Kitchen) -> void:
	fluid_ring=Deco.item(self,"FillTo")
	for s:float in [-1.,1.]:
		b.rim(Vector3.UP*s*.022,.16,.009,Kitchen.CYAN,Kitchen.NEON,false,32)
	b.rod(Vector3(.162,.0,.0),Vector3(.236,.0,.0),.013,Kitchen.CYAN,Kitchen.NEON,10)
	b.bake(fluid_ring,paint,"Target")
	spot=Deco.item(self,"Pick")
	b.rim(Vector3.ZERO,.239,.014,Kitchen.CYAN,Kitchen.NEON,false,30)
	b.bake(spot,paint,"Ring")
	for s:float in [-1.,1.]:
		var n:=Deco.item(self,"Tag",Vector3(s*.662,.887,.354))
		b.box(Vector3.ZERO,Vector3(.356,.173,.024),Kitchen.CLOTH,Kitchen.INK_GREEN)
		b.outline(Vector3.BACK*.019,Vector2(.354,.167),.013,.013,Kitchen.GOLD)
		b.bake(n,paint,"TableNumber")
		var label:=Deco.text(n,Vector3.BACK*.029,"00",.104,.264,Kitchen.IVORY)
		tags.append(label)



func animate(turn:Turn,dt:float) -> void:
	var r:=turn as Meal
	match r.id:
		"canteen":_lunch(r)
		"dinner":_supper(r)
		"wine":_pour(r)
	_sprinkle(r,dt)
	var event:=r.course*17+int(r.dill)*911+int(r.mode in ["feed","pour","settle"])*11
	var point:=Vector3(.0,1.3,.0)
	if r.id=="canteen":
		point=r.pastry if r.phase=="play" else Vector3(.0,1.21,-.36)
	elif r.id=="wine":
		point=r.spout(r.selected) if r.mode!="pour" else Meal.PITCHER+Vector3.UP*.36
	elif r.id=="dinner":
		point=r.on_table(r.selected)
	var focus:=to_global(point)
	emcee.attend(focus,guests[0],event,not r.missed,reduced,r.book.rng.seed)
	for i in guests.size():
		var guest:=guests[i]
		var partner:=guests[i-1] if guests.size()>1 else emcee
		guest.attend(focus,partner,event,not r.missed,reduced,r.book.rng.seed)
		guest._head.rotation.z+=.051*float(r.dill)
		if guest.response>.01 and (r.flash>.0 or r.dill):
			Reach.apply(guest,{"move":"applaud" if not r.missed else "signal","time":elapsed+guest._manner*.31,"weight":.566*guest.response})
		guest._sync_pose()


func _lunch(r:Meal) -> void:
	var live:=r.phase=="play"
	var holding:=r.mode=="launch" or r.phase=="ready"
	var pos:=r.pastry if live else Vector3(.0,1.182,-.403)
	emcee.position.x=lerpf(emcee.position.x,r.throw_from.x-.194 if live else -.194,.221)
	# A throw begins at the server's actual left palm.
	var weight:=1. if holding else 1.-smoothstep(.0,.196,r.fall_time)
	if weight>.0:
		var aim:=pos+Vector3.DOWN*.046
		Reach._aim(emcee._arms[0],emcee._elbows[0],Reach.PALM,to_global(aim),emcee.global_basis*Vector3(-1.,-1.,.19),weight)
	emcee._sync_pose()
	for i in flying.size():
		flying[i].visible=r.dish_index==i and r.phase!="result"
		if flying[i].visible:
			flying[i].position=pos
			flying[i].rotation=Vector3(r.spins,.091*sin(elapsed*2.),r.spins*.533)
	tray.position=r.food_plate() if live else Vector3(.0,Meal.SERVE_Y,Meal.TRAY_Z)
	spot.visible=live and r.mode!="settle"
	spot.position=Vector3(r.fly_to,.814,Meal.TRAY_Z)
	spot.scale=Vector3.ONE*(1.+.036*pulse)
	shade.position=Vector3(tray.position.x,.797,tray.position.z)
	shadow.visible=r.mode=="sail"
	shadow.position=Vector3(pos.x,.796,pos.z)
	comment.position.x=emcee.position.x
	pose(Vector3(.0,1.875,3.11),Vector3(.0,1.293,-.131),38.348)


func _supper(r:Meal) -> void:
	for i in plates.size():
		var show:=not (i==r.serve and r.mode in ["settle","done"])
		plates[i].visible=show
		plates[i].position=r.on_table(i)
		plates[i].rotation.y=.095*sin(i+elapsed)
		warm[i].mesh=meals[r.chosen[i]]
		var food:=int(r.appeared[i])
		prepared[i].visible=food>=0
		if food>=0:
			prepared[i].mesh=meals[food]
	guide.visible=r.phase=="play"
	guide.position=Meal.SLOTS[r.target]+Vector3.UP*.033
	marker.visible=r.mode=="turn"
	marker.position=r.on_table(r.selected)+Vector3.UP*.02
	spot.visible=marker.visible
	spot.position=marker.position+Vector3.UP*(.241+.019*sin(elapsed*6.25))
	for j in guests.size():
		var person:=guests[j]
		if j==r.target and r.phase=="play":
			person._arms[1].rotation.x+=1.142
			person._elbows[1].rotation.x+=.936+.133*sin(elapsed*6.137)
			person._head.rotation.z+=.135
	comment.visible=r.phase=="play"
	if comment.text!=r.guest:
		comment.text=r.guest
		Deco.size_text(comment,.092,.826)
	comment.position=Vector3(Meal.SLOTS[r.target].x,1.663,-.801)
	if r.mode=="feed":
		emcee._arms[0].rotation.x+=1.122
		emcee._sync_pose()
	pose(Vector3(.0,2.447,3.073),Vector3(.0,.976,-.092),39.134)


func _pour(r:Meal) -> void:
	spot.position=Meal.STORE[r.selected]+Vector3.UP*.049
	spot.scale=Vector3.ONE*(1.+.039*pulse)
	spot.visible=r.mode in ["serve",""]
	shadow.visible=r.mode in ["pour","drip"]
	shadow.position=Meal.STORE[r.selected]+Vector3.UP*.014
	var live:=r.phase=="play"
	for j in 2:
		bottles[j].transform=r.vessel(j)
		tags[j].text=str(r.bottles[j])
		tags[j+2].text=str(r.bottles[j])
		tags[j+2].modulate=Kitchen.CYAN if j==r.selected else Kitchen.IVORY
		for k in 3:
			wines[j*3+k].visible=k==r.variety[j]
	tint.albedo_color=INK[r.variety[r.selected]]
	fill.visible=r.height>.001
	fill.scale.y=maxf(.001,r.height)
	splat.visible=r.overflow>.0
	splat.scale=Vector3.ONE*(.611+r.overflow*3.23)
	fluid_ring.position=Meal.PITCHER+Vector3.UP*(.171+.315*r.goal)
	hint.visible=live
	if live:
		var caption:="№ %d"%r.bottles[r.order]
		if caption!=hint.text:
			hint.text=caption
			Deco.size_text(hint,.157,1.163)
	var streams:=r.drips()
	pour.visible_instance_count=mini(pour.instance_count,streams.size())
	for i in pour.visible_instance_count:
		var d:Dictionary=streams[i]
		var size:=clampf(sqrt(d.volume)*18.,.261,1.275)
		var basis:=Basis.IDENTITY.scaled(Vector3(size,1.032,size))
		pour.set_instance_transform(i,Transform3D(basis,d.p))
	_hold_bottle(r)
	pose(Vector3(.0,1.579,2.691),Vector3(.0,1.132,.023),37.77)


func _sprinkle(r:Meal,dt:float) -> void:
	var tea:=r.id=="canteen"
	var pour_game:=r.id=="wine"
	herb.position=Vector3(1.41 if not pour_game else 1.156,.962 if tea else .749,.112 if not pour_game else .326)
	var before:=_herb
	_herb=move_toward(_herb,1. if r.dill else .0,dt*2.667)
	if not warmed:
		_herb=1. if r.dill else .0
	sprig.visible=_herb>.0
	if not sprig.visible:
		return
	var aim:=Vector3.ZERO
	if tea:
		aim=tray.position+Vector3(.148,.019,.0)
	elif pour_game:
		aim=Meal.PITCHER+Vector3(.104,.439,.0)
	else:
		aim=Meal.SLOTS[r.target]+Vector3(.079,.024,.0)
	sprig.position=herb.position.lerp(aim,_herb)
	sprig.position.y+=2.89*_herb*(1.-_herb)
	sprig.rotation.z=TAU*_herb-.382
	if before<1. and _herb>=1. and is_instance_valid(emcee):
		emcee.speaking(.51,"curious")


func interaction(p:Vector2) -> Vector2:
	return floor_point(p,1.057 if bottles else .847)



func _hand(b:Kitchen) -> void:
	glove=Deco.item(self,"TrayHand")
	var skin:=Color("#d08962")
	b.oval(Vector3(.097,.063,.024),Vector3(.073,.082,.061),skin,Kitchen.SOLID,12)
	for i in 4:
		var start:=Vector3(.108,.018+i*.029,.058)
		var knuckle:=Vector3(.069,.014+i*.029,.103)
		var tip:=Vector3(.008+.011*absf(1.-i),.007+i*.029,.123)
		var flesh:=skin.lightened(.026*(i%2))
		b.rod(start,knuckle,.021,flesh,Kitchen.SOLID,8,.019)
		b.oval(knuckle,Vector3.ONE*.019,flesh,Kitchen.SOLID,10)
		b.rod(knuckle,tip,.019,flesh,Kitchen.SOLID,8,.016)
		b.oval(tip,Vector3.ONE*.016,flesh,Kitchen.SOLID,8)
	b.rod(Vector3(.107,.109,.037),Vector3(.058,.121,-.076),.026,skin,Kitchen.SOLID,9)
	b.oval(Vector3(.063,.124,-.074),Vector3.ONE*.027,skin,Kitchen.SOLID,10)
	b.bake(glove,paint,"Held")
	sleeve=Deco.item(self,"ServingSleeve")
	b.rod(Vector3.ZERO,Vector3.BACK*.104,.058,skin,Kitchen.SOLID,12,.066)
	b.rod(Vector3.BACK*.067,Vector3.BACK*.103,.071,Kitchen.RED_VELVET,Kitchen.CLOTH,14,.079)
	b.rod(Vector3.BACK*.104,Vector3.BACK,.083,Kitchen.RED_CLOTH,Kitchen.CLOTH,16,.102)
	b.rod(Vector3(.0,.083,.105),Vector3(.0,.101,1.),.009,Kitchen.IVORY,Kitchen.CLOTH,8)
	b.rod(Vector3(.022,.079,.105),Vector3(.031,.097,1.),.006,Kitchen.IVORY,Kitchen.CLOTH,8)
	b.bake(sleeve,paint,"TrackJacket")
	elbow=Deco.item(self,"Elbow")
	b.oval(Vector3.ZERO,Vector3(.108,.106,.119),Kitchen.RED_VELVET,Kitchen.CLOTH,14)
	b.bake(elbow,paint,"Cuff")
	upper_arm=Deco.item(self,"Shoulder")
	b.rod(Vector3.ZERO,Vector3.BACK,.098,Kitchen.RED_CLOTH,Kitchen.CLOTH,16,.134)
	b.rod(Vector3(.0,.096,.0),Vector3(.0,.131,1.),.009,Kitchen.IVORY,Kitchen.CLOTH,8)
	b.rod(Vector3(.022,.092,.0),Vector3(.029,.124,1.),.006,Kitchen.IVORY,Kitchen.CLOTH,8)
	b.bake(upper_arm,paint,"Shoulder")


func _hold_bottle(r:Meal) -> void:
	var hold:=r.mode in ["pour","drip"] and r.tilt_bottle>.0
	glove.visible=hold
	sleeve.visible=hold
	elbow.visible=hold
	upper_arm.visible=hold
	if not hold:
		return
	var sign_x:=r.selected*2.-1.
	glove.transform=r.vessel(r.selected)*Transform3D(Basis.from_scale(Vector3(-sign_x,1.,1.)),Vector3(.0,.039,.0))
	var p:=glove.transform*Vector3(.122,.061,.034)
	var q:=p+Vector3(sign_x*.261,-.358,.408)
	q.y=maxf(.892,q.y)
	var end:=Vector3(sign_x*1.544,.538,1.944)
	elbow.position=q
	upper_arm.position=q
	upper_arm.basis=Basis.looking_at(q-end,Vector3.UP,false).scaled_local(Vector3(1.,1.,q.distance_to(end)))
	sleeve.position=p
	sleeve.basis=Basis.looking_at(p-q,Vector3.UP,false).scaled_local(Vector3(1.,1.,p.distance_to(q)))

