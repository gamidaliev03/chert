extends RefCounted

## Local port in metres, centred on the finish line. Positive Z faces the
## approaching cart. The ferry's vehicle deck matches the final apron.
const Kit := preload("res://world/brod/urban_mesh.gd")
const Stock := preload("res://world/hill/stock.gd")
const Side := preload("res://world/hill/causeway.gd")
const HULL := Color("#173d53")
const GLASS := Color("#28516a")
const WHITE := Color("#f6ede2")
const SKY := Color("#aac5c5")
const RED := Color("#d44c3d")
const TURQUOISE := Color("#0e8c89")
const STEEL := Color("#3c4652")
const YELLOW := Color("#f8a43c")
const DARK := Color("#283438")
const BROWN := Color("#6a4734")
var _stock:Stock
var _world:Node3D
var _ship:Node3D
var _beacon:Node3D
var _elapsed := .0
var _water := .0
var _moving: Array[Node3D] = []
var _course: Array[Vector3] = []


func build(stock:Stock) -> void:
	_stock = stock
	_world = Node3D.new()
	_world.name = "FerryTerminal"
	_world.position = stock.road.center(stock.road.length)
	_world.position.y = Side.SEA_LEVEL
	stock.parent.add_child(_world)
	_water = stock.road.center(stock.road.length).y-Side.SEA_LEVEL
	_jetty()
	_ferry()
	_rocks()
	_flottilla()
	_beacon_tower()
	if stock.road.id==2:
		_yard()


func _jetty() -> void:
	var b := Kit.new()
	b.box(Vector3(.0,.32,-39.73),Vector3(22.703,3.603,.578),Kit.BRICK,Color("#d9c4ae"))
	b.box(Vector3(.0,2.077,-39.877),Vector3(22.806,.304,.421),Kit.PLASTER,WHITE)
	for side:int in [-1,1]:
		b.frame(Vector3.ZERO)
		var x := side*11.223
		for i in 17:
			var p := Vector3(x,_water+.131,-39.44+i*4.17)
			b.rod(p-Vector3.UP*3.321,p+Vector3.UP*.894,.138,STEEL,Kit.METAL,8)
			b.rod(p+Vector3.UP*.764,p+Vector3.UP*.827,.141,YELLOW,Kit.METAL,8)
			if i<16:
				for h:float in [.365,.776]:
					var mid := p+Vector3.UP*(h-.22)+Vector3.BACK*2.085
					b.beam(p+Vector3.UP*h,mid,.059,BROWN)
					b.beam(mid,p+Vector3.UP*h+Vector3.BACK*4.17,.059,BROWN)
		for i in 5:
			var at := Vector3(side*(5.988+i*1.238),_water,-39.339)
			b.rod(at,at+Vector3.UP*.439,.162,DARK,Kit.METAL)
			b.rod(at+Vector3.UP*.427,at+Vector3.UP*.497,.208,YELLOW,Kit.METAL)
	if _stock.road.id!=2:
		for i in 14:
			var p := Vector3((i-6.5)*1.46,_water,-39.567)
			b.rod(p,p+Vector3.UP*1.027,.061,STEEL,Kit.METAL,6)
		for h:float in [.45,.974]:
			b.beam(Vector3(-10.142,h+_water,-39.577),Vector3(10.142,h+_water,-39.577),.081,STEEL)
	else:
		# Shallow gangway from the quay onto the car deck.
		b.box(Vector3(.0,_water-.021,-41.411),Vector3(10.681,.214,3.436),Kit.METAL,SKY)
		for i in 8:
			b.box(Vector3(.0,_water+.095,-39.892-i*.442),Vector3(10.686,.054,.089),Kit.METAL,STEEL)
	b.finish(_world,_stock.paint)


