extends RefCounted

## The crane and its operator belong to the current episode. Leave the square
## between the striped gate and the cotton candy booth clear for their scene.
const Kit := preload("res://world/brod/urban_mesh.gd")
const Finish := preload("res://world/brod/finishes.gd")
const Terrain := preload("res://world/region_terrain.gd")
const Birch := preload("res://art/canon_grove/birch.tscn")
const INK := Color("#1b3644")
const CREAM := Color("#fff0c9")
const GOLD := Color("#ffad32")
const RED := Color("#e44526")
const SKY := Color("#38a1b6")
const GREEN := Color("#268977")
const ROSE := Color("#e45178")
const ORANGE := Color("#f47631")
const PALETTE := [RED,GOLD,SKY,GREEN,ROSE,ORANGE]
const CENTER := Vector3(61.61,11.21,220.68)
const CAR_COUNT := 12
const RADIUS := 7.472
const BASE := 1.573
var _paint := Finish.frontage()
var _halo := ShaderMaterial.new()
var _light: OmniLight3D
var _platform_light: OmniLight3D
var _night := .0


class Wheel extends Node3D:
	# The ride director can take over for one paid revolution. The pin at
	# angle zero carries car 0. Keep seats level even while seeking directly.
	var cars: Array[Node3D] = []
	var controlled := false
	var cashier: Node3D
	var front_frame := Node3D.new()
	var front_ring := Node3D.new()

	func close_view(near: bool) -> void:
		# Only the south supports lie between the portrait camera and the
		# occupant. The rear spokes and half of each axle still carry the car.
		front_frame.visible = not near
		front_ring.visible = not near

	func set_angle(angle: float) -> void:
		rotation.z = angle
		for car in cars:
			car.rotation.z = -rotation.z

	func _process(delta: float) -> void:
		if not controlled:
			set_angle(fposmod(rotation.z + delta*.103,TAU))
		if cashier:
			var camera := get_viewport().get_camera_3d()
			if camera:
				var d := camera.global_position.distance_squared_to(cashier.global_position)
				if d < 31.*31.:
					cashier.call("walk_at",.0,d,delta)
					cashier.rotation.y = PI + clampf((camera.global_position.x-cashier.global_position.x)*.103,-.47,.47)


func _init() -> void:
	_halo.shader = preload("res://world/brod/glow.gdshader")


func set_hour(hour: float) -> void:
	_night = 1.-smoothstep(.11,.7,Finish.daylight(hour))
	_halo.set_shader_parameter("night",_night)
	_paint.set_shader_parameter("night",_night)
	if is_instance_valid(_light):
		_light.light_energy = .81*_night
	if is_instance_valid(_platform_light):
		_platform_light.light_energy = .97*_night


func set_weather(season: int,wet: float) -> void:
	_paint.set_shader_parameter("season",season)
	_paint.set_shader_parameter("wet",wet)


func build(tile: Node3D,ground: Terrain) -> void:
	var fair := Node3D.new()
	tile.add_child(fair)
	fair.name = "SummerFair"
	var ride := _wheel(fair)
	var b := Kit.new()
	_frame(b,ride)
	_plaza(b,fair,ground)
	preload("res://world/brod/avenue_trees.gd").group(fair)
	_bunting(b,Vector3(41.08,4.58,245.27),Vector3(51.82,4.31,244.72),.467,14)
	_bunting(b,Vector3(51.82,4.31,244.72),Vector3(66.79,5.15,243.81),.74,18)
	_bunting(b,Vector3(41.08,4.58,245.27),Vector3(33.31,4.09,245.12),.469,10)
	for at: Vector3 in [Vector3(33.31,4.09,245.12),Vector3(51.82,4.31,244.72),Vector3(66.79,5.15,243.81)]:
		b.rod(Vector3(at.x,-.43,at.z),at,.082,INK,Kit.METAL,8,.048)
		b.oval(at,Vector3.ONE*.123,GOLD,Kit.BULB)
	b.string_lights(Vector3(41.08,4.38,239.42),Vector3(51.82,4.28,244.72),.57,13)
	b.string_lights(Vector3(51.82,4.04,244.72),Vector3(66.79,4.89,243.81),.74,18)
	b.frame(Vector3(41.08,-.14,242.345),-PI*.5)
	_gate(b,fair)
	_booth(b,fair,Vector3(36.64,-.10,244.45),RED,"ЛИМОНАД")
	_booth(b,fair,Vector3(54.99,.434,242.66),ROSE,"СЛАДКАЯ ВАТА")
	_booth(b,fair,Vector3(59.63,.682,242.30),GREEN,"ПОНЧИКИ")
	_booth(b,fair,Vector3(64.29,1.064,241.93),SKY,"ВОЗДУШНЫЕ ШАРЫ")
	for i in 2:
		b.frame(Vector3(48.93,.071,244.21) if i==0 else Vector3(61.59,.82,243.86))
		_balloons(b)
	b.frame(Vector3.ZERO)
	_light = OmniLight3D.new()
	_light.position = Vector3(43.47,3.32,241.36)
	_light.light_color = Color("#ffc880")
	_light.light_energy = .81*_night
	_light.omni_range = 8.4
	_light.omni_attenuation = 1.32
	fair.add_child(_light)
	b.finish(fair,_paint)
	Kit.haloes(fair,b.bulbs,1.36,_halo)


