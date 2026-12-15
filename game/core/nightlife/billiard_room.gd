extends "room.gd"
const Pool:=preload("billiards.gd")
const X:=Pool.X
const Z:=Pool.Z
const R:=Pool.R
const D:=Pool.D
const CLOTH:=Color("#148565")
const NOSE:=Color("#0b5045")
const ENAMEL:=Color("#0b312c")
const COLORS:=[Deco.IVORY,Color("#f7a91b"),Color("#2674fb"),Color("#ee382a"),
	Color("#8e35a8"),Color("#ff6622"),Color("#338151"),Color("#9d2b28"),Deco.LICORICE]
var balls:Array[Node3D]=[]
var labels:Array[Label3D]=[]
var reflections:Array[MeshInstance3D]=[]
var guide:Array[Node3D]=[]
var stick:Node3D
var ghost:Node3D
var ring:Node3D
var chalk:Node3D
var board:Label3D
var rival:Actor
var scale_guide:=.0


func furnish(turn:Turn) -> void:
	var r:=turn as Pool
	sun.light_energy=.434
	env.ambient_light_energy=.539
	env.ambient_light_color=Color("#d7c4d9")
	var b:=Deco.new()
	_hall(b,r)
	b.bake(self,paint,"Lounge")
	_table(b)
	b.bake(self,paint,"ChampionshipSeven")
	_pieces(b)
	b.finish(self,paint)
	rival=house_actor(r,Vector3(1.85,-.814,-1.652),2.69)
	if r.book.company.following:
		guest_actor(r,0,"rita",Vector3(-1.86,-.812,-1.716),-2.583,Deco.CORAL,Deco.DARK,35)
	else:
		actor("timur",Vector3(-1.86,-.812,-1.716),-2.583,Deco.INDIGO,Deco.DARK,35,false,.951)
	accent(Vector3(-1.91,1.16,-2.91),1.12)
	accent(Vector3(1.91,1.16,-2.91),1.12)
	light(Vector3(.0,1.45,.141),Deco.IVORY,3.32,.89)
	light(Vector3(-1.29,.526,-1.378),Deco.GREEN,2.422,.611)


func _hall(b:Deco,r:Pool) -> void:
	floorboards(b,-.82,8.,9.)
	b.box(Vector3(.0,.72,-3.139),Vector3(10.,3.72,.32),Deco.TIMBER,Color("#30464b"))
	for i in 24:
		var x:=(i-11.5)*.401
		b.box(Vector3(x,-.087,-2.929),Vector3(.394,1.37,.084),Deco.TIMBER,Deco.WALNUT.lightened(.024*(i%3)))
	for i in 2:
		b.box(Vector3(.0,.061+i*.57,-2.857),Vector3(10.,.059,.098),Deco.METAL,Deco.GOLD)
	b.outline(Vector3(.0,.628,-2.777),Vector2(2.97,.778),.044,.066,Deco.GOLD)
	b.box(Vector3(.0,.628,-2.839),Vector3(3.,.799,.133),Deco.CLOTH,Deco.PLUM)
	board=Deco.text(self,Vector3(.0,.727,-2.755),r.book.title.to_upper(),.259,2.708,Deco.STRAW)
	Deco.text(self,Vector3(.0,.413,-2.754),"Б И Л Ь Я Р Д",.106,1.833,Deco.IVORY)
	for side:float in [-1.,1.]:
		for j in 3:
			b.star(Vector3(side*(1.01+j*.13),.419,-2.753),.048,Deco.STRAW,4,true,.0,Deco.BULB)
		for k in 6:
			var x0:=side*(.43+k*.157)
			b.box(Vector3(x0,.099,-2.702),Vector3(.137,.177,.034),Deco.TIMBER,Deco.DARK)
			Deco.text(self,Vector3(x0,.099,-2.681),str(abs(k-4)),.089,.113,Deco.IVORY)
		var x:=side*3.14
		for row in 3:
			b.box(Vector3(x,.64*row-.524,-2.694),Vector3(1.334,.069,.251),Deco.TIMBER,Deco.WALNUT)
		for i in 6:
			var tip:=Vector3(x-.51+i*.201,-.76,-2.54)
			b.rod(tip,tip+Vector3.UP*.62,.022,Deco.INDIGO if i%2 else Deco.BURGUNDY,Deco.TIMBER)
			b.rod(tip+Vector3.UP*.62,tip+Vector3.UP*1.64,.019,Deco.BONE,Deco.TIMBER,8,.007)
	# Deep patterned rug under the rails.
	b.box(Vector3(.0,-.8,.0),Vector3(4.334,.032,2.992),Deco.CLOTH,Deco.BURGUNDY)
	for k in 2:
		for side:float in [-1.,1.]:
			b.box(Vector3(side*(2.08-.07*k),-.781,.0),Vector3(.021,.008,2.86-.16*k),Deco.METAL,Deco.BRASS)
			b.box(Vector3(.0,-.782,side*(1.432-.07*k)),Vector3(4.181-.12*k,.009,.022),Deco.METAL,Deco.BRASS)
	for side:float in [-1.,1.]:
		for k in 21:
			b.star(Vector3((k-10)*.185,-.778,side*1.223),.07,Deco.STRAW,4,false,.0,Deco.CLOTH)
	b.shelf(Vector3(3.99,.113,-2.61),.936,3)


