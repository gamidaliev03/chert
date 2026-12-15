extends RefCounted

## Wind catches the individual sprays. The hand-shaped scaffold branches
## and their fruit stay put. A shared atlas keeps the orchard inexpensive.
const Stock := preload("res://world/hill/stock.gd")
const Kit := preload("res://world/brod/urban_mesh.gd")
const Side := preload("res://world/hill/causeway.gd")
const Fronts := preload("res://world/hill/fronts.gd")
const BARK := Color("#8e6d52")
const GREEN := [Color("#597c26"),Color("#8aa33a"),Color("#2d632e"),Color("#6e8a2c")]
const PINK := [Color("#ef7396"),Color("#ffe6cc"),Color("#ffa6b9"),Color("#f8a5a4")]
const CYPRESS := [Color("#254f31"),Color("#42743b"),Color("#1a583e")]
const FRUIT := [Color("#dc3731"),Color("#c92b26"),Color("#ffb43a")]
var _stock:Stock
var _rng := RandomNumberGenerator.new()
var _leaves := ShaderMaterial.new()


func build(stock:Stock,fronts:Fronts) -> void:
	_stock = stock
	_rng.seed = 30286
	_leaves.shader = preload("res://world/hill/leaf.gdshader")
	_leaves.set_shader_parameter("leaves",preload("res://art/canon_grove/birch_birch_sprays.png"))
	_leaves.set_shader_parameter("needles",preload("res://art/canon_grove/pine_pine_sprays.png"))
	_leaves.set_shader_parameter("bark",preload("res://art/canon_grove/pine_pine_bark.png"))
	_tree(0)
	_tree(1)
	_cypress()
	_box()
	for side:int in [-1,1]:
		_alley(side,fronts)
		_hillside(side)


func _tree(type:int) -> void:
	var b := Kit.new()
	var bent := Vector3(.261,1.736,.292)
	var mid := bent+Vector3(-.096,1.48,-.494)
	b.rod(Vector3.DOWN*.641,bent,.347,BARK,Kit.TIMBER,10,.233)
	b.rod(bent,mid,.241,BARK,Kit.TIMBER,8,.184)
	for i in 5:
		var base := Vector3(cos(1.26*i),-.163,sin(1.26*i))*.491
		b.rod(base,bent*.36,.115,BARK,Kit.TIMBER,6,.186)
	for level in 3:
		var hub := bent.lerp(mid,float(level)*.637)
		var r := 2.49-level*.431
		if level==2:
			b.rod(mid,hub,.146,BARK,Kit.TIMBER,7,.084)
		for i in 6:
			var theta := i*PI/3.+level*.69+_rng.randf_range(-.192,.192)
			var ray := Vector3(sin(theta),.0,cos(theta))
			var tangent := Vector3(ray.z,.0,-ray.x)
			var branch := hub+ray*r*.599+Vector3.UP*_rng.randf_range(.337,.787)
			var tip := hub+ray*r+Vector3.UP*_rng.randf_range(.927,1.884)
			b.rod(hub,branch,.121-.022*level,BARK,Kit.TIMBER,6,.079)
			b.rod(branch,tip,.089,BARK,Kit.TIMBER,6,.021)
			for fork in 3:
				var point := branch.lerp(tip,.53+float(fork)*.193)
				var end := point+tangent*(fork-1)*_rng.randf_range(.41,.762)+Vector3.UP*_rng.randf_range(.28,.56)
				b.rod(point,end,.035,BARK,Kit.TIMBER,5,.013)
				for j in 5:
					var o := end+Vector3(_rng.randf_range(-.28,.28),_rng.randf_range(-.23,.22),_rng.randf_range(-.28,.28))
					var flowering := type==1 and (fork+j+level)%4!=0
					var tint:Color = PINK[_rng.randi()%4] if flowering else GREEN[_rng.randi()%4]
					var lift := _rng.randf_range(-.18,1.33)
					_spray(b,o,theta+j*1.383,lift,_rng.randf_range(1.031,1.717),tint,2 if flowering else 0)
				if type==0 and fork!=2 and level<2:
					var fruit := end+Vector3.DOWN*.313+ray*.186
					b.rod(end,fruit,.018,BARK,Kit.TIMBER,5)
					b.oval(fruit,Vector3(.128,.114,.125),FRUIT[_rng.randi()%3],Kit.BLOOM,8)
	_stock.register("Blossom" if type==1 else "Apple",b,_leaves)


