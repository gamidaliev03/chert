extends RefCounted

# Three batches cover the entire block. Sheets tumble in world space, while
# glints and the calligraphic streaks are oriented to the current camera.
const Stage := preload("res://core/collectors/stage.gd")
const Run := preload("res://core/collectors/run.gd")
const LIMIT := 128
const STOCK := [Color("#fff9dd"),Color("#ffc12f"),Color("#ffffff"),Color("#71f1d6"),Color("#ff9162")]
const GOLD := Color("#ffe75c")
const PEARL := Color("#fff8c9")
const MINT := Color("#83ffe7")
const PINK := Color("#ffa46e")
const POP := {
	"clap":[3,7,1.28,GOLD], "ouch":[2,5,1.13,PINK], "block":[1,9,1.34,MINT],
	"cover":[1,5,1.16,PEARL], "tumble":[16,6,1.38,GOLD], "stamp":[22,10,1.21,GOLD],
	"boss_arrives":[14,6,.14,PEARL], "landing":[12,9,.18,PEARL],
	"confetti":[56,12,1.57,GOLD], "fold":[16,5,.63,PEARL],
	"dodge":[1,6,.31,MINT], "spin":[5,11,1.39,GOLD], "gust":[4,3,.23,MINT],
	"rattle":[3,4,.54,PEARL], "slip":[6,7,.68,GOLD],
	"bill":[5,11,1.24,MINT], "pickup":[10,10,.74,GOLD], "reclaim":[12,4,.72,PINK]
}

class Sheet:
	var origin: Vector3
	var drift: Vector3
	var euler: Vector3
	var turn: Vector3
	var size: Vector3
	var paint: Color
	var life: float
	var age := .0
	var touched := false

class Spark:
	var middle: Vector3
	var heading: Vector3
	var width: float
	var height: float
	var paint: Color
	var life: float
	var age := .0
	var axis := .0
	var ribbon := false

var stage: Stage
var sheets: Array[Sheet] = []
var sparks: Array[Spark] = []
var emitted := 0
var _paper: MultiMesh
var _stars: MultiMesh
var _streaks: MultiMesh
var _dice := RandomNumberGenerator.new()
var _tip := {}
var _scuff := .0


func _init(node: Stage) -> void:
	stage = node
	_dice.seed = 712143
	_paper = _batch(BoxMesh.new())
	_streaks = _batch(QuadMesh.new())
	_stars = _batch(_glint())


func _batch(mesh: Mesh) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.mesh = mesh
	m.instance_count = LIMIT
	m.visible_instance_count = 0
	m.custom_aabb = AABB(Vector3(-16.,-3.,-17.),Vector3(88.,18.,34.))
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var container := MultiMeshInstance3D.new()
	container.multimesh = m
	container.material_override = paint
	container.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(container)
	return m


func _glint() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var points := PackedVector3Array()
	var tip := Vector3.LEFT
	for i in range(1,9):
		var other := Vector3.LEFT.rotated(Vector3.BACK,PI*.25*i)*(.268 if i%2 else 1.)
		points.append_array([Vector3.ZERO,tip,other])
		tip = other
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = points
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)
	return mesh


func _paper_burst(at: Vector3, impulse: Vector3, count: int, wide: bool) -> void:
	for i in mini(LIMIT-sheets.size(),count):
		var piece := Sheet.new()
		var a := TAU*(i+_dice.randf())/float(count)
		var drift := Vector3(cos(a),.0,sin(a))*_dice.randf_range(.38,2.68)
		piece.origin = at+drift*.061
		piece.drift = drift+impulse+Vector3.UP*_dice.randf_range(1.36,6.12 if wide else 4.1)
		piece.euler = Vector3(.3,3.31,1.)*_dice.randf_range(.0,5.)
		piece.turn = Vector3(_dice.randf_range(-9.,12.),_dice.randf_range(-5.,5.),_dice.randf_range(-8.,8.))
		piece.size = Vector3(.072,.008,.161)*_dice.randf_range(.55,1.3)
		piece.paint = STOCK[_dice.randi()%STOCK.size()]
		piece.life = _dice.randf_range(.84,2.24 if wide else 1.37)
		sheets.append(piece)
		emitted += 1


func _stars_burst(at: Vector3, impulse: Vector3, count: int, color: Color) -> void:
	for i in mini(LIMIT-sparks.size(),count):
		var shard := Spark.new()
		var angle := TAU*(i+_dice.randf())/maxf(1.,float(count))
		shard.middle = at
		shard.heading = (Vector3(cos(angle),sin(angle),_dice.randf_range(-.6,.38))+impulse*.32)*_dice.randf_range(.44,1.04)
		shard.axis = angle
		shard.width = _dice.randf_range(.055,.154)
		shard.height = _dice.randf_range(.039,.105)
		shard.paint = color if i%3 else PEARL
		shard.life = _dice.randf_range(.18,.364)
		sparks.append(shard)
		emitted += 1


