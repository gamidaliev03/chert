extends RefCounted

## The three riding lanes and the north/south approaches stay separate from
## the story's dynamic ramps. All permanent barriers lie outside 25 × 40 m.
const Kit := preload("res://world/brod/urban_mesh.gd")
const Terrain := preload("res://world/region_terrain.gd")
const Finish := preload("res://world/brod/finishes.gd")
const Pine := preload("res://art/canon_grove/pine.tscn")
const Birch := preload("res://art/canon_grove/birch.tscn")
const INK := Color("#183346")
const GREEN := Color("#36c9a6")
const CORAL := Color("#ff653c")
const GOLD := Color("#ffc34a")
const CREAM := Color("#fff2cf")
const TEAL := Color("#166b73")
const BLUE := Color("#3f87a5")
const CONCRETE := Color("#9b9c95")
const RUBBER := Color("#273c47")
const LANES := [CORAL,GOLD,GREEN]
var _paint := Finish.frontage()
var _halo := ShaderMaterial.new()
var _lights: Array[OmniLight3D] = []
var _night := .0


func _init() -> void:
	_halo.shader = preload("res://world/brod/glow.gdshader")


func build(tile: Node3D,ground: Terrain) -> void:
	var parent := Node3D.new()
	parent.name = "BezSdachiPark"
	tile.add_child(parent)
	_lights.clear()
	var b := Kit.new()
	_surface(b)
	preload("res://world/brod/kickers.gd").build(parent,b)
	_boundary(b,parent)
	_mural(b,parent)
	_gate(b,parent,Vector3(45.36,0.,192.85),-PI*.5,5.23)
	_gate(b,parent,Vector3(50.75,0.,209.42),.0,6.28)
	_information(b,parent)
	_floodlights(b,parent)
	_garden(b,parent,ground)
	preload("res://world/brod/avenue_trees.gd").group(parent)
	Kit.haloes(parent,b.bulbs,2.33,_halo)
	b.finish(parent,_paint)


func set_hour(hour: float) -> void:
	_night = 1.-smoothstep(.11,.72,Finish.daylight(hour))
	_halo.set_shader_parameter("night",_night)
	_paint.set_shader_parameter("night",_night)
	for light in _lights:
		if is_instance_valid(light):
			light.light_energy = .89*_night


func set_weather(season: int,wet: float) -> void:
	_paint.set_shader_parameter("season",season)
	_paint.set_shader_parameter("wet",wet)


func _surface(b: Kit) -> void:
	var lot := Terrain.PARK
	var entry := Terrain.PARK_WALK
	b.box(Vector3(lot.get_center().x,-.099,lot.get_center().y),Vector3(lot.size.x,.198,lot.size.y),Kit.TRACK,INK,1.,true)
	b.box(Vector3(entry.get_center().x,-.116,entry.get_center().y),
		Vector3(entry.size.x,.232,entry.size.y),11,CREAM,1.,true)
	for sign_x: float in [22.,32.,42.]:
		for j in 2:
			_arrow(b,Vector3(sign_x+j*.47,.014,192.84),-PI*.5,.545,TEAL)
	b.frame(Vector3.ZERO)
	for i in 3:
		var x := 52.+8.*i
		var color: Color = LANES[i]
		_mark(b,x,187.,7.95,41.24,[Color("#834d4d"),Color("#92654a"),Color("#327479")][i],.002)
		for side: int in [-1,1]:
			_mark(b,x+side*3.615,187.,.094,40.57,color,.006)
		for j in 15:
			var z := 168.536+2.62*j
			if j%3==1:
				_arrow(b,Vector3(x,.012,z),.0,.963,color.lightened(.164))
			else:
				_mark(b,x,z,.241,1.657,color.lightened(.12),.006)
		_mark(b,x,206.93,7.39,.116,CREAM,.007)
		_mark(b,x,167.08,7.39,.116,CREAM,.007)
		for j in 16:
			if j%2:
				_mark(b,x+(j-7.5)*.44,167.437,.42,.526,CREAM,.007)
			else:
				_mark(b,x+(j-7.5)*.44,167.437,.42,.526,INK,.007)
	_mark(b,60.,187.,25.84,.166,CREAM,.014)
	_mark(b,60.,187.35,25.84,.041,CREAM,.014)
	for i in 12:
		_mark(b,47.63+i*2.25,187.114,.106,.38,CREAM,.015)