func _ferry() -> void:
	_ship = Node3D.new()
	_ship.name = "BrodFerry"
	if _stock.road.id==2:
		_ship.position = Vector3(.0,.0,-62.817)
	elif _stock.road.id==0:
		_ship.position = Vector3(-53.,.0,-47.)
		_ship.rotation.y = 1.036
	else:
		_ship.position = Vector3(55.,.0,-43.)
		_ship.rotation.y = -1.214
	_world.add_child(_ship)
	var b := Kit.new()
	var outlines := [Vector2(6.02,20.41),Vector2(8.143,16.79),Vector2(8.143,-15.724),Vector2(6.984,-19.687)]
	for side:int in [-1,1]:
		var stern := Vector3(.0,_water,-19.687)
		for i in range(1,outlines.size()):
			var a:Vector2 = outlines[i-1]
			var c:Vector2 = outlines[i]
			var start := Vector3(side*a.x,_water,a.y)
			var end := Vector3(side*c.x,_water,c.y)
			var normal := Vector3(side,.0,(a.x-c.x)/(a.y-c.y))
			b.quad(start,end,end-Vector3.UP*3.003,start-Vector3.UP*3.003,normal,Kit.METAL,Vector2.ONE,HULL)
			b.quad(start,end,Vector3(.0,_water,c.y),Vector3(.0,_water,a.y),Vector3.UP,Kit.METAL,Vector2.ONE,Color("#749999"))
			b.beam(start-Vector3.UP*.273,end-Vector3.UP*.273,.233,RED,.201,Kit.METAL)
			b.beam(start,end,.143,WHITE,.155,Kit.METAL)
		b.beam(stern,Vector3(side*6.984,_water,-19.687),.127,WHITE)
		var x := side*6.818
		b.box(Vector3(x,3.939,.0),Vector3(2.235,3.812,32.084),Kit.METAL,WHITE)
		b.box(Vector3(side*7.965,4.27,.0),Vector3(.079,1.294,30.324),Kit.METAL,GLASS)
		for i in 17:
			var p := Vector3(side*8.067,4.262,(i-8.)*1.821)
			b.box(p,Vector3(.143,1.452,.166),Kit.METAL,WHITE)
			b.rod(p-Vector3.UP*1.126,p-Vector3.UP*1.892,.066,STEEL,Kit.METAL,6)
		for i in 6:
			var p := Vector3(side*6.115,_water,(i-2.5)*5.23)
			b.rod(p,p+Vector3.UP*4.187,.201,WHITE,Kit.METAL)
		var bow := Vector3(x,4.064,16.12)
		b.box(bow,Vector3(1.722,1.263,.159),Kit.METAL,GLASS)
		b.box(bow+Vector3.UP*1.061,Vector3(.461,.346,.245),Kit.BULB,Stock.CREAM)
		for i in 7:
			var p := Vector3(side*8.03,1.384,(i-3.)*4.166)
			b.rod(p,p+Vector3(side*.371,.0,.0),.666,DARK,Kit.METAL,12)
			b.rod(p+Vector3(side*.296,.0,.0),p+Vector3(side*.388,.0,.0),.352,HULL,Kit.METAL,12)
		_raft(b,Vector3(x,6.967,-7.183))
		_raft(b,Vector3(x,6.967,.581))
	b.box(Vector3(.0,.302,20.327),Vector3(12.09,3.53,.184),Kit.METAL,HULL)
	# Name, bridge and upper promenade.
	b.box(Vector3(.0,6.064,.0),Vector3(16.229,.426,32.841),Kit.METAL,WHITE)
	b.box(Vector3(.0,6.014,16.454),Vector3(15.984,.746,.106),Kit.METAL,TURQUOISE)
	b.sign_text(_ship,Vector3(.0,6.012,16.527),"С О Л Н Е Ч Н Ы Й    Б Р О Д",.367,WHITE,.0,2).visibility_range_end = 143.
	b.box(Vector3(.0,7.039,8.66),Vector3(12.431,1.83,9.745),Kit.METAL,WHITE)
	b.box(Vector3(.0,8.357,8.639),Vector3(13.276,1.357,10.375),Kit.METAL,GLASS)
	for i in 12:
		var x := (i-5.5)*1.175
		b.box(Vector3(x,8.356,13.843),Vector3(.118,1.407,.142),Kit.METAL,WHITE)
		b.box(Vector3(x,6.812,13.611),Vector3(.084,.966,.08),Kit.METAL,WHITE)
	b.box(Vector3(.0,9.127,8.618),Vector3(13.993,.267,10.977),Kit.METAL,WHITE)
	for h:float in [6.688,7.209]:
		b.beam(Vector3(-7.884,h,13.673),Vector3(7.884,h,13.673),.071,WHITE)
	for side:int in [-1,1]:
		for i in 8:
			b.box(Vector3(side*6.654,8.362,3.708+i*1.417),Vector3(.143,1.417,.126),Kit.METAL,WHITE)
		for h:float in [6.714,7.209]:
			b.beam(Vector3(side*7.884,h,-15.45),Vector3(side*7.884,h,13.674),.075,WHITE)
		for i in 16:
			b.beam(Vector3(side*7.884,6.157,-15.469+i*1.933),Vector3(side*7.884,7.214,-15.469+i*1.933),.069,WHITE)
		b.rod(Vector3(side*3.1,6.12,-5.71),Vector3(side*3.1,10.314,-6.923),1.106,RED,Kit.METAL,12)
		b.rod(Vector3(side*3.1,10.299,-6.923),Vector3(side*3.1,11.084,-7.134),1.086,HULL,Kit.METAL,12)
		b.rod(Vector3(side*5.604,9.289,12.71),Vector3(side*5.604,10.105,12.71),.088,DARK)
		b.oval(Vector3(side*5.604,10.102,12.71),Vector3.ONE*.224,RED if side<0 else TURQUOISE,Kit.BULB)
	_mast(b,Vector3(.0,9.228,9.883))
	b.finish(_ship,_stock.paint)


