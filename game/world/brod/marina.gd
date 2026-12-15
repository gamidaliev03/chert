extends Node3D

## The promenade is streamed with the same terrain cell as the bay. Permanent
## story props live on the parent quay and stay independent of scenery LOD.
const Kit := preload("res://world/brod/urban_mesh.gd")
const Ground := preload("res://world/region_terrain.gd")
const TreePine := preload("res://art/canon_grove/pine.tscn")
const TreeBirch := preload("res://art/canon_grove/birch.tscn")
const CREAM := Color("#fff1d5")
const PINE := Color("#21776d")
const INK := Color("#25434a")
const CLAY := Color("#c04d34")
const GOLD := Color("#ffbd4c")
const RED := Color("#e84d36")
const STONE := Color("#a4907b")
const WOOD := Color("#985933")
const CAP := Color("#ca8b55")
const SKY := Color("#6197ab")
const LIGHTHOUSE := Vector2(402.55,1538.75)
const BEACON_SCALE := .754
const BUOY := Color("#ff6429")
var _hour_hand: Node3D
var _minute_hand: Node3D
var _lamps: Array[OmniLight3D] = []
var _signal := ShaderMaterial.new()


func build(ground: Ground,paint: ShaderMaterial,deck: ShaderMaterial,glow: ShaderMaterial) -> void:
	name = "SouthEmbankment"
	var b := Kit.new()
	var floor_mesh := Kit.new()
	_promenade(b,floor_mesh,ground)
	_station(b,paint)
	_light(b,ground)
	_boathouse(b)
	_pavilion(b)
	_trees(ground)
	preload("res://world/brod/avenue_trees.gd").group(self)
	_sea_wall(b)
	preload("res://world/brod/wayfinding.gd").bus(b,self,paint,Vector3(364.668,.097,1535.63),"ЮЖНАЯ",PI)
	Kit.haloes(self,b.bulbs,1.62,glow)
	b.finish(self,paint)
	floor_mesh.finish(self,deck)


func set_hour(hour: float,night: float) -> void:
	_minute_hand.rotation.z = -TAU*hour
	_hour_hand.rotation.z = -TAU*hour/12.
	_signal.set_shader_parameter("night",night)
	for lamp in _lamps:
		lamp.light_energy = night*.85


func _trees(ground: Ground) -> void:
	var positions := [
		Vector2(345.,1537.91),Vector2(341.5,1551.26),Vector2(333.41,1547.95),
		Vector2(326.1,1547.76),Vector2(332.7,1555.55),Vector2(321.4,1552.),
		Vector2(355.28,1525.33),Vector2(355.11,1514.7),Vector2(353.1,1501.31),
		Vector2(351.44,1497.18),Vector2(343.71,1518.37),Vector2(328.3,1521.06),
		Vector2(349.41,1515.56),Vector2(350.31,1508.12),Vector2(345.29,1499.11),
		Vector2(369.56,1494.7),Vector2(366.41,1508.5),Vector2(367.88,1515.78),
		Vector2(376.41,1520.15),Vector2(383.56,1522.83),Vector2(382.79,1530.8),
		Vector2(389.23,1534.01),Vector2(395.44,1528.89),Vector2(409.31,1531.35),
		Vector2(405.08,1524.06),Vector2(402.71,1528.72),Vector2(429.27,1547.65),
		Vector2(415.24,1535.75),Vector2(429.76,1553.13),Vector2(392.11,1513.67),
		Vector2(393.17,1507.41),Vector2(386.61,1516.27),Vector2(413.85,1522.66)
	]
	for i in positions.size():
		var at: Vector2 = positions[i]
		var tree := (TreePine if i%5 in [1,2,3] else TreeBirch).instantiate() as Node3D
		tree.position = Vector3(at.x,ground.surface(at.x,at.y)-.105,at.y)
		tree.rotation.y = 1.312*i
		tree.scale = Vector3.ONE*(.649+.069*(i%5))
		add_child(tree)


