extends Node3D
## Vehicle art is scoped to this scene. The shared meshes and cabin
## materials used by cars parked in the open world are never modified.
const A:=preload("atelier.gd")
const Kit:=A.Kit
const Road:=A.Road
const Body:=preload("chassis.gd")
const Driver:=preload("res://characters/street_skin.gd")
const ROOFS:={"cherry":1.444,"mint":1.706,"touring":1.627,"taxi":1.638,"delivery":1.848,"plum":1.375}
const BLUE:=Color("#1353bd")
const RED:=Color("#ff2534")
const STEEL:=Color("#cad2cd")
var chassis:Body
var body:Node3D
var model:Node3D
var driver:Driver
var wheels:Array[Node3D]=[]
var rests:Array[Vector3]=[]
var bag:Node3D
var brake:ShaderMaterial
var indicator:ShaderMaterial
var beacons:Array[ShaderMaterial]=[]
var lights:Array[StandardMaterial3D]=[]
var receipt:ShaderMaterial
var _road:Road
var _paint:Material
var _shadow:MeshInstance3D
var _model_id:=""
var _clock:=.0
var _progress:=.0


func build(stock:A,frame:Body) -> void:
	chassis=frame
	_road=stock.road
	_paint=stock.paint
	_model_id=chassis.key
	name="Car_%s_%d"%[frame.kind,frame.number]
	body=Node3D.new()
	body.name="Suspension"
	add_child(body)
	var source:PackedScene=Body.Fleet.DRIVERS[_model_id][5]
	model=source.instantiate()
	body.add_child(model)
	_paint_car()
	for id:String in ["Wheel_LF","Wheel_RF","Wheel_LR","Wheel_RR"]:
		var wheel:=model.find_child(id,true,false) as Node3D
		if wheel:
			wheels.push_back(wheel)
			rests.push_back(wheel.position)
	_grounding()
	_plates()
	_illumination()
	if chassis.kind=="hero":
		_drive()
		_luggage()
	else:
		_silhouette(chassis.kind=="patrol")
		if chassis.kind=="patrol":
			_patrol(stock)


func _paint_car() -> void:
	var coach:=ShaderMaterial.new()
	coach.shader=preload("squad.gdshader")
	coach.set_shader_parameter("patrol",chassis.kind=="patrol")
	coach.set_shader_parameter("hero",chassis.kind=="hero")
	var glass:=StandardMaterial3D.new()
	glass.cull_mode=BaseMaterial3D.CULL_DISABLED
	glass.roughness=.228
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color=Color(.168,.355,.456,.265 if chassis.kind=="hero" else .521)
	for mesh:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		mesh.lod_bias=.465
		for index in mesh.mesh.get_surface_count():
			var finish:=mesh.mesh.surface_get_material(index) as StandardMaterial3D
			var window:=finish and finish.resource_name.begins_with("Tint")
			mesh.set_surface_override_material(index,glass if window else coach)
		if chassis.kind=="traffic" and mesh.name.contains("колеса"):
			mesh.visibility_range_end=67.
			mesh.visibility_range_end_margin=4.


func _grounding() -> void:
	_shadow=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(2.5,4.61)
	var finish:=ShaderMaterial.new()
	finish.shader=preload("res://characters/scooter_shadow.gdshader")
	plane.material=finish
	_shadow.mesh=plane
	_shadow.position=Vector3(.0,.033,.0)
	_shadow.visibility_range_end=57.
	_shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadow)


func _plates() -> void:
	for dir:int in [-1,1]:
		var plate:=Label3D.new()
		plate.font=A.FONT
		plate.text="А %d БД"%[102+chassis.number*41] if chassis.kind=="patrol" else Body.Fleet.PLATES[_model_id]
		plate.outline_modulate=BLUE if chassis.kind=="patrol" else A.WHITE
		plate.modulate=A.WHITE if chassis.kind=="patrol" else A.INK
		plate.outline_size=22
		plate.font_size=64
		plate.pixel_size=.00112
		plate.position=Vector3(.0,.553 if dir>0 else .546,dir*1.878)
		plate.rotation.y=.0 if dir>0 else PI
		plate.double_sided=false
		plate.visibility_range_end=14.
		plate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(plate)