func _mast(b:Kit,base:Vector3) -> void:
	b.rod(base,base+Vector3.UP*5.097,.157,WHITE,Kit.METAL,8,.054)
	for i in 3:
		var p := base+Vector3.UP*(1.451+i*1.217)
		var reach := Vector3.RIGHT*(2.374-.488*i)
		b.beam(p-reach,p+reach,.124,WHITE)
		for side:int in [-1,1]:
			b.rod(p+reach*side,p+reach*side+Vector3.UP*.763,.055,STEEL)
			b.oval(p+reach*side+Vector3.UP*.774,Vector3.ONE*.125,Stock.CREAM,Kit.BULB)
	b.oval(base+Vector3.UP*5.184,Vector3.ONE*.19,Stock.RED,Kit.BULB)


func _raft(b:Kit,p:Vector3) -> void:
	b.oval(p,Vector3(.94,.526,2.63),Color("#ff7431"),Kit.SOLID,12)
	for i in 3:
		b.oval(p+Vector3(.0,.0,(i-1)*1.186),Vector3(.966,.571,.156),WHITE,Kit.SOLID,8)


func _rocks() -> void:
	var b := Kit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 71823
	for side:int in [-1,1]:
		for i in 48:
			var base := Vector3(side*(66.+i*.811),-1.,-136.+i*6.376)
			if i>6 and i<28:
				continue
			var p := base+Vector3(rng.randf_range(-2.6,2.6),.0,rng.randf_range(-3.,3.))
			b.oval(p,Vector3(6.4,rng.randf_range(1.99,4.043),8.1),Color("#796960"),Kit.TRACK)
	b.finish(_world,_stock.paint)


