extends RefCounted
## Planted pavements, curved lamps, flower stands, shelters and overhead
## runs of pennants. Keep the friends' marks and elevated spans unobstructed.
const A:=preload("atelier.gd")
const Road:=A.Road
const Kit:=A.Kit
const Walk:=preload("ribbons.gd")
const TILE:=Color("#d17741")
const IRON:=Color("#264354")
const STEEL:=Color("#68889a")
const LIME:=Color("#bad342")
const BARK:=Color("#98654c")
const OLIVE:=[Color("#35612b"),Color("#4f7a32"),Color("#77a02f"),Color("#9dae36")]
const MAPLE:=[Color("#958419"),Color("#d8a62b"),Color("#bb6b25"),Color("#e4b338")]
const FLOWERS:=[Color("#ff4062"),Color("#e8c133"),A.ROSE,A.WHITE]
const PAVILIONS:=[[-13.,1],[48.,-1],[159.,1],[269.,-1],[323.,1],[803.,-1],[906.,1]]
const SWAGS:=[-11.,25.,83.,154.,202.,248.,339.,368.,754.,794.,827.,893.,938.,979.,1011.,1061.,1091.,1129.,1161.,1175.]
var stock:A
var road:Road
var leaf:=ShaderMaterial.new()
var _rng:=RandomNumberGenerator.new()


func build(store:A) -> void:
	stock=store
	road=store.road
	_rng.seed=740406
	leaf.shader=preload("res://world/hill/leaf.gdshader")
	leaf.set_shader_parameter("leaves",preload("res://art/canon_grove/birch_birch_sprays.png"))
	leaf.set_shader_parameter("needles",preload("res://art/canon_grove/pine_pine_sprays.png"))
	leaf.set_shader_parameter("bark",preload("res://art/canon_grove/pine_pine_bark.png"))
	_tree(false)
	_tree(true)
	_riverside()
	_bed()
	_lamp()
	_shelter()
	_tables()
	for side:int in [-1,1]:
		_alley(side,-24.,391.)
		_alley(side,711.,1178.)
	for shelter:Array in PAVILIONS:
		var s:float=shelter[0]
		var dir:int=shelter[1]
		stock.place("Shelter",s,dir*(road.width(s)+2.296),Walk.WALK,-dir*PI*.5)
	for i in SWAGS.size():
		_flags(SWAGS[i],i)
	_wire(23.,316.,13)
	_wire(739.,940.,9)


func _tree(autumn:bool) -> void:
	var b:=Kit.new()
	var foot:=Vector3.DOWN*.289
	var crook:=Vector3(.177,1.616,-.129)
	var trunk:=Vector3(.438,3.47,.103)
	var crown:=trunk+Vector3(-.341,1.918,.091)
	b.rod(foot,crook,.321,BARK,Kit.TIMBER,8,.193)
	b.rod(crook,trunk,.214,BARK,Kit.TIMBER,8,.149)
	b.rod(trunk,crown,.156,BARK,Kit.TIMBER,7,.086)
	for i in 6:
		var t:=TAU*i/6.
		var p:=Vector3(sin(t),-.21,cos(t))*.583
		b.rod(p,crook*.427,.121,BARK,Kit.TIMBER,5,.087)
	var palette:=MAPLE if autumn else OLIVE
	for row in 3:
		var pivot:=trunk.lerp(crown,.624*row)-Vector3.UP*.89
		var count:=6 if row<2 else 4
		for i in count:
			var theta:=TAU*i/count+.739*row+_rng.randf_range(-.135,.135)
			var ray:=Vector3(cos(theta),.0,sin(theta))
			var perp:=Vector3(-ray.z,.0,ray.x)
			var length:=(3.17-row*.58)*_rng.randf_range(.85,1.162)
			var elbow:=pivot+ray*length*.54+Vector3.UP*_rng.randf_range(.326,.924)
			var tip:=pivot+ray*length+Vector3.UP*_rng.randf_range(1.016,1.842)
			b.rod(pivot,elbow,.117-row*.022,BARK,Kit.TIMBER,6,.064,false)
			b.rod(elbow,tip,.072,BARK,Kit.TIMBER,5,.036,false)
			for j in 3:
				var base:=elbow.lerp(tip,.314+j*.29)
				var end:=base+perp*((j-1)*.681)+Vector3.UP*_rng.randf_range(.187,.741)
				b.rod(base,end,.042,BARK,Kit.TIMBER,5,.014,false)
				for spray in 4:
					var yaw:=theta+spray*1.562+j*.273
					var angle:=_rng.randf_range(-.115,1.386)
					var width:=_rng.randf_range(1.143,2.078)
					var center:=end+ray*_rng.randf_range(-.438,.286)+perp*_rng.randf_range(-.423,.439)
					center.y+=_rng.randf_range(-.463,.286)
					var side:=Vector3(cos(yaw),.0,sin(yaw))*width*.5
					var direction:=Vector3(-sin(yaw),.0,cos(yaw))
					var up:=(Vector3.UP*cos(angle)+direction*sin(angle))*width
					var n:=(Vector3.UP+ray*.611+direction*.36).normalized()
					var tint:Color=palette[_rng.randi()%4]
					b.quad(center-side,center+side,center+side+up,center-side+up,n,spray%2,Vector2.ONE,tint)
	stock.publish("Maple" if autumn else "Linden",b,leaf)


