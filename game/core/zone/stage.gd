extends Node3D
const Yard:=preload("yard.gd")
const Company:=preload("company.gd")
const Equipment:=preload("equipment.gd")
const Chapter:=preload("chapter.gd")
const Plan:=Chapter.Plan
const P:=preload("props.gd")
const REMOTE:=Vector3(4620.,.0,-4980.)
var camera:=Camera3D.new()
var env:=Environment.new()
var sun:=DirectionalLight3D.new()
var yard:=Yard.new()
var cast:=Company.new()
var pieces:=Equipment.new()
var sky_mat:=ShaderMaterial.new()
var reduced:=false
var low:=false
var evening:=.0
var time:=.0
var punch:=.0
var _previous:=""
var _look:=Vector3.ZERO
var _eye:=Vector3.ZERO
var _angle:=51.
var _grip:=Vector3.ZERO
var _warm:=false


func build(ch:Chapter,quiet:bool,small:bool) -> void:
	name="BrodYardTwelve"
	position=REMOTE
	reduced=quiet
	low=small
	_light()
	add_child(yard)
	yard.build(reduced)
	add_child(cast)
	cast.build(yard.paint,reduced,low)
	add_child(pieces)
	pieces.build(yard.paint,reduced)
	add_child(camera)
	camera.near=.046
	camera.far=138.
	camera.environment=env
	camera.make_current()
	update(ch,.0)
	_warm=true


func _light() -> void:
	sun.name="AmberLight"
	sun.shadow_enabled=not low
	sun.shadow_opacity=.676
	sun.shadow_normal_bias=1.41
	sun.shadow_bias=.054
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance=30.
	sun.directional_shadow_fade_start=.812
	add_child(sun)
	sky_mat.shader=preload("res://world/hill/bay.gdshader")
	sky_mat.set_shader_parameter("ranges_and_bay",preload("res://art/canon_sky/ranges_and_bay.jpg"))
	sky_mat.set_shader_parameter("evening_valley",preload("res://art/canon_sky/evening_valley.jpg"))
	sky_mat.set_shader_parameter("silver_clouds",P.Finish.VIEW)
	var sky:=Sky.new()
	sky.radiance_size=Sky.RADIANCE_SIZE_64
	sky.sky_material=sky_mat
	env.sky=sky
	env.background_mode=Environment.BG_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#e4dbdd")
	env.ambient_light_energy=.592 if not low else .487
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure=.986
	env.fog_enabled=true
	env.fog_density=.0044
	env.fog_light_color=Color("#fcc393")
	env.fog_sky_affect=.06
	env.fog_sun_scatter=.051


func _hour(ch:Chapter,dt:float) -> void:
	var target:=clampf(ch.book.marks()*.204+int(ch.book.card.post)*.07+int(ch.book.card.crown!="")*.08,.0,1.)
	if ch.mode in ["result","closing"]:
		target=1.
	evening=lerpf(evening,target,1.-exp(-dt*.76)) if _warm else target
	sun.rotation_degrees=Vector3(lerpf(-44.,-19.,evening),lerpf(52.,85.,evening),.0)
	sun.light_color=Color("#ffe2b7").lerp(Color("#ffc078"),evening)
	sun.light_energy=lerpf(.932,.923,evening)
	sky_mat.set_shader_parameter("sun_dir",sun.basis.z)
	sky_mat.set_shader_parameter("sunset",lerpf(.24,.874,evening))


func _place(eye:Vector3,focus:Vector3,fov:float) -> void:
	_eye=eye
	_look=focus
	_angle=fov


func _walking(ch:Chapter) -> void:
	var p:=Plan.xyz(ch.view_position())
	var carry:=ch.mode=="tray"
	var away:=Vector3(sin(ch.gaze),.0,cos(ch.gaze))
	var eye:=p+away*(3.96 if carry else 4.14)
	var distance:=eye.distance_to(p)
	# Read the same walls as the walk graph, but allow the camera over
	# benches. Approaching a wall raises the angle to keep the path visible.
	var allowed:=distance
	for i in range(1,27):
		var q:=p+away*(distance*i/26.)
		var point:=Plan.xz(q)
		var blocked:=not Plan.ROOM.grow(.097).has_point(point) or Plan.CANTEEN.grow(.46).has_point(point)
		blocked=blocked or absf(point.y-Plan.CLOTH.y)<.106 and absf(point.x-Plan.CLOTH.x)<2.33
		for tree:Vector2 in Plan.BIRCH:
			if tree.distance_squared_to(point)<.157:
				blocked=true
				break
		if blocked:
			allowed=maxf(.0,(i-1)*distance/26.)
			break
	var height:=(3.73 if carry else 2.768)+.356*(distance-allowed)
	eye=p+away*allowed+Vector3.UP*height
	var focus:=p-away*(.516+1.04*allowed/distance)+Vector3.UP*(.711 if carry else 1.143)
	if not reduced:
		eye.y+=.017*sin(9.72*time)*minf(ch.speed.length(),1.)
	_place(eye,focus,54.1 if carry else 52.4)


