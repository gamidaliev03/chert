extends RefCounted

const Plan := preload("res://world/north/survey.gd")
const Kit := preload("res://world/north/batch.gd")
const Signs := preload("res://world/brod/wayfinding.gd")
const Trees := preload("res://world/brod/avenue_trees.gd")
const Birch := preload("res://art/canon_grove/birch.tscn")
const Pine := preload("res://art/canon_grove/pine.tscn")
const PENNANTS := [Kit.SCARLET,Kit.BRASS,Kit.LAGOON,Kit.CREAM,Kit.BLUE]
const WALK_TREES := [
	Vector2(-142.76,-100.34),Vector2(-117.88,-100.3),Vector2(-111.82,-95.81),
	Vector2(-78.23,-95.14),Vector2(-66.91,-100.31),Vector2(-51.31,-100.3),
	Vector2(-38.16,-100.25),Vector2(-24.15,-100.37),Vector2(-1.1,-100.32),
	Vector2(-156.9,-129.4),Vector2(-131.6,-129.39),Vector2(-104.,-129.43),
	Vector2(-82.,-129.58),Vector2(-63.,-129.46),Vector2(-27.,-129.41),
	Vector2(-17.,-129.43),Vector2(64.,-100.3),Vector2(85.,-100.39),
	Vector2(116.3,-100.42),Vector2(138.7,-100.3),
	Vector2(-122.93,-59.91),Vector2(-109.89,-59.86),Vector2(-100.13,-59.81),
	Vector2(-86.34,-59.87),Vector2(-73.42,-59.83),Vector2(-60.56,-59.84),
]
const GREEN := [
	Vector2(-123.,-87.),Vector2(-130.,-88.),Vector2(-161.,-85.),
	Vector2(-109.2,-84.7),Vector2(-79.8,-85.8),Vector2(-75.7,-82.3),
	Vector2(-52.46,-82.45),Vector2(-50.4,-76.1),Vector2(-40.8,-77.2),
	Vector2(-37.2,-88.),Vector2(-34.1,-68.9),Vector2(-17.,-77.3),
	Vector2(20.,-76.),Vector2(-146.22,-152.2),Vector2(-65.1,-144.5),
	Vector2(-19.,-97.),Vector2(67.,-91.),Vector2(98.,-96.),Vector2(117.,-92.1),
	Vector2(138.,-86.5),Vector2(59.,-68.8),Vector2(84.,-70.3),
	Vector2(-48.8,-8.4),Vector2(-41.1,-4.6),Vector2(-48.8,6.4),
	Vector2(-41.1,12.3),Vector2(-48.8,20.7),Vector2(-44.9,30.2)
]
const LANTERNS := [
	# pair of anchors per festoon. The cable rises with the roofline.
	[-155.,-151.8],[-139.37,-138.7],[-128.31,-126.68],[-117.38,-115.9],
	[-107.75,-106.1],[-96.48,-95.96],[-82.36,-81.64],[-68.11,-69.47],
	[-56.44,-58.31],[-37.78,-35.77],[-23.77,-22.31],[-3.91,-3.51],
	[9.81,11.22],[66.36,68.48],[92.7,94.36],[124.31,125.73]
]

var host:Node3D
var terrain
var finish:ShaderMaterial
var glow:ShaderMaterial


func build(parent:Node3D,regions,paint:ShaderMaterial,halo:ShaderMaterial) -> void:
	host = parent
	terrain = regions
	finish = paint
	glow = halo
	_plantings()
	_lighting()
	_signs()
	_approach()
	_embankment()


func _base(x:float,z:float) -> Vector3:
	return Vector3(x,Plan.walk_height(terrain,x,z),z)


