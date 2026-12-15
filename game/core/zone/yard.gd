extends Node3D
## The city beyond the arch is visible from the dining tables. At discharge
## the doors rotate on their real hinges; the actor walks into that street.
const P:=preload("props.gd")
const Kit:=P.Kit
const Plan:=preload("plan.gd")
const ARCH:=4.019
const GREEN:=Color("#297d76")
const BLUE:=Color("#397796")
const OCHRE:=Color("#eaa45e")
const WASH:=Color("#cdb79c")
const PLASTER:=Color("#ecca98")
var paint:=P.Finish.frontage()
var cloth:=ShaderMaterial.new()
var _doors:Array[Node3D]=[]
var _rng:=RandomNumberGenerator.new()
var _quiet:=false


func build(quiet:bool) -> void:
	name="Dvor12"
	_quiet=quiet
	_rng.seed=570441
	var b:=Kit.new()
	var paver:=ShaderMaterial.new()
	paver.shader=preload("paving.gdshader")
	paver.set_shader_parameter("surfaces",P.Finish.SURFACES)
	paver.set_shader_parameter("fronts",P.Finish.FRONTS)
	b.quad(Vector3(-13.,0.,9.6),Vector3(13.,0.,9.6),Vector3(13.,0.,-18.),Vector3(-13.,0.,-18.),Vector3.UP,0,Vector2.ONE,Color.WHITE)
	b.flush_draw(self,paver,"CourtyardPaving",false)
	_walls(b)
	_seal(b)
	_tower(b,Vector3(-7.5,.0,-9.95))
	_tower(b,Vector3(13.05,.0,8.63))
	b.flush_draw(self,paint,"StuccoAndBrick",false)
	_beyond(b)
	b.flush_draw(self,paint,"BrodAcrossTheStreet",false)
	_kitchen(b)
	b.flush_draw(self,paint,"Canteen")
	_furniture(b)
	_people_of_brod(b)
	b.flush_draw(self,paint,"YardFurniture")
	_laundry(b)
	_grounding(b)
	_trees(b)
	b.finish(self,paint)
	advance(.0,.0,.0)


func _walls(b:Kit) -> void:
	var pieces:=[
		[Vector3(-4.88,0.,-9.22),.0,14.73],
		[Vector3(8.94,0.,-9.22),.0,6.51],
		[Vector3(12.22,0.,.0),-PI*.5,18.48],
		[Vector3(-12.22,0.,.0),PI*.5,18.48],
		[Vector3(0.,.0,9.22),PI,24.6]
	]
	for index:int in pieces.size():
		var p:Array=pieces[index]
		b.frame(p[0],p[1])
		var width:float=p[2]
		var n:=ceili(width/3.055)
		var bay:=width/n
		b.box(Vector3(0.,1.81,-.15),Vector3(width,3.62,.556),Kit.PLASTER,WASH.darkened(.13))
		b.box(Vector3(0.,.268,.092),Vector3(width,.53,.24),Kit.PLASTER,Color("#8b796b"))
		b.box(Vector3(0.,3.68,.0),Vector3(width,.155,.62),Kit.PLASTER,Color("#af9079"))
		for i in n:
			var x:=bay*(.5+i)-width*.5
			var plaster:=WASH.darkened(_rng.randf_range(.06,.17))
			b.box(Vector3(x,2.077,.115),Vector3(bay-.166,3.04,.115),Kit.PLASTER,plaster)
			b.box(Vector3(x,1.413,.16),Vector3(bay-.143,1.671,.042),Kit.PLASTER,Color("#9b8b80").lightened(.044*(i%3)))
			b.box(Vector3(x,2.268,.181),Vector3(bay-.154,.057,.042),Kit.PLASTER,Color("#b4a396"))
			b.box(Vector3(x-bay*.5,1.87,.103),Vector3(.198,3.75,.39),Kit.PLASTER,Color("#ad947d"))
			b.box(Vector3(x-bay*.5,3.764,.08),Vector3(.303,.13,.517),Kit.PLASTER,Color("#826e5c"))
			for k in 7:
				var u:=x+_rng.randf_range(-.427,.427)*bay
				var y:=_rng.randf_range(.64,3.4)
				b.box(Vector3(u,y,.189),Vector3(.03+.169*_rng.randf(),.024+.046*_rng.randf(),.006),Kit.BRICK,Color("#a67860"))
			if i%3==0 and index!=3:
				b.beam(Vector3(x-bay*.5,3.01,.215),Vector3(x-bay*.5,3.33,.53),.041,P.IRON)
				b.box(Vector3(x-bay*.5,3.376,.52),Vector3(.38,.113,.214),Kit.METAL,P.GREEN)
				b.oval(Vector3(x-bay*.5,3.317,.511),Vector3(.157,.055,.078),P.PALE,Kit.BULB)
			b.rod(Vector3(x-bay*.5,3.67,.0),Vector3(x-bay*.5,4.335,-.08),.027,P.IRON,Kit.METAL,6)
		for y in [3.911,4.244]:
			b.beam(Vector3(-width*.5,y,-.05),Vector3(width*.5,y,-.05),.018,P.COAL)
		var last:=Vector3(-width*.5,4.08,.258)
		var count:=ceili(width/.068)
		for j in range(1,count+1):
			var u:=j/float(count)
			var twist:=u*width*TAU/.568
			var a:=Vector3(width*(u-.5),4.076+.283*sin(twist),.258*cos(twist))
			b.beam(last,a,.014,P.COAL)
			last=a
	b.frame(Vector3(12.,.0,-4.55),-PI*.5)
	b.box(Vector3(.0,2.15,.104),Vector3(3.82,1.84,.08),Kit.TIMBER,Color("#366766"))
	b.box(Vector3(.0,2.16,.149),Vector3(3.59,1.63,.052),Kit.PLASTER,PLASTER)
	b.sign_text(self,Vector3(.0,2.69,.181),"РАСПОРЯДОК ДНЯ",.218,P.GREEN)
	b.sign_text(self,Vector3(.0,2.18,.181),"08.00    Проверка\n  13.00    Обед   ",.136,P.COAL)
	b.sign_text(self,Vector3(.0,1.654,.181),"17.00    Финал кубка",.142,P.RED)
	b.frame(Vector3(-2.5,.0,9.),PI)
	b.sign_text(self,Vector3(.0,2.79,.11),"ЗАРЯДКА   •   КАЖДЫЙ ДЕНЬ",.245,Color("#876957"))
	for x:float in [-.87,.87]:
		b.rod(Vector3(x,.37,.16),Vector3(x,2.30,.16),.039,BLUE,Kit.METAL)
	for row in 7:
		b.rod(Vector3(-.87,.57+.25*row,.16),Vector3(.87,.57+.25*row,.16),.034,BLUE,Kit.METAL)


