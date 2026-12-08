extends RefCounted

const Employment := preload("res://sim/city_employment.gd")
const Terrain := preload("res://world/region_terrain.gd")
const Builder := preload("res://world/brod/block_mesh.gd")
const DATA := Employment.DATA
const METAL := Color("#9eaaa5")
const INK := Color("#323f41")
const WOOD := Color("#b49a69")
const CREAM := Color("#f2e0b7")
const STATIONS := {"":Vector2.ZERO, "_staff":Vector2(0,-0.88),
	"_pickup":Vector2(-5.7,0.2), "_drop":Vector2(5.7,0.2)}
var _lots := {}
var _material := ShaderMaterial.new()


func _init() -> void:
	_material.shader = preload("res://world/brod/frontage.gdshader")
	_material.set_shader_parameter("paint",preload("res://world/brod/facades.webp"))


func install(regions) -> void:
	_lots.clear()
	for town: String in DATA:
		var data: Dictionary = DATA[town]
		var start: Vector2 = data.offset
		if town != "brod":
			start += Vector2(regions._towns[town])
		var key := "employer_" + town
		for suffix: String in STATIONS:
			var at: Vector2 = start + Vector2(STATIONS[suffix])
			regions._sites[key+suffix] = regions._surface_point(at)
		var notes: Array = regions._markers[town]
		if not notes.any(func(entry): return entry.kind == key):
			notes.append({"kind":key, "name":data.title, "at":regions._sites[key]})
		if town != "brod":
			regions._stamp("industrial_lot",start+Vector2(0,-5),{})
			regions._link("","",PackedVector2Array([start+Vector2(0,8.3),start]),2.45,"trail")
		_lots.get_or_add(Terrain.cell(start),[]).append({"town":town,"at":start})


func build_cell(regions, where: Vector2i, tile: Node3D) -> void:
	for parcel: Dictionary in _lots.get(where, []):
		var town: String = parcel.town
		var root_name := "Employer_" + town
		if tile.has_node(root_name):
			continue
		var start: Vector2 = parcel.at
		var base := Node3D.new()
		base.name = root_name
		tile.add_child(base)
		base.position = Vector3(start.x,regions.height_at(start.x,start.y) + (0.14 if town == "brod" else 0.0),start.y)
		var b := Builder.new()
		var c: Color = DATA[town].color
		if town != "brod":
			_hall(b, c)
		_profile(b, town, c)
		# All interaction spots are on the visitor's side of the counters.
		for hand: int in [-1,1]:
			var lift: float = regions.height_at(start.x+hand*5.7,start.y-.97)-regions.height_at(start.x,start.y)
			b.frame(Vector3.UP*lift)
			b.box(Vector3(hand*5.7,0.46,-0.97),Vector3(1.77,.9,.72),3,WOOD,1.6,true)
			b.box(Vector3(hand*5.7,.94,-.97),Vector3(1.92,.08,.84),4,METAL)
			b.box(Vector3(hand*5.7,1.47,-1.46),Vector3(1.95,.59,.09),4,INK)
			_label(base, str(DATA[town]["from" if hand < 0 else "to"]),Vector3(hand*5.7,1.47+lift,-1.39),.0062,32)
		b.frame(Vector3.ZERO)
		b.box(Vector3(0,3.76,-2.07),Vector3(10.65,1.08,.17),4,c)
		b.box(Vector3(0,3.20,-2.07),Vector3(10.73,.075,.19),4,CREAM)
		for hand: int in [-1,1]:
			var ground: float = regions.height_at(start.x+hand*4.88,start.y-2.07)-regions.height_at(start.x,start.y)
			var height := maxf(0.2,3.6-ground)
			b.box(Vector3(hand*4.88,ground+height*.5,-2.07),Vector3(.15,height,.17),4,INK,1.0,true)
		b.box(Vector3(2.76,1.55,-1.66),Vector3(2.7,1.27,.15),0,INK,1.0,true)
		b.box(Vector3(2.76,.63,-1.66),Vector3(.14,1.26,.15),4,INK,1.0,true)
		_label(base,DATA[town].sign,Vector3(0,3.76,-1.95),.012,50)
		_label(base,"ПРОХОДНАЯ\n" + Employment.hours(town),Vector3(2.76,1.75,-1.56),.0046,40)
		var status := _label(base,"ПО ГРАФИКУ",Vector3(2.76,1.15,-1.55),.005,39)
		status.set_meta("employer_town",town)
		status.add_to_group("city_employer_shift_boards")
		if town == "brod":
			_label(base,"ПРИЁМКА И АВТО С ПРОБЕГОМ",Vector3(0,2.87,-1.95),.0049,36)
		b.finish(base,_material)