func _plantings() -> void:
	var b := Kit.new()
	var count := 0
	var grove := Node3D.new()
	grove.name = "LimeWalk"
	host.add_child(grove)
	for p:Vector2 in WALK_TREES+GREEN:
		var pavement := count<WALK_TREES.size()
		count += 1
		var trunk := _base(p.x,p.y)
		if pavement:
			b.box(trunk+Vector3.DOWN*.071,Vector3(1.051,.244,1.051),Kit.PLASTER,Kit.BONE)
			b.box(trunk+Vector3.DOWN*.042,Vector3(.926,.195,.92),Kit.SOLID,Kit.INK)
		var needle := not pavement and count%3==2
		var size := .432+.046*cos(count*2.345) if pavement else .632+.121*cos(count*1.73)
		var art := (Pine if needle else Birch).instantiate() as Node3D
		art.position = trunk-Vector3.UP*(.114 if pavement else .258)
		art.rotation.y = count*2.37
		art.scale = Vector3.ONE*size
		grove.add_child(art)
	Trees.group(grove)
	b.publish(host,"TreeWells",finish,209.,false)


func _lighting() -> void:
	var main := Kit.new()
	var ribbons := Kit.new()
	for i in LANTERNS.size():
		var pair:Array = LANTERNS[i]
		var a := _base(pair[0],-108.49)
		var c := _base(pair[1],-100.51)
		if i in [4,5,6]:
			c = _base(pair[1],-89.88)
		var cap := _lantern(main,c,4.471 if i%2 else 4.81)
		# Split ribbons between the house wall and its lamp, above the camera.
		var start := a+Vector3(0.,5.558,-1.04)
		if i in [3,6,7,9,12,14]:
			start = _lantern(main,a,4.72)
		_festoon(ribbons,start,cap,i)
	for x:float in [-150.,-124.,-98.,-77.,-53.,-37.,-21.,8.,65.,92.,119.]:
		_lantern(main,_base(x,-134.59),3.763)
	for p:Vector2 in [Vector2(-121.,-89.45),Vector2(-22.,-78.61),Vector2(2.,-78.73),
			Vector2(85.,-72.448),Vector2(118.,-72.49)]:
		_lantern(main,_base(p.x,p.y),3.978)
	Kit.haloes(host,main.bulbs,1.86,glow)
	main.publish(host,"BrassLanterns",finish,245.)
	ribbons.publish(host,"Fiesta",finish,213.,false)


func _lantern(b:Kit,at:Vector3,h:float) -> Vector3:
	var tip := at+Vector3.UP*h
	b.rod(at+Vector3.DOWN*.18,at+Vector3.UP*.367,.146,Kit.INK,Kit.METAL,6,.103)
	b.rod(at+Vector3.UP*.35,tip,.077,Kit.INK,Kit.METAL,6,.052,false)
	b.rod(at+Vector3.UP*.361,at+Vector3.UP*.441,.104,Kit.BRASS,Kit.METAL,6)
	b.rod(tip-Vector3.UP*.232,tip-Vector3.UP*.121,.104,Kit.BRASS,Kit.METAL,6,.239)
	b.rod(tip-Vector3.UP*.115,tip+Vector3.UP*.24,.178,Kit.CREAM,Kit.BULB,6,.259)
	b.rod(tip+Vector3.UP*.24,tip+Vector3.UP*.448,.327,Kit.INK,Kit.METAL,6,.038)
	for i in 3:
		var wing := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/3.)
		b.beam(tip+wing*.171-Vector3.UP*.131,tip+wing*.277+Vector3.UP*.246,.041,Kit.INK)
	b.bulbs.append(tip)
	b.collider(at+Vector3.UP*h*.5,Vector3(.169,h,.169))
	return tip-Vector3.UP*.245