func _seal(b:Kit) -> void:
	b.frame(Vector3(ARCH,.0,-9.13))
	for side:int in [-1,1]:
		b.box(Vector3(side*1.793,1.974,.0),Vector3(.428,3.973,.79),Kit.BRICK,Color("#daac94"))
		b.box(Vector3(side*1.793,3.932,.0),Vector3(.532,.157,.898),Kit.PLASTER,WASH)
		var door:=P.child(self,"Gate",Vector3(ARCH+side*1.58,.0,-9.107))
		_doors.append(door)
		var gate:=Kit.new()
		gate.box(Vector3(-side*.788,1.623,.0),Vector3(1.572,3.219,.122),Kit.METAL,BLUE)
		for edge:float in [.112,1.442]:
			gate.box(Vector3(-edge*side,1.632,.073),Vector3(.09,3.21,.055),Kit.METAL,BLUE.lightened(.19))
		for k in 3:
			var y:=.18+1.42*k
			gate.box(Vector3(-.793*side,y,.098),Vector3(1.572,.121,.047),Kit.METAL,BLUE.darkened(.24))
			for j in 6:
				gate.oval(Vector3(-(.105+j*.27)*side,y,.128),Vector3(.024,.024,.013),P.BRASS,Kit.METAL,5)
			if k<2:
				var start:=Vector3(-side*(.137 if k==0 else 1.407),y,.093)
				gate.beam(start,start+Vector3(-1.232*side*(1-k*2),1.42,.0),.099,BLUE.darkened(.16),.043,Kit.METAL)
		gate.box(Vector3(-side*1.448,1.378,.142),Vector3(.052,.29,.108),Kit.METAL,P.IRON)
		gate.finish(door,paint)
	b.box(Vector3(.0,3.56,.0),Vector3(3.422,.582,.486),Kit.PLASTER,Color("#ccaf8b"))
	b.box(Vector3(.0,3.563,.275),Vector3(3.115,.458,.113),Kit.TIMBER,GREEN)
	b.sign_text(self,Vector3(.0,3.563,.34),"ПРОХОДНАЯ",.218,P.PALE)
	b.box(Vector3(.0,3.973,.0),Vector3(4.127,.161,.962),Kit.METAL,P.IRON)


func _tower(b:Kit,at:Vector3) -> void:
	b.frame(at,.21)
	b.box(Vector3(.0,2.452,.0),Vector3(1.737,4.93,1.737),Kit.TIMBER,Color("#995f3e"))
	b.box(Vector3(.0,4.995,.0),Vector3(3.027,.197,3.027),Kit.TIMBER,Color("#693e2a"))
	b.box(Vector3(.0,5.533,.0),Vector3(2.41,.895,2.41),Kit.TIMBER,Color("#9f7249"))
	b.box(Vector3(.0,6.412,.0),Vector3(2.288,.876,2.288),Kit.METAL,Color("#41627a"))
	var top:=Vector3(0.,7.666,0.)
	for i in 4:
		b.frame(at,.21+i*PI*.5)
		b.box(Vector3(.0,5.984,1.181),Vector3(2.476,.078,.2),Kit.TIMBER,P.PLANK)
		for j in 3:
			b.box(Vector3((j-1)*1.149,6.411,1.156),Vector3(.095,.953,.094),Kit.TIMBER,P.PLANK)
		b.box(Vector3(.0,6.848,1.329),Vector3(3.145,.114,.551),Kit.TIMBER,P.PLANK)
		b.quad(Vector3(-1.61,6.852,1.61),Vector3(1.61,6.852,1.61),top,top,Vector3(.0,1.58,.79),Kit.METAL,Vector2.ONE,Color("#376e6b"))
	b.rod(top,top+Vector3.UP*1.175,.028,P.IRON,Kit.METAL)


