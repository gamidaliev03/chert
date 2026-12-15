extends RefCounted

## Terrace houses are authored around a door, with the front along +Z.
## Rotate the whole frontage into a turn but keep its floor horizontal.
## Deep stone plinths meet the slope where the downhill corner is exposed.
const Kit := preload("res://world/brod/urban_mesh.gd")
const Stock := preload("res://world/hill/stock.gd")
const Side := preload("res://world/hill/causeway.gd")
const COLORS := [Color("#e29667"),Color("#9fcebe"),Color("#f3cf9f"),Color("#bf7659"),
	Color("#e8ad6c"),Color("#76a3bd"),Color("#d78580"),Color("#e7d5af")]
const ROOFS := [Color("#ae4630"),Color("#80382d"),Color("#c15d35"),Color("#813b32")]
const TRIM := Color("#fae5c7")
const OLIVE := Color("#427556")
const FRAME := Color("#523729")
const STONE := Color("#bf987c")
const IRON := Color("#24353b")
const WINDOW := Color("#fff2d8")
var _stock:Stock
var _rng := RandomNumberGenerator.new()


func build(stock:Stock) -> void:
	_stock = stock
	_rng.seed = 3904+stock.road.id*1477
	for k in COLORS.size():
		_house(k)
	for side:int in [-1,1]:
		_street(side)


func _open(side:int,s:float) -> bool:
	var id := _stock.road.id
	var to_harbor := _stock.road.length-s
	if to_harbor<49.:
		return true
	if id==0:
		if side<0:
			return (s<69. or (s>114. and s<207.) or (s>252. and s<307.))
		return (s>39. and s<113.) or (s>174. and s<255.) or (s>278. and s<315.)
	if id==1:
		if side<0:
			return (s>51. and s<83.) or (s>220. and s<301.) or (s>398. and s<420.)
		return (s>59. and s<75.) or (s>118. and s<132.) or (s>149. and s<190.) or (s>319. and s<346.)
	if side<0:
		return s>15. and (s<57. or s>129.)
	return (s>81. and s<142.) or (s>259. and s<312.) or (s>349. and s<411.) or s>461.


func _street(side:int) -> void:
	var road := _stock.road
	var s := -15.55 if side<0 else -12.51
	var i := 0
	while s<road.length-46.:
		var v := (i*3+road.id*2+(1 if side<0 else 0))%COLORS.size()
		var w := _rng.randf_range(.927,1.023)
		var h := _rng.randf_range(.923,1.086)
		var x := (10.55 if road.id==1 else 9.69)+_rng.randf_range(-.412,.4)
		if road.id==2 and side<0:
			x = 9.17
		var curve := road.curvature(s)*side
		if not _open(side,s):
			_stock.street("Terrace%d" % v,s,side*x,Side.WALK,-side*PI*.5,
				Vector3(w,h,1.),Stock.FAR)
		var spacing := 9.18*w+_rng.randf_range(.04,.51)
		s += spacing/clampf(1.-maxf(.0,curve)*14.,.558,1.)
		i += 1


