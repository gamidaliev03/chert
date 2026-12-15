extends RefCounted

## East of the taxi stop: public arcade, Timur's stall and the outdoor staircase
## above the food court. The through route and the cast all share street level.
const MeshKit := preload("res://world/brod/urban_mesh.gd")
const Finishes := preload("res://world/brod/finishes.gd")
const INK := Color("#1c393f")
const TEAL := Color("#17817a")
const LIGHT := Color("#fff1d4")
const GOLD := Color("#ecac3b")
const RED := Color("#dc4228")
const WINE := Color("#993526")
const AZURE := Color("#366cac")
const WOOD := Color("#975633")
const SAND := Color("#d59454")
const TIN := Color("#799698")
const BLACK := Color("#201d1a")
const PLOT := preload("res://world/region_terrain.gd").MARKET_PLOT
const SOUTH := 66.32
const LEVEL := 3.60
const STAIR_FROM := 54.96
const STAIR_END := 63.48
const STAIR_X := 30.20
const PIER := 1.12
var _palette := Finishes.frontage()
var _halo := ShaderMaterial.new()
var _contact := ShaderMaterial.new()


func _init() -> void:
	_halo.shader = preload("res://world/brod/glow.gdshader")
	_contact.shader = preload("res://world/brod/contact.gdshader")


func set_weather(season: int,wet: float) -> void:
	_palette.set_shader_parameter("season",season)
	_palette.set_shader_parameter("wet",wet)


func set_hour(hour: float) -> void:
	var night := 1. - Finishes.daylight(hour)
	_palette.set_shader_parameter("night",night)
	_halo.set_shader_parameter("night",night)


func build(tile: Node3D) -> void:
	var node := Node3D.new()
	node.name = "SadovayaMarket"
	tile.add_child(node)
	var mesh := MeshKit.new()
	var soft := MeshKit.new()
	var center := PLOT.get_center()
	mesh.box(Vector3(center.x,-.134,center.y),Vector3(PLOT.size.x,.28,PLOT.size.y),11,LIGHT,2.65,true)
	# Keep two clear lanes. The stop at x=15.91 serves real on-demand cabs.
	_parking(mesh,Vector3(21.05,.017,58.05),1.13)
	_parking(mesh,Vector3(21.32,.017,68.12),1.80)
	_stand(mesh,node)
	_marquee(mesh,node)
	_stall(mesh,node,Vector3(24.88,.008,60.4),.0,"У ТИМУРА",TEAL,0)
	_stall(mesh,node,Vector3(27.55,.008,60.4),.0,"ФРУКТЫ",RED,1)
	_stall(mesh,node,Vector3(25.42,.008,67.99),PI,"ПИРОГИ",AZURE,2)
	_staircase(mesh,node)
	_terrace(mesh,node)
	_coffee(mesh,node)
	_planting(mesh)
	soft.frame(Vector3(0.,.011,0.))
	_shadow(soft,Vector3(25.97,.0,61.22),7.62,3.241,.57)
	_shadow(soft,Vector3(25.49,.0,67.37),4.147,3.226,.53)
	_shadow(soft,Vector3(30.2,.0,65.57),1.96,1.84,.34)
	_shadow(soft,Vector3(30.24,.0,58.36),3.214,8.573,.49)
	for z: float in [60.93,66.59]:
		_shadow(soft,Vector3(21.51,.0,z),1.752,1.634,.52)
	soft.finish(node,_contact)
	MeshKit.haloes(node,mesh.bulbs,1.42,_halo)
	mesh.finish(node,_palette)


func _cart(node:Node3D) -> void:
	var rack:=preload("res://characters/trolley.gd").new()
	var cargo:=preload("res://sim/cart_load.gd").new()
	var fruit:=preload("res://world/pushcart/goods.gd").new()
	rack.position=Vector3(20.6,.008,62.07)
	rack.rotation.y=-1.10
	node.add_child(rack)
	for i:int in cargo.N:
		var ball:=MeshInstance3D.new()
		ball.mesh=fruit.fruits[cargo.STYLES[i]]
		rack.add_child(ball)
		ball.position=cargo.position[i]
		ball.quaternion=cargo.orientation[i]


