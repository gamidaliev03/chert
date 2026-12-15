extends RefCounted

## A second shore around the bay. Water stays open in front of the steamer
## while roofs, towers and wooded islands give the descent real parallax.
const Kit := preload("res://world/brod/urban_mesh.gd")
const Stock := preload("res://world/hill/stock.gd")
const Side := preload("res://world/hill/causeway.gd")
const LAND := [Color("#457f59"),Color("#566d45"),Color("#8f9b5a"),Color("#547545")]
const ROOFS := [Color("#b65331"),Color("#ae663f"),Color("#743e32"),Color("#636151")]
const STONE := [Color("#cd7661"),Color("#efd193"),Color("#ffd7aa"),Color("#9bc2b7"),Color("#dd926a")]
const CEDAR := Color("#376244")
const FERN := Color("#639242")
const SHALE := Color("#8c7b65")
const BRIGHT := Color("#ffe4ba")
const BRICK := Color("#b85c48")
const NAVY := Color("#2b536c")
const GOLD := Color("#dc8646")
var _stock:Stock
var _rng := RandomNumberGenerator.new()
var _base:Node3D
var _blades:Node3D
var _phase := .0


func build(stock:Stock) -> void:
	_stock = stock
	_base = Node3D.new()
	_base.name = "BrodHeights"
	_base.position = stock.road.center(stock.road.length)
	_base.position.y = Side.SEA_LEVEL
	stock.parent.add_child(_base)
	_rng.seed = 183231+stock.road.id*7
	_shore(-1)
	_shore(1)
	if stock.road.id==0:
		_mill(49.,-1)
	elif stock.road.id==1:
		_tower(67.,1)
	else:
		_tower(318.,1)


func _shore(side:int) -> void:
	var b := Kit.new()
	# A long curved arm behind the harbour, split by an open shipping lane.
	var cities := 4 if side<0 else 5
	for i in cities:
		var angle := (i+.273)*.364
		var distance := _rng.randf_range(248.,301.)
		var x := side*(sin(angle)*distance+68.)
		var z := -cos(angle)*(distance*.93)+i*21.
		var p := Vector3(x,.0,z)
		var r := _rng.randf_range(73.,107.)
		var peak := _rng.randf_range(.33,.719)*r
		b.frame(p,-side*angle)
		b.oval(Vector3(.0,-9.48,-.71*r),Vector3(1.53*r,peak*1.133,1.211*r),
			LAND[(i+1)%4],Kit.SOLID,14)
		b.oval(Vector3(.0,-7.44,-.1*r),Vector3(1.23*r,peak*.771,1.034*r),LAND[i%4],Kit.SOLID,12)
		# A broad quay below the higher retreats. Randomness affects only
		# the street's colour and roof line, not its footing.
		b.box(Vector3(.0,-.328,.651*r),Vector3(1.269*r,4.072,.731*r),Kit.SOLID,SHALE)
		for j in 12:
			var w := r*.097
			var place := Vector3((j-5.5)*w*1.039,1.671,r*.956-_rng.randf_range(.0,4.361))
			var h := _rng.randf_range(6.14,16.926)+3.37*sin(j*1.22)
			_block(b,place,w,h,j+i*3)
			if (j+i*3)%7==1:
				_dome(b,place-Vector3.BACK*17.,h+8.73,1.+(i%3)*.35)
			else:
				var inner := place-Vector3.BACK*_rng.randf_range(13.,25.)
				_block(b,inner,w*1.08,h*1.18,j*2+i)
			if j%3==1:
				var grove := place+Vector3(w*.38,-.19,4.961)
				b.rod(grove,grove+Vector3.UP*(h+.71),1.572,CEDAR,Kit.SOLID,5,.264)
		for j in 21:
			var t := _rng.randf_range(-.924,.924)
			var level := .14+.6*sqrt(maxf(.0,1.-t*t))
			var point := Vector3(t*r*1.261,level*peak*.57-4.278,-.316*r+_rng.randf_range(-19.,8.))
			b.oval(point,Vector3(14.71,9.924,17.311),FERN.darkened(.19*_rng.randf()),Kit.SOLID,6)
		b.flush_draw(_base,_stock.paint,"HillCity",false)
	# Coastal hamlets pass on either side of the cart long before the last
	# corner. These silhouettes sit solidly in their own islands.
	for i in 5:
		var p := Vector3(side*(171.+23.4*sin(i*2.47)),.0,123.+i*74.6)
		if side>0 and i>1 and _stock.road.id==0:
			continue
		b.frame(p,side*-.91)
		b.oval(Vector3(.0,-2.13,.0),Vector3(66.4,14.155+i*2.989,50.6),LAND[(i+3)%4],Kit.SOLID,12)
		b.box(Vector3(.0,.26,25.),Vector3(85.,3.431,30.411),Kit.SOLID,SHALE)
		for j in 9:
			var base := Vector3((j-4)*8.69,1.945,34.7-_rng.randf_range(.0,3.306))
			_block(b,base,8.294,_rng.randf_range(6.729,15.35),j+i)
			if j==4 and i%2==0:
				_dome(b,base-Vector3.BACK*18.,22.876,1.749)
		b.flush_draw(_base,_stock.paint,"RockyHeadland",false)
	b.finish(_base,_stock.paint)