func _embankment() -> void:
	var rail := Kit.new()
	var details := Kit.new()
	# Keep the water steps, the path under the bridge and each street open.
	for row:Array in [
		[-129.82,-59.17,-97.17,-59.17],[-92.83,-59.17,-51.19,-59.17],
		[-96.83,-59.,-96.83,-45.05],[-93.17,-59.,-93.17,-45.05],
		[-129.82,-65.21,-129.82,-59.17],[-51.19,-65.21,-51.19,-59.17],
		[-128.82,-87.9,-128.82,-66.1],[-53.18,-98.6,-53.18,-89.39],
		[-53.18,-84.61,-53.18,-66.1]
	]:
		var a := Vector2(row[0],row[1])
		var z := Vector2(row[2],row[3])
		var spans := maxi(2,roundi(a.distance_to(z)/2.41))
		var previous:Vector3
		for i in spans+1:
			var foot := a.lerp(z,float(i)/spans)
			var p := _base(foot.x,foot.y)
			var main := a.y==z.y
			var upper := p+Vector3.UP*.927
			var deep := 5.7 if main and i%2==0 else .24
			var width := .285 if main else .094
			rail.box(p+Vector3.UP*(.964-deep)*.5,Vector3(width,deep+.964,width+.045),
				Kit.PLASTER if main else Kit.METAL,Kit.BONE if main else Kit.INK)
			rail.box(upper+Vector3.UP*.039,Vector3(width+.091,.11,width+.129),Kit.METAL,Kit.BRASS)
			if main and i%2==0:
				rail.box(p+Vector3(.0,-2.92,.16),Vector3(.401,5.82,.422),Kit.PLASTER,Kit.BONE)
			if i>0:
				rail.beam(previous+Vector3.UP*.909,p+Vector3.UP*.909,.107,Kit.LAGOON)
				rail.beam(previous+Vector3.UP*.211,p+Vector3.UP*.211,.082,Kit.INK)
				rail.barrier(previous,p,.947,.119)
				for j in 5:
					var center := previous.lerp(p,(j+.5)/5.)
					details.beam(center+Vector3.UP*.209,center+Vector3.UP*.905,.04,Kit.INK)
				if main and i%5==3:
					var mid := previous.lerp(p,.5)
					details.geraniums(mid+Vector3(.0,.631,.215),1.36,Kit.PINK if i%2 else Kit.SCARLET)
			previous = p
	for x:float in [-127.5,-115.6,-103.9,-90.4,-79.9,-66.8,-54.8]:
		_lantern(rail,_base(x,-59.58),4.157)
	for x:float in [-127.,-55.]:
		var side := 1. if x< -100. else -1.
		for z:float in [-68.42,-81.14]:
			_lantern(rail,_base(x+side*1.71,z),3.85)
	for x:float in [-119.41,-105.8,-82.92,-64.07]:
		rail.frame(_base(x,-59.94),.0)
		rail.bench(Vector3.ZERO,1.674)
	rail.frame(Vector3.ZERO)
	Kit.haloes(host,rail.bulbs,1.72,glow)
	rail.publish(host,"RiversideWalk",finish,229.)
	details.publish(host,"RiverRailings",finish,68.,false)


func _festoon(b:Kit,from:Vector3,to:Vector3,seed:int) -> void:
	var previous := from
	var count := ceili(from.distance_to(to)/.513)
	var normal := Vector3.UP.cross(to-from).normalized()
	var sag := .719 if count<23 else 1.033
	for i in range(1,count+1):
		var t := float(i)/count
		var end := from.lerp(to,t)+Vector3.DOWN*sag*4.*t*(1.-t)
		b.beam(previous,end,.02,Kit.INK)
		if i<count and i>1:
			var a := previous.lerp(end,.025)
			var c := previous.lerp(end,.951)
			if i%5==3:
				var middle := a.lerp(c,.5)
				b.oval(middle+Vector3.DOWN*.062,Vector3(.068,.088,.068),Kit.CREAM,Kit.BULB,4)
			else:
				var tip := a.lerp(c,.55)+Vector3.DOWN*(.497+.112*sin(i))+normal*(.098+.114*cos(i*1.844))
				var tint:Color = PENNANTS[posmod(seed+i*3,PENNANTS.size())]
				for face:int in [-1,1]:
					b.quad(a,c,tip,tip,normal*face,Kit.SOLID,Vector2.ONE,tint)
		previous = end


