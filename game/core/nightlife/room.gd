extends Node3D
## One camera and room exist at a time. Placing the set beneath the town
## avoids clipping the campaign and retains sub-millimetre table precision.
const Deco:=preload("deco.gd")
const Actor:=preload("performer.gd")
const Turn:=preload("turn.gd")
const BASE:=Vector3(0.,-143.,.0)
var camera:=Camera3D.new()
var sun:=DirectionalLight3D.new()
var env:=Environment.new()
var paint:=Deco.paint()
var cast:Array[Actor]=[]
var emcee:Actor
var chairs:Array[int]=[]
var spotlights:Array[OmniLight3D]=[]
var reduced:=false
var low:=false
var beat:=.0
var pulse:=.0
var elapsed:=.0
var warmed:=false
var lens:=.0
var _eye:=Vector3.ZERO
var _look:=Vector3.ZERO
var _goal:=Vector3.ZERO
var _focus:=Vector3.ZERO
var _angle:=.0
var _rev:=-1


func build(turn:Turn,budget:bool,quiet:bool) -> void:
	name="AfterHours"
	low=budget
	reduced=quiet
	position=BASE
	camera.near=.022
	camera.far=52.
	camera.environment=env
	add_child(camera)
	camera.make_current()
	add_child(sun)
	sun.shadow_enabled=false
	sun.rotation_degrees=Vector3(-48.,-34.,.0)
	sun.light_color=Color("#ffe4c5")
	sun.light_energy=.826
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#160f1f")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#f4deee")
	env.ambient_light_energy=.583
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	furnish(turn)
	update(turn,.0)
	warmed=true


func furnish(_turn:Turn) -> void:
	pass


func refresh(_turn:Turn) -> void:
	pass


func actor(role:String,p:Vector3,angle:float,coat:Color,trousers:=Deco.INDIGO,age:=36,seated:=false,tone:=1.,hair:=Color("#4c281a")) -> Actor:
	var a:=Actor.new()
	a.name="Patron_%d"%cast.size()
	add_child(a)
	a.set_person_solid(false)
	a.setup(role)
	if role!="hero":
		a.proportions(tone,1.,1.)
		a.personality("night/%s/%d"%[role,cast.size()],age)
		a.batch_street_rig({"coat":coat,"jeans":trousers,"hair":hair,"uniform":false})
		if a._body:
			a._body.lod_bias=.5 if low else .934
	a.position=p
	a.rotation.y=angle
	a.set_meta("home",p)
	a.set_meta("heading",angle)
	if seated:
		chairs.append(cast.size())
	else:
		a.stage_shadow=Deco.shade(self,p+Vector3.UP*.004,.987,.589)
	cast.append(a)
	a.pose(.0,seated,.73)
	return a


func guest_actor(turn:Turn,index:int,role:String,p:Vector3,angle:float,coat:Color,trousers:=Deco.INDIGO,
		age:=36,seated:=false,tone:=1.,hair:=Color("#4c281a")) -> Actor:
	var friends:=turn.book.company
	var years:=friends.age(index,age)
	var style:=friends.model(index,role)
	var in_party:=style in friends.MODELS
	var actor_node:=actor(style,p,angle,friends.coat(index,coat) if in_party else coat,trousers,
		years,seated,tone,friends.hair(index,hair) if in_party else hair)
	if index<friends.people.size():
		var resident:=friends.people[index]
		var key:=str(resident.id) if resident.id!="" else str(resident.name)
		actor_node.personality("night/company/"+key,years)
		actor_node.set_meta("resident_id",str(resident.id))
		actor_node.set_meta("resident_name",str(resident.name))
		actor_node.set_meta("resident_model",str(resident.model))
	return actor_node


func house_actor(turn:Turn,p:Vector3,angle:float,seated:=false) -> Actor:
	var book:=turn.book
	var who:=actor(book.host_model,p,angle,book.host_tone,Deco.INDIGO,book.host_age,seated)
	who.personality(book.host_key,book.host_age)
	who.set_meta("resident_id",book.host_id)
	who.set_meta("host_name",book.host)
	who.set_meta("resident_name",book.host)
	who.set_meta("resident_model",book.host_model)
	emcee=who
	return who