func _hall(b: Builder, color: Color) -> void:
	# Storage and dispatch flank the open bay. The visitor can enter under the canopy.
	for x: float in [-5.7,5.7]:
		b.box(Vector3(x,1.8,-6.1),Vector3(5.3,3.6,6.0),1,color.lightened(.32),2.6,true)
		b.box(Vector3(x,3.70,-6.1),Vector3(5.65,.20,6.38),4,INK)
		b.panel(x,1.55,-3.07,2.0,.93,5,CREAM,1)
		b.box(Vector3(x,1.5,-2.99),Vector3(2.15,.11,.29),0,CREAM)
	b.box(Vector3(0,1.80,-8.86),Vector3(6.2,3.6,.3),1,color.lightened(.22),2.3,true)
	b.box(Vector3(0,3.62,-5.7),Vector3(6.25,.18,6.86),4,INK)


func _profile(b: Builder, town: String, color: Color) -> void:
	match town:
		"brod":
			# Oil-drum stacks and two wheel rims at the existing workshop frontage.
			for x: float in [-7.8,-7.02]:
				_drum(b,Vector3(x,0,-1.4),.35,.81,color)
			_drum(b,Vector3(-7.4,.81,-1.4),.31,.51,METAL)
		"yar":
			# Stepped fish-house eaves and a shaded receiving platform.
			for x: float in [-6.9,-4.55,4.55,6.9]:
				_canopy(b,Vector3(x,3.87,-3.1),2.42,1.45,.64,Color("#66848d"))
			for x: float in [-8.35,-3.25]:
				b.box(Vector3(x,2.09,-3.14),Vector3(.10,2.95,.10),4,CREAM)
			# Two cold-store compressors with grilles and an insulated duct.
			for x: float in [-6.9,-4.6]:
				b.box(Vector3(x,4.28,-6),Vector3(1.86,1.0,1.45),4,METAL)
				for slat in 6:
					b.box(Vector3(x-.64+slat*.25,4.28,-5.24),Vector3(.08,.72,.055),4,INK)
			_drum(b,Vector3(5.7,3.79,-5.8),.54,1.75,METAL)
		"plyos":
			# High salt hopper and its inclined loading belt.
			_beam(b,Vector3(8.64,.32,-4.7),Vector3(4.70,5.1,-5.6),.43,INK)
			_beam(b,Vector3(8.8,.63,-4.7),Vector3(4.88,5.43,-5.6),.10,WOOD)
			_canopy(b,Vector3(-5.63,4.1,-3.1),5.7,1.6,.7,Color("#8c7653"))
			# A depot hopper on legs and orange guidance pylons beside the handover.
			for x: float in [4.5,6.6]:
				b.box(Vector3(x,4.4,-5.7),Vector3(.17,1.40,.17),4,INK)
			_drum(b,Vector3(5.55,4.83,-5.7),1.43,1.82,color)
			for x: float in [4.9,5.7,6.4]:
				_drum(b,Vector3(x,.99,-.94),.16,.38,color)
				_drum(b,Vector3(x,1.19,-.94),.17,.08,CREAM)
		"tumannyi_log":
			# Tall timber tipple carries a chute into the wagon beneath.
			for x: float in [-7.35,-5.48]:
				b.box(Vector3(x,5.01,-6.06),Vector3(.26,2.63,.26),3,WOOD)
			_beam(b,Vector3(-7.35,3.82,-6.06),Vector3(-5.48,6.15,-6.06),.17,WOOD)
			_beam(b,Vector3(-5.48,3.82,-6.06),Vector3(-7.35,6.15,-6.06),.17,WOOD)
			b.box(Vector3(-6.42,6.48,-6.04),Vector3(2.65,1.25,2.35),3,Color("#796552"))
			_canopy(b,Vector3(-6.42,7.23,-5.87),3.0,1.65,.39,Color("#70554a"))
			_beam(b,Vector3(-6.39,6.06,-5.31),Vector3(-1.06,3.73,-4.85),.44,INK)
			# Twin short rails, wagon tub and the upright dial of the weighbridge.
			for x: float in [-7.84,-6.95]:
				b.box(Vector3(x,.09,-3.6),Vector3(.09,.16,3.8),4,INK)
			b.box(Vector3(-7.40,.67,-3.5),Vector3(1.14,.77,1.75),3,color,1.0,true)
			b.box(Vector3(-7.4,1.1,-3.52),Vector3(1.27,.12,1.91),4,INK)
			b.box(Vector3(6.48,1.43,-1.06),Vector3(.35,.8,.12),4,CREAM)
			_drum(b,Vector3(4.8,3.8,-6.4),.35,2.58,INK)
		"bereg":
			# Dock crane, overhead arm, suspended hook and painted rope bollards.
			b.box(Vector3(-6.62,5.9,-6.5),Vector3(.44,4.2,.44),4,color)
			b.box(Vector3(-6.83,7.12,-6.5),Vector3(1.62,1.28,1.47),4,color)
			b.panel(-6.83,7.01,-5.75,1.14,.59,6,CREAM,1)
			_beam(b,Vector3(-6.60,7.98,-6.48),Vector3(0,10.07,-6.48),.24,WOOD)
			_beam(b,Vector3(-6.60,7.27,-6.48),Vector3(0,10.07,-6.48),.17,color)
			b.box(Vector3(0,8.28,-6.48),Vector3(.067,3.59,.067),4,INK)
			_canopy(b,Vector3(5.64,3.92,-3),5.69,2.02,.32,Color("#7a9f9a"))
			b.box(Vector3(-4.43,7.85,-6.5),Vector3(5.62,.4,.38),4,color)
			b.box(Vector3(-1.95,6.72,-6.5),Vector3(.07,2.25,.07),4,INK)
			_drum(b,Vector3(-1.95,5.45,-6.5),.17,.20,WOOD)
			for x: float in [6.92,7.7]:
				_drum(b,Vector3(x,0,-1.38),.24,.52,INK)


