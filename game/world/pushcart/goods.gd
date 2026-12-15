extends RefCounted

## A single surface per prop. None of the decorative planks or rivets create
## collision bodies. The simulation uses the course's canonical cross-sections.
const Cart:=preload("res://sim/cart_load.gd")
const Course:=preload("res://sim/cart_course.gd")
const Kit:=preload("res://world/brod/urban_mesh.gd")
const Finishes:=preload("res://world/brod/finishes.gd")
const GOLD:=Color("#ffb330")
const YELLOW:=Color("#fff173")
const LEMON:=Color("#fffad8")
const TOMATO:=Color("#e83a2e")
const DARK:=Color("#273446")
const INK:=Color("#08384c")
const TEAL:=Color("#00888c")
const TURBO:=Color("#24ebce")
const WALNUT:=Color("#66382e")
const SUGAR:=Color("#d59951")
const SPLINTER:=Color("#ffdf9d")
const NAIL:=Color("#464353")
var finish:=Finishes.frontage()
var bright:=ShaderMaterial.new()
var fruits:Array[Mesh]=[]
var stack:Dictionary={}
var token:Mesh
var scraps:Array[Mesh]=[]
var splash:=ShaderMaterial.new()


func _init() -> void:
	bright.shader=preload("res://world/pushcart/coupon.gdshader")
	splash.shader=preload("res://world/pushcart/puddle.gdshader")
	for i:int in Cart.RADIUS.size():
		fruits.append(_fruit(i))
	token=_coin()
	for index:int in 5:
		var k:=Kit.new()
		var size:=Vector3(.08,.127,.25+.185*(index%3))
		k.box(Vector3.ZERO,size,Kit.TIMBER,[SUGAR,TOMATO,WALNUT,GOLD,LEMON][index])
		scraps.append(_mesh(k,finish))


func _mesh(b:Kit,mat:Material) -> ArrayMesh:
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=b.vertices
	a[Mesh.ARRAY_NORMAL]=b.normals
	a[Mesh.ARRAY_COLOR]=b.colors
	a[Mesh.ARRAY_TEX_UV]=b.uv
	a[Mesh.ARRAY_TEX_UV2]=b.uv2
	a[Mesh.ARRAY_INDEX]=b.indices
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	m.surface_set_material(0,mat)
	b.body.free()
	return m


func _fruit(index:int) -> Mesh:
	var shader:=ShaderMaterial.new()
	shader.shader=preload("res://world/pushcart/harvest.gdshader")
	shader.set_shader_parameter("kind",index)
	var model:=SphereMesh.new()
	model.radial_segments=18
	model.rings=10
	model.radius=Cart.RADIUS[index]
	model.height=model.radius*2.
	model.material=shader
	return model


func _coin() -> Mesh:
	# Ridged edges, shallow recess and a struck raised rouble on both faces.
	var b:=Kit.new()
	b.rod(Vector3.FORWARD*.061,Vector3.BACK*.061,.368,Color("#f4851b"),Kit.METAL,28)
	for i:int in 28:
		var angle:=TAU*i/28.
		var rim:=Vector3(cos(angle),sin(angle),.0)*.37
		b.rod(rim+Vector3.FORWARD*.049,rim+Vector3.BACK*.049,.009,GOLD,Kit.SOLID,4)
	for side:float in [1.,-1.]:
		b.frame(Vector3.ZERO,.0 if side==1. else PI)
		b.rod(Vector3.BACK*.055,Vector3.BACK*.073,.365,YELLOW,Kit.METAL,28,.35)
		b.rod(Vector3.BACK*.073,Vector3.BACK*.078,.304,GOLD,Kit.SOLID,28)
		var tip:=Vector3(-.075,.19,.097)
		var mid:=Vector3(-.075,.0,.097)
		var turn:=Vector3(.046,.093,.097)
		b.beam(tip,Vector3(-.075,-.207,.097),.053,LEMON)
		b.beam(tip,Vector3(.06,.19,.097),.054,LEMON)
		b.beam(mid,Vector3(.061,.0,.097),.053,LEMON)
		b.beam(Vector3(-.163,-.088,.097),Vector3(.122,-.088,.097),.043,LEMON)
		for j:int in 9:
			var a:=PI*j/9.
			var c:=PI*(j+1)/9.
			b.beam(turn+Vector3(sin(a),cos(a),0)*.095,turn+Vector3(sin(c),cos(c),0)*.095,.053,LEMON)
	return _mesh(b,bright)


