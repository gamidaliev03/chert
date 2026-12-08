extends Node3D

const Props := preload("res://world/leisure_props.gd")
const PICTURES := [preload("res://art/cinema/depot.jpg"),preload("res://art/cinema/father.jpg"),preload("res://art/cinema/jacket.jpg")]
const STEEL := Color("#576961")
const WOOD := Color("#ae8054")
const PAPER := Color("#ebdeac")
const INK := Color("#344349")
const AMBER := Color("#dbaa63")
# Player stations leave the full central aisle and the counter free.
const PLACES := [Vector3(-.85,.04,-3.62),Vector3(.94,.04,-1.82),Vector3(1.87,.04,-3.64)]
const CHAIRS := [Vector3(-.83,.05,-4.28),Vector3(.96,.05,-2.59)]
var caption: Label3D
var cursor: Node3D
var band: Node3D
var projector: MeshInstance3D
var projector_paint: StandardMaterial3D
var bulbs: Array[MeshInstance3D] = []
var paints := {}
var current_frame := -1
var seat_camera: Camera3D
var audio: AudioStreamPlayer
var source_sounds: Array=[]
var heard_frame := -1
var signals: Array[Node3D]=[]
var stage_objects: Array[MeshInstance3D] = []
var _stage := -1
var _stage_score := -1


func furnish(data: Dictionary) -> void:
	var mode: String = data.mechanic
	var targets: Array = data.targets
	if data.has("sounds") or mode=="rhythm":
		audio=AudioStreamPlayer.new()
		audio.bus="SFX"
		audio.volume_db=-11.0
		add_child(audio)
		var files:Array=data.get("sounds",["res://audio/leisure/wood.ogg","res://audio/leisure/heel.ogg","res://audio/leisure/clap.ogg"])
		for file:String in files:
			source_sounds.append(load(file))
	if mode=="cinema":
		_cinema()
	else:
		_bench(mode,targets)
		if mode=="scope":
			for prototype:String in data.models:
				var display_prop:=Props.display(self,prototype,Vector3(0,1.45,-4.68),1.55)
				display_prop.visible=false
				signals.append(display_prop)
		_furnish_family(data)
	caption = _label("",Vector3(0,2.13,-5.20),.005,35)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.width = 720.0
	for i in 3:
		var spot: Vector3=PLACES[i]
		var hue: Color=[Color("#b88654"),Color("#59978b"),Color("#897898")][i]
		var mark:=_box(spot+Vector3.UP*.012,Vector3(.83,.022,.66),hue)
		bulbs.append(mark)
		var text := str(targets[i])
		if mode=="cinema" and i==2:
			text="Киномеханик"
		if mode in ["aim","rhythm","balance","helm"]:
			text = ["ЛЕВАЯ", "ПРАВАЯ", "СТАРТ"][i]
		if data.has("stations"):
			text = str(data.stations[i])
		var station := _label(text, spot+Vector3(0,.39,-.40),.0032,32)
		station.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		station.width = 395.0
		if mode=="observe":
			var shelf := spot+Vector3(0,.28,-.64)
			_box(shelf,Vector3(.64,.56,.32),WOOD)
			Props.display(self,data.models[i],shelf+Vector3.UP*.43,.92)


func watch(seat: int) -> void:
	if not seat_camera.current:
		seat_camera.position=Vector3(-.58,1.22,-2.80) if seat==0 else Vector3(.82,1.22,-1.35)
		seat_camera.look_at(to_global(Vector3(0,1.42,-5.24)),Vector3.UP)
		seat_camera.make_current()


func _cinema() -> void:
	seat_camera=Camera3D.new()
	seat_camera.fov=72.0
	seat_camera.near=.07
	add_child(seat_camera)
	_box(Vector3(0,1.43,-5.33),Vector3(3.70,1.98,.11),INK)
	projector=MeshInstance3D.new()
	var surface:=QuadMesh.new()
	surface.size=Vector2(3.54,1.88)
	projector.mesh=surface
	projector.position=Vector3(0,1.43,-5.255)
	projector_paint=StandardMaterial3D.new()
	projector_paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	projector_paint.albedo_color=Color("#d3d2bc")
	projector.material_override=projector_paint
	add_child(projector)
	show_frame(0)
	for pos in [Vector3(-.83,0,-4.28),Vector3(.96,0,-2.59),Vector3(1.89,0,-4.30)]:
		_box(pos+Vector3.UP*.50,Vector3(.57,.12,.49),Color("#875c4a"))
		_box(pos+Vector3(0,.77,.24),Vector3(.57,.5,.075),Color("#875c4a"))
		for edge in [-.215,.215]:
			_box(pos+Vector3(edge,.23,-.06),Vector3(.06,.46,.27),STEEL)
	_box(Vector3(-1.76,1.19,-3.02),Vector3(.36,.26,.4),INK)
	for x in [-1.85,-1.66]:
		var reel:=_form(Vector3(x,1.44,-3.03),.14,1)
		reel.scale.z = .29


