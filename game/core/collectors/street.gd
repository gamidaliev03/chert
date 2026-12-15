extends Node3D

const B := preload("res://world/brod/urban_mesh.gd")
const Paint := preload("res://world/brod/finishes.gd")
const Goods := preload("res://core/collectors/stock.gd")
const Chase := preload("res://core/collectors/run.gd")
const INK := Goods.INK
const GOLD := Goods.GOLD
const TEAL := Goods.TEAL
const MINT := Goods.MINT
const STEEL := Goods.STEEL
const WOOD := Goods.WOOD
const PAPER := Goods.PAPER
const RED := Goods.RED
const BLACK := Goods.BLACK
const PLUM := Color("#743549")
const SHADE := Color("#173f44")
const LEAF := Color("#608145")
const CREAM := Color("#e7c69e")
const BLUE := Color("#4283a4")
const SAND := Color("#ba8851")
const GRASS := Color("#789443")
const BRICK := Color("#a06445")
const SILL := Color("#ead6ba")

var paint: ShaderMaterial
var gates: Array[Node3D] = []
var tray: Node3D
var slip: Node3D
var stamp: Node3D
var shutter: Node3D
var balloons: Array[Node3D] = []
var hands: Array[Node3D] = []


func build(amount: int) -> void:
	paint = Paint.frontage()
	paint.set_shader_parameter("wet",.17)
	paint.set_shader_parameter("night",.23)
	_pavement()
	_arcade()
	_receiving()
	_van()
	_crosswalk()
	_desk(amount)
	_landmarks()


func _pavement() -> void:
	var paving := MeshInstance3D.new()
	var tile := PlaneMesh.new()
	tile.size = Vector2(153.,96.)
	paving.mesh = tile
	paving.position = Vector3(24.,-.009,.0)
	var floor_paint := ShaderMaterial.new()
	floor_paint.shader = preload("res://core/collectors/pavers.gdshader")
	floor_paint.set_shader_parameter("surfaces",Paint.SURFACES)
	floor_paint.set_shader_parameter("fronts",Paint.FRONTS)
	paving.material_override = floor_paint
	add_child(paving)
	for section in 4:
		var b := B.new()
		for side: float in [-1.,1.]:
			for i in 24:
				var x := section*16.-8.+(i+.5)*2./3.
				b.box(Vector3(x,.027,side*3.562),Vector3(.655,.097,.223),B.PLASTER,CREAM if i%4<2 else STEEL)
			for i in 8:
				var x := section*16.-7.5+i*2.
				var z := side*3.823
				if i==0 or i==7:
					b.box(Vector3(x,.012,z),Vector3(1.42,.037,.391),B.METAL,BLACK)
					for k in 13:
						b.box(Vector3(x-.648+.108*k,.038,z),Vector3(.044,.019,.369),B.METAL,STEEL)
			if side<0.:
				continue
			for pair in 3:
				var x := section*16.-5.8+pair*5.34
				var z := 4.65+.27*sin(section*2.+pair)
				b.box(Vector3(x,.182,z),Vector3(2.98,.394,.84),B.PLASTER,CREAM)
				b.box(Vector3(x,.381,z),Vector3(3.052,.066,.91),B.METAL,INK)
				for k in 11:
					var centre := Vector3(x-1.27+.254*k,.512+.065*sin(k*1.8),z+.063*cos(k*2.37))
					b.oval(centre,Vector3(.33,.21,.34),GRASS if k%2 else LEAF,B.FOLIAGE)
					b.oval(centre+Vector3(.07,.182,.042),Vector3(.083,.061,.082),RED if k%3 else GOLD,B.BLOOM)
			for i in 3:
				var x := section*16.-3.21+i*5.32
				if x>54.:
					continue
				b.rod(Vector3(x,.0,4.37),Vector3(x,.557,4.37),.077,INK,B.METAL,10)
				b.rod(Vector3(x,.363,4.37),Vector3(x,.482,4.37),.079,GOLD,B.METAL,10)
		b.finish(self,paint)
	for i in 4:
		var b := B.new()
		var start := -13.+i*24.
		for j in 4:
			var x := start+j*6.01
			var far := -18.23-.74*cos(x)
			var h := 12.1+sin(x)*2.59
			var wall := Color("#b2baa8") if j%2 else Color("#cdbca4")
			b.box(Vector3(x,h*.5,far-3.1),Vector3(5.93,h,6.23),B.PLASTER,wall)
			b.box(Vector3(x,h+.07,far-3.1),Vector3(6.07,.249,6.45),B.METAL,STEEL)
			for floor_i in floori(h/2.81):
				for column in [-1.78,.0,1.78]:
					var at := Vector3(x+column,1.772+floor_i*2.81,far+.071)
					b.box(at,Vector3(1.29,1.64,.153),B.FLAT,PAPER,1.57)
					b.box(at+Vector3(.0,-.82,.042),Vector3(1.53,.068,.264),B.PLASTER,SILL)
		b.finish(self,paint)


