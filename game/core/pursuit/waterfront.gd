extends RefCounted
## An upper carriageway over navigable water and an independent,
## lower promenade beside the moorings. Both rejoin before the viaduct.
const A:=preload("atelier.gd")
const Kit:=A.Kit
const Road:=A.Road
const Walk:=preload("ribbons.gd")
const RIVER:=-.719
const IRON:=Color("#36404a")
const STEEL:=Color("#257583")
const COPPER:=Color("#cb5135")
const WHITE:=Color("#fff1ce")
const BLUE:=Color("#236ab2")
const BRASS:=Color("#e6a033")
const DARK:=Color("#1d4354")
const PALE:=Color("#c9d6d1")
const ROPE:=Color("#a08562")
const RED:=Color("#ce3628")
const TEAK:=Color("#99603e")
const STONE:=Color("#89857a")
var stock:A
var road:Road
var _ferry:Node3D
var _base:=Vector3.ZERO
var _tram:Node3D
var _time:=.0


func build(store:A) -> void:
	stock=store
	road=store.road
	_deck()
	_towers()
	_promenade()
	_marina()
	_banks()
	_lighthouse()
	_railway()


func _deck() -> void:
	var b:=Kit.new()
	for s in range(444,654,3):
		var t:=s+3.
		var left:=road.median(s)-.918
		var width:=road.width(s)+4.986
		var next:=road.median(t)-.918
		var outer:=road.width(t)+4.986
		var p:=road.pos(s,maxf(.038,left),-.399)
		var q:=road.pos(t,maxf(.038,next),-.399)
		var r:=road.pos(s,width,-.399)
		var v:=road.pos(t,outer,-.399)
		b.quad(p,q,v,r,Vector3.DOWN,Kit.METAL,Vector2(1.,2.),DARK)
		b.beam(p,q,.384,STEEL,.379,Kit.METAL)
		b.beam(r,v,.355,STEEL,.356,Kit.METAL)
		b.beam(p,r,.174,DARK,.253,Kit.METAL)
		if s%18==0:
			for point in [p.lerp(r,.195),p.lerp(r,.815)]:
				var foot:=Vector3(point.x,RIVER-.9,point.z)
				b.rod(foot,point,.823,PALE,Kit.PLASTER,12,.582)
				b.rod(foot,foot+Vector3.UP*1.25,1.46,DARK,Kit.PLASTER,10,1.22)
				b.rod(point-Vector3.UP*.73,point,.671,STEEL,Kit.METAL,9,1.331)
			b.beam(p-Vector3.UP*.544,r-Vector3.UP*.544,.72,PALE,.94,Kit.PLASTER)
		if s%12==0:
			var post:=p+Vector3.UP*.637
			b.box(post,Vector3(.38,.78,.309),Kit.METAL,DARK)
			b.oval(post+Vector3.UP*.564,Vector3(.149,.165,.148),A.GOLD,Kit.BULB)
		if s%60==0:
			b.flush_draw(stock.group(s,A.FACADE),stock.paint,"BridgeDeck")
	b.finish(stock.group(651.,A.FACADE),stock.paint)