func _wheel(fair: Node3D) -> Wheel:
	var wheel := Wheel.new()
	wheel.add_to_group("brod_ferris")
	wheel.name = "RiverWheel"
	wheel.position = CENTER
	fair.add_child(wheel)
	wheel.front_frame.name = "SouthBraces"
	wheel.front_ring.name = "SouthSpokes"
	fair.add_child(wheel.front_frame)
	wheel.add_child(wheel.front_ring)
	_tickets(fair,wheel)
	for side: int in [-1,1]:
		var b := Kit.new()
		var edge := Vector3.BACK*side*.94
		var root := Vector3.BACK*side*.41
		for i in CAR_COUNT:
			var p := _point(i)
			var q := _point(i+1)
			b.beam(p+edge,root,.089,CREAM)
			b.beam(p+edge,root.lerp(q+edge,.577),.053,SKY)
			b.beam(edge+p*.54,edge+q*.54,.076,GOLD)
			for j in 4:
				var a := _point(i+j*.25)
				var c := _point(i+(j+1)*.25)
				b.beam(a+edge,c+edge,.165,RED)
				b.beam(a*.932+edge,c*.932+edge,.105,CREAM)
				b.beam(a*.932+edge,c+edge,.071,CREAM)
				b.oval(a+edge*1.118,Vector3.ONE*.115,CREAM if j%2==0 else GOLD,Kit.BULB)
			b.rod(p,p+edge,.069,INK,Kit.METAL)
		b.rod(edge*.91,edge*1.172,1.262,RED,Kit.METAL,20,1.049)
		for i in CAR_COUNT:
			var p := _point(i)
			b.beam(p*.14+edge*1.04,p*.247+edge*1.113,.209,GOLD)
		b.rod(edge*1.17,edge*1.27,.921,CREAM,Kit.BULB,20,.854)
		var support: Node3D = wheel.front_ring if side==1 else wheel
		b.finish(support,_paint)
		Kit.haloes(support,b.bulbs,1.19,_halo)
	for i in CAR_COUNT:
		var car := Node3D.new()
		car.position = _point(i)
		wheel.add_child(car)
		wheel.cars.append(car)
		if i>=PALETTE.size():
			var cabin := wheel.cars[i-PALETTE.size()].get_child(0) as MeshInstance3D
			car.add_child(cabin.duplicate())
		else:
			_gondola(car,PALETTE[i])
	var seen := VisibleOnScreenNotifier3D.new()
	seen.aabb = AABB(Vector3(-9.4,-10.4,-2.),Vector3(18.8,20.,4.))
	seen.position = CENTER
	seen.screen_entered.connect(wheel.set_process.bind(true))
	seen.screen_exited.connect(wheel.set_process.bind(false))
	wheel.set_process(false)
	fair.add_child(seen)
	return wheel


func _point(i: float) -> Vector3:
	var a := TAU*i/CAR_COUNT
	return Vector3(sin(a),-cos(a),.0)*RADIUS