func _mark(b: Kit,x: float,z: float,w: float,d: float,col: Color,y: float) -> void:
	var a := Vector3(x-w*.5,y,z-d*.5)
	var r := Vector3.RIGHT*w
	var f := Vector3.BACK*d
	b.quad(a,a+r,a+r+f,a+f,Vector3.UP,Kit.TRACK,Vector2.ONE,col)


func _arrow(b: Kit,p: Vector3,yaw: float,size: float,col: Color) -> void:
	b.frame(p,yaw)
	for side: int in [-1,1]:
		var a := Vector3(.0,.0,-.58)*size
		var c := Vector3(.78*side,.0,.171)*size
		b.quad(a,c,c+Vector3.BACK*size*.361,a+Vector3.BACK*size*.361,
			Vector3.UP,Kit.TRACK,Vector2.ONE,col)
	b.frame(Vector3.ZERO)


func _boundary(b: Kit,parent: Node3D) -> void:
	for z: float in [165.51,209.342]:
		var front := z>187.
		var first := 54.03 if front else 45.36
		_rail(b,Vector3(first,.0,z),Vector3(74.43,.0,z))
		if front:
			_rail(b,Vector3(45.36,.0,z),Vector3(47.434,.0,z))
	for extent: Vector2 in [Vector2(165.51,190.14),Vector2(195.56,209.34)]:
		_rail(b,Vector3(45.373,.0,extent.x),Vector3(45.373,.0,extent.y))
	b.frame(Vector3(60.,0.,165.627))
	for i in 3:
		var x := (i-1)*8.
		b.box(Vector3(x,.861,.0),Vector3(4.44,.711,.181),Kit.METAL,LANES[i])
		b.sign_text(parent,Vector3(x,.872,.117),"ДОРОЖКА  %d" % (i+1),.266,INK)
	for x: float in [-11.28,-4.,4.,11.28]:
		b.rod(Vector3(x,.0,.0),Vector3(x,3.13,.0),.047,INK,Kit.METAL)
		for j in 4:
			for k in 3:
				b.box(Vector3(x+.131+j*.25,2.983-k*.25,.0),Vector3(.25,.25,.025),
					Kit.SOLID,INK if (j+k)%2 else CREAM)
	b.frame(Vector3(.0,.0,.0))
	for x: float in [56.03,69.032]:
		b.frame(Vector3(x,0.,208.528),PI)
		b.bench(Vector3.ZERO,3.182)
	b.frame(Vector3(45.986,0.,177.411),PI*.5)
	b.bench(Vector3.ZERO,3.014)
	b.frame(Vector3(45.986,0.,198.873),PI*.5)
	b.bench(Vector3.ZERO,2.762)
	b.frame(Vector3.ZERO)


func _rail(b: Kit,a: Vector3,c: Vector3) -> void:
	var count := ceili(a.distance_to(c)/1.58)
	for j in range(count+1):
		var p := a.lerp(c,float(j)/count)
		b.box(p+Vector3.UP*.557,Vector3(.086,1.127,.086),Kit.METAL,INK)
		b.box(p+Vector3.UP*1.158,Vector3(.093,.094,.093),Kit.METAL,GOLD)
	for h: float in [.169,.492,.778,1.078]:
		b.beam(a+Vector3.UP*h,c+Vector3.UP*h,.045 if h<1. else .073,INK)
	b.collider(a.lerp(c,.5)+Vector3.UP*.532,(a-c).abs()+Vector3(.136,1.07,.136))


