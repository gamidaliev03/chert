extends Node3D

## The quay, the story stage and the regular ferry share one surveyed floor.
## Coordinates below are local metres. +Z faces the bay.
const Atlas := preload("res://world/region_atlas.gd")
const Finishes := preload("res://world/brod/finishes.gd")
const Builder := preload("res://world/brod/urban_mesh.gd")
const Launch := preload("res://world/models/avans.glb")
const FLOOR := .23
const MOORING := Vector3(3.60,0.,21.80)
const STATIONS := {
	"desk": Vector3(2.85,0.,9.),
	"captain": Vector3(2.85,0.,6.88),
	"table": Vector3(-2.35,0.,11.27),
	"guest1": Vector3(-3.35,0.,13.52),
	"guest2": Vector3(-2.35,0.,13.52),
	"guest3": Vector3(-1.35,0.,13.52),
	"guest4": Vector3(-4.42,0.,12.4),
	"guest5": Vector3(-.29,0.,12.4)
}
const IRON := Color("#294853")
const CREAM := Color("#fff1d7")
const PINE := Color("#31867c")
const RED := Color("#d74428")
const LAMP := Color("#ffbf4c")
const TIMBER := Color("#835239")
const WOOD := Color("#bc8352")

const Ground := preload("res://world/region_terrain.gd")
const Marina := preload("res://world/brod/marina.gd")
var _marina: Marina
var _hour := 12.
var _boat := Node3D.new()
var _berth := Node3D.new()
var _party := Node3D.new()
var _barrier := Node3D.new()
var _materials := Finishes.frontage()
var _deck := Finishes.surface(Color("#c08858"),Finishes.PLANKS)
var _lamps: Array[OmniLight3D] = []
var _night := 0.
var _setup := false
var _ending := ""
var _departure := -1.
var _halo := ShaderMaterial.new()
var _wake := MeshInstance3D.new()
var _foam := ShaderMaterial.new()
var _spray: Array[CPUParticles3D] = []


func _init() -> void:
	name = "SouthernQuay"
	var start := Atlas.world(Atlas.BROD_PIER)
	position = Vector3(start.x,FLOOR,start.y)
	_boat.name = "Avans"
	_boat.position = MOORING
	_party.name = "Banquet"
	_berth.name = "Gangway"
	_barrier.name = "ClosedBerth"
	for item: Node3D in [_boat,_party,_berth,_barrier,_wake]:
		add_child(item)
	set_process(false)


func _ready() -> void:
	_halo.shader = preload("res://world/brod/glow.gdshader")
	_foam.shader = preload("res://world/brod/wake.gdshader")
	_waterfront()
	_catering()
	_launch()
	_visibility()


func point(id: String) -> Vector3:
	match id:
		"horn","pilot": return position + _boat.position
		"crew": return position + _boat.transform * Vector3(.76,0.,-2.10)
	if STATIONS.has(id):
		return position + STATIONS[id]
	return Vector3.INF


func stage(setup: bool, ending := "") -> void:
	if _setup == setup and _ending == ending:
		return
	if ending == "sailed":
		if _setup and _ending.is_empty():
			_departure = 0.
			set_process(true)
	else:
		_departure = -1.
		set_process(false)
		_boat.transform = Transform3D(Basis.IDENTITY,MOORING)
	_setup = setup
	_ending = ending
	_visibility()


func _visibility() -> void:
	var docked := _ending != "sailed"
	_boat.visible = docked or _departure >= 0.
	_wake.visible = _departure >= 0.
	for jet in _spray:
		jet.emitting = _departure >= 0.
	_set_active(_party,_setup or not _ending.is_empty())
	_set_active(_berth,docked)
	_set_active(_barrier,not docked)
	_light_level()


func _set_active(node: Node3D, active: bool) -> void:
	node.visible = active
	for child: Node in node.get_children():
		if child is StaticBody3D:
			child.collision_layer = 1 if active else 0
			child.collision_mask = 1 if active else 0


