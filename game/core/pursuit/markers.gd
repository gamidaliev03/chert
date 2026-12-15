extends RefCounted
## Gameplay silhouettes are intentionally simpler than shop signs:
## split signs, rhythm chevrons on the outside of bends and ticket arches.
const Race:=preload("race.gd")
const A:=preload("atelier.gd")
const Kit:=A.Kit
const Walk:=preload("ribbons.gd")
const Road:=A.Road
const NIGHT:=Color("#143549")
const YELLOW:=Color("#ffb735")
const MILK:=Color("#fff4d8")
const TEAL:=Color("#0b8381")
const RED:=Color("#d6402e")
const BLUE:=Color("#3069aa")
const CURVES:=[[69.,1],[161.,-1],[246.,1],[312.,1],[436.,-1],[516.,-1],
	[720.,1],[778.,1],[851.,-1],[964.,1],[1063.,-1]]
var stock:A
var road:Road
var _obstacles:Array[MeshInstance3D]=[]


func build(store:A) -> void:
	stock=store
	road=store.road
	for i in range(1,4):
		_gate(i)
	_fork()
	_curves()
	_hazards()


func _gate(i:int) -> void:
	var s:float=Road.CHECKS[i]
	var parent:=stock.group(s,A.FACADE)
	var b:=Kit.new()
	b.frame(road.pos(s),-road.heading(s))
	var x:=road.width(s)+.847
	var tint:=TEAL if i<3 else RED
	for side:int in [-1,1]:
		b.box(Vector3(x*side,3.7,.0),Vector3(.763,7.461,.828),Kit.METAL,NIGHT)
		b.box(Vector3(x*side,3.6,.449),Vector3(.62,7.19,.128),Kit.SOLID,tint)
		b.box(Vector3(x*side,.56,.0),Vector3(.941,1.24,1.071),Kit.PLASTER,MILK)
		b.box(Vector3(x*side,7.334,.0),Vector3(.943,1.113,1.163),Kit.METAL,YELLOW)
		b.box(Vector3(x*side,7.337,.606),Vector3(.729,.866,.118),Kit.SOLID,NIGHT)
		stock.text(parent,b,Vector3(x*side,7.328,.693),str(i),.694,MILK,.0,111.)
		for j in 6:
			b.box(Vector3(x*side,1.725+j*.793,.529),Vector3(.362,.398,.058),Kit.BULB,
					YELLOW if j%2==0 else MILK)
		b.beam(Vector3(x*side,5.529,.0),Vector3((x-1.747)*side,7.311,.0),.315,YELLOW)
		b.box(Vector3((x-.481)*side,3.877,.0),Vector3(.109,5.117,.291),Kit.BULB,YELLOW)
	b.box(Vector3(.0,7.289,.0),Vector3(x*2.,1.209,.746),Kit.METAL,NIGHT)
	b.box(Vector3(.0,7.248,.395),Vector3(x*2.-1.,1.074,.111),Kit.SOLID,tint)
	b.box(Vector3(.0,6.656,.011),Vector3(x*2.,.157,.9),Kit.METAL,YELLOW)
	b.box(Vector3(.0,7.863,.011),Vector3(x*2.,.123,.91),Kit.SOLID,MILK)
	for j in range(-13,14):
		b.box(Vector3(j*.651,6.573,.219),Vector3(.281,.139,.32),Kit.BULB,MILK)
	for side:int in [-1,1]:
		for j in 7:
			for row in 2:
				var x0:=(x-1.016-j*.482)*side
				b.box(Vector3(x0,7.013+row*.473,.461),Vector3(.493,.483,.031),
						Kit.SOLID,NIGHT if (j+row)%2 else MILK)
	var caption:String=["","ДВА БЕРЕГА","К РЫНКУ","САДОВЫЙ РЫНОК"][i]
	stock.text(parent,b,Vector3(.0,7.276,.564),caption,.726,MILK,.0,121.,3)
	b.finish(parent,stock.paint)