func _arch(b: B, x: float, z: float, width: float, color: Color, letter: String, size := .27) -> void:
	b.box(Vector3(x,1.784,z-.754),Vector3(width,3.636,1.387),B.PLASTER,color)
	b.box(Vector3(x,.207,z+.027),Vector3(width,.443,.215),B.BRICK,CREAM)
	b.box(Vector3(x,3.44,z+.262),Vector3(width+.035,.163,.724),B.METAL,INK)
	b.box(Vector3(x,3.031,z+.213),Vector3(width-.056,.686,.439),B.METAL,color)
	b.box(Vector3(x,2.689,z+.263),Vector3(width-.127,.053,.459),B.METAL,GOLD)
	b.sign_text(self,Vector3(x,3.052,z+.454),letter,size,PAPER,.0,1)
	for side: float in [-1.,1.]:
		var edge := x+side*(width*.5-.122)
		b.box(Vector3(edge,1.441,z+.171),Vector3(.218,2.97,.361),B.PLASTER,SILL)
		b.box(Vector3(edge,.174,z+.171),Vector3(.298,.347,.443),B.METAL,INK)
		b.box(Vector3(edge,2.545,z+.206),Vector3(.376,.121,.448),B.METAL,GOLD)


func _arcade() -> void:
	var b := B.new()
	var back := -6.83
	b.box(Vector3(-1.,4.75,-9.49),Vector3(18.65,9.5,5.3),B.BRICK,Color("#ba8563"))
	b.box(Vector3(-1.,8.12,back+.21),Vector3(18.84,.286,.68),B.METAL,PAPER)
	for i in 10:
		var x := -9.1+1.811*i
		b.box(Vector3(x,5.921,back+.11),Vector3(1.444,2.184,.25),B.FLAT,Color("#ffeac6"),2.13)
		b.box(Vector3(x,4.787,back+.327),Vector3(1.626,.112,.46),B.METAL,SILL)
		b.box(Vector3(x-.794,5.993,back+.2),Vector3(.094,3.802,.42),B.PLASTER,SILL)
		if i%3==1:
			b.flower_box(Vector3(x,4.844,back+.415),1.362,TEAL,RED)
	back = -6.49
	_arch(b,-5.77,back,5.34,PLUM,"КОФЕ  В  ДОЛГ",.294)
	_arch(b,-.16,back,5.81,TEAL,"ПУЗЫРЧАТЫЙ   КОНЬ",.288)
	_arch(b,5.39,back,5.22,BLUE,"ОБМЕН • ВОЗВРАТ",.269)
	for sx in [-5.76,5.38]:
		b.panel(sx,.43,back+.015,4.55,2.06,B.SHOP,PAPER,1,.78)
		for side: float in [-1.,1.]:
			b.box(Vector3(sx+side*.71,1.405,back+.053),Vector3(.078,2.182,.138),B.METAL,PAPER)
		b.canopy(Vector3(sx,2.643,back+.28),4.915,1.271,PLUM if sx<.0 else BLUE,.35)
		b.box(Vector3(sx,.816,back+.325),Vector3(4.56,.179,.699),B.TIMBER,WOOD)
	for i in 4:
		var x := -.16-1.865+1.24*i
		b.box(Vector3(x,1.265,back+.042),Vector3(1.186,2.373,.146),B.SHOP,Color("#b7e4ee"),1.672)
		b.box(Vector3(x,1.031,back+.123),Vector3(1.223,.078,.109),B.METAL,TEAL)
		b.box(Vector3(x,.21,back+.119),Vector3(1.237,.273,.098),B.METAL,INK)
		b.box(Vector3(x+.586,1.251,back+.127),Vector3(.081,2.48,.144),B.METAL,PAPER)
	for i in 3:
		b.box(Vector3(-.12,.041+i*.072,back+1.182-i*.35),Vector3(5.26,.076,1.049),B.PLASTER,SILL)
	b.box(Vector3(-.13,.222,back+.84),Vector3(2.448,.028,1.124),B.SOLID,TEAL)
	for i in 6:
		var x := -7.18+i*.281
		b.rod(Vector3(x,.90,back+.44),Vector3(x,1.092,back+.44),.063,PAPER if i%2 else GOLD,B.SOLID,10,.095)
		b.rod(Vector3(x,1.088,back+.44),Vector3(x,1.121,back+.44),.098,BLACK,B.SOLID,10)
	b.box(Vector3(5.61,.487,-5.119),Vector3(2.842,.949,.819),B.TIMBER,WOOD)
	b.box(Vector3(5.61,.961,-5.119),Vector3(2.992,.074,.889),B.METAL,BLUE)
	for i in 6:
		Goods.carton(b,Vector3(6.3,1.+i*.09,-5.11),Vector3(.53,.084,.36),PAPER)
	_monitor(b,Vector3(4.714,1.,-5.045))
	b.bench(Vector3(-5.59,.0,-4.53),2.37,false)
	b.flower_box(Vector3(-3.13,.0,-4.614),1.57,TEAL,GOLD,true)
	b.flower_box(Vector3(2.774,.0,-4.65),1.29,PLUM,RED,true)
	b.string_lights(Vector3(-9.72,4.42,-4.91),Vector3(8.86,4.39,-4.91),.582,27)
	for x in [-9.6,8.74]:
		b.rod(Vector3(x,.0,-4.91),Vector3(x,4.472,-4.91),.084,INK,B.METAL)
	b.finish(self,paint)


