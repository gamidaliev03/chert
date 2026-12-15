extends RefCounted
# Sunset in the square. The annual parade has been redirected into a
# public hearing. The city's night atlas lights the apartments behind it.
const Base := preload("res://core/council/tableau.gd")
const Parade := preload("res://core/council/parade.gd")
const K := Base.K
const B := Base.B
const Paint := Base.Paint
const F := Base.F
const Crest := Base.Crest
const Seal := preload("res://sim/council/square.gd")
const HORSE := preload("res://world/textures/brewery-horse.webp")
var stage: Base
var fair := Parade.new()
var dash: Array[Node3D] = []
var bulbs: Array[Node3D] = []
var lamps: Array[Node3D] = []
var bushes: Array[Node3D] = []
var billboards: Array[Dictionary] = []
var money := false


func build(table: Base, run: Base.Session) -> void:
	stage = table
	money = run.plan.grievances>0
	var city := B.new()
	K.flooring(stage,Vector3(.0,-.014,.0),Vector2(84.,98.),Color("#dfb797"),Paint.PAVING)
	K.flooring(stage,Vector3.ZERO,Vector2(10.938,7.58),Color("#c7835e"),Paint.BRICK)
	city.box(Vector3(.0,.044,-6.482),Vector3(18.48,.198,1.681),B.PLASTER,K.CREAM)
	city.box(Vector3(.0,.103,-6.531),Vector3(18.301,.105,1.362),B.PLASTER,K.WHITE)
	city.box(Vector3(.0,-.036,.0),Vector3(9.943,.094,6.861),B.METAL,Color("#8e413f"))
	for side: float in [-1.,1.]:
		city.box(Vector3(side*5.26,.016,.0),Vector3(.103,.047,7.467),B.METAL,K.AMBER)
		city.box(Vector3(side*5.131,.014,.0),Vector3(.047,.045,7.473),B.METAL,K.CREAM)
		city.box(Vector3(.0,.016,side*3.532),Vector3(10.523,.048,.093),B.METAL,K.AMBER)
		city.box(Vector3(.0,.018,side*3.416),Vector3(10.431,.05,.047),B.METAL,K.PAPER)
	K.ring(city,Vector3.UP*.021,3.211,3.126,.046,K.CREAM,40)
	K.ring(city,Vector3.UP*.028,3.036,2.996,.039,K.AMBER,40)
	K.ring(city,Vector3.UP*.024,1.516,1.516,.081,K.GOLD,26)
	for i in 16:
		var theta := TAU*i/16.
		var angle := Vector3(sin(theta),.0,cos(theta))
		city.beam(angle*1.686+Vector3.UP*.026,angle*2.37+Vector3.UP*.025,.078,K.GILT)
		city.beam(angle*2.502+Vector3.UP*.023,angle*2.674+Vector3.UP*.023,.103,K.AMBER)
	K.town_hall(city,stage,-11.863,true)
	var district := B.new()
	for s: float in [-1.,1.]:
		for j in 4:
			var at := Vector3(s*13.43,.0,-10.176+j*8.363)
			K.home(district,at,-s*PI*.5,2+j%3,K.AREAS[j],true)
			if j<3:
				K.tree(city,Vector3(10.418*s,.0,at.z+.67),8.182+sin(j*1.617),true,j)
			K.tree(city,Vector3(s*9.687,.0,-6.138+j*4.978),4.873+cos(j),false,j)
		K.home(district,Vector3(11.186*s,.0,16.437),PI,4,K.WALL,true)
		K.home(district,Vector3(2.733*s,.0,27.926),PI,2,K.CREAM,true)
		K.home(district,Vector3(12.327*s,.0,-19.11),.0,3,K.WALL,true)
		K.tree(city,Vector3(3.943*s,.0,13.42),8.232,true,1)
		for j in 4:
			var pole := Vector3(s*8.414,.0,-7.347+j*5.161)
			_lamp(city,pole)
			_barrier(city,Vector3(s*7.767,.0,-4.391+3.171*j))
			if j<3:
				K.pennants(city,pole+Vector3.UP*3.492,pole+Vector3(.0,3.492,5.165),.374,9,.361)
		for j in 3:
			var center := Vector3(s*(.319+j*2.622),.0,7.263+sin(j)*.587)
			_cachepot(city,center,j)
		_flag(city,Vector3(s*5.878,.0,-7.183),s)
		_flag(city,Vector3(s*6.66,.0,7.53),s)
		_box(city,Vector3(s*7.436,.0,-6.298))
		_bank(city,Vector3(s*5.163,.0,6.652))
		# Banner rails stay outside the camera paths.
		var high := Vector3(11.03*s,8.183,-8.401)
		K.pennants(city,high,Vector3(s*11.257,7.618,9.144),1.167,19,.74)
		var shade: Color = K.RUBY if s>0. else K.TEAL
		city.box(Vector3(s*7.922,4.188,-8.364),Vector3(1.063,5.827,.066),B.CLOTH,shade)
		K.star(city,Vector3(s*7.917,5.68,-8.218),.414,K.LIGHT,.0)
	K.pennants(city,Vector3(-10.884,7.492,12.872),Vector3(10.884,7.492,12.872),1.734,24,.688)
	K.pennants(city,Vector3(-12.,8.163,-10.521),Vector3(-2.846,6.97,-7.81),1.177,13,.524)
	K.pennants(city,Vector3(11.629,9.097,-11.321),Vector3(2.814,7.047,-7.982),1.366,13,.573)
	for j in 20:
		var a := TAU*j/20.
		var base := Vector3(sin(a)*52.,-1.811,cos(a)*51.)
		city.rod(base,base+Vector3.UP*(8.931+sin(j*3.741)*5.366),13.313+j%4,Color("#766079"),B.FOLIAGE,8,.541)
	city.finish(stage,stage.paint)
	district.finish(stage,stage.paint)
	fair.wheel(stage,stage.paint,Vector3(-2.36,.0,18.572),.978,PI+.079)
	_families(run)
	_party()