func _beyond(b:Kit) -> void:
	b.frame(Vector3.ZERO)
	b.box(Vector3(.0,-.194,-.0),Vector3(176.,.339,128.),15,Color.WHITE)
	b.box(Vector3(.0,-.011,-15.),Vector3(87.,.028,5.),25,Color.WHITE)
	for j in range(-4,5):
		b.box(Vector3(j*3.,.005,-15.),Vector3(1.5,.008,.107),Kit.SOLID,P.PALE)
	for side:int in 4:
		var r:=side*PI*.5
		for k in 5:
			var p:=Basis(Vector3.UP,r)*Vector3(11.6*(k-2),.0,-24.-_rng.randf_range(.0,4.3))
			b.frame(p,r)
			var floors:=int(_rng.randi_range(2,5))
			var height:=floors*3.1+.4
			var tint:Color=[PLASTER,Color("#86a6a1"),Color("#d68762"),Color("#ecb97a")][(k+side)%4]
			b.box(Vector3(.0,height*.5,.0),Vector3(10.81,height,7.),Kit.PLASTER,tint)
			b.box(Vector3(.0,height,.0),Vector3(11.21,.431,7.58),12,Color.WHITE)
			b.box(Vector3(.0,.39,3.52),Vector3(10.86,.819,.32),Kit.PLASTER,P.PLANK)
			for i:int in floors:
				for n in 4:
					b.panel((n-1.5)*2.546,.97+i*3.115,3.523,1.435,1.94,Kit.FLAT,Color.WHITE,1,.47)
	for side:int in [-1,1]:
		b.frame(Vector3(ARCH+side*2.58,.0,-13.78))
		b.lamp_post(Vector3.ZERO,side)
		b.flower_box(Vector3(.0,.0,1.08),2.,P.PALE,P.RED)


func _window(b:Kit,x:float,y:float) -> void:
	b.box(Vector3(x,y+.8,.081),Vector3(1.689,1.936,.196),Kit.PLASTER,Color("#ba7147"))
	b.panel(x,y,.189,1.373,1.555,Kit.FLAT,Color.WHITE,1,.35)
	for edge in [-1,1]:
		b.box(Vector3(x+.748*edge,y+.758,.228),Vector3(.126,1.72,.18),Kit.PLASTER,PLASTER)
	var arch:=Vector3(x,y+1.457,.16)
	for n in 12:
		var angle:=n*PI/12.
		var next:=(n+1)*PI/12.
		var a:=arch+Vector3(cos(angle)*.765,sin(angle)*.369,.0)
		var d:=arch+Vector3(cos(next)*.765,sin(next)*.369,.0)
		b.beam(a,d,.12,PLASTER,.181,Kit.PLASTER)
		b.quad(a,d,arch,arch,Vector3.BACK,Kit.SOLID,Vector2.ONE,P.IRON)
	for row in 4:
		var dx:=(row-1.5)*.31
		b.box(Vector3(x+dx,y+.832,.284),Vector3(.032,1.73,.047),Kit.METAL,GREEN)
	for dy in [.095,.884,1.472]:
		b.box(Vector3(x,y+dy,.281),Vector3(1.363,.049,.062),Kit.METAL,GREEN)
	b.box(Vector3(x,y-.071,.177),Vector3(1.952,.172,.568),Kit.PLASTER,P.PALE)