func _monitor(b: B, p: Vector3) -> void:
	b.rod(p,p+Vector3.UP*.354,.048,INK)
	b.box(p+Vector3.UP*.483,Vector3(.673,.459,.098),B.METAL,INK)
	b.box(p+Vector3(.0,.485,.052),Vector3(.562,.352,.015),B.SOLID,SHADE)
	for j in 4:
		b.box(p+Vector3(-.067,.593-j*.071,.063),Vector3(.338-.036*j,.023,.014),B.BULB,MINT)


func _receiving() -> void:
	var b := B.new()
	var z := -6.24
	b.box(Vector3(16.28,3.816,-9.55),Vector3(16.42,7.65,6.52),B.BRICK,Color("#a87056"))
	b.box(Vector3(16.28,3.55,z),Vector3(16.42,7.32,.14),B.SOLID,Color("#416477"))
	for k in 74:
		b.box(Vector3(8.32+k*.218,4.421,z+.055),Vector3(.077,5.11,.145),B.METAL,Color("#587587"))
	for bay in 3:
		var x := 10.947+5.27*bay
		b.box(Vector3(x,1.816,z+.18),Vector3(4.57,3.61,.423),B.METAL,INK)
		if bay!=1:
			b.panel(x,.11,z+.407,4.14,3.382,B.GARAGE,PAPER,1)
			for j in 7:
				b.box(Vector3(x,.493*j+.32,z+.421),Vector3(4.215,.065,.058),B.METAL,STEEL)
		else:
			b.box(Vector3(x,1.814,z+.39),Vector3(4.145,3.46,.093),B.SOLID,BLACK)
			for j in 9:
				Goods.carton(b,Vector3(x+.91*(j%3-1),floorf(j/3.)*.61,z+.891),Vector3(.888,.61,.796))
		for side: float in [-1.,1.]:
			var xx := x+side*2.212
			b.box(Vector3(xx,1.796,z+.45),Vector3(.24,3.65,.262),B.METAL,GOLD)
			for j in 8:
				b.box(Vector3(xx,.21+.447*j,z+.579),Vector3(.249,.241,.052),B.METAL,INK)
		b.box(Vector3(x,3.919,z+.267),Vector3(4.707,.594,.248),B.METAL,INK)
		var title: String = ["ПРИЁМ   01","РАЗГРУЗКА   02","ЭКСПРЕСС   03"][bay]
		b.sign_text(self,Vector3(x,3.944,z+.417),title,.309,GOLD)
		b.box(Vector3(x,3.452,z+.454),Vector3(2.309,.083,.217),B.BULB,PAPER)
		b.box(Vector3(x,4.334,z+.947),Vector3(5.31,.184,2.378),B.METAL,RED)
	for index in 4:
		var x := 9.4+4.42*index
		for j in 3:
			b.box(Vector3(x,.059+j*.122,-4.66),Vector3(1.341,.097,.974),B.TIMBER,WOOD)
			for s in [-1.,1.]:
				b.box(Vector3(x+.4*s,.115+j*.122,-4.66),Vector3(.12,.082,.915),B.TIMBER,SAND)
		for j in 2 if index%2 else 1:
			Goods.carton(b,Vector3(x,.383+j*.652,-4.66),Vector3(1.02,.652,.812),Goods.CLAY if index%2 else SAND)
	b.finish(self,paint)