func _table(b:Deco) -> void:
	for x:float in [-1.,1.]:
		for z:float in [-1.,1.]:
			var p:=Vector3(x*1.096,-.782,z*.504)
			b.rod(p,p+Vector3.UP*.64,.087,Deco.WALNUT,Deco.TIMBER,16,.122)
			b.disc(p+Vector3.UP*.056,.12,.075,Deco.GOLD,Deco.METAL,16)
	b.box(Vector3(.0,-.16,.0),Vector3(2.907,.272,1.543),Deco.TIMBER,Deco.WALNUT)
	b.box(Vector3(.0,-.154,.0),Vector3(2.934,.047,1.576),Deco.METAL,Deco.GOLD)
	b.box(Vector3(.0,-.027,.0),Vector3(2.*X+.258,.052,2.*Z+.265),Deco.TIMBER,Deco.WALNUT)
	b.box(Vector3(.0,-.012,.0),Vector3(2.*X+.066,.024,2.*Z+.066),Deco.FELT,CLOTH,.62)
	b.rim(Vector3(-.676,.00027,.0),.21,.003,Color("#35785a"),Deco.CLOTH,false,24,PI,PI)
	b.box(Vector3(-.676,.00022,.0),Vector3(.005,.0004,Z*2.),Deco.FELT,Color("#35785a"))
	for x in [-.676,.585]:
		b.disc(Vector3(x,.000412,.0),.013,.00055,Color("#6da37f"),Deco.SOLID,14)
	for side:float in [-1.,1.]:
		var mouth:=Pool.Slate.MOUTH
		var slot:=Pool.Slate.SLOT
		var span:=X-mouth-slot
		for s:float in [-1.,1.]:
			var x:=(slot+span*.5)*s
			var p:=Vector3(x,.022,side*(Z+.024))
			b.box(p,Vector3(span,.046,.048),Deco.FELT,NOSE)
			b.box(p+Vector3.UP*.024,Vector3(span,.005,.046),Deco.FELT,CLOTH.lightened(.036))
			b.box(p+Vector3.BACK*side*.059,Vector3(span-.007,.079,.104),Deco.TIMBER,Deco.OAK)
			b.box(p+Vector3(.0,.041,side*.091),Vector3(span-.002,.004,.013),Deco.METAL,Deco.GOLD)
			for j in 3:
				var mark:=Vector3(s*X*(j+1)/4.,.063,side*(Z+.073))
				b.star(mark,.019,Deco.IVORY,4,false,.0,Deco.METAL,.686)
		var p:=Vector3(side*(X+.024),.022,.0)
		b.box(p,Vector3(.048,.046,(Z-mouth)*2.),Deco.FELT,NOSE)
		b.box(p+Vector3.UP*.024,Vector3(.046,.005,(Z-mouth)*2.),Deco.FELT,CLOTH.lightened(.036))
		b.box(p+Vector3.RIGHT*side*.059,Vector3(.104,.079,(Z-mouth)*2.),Deco.TIMBER,Deco.OAK)
		b.box(p+Vector3(side*.091,.041,.0),Vector3(.013,.004,(Z-mouth)*2.),Deco.METAL,Deco.GOLD)
		for j in 3:
			b.star(Vector3(side*(X+.076),.063,(j-1)*Z*.5),.019,Deco.IVORY,4,false,.0,Deco.METAL,.686)
		for i in [0,1,2,3,4]:
			b.disc(Vector3(side*(X+.089),.063,(i-2)*.084),.011,.002,Deco.GOLD,Deco.METAL,10)
	for pocket:Vector2 in Pool.Slate.POCKETS:
		var v:=Vector3(pocket.x,.0,pocket.y)
		var outward:=Vector3(signf(v.x),.0,signf(v.z))
		b.disc(v+outward*.043+Vector3.UP*.021,.097,.062,Deco.WALNUT,Deco.TIMBER,24,.092)
		b.disc(v+Vector3.UP*.029,.082,.058,Deco.GOLD,Deco.METAL,24,.079)
		b.disc(v+Vector3.UP*.059,.068,.004,ENAMEL,Deco.SOLID,24)
		b.disc(v+Vector3.UP*.062,.055,.003,Deco.LICORICE,Deco.SOLID,24)
		b.rim(v+Vector3.UP*.064,.062,.006,Deco.WALNUT,Deco.SOLID,false,24)
		b.rim(v+Vector3.UP*.061,.072,.003,Deco.IVORY,Deco.METAL,false,24)
	# Small chalk cubes and the brass manufacturer's plate.
	for j in 2:
		var chalk_at:=Vector3(-1.038+j*.048,.08,-Z-.076)
		b.box(chalk_at,Vector3(.034,.034,.034),Deco.SOLID,Deco.SKY)
		b.box(chalk_at,Vector3(.035,.024,.035),Deco.CLOTH,Deco.INDIGO)
		b.disc(chalk_at+Vector3.UP*.0173,.011,.001,Deco.LAGOON,Deco.SOLID,12)
	b.box(Vector3(.0,-.159,Z+.118),Vector3(.485,.107,.009),Deco.METAL,Deco.GOLD)
	Deco.text(self,Vector3(.0,-.153,Z+.125),"ЗАРЕЧЬЕ",.049,.374,Deco.DARK)


