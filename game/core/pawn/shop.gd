extends Node3D
## One small receiving booth rather than a second copy of the city.
const K:=preload("res://world/towns/batch.gd")
const TV:=preload("res://world/neighbors/television.gd")
const Clerk:=preload("res://characters/actor.gd")
const POSTER:=preload("res://art/brod/pawn.png")
const HONEY:=Color("#f0ac4a")
const IVORY:=Color("#faeac8")
const TEAL:=Color("#226668")
const WALNUT:=Color("#873c25")
const INK:=Color("#211e2c")
const COPPER:=Color("#ca6635")
const GREEN:=Color("#359476")
var glass:MeshInstance3D
var camera:=Camera3D.new()
var lady:=Clerk.new()
var screen:=Node3D.new()
var lamp:=OmniLight3D.new()
var glow:=OmniLight3D.new()
var cat:=Node3D.new()
var head:=Node3D.new()
var tail:=Node3D.new()
var _paint:=ShaderMaterial.new()
var _mat:ShaderMaterial
var _home:=Vector3(-.224,.842,.01)
var _quiet:=false
var _frame:MeshInstance3D
var _bills:=Node3D.new()


func build(options:Dictionary,calm:bool) -> void:
	position=Vector3(55.,.0,-16430.)
	_quiet=calm
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#30202a")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy=.56
	env.ambient_light_color=Color("#efc8af")
	camera.environment=env
	camera.far=14.
	camera.near=.025
	camera.fov=36.
	add_child(camera)
	camera.make_current()
	var key:=DirectionalLight3D.new()
	add_child(key)
	key.rotation_degrees=Vector3(-38.,-45.,.0)
	key.light_color=Color("#fff3e4")
	key.light_energy=.58
	key.shadow_enabled=not calm
	key.shadow_opacity=.57
	key.directional_shadow_max_distance=5.
	key.shadow_normal_bias=1.05
	add_child(lamp)
	lamp.position=Vector3(.66,1.84,-.44)
	lamp.light_color=Color("#ff9728")
	lamp.light_energy=.93
	lamp.omni_range=1.75
	add_child(glow)
	glow.position=Vector3(-.34,1.178,.51)
	glow.omni_range=1.2
	glow.light_color=Color("#75e5fb")
	glow.light_energy=.36
	_paint.shader=preload("res://world/neighbors/receiver.gdshader")
	_room()
	add_child(lady)
	lady.setup("valentina")
	lady.personality("sima",37)
	lady.position=Vector3(.607,-.074,-.758)
	lady.rotation.y=PI-.68
	lady.set_person_solid(false)
	lady.gesture("point")
	lady.speaking(2.7,"curious")
	add_child(screen)
	glass=TV.make(int(options.model),int(options.condition)) as MeshInstance3D
	screen.add_child(glass)
	_mat=glass.material_override
	_mat.set_shader_parameter("signal_level",.0)
	_kotik()
	_cash()
	_update_camera(.0,.0)