func _van() -> void:
	var b := B.new()
	var x := 34.56
	var z := -5.70
	# The mobile office is a converted delivery van. Keep the flat ramp
	# directly below the director's feet when the shutter starts to lift.
	b.box(Vector3(x,.39,z),Vector3(7.65,.27,2.34),B.METAL,BLACK)
	b.box(Vector3(x,.556,z),Vector3(7.88,.19,2.58),B.METAL,GOLD)
	b.box(Vector3(x-.92,1.83,z-.15),Vector3(5.759,2.34,2.36),B.METAL,PLUM)
	b.box(Vector3(x-.92,2.997,z-.13),Vector3(5.971,.21,2.512),B.METAL,PAPER)
	b.box(Vector3(x-.92,2.746,z+1.049),Vector3(5.716,.279,.102),B.METAL,GOLD)
	b.box(Vector3(x-.92,2.128,z+1.063),Vector3(5.691,.712,.132),B.METAL,TEAL)
	b.box(Vector3(x-.92,.729,z+1.131),Vector3(5.741,.165,.13),B.METAL,INK)
	b.box(Vector3(x+2.774,1.491,z),Vector3(1.575,1.91,2.369),B.METAL,PAPER)
	b.box(Vector3(x+3.812,.986,z),Vector3(.659,.794,2.373),B.METAL,RED)
	b.box(Vector3(x+2.775,1.909,z+1.187),Vector3(1.262,.834,.078),B.METAL,INK)
	b.box(Vector3(x+2.775,1.912,z+1.224),Vector3(1.181,.741,.04),B.METAL,BLUE)
	b.beam(Vector3(x+2.269,1.61,z+1.251),Vector3(x+2.578,2.217,z+1.251),.046,STEEL)
	b.beam(Vector3(x+2.588,1.61,z+1.251),Vector3(x+2.897,2.217,z+1.251),.046,STEEL)
	b.box(Vector3(x+2.8,2.486,z),Vector3(1.871,.199,2.536),B.METAL,RED)
	b.rod(Vector3(x+2.76,2.589,z),Vector3(x+2.76,2.861,z),.139,GOLD,B.BULB,12,.112)
	b.box(Vector3(x+2.33,1.312,z+1.217),Vector3(.37,.093,.07),B.METAL,INK)
	b.box(Vector3(x+4.091,.584,z),Vector3(.401,.212,2.623),B.METAL,INK)
	b.box(Vector3(x+3.93,1.059,z+1.18),Vector3(.352,.207,.171),B.BULB,PAPER)
	for xx: float in [x-2.77,x+2.779]:
		for side: float in [-1.,1.]:
			var p := Vector3(xx,.49,z+side*1.143)
			b.rod(p+Vector3.FORWARD*.213,p+Vector3.BACK*.213,.493,BLACK,B.SOLID,22)
			b.rod(p+Vector3.FORWARD*.229,p+Vector3.BACK*.229,.311,STEEL,B.METAL,16)
			b.rod(p+Vector3.FORWARD*.247,p+Vector3.BACK*.247,.149,INK,B.METAL,14)
			for i in 7:
				var a := i*TAU/7.
				b.oval(p+Vector3(.227*cos(a),.227*sin(a),.24),Vector3.ONE*.032,INK)
	var side_x := 32.826
	Goods.percent(b,Vector3(31.61,1.674,-4.514),1.31,GOLD,TEAL)
	b.sign_text(self,Vector3(side_x+.364,2.141,-4.493),"ДО ПОЛУЧКИ",.236,PAPER)
	b.sign_text(self,Vector3(side_x+.291,1.542,-4.494),"ВЫЕЗД 24/8",.231,GOLD)
	b.sign_text(self,Vector3(side_x+.223,1.152,-4.493),"7% В ДЕНЬ",.186,PAPER)
	var sx := 35.48
	b.box(Vector3(sx,1.808,-4.492),Vector3(1.911,2.469,.149),B.METAL,INK)
	for side: float in [-1.,1.]:
		b.box(Vector3(sx+side*.966,1.813,-4.353),Vector3(.102,2.401,.138),B.METAL,GOLD)
	b.box(Vector3(sx,2.942,-4.378),Vector3(2.096,.167,.218),B.BULB,PAPER)
	for i in 4:
		b.box(Vector3(sx,.521-i*.15,-4.254+i*.314),Vector3(1.806,.162,.364),B.METAL,INK)
		b.box(Vector3(sx,.595-i*.15,-4.103+i*.314),Vector3(1.856,.028,.064),B.METAL,GOLD)
	var left := 29.618
	b.box(Vector3(left,1.829,-6.86),Vector3(2.521,3.829,2.16),B.TIMBER,TEAL)
	b.canopy(Vector3(left,3.195,-5.78),2.756,.85,PLUM)
	b.panel(left,1.13,-5.755,2.025,1.62,B.SHOP,PAPER,1)
	b.box(Vector3(left,1.069,-5.507),Vector3(2.366,.131,.682),B.TIMBER,WOOD)
	b.sign_text(self,Vector3(left,3.452,-5.772),"УЗНАТЬ ДОЛГ",.204,PAPER)
	b.flower_box(Vector3(left,.0,-5.191),2.25,RED,GOLD,true)
	# A brass clock counts the visit all the way to the stamp.
	_clock(b,Vector3(31.91,4.032,-4.897))
	b.box(Vector3(34.696,3.874,-5.281),Vector3(5.219,1.23,.298),B.METAL,INK)
	b.box(Vector3(34.73,3.86,-5.119),Vector3(5.126,1.048,.053),B.METAL,PLUM)
	b.sign_text(self,Vector3(34.79,3.86,-5.061),"ВЫЕЗДНОЙ  ОТДЕЛ",.354,PAPER)
	for i in 14:
		b.oval(Vector3(32.442+i*.348,4.427,-5.112),Vector3.ONE*.058,GOLD,B.BULB,8)
	for xx in [33.2,36.21]:
		b.box(Vector3(xx,3.31,-5.28),Vector3(.157,.681,.142),B.METAL,GOLD)
	b.finish(self,paint)
	shutter = Goods.node(self,Vector3(sx,2.94,-4.254))
	b = B.new()
	b.box(Vector3(.0,-1.141,.0),Vector3(1.773,2.302,.083),B.METAL,STEEL)
	for i in 12:
		b.box(Vector3(.0,-.093-.188*i,.074),Vector3(1.778,.156,.064),B.METAL,PAPER)
	Goods.percent(b,Vector3(.0,-1.071,.142),1.25,PLUM,PAPER)
	b.finish(shutter,paint)