func _parking(b:MeshKit,at:Vector3,angle:float) -> void:
	# Real movable cars with their own collision hulls replace the two
	# baked taxis. Leave just the white lines and parking stops on this tile.
	b.frame(at,angle)
	b.box(Vector3(0.,-.034,0.),Vector3(2.53,.064,4.85),25,LIGHT)
	for i: int in [-1,1]:
		b.box(Vector3(i*1.18,.001,.0),Vector3(.072,.006,4.71),MeshKit.SOLID,LIGHT)
		b.box(Vector3(i*.71,.063,2.22),Vector3(.72,.143,.19),MeshKit.PLASTER,GOLD)
		for j in 3:
			b.box(Vector3(i*.71-.22+.22*j,.063,2.22),Vector3(.097,.15,.194),MeshKit.SOLID,BLACK)


func _shadow(b: MeshKit,p: Vector3,width: float,depth: float,strength: float) -> void:
	var x := Vector3.RIGHT*width*.5
	var z := Vector3.BACK*depth*.5
	b.quad(p-x+z,p+x+z,p+x-z,p-x-z,Vector3.UP,0,Vector2.ONE,Color("#1e151d"),strength)


func _stand(b: MeshKit,node: Node3D) -> void:
	b.frame(Vector3(18.31,.01,59.51),-PI*.5)
	b.collider(Vector3.UP*1.162,Vector3(.137,2.32,.137))
	b.rod(Vector3.ZERO,Vector3.UP*.31,.163,INK,MeshKit.METAL,8,.09)
	b.rod(Vector3.UP*.29,Vector3.UP*3.02,.057,TIN,MeshKit.METAL)
	b.rod(Vector3.UP*.33,Vector3.UP*.41,.088,GOLD)
	b.box(Vector3(0.,2.68,0.),Vector3(1.38,.965,.128),MeshKit.METAL,INK)
	b.box(Vector3(0.,2.68,0.),Vector3(1.32,.902,.14),MeshKit.BULB,GOLD)
	for side: int in [-1,1]:
		b.sign_text(node,Vector3(0.,2.541,side*.076),"ТАКСИ",.251,BLACK,PI if side<0 else .0)
		for i in 7:
			b.box(Vector3((i-3)*.138,2.855+.131*(i%2),side*.074),Vector3(.138,.138,.012),MeshKit.SOLID,BLACK)
	b.box(Vector3(0.,3.181,0.),Vector3(1.42,.092,.25),MeshKit.METAL,INK)
	b.box(Vector3(0.,3.121,.088),Vector3(1.24,.031,.046),MeshKit.BULB,LIGHT)


func _marquee(b: MeshKit,node: Node3D) -> void:
	b.frame(Vector3(21.79,.01,63.76),-PI*.5)
	for side: int in [-1,1]:
		var p := Vector3(2.828*side,0.,0.)
		b.rod(p,p+Vector3.UP*.63,.229,INK,MeshKit.METAL,10,.176)
		b.rod(p+Vector3.UP*.58,p+Vector3.UP*4.28,.11,TEAL,MeshKit.METAL,10)
		b.rod(p+Vector3.UP*.62,p+Vector3.UP*.71,.169,GOLD,MeshKit.METAL,10)
		b.rod(p+Vector3.UP*3.92,p+Vector3.UP*4.61,.227,TEAL,MeshKit.METAL,10,.115)
		b.oval(p+Vector3.UP*4.72,Vector3.ONE*.145,GOLD,MeshKit.BULB,8)
		b.collider(p+Vector3.UP*1.98,Vector3(.30,3.96,.30))
		b.beam(p+Vector3.UP*2.75,p+Vector3(-.93*side,3.78,0.),.094,TEAL)
		b.flower_box(p+Vector3(.0,.0,.46),.96,LIGHT,RED,true)
	b.box(Vector3(.0,3.885,.0),Vector3(5.59,.785,.22),MeshKit.METAL,INK)
	b.box(Vector3(.0,3.88,.0),Vector3(5.32,.665,.242),MeshKit.PLASTER,RED)
	b.box(Vector3(.0,4.254,.0),Vector3(5.58,.065,.255),MeshKit.SOLID,GOLD)
	b.box(Vector3(.0,3.523,.0),Vector3(5.58,.065,.255),MeshKit.SOLID,GOLD)
	for side: int in [-1,1]:
		b.sign_text(node,Vector3(0.,3.913,.134*side),"САДОВЫЙ РЫНОК",.386,LIGHT,PI if side<0 else .0,2)
		b.rod(Vector3(.0,4.79,.085*side),Vector3(.0,4.79,.099*side),.231,Color("#ffd277"),MeshKit.BULB,16)
	var top := Vector3(-2.81,4.32,0.)
	for i in range(1,25):
		var t := i/24.
		var point := Vector3(5.62*(t-.5),4.32+sin(t*PI)*.68,0.)
		b.beam(top,point,.076,TEAL)
		top = point
		if i%2:
			b.oval(point+Vector3(.0,.0,.058),Vector3.ONE*.055,LIGHT,MeshKit.BULB)
	b.rod(Vector3(0.,4.79,-.085),Vector3(0.,4.79,.085),.32,GOLD,MeshKit.SOLID,16)
	for i in 13:
		var axis := Vector3(sin(i*TAU/13.),cos(i*TAU/13.),0.)
		var point := Vector3(0.,4.79,.0)
		b.beam(point+axis*.351,point+axis*.488,.042,GOLD)
	_flags(b,Vector3(-2.81,4.11,-.07),Vector3(-2.93,4.22,-7.39),11)
	_flags(b,Vector3(2.81,4.11,-.07),Vector3(2.46,4.62,-7.39),11)
	b.string_lights(Vector3(-2.81,3.98,.0),Vector3(2.45,4.6,-7.4),.675,14)
	b.string_lights(Vector3(2.81,3.98,.0),Vector3(-2.89,4.08,-7.4),.675,14)