func _kitchen(b:Kit) -> void:
	b.frame(Vector3(-9.157,.0,-.457),PI*.5)
	b.box(Vector3(.0,4.283,-1.673),Vector3(9.127,3.796,3.331),Kit.PLASTER,OCHRE)
	for side:int in [-1,1]:
		b.box(Vector3(3.342*side,1.191,-1.673),Vector3(2.442,2.421,3.331),Kit.PLASTER,OCHRE)
	b.box(Vector3(.0,.32,.041),Vector3(9.159,.673,.139),Kit.PLASTER,Color("#a8775a"))
	b.box(Vector3(.0,3.147,.061),Vector3(9.197,.196,.274),Kit.PLASTER,PLASTER)
	b.box(Vector3(.0,6.223,-1.28),Vector3(9.796,.284,4.05),12,Color("#c3af96"))
	for side:int in [-1,1]:
		_window(b,3.394*side,1.032)
		b.flower_box(Vector3(3.39*side,1.067,.231),1.282,P.GREEN,P.RED)
		for x in [1.16,3.39]:
			_window(b,side*x,3.711)
		b.rod(Vector3(4.362*side,.09,.206),Vector3(side*4.362,6.092,.206),.089,GREEN,Kit.METAL,10)
		for row:int in 5:
			b.box(Vector3(4.364*side,.52+row*1.31,.142),Vector3(.264,.056,.32),Kit.METAL,P.IRON)
		for step in 4:
			b.box(Vector3(4.422*side,3.986+step*.52,.044),Vector3(.28,.474,.136),Kit.PLASTER,PLASTER)
	b.box(Vector3(.0,1.485,-1.644),Vector3(4.365,2.584,.161),Kit.TIMBER,Color("#514333"))
	for x in [-1.17,.0,1.17]:
		b.panel(x,.93,-1.548,1.087,1.362,Kit.SHOP,Color("#d2b59a"),1,.21)
		b.box(Vector3(x,1.317,-1.359),Vector3(1.157,.051,.341),Kit.TIMBER,P.PLANK)
		P.mug(b,Vector3(x,1.344,-1.344),P.PALE)
	b.box(Vector3(.0,.423,.221),Vector3(4.527,.858,.548),Kit.TIMBER,GREEN)
	for i:int in 24:
		var tint:=GREEN.lightened(.027*(i%5))
		b.box(Vector3((i-11.5)*.186,.432,.509),Vector3(.174,.832,.035),Kit.TIMBER,tint)
	b.box(Vector3(.0,.917,.32),Vector3(4.591,.111,.704),Kit.TIMBER,PLASTER)
	b.box(Vector3(.0,.835,.649),Vector3(4.591,.136,.045),Kit.METAL,P.IRON)
	b.box(Vector3(.0,2.51,.259),Vector3(3.971,.512,.217),Kit.TIMBER,GREEN)
	b.sign_text(self,Vector3(.0,2.514,.377),"СТОЛОВАЯ    № 12",.243,P.PALE)
	b.canopy(Vector3(.0,3.111,.11),5.032,1.13,GREEN,.296)
	for side:int in [-1,1]:
		b.rod(Vector3(side*2.315,.704,.409),Vector3(side*2.315,2.931,.968),.026,P.IRON,Kit.METAL)
	P.pan(b,Vector3(-.109,.976,.372))
	P.pan(b,Vector3(-.964,.976,.35),P.ENAMEL,false)
	P.steam(self,b.world(Vector3(-.109,1.344,.372)),true)
	P.serving(b,Vector3(1.701,.989,.409),.771,.443)
	for j in 11:
		var position_x:=1.416+.181*(j%4)
		P.bread(b,Vector3(position_x,1.009+.063*floori(j/4.),.359+.054*((j*3)%4)))
	for i in 5:
		P.bowl(b,Vector3(-1.838,.977+.044*i,.312),P.ENAMEL,i==4)
	b.box(Vector3(-2.107,1.767,.281),Vector3(.653,.808,.092),Kit.TIMBER,PLASTER)
	b.box(Vector3(-2.107,1.767,.335),Vector3(.59,.747,.031),Kit.PLASTER,P.IRON)
	b.sign_text(self,Vector3(-2.113,1.771,.356)," ЩИ\n ХЛЕБ\nЧАЙ",.098,P.PALE)
	b.frame(Vector3(12.1,.0,4.714),-PI*.5)
	for s in [-1,1]:
		b.box(Vector3(3.26*s,3.15,-2.626),Vector3(6.438,6.284,4.323),Kit.BRICK,Color("#c4a889"))
		for i in 3:
			b.panel(s*(1.21+2.03*i),4.16,-.421,1.358,1.736,Kit.FLAT,Color.WHITE,1,.46)
	b.box(Vector3(.0,6.27,-2.496),Vector3(13.29,.271,4.802),4,Color("#b8c7ce"))