static func glow(parent:Node3D,p:Vector3,shade:Color,size:float,energy:float=.58,
		trail:float=.17,mat:ShaderMaterial=null) -> ShaderMaterial:
	var light:=MeshInstance3D.new()
	light.name="Glint"
	var plane:=QuadMesh.new()
	plane.size=Vector2.ONE*size
	var halo:=mat
	if not halo:
		halo=ShaderMaterial.new()
		halo.shader=preload("glints.gdshader")
		halo.set_shader_parameter("tint",shade)
		halo.set_shader_parameter("strength",energy)
		halo.set_shader_parameter("streak",trail)
	plane.material=halo
	light.mesh=plane
	light.position=p
	light.visibility_range_end=58.
	light.visibility_range_end_margin=4.
	light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(light)
	return halo


func _illumination() -> void:
	var b:=Kit.new()
	for side:int in [-1,1]:
		var tail:=Vector3(side*.633,.655,1.869)
		b.box(tail,Vector3(.144,.064,.018),Kit.BULB,RED.darkened(.15))
		brake=glow(body,tail+Vector3.BACK*.042,RED,1.12,.27,.48,brake)
		var front:=Vector3(side*.556,.662,-1.875)
		b.box(front,Vector3(.122,.081,.014),Kit.BULB,Color("#ffdf94"))
		glow(body,front+Vector3.FORWARD*.045,Color("#ffdc92"),1.57,.43,.341)
		if chassis.kind=="traffic":
			indicator=glow(body,tail+Vector3(side*.117,.0,.042),A.GOLD,1.29,.0,.34,indicator)
	b.finish(body,_paint)


func _drive() -> void:
	driver=Driver.new()
	driver.name="Tyoma"
	driver.collision_layer=0
	driver.collision_mask=0
	body.add_child(driver)
	driver.setup("hero")
	driver._stride.sit=1.
	driver._stride.up=.48
	driver.scale=Vector3.ONE*.845
	driver.position=Vector3(-.354,.121,.036)
	driver.set_person_solid(false)
	_pose(.07)


func _pose(dt:float) -> void:
	driver.pose(.0,true,minf(.07,dt))
	var side_turn:float=clampf(chassis.steer*2.,-.84,.84)
	driver._hips.position.y=.55
	driver._head.rotation.y=lerpf(driver._head.rotation.y,-side_turn*.62,.44)
	driver._chest.rotation.x=-.16+.32*chassis.tilt
	driver._chest.rotation.z=-side_turn*.12
	for i in 2:
		var side:=1. if i else -1.
		driver._arms[i].rotation=Vector3(.61+side*side_turn*.31,.04*side,.15*side)
		driver._elbows[i].rotation=Vector3(1.15+side*side_turn*.163,-side*.14,.04*side)
		driver._legs[i].rotation=Vector3(1.58,-.05*side,.0)
		driver._knees[i].rotation=Vector3(-1.07+.24*chassis.tilt,.0,.0)
	driver._sync_pose()


func _silhouette(cap:bool) -> void:
	var b:=Kit.new()
	var skin:=Color("#d99364")
	var uniform:Color=A.INK if cap else A.PALETTE[chassis.number%A.PALETTE.size()]
	var origin:=Vector3(-.344,.982,.022)
	b.oval(origin-Vector3.UP*.148,Vector3(.206,.254,.177),uniform)
	b.oval(origin+Vector3.UP*.139,Vector3(.126,.157,.134),skin)
	b.oval(origin+Vector3(.0,.222,.043),Vector3(.148,.121,.126),A.INK)
	if cap:
		b.rod(origin+Vector3.UP*.227,origin+Vector3.UP*.313,.136,A.INK,Kit.SOLID,8,.155)
		b.oval(origin+Vector3(.0,.231,-.087),Vector3(.153,.022,.132),A.INK)
		b.oval(origin+Vector3(.0,.278,-.151),Vector3.ONE*.018,A.GOLD,Kit.BULB)
	for side:int in [-1,1]:
		b.oval(origin+Vector3(side*.053,.164,-.119),Vector3(.056,.031,.017),A.INK)
		b.rod(origin+Vector3(side*.137,-.035,.0),origin+Vector3(side*.156,-.184,-.316),.072,uniform,Kit.SOLID,6,.04)
	b.flush_draw(body,_paint,"Crew",false)
	(body.get_child(-1) as MeshInstance3D).visibility_range_end=31.
	b.finish(body,_paint)