func _flags(b: MeshKit,a: Vector3,c: Vector3,count: int) -> void:
	var p := a
	for i in range(1,count+1):
		var t := float(i)/count
		var q := a.lerp(c,t)+Vector3.DOWN*(2.21*t*(1.-t))
		b.beam(p,q,.018,INK)
		var l := p.lerp(q,.13)
		var r := p.lerp(q,.86)
		var end := p.lerp(q,.55)+Vector3(.107*sin(i),-.37,.084*cos(i))
		var col: Color = [RED,GOLD,LIGHT,TEAL,AZURE][i%5]
		var n := (l-end).cross(r-end).normalized()
		b.quad(l,r,end,end,n,MeshKit.SOLID,Vector2.ONE,col)
		b.quad(l,r,end,end,-n,MeshKit.SOLID,Vector2.ONE,col)
		p = q


func _stall(b: MeshKit,node: Node3D,at: Vector3,angle: float,caption: String,col: Color,kind: int) -> void:
	b.frame(at,angle)
	b.box(Vector3(0.,1.426,-.65),Vector3(2.59,2.851,.148),MeshKit.TIMBER,WOOD)
	b.box(Vector3(.0,1.712,-.756),Vector3(2.514,1.431,.079),MeshKit.TIMBER,col)
	b.panel(.0,1.098,-.811,2.293,1.221,MeshKit.SHOP,LIGHT,-1,.64)
	b.flower_box(Vector3(.0,.827,-.881),1.908,col,RED)
	b.panel(.0,.53,-.565,2.49,1.66,MeshKit.SHOP,LIGHT,1,.72)
	for x in [-1.243,1.243]:
		b.box(Vector3(x,1.19,.044),Vector3(.087,2.38,1.38),MeshKit.TIMBER,col)
		b.box(Vector3(x,1.31,1.36),Vector3(.074,2.62,.074),MeshKit.METAL,INK)
		b.beam(Vector3(x,1.92,1.35),Vector3(x,2.62,.72),.046,INK)
		b.beam(Vector3(x,3.017,-.747),Vector3(x,2.554,1.371),.068,col)
		b.beam(Vector3(x,2.49,-.713),Vector3(x,3.01,-.741),.066,INK)
	b.collider(Vector3(.0,1.173,.42),Vector3(2.56,2.346,2.11))
	b.box(Vector3(0,.443,1.07),Vector3(2.52,.879,.76),MeshKit.TIMBER,col)
	for i in 11:
		b.box(Vector3(.229*(i-5),.468,1.46),Vector3(.025,.795,.03),MeshKit.TIMBER,col.darkened(.25))
	b.box(Vector3(0,.904,1.074),Vector3(2.655,.107,.898),MeshKit.TIMBER,SAND)
	b.box(Vector3(0,2.482,.353),Vector3(2.62,.153,2.25),MeshKit.TIMBER,WOOD)
	b.canopy(Vector3(0.,3.063,-.86),2.63,2.68,col,.58)
	b.box(Vector3(0.,2.166,1.433),Vector3(2.53,.44,.106),MeshKit.SOLID,LIGHT)
	b.box(Vector3(0.,2.166,1.444),Vector3(2.447,.39,.113),MeshKit.PLASTER,col)
	b.sign_text(node,Vector3(0.,2.18,1.517),caption,.21,LIGHT)
	b.box(Vector3(0.,1.939,1.351),Vector3(1.88,.044,.061),MeshKit.BULB,LIGHT)
	match kind:
		0:
			_cash_register(b,Vector3(.74,.959,1.11))
			for i in 4:
				_folding_chair(b,Vector3(-.48,.942,.783+i*.196))
			b.box(Vector3(.13,1.071,1.41),Vector3(.97,.201,.039),MeshKit.PLASTER,LIGHT)
			b.sign_text(node,Vector3(.13,1.076,1.436),"ПРОКАТ",.113,INK)
		1:
			for i in 3:
				_fruit(b,Vector3((i-1)*.86,.961,1.128),[RED,GOLD,Color("#86ac3c")][i])
		2:
			_bakery(b,Vector3(.392,.96,1.07))
			_cash_register(b,Vector3(-.78,.96,1.05))