func _furniture(b:Kit) -> void:
	for i in Plan.DESKS.size():
		b.frame(Plan.xyz(Plan.DESKS[i]),PI if i==1 else .0)
		P.picnic(b)
		P.mug(b,Vector3(-.863,.823,-.132),P.ENAMEL)
		P.mug(b,Vector3(.917,.823,-.21),P.PALE)
		P.spoon(b,Vector3(.62,.831,.224),Vector3(.514,.833,.064))
		b.rod(Vector3(-.506,.816,.051),Vector3(-.506,.845,.051),.168,P.PALE,Kit.METAL,12,.187)
		for x in range(-1,2):
			P.bread(b,Vector3(-.531+x*.066,.846+.006*(x+1),.009+.108*(x&1)))
		var stand:=Vector3(-.933,.816,.216)
		b.box(stand+Vector3.UP*.012,Vector3(.162,.027,.09),Kit.TIMBER,P.PLANK)
		b.box(stand+Vector3.UP*.133,Vector3(.196,.226,.031),Kit.TIMBER,GREEN)
		b.sign_text(self,stand+Vector3(.0,.137,.018),str(i+1),.145,P.PALE)
	b.frame(Plan.xyz(Plan.STAND))
	_desk(b,2.073,.755)
	P.paper(b,Vector3(-.552,.827,.048),.491,.326)
	P.paper(b,Vector3(-.489,.84,.038),.464,.302)
	P.mug(b,Vector3(.935,.822,-.177),P.STEEL)
	b.box(Vector3(.931,.908,.091),Vector3(.106,.168,.243),Kit.TIMBER,P.RED)
	b.sign_text(self,Vector3(.931,.905,.221),"ДЕЛА",.022,P.PALE)
	b.frame(Plan.xyz(Plan.POST),PI)
	_desk(b,1.767,.697)
	for i in 5:
		P.paper(b,Vector3(-.403,.819+i*.016,.056),.362,.238)
	P.mug(b,Vector3(.561,.821,.149),P.ENAMEL)
	b.frame(Vector3(-10.28,.0,6.08))
	b.rod(Vector3.ZERO,Vector3.UP*1.38,.063,P.GREEN)
	b.box(Vector3(.0,1.512,.0),Vector3(.718,.783,.495),Kit.METAL,BLUE)
	b.box(Vector3(.0,1.646,.253),Vector3(.517,.061,.032),Kit.METAL,P.COAL)
	b.sign_text(self,Vector3(.0,1.421,.26),"ПОЧТА",.098,P.PALE)
	b.frame(Plan.xyz(Plan.BAR),PI)
	_desk(b,2.694,1.025)
	for x in [-.578,.64]:
		P.pan(b,Vector3(x,.824,.029),P.GREEN if x>.0 else P.STEEL,false)
	P.mug(b,Vector3(.058,.821,.337),P.RED)
	P.mug(b,Vector3(.051,.821,-.295),P.PALE)
	b.frame(Vector3(1.94,.0,8.03),PI)
	b.bench(Vector3.ZERO,2.52,false)
	b.frame(Vector3(11.21,.0,-.227),-PI*.5)
	b.box(Vector3(.0,1.926,.0),Vector3(2.282,1.524,.13),Kit.TIMBER,P.PLANK)
	b.box(Vector3(.0,1.94,.069),Vector3(2.149,1.388,.052),Kit.TIMBER,P.GREEN)
	for s in [-1,1]:
		b.box(Vector3(s*.873,.675,.0),Vector3(.111,1.35,.117),Kit.TIMBER,P.PLANK)
	b.sign_text(self,Vector3(.0,2.385,.103),"КУБОК ДВОРА",.163,P.PALE)
	b.sign_text(self,Vector3(.0,1.916,.103),"Шайба     11\nКлавиша     9\nЗуев        ?",.119,P.PALE)
	b.frame(Plan.xyz(Plan.TABLE))
	b.box(Vector3(.0,.741,.0),Vector3(1.532,.054,2.74),Kit.TIMBER,Color("#277c75"))
	for s in [-1,1]:
		b.box(Vector3(.75*s,.769,.0),Vector3(.029,.004,2.74),Kit.SOLID,P.PALE)
		b.box(Vector3(.0,.769,1.35*s),Vector3(1.49,.004,.029),Kit.SOLID,P.PALE)
		b.box(Vector3(.721*s,.666,.0),Vector3(.071,.107,2.627),Kit.METAL,P.IRON)
		b.rod(Vector3(.814*s,.704,.0),Vector3(.814*s,.966,.0),.019,P.IRON,Kit.METAL)
		for z in [-.81,.81]:
			b.box(Vector3(.613*s,.372,z),Vector3(.078,.747,.078),Kit.METAL,P.IRON)
			b.beam(Vector3(.613*s,.274,z),Vector3(.613*s,.703,z*.42),.041,P.IRON)
	b.box(Vector3(.0,.769,.0),Vector3(.014,.004,2.72),Kit.SOLID,P.PALE)
	b.box(Vector3(.0,.947,.0),Vector3(1.647,.026,.02),Kit.SOLID,P.PALE)
	for i in 44:
		b.box(Vector3((i-21.5)*.037,.857,.0),Vector3(.005,.151,.005),Kit.SOLID,P.IRON)
	for i in 7:
		b.box(Vector3(.0,.787+i*.021,.0),Vector3(1.632,.005,.005),Kit.SOLID,P.IRON)


func _desk(b:Kit,w:float,d:float) -> void:
	for x in [-1,1]:
		for z in [-1,1]:
			b.box(Vector3(x*(w-.22)*.5,.397,z*(d-.22)*.5),Vector3(.092,.794,.092),Kit.TIMBER,P.PLANK.darkened(.226))
		b.box(Vector3(.0,.681,x*(d*.5-.066)),Vector3(w-.096,.146,.061),Kit.TIMBER,P.PLANK)
	b.box(Vector3(.0,.774,.0),Vector3(w,.078,d),Kit.TIMBER,Color("#bb7943"))
	for i in 4:
		b.box(Vector3(.0,.795,(i-1.5)*d*.25),Vector3(w+.021,.041,d*.25-.01),Kit.TIMBER,Color("#b17749").lightened(i*.026))