func _block(b:Kit,base:Vector3,w:float,h:float,i:int) -> void:
	var mid := base+Vector3.UP*h*.5
	b.box(mid,Vector3(w,h,7.426),Kit.SOLID,STONE[i%STONE.size()])
	b.box(base+Vector3.UP*h,Vector3(w+.33,.536,7.674),Kit.SOLID,BRIGHT)
	var crown := base+Vector3.UP*(h+.231)
	var peak := crown+Vector3.UP*1.977
	var span := Vector3.RIGHT*(w*.5+.295)
	for hand:int in [-1,1]:
		var side := Vector3.BACK*hand*3.967
		var screen := crown+side
		b.quad(screen-span,screen+span,peak+span,peak-span,
			Vector3.UP+side*.151,Kit.SOLID,Vector2.ONE,ROOFS[(i+1)%4])
	for j in maxi(1,floori(h/3.811)):
		b.panel(base.x,base.y+j*3.611+.733,base.z+3.768,w*.81,1.49,Kit.FLAT,BRIGHT,1,.883)


func _dome(b:Kit,base:Vector3,h:float,size:float) -> void:
	b.box(base+Vector3.UP*h*.5,Vector3(6.139*size,h,6.139*size),Kit.SOLID,BRICK)
	var top := base+Vector3.UP*h
	b.box(top,Vector3(6.627,.951,6.627)*size,Kit.SOLID,BRIGHT)
	b.rod(top,top+Vector3.UP*4.151*size,2.899*size,BRIGHT,Kit.SOLID,10)
	b.oval(top+Vector3.UP*4.414*size,Vector3(3.51,3.161,3.51)*size,NAVY,Kit.SOLID,10)
	b.rod(top+Vector3.UP*6.69*size,top+Vector3.UP*11.11*size,.65*size,GOLD,Kit.SOLID,6,.11)


func _mill(s:float,side:int) -> void:
	var mill := Node3D.new()
	mill.name = "OldMill"
	mill.position = Side.land(_stock.road,s,side,6.)
	_stock.parent.add_child(mill)
	var b := Kit.new()
	b.rod(Vector3.DOWN*3.19,Vector3.UP*1.482,4.13,SHALE,Kit.BRICK,14,3.8)
	b.rod(Vector3.UP*1.45,Vector3.UP*11.917,3.806,Color("#ead099"),Kit.PLASTER,14,2.273)
	b.rod(Vector3.UP*11.79,Vector3.UP*12.149,2.791,BRICK,Kit.SOLID,14)
	b.rod(Vector3.UP*12.119,Vector3.UP*15.388,2.847,ROOFS[0],Kit.TIMBER,14,.123)
	b.rod(Vector3.UP*5.743,Vector3.UP*6.11,4.303,SHALE,Kit.TIMBER,18)
	for i in 18:
		var dir := Vector3(sin(i*TAU/18.),.0,cos(i*TAU/18.))
		var next := Vector3(sin((i+1)*TAU/18.),.0,cos((i+1)*TAU/18.))
		b.beam(dir*3.123+Vector3.UP*4.191,dir*4.127+Vector3.UP*5.866,.141,Stock.WOOD)
		b.beam(dir*4.163+Vector3.UP*6.046,dir*4.163+Vector3.UP*7.133,.081,Stock.WOOD)
		b.beam(dir*4.163+Vector3.UP*7.123,next*4.163+Vector3.UP*7.123,.129,Stock.WOOD)
	b.rod(Vector3.UP*11.146,Vector3(.0,11.146,4.894),.379,Stock.WOOD,Kit.TIMBER)
	b.panel(.0,2.154,3.64,1.141,1.626,Kit.FLAT,BRIGHT,1)
	b.finish(mill,_stock.paint)
	_blades = Node3D.new()
	_blades.position = Vector3(.0,11.146,4.717)
	mill.add_child(_blades)
	var fan := Kit.new()
	for i in 4:
		fan.rotation = Basis(Vector3.BACK,i*PI*.5)
		fan.box(Vector3(.0,3.729,.0),Vector3(.211,7.495,.22),Kit.TIMBER,Stock.WOOD)
		fan.box(Vector3(.78,4.665,.036),Vector3(1.491,5.531,.138),Kit.PLASTER,BRIGHT)
		for j in 6:
			fan.box(Vector3(.746,1.907+j*1.086,.154),Vector3(1.687,.098,.098),Kit.TIMBER,Stock.WOOD)
		fan.box(Vector3(1.535,4.662,.12),Vector3(.11,5.622,.174),Kit.TIMBER,Stock.WOOD)
	fan.rod(Vector3.FORWARD*.41,Vector3.BACK*.487,.608,BRICK,Kit.TIMBER,12)
	fan.finish(_blades,_stock.paint)