func _process(delta: float) -> void:
	_departure += delta
	var t := maxf(.0,_departure-.5)
	var speed := smoothstep(.0,2.,t)
	var travelled := .776*t*t if t<4.22 else 13.82+6.55*(t-4.22)
	_boat.position = MOORING + Vector3(.043*t*t,.048*sin(t*4.7)*speed,travelled)
	_boat.rotation = Vector3(-.032*speed*(1.+.39*sin(t*2.3)),.05*speed,.018*sin(t*3.)*speed)
	_wake.position = _boat.position + Vector3(.0,-.656-_boat.position.y,-7.)
	_wake.rotation.y = _boat.rotation.y
	_foam.set_shader_parameter("speed",speed)
	_foam.set_shader_parameter("distance_ran",_boat.position.z-MOORING.z)
	if _departure >= 9.:
		_departure = -1.
		_boat.visible = false
		_wake.visible = false
		for jet in _spray:
			jet.emitting = false
		set_process(false)


func landscape(tile: Node3D,ground: Ground) -> void:
	_marina = Marina.new()
	tile.add_child(_marina)
	_marina.build(ground,_materials,_deck,_halo)
	_marina.set_hour(_hour,_night)


func set_hour(hour: float) -> void:
	_hour = hour
	_night = 1. - smoothstep(.11,.78,Finishes.daylight(hour))
	if is_instance_valid(_marina):
		_marina.set_hour(hour,_night)
	_materials.set_shader_parameter("night",_night)
	_halo.set_shader_parameter("night",_night)
	_foam.set_shader_parameter("night",_night)
	_light_level()


func set_weather(season: int, wet: float) -> void:
	_materials.set_shader_parameter("season",season)
	_materials.set_shader_parameter("wet",wet)
	_deck.set_shader_parameter("rain",wet)
	_deck.set_shader_parameter("snow",float(season == 2))


func _light_level() -> void:
	for lamp in _lamps:
		lamp.light_energy = _night * (.9 if _ending == "party" else .76)
		if lamp.get_parent() == _boat:
			lamp.light_energy = .16+_night*1.24