func _spray(b:Kit,p:Vector3,yaw:float,tilt:float,width:float,tint:Color,index:int) -> void:
	var right := Vector3(cos(yaw),.0,-sin(yaw))*width*.5
	var up := Vector3(sin(yaw)*sin(tilt),cos(tilt),cos(yaw)*sin(tilt))*width
	var n := (Vector3.UP*1.6+Vector3(sin(yaw),.0,cos(yaw))*.57).normalized()
	b.quad(p-right,p+right,p+right+up,p-right+up,n,index+int(_rng.randi()%2),Vector2.ONE,tint)


func _cypress() -> void:
	var b := Kit.new()
	b.rod(Vector3.DOWN*.56,Vector3.UP*5.92,.217,BARK,Kit.TIMBER,8,.035)
	for i in 12:
		var ring := float(i)/12.
		var y := .663+ring*6.328
		var r := .185+.696*sqrt(1.-ring)
		for j in 9:
			var a := j*TAU/9.+i*.601
			var ray := Vector3(cos(a),.0,sin(a))
			var p := Vector3.UP*y+ray*r*.515
			_spray(b,p,PI*.5-a,.234+ring*.108,1.835-ring*.863,CYPRESS[(i+j)%3],4)
	_stock.register("Cypress",b,_leaves)


func _box() -> void:
	var b := Kit.new()
	b.box(Vector3(.0,.212,.0),Vector3(1.923,.462,.739),Kit.TIMBER,Color("#a94e33"))
	b.box(Vector3(.0,.436,.0),Vector3(2.074,.101,.805),Kit.PLASTER,Color("#d88255"))
	b.box(Vector3(.0,.489,.0),Vector3(1.891,.073,.702),Kit.SOLID,Color("#603936"))
	for i in 17:
		var p := Vector3(_rng.randf_range(-.871,.871),.499,_rng.randf_range(-.285,.281))
		_spray(b,p,TAU*_rng.randf(),_rng.randf_range(.4,1.43),.628,GREEN[i%4],0)
		var bud := p+Vector3(.0,_rng.randf_range(.125,.424),.0)
		b.rod(p,bud,.013,GREEN[2],Kit.SOLID,4)
		b.oval(bud,Vector3(.096,.105,.082),[Stock.RED,Stock.ROSE,Stock.GOLD,Stock.CREAM][i%4],Kit.BLOOM)
	_stock.register("Bed",b,_leaves)


func _alley(side:int,fronts:Fronts) -> void:
	var road := _stock.road
	var s := 4.3 if side<0 else 7.9
	var step := 0
	while s<road.length-37.:
		var on_corner := road.curvature(s)*side< -.013
		var open := fronts._open(side,s)
		var tree := (open and (road.id!=2 or step%3!=2))
		var kind := "Apple" if (step+side)%3==0 else "Blossom"
		if road.id==1 and step%3==1:
			kind = "Cypress"
		if road.id==2:
			kind = "Cypress" if step%5!=1 else "Blossom"
		var x := 8.4 if not on_corner else 9.11
		if tree:
			var scale := _rng.randf_range(.76,1.153)
			if road.id==0 and step==0:
				scale = 1.238
			_stock.street(kind,s,side*x,Side.WALK,_rng.randf_range(.0,TAU),Vector3.ONE*scale,Stock.MIDDLE)
		if not on_corner and (open or road.id==0) and step%5!=2:
			_stock.street("Bed",s+1.24,side*6.911,Side.WALK,-side*PI*.5,Vector3.ONE,Stock.CLOSE,true)
		s += _rng.randf_range(5.36,8.465) if road.id==0 else _rng.randf_range(6.73,10.237)
		step += 1
	if road.id==2 and side<0:
		_stock.street("Apple",3.7,-7.846,Side.WALK,3.078,Vector3.ONE*1.239,Stock.MIDDLE)
	if road.id==0 and side>0:
		_stock.street("Blossom",6.9,7.47,Side.WALK,.577,Vector3.ONE*.843,Stock.MIDDLE)


func _hillside(side:int) -> void:
	var course := _stock.road
	var step := [8,13,17][course.id] as int
	for j in range(0,int(course.length)-54,step):
		for i in (3 if course.id==0 else 2):
			var s := float(j+_rng.randi_range(0,4))
			var d:float = [10.,23.,43.][i]
			var at := Side.land(course,s,side,d)
			if at.y<1. or at.y<course.center(s).y-8.:
				continue
			var name := "Cypress"
			if course.id==0:
				name = "Apple" if (i+j)%5==0 else "Blossom"
			elif course.id==1 and (i+j)%3==1:
				name = "Apple"
			var scale := _rng.randf_range(.774,1.573)
			var basis := Basis(Vector3.UP,_rng.randf_range(.0,TAU)).scaled(Vector3.ONE*scale)
			_stock.stamp(name,Transform3D(basis,at),s,193.)