func _towers() -> void:
	var b:=Kit.new()
	for s in [487.,612.]:
		var base:=road.pos(s,9.31)
		b.frame(base,-road.heading(s))
		for side:int in [-1,1]:
			var x:=5.986*side
			b.box(Vector3(x,.591,.0),Vector3(1.217,1.472,1.514),Kit.PLASTER,PALE)
			b.box(Vector3(x,8.627,.0),Vector3(.794,17.156,1.077),Kit.METAL,STEEL)
			b.box(Vector3(x,8.704,.499),Vector3(.281,17.331,.128),Kit.METAL,COPPER)
			b.box(Vector3(x,8.704,-.499),Vector3(.281,17.331,.128),Kit.METAL,COPPER)
			b.box(Vector3(x,17.541,.0),Vector3(1.014,.773,1.251),Kit.METAL,DARK)
			b.oval(Vector3(x,18.027,.0),Vector3(.243,.262,.239),A.GOLD,Kit.BULB,8)
			for j in 4:
				b.box(Vector3(x,j*4.226+2.16,.0),Vector3(.891,.24,1.163),Kit.METAL,PALE)
			b.beam(Vector3(x,7.892,.0),Vector3(x*.418,13.131,.0),.467,STEEL)
		for height in [13.262,16.171]:
			b.box(Vector3(.0,height,.0),Vector3(12.04,.548,1.),Kit.METAL,STEEL)
			b.box(Vector3(.0,height,.526),Vector3(12.121,.187,.111),Kit.METAL,PALE)
		for j in 6:
			var x:=-5.856+j*1.958
			var y:=13.274 if j%2==0 else 16.182
			b.beam(Vector3(x,y,.0),Vector3(x+1.958,29.456-y,.0),.211,COPPER)
		b.box(Vector3(.0,12.716,.618),Vector3(8.166,1.479,.241),Kit.SOLID,DARK)
		stock.text(stock.group(s,A.FACADE),b,Vector3(.0,12.708,.747),"СОЛНЕЧНЫЙ БРОД",.591,WHITE,.0,117.)
		b.flush_draw(stock.group(s,A.FAR),stock.paint,"SteelTowers")
	b.frame(Vector3.ZERO)
	for side:int in [-1,1]:
		var x:=9.31+5.986*side
		var last:=Vector3.ZERO
		for section in [[446.,487.],[487.,612.],[612.,652.]]:
			var count:=25 if section[0]==487. else 9
			for i in range(count+1):
				var t:=i/float(count)
				var s:=lerpf(section[0],section[1],t)
				var lift:=0.
				if section[0]==487.:
					lift=16.866-13.822*4.*t*(1.-t)
				else:
					lift=1.054+15.812*pow(t if section[0]<487. else 1.-t,1.484)
				var offset:=maxf(x,road.median(s)+.126) if x>4. else minf(x,road.median(s)-.196)
				var point:=road.pos(s,maxf(.213,offset),lift)
				if i>0:
					b.rod(last,point,.104,COPPER,Kit.METAL,7,-1.,false)
					if i<count:
						var step:=road.pos(s,maxf(.213,offset),.723)
						b.rod(step,point,.039,STEEL,Kit.METAL,5,-1.,false)
						b.oval(step+Vector3.UP*.172,Vector3(.093,.152,.091),A.GOLD,Kit.BULB)
				last=point
	for i in range(434,660,14):
		var x:=minf(road.width(i)+1.514,16.57)
		if absf(i-538.)>4.3:
			stock.place("Lamp",i,x,Walk.WALK,PI,Vector3.ONE,A.LOCAL)
	b.finish(stock.group(530.,A.FAR),stock.paint)


func _promenade() -> void:
	var b:=Kit.new()
	for s in range(404,704,4):
		var w:=road.width(s)+4.735
		var pos:=road.pos(s,-w,Walk.WALK)
		var next:=road.pos(s+4.,-road.width(s+4.)-4.735,Walk.WALK)
		b.rod(pos-Vector3.UP*.061,pos+Vector3.UP*1.176,.076,DARK,Kit.METAL,6)
		b.oval(pos+Vector3.UP*1.164,Vector3.ONE*.126,BRASS,Kit.METAL)
		for lift in [.223,.721,1.098]:
			b.beam(pos+Vector3.UP*lift,next+Vector3.UP*lift,.067,DARK)
		if s%12==0:
			b.rod(pos-Vector3.RIGHT*.272,pos-Vector3.RIGHT*.272+Vector3.UP*.746,.209,DARK,Kit.METAL,8,.184)
			b.rod(pos-Vector3.RIGHT*.272+Vector3.UP*.737,pos-Vector3.RIGHT*.272+Vector3.UP*.856,.28,BRASS,Kit.METAL,8)
		if s%20==0:
			if absf(s-538.)>4.691:
				stock.place("Lamp",s,-road.width(s)-1.013,Walk.WALK)
			if absf(s-538.)>9.:
				stock.place("Planter",s+5.,-road.width(s+5.)-2.732,Walk.WALK,PI*.5,Vector3.ONE,A.DETAIL)
				stock.place("Seat",s+8.618,-road.width(s+8.618)-3.054,Walk.WALK,PI*.5,Vector3.ONE,A.DETAIL)
		if s%60==0:
			b.flush_draw(stock.group(s-20.,A.FACADE),stock.paint,"PierRail")
	for s in [431.,479.,589.,651.]:
		for j in 2:
			stock.place("Fruit",s+3.193*j,-road.width(s+3.193*j)-3.231,Walk.WALK,PI*.5)
	b.finish(stock.group(682.,A.FACADE),stock.paint)