func _gondola(car: Node3D,tint: Color) -> void:
	var b := Kit.new()
	# 1.70 m across. The spectator's feet are 2.003 m below the pin,
	# seated facing +Z, with 43 cm to the bench and 1.88 m to the canopy.
	b.rod(Vector3.DOWN*.103,Vector3.DOWN*.011,.995,tint,Kit.METAL,10,.444)
	b.rod(Vector3.DOWN*.131,Vector3.DOWN*.098,.998,CREAM,Kit.BULB,10)
	b.rod(Vector3.DOWN*.041,Vector3.UP*.065,.147,INK,Kit.METAL)
	b.rod(Vector3.DOWN*2.073,Vector3.DOWN*2.003,.704,INK,Kit.METAL,12,.849)
	b.box(Vector3(.0,-1.629,-.146),Vector3(1.234,.116,.44),Kit.TIMBER,CREAM)
	b.box(Vector3(.0,-1.379,-.359),Vector3(1.244,.523,.094),Kit.TIMBER,tint)
	for x: float in [-.468,.468]:
		b.box(Vector3(x,-1.845,-.127),Vector3(.093,.345,.37),Kit.METAL,INK)
	for i in 12:
		var p := _point(i)/RADIUS
		var q := _point(i+1)/RADIUS
		var a := Vector3(p.x,.0,p.y)
		var c := Vector3(q.x,.0,q.y)
		var bottom := Vector3.DOWN*2.013
		var rim := Vector3.DOWN*1.391
		b.quad(bottom+a*.792,bottom+c*.792,rim+c*.849,rim+a*.849,a+c,Kit.METAL,Vector2.ONE,tint)
		b.quad(bottom+c*.792,bottom+a*.792,rim+a*.849,rim+c*.849,-a-c,Kit.METAL,Vector2.ONE,tint.darkened(.32))
		b.beam(rim+a*.854,rim+c*.854,.059,CREAM)
		b.beam(bottom+a*.813,bottom+c*.813,.067,CREAM)
	for x: float in [-.675,.675]:
		for z: float in [-.392,.392]:
			b.beam(Vector3(x,-1.437,z),Vector3(x,-.073,z),.049,CREAM)
		b.beam(Vector3(x,-.916,-.392),Vector3(x,-.916,.392),.045,CREAM)
	b.finish(car,_paint)


func _frame(b: Kit,ride: Wheel) -> void:
	var front := Kit.new()
	front.frame(Vector3(CENTER.x,BASE,CENTER.z))
	b.frame(Vector3(CENTER.x,BASE,CENTER.z))
	var h := CENTER.y-BASE
	b.box(Vector3(.0,-.893,.0),Vector3(15.443,1.786,6.676),Kit.BRICK,Color("#b5987a"),2.3,true)
	b.box(Vector3(.0,-.074,.0),Vector3(15.61,.165,6.825),Kit.METAL,GREEN)
	b.box(Vector3(.0,-.261,.0),Vector3(15.508,.117,6.769),Kit.METAL,CREAM)
	for side: int in [-1,1]:
		var braces := front if side>0 else b
		var z := side*2.331
		var hub := Vector3(.0,h,1.644*side)
		for x: float in [-4.656,4.656]:
			var foot := Vector3(x,.0,z)
			braces.beam(foot,hub,.347,GREEN,.472,Kit.METAL)
			braces.beam(foot+Vector3.RIGHT*signf(x)*.55,hub,.199,CREAM)
			braces.box(foot+Vector3.UP*.295,Vector3(1.71,.59,.911),Kit.PLASTER,INK)
		braces.beam(Vector3(-2.342,5.039,z*.83),Vector3(2.342,5.039,z*.83),.273,GREEN)
		braces.rod(Vector3(0.,h,.0),hub*Vector3(1.,1.,1.13),.508,INK,Kit.METAL,16)
		braces.rod(hub,hub*Vector3(1.,1.,1.162),.567,GOLD,Kit.BULB,16,.413)
		for i in 17:
			var p := Vector3((i-8)*.936,.0,3.07*side)
			if i==8 and side==1:
				continue
			b.beam(p,p+Vector3.UP*1.046,.066,GREEN)
			if i<16 and (i!=7 or side<0):
				for y in [.455,1.023]:
					b.beam(p+Vector3.UP*y,p+Vector3(.936,y,.0),.071,CREAM)
		for i in 7:
			var p := Vector3(7.48*side,0.,(i-3)*1.023)
			b.beam(p,p+Vector3.UP*1.046,.066,GREEN)
			if i<6:
				b.beam(p+Vector3.UP*1.023,p+Vector3(.0,1.023,1.023),.066,CREAM)
		b.collider(Vector3(7.48*side,.452,.0),Vector3(.083,.915,6.14))
	front.box(Vector3(.0,4.89,2.518),Vector3(5.628,.896,.208),Kit.METAL,RED)
	front.box(Vector3(.0,4.89,2.631),Vector3(5.441,.724,.045),Kit.METAL,INK)
	front.sign_text(ride.front_frame,Vector3(.0,4.921,2.684),"НАД БРОДОМ",.499,CREAM)
	front.finish(ride.front_frame,_paint)
	b.frame(Vector3.ZERO)