func _room() -> void:
	var b:=K.new()
	b.box(Vector3(.0,-.114,-1.08),Vector3(5.2,.08,3.3),K.TIMBER,WALNUT.darkened(.32))
	b.box(Vector3(.0,.754,-.086),Vector3(3.35,.161,1.16),K.TIMBER,WALNUT)
	b.box(Vector3(.0,.833,-.086),Vector3(3.36,.013,1.149),K.TIMBER,Color("#b6623d"))
	b.box(Vector3(-.171,.84,.018),Vector3(1.05,.004,.762),K.CLOTH,Color("#25605b"))
	# A thin shadow immediately under the set, cat and till keeps the
	# contact readable even on the mobile material without live shadows.
	b.oval(Vector3(-.216,.841,-.018),Vector3(.391,.0038,.227),Color("#183f40"),K.SOLID,24)
	b.oval(Vector3(.353,.842,.083),Vector3(.129,.0027,.098),Color("#153d3b"),K.SOLID,24)
	b.box(Vector3(.0,.807,.498),Vector3(3.365,.044,.014),K.METAL,HONEY)
	b.box(Vector3(.0,.42,.412),Vector3(3.248,.56,.099),K.TIMBER,WALNUT.darkened(.19))
	b.box(Vector3(0,1.22,-1.775),Vector3(5.54,3.46,.093),K.CLOTH,Color("#314852"))
	for ix:int in 37:
		b.box(Vector3((ix-18)*.145,1.46,-1.714),Vector3(.038,3.4,.005),K.TIMBER,Color("#4d5152"))
	for j:int in 4:
		var y:=.469+.462*j
		b.box(Vector3(0,y,-1.458),Vector3(4.84,.057,.5),K.TIMBER,Color("#563022"))
		b.box(Vector3(0,y+.006,-1.199),Vector3(4.85,.025,.034),K.METAL,COPPER)
		for i:int in 8:
			var x:=(i-3.5)*.57
			if i in [2,3] and j in [1,2]:
				continue
			var tilt:=(j*7+i*13)%6
			var pigment:Color=[TEAL,GREEN,Color("#b34234"),Color("#7c3947"),Color("#9a5222"),Color("#543943")][tilt].darkened(.26)
			var c:=Vector3(x,y+.171,-1.395)
			if tilt<4:
				# Bakelite valve radio, frequency strip, brass knobs and grille.
				b.box(c,Vector3(.49,.275,.237),K.TIMBER,pigment)
				b.box(c+Vector3(-.076,.0,.126),Vector3(.29,.211,.015),K.SOLID,INK)
				for cell:int in 11:
					b.box(c+Vector3(-.201+cell*.025,.0,.14),Vector3(.009,.185,.013),K.METAL,HONEY)
				b.box(c+Vector3(.148,.051,.133),Vector3(.13,.057,.012),K.BULB,IVORY)
				for k in 2:
					var p:=c+Vector3(.104+k*.076,-.046,.122)
					b.rod(p,p+Vector3.BACK*.042,.027,HONEY,K.METAL,14)
			else:
				for n in 6:
					b.box(Vector3(x+sin(float(n))*.022,y+.054+.049*n,-1.38),Vector3(.428,.045,.258),K.CLOTH,[IVORY,TEAL,HONEY,WALNUT][(n+i)%4])
	for i in [-2,-1,0,1,2]:
		b.box(Vector3(i*1.139,.894,-1.458),Vector3(.04,2.91,.48),K.TIMBER,WALNUT.darkened(.44))
	# Painted poster, inside its own brass frame.
	var at:=Vector3(-.571,1.42,-1.102)
	b.box(at,Vector3(1.114,.661,.041),K.TIMBER,INK)
	b.box(at+Vector3.BACK*.031,Vector3(1.094,.627,.043),K.METAL,HONEY)
	_frame=MeshInstance3D.new()
	var q:=QuadMesh.new()
	q.size=Vector2(1.064,.597)
	_frame.mesh=q
	var art:=StandardMaterial3D.new()
	art.albedo_texture=POSTER
	art.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	art.albedo_color=Color("#f3ddce")
	_frame.material_override=art
	add_child(_frame)
	_frame.position=at+Vector3.BACK*.057
	# Tortoiseshell cash register with keys and brass lever.
	var till:=Vector3(.93,.843,-.109)
	b.box(till+Vector3.UP*.085,Vector3(.412,.16,.43),K.TIMBER,TEAL.darkened(.22))
	b.box(till+Vector3(.0,.184,-.085),Vector3(.376,.279,.213),K.METAL,TEAL)
	b.box(till+Vector3(.0,.364,-.093),Vector3(.339,.112,.142),K.METAL,HONEY)
	b.box(till+Vector3(.0,.362,-.013),Vector3(.303,.084,.012),K.SOLID,INK)
	for j in 3:
		for k in 7:
			var p:=till+Vector3((k-3)*.049,.169+.009*j,.177-.057*j)
			b.rod(p,p+Vector3.UP*.021,.018,IVORY if k<6 else COPPER,K.METAL,10)
	b.word(self,till+Vector3(.0,.36,-.004),"₽  00  00",.049,.286,IVORY)
	for r in 4:
		for k in 4+r:
			var a:=Vector3(.569+cos(r*1.14)*.061,.841+.0065*k,.197+.034*r)
			b.rod(a,a+Vector3.UP*.0064,.021,HONEY,K.METAL,16)
	# Green banker's lampshade and a hanging pull chain.
	b.rod(Vector3(.731,2.68,-.45),Vector3(.731,1.977,-.45),.013,INK,K.METAL)
	b.rod(Vector3(.731,1.977,-.45),Vector3(.731,1.729,-.45),.062,GREEN,K.METAL,32,.275,false)
	b.rod(Vector3(.731,1.73,-.45),Vector3(.731,1.712,-.45),.274,HONEY,K.METAL,32,.27,false)
	b.rod(Vector3(.731,1.749,-.45),Vector3(.731,1.722,-.45),.241,Color("#ffdc7e"),K.BULB,24)
	b.rod(Vector3(.908,1.726,-.45),Vector3(.908,1.462,-.45),.0032,HONEY,K.METAL)
	b.oval(Vector3(.908,1.46,-.45),Vector3(.012,.019,.012),HONEY,K.METAL,8)
	b.finish(self,_paint)