func _bench(mode: String,targets: Array) -> void:
	_box(Vector3(0,1.28,-5.09),Vector3(4.20,1.53,.105),INK)
	if mode in ["aim","balance","helm","rhythm","lift"]:
		_box(Vector3(0,1.28,-4.94),Vector3(3.13,.09,.18),STEEL)
		band=_box(Vector3(0,1.28,-4.88),Vector3(.56,.41,.06),Color("#80b89f"))
		cursor=Node3D.new()
		add_child(cursor)
		cursor.position=Vector3(0,1.28,-4.77)
		match mode:
			"aim":
				_form(Vector3.ZERO,.14,1,cursor)
				for side in [-1,1]:
					_box(Vector3(side*1.6,1.3,-4.86),Vector3(.15,.59,.16),AMBER)
			"helm":
				_box(Vector3.ZERO,Vector3(.25,.12,.32),Color("#b68a62"),cursor)
				_box(Vector3(0,.13,0),Vector3(.13,.13,.14),PAPER,cursor)
				for i in 3:
					_box(Vector3(i-1,1.01,-4.81),Vector3(.06,.24,.08),AMBER)
			"balance":
				_box(Vector3.ZERO,Vector3(.44,.08,.15),PAPER,cursor)
				_form(Vector3(0,.12,0),.095,1,cursor)
			"rhythm":
				_form(Vector3.ZERO,.13,2,cursor)
			"lift":
				_box(Vector3.ZERO, Vector3(.29,.04,.05), PAPER, cursor)
				for side in [-1, 1]:
					_form(Vector3(side * .16,0,0), .085, 1, cursor)
		_label("◂                     ▸",Vector3(0,.9,-4.88),.007,40)
	elif mode=="scope":
		_form(Vector3(0,.87,-4.48),.34,1)
		_box(Vector3(0,.64,-4.43),Vector3(.11,.68,.14),STEEL)
	elif mode=="course":
		for i in 3:
			var p: Vector3=PLACES[i]+Vector3(.29,0,-.48)
			_box(p+Vector3.UP*.54,Vector3(.055,1.08,.055),STEEL)
			_box(p+Vector3(.105,.92,0),Vector3(.22,.18,.035),[AMBER,PAPER,Color("#8a5954")][i])


func _furnish_family(data: Dictionary) -> void:
	match str(data.mechanic):
		"table":
			_worktop(Color("#614c3e"))
			for row in 3:
				for col in 7:
					var tone: Color = [WOOD, PAPER][(row + col) % 2]
					_box(Vector3((col - 3) * .22, .85, -4.44 + row * .20), Vector3(.215,.017,.195), tone)
			for n in 3:
				stage_objects.append(_box(Vector3((n - 1) * .43, .90, -4.13), Vector3(.14,.07,.14), AMBER))
		"craft":
			_worktop(WOOD)
			_box(Vector3(-.70,.91,-4.34), Vector3(.34,.20,.25), STEEL)
			_box(Vector3(-.78,1.02,-4.34), Vector3(.04,.16,.05), PAPER)
			for n in 3:
				stage_objects.append(_box(Vector3(.11 + (n - 1) * .19, .89 + n * .07, -4.36),
					Vector3(.62 - n * .12,.078,.42 - n * .09), [AMBER, PAPER, WOOD][n]))
		"bath":
			_box(Vector3(-1.12,.42,-4.42), Vector3(1.54,.18,.56), WOOD)
			_solid(Vector3(-1.12,.26,-4.42), Vector3(1.54,.52,.56))
			_box(Vector3(-1.49,.22,-4.42), Vector3(.12,.42,.44), WOOD)
			_box(Vector3(-.76,.22,-4.42), Vector3(.12,.42,.44), WOOD)
			for n in 3:
				var stone := _form(Vector3(.42 + n * .22,.31,-4.60), .17, 2)
				stage_objects.append(stone)
			_box(Vector3(1.20,.31,-4.40), Vector3(.50,.62,.54), Color("#3f7669"))
	match str(data.get("gear", "")):
		"water":
			_box(Vector3(0,.04,-4.53), Vector3(2.72,.075,.59), Color("#44898b"))
			for x in [-1.34,1.34]:
				_box(Vector3(x,.27,-4.55),Vector3(.07,.54,.09),STEEL)
				_box(Vector3(x + .12,.50,-4.55),Vector3(.22,.15,.04),PAPER)
		"music":
			for x in [-1.36,1.36]:
				_box(Vector3(x,.59,-4.42),Vector3(.052,1.18,.054),STEEL)
				var mic := _box(Vector3(x,1.17,-4.36),Vector3(.09,.09,.26),INK)
				mic.rotation.x = -.42
		"gym":
			for n in 3:
				var x := (n - 1) * .78
				_box(Vector3(x,.41,-4.51), Vector3(.055,.05,.67), STEEL)
				for side in [-1, 1]:
					var disc := _form(Vector3(x,.41,-4.51 + side * .26), .10 + n * .025, 1)
					disc.scale.z = .40
		"sport":
			_worktop(Color("#45695d"))
			_box(Vector3(0,.91,-4.39), Vector3(1.74,.13,.026), PAPER)
		"fish":
			_box(Vector3(0,.04,-4.51), Vector3(2.9,.078,.61), Color("#538886"))
			for side in [-1,1]:
				var rod := _box(Vector3(side * 1.06,.58,-4.42), Vector3(.037,1.21,.048), WOOD)
				rod.rotation.x = .61