func _plaza(b: Kit,fair: Node3D,ground: Terrain) -> void:
	for r: Rect2 in [Rect2(32.06,239.51,21.22,5.981),Rect2(53.28,238.94,14.19,5.977),
			Rect2(54.64,223.9,15.246,2.58)]:
		var a := r.position
		var c := r.end
		var outline := PackedVector2Array([a,Vector2(c.x,a.y),c,Vector2(a.x,c.y)])
		for fragment: PackedVector2Array in Terrain.ground_facets(outline):
			var vertices := PackedVector3Array()
			for p in fragment:
				vertices.append(Vector3(p.x,ground.surface(p.x,p.y)+.034,p.y))
			b.ground(vertices,15,CREAM,false,a,Vector2.RIGHT)
	for p: Vector2 in [Vector2(32.719,244.18),Vector2(68.77,242.833),Vector2(71.982,240.17),Vector2(55.139,214.502),Vector2(38.12,223.68)]:
		var tree := Birch.instantiate() as Node3D
		tree.position = Vector3(p.x,ground.surface(p.x,p.y)-.092,p.y)
		tree.rotation.y = p.x
		tree.scale = Vector3.ONE*(.649+.105*cos(p.x))
		fair.add_child(tree)
	b.frame(Vector3(CENTER.x,BASE,224.083))
	# The turnstile closes the service platform. The ticket sequence puts
	# the seated visitor directly inside the cabin once it reaches its stop.
	for i in 5:
		var top := -.158*(i+1)
		b.box(Vector3(.0,top-.52,.21+i*.381),Vector3(1.938,1.04,.384),Kit.TIMBER,CREAM.darkened(.16*i))
		b.box(Vector3(.0,top-.036,.388+i*.381),Vector3(1.978,.089,.068),Kit.METAL,GOLD)
		b.collider(Vector3(.0,top-.52,.21+i*.381),Vector3(1.938,1.04,.384))
	b.rod(Vector3(-.951,.71,.0),Vector3(.951,.71,.0),.047,GOLD,Kit.METAL)
	b.collider(Vector3(.0,.672,.0),Vector3(1.915,1.344,.088))
	for x: float in [-.969,.969]:
		b.beam(Vector3(x,.0,.0),Vector3(x,.925,.0),.066,GREEN)
		b.beam(Vector3(x,-.911,1.91),Vector3(x,.143,1.91),.066,GREEN)
		b.beam(Vector3(x,.914,.0),Vector3(x,.138,1.948),.084,CREAM)
	_platform_light = OmniLight3D.new()
	_platform_light.position = Vector3(63.132,3.874,225.271)
	_platform_light.light_energy = .97*_night
	_platform_light.light_color = Color("#ffcf93")
	_platform_light.omni_range = 6.28
	_platform_light.omni_attenuation = 1.486
	fair.add_child(_platform_light)
	b.frame(Vector3(57.19,.501,224.947))
	b.bench(Vector3.ZERO,2.45)
	b.frame(Vector3.ZERO)