func _house(v:int) -> void:
	var b := Kit.new()
	var floors := [2,3,3,2,4,3,2,4][v] as int
	if _stock.road.id==0:
		floors = 2+int(v in [1,3,7])
	var w := 8.36
	var d := 6.44
	var h := floors*3.06+.37
	var tint:Color = COLORS[v]
	var roof:Color = ROOFS[v%ROOFS.size()]
	var linen:Color = Stock.PALETTE[(v+1)%Stock.PALETTE.size()]
	b.box(Vector3(.0,-1.273,-d*.5),Vector3(w+.111,3.321,d+.11),Kit.BRICK,Color("#d2b991"))
	b.box(Vector3(.0,h*.5+.159,-d*.5),Vector3(w,h-.208,d),Kit.PLASTER,tint)
	b.box(Vector3(.0,.325,-d*.5),Vector3(w+.134,.19,d+.134),Kit.PLASTER,STONE)
	for row in floors:
		var y := row*3.06+.0
		b.frame(Vector3.ZERO)
		if row>0:
			b.box(Vector3(.0,y+.163,-d*.5),Vector3(w+.152,.129,d+.147),Kit.PLASTER,TRIM)
		for side:int in [-1,1]:
			var col := Vector3(side*(w*.5-.124),y+1.697,.0)
			b.box(col,Vector3(.349,3.031,.28),Kit.PLASTER,TRIM)
			b.box(col+Vector3.UP*1.303,Vector3(.466,.156,.326),Kit.PLASTER,STONE)
		if row==0:
			_ground(b,v,linen)
		else:
			for i in range(-1,2):
				var x := i*2.57
				var gallery := i==0 or (v+row+i)%3==0
				var arched := (row+v)%3==1
				_window(b,x,y+.543,1.332,1.936,arched,gallery,v+row+i)
		for side:int in [-1,1]:
			b.frame(Vector3(side*w*.5,.0,-d*.5),side*PI*.5)
			for i in [-1,1]:
				var x:float = i*1.557
				_light(b,x,y+.711,1.434,1.712,Kit.FLAT)
				if row==1 and side>0 and v%2==1:
					_flowers(b,Vector3(x,y+.693,.21),1.52,v)
				if row==0 and v%2==0:
					b.canopy(Vector3(x,2.696,.011),1.974,.97,linen,.35)
	b.frame(Vector3.ZERO)
	for y:float in [h-.061,h+.118]:
		b.box(Vector3(.0,y,-d*.5),Vector3(w+.492,.14,d+.563),Kit.PLASTER,TRIM)
	_roof(b,w+.804,d+.79,h+.178,d,roof,v)
	if v%3!=0:
		var chimney := Vector3((v-4)*.797,h+1.581,-d*.597)
		b.box(chimney,Vector3(.668,1.53,.656),Kit.BRICK,Color("#e3bc9d"))
		b.box(chimney+Vector3.UP*.785,Vector3(.86,.14,.86),Kit.PLASTER,TRIM)
		b.rod(chimney+Vector3.UP*.78,chimney+Vector3.UP*1.14,.215,roof,Kit.TIMBER,8,.16)
	for side:int in [-1,1]:
		b.rod(Vector3(side*(w*.5-.383),-.8,.162),Vector3(side*(w*.5-.383),h+.1,.162),.062,FRAME,Kit.METAL,6)
	_stock.register("Terrace%d" % v,b)


func _ground(b:Kit,v:int,color:Color) -> void:
	var width := 2.34
	for side:int in [-1,1]:
		var x := side*2.387
		_light(b,x,.524,width,1.913,Kit.SHOP)
		b.box(Vector3(x,1.481,.061),Vector3(.056,1.935,.061),Kit.TIMBER,FRAME)
		b.canopy(Vector3(x,2.763,.038),2.882,1.427,color,.484)
		for i in 3:
			b.oval(Vector3(x+.617*(i-1),2.185,1.332),Vector3.ONE*.071,Stock.CREAM,Kit.BULB)
	var bottom := Vector3(.0,.096,.241)
	b.box(bottom,Vector3(2.09,.188,.62),Kit.PLASTER,STONE)
	b.box(bottom+Vector3(.0,.127,-.079),Vector3(1.74,.1,.5),Kit.PLASTER,TRIM)
	b.box(Vector3(.0,1.374,.03),Vector3(1.625,2.32,.162),Kit.TIMBER,FRAME)
	b.panel(.0,.691,.133,1.322,1.671,Kit.SHOP,Color("#b5cbd0"),1,.765)
	b.box(Vector3(.0,1.38,.146),Vector3(.072,2.272,.064),Kit.TIMBER,FRAME)
	b.box(Vector3(.0,1.99,.15),Vector3(1.414,.081,.049),Kit.TIMBER,FRAME)
	b.box(Vector3(.0,2.611,.191),Vector3(1.83,.235,.366),Kit.PLASTER,TRIM)
	b.rod(Vector3(.233,1.101,.228),Vector3(.233,1.376,.228),.037,Stock.GOLD,Kit.METAL,6)
	if v%3==2:
		_flowers(b,Vector3(-2.417,.467,.227),2.326,v)


func _light(b:Kit,x:float,y:float,w:float,h:float,tile:int) -> void:
	b.box(Vector3(x,y+h*.5,.026),Vector3(w+.239,h+.208,.13),Kit.PLASTER,TRIM)
	b.panel(x,y,.096,w,h,tile,WINDOW,1,.65+.35*sin(x+y))
	b.box(Vector3(x,y-.071,.155),Vector3(w+.297,.118,.24),Kit.PLASTER,TRIM)