func _mural(b: Kit,parent: Node3D) -> void:
	b.frame(Vector3(74.573,0.,187.491),-PI*.5)
	b.box(Vector3(.0,1.746,.0),Vector3(44.212,3.54,.237),Kit.PLASTER,INK,1.,true)
	b.box(Vector3(.0,3.54,.0),Vector3(44.312,.186,.312),Kit.METAL,TEAL)
	for j in 30:
		var x := j*1.398-20.92
		var y := 1.83+.451*cos(x*1.184)
		var shade: Color = [CORAL,GOLD,BLUE,GREEN,TEAL][floori(j*.5)%5]
		var dx := 1.442
		b.quad(Vector3(x-.518,.142,.128),Vector3(x-.518+dx,.142,.128),
			Vector3(x+.794+dx,y,.128),Vector3(x+.794,y,.128),Vector3.BACK,Kit.PLASTER,Vector2.ONE,shade)
		b.quad(Vector3(x+.512,y+.250,.128),Vector3(x+.537+dx,y+.112,.128),
			Vector3(x-.193+dx,3.413,.128),Vector3(x-.182,3.413,.128),Vector3.BACK,Kit.PLASTER,Vector2.ONE,shade.darkened(.328))
	b.box(Vector3(.0,2.081,.217),Vector3(14.98,2.417,.149),Kit.METAL,INK)
	b.box(Vector3(.0,3.201,.308),Vector3(15.14,.123,.071),Kit.METAL,GOLD)
	b.sign_text(parent,Vector3(.0,2.211,.329),"БЕЗ  СДАЧИ",1.162,CREAM)
	for side: int in [-1,1]:
		for j in 3:
			var y := 1.842+.284*j
			b.box(Vector3(side*(5.828-j*.322),y,.375),Vector3(2.331-j*.254,.153,.032),Kit.BULB,LANES[j])
		var x := side*12.192
		for j in 3:
			var p := Vector3(x,.19*(j+1),1.438-.481*j)
			b.box(p,Vector3(8.128,.38*(j+1),.482),Kit.PLASTER,CONCRETE,1.,true)
			b.box(p+Vector3.UP*(.19*(j+1)),Vector3(8.15,.024,.509),Kit.TIMBER,LANES[j])
		b.flower_box(Vector3(side*18.64,.0,.626),3.66,TEAL,CORAL,true)
	b.frame(Vector3.ZERO)


func _gate(b: Kit,parent: Node3D,at: Vector3,yaw: float,width: float) -> void:
	b.frame(at,yaw)
	for side: int in [-1,1]:
		var p := Vector3(side*width*.5,.0,.0)
		b.rod(p,p+Vector3.UP*3.985,.106,INK,Kit.METAL)
		b.rod(p,p+Vector3.UP*.472,.157,GOLD,Kit.METAL)
		b.collider(p+Vector3.UP*1.916,Vector3(.198,3.832,.198))
		b.oval(p+Vector3.UP*4.063,Vector3.ONE*.131,GREEN,Kit.BULB,8)
		b.beam(p+Vector3.UP*2.327,p+Vector3(-.836*side,3.202,.0),.105,INK)
	var panel := Vector3(.0,3.487,.0)
	b.box(panel,Vector3(width+.16,1.037,.167),Kit.METAL,INK)
	b.box(panel+Vector3.UP*.476,Vector3(width+.26,.117,.212),Kit.METAL,CORAL)
	for side: int in [-1,1]:
		b.sign_text(parent,panel+Vector3(.0,.119,.105*side),"БЕЗ СДАЧИ",.391,CREAM,PI if side<0 else .0)
		b.sign_text(parent,panel+Vector3(.0,-.264,.105*side),"САМОКАТНЫЙ  ПАРК",.146,GREEN,PI if side<0 else .0)
		for j in 3:
			var end := Vector3(side*(width*.5-.268)-.365*j*side,3.219,.0)
			b.beam(end,end+Vector3(.238*side,.553,.0),.154,LANES[j],.192)
	b.frame(Vector3.ZERO)


func _information(b: Kit,parent: Node3D) -> void:
	b.frame(Vector3(46.829,.0,206.128),.724)
	b.rod(Vector3(.0,.0,-.074),Vector3(.0,2.086,-.074),.071,INK,Kit.METAL)
	b.collider(Vector3(.0,.974,-.074),Vector3(.153,1.948,.153))
	b.box(Vector3(0.,1.48,.0),Vector3(2.424,1.418,.14),Kit.METAL,INK)
	b.collider(Vector3(.0,1.48,.019),Vector3(2.424,1.418,.209))
	b.box(Vector3(0.,1.48,.0),Vector3(2.332,1.322,.152),Kit.PLASTER,CREAM)
	b.box(Vector3(0.,1.944,.081),Vector3(2.331,.367,.026),Kit.METAL,TEAL)
	b.sign_text(parent,Vector3(0.,1.962,.12),"ПАРК  БЕЗ СДАЧИ",.142,CREAM)
	for i in 3:
		var y := 1.56-i*.258
		b.box(Vector3(-.956,y,.111),Vector3(.146,.153,.035),Kit.METAL,LANES[i])
		b.sign_text(parent,Vector3(.056,y,.126),["ТРИ ДОРОЖКИ","СТАРТ  У  АРКИ","ФИНИШ  У  ФЛАГОВ"][i],.097,INK)
	_folded_scooter(b,Vector3(47.135,.0,206.786),-.935,CORAL)
	_folded_scooter(b,Vector3(47.724,.0,206.362),-.935,GREEN)
	b.frame(Vector3.ZERO)