func light(at:Vector3,tint:Color,distance:float,energy:float) -> OmniLight3D:
	var source:=OmniLight3D.new()
	source.omni_range=distance
	source.light_color=tint
	source.light_energy=energy
	source.shadow_enabled=false
	source.omni_attenuation=1.05
	add_child(source)
	source.position=at
	spotlights.append(source)
	return source


func accent(at:Vector3,scale:=1.,tint:=Deco.STRAW) -> void:
	var b:=Deco.new()
	b.badge(at,.177*scale,.092*scale,Deco.GOLD,Deco.METAL)
	b.badge(at+Vector3.BACK*.045*scale,.143*scale,.034*scale,tint,Deco.BULB)
	for count in 5:
		var x:=(count-2.)*.061
		b.box(at+Vector3(x,.0,.075)*scale,Vector3(.013,.29-absf(x),.023)*scale,Deco.METAL,Deco.GOLD)
	b.publish(self,"Sconce",paint,.0,false)
	Deco.bloom(self,at+Vector3.BACK*.089*scale,1.98*scale,2.73*scale,Color(tint,.32))


func floorboards(b:Deco,y:float,depth:float,width:float,wood:=Deco.WALNUT) -> void:
	for i in ceili(depth/.29):
		var z:=(i+.5)*.29-depth*.5
		var length:=width*.25
		for j in 5:
			var x:=(j-2.21+.36*sin(i*3.1))*length
			b.box(Vector3(x,y-.055,z),Vector3(length-.006,.11,.282),Deco.TIMBER,wood.lightened(.034*(1.+sin(i*3.+j*71.))))


func portrait() -> bool:
	var size:=get_viewport().get_visible_rect().size
	return size.y>size.x*1.126


func pose(eye:Vector3,look:Vector3,fov:float,frame_width:=1.645) -> void:
	_goal=eye
	_focus=look
	# Keep all pieces inside a 16:9 design frame in split or portrait mode.
	var size:=get_viewport().get_visible_rect().size
	var ratio:=size.x/maxf(size.y,1.)
	var room:=minf(1.,maxf(.241,ratio/frame_width))
	_angle=clampf(rad_to_deg(2.*atan(tan(deg_to_rad(fov)*.5)/room)),16.,126.)


func update(turn:Turn,dt:float) -> void:
	elapsed+=dt
	beat=(turn.time if turn.phase=="play" else elapsed)*turn.bpm/60.
	pulse=.276 if reduced else .5+.5*cos(TAU*beat)
	paint.set_shader_parameter("pulse",pulse)
	paint.set_shader_parameter("festival",elapsed*.28 if reduced else beat)
	if _rev!=turn.revision:
		_rev=turn.revision
		refresh(turn)
	for i in cast.size():
		var a:=cast[i]
		if a.visible:
			a.pose_begin(i in chairs,dt)
	animate(turn,dt)
	for a in cast:
		a.pose_end()
	var weight:=1. if not warmed or reduced else 1.-exp(-dt*8.58)
	_eye=_eye.lerp(_goal,weight)
	_look=_look.lerp(_focus,weight)
	lens=lerpf(lens,_angle,weight)
	camera.position=_eye
	camera.look_at(to_global(_look))
	camera.fov=lens


func animate(_turn:Turn,_dt:float) -> void:
	pose(Vector3(.0,2.,4.),Vector3(.0,1.,.0),45.)


func floor_point(p:Vector2,height:float) -> Vector2:
	var eye:=camera.project_ray_origin(p)
	var dir:=camera.project_ray_normal(p)
	if absf(dir.y)<.001:
		return Vector2(100.,100.)
	var ray:=(global_position.y+height-eye.y)/dir.y
	if ray<.0:
		return Vector2(100.,100.)
	var q:=to_local(eye+ray*dir)
	return Vector2(q.x,q.z)


func interaction(p:Vector2) -> Vector2:
	return floor_point(p,.0)


func effect(_kind:String) -> void:
	if cast:
		cast[0].silent_reaction(2.11,"kind")


func people() -> int:
	return cast.size()