func _laundry(b:Kit) -> void:
	b.frame(Plan.xyz(Plan.CLOTH))
	for s:int in [-1,1]:
		b.rod(Vector3.RIGHT*2.357*s,Vector3(2.357*s,2.58,.0),.047,P.GREEN,Kit.METAL)
		b.oval(Vector3(2.357*s,2.588,.0),Vector3(.069,.077,.069),P.BRASS,Kit.METAL,8)
	for y in [2.26,1.376]:
		b.rod(Vector3(-2.36,y,0.),Vector3(2.36,y,0.),.012,P.PALE,Kit.SOLID,6)
		for i in 4:
			for s:int in [-1,1]:
				b.box(Vector3((i-1.5)*.983+.094*s,y-.015,.015),Vector3(.034,.11,.046),Kit.TIMBER,OCHRE)
	b.frame(Vector3(-8.11,.0,-8.33))
	for x in [-2.66,2.66]:
		b.rod(Vector3.RIGHT*x,Vector3(x,2.85,.0),.038,P.GREEN,Kit.METAL)
	b.beam(Vector3(-2.66,2.7,.0),Vector3(2.66,2.7,.0),.024,P.PALE)
	for i in 6:
		for side:int in [-1,1]:
			b.box(Vector3((i-2.5)*.832+.298*side,2.7,.017),Vector3(.041,.132,.062),Kit.TIMBER,OCHRE)
	b.flush_draw(self,paint,"ClothesLines")
	cloth.shader=preload("cotton.gdshader")
	cloth.set_shader_parameter("sway",.14 if _quiet else 1.)
	for i in 6:
		var shade:Color=[P.PALE,Color("#f9eee3"),Color("#83b4c1"),P.PALE,Color("#d4dadd"),Color("#edd9bc")][i]
		_towel(b,Vector3((i-2.5)*.832,2.7,.0),.731,1.15+.269*(i%3),shade,i%2)
	b.frame(Vector3(.0,.0,8.6),PI)
	for i in 6:
		_towel(b,Vector3((i-2.5)*1.012+7.796,2.918,-.137),.862,1.037+.148*(i%3),P.PALE if i%3 else Color("#de9179"),i%2)
	b.flush_draw(self,cloth,"Linen",false)
	b.frame(Vector3.ZERO)


func _towel(b:Kit,p:Vector3,w:float,h:float,tint:Color,style:int) -> void:
	for row in 5:
		for i in 9:
			var a:=p+Vector3((i/9.-.5)*w,-row*h/5.,.028*sin(i*1.71))
			var c:=p+Vector3(((i+1)/9.-.5)*w,-row*h/5.,.028*sin((i+1)*1.71))
			var drop:=Vector3.DOWN*h*.2
			b.quad(a,c,c+drop,a+drop,Vector3.BACK,style,Vector2.ONE,tint)
			b.uv[-4]=Vector2(i/9.,1.-row*.2)
			b.uv[-3]=Vector2((i+1)/9.,1.-row*.2)
			b.uv[-2]=Vector2((i+1)/9.,1.-(row+1)*.2)
			b.uv[-1]=Vector2(i/9.,1.-(row+1)*.2)


func _grounding(b:Kit) -> void:
	var material:=ShaderMaterial.new()
	material.shader=P.CONTACT
	b.frame(Vector3.ZERO)
	for p:Vector2 in Plan.DESKS:
		P.soft(b,Plan.xyz(p,.009),3.77,3.07,.43)
		for side:int in [-1,1]:
			for edge:int in [-1,1]:
				P.soft(b,Plan.xyz(p,.012)+Vector3(.87*side,.0,.61*edge),.509,.45,.57)
	for tree:Vector2 in Plan.BIRCH:
		P.soft(b,Plan.xyz(tree,.01),3.72,3.045,.40)
		P.soft(b,Plan.xyz(tree,.018),1.32,1.25,.49)
	P.soft(b,Plan.xyz(Plan.BAR,.01),4.37,2.53,.52)
	P.soft(b,Plan.xyz(Plan.TABLE,.01),2.94,4.02,.35)
	P.soft(b,Plan.xyz(Plan.STAND,.01),3.26,2.17,.46)
	P.soft(b,Plan.xyz(Plan.POST,.01),2.94,2.17,.46)
	P.soft(b,Vector3(-9.64,.012,-.377),3.723,10.911,.47)
	for s in [-1,1]:
		P.soft(b,Vector3(s*12.11,.013,.0),2.81,39.,.354)
		P.soft(b,Vector3(.0,.013,s*9.05),46.,3.163,.383)
	b.flush_draw(self,material,"Contact",false)


