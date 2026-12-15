extends Node3D
const Exposure:=preload("exposure.gd")
const Actions:=preload("actions.gd")
const Cast:=preload("cast.gd")
const Cabin:=Cast.Cabin
const Ride:=Cast.Ride
const B:=Cast.B
const Road:=preload("road.gd")
const X:=Vector3.RIGHT
const UP:=Vector3.UP
const Z:=Vector3.BACK
const HOME:=Vector3(23.,-128.,7.)
var cabin:=Cabin.new()
var road:=Road.new()
var cast:=Cast.new()
var tools:=Actions.new()
var picture:Exposure
var camera:=Camera3D.new()
var env:=Environment.new()
var sun:=DirectionalLight3D.new()
var paint:=ShaderMaterial.new()
var sky:=ShaderMaterial.new()
var time:=.0
var small:=false
var quiet:=false
var dark:=.0
var sway:=.0
var jolt:=.0
var photo_anchor:=Vector2.ZERO
var aim:=Vector2.ZERO
var _focus:=Vector3.ZERO
var _at:=Vector3.ZERO
var _lens:=45.
var _angle:=""


func build(r:Ride,low:=false)->void:
	name="Minibus"
	position=HOME
	quiet=r.reduced
	small=low
	dark=.0 if r.party.visit%3!=1 else .48
	add_child(camera)
	camera.name="RoadCamera"
	camera.near=.044
	camera.far=82.
	_light()
	paint.shader=preload("grain.gdshader")
	add_child(road)
	road.build(B.Finish.frontage(),r)
	add_child(cabin)
	cabin.build(paint,r)
	add_child(cast)
	cast.build(paint,r)
	add_child(tools)
	tools.build(paint,cast,r.reduced)
	picture=Exposure.new(self,tools.pieces["print"])
	camera.make_current()
	pose(r,.0)


func _light()->void:
	sun.name="Afternoon"
	sun.shadow_enabled=not small
	sun.shadow_opacity=.596
	sun.shadow_normal_bias=1.37
	sun.shadow_bias=.032
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance=22.
	sun.directional_shadow_fade_start=.785
	sun.rotation=Vector3(-.711,-.796,.0)
	sun.light_color=Color("#fff0ce").lerp(Color("#ffbf8d"),dark)
	sun.light_energy=.835
	add_child(sun)
	sky.shader=preload("res://world/hill/bay.gdshader")
	sky.set_shader_parameter("ranges_and_bay",preload("res://art/canon_sky/ranges_and_bay.jpg"))
	sky.set_shader_parameter("evening_valley",preload("res://art/canon_sky/evening_valley.jpg"))
	sky.set_shader_parameter("silver_clouds",B.Finish.VIEW)
	sky.set_shader_parameter("sun_dir",sun.basis.z)
	sky.set_shader_parameter("sunset",.13+dark)
	var dome:=Sky.new()
	dome.radiance_size=Sky.RADIANCE_SIZE_64
	dome.sky_material=sky
	env.sky=dome
	env.background_mode=Environment.BG_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#f6edec")
	env.ambient_light_energy=.697 if not small else .639
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure=.91
	env.fog_enabled=true
	env.fog_density=.0068
	env.fog_light_color=Color("#f7decb")
	env.fog_sky_affect=.036
	env.fog_sun_scatter=.041
	camera.environment=env
	for i in 2:
		var fill:=OmniLight3D.new()
		fill.name="WindowBounce"+str(i)
		fill.position=Vector3(.13,1.73,1.43-3.13*i)
		fill.light_color=Color("#ffddaa")
		fill.light_energy=.316
		fill.omni_range=3.01
		add_child(fill)


func pose(r:Ride,dt:float)->void:
	time+=dt
	var corner:=sin(time*.76)*.173+sin(time*1.318)*.067
	if r.mode=="play" and r.view.kind=="pies":
		corner+=r.view.roll*.836
	sway=lerpf(sway,corner,1.-exp(-11.*dt))
	jolt=maxf(.0,jolt-dt)
	road.update_scene(r,dt)
	cabin.pose(r,dt,road.travel,sway)
	cast.begin(r,cabin,dt,sway)
	tools.pose(r,dt)
	cast.finish()
	_camera(r,dt)


func react(id:String)->void:
	if id=="photo" and _angle=="photo":
		picture.expose(camera)
	cast.react(id)
	tools.react(id)
	if id in ["puff","bonk","sprout","alarm","punch"]:
		jolt=.221 if id in ["puff","bonk"] else .098


func point(at:Vector3)->Vector2:
	return camera.unproject_position(to_global(at))