func _clock(b: B, p: Vector3) -> void:
	b.rod(p,p+Vector3.BACK*.314,.812,GOLD,B.METAL,32)
	b.rod(p+Vector3.BACK*.296,p+Vector3.BACK*.371,.702,PAPER,B.SOLID,32)
	for i in 12:
		var angle := i*TAU/12.
		var mid := p+Vector3.BACK*.38
		b.beam(mid+Vector3(sin(angle),cos(angle),.0)*.54,mid+Vector3(sin(angle),cos(angle),.0)*.646,.043,PLUM)
	for i in 2:
		var hand := Goods.node(self,p+Vector3.BACK*(.393+.018*i))
		var build := B.new()
		build.beam(Vector3.DOWN*.083,Vector3.UP*(.501 if i else .342),.045,INK if i==0 else RED)
		build.oval(Vector3.ZERO,Vector3.ONE*.061,INK)
		build.finish(hand,paint)
		hands.append(hand)


func _crosswalk() -> void:
	var b := B.new()
	var behind := -8.23
	b.box(Vector3(47.,2.203,-8.865),Vector3(13.82,4.318,1.422),B.BRICK,BRICK)
	for i in 8:
		var x := 40.963+1.727*i
		b.box(Vector3(x,2.463,behind+.174),Vector3(1.339,2.044,.169),B.FLAT,CREAM,2.01)
		b.box(Vector3(x,1.418,behind+.227),Vector3(1.417,.099,.325),B.PLASTER,SILL)
		b.box(Vector3(x+.789,2.069,behind+.263),Vector3(.216,4.117,.52),B.BRICK,CREAM)
	b.box(Vector3(46.971,4.256,behind+.284),Vector3(14.008,.265,.972),B.METAL,TEAL)
	b.sign_text(self,Vector3(46.17,3.798,behind+.438),"ИСТЦЫ    /    ОТВЕТЧИКИ    /    ЕЩЁ НЕ РЕШИЛИ",.278,PAPER)
	b.rod(Vector3(40.,.0,-5.13),Vector3(40.,4.45,-5.13),.082,INK)
	b.rod(Vector3(51.,.0,-5.13),Vector3(51.,4.45,-5.13),.082,INK)
	b.string_lights(Vector3(40.,4.43,-5.13),Vector3(51.,4.43,-5.13),.486,18)
	for i in 3:
		var x := 41.1+4.48*i
		b.flower_box(Vector3(x,.0,-4.16),1.85,TEAL,RED,true)
		if i<2:
			b.bench(Vector3(x+2.1,.0,-5.06),2.21,false)
	for i in 5:
		var x := 40.913+i*2.402
		b.rod(Vector3(x,.0,-4.26),Vector3(x,.94,-4.26),.062,INK,B.METAL,10)
		b.oval(Vector3(x,.963,-4.26),Vector3.ONE*.102,GOLD,B.METAL,10)
		if i>0:
			var a := Vector3(x-2.402,.836,-4.26)
			var last := a
			for j in range(1,9):
				var next := a+Vector3(2.402*j/8.,-.27*sin(PI*j/8.),.0)
				b.beam(last,next,.055,PLUM)
				last = next
	b.finish(self,paint)