func crates(width:float) -> Mesh:
	if not stack.has(width):
		var n:=maxi(1,roundi(width/.953))
		var w:=width/n
		var b:=Kit.new()
		for i in n:
			var x:=(-width+w)*.5+w*i
			b.frame(Vector3(x,.0,.009*float(i%2)))
			var stripe:=TOMATO if i%3!=2 else Color("#de4429")
			b.box(Vector3(.0,.317,.0),Vector3(w-.051,.604,.767),Kit.TIMBER,WALNUT)
			for j in 4:
				b.box(Vector3(0,.112+j*.155,0),Vector3(w-.036,.127,.813),Kit.TIMBER,SUGAR if j%2 else Color("#b87241"))
			b.box(Vector3(.0,.645,.0),Vector3(w-.025,.077,.84),Kit.TIMBER,SPLINTER)
			for side:float in [-1.,1.]:
				var edge:=side*(w*.5-.103)
				b.box(Vector3(edge,.35,.0),Vector3(.117,.666,.888),Kit.TIMBER,WALNUT)
				for y:float in [.088,.588]:
					b.rod(Vector3(edge,y,.441),Vector3(edge,y,.458),.024,NAIL,Kit.METAL,6)
				b.beam(Vector3(side*(w*.5-.189),.061,.453),Vector3(-side*(w*.5-.189),.603,.453),.079,SPLINTER)
			b.box(Vector3(.0,.663,.0),Vector3(w-.026,.056,.312),Kit.SOLID,stripe)
			b.box(Vector3(.0,.48,.495),Vector3(w-.077,.247,.06),Kit.SOLID,stripe)
			for j in 3:
				var a:float=(j-1)*(w-.1)/3.
				b.beam(Vector3(a-.077,.375,.531),Vector3(a+.077,.585,.531),.076,LEMON,.032)
		stack[width]=_mesh(b,finish)
	return stack[width]


func ramp(road:Course,item:Dictionary) -> Mesh:
	var b:=Kit.new()
	var edge:float=Course.HALF_WIDTH-.085
	var n:=18
	for j in n:
		var t:=float(j)/n
		var far:=float(j+1)/n
		var d:float=item.s-Course.LIP+Course.LIP*t
		var e:float=item.s-Course.LIP+Course.LIP*far
		var low:float=item.y*Course.rise_curve(t)+.018
		var high:float=item.y*Course.rise_curve(far)+.018
		var a:=road.pos(d,item.x-edge,low)
		var c:=road.pos(d,item.x+edge,low)
		var h:=road.pos(e,item.x+edge,high)
		var f:=road.pos(e,item.x-edge,high)
		var norm:Vector3=(c-a).cross(f-a).normalized()
		b.quad(a,c,h,f,norm,Kit.TIMBER,Vector2(1.,.21),Color("#ae4526") if j%2 else Color("#bc512d"))
		for side:float in [-1.,1.]:
			var leading:=a if side<0. else c
			var trailing:=f if side<0. else h
			var near:=road.pos(d,item.x+side*edge,.015)
			var back:=road.pos(e,item.x+side*edge,.015)
			var light:Color=GOLD if floori(j/2.)%2==0 else LEMON
			b.quad(near,leading,trailing,back,road.frame(d).x*side,Kit.METAL,Vector2(.2,1.),INK)
			b.beam(leading,trailing,.117,light,.08)
		if j==n-1:
			b.quad(f,h,road.pos(e,item.x+edge),road.pos(e,item.x-edge),-road.frame(d).z,Kit.TIMBER,Vector2.ONE,WALNUT)
			b.beam(f,h,.08,GOLD)
		if j%5 in [1,2,3]:
			for side:float in [-1.,1.]:
				var off:float=1.18*(1.-((j%5)-1)/3.)*side
				var other:=off-side*1.18/3.
				var delta:=.18
				var col:Color=LEMON if j%5!=1 else GOLD
				b.quad(road.pos(d,item.x+off-delta,low+.019),road.pos(d,item.x+off+delta,low+.019),road.pos(e,item.x+other+delta,high+.019),road.pos(e,item.x+other-delta,high+.019),norm,Kit.BULB,Vector2.ONE,col)
	return _mesh(b,finish)


func pad(road:Course,item:Dictionary) -> Mesh:
	var b:=Kit.new()
	var a:float=item.s-1.58
	var half:float=item.w*.5
	for i in 6:
		var start:=a+i*.527
		var end:=start+.527
		var normal:=road.frame(start).y
		for pair:Array in [[-half,half,.019,INK],[-half+.079,half-.079,.023,TEAL]]:
			var x1:float=item.x+pair[0]
			var x2:float=item.x+pair[1]
			b.quad(road.pos(start,x1,pair[2]),road.pos(start,x2,pair[2]),road.pos(end,x2,pair[2]),road.pos(end,x1,pair[2]),normal,Kit.SOLID,Vector2.ONE,pair[3])
		for side:float in [-1.,1.]:
			var outer:float=item.x+side*(half-.144)
			b.beam(road.pos(start,outer,.041),road.pos(end,outer,.041),.075,TURBO,.047,Kit.BULB)
			if i%2==0:
				var home:=start+.146
				var gap:=.337
				var edge:float=item.x+side*(half-.29)
				b.quad(road.pos(home,edge,.047),road.pos(home+gap,edge,.047),road.pos(home+gap+.415,item.x,.047),road.pos(home+.415,item.x,.047),normal,Kit.BULB,Vector2.ONE,LEMON)
	return _mesh(b,bright)


func puddle(road:Course,item:Dictionary) -> Mesh:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(splash)
	for row in 8:
		for column in 4:
			for off:Vector2 in [Vector2.ZERO,Vector2.UP,Vector2(1,-1),Vector2.ZERO,Vector2(1,-1),Vector2.RIGHT]:
				var z:float=(row-off.y)/8.
				var x:float=(column+off.x)/4.
				var at:float=item.s+(z-.5)*5.82
				surface.set_uv(Vector2(x,z))
				surface.set_normal(road.frame(at).y)
				surface.add_vertex(road.pos(at,item.x+(x-.5)*item.w*1.28,.044))
	return surface.commit()

