extends RefCounted

## A municipal hill race. Keep the numbers and the corners legible at full
## speed. Poles and ironwork are behind the edge of the actual running lane.
const Kit := preload("res://world/brod/urban_mesh.gd")
const Stock := preload("res://world/hill/stock.gd")
const Road := preload("res://sim/market_road.gd")
const Side := preload("res://world/hill/causeway.gd")
const PAINT := [Color("#477a44"),Color("#14767e"),Color("#414378")]
const PENNANTS := [Stock.RED,Stock.GOLD,Stock.TEAL,Stock.RED,Stock.CREAM,Stock.GOLD,Stock.MINT]
var road:Road
var stock:Stock
var _pennants := ShaderMaterial.new()


func build(depot:Stock) -> void:
	stock = depot
	road = stock.road
	_pennants.shader = preload("res://world/hill/pennants.gdshader")
	_standard()
	_lamp()
	_arrows()
	for end:bool in [false,true]:
		_arch(end)
	for side:int in [-1,1]:
		_barrier(side)
		_corners(side)
	var spacing:float = [48.,32.,43.][road.id]
	var next := 15.
	var i := 0
	while next<road.length-14.:
		_bunting(next,-1. if i%2 else 1.,i)
		i += 1
		next += spacing+sin(i*1.64)*5.
	_bunting(road.length+13.,1.,7)
	_bunting(road.length+33.,-1.,6)


func _standard() -> void:
	var post := Kit.new()
	var ink := Stock.IRON
	post.rod(Vector3.ZERO,Vector3.UP*.666,.094,ink,Kit.METAL,8,.071)
	post.rod(Vector3.UP*.419,Vector3.UP*.586,.085,Stock.CREAM,Kit.SOLID,8)
	post.rod(Vector3.UP*.588,Vector3.UP*.639,.093,Stock.GOLD,Kit.METAL,8)
	post.oval(Vector3.UP*.71,Vector3(.102,.067,.102),ink,Kit.METAL,6)
	stock.register("Reflector",post)


func _barrier(side:int) -> void:
	var board := Kit.new()
	var shade := [Color("#6d513b"),Stock.TEAL,Stock.IRON][road.id] as Color
	var next := -23.
	var index := 0
	while next<road.length+40.:
		var finish := minf(road.length+40.,next+2.42)
		var edge := (road.span+.165)*side
		var a := road.pos(next,edge,Side.KERB+.329)
		var b := road.pos(finish,edge,Side.KERB+.329)
		var rail := 2 if road.id==1 else 1
		# Rounded top rail and intermittent double bars facing the crowds.
		if road.id==0 and next<road.length-52.:
			board.beam(a,b,.099,shade,.093,Kit.TIMBER)
		else:
			board.beam(a,b,.074,shade,.083,Kit.METAL)
			if rail==2:
				board.beam(a-Vector3.UP*.148,b-Vector3.UP*.148,.039,shade)
		stock.street("Reflector",next,edge,Side.KERB-.012,.0,Vector3.ONE,Stock.MIDDLE,true)
		if index%6==(0 if side<0 else 3) and absf(next)>3. and absf(next-road.length)>3.:
			stock.reserve(side,next,.833)
			stock.street("QuayLantern",next,side*(road.span+.771),Side.WALK,-side*PI*.5,Vector3.ONE,Stock.MIDDLE)
		if index%23==22 or finish>=road.length+40.:
			board.flush_draw(stock.group(floori(next/Stock.STRETCH),Stock.MIDDLE),stock.paint,"ContestRail")
		index += 1
		next = finish
	board.finish(stock.parent,stock.paint)