func _marina() -> void:
	_boat()
	_skiff()
	for i in 6:
		var s:=439.+43.*i
		var offset:=-road.width(s)-7.424
		var p:=road.pos(s,offset)
		p.y=RIVER+.732
		var b:=Kit.new()
		var yaw:=-road.heading(s)
		b.frame(p,yaw)
		b.box(Vector3(-3.51,.0,.0),Vector3(16.18,.38,2.524),Kit.TIMBER,TEAK)
		for j in 6:
			for side:int in [-1,1]:
				var foot:=Vector3(-10.932+j*2.974,-1.683,.971*side)
				b.rod(foot,foot+Vector3.UP*2.423,.136,DARK,Kit.TIMBER,8)
				b.rod(foot+Vector3.UP*2.209,foot+Vector3.UP*2.443,.145,WHITE,Kit.SOLID,8)
		for j in 24:
			b.box(Vector3(-10.982+j*.642,.202,.0),Vector3(.61,.06,2.313),Kit.TIMBER,TEAK.lightened(.03*float(j%4)))
		b.finish(stock.group(s,A.FACADE),stock.paint)
		var harbor:=p+Basis(Vector3.UP,yaw)*Vector3(-6.413,-.732,7.31 if i%2==0 else -7.71)
		var model:="Launch" if i%2==0 else "Skiff"
		var scale:=Vector3.ONE*(1. if i%2==0 else 1.6)
		stock.stamp(model,s,Transform3D(Basis(Vector3.UP,yaw+(.119 if i%2 else PI-.083))*Basis.from_scale(scale),harbor),A.FACADE)
	for i in 9:
		var s:=476.+17.*i
		var offset:=(43.+15.*sin(i*3.44))*(1. if i%2==0 else -1.)
		var p:=road.pos(s,offset)
		p.y=RIVER
		var yaw:=i*.86
		stock.stamp("Skiff",s,Transform3D(Basis(Vector3.UP,yaw)*Basis.from_scale(Vector3.ONE*1.326),p),A.FACADE)
	_ferry=Node3D.new()
	_ferry.name="EveningCrossing"
	stock.group(522.,A.FAR).add_child(_ferry)
	_base=road.pos(527.,-54.)
	_base.y=RIVER
	_ferry.position=_base
	_ferry.rotation.y=2.84
	_ferry.scale=Vector3.ONE*2.35
	var mesh:=MeshInstance3D.new()
	mesh.mesh=stock.meshes["Launch"]
	_ferry.add_child(mesh)