func _flottilla() -> void:
	var yacht := Kit.new()
	yacht.oval(Vector3(.0,.397,.0),Vector3(1.663,.992,5.217),WHITE,Kit.SOLID,10)
	yacht.oval(Vector3(.0,.289,.0),Vector3(1.685,.58,5.246),TURQUOISE,Kit.METAL,10)
	yacht.box(Vector3(.0,1.312,-.18),Vector3(2.137,.643,3.844),Kit.METAL,GLASS)
	yacht.box(Vector3(.0,1.702,-.18),Vector3(2.462,.121,4.162),Kit.SOLID,WHITE)
	yacht.rod(Vector3.UP*1.428,Vector3.UP*9.468,.072,DARK,Kit.METAL)
	for side:int in [-1,1]:
		var a := Vector3(.0,2.168,.135*side)
		var c := Vector3(.0,2.416,3.986*side)
		var d := Vector3(.0,9.07-1.458*(1+side),.113*side)
		var tint := WHITE if side<0 else Color("#fbce78")
		for hand:int in [-1,1]:
			yacht.quad(a,c,d,d,Vector3.RIGHT*hand,Kit.SOLID,Vector2.ONE,tint)
	_stock.register("Regatta",yacht)
	var course := _stock.road
	for i in 15:
		var side := -1. if i%2==0 else 1.
		var x := side*(46.+24.*absf(sin(i+2.)))
		var p := Vector3(x,.0,-118.+i*4.462)
		if i>=6:
			p = Vector3(-86.-i*5.568,.0,31.*(i-5))
		var yacht_node := Node3D.new()
		yacht_node.name = "Sail%d" % i
		_world.add_child(yacht_node)
		var draw := MeshInstance3D.new()
		draw.mesh = _stock._meshes.Regatta
		draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		yacht_node.add_child(draw)
		yacht_node.position = p
		yacht_node.rotation.y = 1.423*side
		yacht_node.scale = Vector3.ONE*(.921+.291*(i%4))
		_course.append(p)
		_moving.append(yacht_node)
	for i in 7:
		var x := 28.+16.87*i
		var s := course.length
		var base := course.pos(s,x)
		base.y = Side.SEA_LEVEL
		base.z -= 106.1
		var basis := Basis(Vector3.UP,-1.1+i*.53)
		_stock.stamp("Regatta",Transform3D(basis,base),s,Stock.FAR)


func _beacon_tower() -> void:
	var b := Kit.new()
	var x := -43.71 if _stock.road.id!=0 else 45.361
	b.frame(Vector3(x,.0,-21.17))
	b.oval(Vector3(.0,-1.37,.0),Vector3(14.82,5.81,13.14),Color("#78604d"),Kit.TRACK,12)
	for i in 18:
		var p := Vector3(cos(i*2.646)*11.,.346+cos(i)*.72,sin(i*2.646)*10.)
		b.oval(p,Vector3(2.67,1.74+.45*sin(i),3.641),Color("#947c64"),Kit.TRACK)
	b.rod(Vector3.UP*1.11,Vector3.UP*4.182,6.712,Color("#c08a63"),Kit.BRICK,18,5.683)
	for i in 6:
		var y := 4.139+i*3.362
		var w := 4.027-.267*i
		b.rod(Vector3.UP*y,Vector3.UP*(y+3.385),w,RED if i%2 else WHITE,Kit.PLASTER,16,w-.267)
		var tangent := Vector3(cos(i*1.499),.0,sin(i*1.499))
		var p := tangent*(w-.115)+Vector3.UP*(y+1.719)
		b.rod(p,p+tangent*.139,.584,WHITE,Kit.METAL,12)
		b.rod(p+tangent*.13,p+tangent*.167,.429,GLASS,Kit.METAL,12)
	var base := Vector3.UP*24.187
	b.rod(base,base+Vector3.UP*.647,2.738,WHITE,Kit.METAL,18,3.475)
	b.rod(base+Vector3.UP*.625,base+Vector3.UP*.991,3.497,HULL,Kit.METAL,18)
	b.rod(base+Vector3.UP*.993,base+Vector3.UP*3.471,1.999,Color("#ffdb78"),Kit.BULB,14)
	b.rod(base+Vector3.UP*3.468,base+Vector3.UP*3.828,2.952,HULL,Kit.METAL,16)
	b.rod(base+Vector3.UP*3.824,base+Vector3.UP*5.755,2.894,RED,Kit.METAL,16,.13)
	b.rod(base+Vector3.UP*5.69,base+Vector3.UP*7.063,.117,Stock.GOLD,Kit.METAL)
	for i in 16:
		var ray := Vector3(cos(i*PI*.125),.0,sin(i*PI*.125))
		var next := Vector3(cos((i+1)*PI*.125),.0,sin((i+1)*PI*.125))
		b.beam(base+ray*2.006+Vector3.UP*.91,base+ray*2.006+Vector3.UP*3.554,.152,HULL)
		b.beam(base+ray*3.413+Vector3.UP*.92,base+ray*3.413+Vector3.UP*2.128,.074,DARK)
		b.beam(base+ray*3.413+Vector3.UP*2.118,base+next*3.413+Vector3.UP*2.118,.101,DARK)
	_beacon = MeshInstance3D.new()
	var flare := _beacon as MeshInstance3D
	var disc := QuadMesh.new()
	disc.size = Vector2(19.,12.)
	var beam := ShaderMaterial.new()
	beam.shader = preload("res://world/brod/beacon.gdshader")
	beam.set_shader_parameter("night",.84 if _stock.road.id==2 else .237)
	flare.mesh = disc
	flare.material_override = beam
	flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flare.position = b.world(base)+Vector3.UP*2.22
	_world.add_child(flare)
	b.finish(_world,_stock.paint)


