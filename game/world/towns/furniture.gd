extends RefCounted

## One mesh for silhouettes and one for small fittings. Physical obstructions
## are built even with the headless server, including each chair and planter.
const Kit := preload("res://world/towns/batch.gd")
const Paving := preload("res://world/towns/paving.gd")
const Plan := preload("res://world/towns/almanac.gd")
const Survey := preload("res://world/towns/survey.gd")
const Birch := preload("res://art/canon_grove/birch.tscn")
const Pine := preload("res://art/canon_grove/pine.tscn")
const IRON := Color("#2a3d46")
const OAK := Color("#a86535")
const RED := Color("#df4332")
const CREAM := Color("#ffefc2")
const LINEN := Color("#fff6df")
const LAMP := Color("#ffce78")
const GOLD := Color("#e5aa44")
const OLIVE := Color("#556932")
const IVY := Color("#3c713c")
const SOIL := Color("#624333")
const BLUE := Color("#267497")
const PINK := Color("#ec657e")
const AZURE := Color("#78ecff")
const CAPS := [Color("#13786d"),Color("#2c5b7a"),Color("#e29a28"),Color("#188ea0")]
const METALS := [Color("#236558"),Color("#315063"),Color("#49585b"),Color("#176784")]
const FABRIC := [RED,Color("#c64736"),Color("#eda430"),Color("#21a29d")]

var poles := Kit.new()
var fine := Kit.new()
var tile: Node3D
var parent: Node3D
var terrain
var base: Vector2
var style: int
var ground: Paving
var color: Color
var iron: Color
var draw := DisplayServer.get_name()!="headless"


func build(host: Node3D, regions, center: Vector2, id: String, paving: Paving) -> void:
	tile = host.get_parent()
	parent = host
	terrain = regions
	base = center
	style = Survey.TOWNS.find(id)
	ground = paving
	color = CAPS[style]
	iron = METALS[style]
	var seed := style*47
	for row: Array in Plan.CENTER[id]+Plan.OUTER:
		seed += 1
		var at := Vector2(row[1],row[2])
		var turn := float(row[3])*PI*.5 if row.size()>3 and row[0]!=Plan.TREE else .0
		_frame(at,turn)
		match row[0]:
			Plan.TREE:
				_tree(at,row[3],seed)
			Plan.LAMP:
				_lamp(at,seed,absf(at.x)<39. and absf(at.y)<32.)
			Plan.SEAT:
				poles.collider(Vector3(.0,.339,-.027),Vector3(1.845,.86,.613))
				if draw:
					fine.bench(Vector3.ZERO,1.833,false)
			Plan.TABLE:
				_terrace(at,seed,bool(row[4]))
			Plan.CAN:
				_bin()
			Plan.BOX:
				_box(seed)
	if style==3:
		_evening_walk()


func _foot(at: Vector2) -> Vector3:
	var v := base+at
	return Vector3(v.x,terrain.height_at(v.x,v.y)+.051,v.y)


func _frame(at: Vector2,turn: float) -> void:
	poles.frame(_foot(at),turn)
	fine.frame(poles.origin,turn)