func _cash_register(b: MeshKit,p: Vector3) -> void:
	b.box(p+Vector3.UP*.123,Vector3(.53,.236,.355),MeshKit.PLASTER,LIGHT)
	b.box(p+Vector3(.0,.243,-.071),Vector3(.41,.16,.179),MeshKit.METAL,INK)
	b.box(p+Vector3(.0,.275,.03),Vector3(.327,.069,.021),MeshKit.METAL,TEAL)
	for i in 6:
		b.box(p+Vector3((i-2.5)*.065,.25,.092),Vector3(.047,.035,.047),MeshKit.METAL,RED if i==0 else INK)


func _folding_chair(b: MeshKit,p: Vector3) -> void:
	for i: int in [-1,1]:
		var q := p+Vector3(i*.307,0.,0.)
		b.beam(q,q+Vector3(0.,.895,-.08),.034,TIN)
	b.box(p+Vector3(0.,.768,-.073),Vector3(.622,.185,.062),MeshKit.TIMBER,SAND)
	b.box(p+Vector3(0.,.36,-.047),Vector3(.581,.46,.055),MeshKit.TIMBER,SAND)


func _fruit(b: MeshKit,p: Vector3,col: Color) -> void:
	b.box(p+Vector3(0,.025,.0),Vector3(.777,.05,.657),MeshKit.TIMBER,SAND)
	for i: int in [-1,1]:
		b.box(p+Vector3(i*.382,.103,.0),Vector3(.038,.206,.686),MeshKit.TIMBER,WOOD)
		b.box(p+Vector3(.0,.109,i*.324),Vector3(.787,.162,.031),MeshKit.TIMBER,SAND)
	for row in 3:
		for i in 4:
			var off := Vector3(.169*(i-1.5),.164+.03*sin(i*2+row),.199*(row-1))
			b.oval(p+off,Vector3(.096,.107,.096),col.lightened(.05*i),MeshKit.BLOOM,8)
	for i in 3:
		var apple := p+Vector3(.184*(i-1),.278,.022*sin(i))
		b.oval(apple,Vector3(.106,.097,.102),col,MeshKit.BLOOM,8)
		b.beam(apple+Vector3.UP*.069,apple+Vector3(.027,.126,.0),.014,WOOD)
		b.oval(apple+Vector3(.044,.106,.015),Vector3(.047,.019,.025),Color("#539145"))


func _bakery(b: MeshKit,p: Vector3) -> void:
	b.box(p+Vector3.UP*.062,Vector3(1.38,.14,.657),MeshKit.TIMBER,SAND)
	for row in 4:
		for i in 3:
			var q := p+Vector3(.43*(i-1),.18,.147*(row-1.5))
			b.oval(q,Vector3(.195,.086,.087),Color("#da883c"),MeshKit.SOLID,8)
			for j in 3:
				b.oval(q+Vector3((j-1)*.073,.064,0.),Vector3(.019,.017,.048),LIGHT)