func _waterfront() -> void:
	var pier := Builder.new()
	var deck := Builder.new()
	_floor(deck,false)
	_guard(pier,Vector3(-5.87,0,4.8),Vector3(-5.87,0,17.74))
	_guard(pier,Vector3(6.28,0,4.8),Vector3(6.28,0,17.74))
	_guard(pier,Vector3(-5.87,0,17.74),Vector3(2.26,0,17.74))
	_guard(pier,Vector3(4.94,0,17.74),Vector3(6.28,0,17.74))
	for side: int in [-1,1]:
		var x := -5.87 if side<0 else 6.28
		_guard(pier,Vector3(x,0.,4.83),Vector3(3.6*side,0.,4.83))
		pier.lamp_post(Vector3(x*.956,0.,5.1),-side)
		pier.flower_box(Vector3(x*.775,0.,5.32),1.91,CREAM,RED,true)
		pier.frame(Vector3(x*.923,0.,7.78),-side*PI*.5)
		pier.bench(Vector3.ZERO,2.85)
		pier.frame(Vector3.ZERO)
		pier.box(Vector3(x,-.23,11.45),Vector3(.37,.39,13.28),Builder.TIMBER,TIMBER)
	pier.box(Vector3(.24,-.22,17.82),Vector3(12.47,.36,.23),Builder.TIMBER,TIMBER)
	for i in 6:
		var x := float(i)*2.44-5.87
		if i == 4:
			continue
		pier.rod(Vector3(x,-1.86,17.78),Vector3(x,-.28,17.78),.166,TIMBER,Builder.TIMBER)
		pier.rod(Vector3(x,-.54,17.78),Vector3(x,-.42,17.78),.179,IRON,Builder.METAL)
	for x in [2.26,4.94]:
		pier.rod(Vector3(x,-1.7,17.8),Vector3(x,.44,17.8),.171,TIMBER,Builder.TIMBER)
		pier.rod(Vector3(x,.40,17.8),Vector3(x,.49,17.8),.177,RED)
		pier.oval(Vector3(x,.5,17.8),Vector3(.13,.08,.13),LAMP,Builder.BULB)
	# Counter and change tray remain available in the morning after the party.
	pier.box(Vector3(2.85,.47,7.95),Vector3(2.17,.94,.59),Builder.TIMBER,PINE,1.,true)
	pier.box(Vector3(2.85,.97,7.95),Vector3(2.33,.10,.74),Builder.TIMBER,WOOD)
	for face: int in [-1,1]:
		pier.box(Vector3(2.85,.56,7.95+face*.301),Vector3(1.41,.45,.033),Builder.SOLID,IRON)
		pier.sign_text(self,Vector3(2.85,.56,7.95+face*.323),"КАССА",.216,CREAM,.0 if face>0 else PI)
	pier.box(Vector3(3.47,1.10,7.95),Vector3(.46,.16,.42),Builder.METAL,CREAM)
	pier.box(Vector3(3.47,1.22,8.02),Vector3(.46,.086,.28),Builder.METAL,PINE)
	pier.box(Vector3(3.47,1.175,7.89),Vector3(.37,.02,.137),Builder.METAL,IRON)
	pier.box(Vector3(2.56,1.037,8.09),Vector3(.19,.036,.29),Builder.SOLID,CREAM)
	for x in [1.81,3.89]:
		pier.rod(Vector3(x,.0,7.95),Vector3(x,2.75,7.95),.048,IRON)
	pier.box(Vector3(2.85,2.59,7.95),Vector3(2.28,.44,.14),Builder.SOLID,PINE)
	pier.sign_text(self,Vector3(2.85,2.59,7.873),"ЮЖНЫЙ ПРИЧАЛ",.161,CREAM,PI)
	pier.canopy(Vector3(2.85,2.4,7.95),2.35,.69,RED,.18)
	_add_lamp(self,Vector3(2.85,2.03,8.24),4.)
	_add_lamp(self,Vector3(3.6,2.22,17.09),5.2)
	Builder.haloes(self,pier.bulbs,2.2,_halo)
	pier.finish(self,_materials)
	deck.finish(self,_deck)
	_island()


func _floor(deck: Builder,island: bool) -> void:
	var left := -4.51 if island else -5.99
	var right := 4.5 if island else 6.4
	var end := 18.33 if island else 17.95
	deck.box(Vector3((right+left)*.5,-.13,(end+4.5)*.5),Vector3(right-left,.26,end-4.5),Builder.TIMBER,CREAM,1.,true)
	deck.quad(Vector3(-3.63,-.152,.01),Vector3(3.63,-.152,.01),Vector3(3.63,.0,4.5),Vector3(-3.63,.0,4.5),Vector3.UP,Builder.TIMBER,Vector2.ONE,CREAM,.0,true)


func _guard(pier: Builder,a: Vector3,b: Vector3) -> void:
	var count := ceili(a.distance_to(b)/1.84)
	for i in range(count+1):
		var p := a.lerp(b,float(i)/count)
		pier.rod(p,p+Vector3.UP*1.03,.057,CREAM,Builder.METAL)
		pier.rod(p+Vector3.UP*1.03,p+Vector3.UP*1.085,.081,PINE,Builder.METAL)
		pier.rod(p,p+Vector3.UP*.12,.092,IRON)
	for height: float in [.32,.66,.99]:
		var offset := Vector3.UP*height
		pier.beam(a+offset,b+offset,.075 if height>.9 else .033,PINE if height>.9 else CREAM)
	pier.collider(a.lerp(b,.5)+Vector3.UP*.51,(b-a).abs()+Vector3(.102,1.02,.102))