func _gate(b: Kit,fair: Node3D) -> void:
	for side: int in [-1,1]:
		var x := 2.925*side
		b.box(Vector3(x,2.289,.0),Vector3(.303,4.83,.38),Kit.METAL,RED)
		b.box(Vector3(x,.322,.0),Vector3(.528,.72,.593),Kit.METAL,INK)
		b.collider(Vector3(x,1.492,.0),Vector3(.422,3.04,.442))
		for i in 6:
			b.box(Vector3(x,.788+.382*i,.0),Vector3(.322,.147,.396),Kit.METAL,CREAM)
		b.oval(Vector3(x,4.83,.0),Vector3.ONE*.206,GOLD,Kit.BULB,8)
		b.beam(Vector3(x,2.73,0.),Vector3(x*.585,3.746,0.),.131,RED)
	b.box(Vector3(0.,3.914,0.),Vector3(5.754,1.112,.367),Kit.METAL,RED)
	b.box(Vector3(0.,3.914,0.),Vector3(5.442,.917,.417),Kit.METAL,CREAM)
	b.box(Vector3(0.,3.914,0.),Vector3(5.356,.813,.438),Kit.METAL,GREEN)
	for side: int in [-1,1]:
		b.sign_text(fair,Vector3(.0,3.927,side*.231),"ЯРМАРКА",.569,CREAM,.0 if side>0 else PI)
	for i in 25:
		var t := i/24.
		var p := Vector3(-2.839+5.678*t,4.471+.612*sin(t*PI),.0)
		b.oval(p,Vector3.ONE*.099,GOLD if i%2 else CREAM,Kit.BULB)
		if i<24:
			var q := Vector3(-2.839+5.678*(t+1./24.),4.471+.612*sin((t+1./24.)*PI),.0)
			b.beam(p,q,.069,INK)
	b.frame(Vector3.ZERO)


func _booth(b: Kit,fair: Node3D,at: Vector3,tint: Color,title: String) -> void:
	b.frame(at,PI)
	b.box(Vector3(.0,.078,.0),Vector3(3.989,.798,2.035),Kit.TIMBER,INK)
	b.box(Vector3(.0,.613,.0),Vector3(3.868,.671,2.021),Kit.TIMBER,tint)
	b.box(Vector3(.0,.941,.069),Vector3(4.06,.118,2.237),Kit.TIMBER,CREAM)
	b.box(Vector3(.0,1.744,-.947),Vector3(3.891,1.823,.171),Kit.TIMBER,tint.darkened(.35))
	b.panel(.0,1.043,-.806,3.683,1.345,Kit.SHOP,CREAM,1,.657)
	b.collider(Vector3(.0,.81,.0),Vector3(3.909,2.107,2.004))
	for x: float in [-1.86,1.86]:
		b.box(Vector3(x,1.714,.977),Vector3(.133,1.488,.133),Kit.TIMBER,CREAM)
	b.canopy(Vector3(.0,3.058,-1.163),4.31,2.669,tint,.618)
	b.box(Vector3(.0,2.812,1.103),Vector3(3.619,.751,.144),Kit.METAL,INK)
	b.box(Vector3(.0,2.812,1.184),Vector3(3.515,.665,.043),Kit.METAL,tint)
	b.sign_text(fair,Vector3(.0,2.816,1.212),title,.209,CREAM)
	b.string_lights(Vector3(-1.829,2.344,1.087),Vector3(1.829,2.344,1.087),.143,8)
	for i in 7:
		var p := Vector3(-1.456+i*.214,1.001,.837)
		b.rod(p,p+Vector3.UP*.251,.084,CREAM,Kit.SOLID,6,.106)
		b.rod(p+Vector3.UP*.111,p+Vector3.UP*.187,.111,tint,Kit.SOLID,6)
		b.beam(p+Vector3.UP*.228,p+Vector3(.06,.38,.071),.021,RED)
	for i in 3:
		var p := Vector3(.51+i*.46,1.0,.813)
		b.rod(p,p+Vector3.UP*.572,.203,PALETTE[i],Kit.SOLID,10)
		b.rod(p+Vector3.UP*.563,p+Vector3.UP*.64,.215,CREAM,Kit.SOLID,10)
	b.frame(Vector3.ZERO)


func _balloons(b: Kit) -> void:
	b.box(Vector3(.0,.191,.0),Vector3(.622,.58,.621),Kit.TIMBER,INK)
	b.rod(Vector3.ZERO,Vector3.UP*2.27,.049,INK,Kit.METAL)
	for i in 9:
		var angle := TAU*i/9.
		var v := Vector3(cos(angle),.0,sin(angle))
		var center := v*(.52+.108*sin(i*1.3))+Vector3.UP*(2.73+.59*sin(i*4.21))
		b.beam(Vector3.UP*1.493,center,.012,CREAM)
		b.oval(center,Vector3(.241,.333,.241),PALETTE[i%6],Kit.SOLID,8)
		b.oval(center+Vector3(-.131,.191,.113),Vector3(.044,.064,.037),CREAM)
	b.frame(Vector3.ZERO)