func _staircase(b: MeshKit,node: Node3D) -> void:
	b.frame(Vector3(STAIR_X,.0,STAIR_FROM))
	var length := STAIR_END-STAIR_FROM
	var height := LEVEL
	var top := Vector3(.0,height,length)
	var inset := Vector3.RIGHT*PIER
	var underside := Vector3.DOWN*.22
	var n := Vector3(0.,length,-height).normalized()
	# The treads are individual. One uninterrupted walk surface prevents
	# camera bounce and keeps the space below the upper run open to the cast.
	b.quad(-inset,inset,top+inset,top-inset,n,MeshKit.METAL,Vector2.ONE,INK,.0,true)
	b.quad(underside-inset,underside+inset,top+inset+underside,top-inset+underside,-n,MeshKit.METAL,Vector2.ONE,TEAL,.0,true)
	for j in 22:
		var p := top*((j+.5)/22.)
		b.box(p,Vector3(PIER*2.,.167,length/22.+.002),MeshKit.PLASTER,Color("#af9884"))
		b.box(p+Vector3(0.,.073,-length/44.),Vector3(PIER*1.99,.043,.046),MeshKit.SOLID,LIGHT if j%3 else GOLD)
	for side: int in [-1,1]:
		var start := inset*side
		var rail := Vector3.UP*1.06
		b.beam(start-.047*Vector3.UP,start+top-.047*Vector3.UP,.116,TEAL,.241,MeshKit.METAL)
		b.beam(start+rail,start+top+rail,.092,TEAL,.092,MeshKit.METAL)
		b.beam(start+rail*.58,start+top+rail*.58,.04,GOLD)
		for i in 12:
			var p := start+top*(i/11.)
			b.beam(p-Vector3.UP*.05,p+rail,.065,INK)
			b.collider(p+Vector3.UP*.441,Vector3(.083,1.33,length/11.+.014))
		for i in 2:
			var p := start+top*(.43+.28*i)
			b.box(Vector3(p.x,p.y*.5,p.z),Vector3(.128,p.y,.146),MeshKit.METAL,TEAL)
	for i in range(1,15):
		var foot := top*(i/22.)
		var h := maxf(.04,foot.y-.21)
		b.box(Vector3(.0,h*.5,foot.z+length/44.),Vector3(PIER*2.,h,length/22.),MeshKit.TIMBER,TEAL,2.22,true)
	b.frame(Vector3(STAIR_X-1.151,0.,58.325),-PI*.5)
	b.box(Vector3(0.,.635,.0),Vector3(2.331,.939,.073),MeshKit.METAL,LIGHT)
	b.box(Vector3(0.,.635,.0),Vector3(2.237,.884,.082),MeshKit.METAL,RED)
	b.sign_text(node,Vector3(.0,.812,.061),"ЛЕТНЯЯ ТЕРРАСА",.139,LIGHT)
	b.sign_text(node,Vector3(.0,.443,.061),"ЛЕСТНИЦА",.209,LIGHT)
	b.frame(Vector3(STAIR_X,.0,65.57),PI)
	_table(b,Vector3.ZERO,false,RED)
	b.frame(Vector3(0.,0.,0.))
	for x: float in [29.12,31.96]:
		b.rod(Vector3(x,.0,SOUTH-.126),Vector3(x,LEVEL,SOUTH-.126),.094,TEAL,MeshKit.METAL,10)
		b.rod(Vector3(x,.0,SOUTH-.126),Vector3(x,.39,SOUTH-.126),.152,INK,MeshKit.METAL,10)
		b.collider(Vector3(x,1.63,SOUTH-.126),Vector3(.19,3.26,.19))
	b.box(Vector3(30.62,3.461,(SOUTH+STAIR_END)*.5),Vector3(3.08,.278,SOUTH-STAIR_END),11,LIGHT,1.,true)
	b.quad(Vector3(29.08,3.32,STAIR_END),Vector3(32.16,3.32,STAIR_END),Vector3(32.16,3.32,SOUTH),Vector3(29.08,3.32,SOUTH),Vector3.DOWN,MeshKit.PLASTER,Vector2.ONE,LIGHT)
	b.box(Vector3(29.08,3.468,64.905),Vector3(.127,.32,2.873),MeshKit.METAL,TEAL)
	b.box(Vector3(29.115,2.981,64.602),Vector3(.14,.464,2.474),MeshKit.METAL,RED)
	b.sign_text(node,Vector3(29.028,2.99,64.602),"ФУДКОРТ",.263,LIGHT,-PI*.5)
	for z: float in [63.76,65.51]:
		var p := Vector3(30.554,3.307,z)
		b.rod(p,p-Vector3.UP*.06,.302,GOLD)
		b.rod(p-Vector3.UP*.06,p-Vector3.UP*.105,.266,LIGHT,MeshKit.BULB)


