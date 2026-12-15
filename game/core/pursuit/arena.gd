extends Node3D
## Displaced city set. All visual resources, lights, actors and cameras
## belong to this node and leave together on any exit path.
const Race:=preload("race.gd")
const A:=preload("atelier.gd")
const Road:=A.Road
const Ribbons:=preload("ribbons.gd")
const Rig:=preload("rig.gd")
const Effects:=preload("effects.gd")
const Bystanders:=preload("bystanders.gd")
const Markers:=preload("markers.gd")
const Waterfront:=preload("waterfront.gd")
const Garden:=preload("garden.gd")
const Avenue:=preload("avenue.gd")
const Mirror:=preload("mirror.gd")
const Director:=preload("camera_car.gd")
const REMOTE:=Vector3(12560.,.0,-15160.)
const SUN_ANGLE:=Vector3(-29.,208.,.0)
const DUSK:=.39
var race:Race
var stock:A
var fx:=Effects.new()
var people:=Bystanders.new()
var markers:=Markers.new()
var avenue:=Avenue.new()
var waterfront:=Waterfront.new()
var deck:=Ribbons.new()
var sun:=DirectionalLight3D.new()
var environment:=Environment.new()
var mirror:=Mirror.new()
var lens:=Director.new()
var rigs:Array[Rig]=[]
var clock:=.0
var reduced:=false
var low:=false
var _ending:=.0


func build(data:Race,quiet:bool=false,budget:bool=false) -> void:
	name="BrodAfterRain"
	position=REMOTE
	race=data
	reduced=quiet
	low=budget
	stock=A.new(self,race.road)
	_sky()
	lens.create(self,environment,quiet)
	deck.build(stock,sun.basis.z)
	avenue.build(stock)
	Garden.new().build(stock)
	waterfront.build(stock)
	markers.build(stock)
	add_child(people)
	people.build(stock,budget,quiet)
	add_child(fx)
	fx.build(stock,quiet,budget)
	for car in race.fleet:
		var rig:=Rig.new()
		add_child(rig)
		rig.build(stock,car)
		rigs.push_back(rig)
	stock.batch()
	if not low:
		mirror.build(self,environment)
	advance("ready",.0)


func _sky() -> void:
	sun.name="Sunset"
	sun.rotation_degrees=SUN_ANGLE
	sun.light_color=Color("#ffe1ae")
	sun.light_energy=1.027
	sun.shadow_enabled=not low
	sun.shadow_opacity=.726
	sun.shadow_normal_bias=1.42
	sun.shadow_bias=.045
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance=65.
	sun.directional_shadow_fade_start=.77
	add_child(sun)
	var hemisphere:=ShaderMaterial.new()
	hemisphere.shader=preload("res://world/hill/bay.gdshader")
	hemisphere.set_shader_parameter("ranges_and_bay",preload("res://art/canon_sky/ranges_and_bay.jpg"))
	hemisphere.set_shader_parameter("evening_valley",preload("res://art/canon_sky/evening_valley.jpg"))
	hemisphere.set_shader_parameter("silver_clouds",A.Finish.VIEW)
	hemisphere.set_shader_parameter("sun_dir",sun.basis.z)
	hemisphere.set_shader_parameter("sunset",DUSK)
	var sky:=Sky.new()
	sky.radiance_size=Sky.RADIANCE_SIZE_64
	sky.sky_material=hemisphere
	environment.sky=sky
	environment.background_mode=Environment.BG_SKY
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("#d3d9eb")
	environment.ambient_light_energy=.538
	environment.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	environment.tonemap_exposure=1.
	environment.fog_enabled=true
	environment.fog_density=.00361
	environment.fog_light_color=Color("#efbf9b")
	environment.fog_sky_affect=.044
	environment.fog_sun_scatter=.062
	var bay:=ShaderMaterial.new()
	bay.shader=preload("res://world/hill/sea.gdshader")
	bay.set_shader_parameter("sun_dir",sun.basis.z)
	bay.set_shader_parameter("sunset",DUSK)
	var water:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(1700.,2380.)
	water.name="MarketBight"
	water.mesh=plane
	water.material_override=bay
	water.position=Vector3(.0,-.719,-559.)
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)


func reset() -> void:
	_ending=.0
	lens.reset()
	people.reset()
	fx.reset()
	advance("ready",.0)


func advance(state:String,dt:float) -> void:
	clock+=dt
	var station:=race.hero.s
	var flash:=.46 if reduced else .5+.432*sin(clock*12.48)
	var coast:=.0
	var stop:=.0
	if state in ["won","lost","result"]:
		_ending+=dt
		var duration:=1.259 if race.state=="won" else .286
		stop=clampf(_ending/duration,.0,1.)
		# Coast after timing is complete. Only the set moves, so the result
		# and the checkpoint snapshots retain their precise finish times.
		if race.state=="won":
			coast=maxf(.0,race.hero.speed)*duration*(stop-.5*stop*stop)
	for rig in rigs:
		rig.sync(dt,station,flash,reduced,coast,stop)
	deck.advance(race,flash,rigs[0].position,stop)
	avenue.advance(clock)
	waterfront.advance(dt,station)
	markers.sync(race.scraps)
	fx.advance(race,dt,state=="running")
	people.advance(race,dt,lens.rear or state=="ready")
	lens.update(race,rigs[0],state,dt)
	stock.advance(station,lens.rear or state!="running")
	mirror.advance(self,race,dt,state=="running" and not lens.rear)


func react(event:Dictionary) -> void:
	fx.react(race,event)
	if event.event=="hit":
		lens.kick=clampf(event.force*.109,.231,1.)
	elif event.event=="boost":
		lens.kick=.489

