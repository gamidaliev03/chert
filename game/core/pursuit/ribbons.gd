extends RefCounted
## Road and sidewalks share sample vertices, including both independent
## decks through the split. Patches follow the grade without depth bias.
const A:=preload("atelier.gd")
const Kit:=A.Kit
const Road:=A.Road
const Block:=preload("res://world/brod/block_mesh.gd")
const WALK:=.174
const CROSSINGS:=[21.,102.,169.,252.,332.,753.,822.,916.,989.,1074.,1129.]
const FAR_AWAY:=Vector3(-300.,-80.,250.)
const EDGE:=Color("#e3d2b7")
const SLATE:=Color("#385465")
const SALMON:=Color("#d45738")
var surface:=ShaderMaterial.new()
var store:A
var road:Road


func build(stock:A,sun:Vector3) -> void:
	store=stock
	road=stock.road
	surface.shader=preload("rain.gdshader")
	surface.set_shader_parameter("surfaces",A.Finish.SURFACES)
	surface.set_shader_parameter("fronts",A.Finish.FRONTS)
	surface.set_shader_parameter("sun_dir",sun)
	for i in range(-1,ceili(Road.END/float(A.BLOCK))):
		var start:=maxi(Road.START,i*A.BLOCK)
		var end:=mini(Road.END,(i+1)*A.BLOCK)
		if start>=end:
			continue
		var parent:=store.group(start,A.FACADE)
		var b:=Block.new()
		var walk:=Block.new()
		for s in range(start,end):
			var t:=float(s+1)
			for side:int in [-1,1]:
				_half(b,s,t,side)
				_sidewalk(walk,s,t,side,false)
				if s>=Road.CHOICE and s<Road.MERGE:
					_sidewalk(walk,s,t,side,true)
		b.flush_draw(parent,surface,"RainSlick",false)
		b.finish(parent,surface)
		walk.flush_draw(parent,store.paint,"Pavement",false)
		walk.finish(parent,store.paint)
		_fittings(start,end)


func _half(b:Block,s:float,t:float,side:int) -> void:
	var w:=road.width(s)
	var m:=road.median(s)
	var w2:=road.width(t)
	var m2:=road.median(t)
	var a:=side*m
	var z:=side*m2
	var slices:=5 if _pool_near(s) else 2
	for k in slices:
		var fraction:=(k+1.)/slices
		var l:=lerpf(m,w,fraction)*side
		var r:=lerpf(m2,w2,fraction)*side
		var p0:=road.pos(s,a)
		var p1:=road.pos(s,l)
		var p2:=road.pos(t,r)
		var p3:=road.pos(t,z)
		var normal:=(p1-p0).cross(p3-p0)*side
		b.quad(p0,p1,p2,p3,normal,0,Vector2.ONE,Color.WHITE)
		var last:=b.vertices.size()-4
		for j in 4:
			var x:float=[a,l,r,z][j]
			var sample:=s if j<2 else t
			b.uv[last+j]=Vector2(x,sample)
			b.uv2[last+j]=Vector2(w,m) if j<2 else Vector2(w2,m2)
			b.colors[last+j]=Color(_damp(sample,x) if slices>2 else .0,_crossing(sample),.0)
		a=l
		z=r


func _pool_near(s:float) -> bool:
	for spot:Array in Road.PUDDLES:
		if absf(s-spot[0])<spot[2]+3.:
			return true
	return false


func _damp(s:float,x:float) -> float:
	var depth:=.0
	for spot:Array in Road.PUDDLES:
		if absf(s-spot[0])>spot[2]+2.:
			continue
		var dist:=Vector2((s-spot[0])/(spot[2]+.813),(x-spot[1])/(spot[3]+.719)).length()
		depth=maxf(depth,1.-smoothstep(.33,1.,dist))
	return depth


func _crossing(s:float) -> float:
	for center:float in CROSSINGS:
		if absf(center-s)<2.5:
			return 1.
	return .0


