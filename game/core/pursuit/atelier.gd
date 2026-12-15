extends RefCounted
## Stamps are collected by station and sight range. A repeat costs one
## transform, even for a whole tenement with balconies and a ground-floor shop.
const Road:=preload("road.gd")
const Kit:=preload("res://world/brod/urban_mesh.gd")
const Finish:=preload("res://world/brod/finishes.gd")
const FONT:=preload("res://ui/fonts/GolosText.ttf")
const BLOCK:=60
const DETAIL:=78
const LOCAL:=150
const FACADE:=243
const FAR:=376
const INK:=Color("#15374a")
const MILK:=Color("#fff1ce")
const GOLD:=Color("#ffc14b")
const PETROL:=Color("#12878c")
const SKY:=Color("#3799bd")
const ROSE:=Color("#ed455c")
const VERMILION:=Color("#e24f33")
const LEAF:=Color("#427335")
const BRASS:=Color("#d48d4a")
const WHITE:=Color("#fffbeb")
const PALETTE:=[VERMILION,PETROL,GOLD,ROSE,SKY,LEAF]
var road:Road
var host:Node3D
var paint:=Finish.frontage()
var bold:=FontVariation.new()
var meshes:Dictionary={}
var _pending:Dictionary={}
var _sections:Dictionary={}
var _last:=-INF
var _reverse:=false
var obstacles:Array[Vector3]=[]
var random:=RandomNumberGenerator.new()


func _init(parent:Node3D,path:Road) -> void:
	host=parent
	road=path
	paint.set_shader_parameter("wet",.45)
	paint.set_shader_parameter("night",.34)
	random.seed=922116
	bold.base_font=FONT
	bold.variation_opentype={0x77676874:803.}


func publish(id:String,kit:Kit,finish:Material=null) -> Mesh:
	var tmp:=Node3D.new()
	kit.flush_draw(tmp,finish if finish else paint,"Source",false)
	kit.finish(tmp,paint)
	var draw:=tmp.get_child(0) as MeshInstance3D
	var mesh:=draw.mesh
	meshes[id]=mesh
	tmp.free()
	return mesh


func group(s:float,distance:int=LOCAL) -> Node3D:
	var key:=Vector2i(floori(s/BLOCK),distance)
	if not _sections.has(key):
		var base:=Node3D.new()
		base.name="Avenue_%d_%d"%[key.x,key.y]
		host.add_child(base)
		_sections[key]=base
	return _sections[key]


func place(id:String,s:float,x:float,y:float=.0,angle:float=.0,size:Vector3=Vector3.ONE,
		distance:int=LOCAL,follow:bool=false) -> void:
	var radius:float={"Lamp":.34,"Planter":1.29,"Seat":1.58,"Shelter":2.84,"Fruit":1.42,
			"Linden":.49,"Maple":.49}.get(id,.0)
	if radius>.0:
		obstacles.append(Vector3(s,x,radius))
	var transform:=Basis(Vector3.UP,-road.heading(s))
	if follow:
		transform*=Basis(Vector3.RIGHT,road.pitch(s,x))
	transform*=Basis(Vector3.UP,angle)*Basis.from_scale(size)
	stamp(id,s,Transform3D(transform,road.pos(s,x,y)),distance)


func stamp(id:String,s:float,pose:Transform3D,distance:int=LOCAL) -> void:
	var bucket:Dictionary=_pending.get_or_add(group(s,distance),{})
	var transforms:Array=bucket.get_or_add(id,[])
	transforms.push_back(pose)


func text(base:Node3D,kit:Kit,p:Vector3,words:String,height:float,color:Color=MILK,angle:float=.0,
		distance:float=64.,trim:int=0) -> Label3D:
	var label:=Label3D.new()
	label.font=bold
	label.text=words
	label.font_size=78
	label.position=kit.world(p)
	label.basis=kit.rotation*Basis(Vector3.UP,angle)
	label.pixel_size=height/58.
	label.outline_size=trim
	label.outline_modulate=INK
	label.modulate=color
	label.visibility_range_end=distance
	label.visibility_range_end_margin=3.
	label.double_sided=false
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base.add_child(label)
	return label


func clear_for_actor(s:float,x:float) -> bool:
	for prop in obstacles:
		if absf(s-prop.x)<prop.z+.623 and absf(x-prop.y)<minf(1.47,prop.z+.503):
			return false
	return true


func batch() -> void:
	for parent:Node3D in _pending:
		var groups:Dictionary=_pending[parent]
		for id:String in groups:
			var transforms:Array=groups[id]
			if transforms.size()==1:
				var draw:=MeshInstance3D.new()
				draw.name=id
				draw.mesh=meshes[id]
				draw.transform=transforms[0]
				draw.lod_bias=.67
				parent.add_child(draw)
			else:
				var multi:=MultiMesh.new()
				multi.transform_format=MultiMesh.TRANSFORM_3D
				multi.mesh=meshes[id]
				multi.instance_count=transforms.size()
				for i in transforms.size():
					multi.set_instance_transform(i,transforms[i])
				var draw:=MultiMeshInstance3D.new()
				draw.name=id
				draw.multimesh=multi
				draw.lod_bias=.67
				parent.add_child(draw)
	_pending.clear()


func advance(s:float,reverse:bool) -> void:
	if absf(s-_last)<3. and reverse==_reverse:
		return
	_reverse=reverse
	_last=s
	for key:Vector2i in _sections:
		var start:=key.x*BLOCK-s
		var end:=start+BLOCK
		_sections[key].visible=start<key.y and end>-(key.y if reverse else 81)