func _signs() -> void:
	var b := Kit.new()
	Signs._guide(b,host,finish,_base(-137.621,-100.42),PI,[
		["ЧАСОВАЯ ПЛ.",-1,Signs.BLUE],["СМОТРОВАЯ",-1,Signs.GREEN],["МОСТ",-1,Signs.WARM]])
	Signs._guide(b,host,finish,_base(-81.141,-100.51),.0,[
		["ЛИМОНАДНАЯ",-1,Signs.GREEN],["СОЛНЕЧНЫЙ МОСТ",1,Signs.WARM]])
	Signs._guide(b,host,finish,_base(-40.729,-108.174),.0,[
		["ЧАСОВАЯ ПЛ.",-1,Signs.BLUE],["СМОТРОВАЯ",-1,Signs.GREEN],["КОФЕ",1,Signs.WARM]])
	Signs._guide(b,host,finish,_base(-48.253,-100.57),PI,[
		["В ЦЕНТР",0,Signs.GREEN]])
	Signs._guide(b,host,finish,_base(-149.85,-134.65),.0,[
		["ЛИМОНАДНАЯ",1,Signs.GREEN],["СПУСК К МОСТУ",1,Signs.BLUE]])
	Signs._guide(b,host,finish,_base(-58.22,-100.48),PI,[
		["К НАБЕРЕЖНОЙ",0,Signs.GREEN],["СОЛНЕЧНЫЙ МОСТ",-1,Signs.BLUE]])
	Signs._guide(b,host,finish,_base(-98.36,-59.49),PI,[
		["СПУСК К ВОДЕ",0,Signs.WARM],["КАФЕ У РЕКИ",-1,Signs.GREEN]])
	Signs._guide(b,host,finish,_base(-6.97,-108.55),.0,[
		["ЭСТАКАДА",-1,Signs.BLUE],["К МОСТУ",-1,Signs.WARM]])
	Signs._guide(b,host,finish,_base(-.862,-129.46),.0,[
		["ЧАЙНАЯ УЛИЦА",1,Signs.GREEN],["К БАШНЕ",-1,Signs.BLUE]])
	Signs._guide(b,host,finish,_base(56.,-129.43),.0,[
		["ЧАСОВАЯ ПЛ.",-1,Signs.BLUE],["ЧАЙНАЯ",1,Signs.GREEN]])
	b.publish(host,"PromenadeSigns",finish,83.)


func _approach() -> void:
	var b := Kit.new()
	var line := Kit.new()
	Signs._guide(b,host,finish,_base(-41.801,-11.69),.0,[
		["ЗАРЕЧЬЕ",0,Signs.BLUE],["СМОТРОВАЯ",0,Signs.GREEN]])
	Signs._guide(b,host,finish,_base(-51.738,32.572),.0,[
		["СОЛНЕЧНЫЙ МОСТ",0,Signs.GREEN]])
	for j in 4:
		var z := -12.14+j*13.11
		var x := (-48.149 if j%2==0 else -41.867)-3.*smoothstep(20.,38.,z)
		var q := _base(x,z)
		var head := _lantern(b,q,4.62)
		if j==1 or j==3:
			var opposite := _lantern(b,_base(x-6.282,z),4.633)
			_festoon(line,head,opposite,j)
		var seat := _base(x,z+2.11)
		seat.y = Plan.earth(terrain,x,z+2.11)
		b.frame(seat,PI*.5 if j%2==0 else -PI*.5)
		b.bench(Vector3.ZERO,1.942)
		b.frame(Vector3.ZERO)
	Kit.haloes(host,b.bulbs,1.85,glow)
	b.publish(host,"SouthBoulevard",finish,173.)
	line.publish(host,"BridgeRibbons",finish,128.,false)