func _sidewalk(b:Block,s:float,t:float,side:int,inner:bool) -> void:
	var dir:float=-side if inner else side
	var ea:=road.median(s) if inner else road.width(s)
	var eb:=road.median(t) if inner else road.width(t)
	var depth:=minf(ea,.98) if inner else 5.2 if s>=404. and s<703. else 20.8
	var depth_b:=minf(eb,.98) if inner else depth
	var a:=road.pos(s,side*ea)
	var z:=road.pos(t,side*eb)
	var normal:=Road.to3(Road.right(road.heading((s+t)*.5)))*dir
	var ra:=Road.to3(Road.right(road.heading(s)))*dir
	var rz:=Road.to3(Road.right(road.heading(t)))*dir
	var p:=a+Vector3.UP*WALK
	var q:=z+Vector3.UP*WALK
	var pa:=p+ra*depth
	var pz:=q+rz*depth_b
	var half_span:=Vector2(maxf(.1,depth*.49),.41)
	var tint:=EDGE if posmod(floori(s*.5),2)==0 else SLATE
	if s>420. and s<681. and side>0:
		tint=A.GOLD if posmod(floori(s*.5),2)==0 else A.PETROL
	b.quad(a-Vector3.UP*.12,p,q,z-Vector3.UP*.12,-normal,Kit.SOLID,Vector2.ONE,tint)
	b.quad(p,pa,pz,q,Vector3.UP,15,half_span,Color("#ffead4"))
	var curb_a:=p+Vector3.UP*.006
	var curb_b:=q+Vector3.UP*.006
	b.quad(curb_a,curb_a+ra*minf(depth,.235),curb_b+rz*minf(depth_b,.235),curb_b,
			Vector3.UP,Kit.SOLID,Vector2.ONE,tint)
	# Cap exposed decks down to the water. The bridge retains daylight below.
	var lift:=(s>=452. and s<636. and side>0)
	var floor_a:=pa-Vector3.UP*(.57 if lift else pa.y+2.7)
	var floor_z:=pz-Vector3.UP*(.57 if lift else pz.y+2.7)
	b.quad(pa,floor_a,floor_z,pz,normal,Kit.PLASTER,Vector2(.32,.6),SLATE if lift else EDGE)
	if lift:
		b.quad(floor_a,p+Vector3.DOWN*.57,q+Vector3.DOWN*.57,floor_z,Vector3.DOWN,Kit.SOLID,Vector2.ONE,SLATE)
		b.quad(a+Vector3.DOWN*.396,a,z,z+Vector3.DOWN*.396,-normal,Kit.SOLID,Vector2.ONE,SLATE)


func _fittings(start:int,end:int) -> void:
	var b:=Kit.new()
	var parent:=store.group(start,A.LOCAL)
	for s in range(start,end):
		for side:int in [-1,1]:
			var island:=s>=425 and s<=669
			var quay:=s>=394 and s<=709
			if island and s%3==0:
				_post(b,s,s+3,side,true)
			if quay and s%3==0:
				_post(b,s,s+3,side,false)
			if not quay and s%6==0 and _crossing(s)==.0:
				var x:=side*(road.width(s)+.43)
				b.frame(road.pos(s,x,WALK),-road.heading(s))
				b.rod(Vector3.DOWN*.04,Vector3.UP*.69,.078,A.INK,Kit.METAL,7,.063)
				b.rod(Vector3.UP*.501,Vector3.UP*.58,.07,A.GOLD,Kit.SOLID,8)
				b.oval(Vector3.UP*.69,Vector3.ONE*.074,A.INK,Kit.METAL)
			if s%11==0:
				var x:=side*(road.width(s)-.148)
				b.frame(road.pos(s,x,.01),-road.heading(s))
				b.rotation*=Basis(Vector3.RIGHT,road.pitch(s,x))
				b.box(Vector3.ZERO,Vector3(.24,.016,.656),Kit.METAL,A.INK)
				for j in 8:
					b.box(Vector3(.0,.012,(j-3.5)*.081),Vector3(.226,.012,.026),Kit.METAL,SLATE)
	b.finish(parent,store.paint)


func _post(b:Kit,s:float,t:float,side:int,inner:bool) -> void:
	var edge:=road.median(s)-.226 if inner else road.width(s)+.334
	var end:=road.median(t)-.226 if inner else road.width(t)+.334
	if edge<.21 or end<.21:
		return
	b.frame(Vector3.ZERO)
	var from:=road.pos(s,side*edge,WALK)
	var to:=road.pos(t,side*end,WALK)
	var color:=A.PETROL if side>0 else A.INK
	b.box(from+Vector3.UP*.45,Vector3(.109,.924,.11),Kit.METAL,color)
	b.beam(from+Vector3.UP*.806,to+Vector3.UP*.806,.103,color)
	b.beam(from+Vector3.UP*.48,to+Vector3.UP*.48,.071,SLATE)
	b.beam(from+Vector3.UP*.125,to+Vector3.UP*.125,.093,color)
	b.box(from+Vector3.UP*.89,Vector3.ONE*.142,Kit.BULB,A.GOLD)


func advance(race,flash:float,leader:Vector3=Vector3.INF,stop:float=.0) -> void:
	for i in race.police.size():
		var car=race.police[i]
		var p:=FAR_AWAY if car.asleep or stop>.2 else road.pos(car.s,car.x)
		surface.set_shader_parameter(["patrol_a","patrol_b","patrol_c"][i],p)
	surface.set_shader_parameter("leader",leader if leader.is_finite() else road.pos(race.hero.s,race.hero.x))
	surface.set_shader_parameter("beam",Vector2(sin(race.hero.yaw),-cos(race.hero.yaw)))
	surface.set_shader_parameter("flash",flash)
	surface.set_shader_parameter("stopping",1. if race.hero.braking or stop>.0 else .0)
	surface.set_shader_parameter("boost",minf(1.,race.hero.burn*6.)*(1.-stop))

