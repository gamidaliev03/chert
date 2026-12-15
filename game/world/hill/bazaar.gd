extends RefCounted

## Small market stalls make a continuous low foreground on the second
## course. The space next to the rail is reserved for the spectators.
const Stock := preload("res://world/hill/stock.gd")
const Kit := preload("res://world/brod/urban_mesh.gd")
const Side := preload("res://world/hill/causeway.gd")
const Fronts := preload("res://world/hill/fronts.gd")
const FRUITS := [Color("#d5321d"),Color("#eca925"),Color("#9bbe43"),Color("#ff772c"),Color("#972b46")]
const NAMES := ["СВОИ ЯБЛОКИ","ДЫНИ И АРБУЗЫ","ЗА ПОЛЦЕНЫ","ВЕС ЧЕСТНЫЙ","ХВАТАЙ ДВА"]
const MINT := Color("#137775")
const RED := Color("#d73729")
const YELLOW := Color("#e89828")
const CANVAS := Color("#ffe2aa")
const MOSS := Color("#518c32")
const PINE := Color("#bc7642")
var _stock:Stock
var _rng := RandomNumberGenerator.new()


func build(stock:Stock,fronts:Fronts) -> void:
	_stock = stock
	_rng.seed = 523171
	for variant in 4:
		_shop(variant)
	_sunshade()
	for side:int in [-1,1]:
		_row(side,fronts)


func _row(side:int,fronts:Fronts) -> void:
	var road := _stock.road
	var id := road.id
	var start := 4.34 if side>0 else 7.71
	var step := 0
	while start<road.length-52.:
		var s := start
		var hand := road.curvature(s)*side
		var open := fronts._open(side,s)
		var visible := id==1 and not open
		if id==0:
			visible = not open and step%5==2
		elif id==2:
			visible = not open and (step%3==0 or (step==1 and side>0))
		if _stock.can_trade(s,side) and hand> -.027 and visible:
			var index := posmod(step+side+1,4)
			_stall(s,side,index,step%3==0)
		start += _rng.randf_range(5.688,8.417)
		step += 1
	for i in 5:
		if (i+road.id+side)%4==1:
			continue
		var s := road.length-36.+i*6.82
		if i==1 or i==3:
			_stock.street("Bistro",s,side*8.324,Side.WALK,-side*PI*.5)
		else:
			_stall(s,side,posmod(i+side+road.id,4),false)
	for i in 3:
		_stock.street("Bistro",road.length+8.+i*12.,side*8.999,Side.WALK,.531*i)


func _stall(s:float,side:int,index:int,caption:bool) -> void:
	var road := _stock.road
	var x := 7.938 if road.id==1 else 7.628
	var name := "Kiosk%d" % index
	_stock.street(name,s,x*side,Side.WALK,-side*PI*.5,Vector3.ONE,Stock.MIDDLE,true)
	if not caption:
		return
	var at := road.pos(s,side*(x-1.126),Side.WALK+1.998)
	var yaw := -side*PI*.5
	var b := Kit.new()
	b.origin = at
	b.rotation = road.frame(s)*Basis(Vector3.UP,yaw)
	var host := _stock.group(floori(s/Stock.STRETCH),Stock.CLOSE)
	b.box(Vector3(.0,.0,.0),Vector3(2.088,.391,.083),Kit.SOLID,Stock.IRON)
	b.sign_text(host,Vector3(.0,.0,.062),NAMES[(int(s*.088)+index)%NAMES.size()],.147,Stock.CREAM)
	b.finish(host,_stock.paint)


func _shop(variant:int) -> void:
	var b := Kit.new()
	var color:Color = [RED,MINT,YELLOW,RED][variant]
	var width := 3.65
	var half := width*.5
	for side:int in [-1,1]:
		for z:float in [-.819,.771]:
			var x := side*(half-.12)
			b.rod(Vector3(x,-.07,z),Vector3(x,2.493-z*.234,z),.059,PINE,Kit.TIMBER,8)
			b.rod(Vector3(x,.0,z),Vector3(x,.178,z),.081,Stock.IRON,Kit.METAL)
			b.beam(Vector3(x,1.934-z*.25,z),Vector3(side*1.211,2.489-z*.247,z),.053,PINE)
	b.canopy(Vector3(.0,2.891,-1.012),width+.073,2.054,color,.589)
	b.box(Vector3(.0,2.288,1.026),Vector3(width+.033,.084,.135),Kit.TIMBER,PINE)
	for i in 12:
		var x := (i-5.5)*.303
		var tint := color if i%2==0 else CANVAS
		b.oval(Vector3(x,2.225,1.042),Vector3(.155,.183,.032),tint,Kit.SOLID,6)
	b.box(Vector3(.0,.428,.185),Vector3(width-.131,.865,1.011),Kit.TIMBER,PINE)
	b.box(Vector3(.0,.856,.194),Vector3(width+.007,.104,1.167),Kit.TIMBER,CANVAS)
	for i in 15:
		b.box(Vector3((i-7)*.229,.475,.705),Vector3(.217,.705,.035),Kit.TIMBER,color if i%2 else color.lightened(.069))
	b.box(Vector3(.0,.098,.703),Vector3(width-.052,.093,.092),Kit.TIMBER,PINE)
	for x:float in [-1.441,-.723,.0,.723,1.441]:
		b.rod(Vector3(x,2.466,.873),Vector3(x,2.217,.873),.018,Stock.IRON,Kit.METAL,4)
		b.oval(Vector3(x,2.139,.873),Vector3(.061,.085,.069),Stock.CREAM,Kit.BULB)
	for i in 3:
		var point := Vector3((i-1)*1.117,.913,.263)
		_crate(b,point,variant+i)
	if variant%2:
		_scale(b,Vector3(1.237,1.153,-.184))
	else:
		_wheel(b,Vector3(-1.253,.377,.813))
		_wheel(b,Vector3(1.253,.377,.813))
	_stock.register("Kiosk%d" % variant,b)