func _lamp() -> void:
	var b := Kit.new()
	var color := Stock.IRON
	b.rod(Vector3.DOWN*.167,Vector3.UP*.73,.19,color,Kit.METAL,8,.114)
	b.rod(Vector3.UP*.62,Vector3.UP*4.48,.085,color,Kit.METAL,8,.049)
	for y:float in [.13,.49,.687,3.61,3.78,4.38]:
		b.rod(Vector3.UP*y,Vector3.UP*(y+.083),.135 if y<1. else .094,color if y!=.687 else Stock.GOLD,Kit.METAL)
	b.oval(Vector3.UP*4.511,Vector3.ONE*.093,Stock.GOLD,Kit.METAL)
	var joint := Vector3(0.,3.826,0.)
	b.beam(joint,joint+Vector3.BACK*.887,.066,color)
	var p := joint-Vector3.UP*.697
	for i in 7:
		var a := i*PI/12.
		var q := joint+Vector3(0.,-.694+.65*sin(a),.682-.682*cos(a))
		b.rod(p,q,.025,color,Kit.METAL,6)
		p = q
	b.rod(joint+Vector3.BACK*.709,joint+Vector3(.0,.16,.709),.123,color)
	var bulb := joint+Vector3(0.,.175,.709)
	b.rod(bulb,bulb+Vector3.UP*.5,.128,Color("#ffda8b"),Kit.BULB,6,.234)
	b.rod(bulb+Vector3.UP*.5,bulb+Vector3.UP*.532,.281,color,Kit.METAL,6)
	b.rod(bulb+Vector3.UP*.532,bulb+Vector3.UP*.748,.271,color,Kit.METAL,6,.034)
	b.oval(bulb+Vector3.UP*.765,Vector3.ONE*.062,Stock.GOLD,Kit.METAL)
	for i in 6:
		var turn := Vector3(cos(i*PI/3.),.0,sin(i*PI/3.))
		b.beam(bulb+turn*.13,bulb+Vector3.UP*.522+turn*.237,.027,color)
	stock.register("QuayLantern",b)


func _arrows() -> void:
	for hand:int in [-1,1]:
		var b := Kit.new()
		for side:int in [-1,1]:
			b.box(Vector3(side*.509,.687,.0),Vector3(.067,1.63,.067),Kit.METAL,Stock.IRON)
		b.box(Vector3(.0,1.441,.0),Vector3(1.573,1.197,.138),Kit.METAL,Stock.IRON)
		b.box(Vector3(.0,1.441,.072),Vector3(1.483,1.116,.055),Kit.SOLID,Stock.GOLD)
		for x:float in [-.35,.35]:
			for dy:int in [-1,1]:
				b.beam(Vector3(x-.231*hand,1.44+.427*dy,.116),Vector3(x+.19*hand,1.44,.116),.19,Stock.IRON,.068)
		stock.register("Bend%d" % hand,b)


func _corners(side:int) -> void:
	var gap := 0.
	var hand := -side
	for i in range(12,int(road.length)-10,2):
		var s := float(i)
		if s>gap and road.curvature(s)*hand>.0178:
			stock.reserve(side,s,1.554)
			stock.street("Bend%d" % hand,s,side*(road.span+.856),Side.WALK,hand*.49)
			gap = s+5.99
	for remaining:int in [100,50]:
		var s := road.length-remaining
		stock.reserve(side,s,1.032)
		var b := Kit.new()
		b.frame(road.pos(s,side*(road.span+.974),Side.WALK),-road.yaw(s)-side*.256)
		b.rod(Vector3.DOWN*.26,Vector3.UP*2.46,.066,Stock.IRON,Kit.METAL)
		b.box(Vector3(.0,2.53,.0),Vector3(1.62,.966,.141),Kit.METAL,Stock.CREAM)
		b.box(Vector3(.0,2.53,.083),Vector3(1.517,.873,.051),Kit.SOLID,Stock.RED)
		var owner := stock.group(floori(s/Stock.STRETCH),Stock.MIDDLE)
		var notice := b.sign_text(owner,Vector3(.0,2.53,.126),str(remaining)+" м",.343,Stock.CREAM)
		notice.visibility_range_end = 88.
		b.finish(owner,stock.paint)


func _bunting(s:float,side:float,pattern:int) -> void:
	var b := Kit.new()
	var line := Kit.new()
	stock.reserve_post(-1,s-1.3*side)
	stock.reserve_post(1,s+1.3*side)
	var left := road.pos(s-1.3*side,-7.12,9.19)
	var right := road.pos(s+1.3*side,7.12,9.29)
	for p in [left,right]:
		b.rod(p-Vector3.UP*9.68,p+Vector3.UP*.25,.086,Stock.IRON,Kit.METAL,8,.051)
		b.oval(p+Vector3.UP*.295,Vector3.ONE*.113,Stock.GOLD,Kit.METAL)
	var start := left
	var count := 21
	for i in count:
		var t := float(i+1)/count
		var point := left.lerp(right,t)-Vector3.UP*sin(t*PI)*1.22
		b.beam(start,point,.019,Stock.IRON)
		var a := start.lerp(point,.095)
		var c := start.lerp(point,.905)
		var d := start.lerp(point,.5)+Vector3(.097,-.736+.085*cos(i*1.2),.125)
		var tint:Color = PENNANTS[(pattern+i)%PENNANTS.size()]
		line.quad(a,c,d,d,Vector3.BACK,Kit.SOLID,Vector2.ONE,tint)
		var n := line.uv.size()
		line.uv[n-4] = Vector2.ZERO
		line.uv[n-3] = Vector2.RIGHT
		line.uv[n-2] = Vector2(.5,1.)
		line.uv[n-1] = Vector2(.5,1.)
		if i%2==0:
			b.oval(point-Vector3.UP*.087,Vector3(.063,.09,.063),Stock.CREAM,Kit.BULB)
		start = point
	var parent := stock.group(floori(s/Stock.STRETCH),Stock.MIDDLE)
	b.finish(parent,stock.paint)
	line.finish(parent,_pennants)