func _boat() -> void:
	var b:=Kit.new()
	for side:int in [-1,1]:
		var x:=side*1.853
		var stern:=Vector3(x,.979,5.074)
		var bow:=Vector3(x,1.283,-3.717)
		var tip:=Vector3(.0,1.625,-6.831)
		var keel:=Vector3(x*.695,-.682,4.437)
		var aft:=Vector3(x*.672,-.568,-3.429)
		var low:=Vector3(.0,-.311,-5.419)
		var n:=Vector3.RIGHT*side
		b.quad(stern,bow,aft,keel,n,Kit.METAL,Vector2.ONE,DARK)
		b.quad(bow,tip,low,aft,n+Vector3.FORWARD*.731,Kit.METAL,Vector2.ONE,DARK)
		b.quad(stern,bow,tip,Vector3(.0,.953,5.074),Vector3.UP,Kit.TIMBER,Vector2.ONE,TEAK)
		b.beam(stern,bow,.199,RED)
		b.beam(bow,tip,.192,RED)
		b.beam(stern.lerp(keel,.314),bow.lerp(aft,.313),.132,WHITE)
		b.beam(bow.lerp(aft,.313),tip.lerp(low,.312),.121,WHITE)
		b.beam(stern+Vector3.UP*.596,bow+Vector3.UP*.596,.063,WHITE)
		b.beam(bow+Vector3.UP*.596,tip+Vector3.UP*.596,.062,WHITE)
		for i in 9:
			var end:=stern.lerp(bow,i/8.)
			b.rod(end,end+Vector3.UP*.609,.032,WHITE,Kit.SOLID,6)
			if i%3==0:
				b.rod(end+n*.089+Vector3.DOWN*.396,end+n*.278+Vector3.DOWN*.396,.351,A.INK,Kit.SOLID,10)
				b.rod(end+n*.266+Vector3.DOWN*.396,end+n*.287+Vector3.DOWN*.396,.193,DARK,Kit.SOLID,10)
		for j in 6:
			b.box(Vector3(side*1.377,2.371,-1.983+j*.902),Vector3(.116,.772,.681),Kit.METAL,A.INK)
			b.box(Vector3(side*1.438,2.384,-1.983+j*.902),Vector3(.038,.611,.55),Kit.METAL,Color("#456e84"))
		for j in 3:
			b.rod(Vector3(side*1.348,1.657,-1.784+j*1.806),Vector3(side*1.576,1.657,-1.784+j*1.806),.34,RED,Kit.SOLID,12)
			b.rod(Vector3(side*1.572,1.657,-1.784+j*1.806),Vector3(side*1.591,1.657,-1.784+j*1.806),.191,WHITE,Kit.SOLID,12)
	b.box(Vector3(.0,.312,4.737),Vector3(3.173,1.381,.539),Kit.METAL,DARK)
	b.box(Vector3(.0,1.993,.286),Vector3(2.754,1.939,5.742),Kit.PLASTER,WHITE)
	b.box(Vector3(.0,2.992,.281),Vector3(3.316,.284,6.381),Kit.METAL,STEEL)
	b.box(Vector3(.0,3.589,-1.04),Vector3(2.368,1.214,2.341),Kit.PLASTER,WHITE)
	b.box(Vector3(.0,3.783,-1.042),Vector3(2.457,.592,2.428),Kit.METAL,DARK)
	b.box(Vector3(.0,4.174,-1.024),Vector3(2.835,.144,2.988),Kit.SOLID,WHITE)
	b.rod(Vector3(.0,3.05,1.449),Vector3(.0,4.76,1.674),.498,RED,Kit.METAL,10,.396)
	b.rod(Vector3(.0,4.174,1.593),Vector3(.0,4.443,1.644),.446,WHITE,Kit.SOLID,10,.426)
	b.rod(Vector3(.0,4.709,1.674),Vector3(.0,4.923,1.697),.423,DARK,Kit.METAL,10)
	b.rod(Vector3(.0,2.537,.0),Vector3(.0,6.986,.0),.083,DARK,Kit.METAL,8,.037)
	b.box(Vector3(.0,5.835,.0),Vector3(2.412,.073,.074),Kit.METAL,STEEL)
	b.box(Vector3(.0,6.49,.727),Vector3(.083,.782,1.434),Kit.SOLID,RED)
	b.oval(Vector3(.0,6.99,.0),Vector3.ONE*.123,A.GOLD,Kit.BULB)
	stock.publish("Launch",b)


func _skiff() -> void:
	var b:=Kit.new()
	b.oval(Vector3(.0,.013,.0),Vector3(1.012,.423,3.283),RED,Kit.METAL,10)
	b.oval(Vector3(.0,.218,.0),Vector3(.989,.333,3.119),WHITE,Kit.METAL,10)
	b.rod(Vector3(.0,.24,.0),Vector3(.0,6.622,.0),.047,DARK,Kit.METAL,6,.026)
	var top:=Vector3(.0,6.426,.0)
	for side:int in [-1,1]:
		var foot:=Vector3(.163,1.033,2.583*side)
		var crease:=Vector3(.465,3.579,1.736*side)
		var lower:=Vector3(.0,1.03,.117*side)
		for dir:int in [-1,1]:
			b.quad(top,crease,foot,lower,Vector3.RIGHT*dir,Kit.SOLID,Vector2.ONE,WHITE if side>0 else A.GOLD)
		b.beam(top,foot,.018,DARK)
		b.beam(foot,lower,.055,TEAK)
	stock.publish("Skiff",b)