func _promenade(b: Kit,path: Kit,ground: Ground) -> void:
	var plot := Ground.BOARDWALK
	var at := plot.get_center()
	path.box(Vector3(at.x,-.066,at.y),Vector3(plot.size.x,.332,plot.size.y),Kit.TIMBER,CAP,1.,true)
	# North of the gangway the level connection stays usable when the
	# ferry arrives. The arcade and lifebuoy court share this clear passage.
	path.box(Vector3(365.032,-.014,1539.43),Vector3(2.805,.324,3.134),Kit.TIMBER,CAP,1.,true)
	path.box(Vector3(353.891,.003,1539.432),Vector3(4.958,.37,3.128),Kit.TIMBER,CAP,1.,true)
	var z := 1540.993
	var y := .187
	for i in 10:
		var end := z+2.
		var next := maxf(.058,ground.surface(351.47,end)+.044)
		path.quad(Vector3(351.422,y,z),Vector3(353.874,y,z),Vector3(353.874,next,end),
			Vector3(351.422,next,end),Vector3(.0,2.,y-next),Kit.TIMBER,Vector2.ONE,CAP,.0,true)
		b.beam(Vector3(353.781,y-.114,z),Vector3(353.781,next-.114,end),.195,WOOD,.23,Kit.TIMBER)
		b.rod(Vector3(353.77,-1.71,z),Vector3(353.77,y-.12,z),.116,WOOD,Kit.TIMBER)
		if i>5:
			_rail(b,Vector3(353.786,y,z),Vector3(353.786,next,end))
		z = end
		y = next
	_rail(b,Vector3(351.438,y,z),Vector3(353.858,y,z))
	_rail(b,Vector3(366.42,.10,1545.38),Vector3(380.44,.10,1545.38))
	_rail(b,Vector3(390.54,.10,1545.38),Vector3(391.25,.10,1545.38))
	_rail(b,Vector3(391.25,.10,1545.38),Vector3(391.25,.10,1538.56))
	for x: float in [367.02,370.17,373.33,376.47,379.61,382.76,385.91,389.05,391.16]:
		b.rod(Vector3(x,-1.52,1545.51),Vector3(x,.133,1545.51),.213,WOOD,Kit.TIMBER,10)
		b.rod(Vector3(x,.051,1545.51),Vector3(x,.168,1545.51),.239,INK,Kit.METAL,10)
		b.rod(Vector3(x,-.296,1545.51),Vector3(x,-.205,1545.51),.22,INK,Kit.METAL,10)
	b.box(Vector3(378.79,-.187,1545.53),Vector3(24.961,.433,.129),Kit.TIMBER,WOOD)
	for i in 3:
		var x := 366.99+i*6.087
		b.lamp_post(Vector3(x,.10,1544.74),1.)
		b.flower_box(Vector3(x+1.71,.10,1544.918),2.54,CREAM,RED,true)
		b.bench(Vector3(x+2.95,.1,1537.71),2.71)
		b.flower_box(Vector3(x+2.95,.10,1537.113),3.821,PINE,RED,true)
		if i<2:
			b.string_lights(Vector3(x,3.76,1544.74),Vector3(x+6.087,3.76,1544.74),.561,11)
			_lamp(Vector3(x+1.26,3.71,1544.08),5.6)
	b.frame(Vector3(374.3,.10,1544.08),PI)
	_life_ring(b,Vector3(0.,.911,-1.136),.392)
	b.frame(Vector3(354.32,.109,1538.052),PI)
	b.bench(Vector3(.0,.0,.0),1.911,false)
	b.frame(Vector3(.0,.0,.0))
	for x: float in [355.4,364.46]:
		for i in 3:
			var zz := 1533.93-i*12.37
			var base := ground.surface(x,zz)-.054
			b.lamp_post(Vector3(x,base,zz),1. if x<360 else -1.)
	b.string_lights(Vector3(355.4,3.878,1533.93),Vector3(364.46,3.878,1533.93),.58,14)
	for x: float in [350.1,380.76]:
		var v := ground.surface(x,1536.12)
		b.flower_box(Vector3(x,v-.01,1536.12),2.16,CREAM,Color("#e66749"),true)


func _rail(b: Kit,a: Vector3,c: Vector3) -> void:
	var count := ceili(a.distance_to(c)/1.594)
	for j in range(count+1):
		var p := a.lerp(c,float(j)/count)
		b.rod(p,p+Vector3.UP*.946,.062,CREAM,Kit.METAL)
		b.rod(p+Vector3.UP*.922,p+Vector3.UP*1.,.078,PINE)
		b.rod(p,p+Vector3.UP*.131,.088,INK)
	for height: float in [.274,.59,.937]:
		b.beam(a+Vector3.UP*height,c+Vector3.UP*height,.066 if height>.87 else .036,
			PINE if height>.87 else CREAM)
	b.collider(a.lerp(c,.5)+Vector3.UP*.47,(c-a).abs()+Vector3(.091,.94,.091))