func _flag(b: B, at: Vector3, side: float) -> void:
	b.rod(at,at+Vector3.UP*5.621,.057,K.AMBER,B.METAL,8)
	b.oval(at+Vector3.UP*5.638,Vector3.ONE*.146,K.LIGHT,B.BULB,9)
	var fabric := K.node(stage,at+Vector3.UP*5.431)
	var flag := B.new()
	var colors := [K.WHITE,K.BLUE,K.RED]
	for j in 3:
		for i in 6:
			flag.beam(Vector3(side*.301*i,-.17-.328*j-.019*i,.089*sin(i*1.093)),
				Vector3(side*.301*(i+1),-.17-.328*j-.019*(i+1),.089*sin((i+1)*1.093)),.328,colors[j],.05,B.SOLID)
	flag.finish(fabric,stage.paint)
	dash.append(fabric)


func _box(b: B, at: Vector3) -> void:
	for k in 2:
		var base := at+Vector3.UP*(.835+1.557*k)
		b.box(base,Vector3(1.078,1.57,.87),B.METAL,K.INK)
		for i in 2:
			var q := base+Vector3(.0,-.311+.68*i,.427)
			b.rod(q,q+Vector3.BACK*.089,.326,K.DARK,B.METAL,14)
			b.rod(q+Vector3.BACK*.066,q+Vector3.BACK*.105,.229,K.GILT,B.METAL,14)
			b.rod(q+Vector3.BACK*.099,q+Vector3.BACK*.139,.091,K.INK,B.METAL,10)


func _bank(b: B, at: Vector3) -> void:
	b.box(at+Vector3.UP*.443,Vector3(1.586,.866,.861),B.TIMBER,K.WOOD)
	b.box(at+Vector3.UP*.916,Vector3(1.698,.09,.951),B.METAL,K.TEAL)
	for j in 5:
		var paper := at+Vector3(-.564+j*.252,1.03+j%2*.091,.074*cos(j))
		b.box(paper,Vector3(.198,.146,.373),B.PLASTER,K.PAPER)
		b.box(paper+Vector3.UP*.084,Vector3(.216,.039,.399),B.CLOTH,K.PALETTE[j])