func _arch(end:bool) -> void:
	var s := road.length if end else .0
	var b := Kit.new()
	var parent := stock.group(floori(s/Stock.STRETCH),Stock.FAR)
	var color:Color = PAINT[road.id]
	b.frame(road.center(s),-road.yaw(s))
	var post := road.span+.883
	for side:int in [-1,1]:
		stock.reserve(side,s,1.44)
		var p := Vector3(side*post,.0,.0)
		b.box(p+Vector3.UP*.75,Vector3(1.17,1.56,1.17),Kit.PLASTER,Stock.IRON)
		b.box(p+Vector3.UP*1.49,Vector3(1.22,.235,1.22),Kit.SOLID,Stock.GOLD)
		b.box(p+Vector3.UP*4.86,Vector3(.97,6.96,.83),Kit.METAL,color)
		b.box(p+Vector3(0.,3.91,.422),Vector3(.771,4.47,.052),Kit.SOLID,Stock.CREAM)
		for row in 11:
			for col in 2:
				var at := p+Vector3((float(col)-.5)*.388,1.893+row*.388,.469)
				if (row+col)%2==0:
					b.box(at,Vector3(.389,.39,.052),Kit.SOLID,Stock.IRON)
		for i in 4:
			var direction := Vector3.BACK*.487
			var bulb := p+Vector3.UP*(6.48+i*.402)+direction
			b.rod(bulb-Vector3.BACK*.11,bulb,.17,Stock.IRON,Kit.METAL,12)
			b.oval(bulb,Vector3(.139,.14,.083),Stock.GOLD if i%2 else Stock.CREAM,Kit.BULB,8)
		b.beam(p+Vector3.UP*8.64,p+Vector3(-side*.28,10.391,0.),.044,Stock.GOLD)
		var top := p+Vector3(-side*.28,10.391,0.)
		var corner := top+Vector3(.98*side,-.259,.13)
		var tail := corner+Vector3(.13*side,-.744,.17)
		b.quad(top,corner,tail,top+Vector3(.04*side,-.728,.0),Vector3.BACK,Kit.SOLID,Vector2.ONE,Stock.RED)
		b.quad(top,corner,tail,top+Vector3(.04*side,-.728,.0),Vector3.FORWARD,Kit.SOLID,Vector2.ONE,Stock.RED)
		b.box(p+Vector3.UP*8.6,Vector3(1.14,1.512,.98),Kit.METAL,color)
	b.box(Vector3(.0,8.56,.0),Vector3(post*2.+1.43,1.512,.867),Kit.SOLID,color)
	for y:float in [7.861,9.245]:
		b.box(Vector3(.0,y,.441),Vector3(post*2.+1.43,.116,.111),Kit.METAL,Stock.GOLD)
		for i in 37:
			b.oval(Vector3((i-18)*.352,y,.51),Vector3.ONE*.045,Stock.CREAM,Kit.BULB)
	for side:int in [-1,1]:
		for row in 2:
			for col in 5:
				var at := Vector3(side*(3.091+col*.462),8.56+(.5-row)*.463,.451)
				b.box(at,Vector3(.463,.465,.046),Kit.SOLID,Stock.CREAM if (row+col)%2==0 else Stock.IRON)
	b.box(Vector3(.0,9.668,.0),Vector3(7.63,.881,.35),Kit.SOLID,Stock.RED)
	b.box(Vector3(.0,10.106,.0),Vector3(7.77,.097,.435),Kit.SOLID,Stock.GOLD)
	var text := "ФИНИШ" if end else "СТАРТ"
	b.sign_text(parent,Vector3(.0,8.516,.512),text,.905,Stock.CREAM,.0,3).visibility_range_end = 197.
	b.sign_text(parent,Vector3(.0,9.644,.201),Road.NAMES[road.id].to_upper(),.435,Stock.CREAM).visibility_range_end = 155.
	b.finish(parent,stock.paint)