func _life_ring(b: Kit,at: Vector3,radius: float) -> void:
	for j in 20:
		var a := j*TAU/20.
		var c := (j+1)*TAU/20.
		var begin := at+Vector3(cos(a),sin(a),0.)*radius
		var end := at+Vector3(cos(c),sin(c),0.)*radius
		b.rod(begin,end,radius*.277,CREAM if j%5 in [0,1] else BUOY,Kit.SOLID,6)


func _lamp(at: Vector3,reach: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = Color("#ffba65")
	lamp.omni_range = reach
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 28.
	lamp.distance_fade_length = 21.
	add_child(lamp)
	_lamps.append(lamp)


func _station(b: Kit,paint: ShaderMaterial) -> void:
	var start := Vector3(372.39,.49,1529.03)
	b.frame(start)
	b.box(Vector3(0.,-.372,.0),Vector3(15.49,.74,7.71),Kit.PLASTER,STONE,1.,true)
	b.box(Vector3(0.,2.087,.0),Vector3(14.98,4.197,7.21),Kit.PLASTER,Color("#eec380"),1.,true)
	b.box(Vector3(0.,.281,.0),Vector3(15.162,.628,7.33),Kit.PLASTER,CLAY)
	b.box(Vector3(0.,3.777,.0),Vector3(15.147,.241,7.296),Kit.PLASTER,CREAM)
	b.box(Vector3(0.,4.147,.0),Vector3(15.76,.366,7.79),Kit.PLASTER,CREAM)
	b.box(Vector3(0.,4.384,.0),Vector3(16.04,.19,8.023),Kit.METAL,INK)
	for side: int in [-1,1]:
		for j in 2:
			var x := side*(3.381+2.638*j)
			b.box(Vector3(x,1.99,3.65),Vector3(2.223,2.928,.138),Kit.PLASTER,CREAM)
			b.panel(x,.75,3.731,1.901,2.526,42,LIGHT_WINDOW,1,.95)
			b.box(Vector3(x,2.01,3.755),Vector3(.062,2.486,.056),Kit.TIMBER,CREAM)
			b.box(Vector3(x,2.65,3.755),Vector3(1.903,.056,.056),Kit.TIMBER,CREAM)
			b.box(Vector3(x,.70,3.779),Vector3(2.124,.149,.383),Kit.PLASTER,CREAM)
			b.flower_box(Vector3(x,.748,3.824),1.854,PINE,RED)
			b.panel(x,.758,-3.636,1.861,2.57,42,LIGHT_WINDOW,-1,.69)
		for j in 3:
			var x := side*(2.07+2.656*j)
			b.box(Vector3(x,1.983,3.686),Vector3(.252,3.782,.248),Kit.PLASTER,CREAM)
			b.box(Vector3(x,3.547,3.746),Vector3(.408,.276,.394),Kit.PLASTER,CREAM)
			b.box(Vector3(x,.466,3.746),Vector3(.418,.913,.405),Kit.PLASTER,CREAM)
		for z: float in [-1.,1.]:
			var a := Vector3(side*7.97,4.416,z*4.016)
			var c := Vector3(side*6.761,5.852,.0)
			b.beam(a,c,.119,INK)
	_step(b,3.163,3.84)
	b.box(Vector3(.0,1.358,3.746),Vector3(3.428,2.709,.263),Kit.METAL,PINE)
	for side: int in [-1,1]:
		b.panel(side*.738,.853,3.901,1.397,1.726,7,SKY,1,.721)
		for i in 5:
			b.box(Vector3(side*.768,.18+i*.139,3.899),Vector3(1.381,.101,.063),Kit.TIMBER,INK)
		b.rod(Vector3(.21*side,.849,3.967),Vector3(.21*side,1.389,3.967),.035,GOLD,Kit.METAL)
	b.canopy(Vector3(0.,2.994,3.811),3.629,1.342,RED,.36)
	b.box(Vector3(0.,3.308,3.837),Vector3(3.947,.675,.252),Kit.METAL,PINE)
	b.sign_text(self,Vector3(0.,3.338,3.982),"ЮЖНАЯ",.324,CREAM)
	b.box(Vector3(0.,4.019,3.994),Vector3(8.25,.529,.176),Kit.PLASTER,CREAM)
	b.sign_text(self,Vector3(0.,4.034,4.092),"РЕЧНОЙ  ВОКЗАЛ",.283,INK)
	for side: int in [-1,1]:
		var a := Vector3(-7.986,4.461,4.*side)
		var c := Vector3(7.986,4.461,4.*side)
		var d := Vector3(6.761,5.852,0.)
		var e := Vector3(-6.761,5.852,0.)
		b.quad(a,c,d,e,Vector3(0.,4.,side*1.39),Kit.METAL,Vector2.ONE,PINE)
		b.quad(Vector3(7.966*side,4.437,-4.),Vector3(7.966*side,4.437,4.),
			Vector3(6.761*side,5.852,.0),Vector3(6.761*side,5.852,.0),
			Vector3(1.39*side,1.205,0.),Kit.METAL,Vector2.ONE,PINE)
		b.frame(start,PI*.5*side)
		for i in 3:
			var x := (i-1)*2.267
			b.box(Vector3(x,2.139,7.561),Vector3(1.833,2.522,.172),Kit.PLASTER,CREAM)
			b.panel(x,.984,7.657,1.611,2.275,42,LIGHT_WINDOW,1,.742)
		b.frame(start)
	# The hands follow the same hour as the kitchen clock and the sky.
	b.box(Vector3(.0,5.371,2.285),Vector3(3.117,2.925,2.996),Kit.PLASTER,CREAM)
	b.box(Vector3(.0,6.863,2.285),Vector3(3.405,.227,3.318),Kit.METAL,PINE)
	b.rod(Vector3(.0,6.958,2.285),Vector3(.0,8.121,2.285),2.193,PINE,Kit.METAL,4,.128)
	b.rod(Vector3(.0,8.06,2.285),Vector3(.0,9.37,2.285),.054,INK)
	b.oval(Vector3(.0,8.144,2.285),Vector3.ONE*.148,GOLD,Kit.BULB,8)
	b.box(Vector3(.597,9.04,2.285),Vector3(1.161,.562,.022),Kit.SOLID,CLAY)
	var clock := Vector3(0.,5.589,3.808)
	b.rod(clock,clock+Vector3.BACK*.12,1.125,PINE,Kit.METAL,28)
	b.rod(clock+Vector3.BACK*.12,clock+Vector3.BACK*.163,.998,Color("#db9958"),Kit.BULB,28)
	for i in 12:
		var axis := Vector3(cos(i*PI/6.),sin(i*PI/6.),0.)
		b.beam(clock+axis*.781+Vector3.BACK*.177,clock+axis*.927+Vector3.BACK*.177,.058,INK)
	_hour_hand = _hand(b.world(clock+Vector3.BACK*.231),.527,.093,paint)
	_minute_hand = _hand(b.world(clock+Vector3.BACK*.251),.813,.068,paint)
	for side: int in [-1,1]:
		b.bench(Vector3(4.04*side,-.134,4.77),2.543)
		b.lamp_post(Vector3(6.787*side,-.18,5.376),-side)
		var light := Vector3(2.07*side,2.819,4.129)
		b.beam(light+Vector3.FORWARD*.4,light,.074,INK)
		b.oval(light+Vector3.DOWN*.142,Vector3(.134,.222,.134),GOLD,Kit.BULB,8)
		_lamp(start+light+Vector3(.0,-.347,.341),5.)
	b.frame(Vector3.ZERO)


const LIGHT_WINDOW := Color("#d4e2db")


func _step(b: Kit,width: float,z: float) -> void:
	b.box(Vector3(.0,-.072,z+.306),Vector3(width+.284,.142,.742),Kit.PLASTER,CREAM,1.,true)
	b.box(Vector3(.0,-.178,z+.848),Vector3(width+.529,.147,.391),Kit.PLASTER,CREAM,1.,true)


func _hand(at: Vector3,length: float,width: float,paint: ShaderMaterial) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	add_child(pivot)
	var arm := Kit.new()
	arm.beam(Vector3.DOWN*.173,Vector3.UP*length,width,INK)
	arm.finish(pivot,paint)
	return pivot


func _light(b: Kit,ground: Ground) -> void:
	var base := Vector3(LIGHTHOUSE.x,ground.surface(LIGHTHOUSE.x,LIGHTHOUSE.y)+.217,LIGHTHOUSE.y)
	b.frame(base,-.924)
	b.rotation = b.rotation.scaled(Vector3.ONE*BEACON_SCALE)
	b.rod(Vector3.DOWN*1.91,Vector3.UP*.085,3.39,STONE,Kit.PLASTER,24,3.217)
	b.rod(Vector3.ZERO,Vector3.UP*.549,2.382,INK,Kit.METAL,20)
	b.collider(Vector3.UP*6.224,Vector3(3.591,12.742,3.591))
	for i in 5:
		var r := 2.066-.135*i
		b.rod(Vector3.UP*(.537+2.45*i),Vector3.UP*(.548+2.45*(i+1)),r,CREAM if i%2 else CLAY,Kit.PLASTER,20,r-.135)
		b.box(Vector3(0.,1.69+2.45*i,r-.042),Vector3(.613,1.136,.147),Kit.METAL,INK)
		b.box(Vector3(0.,1.69+2.45*i,r+.061),Vector3(.434,.977,.088),Kit.BULB,GOLD)
		b.box(Vector3(0.,1.764+2.45*i,r+.112),Vector3(.491,.084,.061),Kit.METAL,INK)
	b.rod(Vector3.UP*12.747,Vector3.UP*13.234,1.491,INK,Kit.METAL,20,2.336)
	b.rod(Vector3.UP*13.226,Vector3.UP*13.409,2.336,CREAM,Kit.METAL,20)
	b.rod(Vector3.UP*13.413,Vector3.UP*13.916,1.51,CLAY,Kit.PLASTER,20)
	b.rod(Vector3.UP*13.897,Vector3.UP*15.864,1.325,GOLD,Kit.BULB,20)
	b.rod(Vector3.UP*15.871,Vector3.UP*16.031,1.919,INK,Kit.METAL,20)
	b.rod(Vector3.UP*15.973,Vector3.UP*17.346,1.906,CLAY,Kit.METAL,20,.269)
	b.rod(Vector3.UP*17.303,Vector3.UP*18.408,.086,INK,Kit.METAL)
	b.oval(Vector3.UP*18.404,Vector3.ONE*.211,GOLD,Kit.BULB,8)
	for i in 20:
		var p := Vector3(cos(i*PI*.1),.0,sin(i*PI*.1))
		var q := Vector3(cos((i+1)*PI*.1),.0,sin((i+1)*PI*.1))
		if i%2 == 0:
			b.beam(p*1.319+Vector3.UP*13.897,p*1.319+Vector3.UP*15.928,.124,INK)
		b.beam(p*2.221+Vector3.UP*13.337,p*2.221+Vector3.UP*14.226,.062,INK)
		b.beam(p*2.221+Vector3.UP*14.208,q*2.221+Vector3.UP*14.208,.081,INK)
	_signal.shader = preload("res://world/brod/beacon.gdshader")
	var lens := MeshInstance3D.new()
	var sprite := QuadMesh.new()
	sprite.size = Vector2(9.7,9.7)
	sprite.material = _signal
	lens.mesh = sprite
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lens.position = base+Vector3.UP*14.839*BEACON_SCALE
	lens.extra_cull_margin = 3.
	add_child(lens)
	b.frame(Vector3.ZERO)


func _boathouse(b: Kit) -> void:
	# The workshop and external stairs of the purchasable apartment rest
	# on deep timber piles. Keep its entrance path and its sign unobstructed.
	var at := Vector3(338.,1.136,1560.)
	b.frame(at,PI*.5)
	for side: int in [-1,1]:
		var x := .855*side
		var top := Vector3(x,2.974,4.158)
		var toe := Vector3(x,-1.159,12.53)
		b.beam(top,toe,.143,INK,.283,Kit.METAL)
		for i in range(1,4):
			var tip := top.lerp(toe,i*.23)
			b.rod(Vector3(tip.x,-1.97,tip.z),tip,.107,INK,Kit.METAL)
		var q := Vector3(2.774*side,3.971,3.719)
		b.flower_box(q,1.688,PINE,RED)
		b.box(Vector3(4.661*side,3.346,.0),Vector3(.148,.245,7.311),Kit.TIMBER,CREAM)
		b.box(Vector3(4.661*side,5.866,.0),Vector3(.149,.19,7.396),Kit.TIMBER,CREAM)
		var pos := Vector3(side*3.94,1.574,3.805)
		b.beam(pos+Vector3.FORWARD*.291,pos,.107,WOOD)
		b.beam(pos,pos+Vector3.UP*.451,.079,INK)
		b.oval(pos+Vector3.UP*.51,Vector3(.092,.132,.092),GOLD,Kit.BULB,8)
	b.box(Vector3(0.,-.129,.0),Vector3(9.418,.271,7.121),Kit.PLASTER,STONE)
	b.box(Vector3(0.,5.994,3.549),Vector3(9.647,.292,.442),Kit.TIMBER,CREAM)
	b.box(Vector3(.0,6.22,.0),Vector3(9.765,.208,7.917),Kit.METAL,PINE)
	b.box(Vector3(.0,6.131,3.8),Vector3(9.795,.128,.391),Kit.TIMBER,CREAM)
	b.box(Vector3(0.,3.388,3.54),Vector3(9.647,.144,.281),Kit.TIMBER,CREAM)
	b.canopy(Vector3(.0,5.68,3.518),2.345,1.118,RED,.356)
	b.string_lights(Vector3(-4.63,5.804,3.968),Vector3(4.63,5.804,3.968),.412,17)
	b.box(Vector3(0.,.385,7.912),Vector3(1.12,.714,.766),Kit.TIMBER,CAP)
	for s: int in [-1,1]:
		b.box(Vector3(s*.526,.386,7.912),Vector3(.085,.786,.862),Kit.TIMBER,WOOD)
	_life_ring(b,Vector3(-4.078,2.284,3.818),.37)
	_lamp(at+Vector3(4.891,4.574,.424),6.)
	b.frame(Vector3.ZERO)


func _pavilion(b: Kit) -> void:
	b.frame(Vector3(349.27,.235,1531.29),.527)
	b.box(Vector3(.0,1.327,.0),Vector3(5.151,3.51,4.445),Kit.TIMBER,PINE,1.,true)
	b.box(Vector3(.0,.407,.0),Vector3(5.303,1.177,4.614),Kit.PLASTER,CREAM)
	b.box(Vector3(.0,3.113,.0),Vector3(5.674,.24,4.886),Kit.TIMBER,INK)
	b.panel(.0,1.025,2.238,4.955,1.391,Kit.SHOP,LIGHT_WINDOW,1,.776)
	b.box(Vector3(.0,1.035,2.473),Vector3(5.541,.106,.575),Kit.TIMBER,CAP)
	for i in 5:
		var x := (i-2)*1.221
		b.box(Vector3(x,1.707,2.269),Vector3(.085,1.459,.118),Kit.TIMBER,CREAM)
		var q := Vector3(x,1.102,2.531)
		b.rod(q,q+Vector3.UP*.317,.126,GOLD if i%2 else SKY,Kit.METAL,8)
		b.rod(q+Vector3.UP*.315,q+Vector3.UP*.357,.138,CREAM)
	b.canopy(Vector3(0.,2.562,2.256),5.604,1.331,CLAY,.242)
	b.box(Vector3(.0,2.826,2.298),Vector3(5.092,.518,.141),Kit.SOLID,WINE)
	b.sign_text(self,Vector3(0.,2.861,2.384),"МОРОЖЕНОЕ",.29,CREAM)
	for side: int in [-1,1]:
		b.box(Vector3(2.527*side,1.502,2.298),Vector3(.125,2.994,.168),Kit.TIMBER,CREAM)
		b.flower_box(Vector3(2.365*side,.0,2.87),1.102,CREAM,RED,true)
	b.string_lights(Vector3(-2.73,2.808,3.241),Vector3(2.73,2.808,3.241),.434,8)
	b.frame(Vector3.ZERO)


const WINE := Color("#ab3c2a")


func _sea_wall(b: Kit) -> void:
	for i in 25:
		var x := 391.81+i*.947
		var z := 1545.09+.298*sin(i*2.48)+maxf(0.,x-394.)*.792
		var at := Vector3(x,-.107+.135*sin(i*2.3),z)
		var tint := STONE.lerp(INK,.496+.161*cos(i*1.8))
		b.oval(at,Vector3(.787+.32*cos(i*1.46),.78,1.1+.314*cos(i)),tint,Kit.PLASTER,6)
		b.oval(at+Vector3(.42,-.15,1.03),Vector3(.693,.496,.643),tint.darkened(.119),Kit.PLASTER,6)