func _dialogue(ch:Chapter) -> void:
	if ch.spot not in cast.roster:
		var point:=cast.hero.position
		var offset:=Plan.xyz(Plan.LETTER_VIEW.get(ch.spot,Vector2(.0,2.332)))
		var side:=offset.cross(Vector3.DOWN).normalized()
		_place(point+offset+Vector3.UP*1.362,point+side*.603+Vector3.UP*1.337,42.62)
		return
	var actor:Company.Actor=cast.roster[ch.spot]
	var head:=to_local(actor._head.global_position)
	var v:=cast.hero.position-actor.position
	v.y=.0
	if v.length_squared()<.1:
		v=-actor.basis.z
	v=v.normalized()
	var tangent:=Vector3.UP.cross(v)
	var eye:=head+v*1.823-tangent*1.149+Vector3.UP*.263
	if ch.spot=="tray":
		eye=head+Vector3(1.911,.314,-1.061)
	var check:=Plan.xz(eye)
	if not Plan.ROOM.has_point(check) or Plan.CANTEEN.has_point(check):
		eye=head+v*1.866+tangent*1.117+Vector3.UP*.297
	var right:=Vector3.UP.cross((eye-head).normalized()).normalized()
	var p:=head+right*.598-Vector3.UP*.108
	_place(eye,p,40.51)


func _close(ch:Chapter) -> void:
	var t:=smoothstep(.0,5.1,ch.closing)
	var hero:=cast.hero.position
	var eye:=Vector3(6.289-.81*t,1.762+.942*t,-3.901-4.418*t)
	_place(eye,hero+Vector3.UP*1.172,lerpf(48.,55.,t))


func _director(ch:Chapter,dt:float) -> void:
	match ch.mode:
		"intro":
			_place(Vector3(-2.84,1.838,5.476),Vector3(-1.817,1.648,-2.882),55.)
		"map":
			_place(Vector3(.0,24.1,1.937),Vector3(.0,.0,.0),47.)
		"talk":
			_dialogue(ch)
		"pairs":
			var p:=Plan.xyz(Plan.CLOTH,1.507)
			_place(p+Vector3(.0,.054,3.994),p,33.9)
		"table","crown":
			var p:=Plan.xyz(Plan.TABLE,.798)
			var slide:=.166*ch.action.game.player if not reduced else .0
			_place(p+Vector3(slide,2.58,4.132),p+Vector3(.0,.0,.401),43.6)
		"beat":
			var p:=Plan.xyz(Plan.BAR,1.15)
			_place(p+Vector3(-3.156,1.122,1.914),p+Vector3(.0,-.082,.0),42.)
		"stamp":
			var p:=Plan.xyz(Plan.STAND,.953)
			_place(p+Vector3(.0,2.062,.642),p,34.6)
		"closing":
			_close(ch)
		"result":
			_place(Vector3(6.449,1.493,-14.447),Vector3(2.556,1.29,-12.748),38.)
		_:
			_walking(ch)
	var key:=ch.mode+("/"+ch.spot if ch.mode=="talk" else "")
	var continuous:=_warm and _previous==key
	var k:=1.-exp(-dt*15.73) if continuous else 1.
	if ch.mode=="talk":
		k=1.-exp(-dt*4.16) if continuous else 1.
	camera.position=camera.position.lerp(_eye,k)
	_grip=_grip.lerp(_look,k)
	var motion:=Vector3.UP*(sin(time*13.8)*punch*.028)
	camera.look_at(to_global(_grip+motion),Vector3.UP)
	camera.fov=lerpf(camera.fov,_angle+punch*1.284,k)
	_previous=key


func effect(ch:Chapter,id:String) -> void:
	cast.react(ch,id)
	if not reduced and id in ["smash","seal","dish","pair"]:
		punch=.7 if id in ["smash","seal"] else .25


func update(ch:Chapter,dt:float) -> void:
	time+=dt
	punch=maxf(.0,punch-dt*2.86)
	_hour(ch,dt)
	var opening:=smoothstep(.0,1.59,ch.closing) if ch.mode=="closing" else 1. if ch.mode=="result" else .0
	yard.advance(time,evening,opening)
	cast.update(ch,dt)
	pieces.update(ch,cast,dt)
	_director(ch,dt)


func screen(point:Vector3) -> Vector2:
	var world:=to_global(point)
	return camera.unproject_position(world) if not camera.is_position_behind(world) else Vector2.INF