func _crate(b:Kit,p:Vector3,variant:int) -> void:
	b.box(p+Vector3.UP*.071,Vector3(.963,.147,.763),Kit.TIMBER,Stock.DARK)
	for hand:int in [-1,1]:
		for i in 2:
			b.box(p+Vector3(.0,.061+i*.124,hand*.384),Vector3(1.03,.104,.048),Kit.TIMBER,PINE)
		b.box(p+Vector3(hand*.477,.121,.0),Vector3(.073,.253,.787),Kit.TIMBER,PINE)
	if variant%4==1:
		for i in 3:
			var at := p+Vector3(float(i-1)*.298,.31,.067*cos(i*3.))
			b.oval(at,Vector3(.174,.215,.336),MOSS.darkened(.316),Kit.FOLIAGE,8)
			for k in 3:
				b.oval(at+Vector3(.0,.0,(k-1)*.118),Vector3(.169,.219,.061),MOSS,Kit.FOLIAGE,5)
	else:
		for i in 14:
			var x := (i%4-1.5)*.211+_rng.randf_range(-.021,.03)
			var z := (floorf(float(i)/4)-1.)*.212
			var y := .235
			if i>=12:
				x += .193
				z = .085
				y += .156
			var shade:Color = FRUITS[variant%FRUITS.size()]
			b.oval(p+Vector3(x,y,z),Vector3(.117,.121,.109),shade.lightened(_rng.randf()*.155),Kit.BLOOM,5)


func _scale(b:Kit,p:Vector3) -> void:
	b.box(p,Vector3(.441,.194,.355),Kit.METAL,MINT)
	b.rod(p,p+Vector3.BACK*.239,.168,CANVAS,Kit.SOLID,12)
	b.beam(p+Vector3.BACK*.242,p+Vector3(.079,.127,.242),.023,Stock.IRON)
	b.rod(p+Vector3.UP*.166,p+Vector3.UP*.254,.129,Stock.IRON,Kit.METAL,8,.234)


func _wheel(b:Kit,p:Vector3) -> void:
	b.rod(p-Vector3.BACK*.071,p+Vector3.BACK*.071,.341,Stock.DARK,Kit.TIMBER,12)
	b.rod(p+Vector3.BACK*.069,p+Vector3.BACK*.084,.265,PINE,Kit.TIMBER,12)
	b.rod(p+Vector3.BACK*.081,p+Vector3.BACK*.128,.084,Stock.GOLD,Kit.METAL,8)


func _sunshade() -> void:
	var b := Kit.new()
	b.rod(Vector3.ZERO,Vector3.UP*.116,.433,Stock.IRON,Kit.METAL)
	b.rod(Vector3.UP*.09,Vector3.UP*2.816,.044,PINE,Kit.TIMBER)
	b.rod(Vector3.UP*.85,Vector3.UP*.93,.713,CANVAS,Kit.TIMBER,16)
	for i in 12:
		var a := Vector3(cos(i*PI/6.),.0,sin(i*PI/6.))
		var c := Vector3(cos((i+1)*PI/6.),.0,sin((i+1)*PI/6.))
		var top := Vector3.UP*2.788
		var left := Vector3.UP*2.321+a*1.565
		var right := Vector3.UP*2.321+c*1.565
		var tint := CANVAS if i%2 else RED
		b.quad(left,right,top,top,Vector3.UP+a*.279,Kit.SOLID,Vector2.ONE,tint)
		b.quad(left,right,top,top,Vector3.DOWN-a*.279,Kit.SOLID,Vector2.ONE,tint.darkened(.291))
		b.quad(left,right,right-Vector3.UP*.192,left-Vector3.UP*.192,a,Kit.SOLID,Vector2.ONE,tint)
		b.beam(top-Vector3.UP*.105,left,.022,PINE)
	for side:int in [-1,1]:
		var p := Vector3(side*.859,.0,.0)
		for x:float in [-.186,.186]:
			for z:float in [-.186,.186]:
				b.beam(p+Vector3(x,.0,z),p+Vector3(x*.84,.472,z*.84),.046,Stock.IRON)
		b.box(p+Vector3.UP*.473,Vector3(.512,.064,.512),Kit.TIMBER,PINE)
		b.box(p+Vector3(side*.214,.785,.0),Vector3(.062,.578,.512),Kit.TIMBER,PINE)
		b.rod(p*.473+Vector3.UP*.927,p*.473+Vector3.UP*1.133,.063,Stock.CREAM,Kit.SOLID,8)
	_stock.register("Bistro",b)