func _yard() -> void:
	var b := Kit.new()
	b.box(Vector3(45.,.45,26.),Vector3(54.,3.21,114.),Kit.BRICK,SKY)
	for row in 4:
		for i in 7:
			for stack in 1+posmod(i*2+row,3):
				var p := Vector3(26.381+row*4.818,3.366+stack*2.643,-21.431+i*9.775)
				var color:Color = [RED,YELLOW,TURQUOISE,HULL,Color("#9e5429")][(row+stack+i)%5]
				b.box(p,Vector3(3.69,2.581,8.335),Kit.METAL,color)
				b.box(p+Vector3.UP*1.224,Vector3(3.78,.134,8.41),Kit.METAL,color.lightened(.107))
				for rib in 5:
					b.box(p+Vector3(-1.861,.0,(rib-2)*1.643),Vector3(.113,2.556,.229),Kit.METAL,color.darkened(.123))
	for i in 3:
		_davit(b,Vector3(53.,2.034,-22.+i*38.44),-.288+i*.354)
	b.finish(_world,_stock.paint)


func _davit(b:Kit,point:Vector3,yaw:float) -> void:
	b.frame(point,yaw)
	for hand:int in [-1,1]:
		for side:int in [-1,1]:
			var p := Vector3(side*6.055,.0,hand*5.199)
			b.beam(p,Vector3(side*2.41,15.,hand*1.83),.831,RED)
	b.box(Vector3.UP*15.553,Vector3(6.658,2.86,5.023),Kit.METAL,YELLOW)
	b.box(Vector3(-1.651,17.764,.0),Vector3(3.846,1.746,3.922),Kit.METAL,GLASS)
	var base := Vector3(-2.61,17.261,.0)
	var hook := Vector3(-20.,32.727,.0)
	for side:int in [-1,1]:
		var offset := Vector3.BACK*side*1.342
		b.beam(base+offset,hook+offset,.497,YELLOW)
		b.beam(base+offset+Vector3.UP*2.396,hook+offset+Vector3.UP*1.124,.381,YELLOW)
		for j in 16:
			var a := base.lerp(hook,float(j)/16.)+offset
			var c := base.lerp(hook,float(j+1)/16.)+offset
			var h := Vector3.UP*(2.321-j*.077)
			b.beam(a+(h if j%2 else Vector3.ZERO),c+(Vector3.ZERO if j%2 else h),.19,YELLOW)
		b.beam(hook+offset,hook+Vector3.DOWN*13.391+offset,.068,DARK)
		b.beam(hook+offset,Vector3(2.71,19.266,.0),.111,STEEL)
	b.box(hook+Vector3.DOWN*13.644,Vector3(1.212,.617,3.122),Kit.METAL,RED)


func advance(dt:float) -> void:
	_elapsed += dt
	_ship.position.y = .067*sin(_elapsed*1.282)
	_ship.rotation.z = .0091*sin(_elapsed*.913)
	for i in _moving.size():
		var turn := _elapsed*(.32+.05*(i%3))+i*.738
		var yacht := _moving[i]
		yacht.position = _course[i]+Vector3(sin(turn*.142)*13.7,sin(turn*3.096)*.216,cos(turn*.143)*3.11)
		yacht.rotation.z = .074*sin(turn*1.789)