func _terrace(b: MeshKit,node: Node3D) -> void:
	b.frame(Vector3(0.,LEVEL,.0))
	b.box(Vector3(36.015,-.16,63.01),Vector3(7.71,.32,6.62),11,LIGHT,1.,true)
	for z: float in [59.69,SOUTH]:
		b.box(Vector3(36.01,-.154,z),Vector3(7.88,.311,.12),MeshKit.METAL,TEAL)
	var nw := Vector3(32.206,.0,59.75)
	var ne := Vector3(39.832,.0,59.75)
	var sw := Vector3(29.076,.0,SOUTH)
	var se := Vector3(39.832,.0,SOUTH)
	_guard(b,nw,ne)
	_guard(b,ne,se)
	_guard(b,se,sw)
	_guard(b,sw,Vector3(29.076,.0,STAIR_END))
	_guard(b,nw,Vector3(32.206,.0,STAIR_END))
	_guard(b,Vector3(32.206,.0,STAIR_END),Vector3(31.32,.0,STAIR_END))
	# A covered panoramic terrace above the still accessible Samobranka shop.
	for x: float in [33.22,39.59]:
		for z: float in [60.08,66.04]:
			b.rod(Vector3(x,0.,z),Vector3(x,3.14,z),.086,TEAL,MeshKit.METAL)
			b.collider(Vector3(x,1.55,z),Vector3(.145,3.1,.145))
		for j in 2:
			var z := 60.08 + 5.96*j
			b.beam(Vector3(x,2.34,z),Vector3(x,3.08,z+1.18*(1-2*j)),.084,TEAL)
		b.beam(Vector3(x,3.08,59.75),Vector3(x,3.08,66.29),.115,INK)
	b.frame(Vector3(36.402,LEVEL+3.3,63.06))
	b.canopy(Vector3(.0,.44,.0),7.41,3.51,RED,.736)
	b.frame(Vector3(36.402,LEVEL+3.3,63.06),PI)
	b.canopy(Vector3(.0,.44,.0),7.41,3.51,RED,.736)
	b.frame(Vector3(33.22,LEVEL,63.06),-PI*.5)
	b.string_lights(Vector3(-2.98,3.,.29),Vector3(2.98,3.,.29),.36,11)
	b.box(Vector3(.0,3.137,.432),Vector3(6.69,.693,.152),MeshKit.METAL,TEAL)
	b.box(Vector3(.0,3.444,.44),Vector3(6.71,.072,.164),MeshKit.SOLID,GOLD)
	b.box(Vector3(.0,3.097,.529),Vector3(6.431,.109,.046),MeshKit.SOLID,LIGHT)
	b.frame(Vector3(36.45,LEVEL,59.83),PI)
	b.box(Vector3(.0,2.816,.14),Vector3(6.8,.657,.16),MeshKit.METAL,TEAL)
	b.sign_text(node,Vector3(.0,2.833,.24),"ТЦ  САМОБРАНКА",.375,LIGHT)
	b.box(Vector3(.0,-2.146,.079),Vector3(7.45,2.871,.211),MeshKit.PLASTER,TIN)
	for i in 3:
		var x := (i-1)*2.34
		b.box(Vector3(x,-1.885,.214),Vector3(2.218,2.06,.092),MeshKit.PLASTER,LIGHT)
		b.panel(x,-2.837,.27,2.087,1.92,MeshKit.SHOP,LIGHT,1,.771)
		b.flower_box(Vector3(x,-3.581,.377),1.94,TEAL,RED,true)
	b.canopy(Vector3(.0,-.458,.215),7.55,1.06,TEAL,.288)
	b.frame(Vector3(.0,LEVEL,.0))
	for x: float in [34.84,38.155]:
		_table(b,Vector3(x,0.,61.626),true,RED if x<36 else AZURE)
		_table(b,Vector3(x,0.,64.432),true,TEAL)
		b.flower_box(Vector3(x,.973,66.315),2.72,LIGHT,RED)
		b.flower_box(Vector3(x,.973,59.75),2.72,LIGHT,RED)