func trigger(event: Dictionary) -> void:
	var what := str(event.kind)
	if what in ["next","retry"]:
		_tip.clear()
	if not POP.has(what):
		return
	var spec: Array = POP[what]
	var d: Vector2 = event.dir
	var p: Vector2 = event.p
	var strength := Vector3(d.x,.0,d.y)
	var at := Vector3(p.x,float(spec[2]),p.y)
	if what in ["clap","block","cover","ouch"]:
		at -= strength*(.37 if event.actor==6 else .27)
		if what=="clap" and event.value>=2.:
			at.y -= .21
	var still := stage.calm
	var count := int(spec[0])
	if still:
		count = mini(2,count)
	_paper_burst(at,strength*.87,count,count>12)
	_stars_burst(at,strength,3 if still else int(spec[1]),spec[3])


func _trace(id: int, pos: Vector3, pigment: Color, breadth: float) -> void:
	var before: Vector3 = _tip.get(id,pos)
	_tip[id] = pos
	var extent := pos.distance_to(before)
	if extent<.014 or extent>1.42 or sparks.size()>=LIMIT:
		return
	var ribbon := Spark.new()
	ribbon.middle = (pos+before)*.5
	ribbon.heading = (pos-before)/extent
	ribbon.width = extent+.021
	ribbon.height = breadth
	ribbon.life = .117
	ribbon.paint = pigment
	ribbon.ribbon = true
	emitted += 1
	sparks.append(ribbon)


func _limbs(run: Run) -> void:
	if stage.calm or run.state not in ["fight","passage","grab","carry"]:
		_tip.clear()
		return
	var marks := {}
	for actor in run.people:
		if actor.hp<=0 and actor!=run.boss:
			continue
		var body := stage.cast[actor.number]
		var base := actor.number*4
		var f := actor.progress()
		var tint := GOLD if actor==run.hero else PINK
		if actor.move in ["left","right","shove","kick","dance"] and f>=.132 and f<.72:
			var boot := actor.move in ["kick","dance"]
			var palm := 0 if actor.move=="left" else 1
			var id := base+(2 if boot else palm)
			var pos := body.sole(1) if boot else body.palm(palm)
			_trace(id,stage.to_local(pos),tint,.112 if boot else .084)
			marks[id] = true
			if actor.move=="dance":
				_trace(base,stage.to_local(body.palm(0)),PEARL,.052)
				marks[base] = true
		elif actor.move in ["dash","barge"]:
			var end := stage.to_local(body.waist())
			_trace(base+3,end,MINT if actor==run.hero else PINK,.072)
			marks[base+3] = true
			if _scuff<=.0:
				_paper_burst(actor.location()+Vector3.UP*.12,Vector3(-actor.dir.x,.0,-actor.dir.y)*1.64,2,false)
				_scuff = .062
	for old in _tip.keys():
		if not marks.has(old):
			_tip.erase(old)


func step(run: Run, delta: float) -> void:
	var dt := minf(.095,delta)
	_scuff -= dt
	_limbs(run)
	var n := 0
	for i in range(sheets.size()-1,-1,-1):
		var piece := sheets[i]
		piece.age += dt
		if piece.age>=piece.life:
			sheets.remove_at(i)
			continue
		piece.drift.y -= dt*11.27
		piece.origin += dt*piece.drift
		piece.euler += dt*piece.turn
		if piece.origin.y<.055 and not piece.touched:
			piece.touched = true
			piece.origin.y = .055
			piece.drift *= .58
			piece.drift.y *= -.44
		elif piece.origin.y<.055:
			piece.origin.y = .055
			piece.drift = Vector3.ZERO
			piece.turn = Vector3.ZERO
			piece.euler.x = .0
			piece.euler.z = .0
		var width := 1.-smoothstep(piece.life*.74,piece.life,piece.age)
		var frame := Basis.from_euler(piece.euler)*Basis.from_scale(piece.size*width)
		_paper.set_instance_transform(n,Transform3D(frame,piece.origin))
		_paper.set_instance_color(n,piece.paint)
		n += 1
	_paper.visible_instance_count = n
	var front := stage.camera.basis
	var stars := 0
	var streaks := 0
	for j in range(sparks.size()-1,-1,-1):
		var shard := sparks[j]
		shard.age += dt
		if shard.age>=shard.life:
			sparks.remove_at(j)
			continue
		var phase := shard.age/shard.life
		var weight := 1.-smoothstep(.18,1.,phase)
		if shard.ribbon:
			var cross := front.z.cross(shard.heading).normalized()
			if cross.length_squared()<.75:
				continue
			var orientation := Basis(shard.heading*shard.width,cross*shard.height*weight,front.z)
			_streaks.set_instance_transform(streaks,Transform3D(orientation,shard.middle))
			_streaks.set_instance_color(streaks,shard.paint)
			streaks += 1
		else:
			var pos := shard.middle+shard.heading*(.16+.76*(phase*2.-phase*phase))
			var heading := front.rotated(front.z,shard.axis+phase*2.1)
			var frame := heading*Basis.from_scale(Vector3(shard.width*weight,shard.height*weight,1.))
			_stars.set_instance_transform(stars,Transform3D(frame,pos))
			_stars.set_instance_color(stars,shard.paint)
			stars += 1
	_stars.visible_instance_count = stars
	_streaks.visible_instance_count = streaks