func _bunting(b: Kit,a: Vector3,c: Vector3,sag: float,count: int) -> void:
	var last := a
	for i in count:
		var t := (i+1.)/count
		var p := a.lerp(c,t)+Vector3.DOWN*4.*sag*t*(1.-t)
		b.beam(last,p,.024,INK)
		var tip := last.lerp(p,.62)+Vector3(.031,-.423,.119)
		for side: int in [-1,1]:
			b.quad(last.lerp(p,.163),last.lerp(p,.857),tip,tip,Vector3.BACK*side,Kit.SOLID,Vector2.ONE,PALETTE[i%6])
		last = p


func _tickets(fair: Node3D,wheel: Wheel) -> void:
	var b := Kit.new()
	var window := Vector3(65.90,1.208,224.49)
	b.frame(window)
	b.box(Vector3(.0,-.169,.0),Vector3(2.879,.338,1.595),Kit.TIMBER,INK)
	b.box(Vector3(.0,.45,.61),Vector3(2.776,.934,.259),Kit.TIMBER,RED)
	b.box(Vector3(.0,.946,.65),Vector3(2.845,.083,.516),Kit.TIMBER,CREAM)
	b.box(Vector3(.0,1.111,-.576),Vector3(2.71,2.222,.223),Kit.TIMBER,GREEN.darkened(.39))
	b.box(Vector3(.0,1.142,-.388),Vector3(2.278,.066,.191),Kit.TIMBER,CREAM)
	for i in 6:
		var x := -.99+i*.092
		b.box(Vector3(x,1.31+(i%2)*.043,-.37),Vector3(.083,.289+(i%2)*.086,.123),Kit.CLOTH,PALETTE[i])
	b.rod(Vector3(.696,1.43,-.443),Vector3(.696,1.43,-.37),.211,CREAM,Kit.METAL,16)
	b.beam(Vector3(.696,1.43,-.358),Vector3(.696,1.574,-.358),.022,INK)
	b.beam(Vector3(.696,1.43,-.358),Vector3(.758,1.393,-.358),.026,RED)
	b.rod(Vector3(.011,2.141,.0),Vector3(.011,2.217,.0),.134,GOLD,Kit.BULB,10)
	b.box(Vector3(.0,2.231,.0),Vector3(2.918,.181,1.743),Kit.METAL,RED)
	b.collider(Vector3(.0,1.078,.0),Vector3(2.722,2.629,1.505))
	for side: int in [-1,1]:
		b.box(Vector3(side*1.326,1.085,.0),Vector3(.134,2.165,1.512),Kit.TIMBER,RED)
		b.box(Vector3(side*1.153,1.085,.649),Vector3(.136,2.165,.159),Kit.TIMBER,CREAM)
	b.canopy(Vector3(.0,2.499,.517),3.163,.73,GREEN,.243)
	b.box(Vector3(.0,2.731,.539),Vector3(3.171,.591,.192),Kit.METAL,RED)
	b.box(Vector3(.0,2.731,.644),Vector3(3.045,.517,.053),Kit.METAL,INK)
	b.sign_text(fair,Vector3(.0,2.744,.693),"КОЛЕСО  120 ₽",.272,CREAM)
	b.sign_text(fair,Vector3(.0,.568,.766),"КАССА",.333,CREAM)
	for side: int in [-1,1]:
		for i in 4:
			b.oval(Vector3(1.498*side,2.464+.185*i,.691),Vector3.ONE*.057,GOLD,Kit.BULB)
	b.box(Vector3(-.68,1.076,.748),Vector3(.392,.174,.24),Kit.METAL,INK)
	b.box(Vector3(-.68,1.111,.871),Vector3(.302,.063,.022),Kit.BULB,CREAM)
	for i in 3:
		b.box(Vector3(.667,1.019+.063*i,.639),Vector3(.328,.056,.172),Kit.SOLID,PALETTE[i])
	b.finish(fair,_paint)
	Kit.haloes(fair,b.bulbs,.731,_halo)
	if DisplayServer.get_name() != "headless":
		var clerk := preload("res://characters/street_skin.gd").new()
		clerk.name = "TicketClerk"
		clerk.position = window+Vector3(.0,.031,.077)
		clerk.rotation.y = PI
		fair.add_child(clerk)
		clerk.setup("tenant")
		clerk.batch_street_rig({"coat":RED,"hair":Color("#753e2c"),"uniform":true,"jeans":INK})
		wheel.cashier = clerk