func _desk(amount: int) -> void:
	var b := B.new()
	var x := Chase.WINDOW.x
	var z := -4.78
	_arch(b,x,z,5.98,PLUM,"ОКНО  СВЕРКИ",.392)
	b.panel(x,.846,z+.067,5.289,1.746,B.SHOP,PAPER,1)
	b.box(Vector3(x,.516,z+.403),Vector3(5.217,1.025,.579),B.TIMBER,WOOD)
	b.box(Vector3(x,1.041,z+.687),Vector3(5.457,.12,.973),B.METAL,TEAL)
	b.canopy(Vector3(x,2.734,z+.422),5.528,.829,TEAL,.191)
	_monitor(b,Vector3(x-1.788,1.111,z+.911))
	for j in 4:
		b.box(Vector3(x+1.476,.58+j*.119,z+.709),Vector3(1.064,.073,.073),B.METAL,GOLD)
	for j in 7:
		Goods.carton(b,Vector3(x+1.825,1.113+j*.079,z+.719),Vector3(.556,.072,.442),PAPER if j%2 else CREAM)
	# The copier stands forward of the window so the case actually reaches it.
	var copier := Vector3(x+.454,.0,-2.684)
	b.box(copier+Vector3.UP*.56,Vector3(1.398,1.112,.903),B.METAL,TEAL)
	b.box(copier+Vector3.UP*.082,Vector3(1.493,.165,.931),B.METAL,INK)
	for j in 3:
		b.box(copier+Vector3(.0,.29+.223*j,.458),Vector3(1.181,.198,.032),B.METAL,CREAM)
		b.box(copier+Vector3(.0,.331+.223*j,.489),Vector3(.531,.047,.094),B.METAL,INK)
	b.box(copier+Vector3(.0,.97,.471),Vector3(1.289,.133,.082),B.METAL,INK)
	b.box(copier+Vector3(.0,1.105,.0),Vector3(1.451,.093,.95),B.METAL,INK)
	b.box(copier+Vector3(.0,1.159,.0),Vector3(1.268,.028,.818),B.BULB,MINT)
	b.box(copier+Vector3(.0,1.208,-.363),Vector3(1.082,.134,.152),B.METAL,BLACK)
	b.box(Vector3(x+2.619,2.751,-6.27),Vector3(.527,5.492,.536),B.BRICK,BRICK)
	b.box(Vector3(x+5.97,3.21,-7.18),Vector3(6.12,6.39,3.102),B.BRICK,BRICK)
	b.finish(self,paint)
	tray = Goods.node(self,copier+Vector3(.0,1.19,.0))
	slip = Goods.node(self,copier+Vector3(.0,1.252,-.353))
	b = B.new()
	b.box(Vector3(.0,.952,.0),Vector3(1.674,1.893,.026),B.SOLID,PAPER)
	b.box(Vector3(.0,1.771,.027),Vector3(1.676,.287,.027),B.SOLID,PLUM)
	b.sign_text(slip,Vector3(.0,1.768,.052),"СВЕРКА",.177,PAPER)
	b.sign_text(slip,Vector3(.0,1.424,.053),"ДОЛЖНИК",.119,INK)
	b.sign_text(slip,Vector3(.0,1.211,.053),"С. ПРОЦЕНТОВИЧ",.121,PLUM)
	b.sign_text(slip,Vector3(.0,.932,.053),"КОМУ",.12,INK)
	b.sign_text(slip,Vector3(.0,.68,.053),"САМОМУ СЕБЕ",.147,PLUM)
	var label := "ЗА ВЫЕЗД" if amount<=0 else "%d ₽" % amount
	b.sign_text(slip,Vector3(.0,.266,.054),label,.117,TEAL)
	for i in 12:
		b.box(Vector3(-.739+i*.133,.503,.028),Vector3(.089,.015,.008),B.SOLID,INK)
	b.finish(slip,paint)
	stamp = Goods.node(slip,Vector3(.0,.319,.076))
	stamp.rotation.z = .15
	b = B.new()
	b.box(Vector3.ZERO,Vector3(1.446,.401,.029),B.METAL,RED)
	b.sign_text(stamp,Vector3(.0,.0,.031),"ПРОВЕРЕНО",.157,PAPER)
	b.finish(stamp,paint)