func _banks() -> void:
	for side:int in [-1,1]:
		var b:=Kit.new()
		for i in 6:
			var p:=Vector3(side*(106.46+sin(i*3.62)*12.644)+54.,RIVER,-382.-i*64.21)
			b.frame(p,side*-.109)
			b.oval(Vector3(side*56.,-5.41,.0),Vector3(48.,24.91+sin(i)*7.411,57.),
					Color("#366649"),Kit.SOLID,18)
			b.box(Vector3(side*4.,.44,.0),Vector3(66.8,2.146,72.),Kit.PLASTER,STONE)
			for j in 11:
				var twig:=b.world(Vector3(-side*(21.1+2.317*sin(j*4.33)),1.479,-29.71+j*6.236))
				var spread:=.81+.26*sin(j*3.799+i)
				var size:=Vector3(spread,spread*(1.+.377*sin(j*1.31)),spread)
				stock.stamp("Willow",520.,Transform3D(Basis(Vector3.UP,2.8*j)*Basis.from_scale(size),twig),A.FAR)
			for j in 3:
				var base:=b.world(Vector3(-side*12.,1.267,-22.036+j*22.11))
				var h:=.419+.273*absf(sin(i*5.54-j*2.15))
				stock.stamp("Distant%d"%((i+j)%3),530.,Transform3D(Basis(Vector3.UP,-side*PI*.5-.106)*
						Basis.from_scale(Vector3(1.11,h,.898)),base),A.FAR)
			if i%3==1:
				b.rod(Vector3(.0,1.61,.0),Vector3(.0,34.68,.0),.926,BRASS,Kit.METAL,8,.672)
				b.beam(Vector3(.0,29.,.0),Vector3(-side*23.27,39.03,5.18),.573,BRASS)
				b.beam(Vector3(.0,34.41,.0),Vector3(-side*23.27,39.03,5.18),.149,DARK)
				b.beam(Vector3(-side*22.7,38.74,5.011),Vector3(-side*22.7,20.816,5.011),.07,IRON)
				b.box(Vector3(-side*22.7,19.1,5.011),Vector3(4.822,3.45,2.771),Kit.METAL,COPPER)
		b.finish(stock.group(515.,A.FAR),stock.paint)


func _lighthouse() -> void:
	var b:=Kit.new()
	var pos:=road.pos(622.,-46.)
	pos.y=RIVER
	b.frame(pos)
	b.oval(Vector3(.0,-.848,.0),Vector3(10.416,2.371,9.622),STONE,Kit.PLASTER,12)
	for i in 7:
		b.rod(Vector3.UP*(.951+i*2.97),Vector3.UP*(.951+(i+1)*2.97),
				3.461-i*.236,RED if i%2==1 else WHITE,Kit.PLASTER,16,3.461-(i+1)*.236)
	b.rod(Vector3.UP*21.61,Vector3.UP*22.271,2.739,DARK,Kit.METAL,14)
	b.rod(Vector3.UP*22.32,Vector3.UP*24.57,1.479,A.GOLD,Kit.BULB,12)
	b.rod(Vector3.UP*24.69,Vector3.UP*26.572,2.365,STEEL,Kit.METAL,14,.241)
	for i in 12:
		var ray:=Vector3(cos(i*TAU/12.),.0,sin(i*TAU/12.))
		b.rod(ray*1.563+Vector3.UP*22.2,ray*1.563+Vector3.UP*24.8,.083,DARK,Kit.METAL,5)
		b.rod(ray*2.36+Vector3.UP*22.2,ray*2.36+Vector3.UP*23.14,.063,DARK,Kit.METAL,5)
		var next:=Vector3(cos((i+1)*TAU/12.),.0,sin((i+1)*TAU/12.))
		b.beam(ray*2.36+Vector3.UP*23.14,next*2.36+Vector3.UP*23.14,.076,WHITE)
	b.finish(stock.group(596.,A.FAR),stock.paint)