func _patrol(stock:A) -> void:
	var b:=Kit.new()
	for side:int in [-1,1]:
		b.frame(Vector3(side*.821,.0,.0),side*PI*.5)
		b.box(Vector3(.0,.697,.0),Vector3(2.25,.176,.021),Kit.SOLID,BLUE)
		b.box(Vector3(.0,.573,.0),Vector3(2.25,.027,.023),Kit.SOLID,BLUE)
		stock.text(body,b,Vector3(.0,.702,.019),"ПОЛИЦИЯ",.128,A.WHITE,.0,32.)
	b.frame(Vector3.ZERO)
	var p:=Vector3(.0,1.538,-.12)
	b.box(p,Vector3(1.25,.069,.274),Kit.METAL,A.INK)
	b.box(p+Vector3.UP*.014,Vector3(1.24,.028,.285),Kit.METAL,STEEL)
	for side:int in [-1,1]:
		var tint:=RED if side>0 else Color("#1e7dff")
		b.box(p+Vector3(.479*side,-.086,.0),Vector3(.132,.144,.189),Kit.METAL,A.INK)
		var lamp:=p+Vector3(.382*side,.113,.0)
		var bar:=MeshInstance3D.new()
		var piece:=BoxMesh.new()
		piece.size=Vector3(.492,.154,.257)
		var finish:=StandardMaterial3D.new()
		finish.albedo_color=tint
		finish.emission_enabled=true
		finish.emission=tint
		finish.emission_energy_multiplier=.32
		finish.roughness=.216
		bar.mesh=piece
		bar.material_override=finish
		bar.position=lamp
		bar.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(bar)
		lights.push_back(finish)
		beacons.push_back(glow(body,lamp+Vector3.UP*.145,tint,2.61,1.2,.42))
		b.box(lamp+Vector3.DOWN*.058,Vector3(.511,.042,.263),Kit.METAL,A.INK)
		b.box(lamp,Vector3(.052,.158,.26),Kit.METAL,STEEL)
		b.box(Vector3(.463*side,.683,1.844),Vector3(.275,.128,.043),Kit.SOLID,BLUE)
	b.box(Vector3(0.,.68,1.843),Vector3(.688,.154,.048),Kit.SOLID,BLUE)
	stock.text(body,b,Vector3(.0,.682,1.874),"ДПС",.121,A.WHITE,.0,32.)
	b.rod(Vector3(.533,.986,1.31),Vector3(.577,1.75,1.61),.014,A.INK,Kit.METAL,6,.006)
	b.finish(body,_paint)