func _camera(r:Ride,dt:float)->void:
	var size:=get_viewport().get_visible_rect().size
	var aspect:=maxf(.48,size.x/maxf(1.,size.y))
	var z:=B.bay(r.bay)
	var shot:=r.mode
	var bob:=.0 if quiet else .011*sin(time*3.76)
	var narrow:=clampf(1.735/aspect,.98,1.191)
	var tall:=1.-smoothstep(.596,1.484,aspect)
	var scale_factor:=clampf(1.741/aspect,.99,1.243)
	var center:=Vector3.ZERO
	var eye:=Vector3.ZERO
	var angle:=.0
	if r.mode in ["intro","exit","slip"]:
		var depart:=r.mode!="intro"
		var track:=.0 if quiet else smoothstep(.0,2.56,r.age)
		var zoom:=lerpf(6.19,5.62,track)*narrow
		if depart:
			center=Vector3(.0,.652,-.628)
			eye=center+Vector3(zoom*.922,1.743,-zoom*.972)
		else:
			center=Vector3(.0,.647,-.983)
			eye=center+Vector3(zoom*(.633+track*.27),1.493+.249*track,-zoom*1.057)
		# On a narrow screen follow the road in front of the bus. Pulling
		# farther sideways instead would put the lens behind the trees.
		var offset:=eye-center
		center.z=lerpf(center.z,-1.88,tall)
		offset.x=lerpf(minf(5.93,offset.x),1.91+.301*track,tall)
		offset.z=lerpf(offset.z,-9.294+.373*track,tall)
		eye=center+offset
		center.x+=.327*(1.-tall)
		angle=lerpf(49.96,59.8,tall)
	elif r.mode in ["aisle","walk"]:
		shot="overview"
		var follow:=1.-smoothstep(.735,1.362,aspect)
		center=Vector3(-.259,.864,z*lerpf(.063,.876,follow))
		eye=center+Vector3(4.249*scale_factor,1.879*scale_factor,.183-z*.073)
		angle=39.1
	elif r.mode=="offer":
		shot="pair_offer"+str(r.selected)
		center=Vector3(-.161,.829,z)
		eye=center+Vector3(.311,.326,1.337)
		angle=rad_to_deg(2.*atan(.438*maxf(1.,1.63/aspect)))
	elif r.mode=="play" and r.view.kind=="photo":
		shot="photo"
		eye=Vector3(.117,1.232,-3.562)
		center=to_local(road.target.global_position)
		angle=26.
		var lateral:=tan(deg_to_rad(angle*.5))*eye.distance_to(center)*aspect
		center.x-=lateral*.767*clampf(r.view.x,-1.09,1.09)
		center.y-=.154
	else:
		shot="pair"+str(r.selected)
		var high:=r.view!=null and r.view.kind in ["wallet","catch"]
		center=Vector3(.0,.931+(.041 if high else .0),z)
		eye=center+Vector3(.038,.231 if high else .273,1.353)
		angle=rad_to_deg(2.*atan(.469*maxf(1.,1.744/aspect)))
	if not quiet:
		eye.y+=bob
		eye.x+=jolt*.062*sin(time*81.)
	if shot.begins_with("pair") and r.mode=="play":
		match r.view.kind:
			"pies":
				eye+=Vector3(.154,.396,-.053)
				center.y-=.04
				angle-=1.23
			"punch":
				eye+=Vector3(-.121,.042,.125)
				center.y-=.049
				angle-=4.15
			"catch":
				center.y+=.073
				eye.y+=.143
			"song":
				eye+=Vector3(-.116,-.066,.075)
				angle-=1.841
			"wallet":
				eye+=Vector3(.094,.045,.0)
			"fight":
				eye+=Vector3(.0,-.107,.147)
				angle-=2.15
	if shot.begins_with("pair"):
		angle=minf(angle,111.85)
	var cut:=shot!=_angle or quiet or dt<=.0 or shot=="photo"
	var k:=1. if cut else 1.-exp(-dt*15.)
	_focus=_focus.lerp(center,k)
	_at=_at.lerp(eye,k)
	_lens=lerpf(_lens,angle,k)
	_angle=shot
	camera.near=lerpf(.697,.221,tall) if shot.begins_with("pair") else (.152 if shot=="photo" else .044)
	camera.position=_at
	camera.look_at(to_global(_focus))
	if not quiet and shot.begins_with("pair"):
		camera.rotate_object_local(Vector3.FORWARD,.022*sway)
	camera.fov=_lens
	if shot=="photo":
		photo_anchor=camera.unproject_position(road.target.global_position)
	aim=point(Vector3(.0,.832,z))