func _tree(at: Vector2,size: float,seed: int) -> void:
	var street := absf(at.y)<32. and absf(at.x)<44.
	if street:
		poles.collider(Vector3(.0,.166,.0),Vector3(1.048,.495,1.048))
	var alpine := style==1 or (style==2 and seed%4==0)
	var tree: Node3D = (Pine if alpine else Birch).instantiate()
	if not street:
		# The distant avenue is grouped into two canopy draws. Reserve the
		# higher-resolution leaf shadows for the trees beside the tables.
		for model: Node in tree.get_children():
			if model is MeshInstance3D:
				model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tree.position = poles.origin-Vector3.UP*(.071 if street else .137)
	tree.rotation.y = float(seed)*2.326
	tree.scale = Vector3.ONE*size
	tree.get_node("TrunkBody").add_to_group("town_solids")
	# Attach directly to the tile so AvenueTrees combines their distant
	# canopies and propagates the region's season to the foliage.
	tile.add_child(tree)
	if not draw:
		return
	if street:
		poles.rod(Vector3.DOWN*.18,Vector3.UP*.278,.506,iron,Kit.METAL,8,.604)
		poles.rod(Vector3.UP*.234,Vector3.UP*.334,.63,Kit.STONE,Kit.PLASTER)
		poles.rod(Vector3.UP*.334,Vector3.UP*.348,.523,SOIL,Kit.TIMBER,8,.529)
		for i in 7:
			var a := Vector3(.388,.374,.0).rotated(Vector3.UP,TAU*i/7.)
			_blooms(a,seed+i)
	else:
		poles.rod(Vector3.DOWN*.141,Vector3.UP*.052,.594,Kit.STONE,Kit.PLASTER,8)
		poles.rod(Vector3.UP*.052,Vector3.UP*.072,.471,SOIL,Kit.TIMBER,8)


func _lamp(at: Vector2, seed: int, dressed: bool) -> void:
	poles.collider(Vector3(.0,1.56,.0),Vector3(.313,3.441,.313))
	if not draw:
		return
	var h := 3.87 if dressed else 4.67
	var head := Vector3.UP*h
	var cap := GOLD if style!=2 else color
	poles.rod(Vector3.DOWN*.166,Vector3.UP*.471,.194,iron,Kit.METAL,8,.138)
	poles.rod(Vector3.UP*.378,head,.092,iron,Kit.METAL,6,.062,false)
	poles.rod(Vector3.UP*.431,Vector3.UP*.522,.14,cap,Kit.METAL,8)
	if dressed:
		fine.rod(head-Vector3.UP*.543,head-Vector3.UP*.371,.11,cap,Kit.METAL)
		fine.rod(head-Vector3.UP*.14,head,.154,iron,Kit.METAL,8,.206)
	if style==2:
		var left := -signf(at.x)
		var end := head+Vector3(left*.824,.112,0)
		poles.beam(head-Vector3.UP*.332,end,.079,iron)
		poles.rod(end-Vector3.UP*.154,end+Vector3.UP*.136,.405,color,Kit.METAL,8,.137)
		_globe(end-Vector3.UP*.19,Vector3(.294,.112,.294),LAMP)
	elif style==1:
		poles.rod(head,head+Vector3.UP*.519,.192,LAMP,Kit.BULB,6,.264)
		poles.rod(head+Vector3.UP*.51,head+Vector3.UP*.812,.372,iron,Kit.METAL,6,.077)
		if dressed:
			for j in 4:
				var r := Vector3.RIGHT.rotated(Vector3.UP,PI*.25+j*PI*.5)
				fine.beam(head+r*.187,head+Vector3.UP*.555+r*.254,.034,iron)
			fine.oval(head+Vector3.UP*.826,Vector3.ONE*.086,GOLD)
		poles.bulbs.append(poles.world(head+Vector3.UP*.24))
	else:
		_globe(head+Vector3.UP*.233,Vector3(.268,.303,.268),LAMP)
		if style==0:
			poles.rod(head+Vector3.UP*.442,head+Vector3.UP*.616,.314,iron,Kit.METAL,8,.053)
		if dressed:
			for hand: int in [-1,1]:
				var offset := Vector3(hand*.517,-.323,.0)
				poles.beam(head-Vector3.UP*.513,head+offset,.053,iron)
				poles.rod(head+offset,head+offset+Vector3.UP*.122,.08,cap,Kit.METAL,6,.144)
				_globe(head+offset+Vector3.UP*.269,Vector3(.172,.197,.172),LAMP)
	if dressed and seed%3==0:
		var hand := -signf(at.x)
		var top := Vector3(hand*.389,2.937,.0)
		fine.box(top,Vector3(.836,.049,.045),Kit.METAL,iron)
		fine.box(top-Vector3.UP*.582,Vector3(.536,1.136,.037),Kit.CLOTH,RED if seed%2 else color)
		for dz: float in [-.028,.028]:
			var p := top+Vector3(.0,-.58,dz)
			fine.rod(p-Vector3.BACK*.009,p+Vector3.BACK*.009,.179,GOLD,Kit.METAL,8)
	ground.lamp_pool(at,4.41 if dressed else 5.386,LAMP)