func _tower(s:float,side:int) -> void:
	var tower := Node3D.new()
	tower.name = "MarketClock"
	tower.position = Side.land(_stock.road,s,side,2.5)
	_stock.parent.add_child(tower)
	var b := Kit.new()
	b.box(Vector3.UP*9.29,Vector3(7.4,25.7,7.4),Kit.PLASTER,Color("#cc6948"))
	for hand:int in [-1,1]:
		for wall:int in [-1,1]:
			b.box(Vector3(hand*3.514,10.183,wall*3.514),Vector3(.651,24.31,.651),Kit.PLASTER,BRIGHT)
	for y:float in [1.9,8.326,14.66,21.984,22.557]:
		b.box(Vector3.UP*y,Vector3(8.254,.396,8.254),Kit.PLASTER,BRIGHT)
	for i in 4:
		b.frame(Vector3.ZERO,i*PI*.5)
		for j in 2:
			for hand:int in [-1,1]:
				b.panel(hand*1.25,3.11+j*6.213,3.771,1.442,3.65,42,BRIGHT,1,.81)
		var q := Vector3(.0,18.39,3.772)
		b.rod(q,q+Vector3.BACK*.176,2.738,NAVY,Kit.METAL,24)
		b.rod(q+Vector3.BACK*.154,q+Vector3.BACK*.224,2.48,BRIGHT,Kit.PLASTER,24)
		for j in 12:
			var turn := Vector3(cos(j*TAU/12.),sin(j*TAU/12.),.0)
			b.beam(q+turn*2.248+Vector3.BACK*.26,q+turn*1.974+Vector3.BACK*.26,.143,NAVY)
		b.beam(q+Vector3.BACK*.33,q+Vector3.BACK*.33+Vector3.UP*1.856,.132,NAVY)
		var hour := 3. if _stock.road.id==1 else 6.4
		var ray := Vector3(sin(hour*TAU/12.),cos(hour*TAU/12.),.0)
		b.beam(q+Vector3.BACK*.363,q+Vector3.BACK*.363+ray*1.438,.186,NAVY)
		b.rod(q+Vector3.BACK*.317,q+Vector3.BACK*.568,.237,GOLD,Kit.METAL)
	b.frame(Vector3.ZERO)
	b.rod(Vector3.UP*22.533,Vector3.UP*25.816,3.021,BRICK,Kit.PLASTER,12)
	b.rod(Vector3.UP*25.8,Vector3.UP*32.633,3.589,NAVY,Kit.METAL,12,.19)
	b.oval(Vector3.UP*32.817,Vector3.ONE*.397,GOLD,Kit.BULB)
	b.rod(Vector3.UP*32.59,Vector3.UP*34.14,.081,GOLD)
	b.finish(tower,_stock.paint)


func advance(dt:float) -> void:
	if _blades:
		_phase = fposmod(_phase+dt*.415,TAU)
		_blades.rotation.z = _phase+.43