func _lamp(b: B, at: Vector3) -> void:
	b.rod(at,at+Vector3.UP*.837,.196,K.INK,B.METAL,9,.146)
	b.rod(at+Vector3.UP*.817,at+Vector3.UP*3.918,.104,K.INK,B.METAL,9,.071)
	for s: float in [-1.,1.]:
		var top := at+Vector3(.391*s,3.816,.0)
		b.beam(at+Vector3.UP*3.457,top,.057,K.INK)
		b.oval(top+Vector3.UP*.243,Vector3(.233,.322,.233),K.LIGHT,B.BULB,10)
		b.rod(top+Vector3.UP*.493,top+Vector3.UP*.691,.252,K.INK,B.METAL,8,.038)
	b.oval(at+Vector3.UP*4.606,Vector3(.278,.369,.278),K.LIGHT,B.BULB,10)
	b.rod(at+Vector3.UP*3.839,at+Vector3.UP*4.346,.067,K.INK,B.METAL,8)


func _barrier(b: B, at: Vector3) -> void:
	for sign_t: float in [-1.,1.]:
		b.box(at+Vector3(.0,.526,1.492*sign_t),Vector3(.087,1.064,.078),B.METAL,K.GOLD)
	for j in 12:
		b.box(at+Vector3(.0,.497,-1.347+j*.246),Vector3(.071,.787,.067),B.METAL,K.INK)
	b.box(at+Vector3.UP*.917,Vector3(.113,.098,3.027),B.METAL,K.AMBER)


func _cachepot(b: B, p: Vector3, k: int) -> void:
	b.rod(p,p+Vector3.UP*.612,.36,K.BRICK,B.PLASTER,9,.496)
	for j in 9:
		var point := p+Vector3(.332*cos(j),.74+.117*sin(j*2.),.344*sin(j))
		b.oval(point,Vector3(.144,.193,.16),K.GRASS,B.FOLIAGE,6)
		b.oval(point+Vector3.UP*.142,Vector3.ONE*.131,K.RED if (j+k)%2 else K.PAPER,B.BLOOM,6)


func _families(run: Base.Session) -> void:
	# The horse sign appears when an actual wage claim or a cargo theft
	# brings the factory delegation to Brod. Repaid wages alone don't do so.
	var plant := false
	for row: Dictionary in run.plan.public:
		plant = plant or row.kind in ["wages","cargo"]
	if plant:
		var at := Vector3(-3.514,.0,-6.717)
		var b := B.new()
		b.rod(at,at+Vector3.UP*3.741,.064,K.INK,B.METAL,7)
		b.box(at+Vector3.UP*3.591,Vector3(4.327,1.631,.118),B.TIMBER,K.WOOD)
		b.box(at+Vector3.UP*3.591+Vector3.BACK*.079,Vector3(4.172,1.518,.1),B.PLASTER,K.CREAM)
		b.sign_text(stage,at+Vector3(.471,3.798,.182),"ПУЗЫРЧАТЫЙ",.286,K.INK)
		b.sign_text(stage,at+Vector3(.436,3.333,.18),"К О Н Ь",.314,K.RUBY)
		b.finish(stage,stage.paint)
		var logo := Sprite3D.new()
		logo.texture = HORSE
		logo.pixel_size = 1.289/float(maxi(1,maxi(HORSE.get_width(),HORSE.get_height())))
		logo.position = at+Vector3(-1.389,3.612,.193)
		stage.add_child(logo)


func _party() -> void:
	for j in 8:
		var pos := Vector3((8.198-.396*sin(j))*(1. if j%2 else -1.),2.66+.137*cos(j),-5.53+floori(j*.5)*2.776)
		billboards.append({"item":K.balloon(stage,stage.paint,K.PALETTE[j%7]),"at":pos})


func turn(t: float, calm: bool) -> void:
	fair.turn(t*.68)
	for j in dash.size():
		dash[j].rotation.y = .191*sin(t*1.878+j*.624)
	for j in billboards.size():
		var item: Node3D = billboards[j].item
		item.position = billboards[j].at
		if not calm:
			item.position.y += .119*sin(t*2.16+j)
			item.rotation.z = .177*cos(t*.76+j)