func _globe(p: Vector3,diameter: Vector3,col: Color) -> void:
	poles.oval(p,diameter,col,Kit.BULB,8)


func _bin() -> void:
	poles.collider(Vector3(.0,.371,.0),Vector3(.508,.844,.508))
	if not draw:
		return
	fine.rod(Vector3.DOWN*.058,Vector3.UP*.778,.208,iron,Kit.METAL,10,.263)
	fine.rod(Vector3.UP*.768,Vector3.UP*.819,.283,color,Kit.METAL,10)
	fine.rod(Vector3.UP*.819,Vector3.UP*.839,.214,IRON,Kit.METAL,10)
	for j in 9:
		var v := Vector3.RIGHT.rotated(Vector3.UP,TAU*j/9.)
		fine.beam(Vector3.UP*.127+v*.217,Vector3.UP*.671+v*.259,.045,OAK)


func _box(seed: int) -> void:
	poles.collider(Vector3(.0,.177,.0),Vector3(1.74,.544,.684))
	if not draw:
		return
	fine.box(Vector3(.0,.144,.0),Vector3(1.751,.473,.612),Kit.TIMBER,OAK)
	fine.box(Vector3(.0,.37,.0),Vector3(1.86,.111,.706),Kit.METAL,iron)
	fine.box(Vector3(.0,.429,.0),Vector3(1.67,.058,.592),Kit.TIMBER,SOIL)
	for i in 7:
		_blooms(Vector3((i-3)*.236,.496,.104 if i%2 else -.071),seed+i)


func _blooms(p: Vector3,seed: int) -> void:
	var col := OLIVE if seed%2 else IVY
	var petals: Color = [PINK,CREAM,GOLD,RED][seed%4]
	fine.oval(p,Vector3(.219,.243,.195),col,Kit.FOLIAGE,5)
	for i in 3:
		var a := (seed+i*2.19)
		var spot := p+Vector3(sin(a)*.135,.142+.041*(i%2),cos(a)*.124)
		fine.oval(spot,Vector3(.072,.056,.078),petals,Kit.BLOOM,4)


func _terrace(at: Vector2,seed: int,umbrella: bool) -> void:
	poles.collider(Vector3(.0,.331,.0),Vector3(1.02,.922,1.02))
	for hand: int in [-1,1]:
		poles.collider(Vector3(hand*.857,.359,.0),Vector3(.531,.91,.577))
	if not draw:
		return
	var lacquer: Color = FABRIC[style] if umbrella else color
	fine.rod(Vector3.DOWN*.112,Vector3.UP*.07,.292,IRON,Kit.METAL)
	fine.rod(Vector3.UP*.063,Vector3.UP*.727,.07,iron,Kit.METAL,8,.048)
	fine.rod(Vector3.UP*.711,Vector3.UP*.813,.538,lacquer,Kit.METAL,12)
	fine.rod(Vector3.UP*.813,Vector3.UP*.833,.521,LINEN,Kit.PLASTER,12)
	for hand: int in [-1,1]:
		var center := Vector3(hand*.857,.0,.0)
		var foot := fine.world(center)
		var toe: float = terrain.height_at(foot.x,foot.z)-foot.y
		for edge: int in [-1,1]:
			var strut := center+Vector3(.0,.0,.185*edge)
			fine.beam(strut+Vector3(-hand*.211,toe,.0),strut+Vector3(-hand*.131,.452,.0),.041,iron)
			fine.beam(strut+Vector3(hand*.186,toe,.0),strut+Vector3(hand*.247,.946,.0),.041,iron)
		fine.open_box(center+Vector3.UP*.444,Vector3(.451,.067,.475),Kit.TIMBER,lacquer)
		for row in 2:
			fine.box(center+Vector3(hand*.239,.758+.153*row,.0),Vector3(.062,.112,.484),Kit.TIMBER,lacquer)
		var p := Vector3(hand*.281,.837,.123*hand)
		fine.rod(p,p+Vector3.UP*.023,.149,CREAM,Kit.SOLID)
		fine.rod(p+Vector3.UP*.022,p+Vector3.UP*.156,.063,color,Kit.METAL,8,.088)
		fine.rod(p+Vector3.UP*.156,p+Vector3.UP*.162,.068,SOIL,Kit.SOLID)
		fine.rod(p+Vector3(hand*.067,.09,.0),p+Vector3(hand*.121,.09,.0),.025,color,Kit.METAL,6)
	if umbrella:
		_parasol(lacquer)
	else:
		fine.rod(Vector3.UP*.833,Vector3.UP*1.025,.077,lacquer,Kit.PLASTER,8,.112)
		fine.oval(Vector3.UP*1.104,Vector3(.121,.158,.13),IVY,Kit.FOLIAGE)
	ground.lamp_pool(at,1.975,Color("#ffae5f"))