func _beam(b: Builder, a: Vector3, end: Vector3, width: float, tone: Color) -> void:
	var axis := (end-a).normalized()
	var right := axis.cross(Vector3.FORWARD)
	if right.length_squared()<0.01:
		right = axis.cross(Vector3.UP)
	right = right.normalized()
	b.origin = (a+end)*.5
	b.rotation = Basis(right,axis,right.cross(axis))
	b.box(Vector3.ZERO,Vector3(width,a.distance_to(end),width),4,tone)
	b.frame(Vector3.ZERO)


func _canopy(b: Builder, ridge: Vector3, width: float, depth: float, slope: float, color: Color) -> void:
	var left := ridge+Vector3.LEFT*width*.5
	var right := ridge+Vector3.RIGHT*width*.5
	var lip := Vector3(0,-slope,depth)
	b.quad(left,right,right+lip,left+lip,Vector3(0,depth,slope).normalized(),4,Vector2(width*.5,1),color)
	b.box(ridge+lip,Vector3(width,.13,.12),4,color)
	for hand: int in [-1,1]:
		_beam(b,ridge+Vector3(hand*width*.43,-.9,0),ridge+Vector3(hand*width*.43,-slope,depth*.9),.08,INK)


func _drum(b: Builder, foot: Vector3, radius: float, height: float, color: Color) -> void:
	for side in 10:
		var a := Vector3(cos(TAU*side/10.0),0,sin(TAU*side/10.0))
		var c := Vector3(cos(TAU*(side+1)/10.0),0,sin(TAU*(side+1)/10.0))
		var lo := foot + a*radius
		var end := foot + c*radius
		var up := Vector3.UP*height
		b.quad(lo,end,end+up,lo+up,(a+c).normalized(),4,Vector2.ONE,color)
		b.quad(foot+up,lo+up,end+up,foot+up,Vector3.UP,4,Vector2.ONE,color.lightened(.14))


func _label(base: Node3D, caption: String, at: Vector3, scale_px: float, size: int) -> Label3D:
	var label := Label3D.new()
	label.text = caption
	label.font_size = size
	label.pixel_size = scale_px
	label.position = at
	label.modulate = CREAM
	label.outline_size = 4
	label.double_sided = false
	label.visibility_range_end = 65.0
	base.add_child(label)
	return label