func _worktop(color: Color) -> void:
	_box(Vector3(0,.78,-4.38), Vector3(1.92,.13,.83), color)
	_solid(Vector3(0,.4225,-4.38), Vector3(1.92,.845,.83))
	for x in [-.80,.80]:
		_box(Vector3(x,.40,-4.39), Vector3(.11,.75,.63), STEEL)


func _solid(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = at
	add_child(body)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)


func progress(step: int, score: int) -> void:
	if _stage == step and _stage_score == score:
		return
	_stage = step
	_stage_score = score
	for n in stage_objects.size():
		stage_objects[n].material_override = _paint(AMBER if n < score else STEEL)
		stage_objects[n].visible = n <= step


func play_signal(index: int) -> void:
	if is_instance_valid(audio):
		audio.stream=source_sounds[index]
		audio.play()


func highlight(target: int) -> void:
	if is_instance_valid(audio) and heard_frame!=target:
		heard_frame=target
		play_signal(target)
	if not signals.is_empty():
		for n in signals.size():
			if signals[n].visible!=(n==target):
				signals[n].visible=n==target
	for i in bulbs.size():
		bulbs[i].material_override=_paint(Color("#d7b16f") if i==target else STEEL)


func set_meter(value: float, target: float) -> void:
	if is_instance_valid(cursor):
		cursor.position.x=(value-.5)*3.05
		band.position.x=(target-.5)*3.05


func show_frame(value: int) -> void:
	if is_instance_valid(projector) and current_frame!=value:
		current_frame=value
		projector_paint.albedo_texture=PICTURES[value]


func _paint(color: Color) -> Material:
	if not paints.has(color):
		var paint:=StandardMaterial3D.new()
		paint.albedo_color=color
		paint.roughness=.83
		paints[color]=paint
	return paints[color]


func _box(at:Vector3,size:Vector3,color:Color,parent:Node3D=null) -> MeshInstance3D:
	var box:=BoxMesh.new()
	box.size=size
	var mesh:=MeshInstance3D.new()
	mesh.mesh=box
	mesh.material_override=_paint(color)
	mesh.position=at
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent!=null else self).add_child(mesh)
	return mesh


func _form(at:Vector3,radius:float,style:int,parent:Node3D=null) -> MeshInstance3D:
	var mesh:=MeshInstance3D.new()
	if style==2:
		var cube:=BoxMesh.new()
		cube.size=Vector3.ONE*radius*1.6
		mesh.mesh=cube
	else:
		var sphere:=SphereMesh.new()
		sphere.radial_segments=12
		sphere.rings=5
		sphere.radius=radius
		sphere.height=radius*(2.0 if style==1 else 3.0)
		mesh.mesh=sphere
	mesh.material_override=_paint([WOOD,PAPER,AMBER][style])
	mesh.position=at
	(parent if parent!=null else self).add_child(mesh)
	return mesh


func _label(content:String,at:Vector3,px:float,size:int) -> Label3D:
	var label:=Label3D.new()
	label.text=content
	label.position=at
	label.pixel_size=px
	label.font_size=size
	label.outline_size=5
	label.modulate=PAPER
	label.visibility_range_end=16.0
	add_child(label)
	return label