func _tree(b: B, foot: Vector3, h: float, n: int) -> void:
	var dry := WOOD.darkened(.29)
	b.rod(foot,foot+Vector3.UP*h*.79,.158,dry,B.TIMBER,10,.087)
	for k in 9:
		var a := 2.43*k+n
		var span := Vector3(cos(a),.0,sin(a))
		var trunk := foot+Vector3.UP*h*(.5+.18*k/9.)
		var apex := trunk+Vector3.UP*h*(.11+.17*k/9.)+span*h*.228*(1.-k*.054)
		b.rod(trunk,apex,.074,dry,B.TIMBER,6,.035)
		var tint := GRASS.lerp(LEAF,absf(cos(a))).lightened(k*.017)
		b.oval(apex,Vector3(.96,.85,.923)*h*.214,tint,B.FOLIAGE,8)
		for j in 3:
			var point := apex+Vector3(cos(3.*j+k),-.43+.26*j,sin(a+j))*h*.16
			b.oval(point,Vector3(.44,.43,.61),tint.lightened(.04),B.FOLIAGE)
			b.oval(point+Vector3(.0,-.16,.21),Vector3(.1,.094,.116),GOLD if j==1 else Goods.CORAL,B.BLOOM,6)


func _landmarks() -> void:
	var b := B.new()
	for i in 17:
		var pos := Vector3(-14.36+i*4.74,.0,-11.84-.88*sin(i))
		_tree(b,pos,5.72+.71*sin(3.*i),i)
	for pos: Vector3 in [Vector3(-7.91,.0,-4.28),Vector3(7.95,.0,-5.67),Vector3(24.74,.0,-5.31),
			Vector3(27.3,.0,-4.26),Vector3(39.66,.0,-6.15),Vector3(52.6,.0,-6.11),Vector3(59.3,.0,-4.35)]:
		_tree(b,pos,4.37,roundi(pos.x))
		b.rod(pos,pos+Vector3.UP*.28,.604,INK,B.PLASTER,14,.709)
		b.rod(pos+Vector3.UP*.27,pos+Vector3.UP*.317,.734,CREAM,B.PLASTER,16)
		b.rod(pos+Vector3.UP*.31,pos+Vector3.UP*.326,.556,WOOD,B.TIMBER,16)
	for i in 5:
		var p := Vector3(26.87+i*2.969,.0,-8.166)
		b.rod(p,p+Vector3.UP*1.723,.074,INK,B.METAL,8)
		for j in 4:
			b.box(p+Vector3(1.47,.42+j*.215,.0),Vector3(2.984,.194,.061),B.TIMBER,CREAM)
	b.bench(Vector3(26.18,.0,-5.697),1.82,false)
	for i in 8:
		var x := -8.84+i*9.45
		b.lamp_post(Vector3(x,.0,-7.4),1. if i%2 else -1.)
	for x: float in [-7.16,7.72,23.72,57.5]:
		for side: float in [-1.,1.]:
			var p := Vector3(x,.0,side*3.76)
			b.rod(p,p+Vector3.UP*.931,.106,INK,B.METAL)
			b.rod(p+Vector3.UP*.84,p+Vector3.UP*.937,.11,GOLD,B.METAL)
			if x>0. and x<30.:
				var pivot := Goods.node(self,p)
				gates.append(pivot)
				var barrier := B.new()
				barrier.box(Vector3(.0,.766,-side*1.893),Vector3(.082,.161,3.778),B.METAL,PAPER)
				for j in 9:
					barrier.box(Vector3(.0,.767,-side*(.32+.392*j)),Vector3(.09,.166,.165),B.METAL,RED)
				barrier.finish(pivot,paint)
	for centre: Vector3 in [Vector3(2.37,.0,-5.069),Vector3(-3.31,.0,-4.806),Vector3(29.03,.0,-4.54),Vector3(37.84,.0,-4.56),Vector3(57.76,.0,-4.07)]:
		for j in 3:
			var pivot := Goods.node(self,centre+Vector3(.31*(j-1),.24,.0))
			var thread := B.new()
			var point := Vector3(.171*(j-1),1.77+j*.412,.0)
			thread.beam(Vector3.ZERO,point,.012,PAPER)
			var col: Color = [GOLD,RED,TEAL][j]
			thread.oval(point,Vector3(.298,.389,.294),col,B.METAL,14)
			thread.oval(point+Vector3(.147,.166,.184),Vector3(.037,.068,.039),PAPER)
			Goods.percent(thread,point+Vector3.BACK*.291,.431,PAPER,col)
			thread.finish(pivot,paint)
			balloons.append(pivot)
	b.finish(self,paint)