func _trees(b:Kit) -> void:
	var leafs:=[Color("#e89b2e"),Color("#f5c453"),Color("#eb822d"),Color("#96a247"),Color("#fdcc78"),Color("#b99735")]
	for index:int in Plan.BIRCH.size():
		var origin:=Plan.xyz(Plan.BIRCH[index])
		b.frame(origin,.77*index)
		var top:=Vector3(.31,7.+index*.292,-.13)
		b.rod(Vector3(.0,-.14,.0),top,.237,Color("#ece1cc"),Kit.PLASTER,11,.064,false)
		for i in 31:
			var h:=_rng.randf_range(.025,.945)
			var angle:=_rng.randf_range(.0,TAU)
			var r:=lerpf(.243,.068,h)
			var a:=Vector3(cos(angle),.0,sin(angle))
			var tangent:=Vector3(-a.z,.0,a.x)
			var p:=top*h+a*r*.896
			b.rod(p-tangent*r*.49,p+tangent*r*.46,.012+_rng.randf()*.026,Color("#51473d"),Kit.TIMBER,5,.012)
		for i in 13:
			var angle:=i*2.39
			var a:=Vector3(cos(angle),.0,sin(angle))
			var start:=top*(.313+.051*i)
			var joint:=start+Vector3.UP*.692+a*(.76-.019*i)
			var reach:=joint+a*(1.766-.069*i)+Vector3.UP*(.516+.413*_rng.randf())
			b.rod(start,joint,.093-.003*i,Color("#c9baa2"),Kit.TIMBER,7,.067)
			b.rod(joint,reach,.064,Color("#62493c"),Kit.TIMBER,7,.021)
			for side:int in [-1,1]:
				var tip:=joint.lerp(reach,.78)+Vector3(-a.z,.0,a.x)*side*.562+Vector3.UP*.41
				b.rod(joint,tip,.029,Color("#62493c"),Kit.TIMBER,5,.009)
				var tint:Color=leafs[(i+side+index+1)%leafs.size()]
				b.oval(tip+Vector3.UP*.34,Vector3(1.28,.809,1.006),tint.darkened(.161),Kit.FOLIAGE,6)
				for k in 17:
					var ray:=Vector3(_rng.randf_range(-1.,1.),_rng.randf_range(-1.,1.),_rng.randf_range(-1.,1.)).normalized()
					var leaf:=tip+Vector3.UP*.23+ray*Vector3(1.116,.729,.876)
					var colour:Color=leafs[_rng.randi_range(0,leafs.size()-1)]
					b.oval(leaf,Vector3(.234,.226,.241)*_rng.randf_range(.67,1.74),colour,Kit.FOLIAGE,5)
				for k in 7:
					var x:=_rng.randf_range(-1.11,1.11)
					var z:=_rng.randf_range(-.94,.94)
					var p:=tip+Vector3(x,-.172,z)
					var above:=p
					for j in 5:
						var q:=above+Vector3(.086*sin(j),-.173,.064*cos(j))
						b.beam(above,q,.01,P.PLANK)
						var axis:=Vector3(.057*cos(k),.044,.061*sin(k))
						var side_leaf:=Vector3(-axis.z,.0,axis.x)
						b.quad(q+axis,q+side_leaf,q-axis,q-side_leaf,Vector3.UP,Kit.FOLIAGE,Vector2.ONE,leafs[(j+k)%leafs.size()])
						above=q
		for k in 6:
			var angle:=k*1.05
			var a:=Vector3(cos(angle),.0,sin(angle))
			b.rod(Vector3.UP*.17,a*.612,.148,Color("#79634c"),Kit.TIMBER,6,.036)
	b.flush_draw(self,paint,"AutumnBirches")
	b.frame(Vector3.ZERO)
	for i in 723:
		var tree:Vector2=Plan.BIRCH[i%3]
		var at:=tree+Vector2.from_angle(_rng.randf_range(.0,TAU))*_rng.randf_range(.41,8.49)
		if not Plan.ROOM.has_point(at):
			continue
		var p:=Plan.xyz(at,.009+_rng.randf_range(.0,.008))
		var span:=Vector3(cos(i*1.63),.0,sin(i*1.63))*_rng.randf_range(.046,.105)
		var cross:=Vector3(-span.z,.0,span.x)*.53
		b.quad(p-span,p-cross,p+span+Vector3.UP*.017,p+cross,Vector3.UP,Kit.FOLIAGE,Vector2.ONE,leafs[i%leafs.size()])
	b.flush_draw(self,paint,"LeafLitter",false)
	for s:int in 4:
		for j in 4:
			var radial:=s*PI*.5
			b.frame(Basis(Vector3.UP,radial)*Vector3(6.9*(j-1.5),.0,-17.4))
			b.rod(Vector3.ZERO,Vector3.UP*6.23,.224,P.PLANK,Kit.TIMBER,6,.08)
			for k in 19:
				var a:=k*2.443
				var p:=Vector3(1.684*cos(a),4.29+k*.173,1.844*sin(a))
				var tone:Color=leafs[(k+j+s)%leafs.size()]
				b.oval(p,Vector3(1.88,1.53,1.912),tone.darkened(.238),Kit.FOLIAGE,6)
	b.flush_draw(self,paint,"BeyondBirchLane",false)


func advance(seconds:float,evening:float,opening:float) -> void:
	paint.set_shader_parameter("night",lerpf(.187,.572,evening))
	paint.set_shader_parameter("wet",.126)
	cloth.set_shader_parameter("time",seconds)
	for i:int in _doors.size():
		_doors[i].rotation.y=(1. if i==0 else -1.)*opening*1.57