func _pieces(b:Deco) -> void:
	var sphere:=SphereMesh.new()
	sphere.radial_segments=24
	sphere.rings=13
	sphere.radius=R
	sphere.height=R*2.
	for i in 16:
		var body:=Deco.item(self,"Sphere%d"%i)
		balls.append(body)
		var ball:=MeshInstance3D.new()
		ball.mesh=sphere
		ball.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat:=ShaderMaterial.new()
		mat.shader=preload("ivory.gdshader")
		mat.set_shader_parameter("ink",COLORS[i-8 if i>8 else i])
		mat.set_shader_parameter("stripe",i>8)
		ball.material_override=mat
		body.add_child(ball)
		var shadow:=Deco.shade(self,Vector3.UP*.0014,R*3.95,R*3.69)
		reflections.append(shadow)
		if i:
			b.disc(Vector3(.0,R*1.012,R*.16),.015,.00064,Deco.IVORY,Deco.PAGE,18)
			b.bake(body,paint,"Cartouche")
			var number:=Deco.text(body,Vector3(.0,R*1.085,R*.188),str(i),.0195,.026,Deco.DARK,Vector3(-1.24,.0,.0))
			labels.append(number)
		else:
			labels.append(null)
	stick=Deco.item(self,"InlaidCue")
	for segment:Array in [[.0,.014,.008,Deco.LAGOON],[.014,.89,.008,Deco.BONE],[.89,1.,.013,Deco.INDIGO],[1.,1.022,.016,Deco.GOLD],[1.022,1.379,.016,Deco.WALNUT],[1.379,1.44,.018,Deco.INDIGO]]:
		b.rod(Vector3.LEFT*segment[0],Vector3.LEFT*segment[1],segment[2],segment[3],Deco.TIMBER,10,.014 if segment[0]==.014 else -1.)
	b.bake(stick,paint,"Maple")
	ghost=Deco.item(self,"ContactCircle")
	b.rim(Vector3.ZERO,R,.0049,Deco.IVORY,Deco.BULB,false,20)
	b.bake(ghost,paint,"Guideline")
	ring=Deco.item(self,"BallInHand")
	b.rim(Vector3.ZERO,.065,.008,Deco.STRAW,Deco.BULB,false,32)
	b.bake(ring,paint,"Place")
	for j in 3:
		var ray:=Deco.item(self,"Ray%d"%j)
		for k in 27:
			var start:=k/27.
			b.box(Vector3(start+.009,.0,.0),Vector3(.017,.001,.0071),Deco.BULB,[Deco.IVORY,Deco.STRAW,Deco.GREEN][j])
		b.bake(ray,paint,"Dots")
		guide.append(ray)


func _ray(i:int,p:Vector2,t:Vector2) -> void:
	var v:=t-p
	var mesh:=guide[i]
	mesh.visible=v.length_squared()>.00052
	if not mesh.visible:
		return
	mesh.position=Vector3(p.x,.006,p.y)
	mesh.rotation.y=-v.angle()
	mesh.scale.x=v.length()