func pose(run: Chase, dt: float, calm: bool) -> void:
	var t := .0 if calm else run.clock
	for i in hands.size():
		hands[i].rotation.z = -.64+1.94*i-t*(3.78 if i else .47)
	for i in balloons.size():
		balloons[i].rotation.z = .065*sin(t*1.837+i*.42)+.024*sin(t*2.724-i)
		balloons[i].rotation.x = .041*cos(t*1.554+i)
	for i in gates.size():
		var barrier := gates[i]
		var threshold := 1+floori(i*.5)
		var open := run.stage>threshold or run.stage==threshold and run.state=="passage"
		var side := -1. if i%2==0 else 1.
		barrier.position.z = move_toward(barrier.position.z,side*(7.81 if open else 3.76),dt*6.74)
	var u := .0 if run.stage<3 else (smoothstep(.0,.66,run.age) if run.state=="director" else 1.)
	shutter.scale.y = maxf(.022,1.-u)
	shutter.visible = u<1.
	slip.visible = run.state=="printing" and run.age>.68
	if slip.visible:
		var up := smoothstep(.68,1.34,run.age)
		slip.scale.y = maxf(.004,up)
		slip.rotation.x = -.19+.041*sin(t*7.)*sin(PI*up)
		stamp.visible = run.age>=5.48
		stamp.scale = Vector3.ONE*(1.+.41*(1.-smoothstep(5.48,5.69,run.age)))