func _island() -> void:
	var island := Node3D.new()
	island.name = "IslandLanding"
	var site := Atlas.world(Atlas.ISLAND_PIER)
	island.position = Vector3(site.x,FLOOR,site.y)-position
	add_child(island)
	var deck := Builder.new()
	var pier := Builder.new()
	_floor(deck,true)
	for side: int in [-1,1]:
		var x := 4.39*side
		_guard(pier,Vector3(x,0.,4.81),Vector3(x,0.,18.18))
		pier.lamp_post(Vector3(x*.927,0.,5.31),-side)
		pier.frame(Vector3(x*.88,0.,8.1),-side*PI*.5)
		pier.bench(Vector3.ZERO,2.85)
		pier.frame(Vector3.ZERO)
		for z in [11.,15.,18.1]:
			pier.rod(Vector3(x,-1.92,z),Vector3(x,-.10,z),.19,TIMBER,Builder.TIMBER)
			pier.rod(Vector3(x,-.55,z),Vector3(x,-.46,z),.211,IRON)
	_guard(pier,Vector3(-4.39,0.,18.16),Vector3(4.39,0.,18.16))
	for side: int in [-1,1]:
		pier.rod(Vector3(2.81*side,0.,15.38),Vector3(2.81*side,3.26,15.38),.088,CREAM)
	pier.box(Vector3(0.,2.96,15.38),Vector3(5.8,.61,.157),Builder.SOLID,PINE)
	for face: int in [-1,1]:
		pier.sign_text(island,Vector3(0.,2.96,15.38+.084*face),"ОСТРОВ АДВОКАТУРЫ",.273,CREAM,.0 if face>0 else PI)
	deck.finish(island,_deck)
	Builder.haloes(island,pier.bulbs,2.2,_halo)
	pier.finish(island,_materials)


func _catering() -> void:
	var p := Builder.new()
	var offset := Vector3(-2.35,.0,12.4)
	p.frame(offset)
	p.box(Vector3(.0,.80,.0),Vector3(2.75,.12,1.10),Builder.TIMBER,TIMBER)
	p.collider(Vector3(.0,.435,.0),Vector3(2.75,.87,1.10))
	for side: int in [-1,1]:
		for face: int in [-1,1]:
			p.box(Vector3(1.29*side,.37,.48*face),Vector3(.086,.74,.081),Builder.TIMBER,WOOD)
	p.box(Vector3(0.,.751,.0),Vector3(2.77,.232,1.112),Builder.CLOTH,RED)
	for i in 3:
		for side: int in [-1,1]:
			var pos := Vector3((i-1)*.94,.868,.331*side)
			p.rod(pos,pos+Vector3.UP*.041,.093,CREAM,Builder.SOLID,12,.164)
			p.rod(pos+Vector3.UP*.041,pos+Vector3.UP*.043,.123,Color("#efb972"),Builder.SOLID,12)
			var fork := pos+Vector3.RIGHT*.197
			p.box(fork,Vector3(.025,.02,.20),Builder.METAL,CREAM)
			var glass := pos+Vector3(-.225,0.,-.081*side)
			p.rod(glass,glass+Vector3.UP*.131,.043,Color("#82b5ae"),Builder.METAL,8,.056)
	for x in [-.46,.41]:
		var pos := Vector3(x,.868,.0)
		p.rod(pos,pos+Vector3.UP*.058,.122,CREAM,Builder.SOLID,10,.172)
		for i in 7:
			var f := pos+Vector3(.093*cos(i*1.63),.080+.013*i,.094*sin(i*1.63))
			p.oval(f,Vector3(.062,.066,.062),[LAMP,RED,Color("#b2cb3b")][i%3])
	for i in 3:
		var pos := Vector3((i-1)*.86,.868,.0)
		var color := IRON if i == 1 else PINE.darkened(.19)
		p.rod(pos,pos+Vector3.UP*.233,.064,color,Builder.METAL)
		p.rod(pos+Vector3.UP*.227,pos+Vector3.UP*.28,.064,color,Builder.METAL,8,.023)
		p.rod(pos+Vector3.UP*.28,pos+Vector3.UP*.355,.025,color,Builder.METAL)
		p.rod(pos+Vector3.UP*.353,pos+Vector3.UP*.377,.029,LAMP)
		p.rod(pos+Vector3.UP*.045,pos+Vector3.UP*.18,.066,CREAM)
	p.frame(Vector3.ZERO)
	for side: int in [-1,1]:
		var x := -5.87 if side<0 else 6.28
		for z in [8.93,15.39]:
			p.rod(Vector3(x,.0,z),Vector3(x,3.91,z),.064,PINE,Builder.METAL)
			p.oval(Vector3(x,3.91,z),Vector3.ONE*.12,LAMP,Builder.BULB)
		p.string_lights(Vector3(x,3.78,8.93),Vector3(x,3.78,15.39),.76,10)
	for z in [8.93,15.39]:
		p.string_lights(Vector3(-5.87,3.78,z),Vector3(6.28,3.78,z),.83,19)
	p.string_lights(Vector3(-5.87,3.68,8.93),Vector3(6.28,3.68,15.39),.8,21)
	_add_lamp(_party,Vector3(-2.35,2.61,12.3),6.8)
	_add_lamp(_party,Vector3(2.4,2.69,14.8),5.68)
	Builder.haloes(_party,p.bulbs,1.35,_halo)
	p.finish(_party,_materials)