func _luggage() -> void:
	var b:=Kit.new()
	var height:float=ROOFS[_model_id]
	# The taxi's roof sign stays visible in front of the load.
	var center:=.67 if _model_id=="taxi" else .28
	if _model_id=="taxi":
		height=1.481
	var p:=Vector3(.0,height+.077,center)
	for z:int in [-1,1]:
		var a:=p+Vector3(.0,.0,z*.392)
		b.box(a,Vector3(1.372,.058,.081),Kit.METAL,STEEL)
		for x:int in [-1,1]:
			var length:=.453 if _model_id=="mint" else .221
			var foot:=a+Vector3(x*.58,.067-length*.5,.0)
			b.box(foot,Vector3(.084,length,.091),Kit.METAL,A.INK)
			b.box(foot+Vector3.DOWN*(length*.495),Vector3(.133,.037,.131),Kit.METAL,STEEL)
	for i in 7:
		b.box(p+Vector3((i-3)*.192,.037,.0),Vector3(.118,.033,1.073),Kit.TIMBER,Color("#a45831"))
	for z:int in [-1,1]:
		for x:int in [-1,1]:
			var from:=p+Vector3(x*.671,.0,z*.507)
			b.rod(from,from+Vector3.UP*.182,.021,STEEL,Kit.METAL)
		var a:=p+Vector3(-.671,.186,.507*z)
		b.rod(a,a+Vector3.RIGHT*1.342,.021,STEEL,Kit.METAL)
	for x:int in [-1,1]:
		var a:=p+Vector3(.671*x,.186,-.507)
		b.rod(a,a+Vector3.BACK*1.014,.021,STEEL,Kit.METAL)
	b.finish(body,_paint)
	bag=Node3D.new()
	bag.name="BagAndBlanket"
	bag.position=p+Vector3.UP*.068
	body.add_child(bag)
	b=Kit.new()
	var blanket:=Vector3(-.282,.216,.029)
	b.oval(blanket,Vector3(.371,.27,.435),A.WHITE,Kit.SOLID,14)
	var plaid:=ShaderMaterial.new()
	plaid.shader=preload("plaid.gdshader")
	b.finish(bag,plaid)
	b=Kit.new()
	for side:int in [-1,1]:
		var a:=blanket+Vector3(side*.209,-.165,-.36)
		for j in 13:
			var phase:=lerpf(-.31,PI+.31,j/12.)
			var q:=blanket+Vector3(side*.206,.24*sin(phase),-.389*cos(phase))
			b.beam(a,q,.056,Color("#59352a"),.041,Kit.TIMBER)
			a=q
		b.box(blanket+Vector3(side*.209,.066,.382),Vector3(.075,.059,.029),Kit.METAL,A.GOLD)
	var packet:=Vector3(.326,.0,.051)
	b.box(packet+Vector3.UP*.198,Vector3(.513,.4,.52),Kit.PLASTER,Color("#db964d"))
	b.box(packet+Vector3.UP*.377,Vector3(.53,.068,.534),Kit.SOLID,Color("#edb56e"))
	b.box(packet+Vector3(.0,.202,.267),Vector3(.507,.167,.021),Kit.SOLID,A.PETROL)
	b.oval(packet+Vector3(.0,.196,.292),Vector3(.112,.096,.027),A.WHITE,Kit.SOLID,8)
	b.oval(packet+Vector3(.0,.196,.31),Vector3(.066,.06,.017),A.VERMILION,Kit.BLOOM,8)
	for i in 6:
		var offset:=Vector3((i%3-1)*.153,.426+sin(i)*.049,.121 if i>2 else -.094)
		var fruit:=packet+offset
		b.oval(fruit,Vector3.ONE*.09,A.PALETTE[(i%3)*2],Kit.BLOOM,8)
		b.oval(fruit+Vector3(.05,.086,.0),Vector3(.048,.013,.022),A.LEAF,Kit.FOLIAGE)
	for i in 2:
		var start:=packet+Vector3(.096*i,.32,-.15+.11*i)
		var end:=start+Vector3(.07+.069*i,.52-.092*i,-.06)
		b.rod(start,end,.062,Color("#e58c31"),Kit.SOLID,9,.069)
		b.oval(end,Vector3(.071,.092,.075),Color("#feb852"),Kit.SOLID,10)
		for j in 3:
			var mark:=start.lerp(end,.35+j*.216)
			b.oval(mark+Vector3.BACK*.054,Vector3(.058,.016,.017),A.MILK,Kit.SOLID,8)
	for side in [-1,1]:
		var last:=packet+Vector3(-.17,.39,side*.186)
		for i in 10:
			var phase:=(i+1)*.1*PI
			var q:=packet+Vector3(-.17*cos(phase),.39+.277*sin(phase),side*.19)
			b.beam(last,q,.023,Color("#944521"))
			last=q
	b.finish(bag,_paint)
	b=Kit.new()
	for i in 21:
		var a:=i/21.
		var z:=(i+1.)/21.
		var p0:=Vector3(-.071,.0,1.213*a)
		var p1:=Vector3(-.071,.0,1.213*z)
		var right:=Vector3(.147,.0,.0)
		b.quad(p0,p0+right,p1+right,p1,Vector3.UP,0,Vector2.ONE,A.WHITE)
		var n:=b.uv.size()-4
		b.uv[n]=Vector2(.0,a)
		b.uv[n+1]=Vector2(1.,a)
		b.uv[n+2]=Vector2(1.,z)
		b.uv[n+3]=Vector2(.0,z)
	receipt=ShaderMaterial.new()
	receipt.shader=preload("receipt.gdshader")
	b.flush_draw(bag,receipt,"Receipt",false)
	(bag.get_child(-1) as MeshInstance3D).position=Vector3(.214,.403,.231)
	b.finish(bag,receipt)