func _window(b:Kit,x:float,y:float,w:float,h:float,arched:bool,terrace:bool,v:int) -> void:
	if arched:
		b.panel(x,y,.027,w,h,42,WINDOW,1,1.)
		var mid := Vector3(x,y+h-.594,.109)
		var p := mid+Vector3.LEFT*w*.541
		for i in 10:
			var angle := PI-(i+1)*PI*.1
			var q := mid+Vector3(cos(angle),sin(angle),.0)*w*.541
			b.beam(p,q,.124,TRIM,.128,Kit.PLASTER)
			p = q
		for hand:int in [-1,1]:
			b.box(Vector3(x+hand*w*.537,y+(h-.56)*.5,.09),Vector3(.138,h-.56,.16),Kit.PLASTER,TRIM)
		b.box(Vector3(x,y-.047,.09),Vector3(w+.382,.144,.239),Kit.PLASTER,TRIM)
		b.box(mid+Vector3.UP*w*.546,Vector3(.161,.249,.233),Kit.PLASTER,TRIM)
	else:
		_light(b,x,y,w,h,Kit.FLAT)
		if v%3==0:
			for hand:int in [-1,1]:
				b.box(Vector3(x+hand*(w*.5+.256),y+h*.5,.12),Vector3(.336,h,.099),Kit.TIMBER,OLIVE)
	if terrace:
		var p := Vector3(x,y-.057,.417)
		b.box(p,Vector3(2.06,.177,.896),Kit.PLASTER,TRIM)
		for side:int in [-1,1]:
			b.beam(p+Vector3(side*.6,-.637,-.365),p+Vector3(side*.6,-.08,.286),.148,STONE)
			b.box(p+Vector3(side*.912,.686,.0),Vector3(.053,.063,.839),Kit.METAL,IRON)
		for i in 10:
			b.box(p+Vector3((i-4.5)*.202,.38,.411),Vector3(.039,.653,.039),Kit.METAL,IRON)
		b.box(p+Vector3(.0,.684,.406),Vector3(1.939,.069,.073),Kit.METAL,IRON)
		_flowers(b,p+Vector3(.0,.571,.508),1.788,v)
	elif v%2==0:
		_flowers(b,Vector3(x,y,.244),1.52,v)


func _flowers(b:Kit,at:Vector3,w:float,v:int) -> void:
	b.box(at,Vector3(w,.216,.216),Kit.TIMBER,Color("#994d36"))
	var pink:Color = [Stock.ROSE,Stock.RED,Color("#ff8098")][posmod(v,3)]
	for i in 6:
		var p := at+Vector3(w*(i-2.5)/6.,.174,.055)
		b.oval(p,Vector3(.218,.151,.181),OLIVE,Kit.FOLIAGE,5)
		b.oval(p+Vector3(.032,.089+.097*cos(i+v),.143),Vector3(.146,.123,.102),pink,Kit.BLOOM,5)


func _roof(b:Kit,w:float,d:float,y:float,depth:float,tint:Color,v:int) -> void:
	var rise := 1.54+.26*(v%3)
	var ridge := Vector3(.0,y+rise,-depth*.5)
	for side:int in [-1,1]:
		var a := Vector3(-w*.5,y,-depth*.5+d*.5*side)
		var c := a+Vector3.RIGHT*w
		var q := ridge+Vector3.RIGHT*w*.29
		var r := ridge-Vector3.RIGHT*w*.29
		b.quad(a,c,q,r,Vector3(.0,d*.5,side*rise),Kit.TIMBER,Vector2.ONE,tint)
		for i in 9:
			var factor := (i+1)/9.
			b.beam(a.lerp(r,factor),c.lerp(q,factor),.067,tint.lightened(.074),.063,Kit.TIMBER)
		var left := Vector3(side*w*.5,y,-depth*.5+d*.5)
		var right := left+Vector3.FORWARD*d
		var peak := ridge+Vector3.RIGHT*w*.29*side
		b.quad(left,right,peak,peak,Vector3(side*rise,w*.21,.0),Kit.TIMBER,Vector2.ONE,tint.darkened(.115))
		b.beam(left,peak,.114,tint)
		b.beam(right,peak,.114,tint)
	b.beam(ridge+Vector3.LEFT*w*.291,ridge+Vector3.RIGHT*w*.291,.136,tint)