func _fork() -> void:
	var s:=395.
	var parent:=stock.group(s,A.FACADE)
	var b:=Kit.new()
	b.frame(road.pos(s),-road.heading(s))
	var width:=road.width(s)+1.411
	for side:int in [-1,1]:
		var edge:=side*width
		b.rod(Vector3(edge,.0,.0),Vector3(edge,8.384,.0),.154,NIGHT,Kit.METAL,9,.112)
		b.rod(Vector3(edge,.0,.0),Vector3(edge,.838,.0),.281,TEAL,Kit.METAL,9,.191)
		b.beam(Vector3(edge,5.931,.0),Vector3(edge*.778,8.119,.0),.114,NIGHT)
		var x:=5.124*side
		var color:=BLUE if side>0 else TEAL
		b.box(Vector3(x,7.543,.0),Vector3(8.635,2.426,.246),Kit.METAL,NIGHT)
		b.box(Vector3(x,7.543,.146),Vector3(8.499,2.279,.084),Kit.SOLID,MILK)
		b.box(Vector3(x,7.543,.219),Vector3(8.337,2.123,.077),Kit.SOLID,color)
		var caption:="МОСТ" if side>0 else "ПРИЧАЛ"
		stock.text(parent,b,Vector3(x-side*.762,7.674,.281),caption,.921,MILK,.0,121.)
		b.box(Vector3(x-side*.748,6.874,.302),Vector3(4.738,.086,.052),Kit.SOLID,YELLOW)
		var tip:=Vector3(x+side*3.696,7.59,.33)
		b.beam(tip-Vector3.RIGHT*side*1.695,tip,.223,MILK)
		for dir:int in [-1,1]:
			b.beam(tip-Vector3(side*.78,dir*.655,.0),tip,.185,MILK)
	b.box(Vector3(.0,8.147,-.221),Vector3(width*2.,.236,.258),Kit.METAL,NIGHT)
	b.box(Vector3(.0,6.989,-.221),Vector3(width*2.,.176,.26),Kit.METAL,NIGHT)
	b.frame(road.pos(431.),-road.heading(431.))
	b.rod(Vector3.ZERO,Vector3.UP*2.671,.069,NIGHT,Kit.METAL,8)
	b.rod(Vector3(.0,2.34,.221),Vector3(.0,2.34,.36),.825,YELLOW,Kit.METAL,16)
	b.rod(Vector3(.0,2.34,.36),Vector3(.0,2.34,.412),.731,NIGHT,Kit.METAL,16)
	for side:int in [-1,1]:
		var tip:=Vector3(side*.564,2.34,.469)
		for dy in [-.351,.351]:
			b.beam(tip-Vector3(side*.36,dy,.0),tip,.117,MILK)
	b.finish(parent,stock.paint)


func _curves() -> void:
	var b:=Kit.new()
	for bend:Array in CURVES:
		var dir:int=bend[1]
		for j in 3:
			var s:float=bend[0]+j*5.8
			var x:float=-dir*(road.width(s)+.425)
			b.frame(road.pos(s,x,Walk.WALK),-road.heading(s)+dir*.283)
			var p:=Vector3(.0,1.454,.0)
			b.rod(Vector3.DOWN*.174,p,.069,NIGHT,Kit.METAL,6)
			b.box(p,Vector3(1.152,1.118,.157),Kit.METAL,MILK)
			b.box(p+Vector3.BACK*.089,Vector3(1.041,1.031,.067),Kit.SOLID,NIGHT)
			for side:int in [-1,1]:
				b.beam(p+Vector3(-.244*dir,.381*side,.147),p+Vector3(.269*dir,.0,.147),.162,YELLOW)
			b.oval(p+Vector3(.0,.655,.0),Vector3.ONE*.099,YELLOW,Kit.BULB)
		b.flush_draw(stock.group(bend[0],A.LOCAL),stock.paint,"Direction")
	b.finish(stock.host,stock.paint)


func _hazards() -> void:
	for i in 2:
		var b:=Kit.new()
		if i==0:
			b.box(Vector3(.0,.055,.0),Vector3(.744,.111,.744),Kit.METAL,NIGHT)
			b.rod(Vector3.UP*.098,Vector3.UP*.976,.317,A.VERMILION,Kit.SOLID,11,.063)
			b.rod(Vector3.UP*.374,Vector3.UP*.559,.248,MILK,Kit.BULB,11,.188)
			b.rod(Vector3.UP*.702,Vector3.UP*.837,.151,MILK,Kit.SOLID,11,.112)
			b.rod(Vector3.UP*.913,Vector3.UP*.968,.114,A.VERMILION,Kit.SOLID,11,.108)
		else:
			var wood:=Color("#c48645")
			b.box(Vector3(.0,.246,.0),Vector3(1.167,.495,.962),Kit.TIMBER,wood)
			for j in 3:
				b.box(Vector3(.0,.107+j*.179,.0),Vector3(1.201,.119,1.051),Kit.TIMBER,wood.lightened(.17))
			for j in 9:
				var p:=Vector3((j%3-1)*.318,.557+.091*sin(j*5.3),(j/3-1)*.269)
				b.oval(p,Vector3(.182,.177,.166),[RED,A.GOLD,A.VERMILION][j%3],Kit.BLOOM,8)
				b.oval(p+Vector3(.056,.164,.0),Vector3(.079,.026,.06),A.LEAF,Kit.FOLIAGE)
			for side:int in [-1,1]:
				b.box(Vector3(.0,.298,.549*side),Vector3(.501,.283,.036),Kit.SOLID,NIGHT)
				for dir:int in [-1,1]:
					b.beam(Vector3(-.108,.298+dir*.094,.584*side),Vector3(.122,.298,.584*side),.059,YELLOW)
		stock.publish("Hazard%d"%i,b)
	for item:Array in Race.BOXES:
		var s:float=item[0]
		var x:float=item[1]
		var mesh:=MeshInstance3D.new()
		mesh.name="Cone" if item[2]==0 else "Crate"
		mesh.mesh=stock.meshes["Hazard%d"%item[2]]
		mesh.position=road.pos(s,x)
		mesh.basis=Basis(Vector3.UP,-road.heading(s))*Basis(Vector3.RIGHT,road.pitch(s,x))
		if x>0.:
			mesh.rotate_object_local(Vector3.UP,PI)
		stock.group(s,A.LOCAL).add_child(mesh)
		_obstacles.push_back(mesh)


func sync(bits:int) -> void:
	for i in _obstacles.size():
		_obstacles[i].visible=(bits&(1<<i))==0