func _railway() -> void:
	var b:=Kit.new()
	var s:=858.
	b.frame(road.pos(s),-road.heading(s))
	for side:int in [-1,1]:
		var x:=side*10.977
		b.box(Vector3(x,3.528,.0),Vector3(2.841,7.649,8.941),Kit.BRICK,WHITE)
		b.box(Vector3(x,.813,.0),Vector3(3.426,1.771,9.162),Kit.PLASTER,STONE)
		b.box(Vector3(x,6.994,.0),Vector3(3.973,.764,9.246),Kit.PLASTER,PALE)
		b.box(Vector3(x,3.767,4.559),Vector3(1.521,2.717,.251),Kit.SOLID,A.PETROL)
		for k in 4:
			var y:=2.996+k*.527
			b.box(Vector3(x,y,4.71),Vector3(1.294,.183,.103),Kit.BULB,A.GOLD)
	b.box(Vector3(.0,7.553,.0),Vector3(52.,.684,8.687),Kit.METAL,DARK)
	for side:int in [-1,1]:
		var z:=side*4.21
		b.box(Vector3(.0,7.644,z),Vector3(51.93,1.183,.496),Kit.METAL,STEEL)
		b.box(Vector3(.0,8.611,z),Vector3(51.887,.271,.244),Kit.METAL,STEEL)
		b.box(Vector3(.0,7.193,z),Vector3(51.824,.168,.555),Kit.SOLID,A.GOLD)
		for j in 23:
			var x:=(j-11.)*2.244
			b.box(Vector3(x,8.234,z),Vector3(.141,1.39,.577),Kit.METAL,PALE)
			b.box(Vector3(x,7.084,side*3.716),Vector3(1.47,.142,.234),Kit.BULB,A.GOLD)
	for i in 4:
		b.box(Vector3((i-1.5)*4.243,7.15,.0),Vector3(.114,.42,7.923),Kit.METAL,STEEL)
	var parent:=stock.group(s,A.FACADE)
	b.box(Vector3(.0,7.72,4.562),Vector3(8.32,1.315,.293),Kit.SOLID,DARK)
	stock.text(parent,b,Vector3(.0,7.735,4.734),"К САДОВОМУ РЫНКУ",.534,A.WHITE,.0,99.)
	b.finish(parent,stock.paint)
	_tram=Node3D.new()
	_tram.name="Tram"
	parent.add_child(_tram)
	_tram.position=road.pos(s,.0,8.511)
	_tram.rotation.y=-road.heading(s)
	for i in 3:
		b=Kit.new()
		b.frame(Vector3((i-1)*15.074,.0,.0))
		b.box(Vector3(.0,1.804,.0),Vector3(14.801,3.481,2.959),Kit.METAL,A.VERMILION)
		b.box(Vector3(.0,2.508,.0),Vector3(14.877,1.781,3.033),Kit.PLASTER,WHITE)
		b.box(Vector3(.0,3.623,.0),Vector3(14.927,.359,3.191),Kit.METAL,STEEL)
		for j in 8:
			b.box(Vector3((j-3.5)*1.764,2.517,.0),Vector3(1.417,1.238,3.102),Kit.METAL,DARK)
		for side:int in [-1,1]:
			b.box(Vector3(5.437*side,.0,.0),Vector3(2.776,.848,2.577),Kit.METAL,DARK)
			b.beam(Vector3(side*1.513,3.826,.0),Vector3(.0,5.46,.0),.099,DARK)
		b.finish(_tram,stock.paint)


func advance(dt:float,s:float) -> void:
	_time+=dt
	_ferry.position=_base+Vector3(.0,.063*sin(_time*1.519),cos(_time*.126)*24.759)
	_ferry.rotation.z=.029*sin(_time*1.166)
	if s>647. and s<1011.:
		_tram.position=road.pos(858.,31.*sin(_time*.206),8.511)