func _bed() -> void:
	var b:=Kit.new()
	b.box(Vector3(.0,.18,.0),Vector3(2.451,.43,.829),Kit.PLASTER,TILE)
	b.box(Vector3(.0,.374,.0),Vector3(2.549,.103,.914),Kit.PLASTER,Color("#eda072"))
	b.box(Vector3(.0,.409,.0),Vector3(2.386,.072,.814),Kit.SOLID,Color("#58362c"))
	for i in 19:
		var x:=(i-9)*.12
		var shade:Color=OLIVE[i%4]
		var base:=Vector3(x,.464,.198*sin(i*1.834))
		b.oval(base,Vector3(.239,.197,.225),shade,Kit.FOLIAGE)
		var stem:=base+Vector3(.056,.218+.144*cos(i*2.72),.04)
		b.rod(base,stem,.017,shade,Kit.SOLID,5)
		for j in 2:
			var bud:=stem+Vector3(.069*j,.099*j,-.053*j)
			b.oval(bud,Vector3(.104,.091,.094),FLOWERS[(i+j)%4],Kit.BLOOM,6)
			b.oval(bud+Vector3(.0,.079,.051),Vector3.ONE*.037,A.GOLD,Kit.BLOOM,5)
	stock.publish("Planter",b)
	b=Kit.new()
	b.bench(Vector3.ZERO,1.927,false)
	b.box(Vector3(1.46,.32,-.061),Vector3(.424,.634,.45),Kit.METAL,A.PETROL)
	b.box(Vector3(1.46,.637,-.061),Vector3(.479,.079,.496),Kit.METAL,A.INK)
	b.box(Vector3(1.46,.679,-.061),Vector3(.309,.019,.314),Kit.SOLID,Color("#302825"))
	stock.publish("Seat",b)


func _lamp() -> void:
	var b:=Kit.new()
	b.rod(Vector3.DOWN*.26,Vector3.UP*.513,.188,IRON,Kit.METAL,8,.113)
	b.rod(Vector3.UP*.361,Vector3.UP*5.946,.109,IRON,Kit.METAL,8,.052)
	for h in [.483,1.183,4.691,5.363]:
		b.rod(Vector3.UP*h,Vector3.UP*(h+.064),.118,A.BRASS,Kit.METAL,8)
	var last:=Vector3.UP*5.472
	for i in 11:
		var t:=(i+1.)/11.
		var q:=Vector3(1.929*t,5.472+.792*sin(PI*t)+.219*t,.0)
		b.beam(last,q,.082,IRON)
		last=q
	b.beam(Vector3.UP*5.498,Vector3(1.011,6.356,.0),.047,A.BRASS)
	b.beam(last,last+Vector3.DOWN*.229,.064,IRON)
	b.rod(last+Vector3.DOWN*.451,last+Vector3.DOWN*.219,.391,A.PETROL,Kit.METAL,10,.078)
	b.rod(last+Vector3.DOWN*.495,last+Vector3.DOWN*.446,.416,A.GOLD,Kit.BULB,10)
	b.oval(last+Vector3.DOWN*.488,Vector3(.29,.179,.284),Color("#ffe5a1"),Kit.BULB,8)
	b.beam(Vector3(-.091,4.431,.0),Vector3(-1.043,4.431,.0),.062,IRON)
	b.box(Vector3(-.586,3.684,.0),Vector3(.884,1.421,.038),Kit.SOLID,A.PETROL)
	b.box(Vector3(-.586,3.059,.0),Vector3(.897,.167,.053),Kit.SOLID,A.GOLD)
	b.oval(Vector3(-.586,3.811,.0),Vector3(.319,.32,.057),A.GOLD,Kit.SOLID,10)
	b.oval(Vector3(-.586,3.811,.0),Vector3(.279,.279,.073),A.VERMILION,Kit.BLOOM,8)
	stock.publish("Lamp",b)