func _kotik() -> void:
	add_child(cat)
	cat.position=Vector3(.345,.846,.108)
	cat.scale=Vector3.ONE*.776
	cat.rotation.y=-.61
	cat.add_child(head)
	head.position=Vector3(0,.247,.035)
	var b:=K.new()
	b.oval(Vector3(.0,.124,-.012),Vector3(.097,.144,.108),COPPER,K.SOLID,12)
	b.oval(Vector3(.0,.127,.039),Vector3(.068,.123,.064),IVORY,K.SOLID,12)
	for s:int in [-1,1]:
		var a:=Vector3(s*.047,.016,.078)
		b.rod(a,Vector3(s*.056,.168,.052),.022,COPPER,K.SOLID,11,.03)
		b.oval(a,Vector3(.029,.022,.041),IVORY,K.SOLID,10)
		b.oval(Vector3(s*.068,.057,-.051),Vector3(.055,.065,.073),COPPER,K.SOLID,10)
	b.finish(cat,_paint)
	b=K.new()
	b.oval(Vector3.ZERO,Vector3(.112,.097,.09),COPPER,K.SOLID,14)
	for s:int in [-1,1]:
		var ear:=Vector3(s*.067,.046,.0)
		b.rod(ear,ear+Vector3(s*.017,.096,.0),.059,COPPER,K.SOLID,6,.003)
		b.rod(ear+Vector3.BACK*.029,ear+Vector3(s*.017,.078,.008),.033,Color("#f4a191"),K.SOLID,6,.001)
		for j in 3:
			b.beam(Vector3(s*(.016+j*.018),.079,.04),Vector3(s*(.016+j*.019),.048,.076),.009,WALNUT)
		var eye:=Vector3(s*.042,.017,.081)
		b.oval(eye,Vector3(.025,.031,.013),Color("#e4ef9f"),K.SOLID,12)
		b.oval(eye+Vector3.BACK*.009,Vector3(.013,.027,.009),INK,K.SOLID,12)
		b.oval(eye+Vector3(-.006,.011,.017),Vector3.ONE*.006,IVORY,K.BULB,9)
		b.oval(Vector3(s*.025,-.022,.085),Vector3(.035,.032,.017),IVORY,K.SOLID,11)
		for i in 3:
			b.beam(Vector3(s*.034,-.028,.092),Vector3(s*.135,-.047+i*.021,.10),.0019,IVORY)
	b.oval(Vector3(.0,-.011,.104),Vector3(.012,.008,.006),Color("#5f2927"),K.SOLID,9)
	b.finish(head,_paint)
	cat.add_child(tail)
	tail.position=Vector3(.0,.039,-.07)
	b=K.new()
	var last:=Vector3.ZERO
	for i in 12:
		var a:=i*.22
		var point:=Vector3(.21*sin(a),.09*(1.-cos(a)),-.135*sin(a))
		if i>0:
			b.rod(last,point,.017,COPPER if i%4<2 else IVORY,K.SOLID,8)
		last=point
	b.finish(tail,_paint)


func _cash() -> void:
	add_child(_bills)
	var b:=K.new()
	for i in 8:
		var p:=Vector3(.0,.003*i,.0)
		b.box(p,Vector3(.183,.0028,.09),K.SOLID,Color("#629774") if i%2 else Color("#96ce9e"))
	b.box(Vector3.UP*.012,Vector3(.05,.028,.093),K.SOLID,HONEY)
	b.word(_bills,Vector3(.0,.029,.0),"₽",.028,.08,INK).rotation.x=-PI*.5
	b.finish(_bills,_paint)


func _update_camera(t:float,bump:float) -> void:
	var aspect:=get_viewport().get_visible_rect().size.aspect()
	var dist:=maxf(1.64,2.11/maxf(.1,aspect))
	camera.position=Vector3(.007,1.324,dist+.048*(1.-smoothstep(.0,.6,t))-.028*bump)
	if not _quiet:
		camera.position+=Vector3(sin(t*.59)*.012,cos(t*.51)*.009,.0)
	camera.look_at(to_global(Vector3(.0,1.129,.0)))


func update(t:float,frequency:float,signal_level:float,station:int,pulse:float,depart:float,dt:float) -> void:
	_update_camera(t,pulse)
	var settle:=smoothstep(.0,.51,t)
	screen.position=_home+Vector3(-.044*(1.-settle),.135*(1.-settle)+.085*depart,.217*(1.-settle)-.534*depart)
	screen.rotation.y=.087+.021*signal_level+.38*depart
	screen.rotation.x=-.079*(1.-settle)
	_mat.set_shader_parameter("scan_seconds",t)
	_mat.set_shader_parameter("dial",frequency)
	_mat.set_shader_parameter("signal_level",signal_level)
	_mat.set_shader_parameter("station",float(station))
	glow.light_energy=.19+.21*signal_level+.11*pulse
	glow.light_color=[Color("#77d5f8"),Color("#97f0aa"),Color("#ffd386")][station]
	tail.rotation.y=.47*sin(t*2.43)
	tail.rotation.z=.18+.115*sin(1.69*t)
	head.rotation.y=-.43+.147*sin(t*1.53)-.19*pulse
	head.rotation.x=-.157+.124*sin(t*3.)+.126*signal_level
	head.rotation.z=.21*sin(t*1.34)
	head.position.y=.247+.033*pulse
	lady.set_meta("look_at_point",screen.to_global(Vector3.UP*.56))
	lady.pose(.0,false,dt)
	_bills.visible=depart>.01
	_bills.position=Vector3(.067+.49*(1.-depart),.847+.036*sin(depart*PI),-.202+depart*.571)
	_bills.rotation.y=.62*(1.-depart)