func _guard(b: MeshKit,a: Vector3,c: Vector3) -> void:
	var count := ceili(a.distance_to(c)/.48)
	for i in range(count+1):
		var p := a.lerp(c,float(i)/count)
		b.beam(p,p+Vector3.UP*.99,.051,TEAL)
	for h: float in [.19,.583,.98]:
		b.beam(a+Vector3.UP*h,c+Vector3.UP*h,.08 if h>.9 else .048,TEAL if h>.4 else GOLD)
	b.collider(a.lerp(c,.5)+Vector3.UP*.477,(c-a).abs()+Vector3(.107,.96,.107))


func _coffee(b: MeshKit,node: Node3D) -> void:
	b.frame(Vector3(32.235,.0,63.03),-PI*.5)
	b.box(Vector3(0.,1.664,.0),Vector3(6.397,3.33,.064),MeshKit.PLASTER,TEAL)
	for i in 3:
		var x := (i-1)*2.008
		b.box(Vector3(x,1.59,.041),Vector3(1.955,1.702,.089),MeshKit.METAL,LIGHT)
		b.panel(x,.851,.092,1.799,1.486,MeshKit.SHOP,LIGHT,1,.9)
		_hatch(b,Vector3(x,.855,.106),i)
		b.box(Vector3(x,.799,.171),Vector3(1.956,.112,.413),MeshKit.TIMBER,SAND)
		b.box(Vector3(x,2.627,.084),Vector3(1.848,.379,.101),MeshKit.METAL,WINE)
		b.sign_text(node,Vector3(x,2.63,.147),["КОФЕ","ЛИМОНАД","ПИЦЦА"][i],.178,LIGHT)
		for j in 2:
			var p := Vector3(x+.695-.176*j,.856,.231)
			b.rod(p,p+Vector3.UP*.193,.059,LIGHT,MeshKit.SOLID,8,.082)
			b.rod(p+Vector3.UP*.076,p+Vector3.UP*.139,.074,RED,MeshKit.SOLID,8,.081)
			b.rod(p+Vector3.UP*.192,p+Vector3.UP*.21,.085,INK)
	b.box(Vector3(0.,.166,.038),Vector3(6.44,.311,.088),MeshKit.TIMBER,INK)
	b.box(Vector3(0.,2.865,.149),Vector3(6.44,.081,.319),MeshKit.BULB,GOLD)
	b.frame(Vector3(36.02,.0,66.22))
	b.canopy(Vector3(.0,2.713,.04),7.44,1.338,TEAL,.322)
	for side: int in [-1,1]:
		b.flower_box(Vector3(side*2.48,.0,.461),1.71,Color("#e9c078"),RED,true)
		b.box(Vector3(side*2.58,1.315,.004),Vector3(2.181,2.483,.139),MeshKit.PLASTER,TEAL)
		b.panel(side*2.58,.71,.08,1.979,1.686,MeshKit.SHOP,LIGHT,1,.92)
	b.frame(Vector3(28.241,.01,68.44))
	_parasol(b,Vector3.ZERO,GOLD)
	_table(b,Vector3.ZERO,true,TEAL)


func _parasol(b: MeshKit,p: Vector3,col: Color) -> void:
	b.rod(p,p+Vector3.UP*2.75,.032,TIN,MeshKit.METAL)
	for i in 12:
		var u := i*TAU/12.
		var v := (i+1)*TAU/12.
		var a := p+Vector3(cos(u)*1.347,2.23,sin(u)*1.347)
		var c := p+Vector3(cos(v)*1.347,2.23,sin(v)*1.347)
		var m := p+Vector3.UP*2.693
		var n := (c-m).cross(a-m).normalized()
		var color := col if i%2 else LIGHT
		b.quad(a,c,m,m,n,MeshKit.SOLID,Vector2.ONE,color)
		b.quad(a,c,m,m,-n,MeshKit.SOLID,Vector2.ONE,color.darkened(.22))
		b.quad(a,c,c-Vector3.UP*.112,a-Vector3.UP*.112,n.slide(Vector3.UP),MeshKit.SOLID,Vector2.ONE,color)