func _shelter() -> void:
	var b:=Kit.new()
	for side:int in [-1,1]:
		for z in [-.716,.669]:
			b.box(Vector3(side*2.311,1.346,z),Vector3(.099,2.751,.133),Kit.METAL,IRON)
		b.box(Vector3(side*2.312,.115,.0),Vector3(.214,.32,1.621),Kit.PLASTER,STEEL)
	b.box(Vector3(.0,1.207,-.794),Vector3(4.653,2.372,.09),Kit.METAL,Color("#4d888b"))
	b.box(Vector3(.0,2.635,.0),Vector3(5.229,.172,2.188),Kit.METAL,A.INK)
	b.box(Vector3(.0,2.729,.0),Vector3(5.346,.099,2.289),Kit.METAL,A.GOLD)
	b.box(Vector3(.0,2.551,.893),Vector3(4.327,.073,.167),Kit.BULB,A.MILK)
	b.box(Vector3(1.451,1.433,-.689),Vector3(1.164,1.665,.127),Kit.SOLID,A.INK)
	b.box(Vector3(1.451,1.433,-.618),Vector3(1.041,1.565,.044),Kit.SOLID,A.MILK)
	for line in 4:
		var tint:Color=[A.VERMILION,A.PETROL,A.SKY,A.GOLD][line]
		b.box(Vector3(1.451,1.999-line*.313,-.577),Vector3(.805,.061,.033),Kit.SOLID,tint)
		for i in 4:
			b.box(Vector3(1.151+i*.2,1.867-line*.313,-.575),Vector3(.117,.032,.034),Kit.SOLID,IRON)
	b.bench(Vector3(-.628,.0,-.217),2.599,false)
	b.rod(Vector3(-2.864,.0,.557),Vector3(-2.864,3.423,.557),.056,STEEL,Kit.METAL,8)
	b.box(Vector3(-2.864,3.071,.557),Vector3(.121,1.,.821),Kit.METAL,A.SKY)
	b.box(Vector3(-2.864,3.071,.557),Vector3(.147,.718,.653),Kit.SOLID,A.WHITE)
	b.box(Vector3(-2.864,3.071,.557),Vector3(.169,.296,.484),Kit.SOLID,IRON)
	b.box(Vector3(-2.864,3.142,.557),Vector3(.176,.103,.381),Kit.SOLID,A.WHITE)
	stock.publish("Shelter",b)


func _tables() -> void:
	var b:=Kit.new()
	for x in [-1.,1.]:
		b.box(Vector3(x*.847,.439,.0),Vector3(.081,.841,.617),Kit.METAL,IRON)
	b.box(Vector3(.0,.837,.0),Vector3(2.434,.159,.982),Kit.TIMBER,TILE)
	for j in 3:
		var x:=(j-1)*.772
		b.box(Vector3(x,.949,.0),Vector3(.721,.233,.784),Kit.TIMBER,Color("#c48950"))
		for k in 8:
			var at:=Vector3(x+(k%3-1)*.203,1.098+.027*float(k%2),(.0+floori(k/3.)-1.)*.221)
			b.oval(at,Vector3(.124,.119,.117),[A.VERMILION,A.GOLD,LIME][j],Kit.BLOOM,6)
			b.oval(at+Vector3(.051,.094,.0),Vector3(.048,.022,.037),A.LEAF,Kit.FOLIAGE)
		b.box(Vector3(x,.91,.418),Vector3(.364,.191,.031),Kit.SOLID,A.MILK)
		for tick in 3:
			b.box(Vector3(x+(tick-1)*.079,.909,.443),Vector3(.041,.081,.021),Kit.SOLID,A.INK)
	for side:int in [-1,1]:
		b.rod(Vector3(side*1.274,.0,-.363),Vector3(side*1.274,2.644,-.363),.057,TILE,Kit.TIMBER,7)
	b.canopy(Vector3(.0,2.579,-.567),2.841,1.339,A.VERMILION,.359)
	b.box(Vector3(.0,2.581,-.515),Vector3(2.73,.123,.192),Kit.TIMBER,IRON)
	stock.publish("Fruit",b)


func _free(s:float,side:int,margin:float) -> bool:
	for i in Road.FRIENDS.size():
		if absf(s-Road.FRIENDS[i])<margin+3. and (i==1 or road.side_at(i,s,.0)==side):
			return false
	for shelter:Array in PAVILIONS:
		if shelter[1]==side and absf(s-shelter[0])<margin+3.2:
			return false
	for arch in [302.,738.,858.,1146.]:
		if absf(s-arch)<margin+2.7:
			return false
	return true