func _aim(r:Pool) -> void:
	var slate:=r.table
	var p:=r.impact_site if r.contact>.0 else slate.pos[0]
	var dir:=Vector2.from_angle(r.aim)
	var start:=Vector3(p.x,R,p.y)
	ghost.visible=false
	ring.visible=r.placement
	ring.position=Vector3(p.x,.003,p.y)
	for ray:Node3D in guide:
		ray.hide()
	stick.visible=(not slate.moving or r.contact>.0) and not r.placement and r.phase=="play"
	if not stick.visible:
		return
	var pull:=.082+.122*r.power
	if r.striking>.0:
		pull+=.11*sin(PI*r.striking/.211)
		pull*=smoothstep(.0,.077,r.striking)
	if r.contact>.0:
		pull=(.246-r.contact)*1.283
	var perp:=dir.orthogonal()
	stick.position=start-Vector3(dir.x,.0,dir.y)*(R+pull)+Vector3(perp.x,.0,perp.y)*.012*Pool.SPIN[r.english]
	stick.rotation=Vector3(.0,-r.aim,-.128)
	if r.rival or r.striking>.0 or slate.moving:
		return
	var meet:=slate.guide(p,dir,0)
	var hit:Vector2=meet.end
	_ray(0,p,hit)
	ghost.visible=true
	ghost.position=Vector3(hit.x,.007,hit.y)
	if int(meet.ball)>0:
		var obj:=slate.pos[meet.ball]
		var outgoing:=(obj-hit).normalized()
		var cue:=dir-outgoing*dir.dot(outgoing)
		var result:=slate.guide(obj,outgoing,meet.ball)
		_ray(1,obj,obj+outgoing*minf(.756,result.length))
		_ray(2,hit,hit+cue*.366)
	else:
		var reflection:Vector2=meet.reflection
		var v:=slate.guide(hit+reflection*.001,reflection,-1)
		_ray(2,hit,hit+reflection*minf(.436,v.length))


func interaction(p:Vector2) -> Vector2:
	return floor_point(p,R)


func animate(turn:Turn,dt:float) -> void:
	var r:=turn as Pool
	var active:=r.phase=="play"
	r.vertical=portrait()
	if active and r.vertical:
		# Face the long side down the phone. floor_point() uses this same
		# lens for aiming, so touch and the dotted shot line keep matching.
		pose(Vector3(-.753,3.36,.0),Vector3(-.158,.0,.0),62.15,.432)
	elif active:
		pose(Vector3(.0,3.29,.886),Vector3(.0,.0,.046),34.18)
	else:
		var xx:=.21 if reduced else .254+.096*sin(elapsed*.337)
		pose(Vector3(xx,1.282,2.647),Vector3(.0,.202,-.412),43.97)
	var table:=r.table
	for i in 16:
		var group:=balls[i]
		var shadow:=reflections[i]
		var dropped:=1.-table.fall[i]/Pool.Slate.FALL
		group.visible=bool(table.balls[i]) or table.fall[i]>.0
		shadow.visible=bool(table.balls[i])
		if not group.visible:
			continue
		var xz:=table.pos[i]
		var v:=table.vel[i]
		var h:=R
		if table.hole[i]>=0:
			xz=xz.lerp(Pool.Slate.POCKETS[table.hole[i]],smoothstep(.0,.5,dropped))
			h=.069+R-.144*dropped*dropped
		if not table.moving and r.phase=="ready":
			group.get_child(0).rotation=Vector3(-.246+i*.046,.0,.219*cos(i*1.266))
		elif v.length()>.007:
			group.get_child(0).rotate(Vector3(v.y,.0,-v.x).normalized(),dt*v.length()/R)
		if i:
			group.rotation.y=-PI*.5 if active and r.vertical else .0
			labels[i].visible=v.length()<.09 and table.hole[i]<0
			group.get_child(1).visible=labels[i].visible
		group.position=Vector3(xz.x,h,xz.y)
		shadow.position=Vector3(xz.x+.0044,.00122,xz.y+.0048)
	_aim(r)
	rival.rotation.y=2.651-.176*sin(elapsed*1.4)
	var item:=0 if table.sunk.is_empty() else int(table.sunk.back())
	var result:=r.shots*31+table.sunk.size()
	for i in cast.size():
		cast[i].attend(balls[item].global_position,cast[i-1],result,bool(i)!=r.rival,reduced,r.book.rng.seed)