func _people_of_brod(b:Kit) -> void:
	# Hand-painted schedule, faded sunbursts and song sheets pinned where
	# their owners spend time. Their colours recur in the playable objects.
	b.frame(Vector3(8.137,.0,-8.954))
	b.box(Vector3(.0,1.823,.0),Vector3(3.765,1.76,.108),Kit.TIMBER,Color("#514132"))
	b.box(Vector3(.0,1.826,.068),Vector3(3.63,1.637,.053),Kit.TIMBER,Color("#805b44"))
	b.sign_text(self,Vector3(0.,2.442,.101),"ПРИЁМ РОДНЫХ   •   СРЕДА",.144,PLASTER)
	for i in 6:
		var x:=(i-2.5)*.536
		var y:=1.782+.063*sin(i)
		var paper:=Color("#ead7af").lightened(.063*(i%3))
		b.box(Vector3(x,y,.109),Vector3(.463,.842,.009),Kit.SOLID,paper)
		for line in 8:
			var w:=.082 if (line+i)%3==0 else .125
			b.box(Vector3(x-.158+w,1.516+line*.063+.063*sin(i),.121),Vector3(w*2.,.023,.012),Kit.SOLID,Color("#a68765"))
		b.oval(Vector3(x,y+.38,.12),Vector3.ONE*.026,P.RED,Kit.METAL,6)
	b.frame(Vector3(7.894,.0,8.961),PI)
	b.box(Vector3(.0,1.864,.041),Vector3(4.911,2.33,.062),Kit.PLASTER,Color("#95674f"))
	b.box(Vector3(.0,1.861,.078),Vector3(4.781,2.213,.03),Kit.PLASTER,Color("#537d77"))
	b.rod(Vector3(-1.12,1.856,.114),Vector3(-1.12,1.856,.125),.836,Color("#cd7244"),Kit.PLASTER,22)
	for j in 10:
		var angle:=TAU*j/10.
		var ray:=Vector3(cos(angle),sin(angle),.0)
		var p:=Vector3(-1.12,1.856,.131)
		b.beam(p+ray*.617,p+ray*.778,.037,PLASTER)
	for j in 5:
		b.beam(Vector3(-1.812,1.613+j*.097,.149),Vector3(-.481,1.613+j*.097,.149),.011,P.PALE)
	for j in 4:
		var p:=Vector3(-1.602+.304*j,1.722+.114*sin(j*1.41),.166)
		b.oval(p,Vector3(.081,.048,.013),P.COAL)
		b.beam(p+Vector3.RIGHT*.06,p+Vector3(.06,.354,.0),.026,P.COAL)
	b.sign_text(self,Vector3(.833,2.23,.113),"ВЕЧЕРОМ",.276,PLASTER)
	b.sign_text(self,Vector3(.842,1.755,.113),"КОНЦЕРТ",.298,PLASTER)
	b.sign_text(self,Vector3(.849,1.291,.113),"ВИТЯ   И   ЛОЖКИ",.147,P.PALE)
	b.frame(Vector3(12.,.0,5.476),-PI*.5)
	for row in 3:
		var x:=(row-1)*2.131
		b.box(Vector3(x,2.363,.119),Vector3(1.338,1.291,.109),Kit.TIMBER,GREEN)
		b.panel(x,1.791,.182,1.214,1.136,Kit.FLAT,Color("#b3ccdc"),1,.114)
		b.box(Vector3(x,1.719,.181),Vector3(1.489,.114,.313),Kit.PLASTER,PLASTER)
		b.flower_box(Vector3(x,1.78,.236),1.058,P.GREEN,Color("#e88750"))
	b.frame(Vector3(12.,.0,-.126),-PI*.5)
	b.box(Vector3(.0,3.21,.037),Vector3(3.317,.115,.486),Kit.TIMBER,P.PLANK)
	for i in 3:
		var x:=(i-1)*.931
		var h:=.259+.033*i
		b.rod(Vector3(x,3.273,.071),Vector3(x,3.319,.071),.089,P.PLANK,Kit.TIMBER,10)
		b.rod(Vector3(x,3.319,.071),Vector3(x,3.397,.071),.038,P.SUN,Kit.METAL,10)
		b.rod(Vector3(x,3.395,.071),Vector3(x,3.253+h,.071),.045,P.SUN,Kit.METAL,10,.119)
	for p in [[Vector3(10.513,.0,-8.918),.0],[Vector3(11.922,.0,2.172),-PI*.5],[Vector3(-5.23,.0,-8.922),.0],[Vector3(-5.381,.0,8.953),PI]]:
		b.frame(p[0],p[1])
		for i in 10:
			var point:=Vector3((i-4.5)*.097,3.802,.156)
			for k in (_rng.randi_range(6,22)):
				var q:=point+Vector3(.079*sin(k*1.381+i),-.101,.021*sin(k*1.611))
				b.beam(point,q,.011,Color("#405339"))
				var side:=1 if (k+i)%2==1 else -1
				var tint:=Color("#617934").lightened(.146*_rng.randf())
				b.oval(q+Vector3(.051*side,-.01,.0),Vector3(.121,.091,.052),tint,Kit.FOLIAGE,5)
				point=q