func _alley(side:int,from:float,to:float) -> void:
	var s:=from+(2.82 if side<0 else .0)
	var row:=0
	while s<to:
		var heading:=-side*PI*.5
		var market:=s>930.
		var edge:=road.width(s)
		if _free(s,side,.773) and absf(s-538.)>4.7:
			stock.place("Lamp",s,side*(edge+.793),Walk.WALK,PI if side>0 else .0)
		var tree:=s+6.53
		if _free(tree,side,1.17):
			var tone:="Maple" if posmod(row+side,4)==1 else "Linden"
			var xy:=_rng.randf_range(.796,1.046)
			var h:=_rng.randf_range(.907,1.317)
			stock.place(tone,tree,side*(road.width(tree)+1.984),Walk.WALK,_rng.randf_range(-PI,PI),
					Vector3(xy,h,xy),A.LOCAL)
			if s<.0 or row%4==0:
				stock.place("Planter",tree+.448,side*(road.width(tree)+.824),Walk.WALK,heading,Vector3.ONE,A.DETAIL,true)
		var bench:=s+12.2
		if _free(bench,side,1.613):
			var id:="Seat" if row%2==1 else "Planter"
			stock.place(id,bench,side*(road.width(bench)+2.519),Walk.WALK,heading,Vector3.ONE,A.DETAIL,true)
		if market or (row%3==2 and s>45.):
			for k in (3 if market else 1):
				var table:=s+1.846+k*4.482
				if _free(table,side,1.664):
					stock.place("Fruit",table,side*(road.width(table)+(4.6 if market else 3.802)),Walk.WALK,
							heading,Vector3.ONE,A.DETAIL)
		s+=_rng.randf_range(15.9,19.4)
		row+=1


func _flags(s:float,i:int) -> void:
	var b:=Kit.new()
	var edge:=road.width(s)+1.175
	b.frame(road.pos(s),-road.heading(s))
	var tint:Color=[A.PETROL,A.VERMILION,A.GOLD,A.SKY,A.ROSE][i%5]
	var top:=8.361 if s<970. else 7.772
	for side:int in [-1,1]:
		var x:=edge*side
		b.rod(Vector3(x,.0,.0),Vector3(x,top+.211,.0),.076,A.INK,Kit.METAL,7,.044)
		b.oval(Vector3(x,top+.221,.0),Vector3.ONE*.121,A.GOLD,Kit.BULB)
	var count:=21
	var last:=Vector3(-edge,top,.0)
	for j in count:
		var t:=(j+1.)/count
		var to:=Vector3(edge*(t*2.-1.),top-1.297*4.*t*(1.-t),.0)
		b.beam(last,to,.027,IRON)
		var a:=last.lerp(to,.097)
		var c:=last.lerp(to,.897)
		var low:=last.lerp(to,.554)+Vector3(.097,-.733-.11*cos(j*2.),.075*sin(j*2.5))
		var color:Color=[tint,A.MILK,A.GOLD,A.VERMILION,A.PETROL,A.WHITE][posmod(i+j,6)]
		for side:int in [-1,1]:
			b.quad(a,c,low,low,Vector3.BACK*side,Kit.SOLID,Vector2.ONE,color)
		b.oval(to+Vector3.DOWN*.037,Vector3.ONE*.078,A.GOLD,Kit.BULB,5)
		last=to
	b.finish(stock.group(s,A.LOCAL),stock.paint)


func _wire(start:float,end:float,pieces:int) -> void:
	var b:=Kit.new()
	for i in pieces:
		var s:=lerpf(start,end,i/float(pieces))
		var t:=lerpf(start,end,(i+1.)/pieces)
		for side:int in [-1,1]:
			var pos:=road.pos(s,side*11.815,7.732)
			var end_pos:=road.pos(t,side*11.815,7.732)
			b.rod(pos-Vector3.UP*7.772,pos+Vector3.UP*.243,.078,IRON,Kit.METAL,6,.054)
			for j in 4:
				var u:=j*.25
				var v:=u+.25
				var a:=pos.lerp(end_pos,u)+Vector3.DOWN*.383*sin(PI*u)
				var z:=pos.lerp(end_pos,v)+Vector3.DOWN*.383*sin(PI*v)
				b.beam(a,z,.029,IRON)
		b.flush_draw(stock.group(s,A.LOCAL),stock.paint,"Wires",false)
	b.finish(stock.host,stock.paint)


func _riverside() -> void:
	# A low-poly riverbank silhouette with cut-out leaves instead of
	# solid domes that would hide the openings between the boatyards.
	var b:=Kit.new()
	b.rod(Vector3.DOWN*.36,Vector3.UP*6.753,.272,BARK,Kit.TIMBER,6,.117)
	for i in 15:
		var angle:=i*2.351
		var side:=Vector3(cos(angle),.0,sin(angle))*2.991
		var dir:=Vector3(-side.z,.0,side.x)
		var base:=Vector3.UP*(1.21+.236*i)+dir*sin(i*2.48)*.549
		var up:=Vector3.UP*(5.428+.16*i)+dir*.617
		b.quad(base-side,base+side,base+side+up,base-side+up,Vector3.UP, i%2,Vector2.ONE,OLIVE[i%4])
	stock.publish("Willow",b,leaf)