func sync(dt:float,observer:float,phase:float,reduced:bool=false,coast:float=.0,stop:float=.0) -> void:
	var d:=chassis.s-observer
	var is_hero:=chassis.kind=="hero"
	visible=is_hero or (absf(d)<92. and (not chassis.asleep or (chassis.kind=="patrol" and d>.0)))
	if not visible:
		return
	_clock+=dt
	_progress=chassis.distance+coast
	var h:=_road.height(chassis.s,chassis.x)
	position=Road.to3(chassis.p,h+.009)
	var street:=Basis(Vector3.UP,-_road.heading(chassis.s))
	basis=street*Basis(Vector3.RIGHT,_road.pitch(chassis.s,chassis.x))*Basis(Vector3.UP,-chassis.angle)
	if stop>.0:
		var s:=chassis.s+coast
		position=_road.pos(s,chassis.x,.009)
		basis=Basis(Vector3.UP,-_road.heading(s)-chassis.angle*(1.-stop))*Basis(Vector3.RIGHT,_road.pitch(s,chassis.x))
	var bob:=chassis.bounce*(1.-stop)+.0047*sin(_progress*2.03)
	var suspension:=Basis(Vector3.RIGHT,chassis.tilt*(1.-stop)-sin(PI*stop)*.076)*Basis(Vector3.FORWARD,-chassis.roll*(1.-stop))
	body.basis=suspension
	body.position=Vector3.UP*(bob+.417-(suspension*Vector3.UP*.417).y)
	for i in wheels.size():
		var wheel:=wheels[i]
		var rest:=rests[i]
		var adjust:=rest.y-(suspension*rest).y-body.position.y
		wheel.position=rest+Vector3.UP*clampf(adjust,-.142,.142)
		wheel.basis=Basis(Vector3.UP,-chassis.steer if i<2 else .0)*Basis(Vector3.RIGHT,-_progress/.289)
	if brake:
		brake.set_shader_parameter("strength",1.22 if chassis.braking or stop>.0 else .218)
	if indicator:
		indicator.set_shader_parameter("strength",1.26 if chassis.indicator>.0 and fmod(_clock,.71)<.32 else .0)
	if is_hero:
		bag.rotation=Vector3(-chassis.tilt*.65+chassis.bounce*.49,.0,chassis.roll*.91)
		receipt.set_shader_parameter("phase",_clock)
		receipt.set_shader_parameter("wind",smoothstep(.0,21.,absf(chassis.speed)*(1.-stop)))
		_pose(dt)
	elif chassis.kind=="patrol":
		for i in beacons.size():
			var pulse:=phase if i==0 else 1.-phase
			if reduced:
				pulse=.45
			if chassis.asleep:
				pulse=.048
			beacons[i].set_shader_parameter("strength",.157+pulse*1.27)
			lights[i].emission_energy_multiplier=.225+pulse*1.25