func _folded_scooter(b: Kit,at: Vector3,yaw: float,col: Color) -> void:
	b.frame(at,yaw)
	for z: float in [-.481,.481]:
		var p := Vector3(.0,.118,z)
		b.rod(p-Vector3.RIGHT*.035,p+Vector3.RIGHT*.035,.118,RUBBER,Kit.SOLID,12)
		b.rod(p-Vector3.RIGHT*.041,p+Vector3.RIGHT*.041,.079,col,Kit.METAL,12)
		b.rod(p-Vector3.RIGHT*.049,p+Vector3.RIGHT*.049,.023,CREAM,Kit.METAL,8)
		b.beam(p,p-Vector3.BACK*z*.356,.054,INK)
	b.box(Vector3(.0,.132,.0),Vector3(.172,.067,.742),Kit.METAL,col)
	b.box(Vector3(.0,.173,.0),Vector3(.143,.017,.656),Kit.SOLID,INK)
	var fork := Vector3(.0,.323,-.371)
	var end := Vector3(.0,.464,.523)
	b.beam(Vector3(.0,.112,-.482),fork,.063,col)
	b.rod(fork,end,.025,INK,Kit.METAL)
	b.rod(end-Vector3.RIGHT*.239,end+Vector3.RIGHT*.239,.024,INK,Kit.METAL)
	for side: int in [-1,1]:
		b.rod(end+Vector3.RIGHT*side*.128,end+Vector3.RIGHT*side*.24,.029,col)


func _floodlights(b: Kit,parent: Node3D) -> void:
	for x: float in [45.867,74.021]:
		for z: float in [170.916,202.712]:
			b.frame(Vector3(x,.0,z),PI*.5 if x<60. else -PI*.5)
			b.rod(Vector3.ZERO,Vector3.UP*7.976,.127,INK,Kit.METAL,8,.077)
			b.collider(Vector3.UP*3.81,Vector3(.182,7.62,.182))
			b.box(Vector3(.0,7.675,.0),Vector3(1.672,.759,.263),Kit.METAL,INK)
			b.box(Vector3(.0,7.67,.146),Vector3(1.53,.618,.044),Kit.BULB,CREAM)
			b.bulbs.append(b.world(Vector3(.0,7.64,.234)))
			var light := OmniLight3D.new()
			light.position = b.world(Vector3(.0,6.642,4.94))
			light.omni_range = 15.516
			light.light_color = Color("#ffeecc")
			light.light_energy = _night*.89
			light.distance_fade_enabled = true
			light.distance_fade_begin = 39.
			light.distance_fade_length = 21.
			parent.add_child(light)
			_lights.append(light)
	b.frame(Vector3.ZERO)


func _garden(b: Kit,parent: Node3D,ground: Terrain) -> void:
	for i in 13:
		var x := 77.51+4.57*(i%2)
		var z := 163.1+3.968*i
		var tree := (Pine if i%3>0 else Birch).instantiate() as Node3D
		tree.scale = Vector3.ONE*(.646+.079*(i%5))
		tree.rotation.y = 1.72*i
		tree.position = Vector3(x,ground.surface(x,z)-.067,z)
		parent.add_child(tree)
	for i in 6:
		var p := Vector2(43.78+i*5.594,161.876-.522*cos(i))
		var tree := (Pine if i in [1,2,5] else Birch).instantiate() as Node3D
		tree.scale = Vector3.ONE*(.65+.065*(i%3))
		tree.rotation.y = i*.961
		tree.position = Vector3(p.x,ground.surface(p.x,p.y)-.064,p.y)
		parent.add_child(tree)
	b.frame(Vector3(43.342,.0,179.568),-PI*.5)
	b.flower_box(Vector3(.0,-.137,.0),7.389,CREAM,CORAL,true)
	b.frame(Vector3.ZERO)
	for x: float in [26.03,40.35]:
		b.lamp_post(Vector3(x,-.166,190.458),1.)
	for x: float in [23.312,38.814]:
		b.flower_box(Vector3(x,-.168,195.047),2.58,CREAM,CORAL,true)