func _table(b: MeshKit,p: Vector3,seats: bool,col: Color) -> void:
	b.rod(p,p+Vector3.UP*.059,.326,INK,MeshKit.METAL,10)
	b.rod(p,p+Vector3.UP*.743,.082,TIN,MeshKit.METAL)
	b.rod(p+Vector3.UP*.735,p+Vector3.UP*.789,.546,col,MeshKit.METAL,16)
	b.rod(p+Vector3.UP*.781,p+Vector3.UP*.81,.542,LIGHT,MeshKit.METAL,16)
	b.collider(p+Vector3.UP*.402,Vector3(.878,.804,.878))
	for i: int in [-1,1]:
		var q := p+Vector3(i*.239,.815,.122*i)
		b.rod(q,q+Vector3.UP*.175,.053,RED,MeshKit.SOLID,8,.072)
		b.rod(q+Vector3.UP*.173,q+Vector3.UP*.192,.077,LIGHT)
		b.beam(q+Vector3.UP*.179,q+Vector3(.031*i,.278,.015),.012,TEAL)
		var plate := p+Vector3(.13*i,.817,-.244*i)
		b.rod(plate,plate+Vector3.UP*.027,.139,LIGHT,MeshKit.SOLID,10)
		b.oval(plate+Vector3.UP*.064,Vector3(.113,.052,.07),SAND,MeshKit.SOLID,8)
		if seats:
			var stool := p+Vector3(.818*i,.0,.0)
			b.rod(stool,stool+Vector3.UP*.468,.05,TIN,MeshKit.METAL)
			b.rod(stool,stool+Vector3.UP*.055,.181,INK)
			b.rod(stool+Vector3.UP*.45,stool+Vector3.UP*.523,.222,col,MeshKit.METAL,10)
			b.collider(stool+Vector3.UP*.255,Vector3(.41,.51,.41))


func _planting(b: MeshKit) -> void:
	b.frame(Vector3(.0,.0,.0))
	b.bench(Vector3(24.53,.0,51.87),2.31)
	b.lamp_post(Vector3(22.24,.0,51.68),1.)
	b.lamp_post(Vector3(32.44,.0,53.51),-1.)
	b.flower_box(Vector3(24.55,.0,51.259),3.6,TEAL,RED,true)
	b.flower_box(Vector3(26.582,.0,51.973),.851,LIGHT,RED,true)
	b.flower_box(Vector3(30.24,.0,69.239),1.722,LIGHT,RED,true)
	b.frame(Vector3(32.48,.0,56.77),-PI*.5)
	b.bench(Vector3(.0,.0,.0),2.44)
	b.flower_box(Vector3(.0,.0,-.655),2.95,TEAL,RED,true)


func _hatch(b: MeshKit,p: Vector3,i: int) -> void:
	if i == 0:
		var machine := p+Vector3(-.205,.0,.12)
		b.box(machine+Vector3.UP*.334,Vector3(.942,.652,.215),MeshKit.METAL,WINE)
		b.box(machine+Vector3(.0,.278,.121),Vector3(.85,.436,.054),MeshKit.METAL,INK)
		for side: int in [-1,1]:
			var q := machine+Vector3(.201*side,.367,.18)
			b.rod(q,q+Vector3.UP*.149,.061,TIN,MeshKit.METAL)
			b.rod(q-Vector3.UP*.262,q-Vector3.UP*.129,.063,LIGHT)
			b.oval(q+Vector3.UP*.19,Vector3.ONE*.04,GOLD,MeshKit.BULB)
	elif i == 1:
		b.box(p+Vector3(-.095,.061,.117),Vector3(1.075,.11,.29),MeshKit.TIMBER,SAND)
		for j in 3:
			var q := p+Vector3(.31*j-.418,.11,.133)
			b.rod(q,q+Vector3.UP*.437,.14,[GOLD,RED,Color("#8db638")][j],MeshKit.METAL,10)
			b.rod(q+Vector3.UP*.433,q+Vector3.UP*.514,.146,LIGHT,MeshKit.METAL,10,.052)
			b.rod(q+Vector3(.0,.113,.12),q+Vector3(.0,.113,.207),.019,INK)
			b.box(q+Vector3(0.,.261,.134),Vector3(.156,.097,.01),MeshKit.PLASTER,LIGHT)
	else:
		b.box(p+Vector3(-.184,.313,.127),Vector3(1.05,.62,.228),MeshKit.METAL,INK)
		for j in 3:
			var q := p+Vector3(-.185,.068+.185*j,.179)
			b.box(q,Vector3(.958,.03,.271),MeshKit.METAL,TIN)
			b.rod(q+Vector3.UP*.021,q+Vector3.UP*.085,.288,GOLD,MeshKit.TIMBER,10)
			for k in 5:
				var d := Vector3(.162*cos(1.26*k),.086,.127*sin(1.26*k))
				b.rod(q+d,q+d+Vector3.UP*.023,.059,RED,MeshKit.SOLID,6)