func _add_lamp(parent: Node3D,at: Vector3,reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.omni_range = reach
	light.light_color = Color("#ffba64")
	light.distance_fade_enabled = true
	light.distance_fade_begin = 28.
	light.distance_fade_length = 16.
	parent.add_child(light)
	_lamps.append(light)


func _launch() -> void:
	_boat.add_child(Launch.instantiate())
	Builder.haloes(_boat,[Vector3(0.,3.06,1.74),Vector3(0.,2.10,.63)],1.5,_halo)
	_make_wake()
	var launch := Builder.new()
	launch.sign_text(_boat,Vector3(0.,.49,2.083),"АВАНС",.237,CREAM)
	launch.finish(_boat,_materials)
	_add_lamp(_boat,Vector3(0.,1.85,.42),4.27)
	_add_lamp(_boat,Vector3(.0,1.76,-1.54),3.91)
	var gangway := Builder.new()
	gangway.box(Vector3(3.6,-.053,18.11),Vector3(2.28,.106,.54),Builder.METAL,IRON,1.,true)
	gangway.frame(MOORING)
	gangway.collider(Vector3(0.,-.11,-1.20),Vector3(2.97,.22,5.02))
	gangway.collider(Vector3(.0,.50,1.49),Vector3(3.16,1.,.54))
	for side: int in [-1,1]:
		gangway.collider(Vector3(1.47*side,.39,-1.35),Vector3(.12,.78,4.61))
		gangway.collider(Vector3(1.13*side,.38,-.12),Vector3(.52,.73,1.25))
	gangway.finish(_berth,_materials)
	var gate := Builder.new()
	_guard(gate,Vector3(2.26,0.,17.74),Vector3(4.94,0.,17.74))
	gate.finish(_barrier,_materials)

func _make_wake() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(15.2,22.)
	plane.material = _foam
	_wake.mesh = plane
	_wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bead := SphereMesh.new()
	bead.radius = .045
	bead.height = .116
	bead.rings = 2
	bead.radial_segments = 5
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("#bef6ff")
	paint.roughness = .33
	bead.material = paint
	for side: int in [-1,1]:
		var spray := CPUParticles3D.new()
		spray.name = "BowSplash"
		spray.emitting = false
		spray.mesh = bead
		spray.position = Vector3(side*1.11,-.58,2.12)
		spray.amount = 62
		spray.lifetime = .68
		spray.direction = Vector3(side*.6,.69,-.54).normalized()
		spray.initial_velocity_min = 1.84
		spray.initial_velocity_max = 3.2
		spray.spread = 34.
		spray.scale_amount_min = .32
		spray.scale_amount_max = 1.43
		spray.gravity = Vector3(0.,-6.7,0.)
		spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_boat.add_child(spray)
		_spray.append(spray)