func _parasol(lacquer: Color) -> void:
	var top := Vector3.UP*2.872
	fine.rod(Vector3.UP*.83,top+Vector3.UP*.064,.037,OAK,Kit.TIMBER,6)
	var drop := Vector3.DOWN*.166
	for k in 12:
		var a := Vector3.RIGHT.rotated(Vector3.UP,TAU*k/12.)
		var b := a.rotated(Vector3.UP,TAU/12.)
		var n := (a+b)*.178+Vector3.UP
		var left := top+a*1.318-Vector3.UP*.465
		var right := top+b*1.318-Vector3.UP*.465
		var tint := lacquer if k%2 else LINEN
		fine.quad(top,left,right,top,n,Kit.CLOTH,Vector2.ONE,tint)
		fine.quad(top,left,right,top,-n,Kit.CLOTH,Vector2.ONE,tint.darkened(.266))
		fine.quad(left,left+drop,right+drop,right,a+b,Kit.CLOTH,Vector2.ONE,tint)
		fine.quad(left,left+drop,right+drop,right,-a-b,Kit.CLOTH,Vector2.ONE,tint)
		if k%2==1:
			fine.beam(top-Vector3.UP*.628,left,.025,OAK)
	fine.oval(top+Vector3.UP*.052,Vector3(.101,.068,.101),GOLD)


func _evening_walk() -> void:
	for x: float in [95.41,113.35,131.15,148.95,166.75,184.55]:
		var tips: Array[Vector3] = []
		for hand: int in [-1,1]:
			var at := Vector2(x,48.+hand*5.092)
			_frame(at,.0)
			poles.collider(Vector3(.0,2.68,.0),Vector3(.377,5.698,.377))
			if not draw:
				continue
			var top := Vector3.UP*6.14
			poles.rod(Vector3.DOWN*.142,Vector3.UP*.521,.209,iron,Kit.METAL,8,.185)
			poles.rod(Vector3.UP*.452,top,.112,iron,Kit.METAL,8,.064)
			poles.rod(top-Vector3.UP*.971,top-Vector3.UP*.347,.115,GOLD,Kit.BULB,8)
			var light := PINK if hand>0 else AZURE
			_globe(top+Vector3.UP*.061,Vector3.ONE*.258,light)
			ground.lamp_pool(at,5.636,light)
			tips.append(poles.world(top-Vector3.UP*.327))
		if draw:
			fine.frame(Vector3.ZERO)
			fine.string_lights(tips[0],tips[1],.73,17)


func publish(paint: ShaderMaterial,halo: ShaderMaterial) -> void:
	poles.publish(parent,"LampStandards",paint,137.)
	fine.publish(parent,"CafeTables",paint,81.,false)
	Kit.haloes(parent,poles.bulbs,2.453,halo)
	Kit.haloes(parent,fine.bulbs,1.222,halo)

