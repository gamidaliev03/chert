extends RefCounted

## A small reusable catalogue of originals. Only the transforms vary within
## a stretch of the course. Near-detail groups drop away independently of
## whole buildings, so no distant market draws individual boxes of apples.
const Kit := preload("res://world/brod/urban_mesh.gd")
const Road := preload("res://sim/market_road.gd")
const STRETCH := 54.
const FAR := 312.
const MIDDLE := 145.
const CLOSE := 76.
const TEAL := Color("#147e81")
const IRON := Color("#193341")
const DARK := Color("#3d3029")
const GOLD := Color("#ffb52b")
const RED := Color("#dd4537")
const CREAM := Color("#fff1c8")
const MINT := Color("#49b3a7")
const ROSE := Color("#f33f76")
const FOREST := Color("#3c653a")
const WOOD := Color("#ad6543")
const PALETTE := [RED,TEAL,GOLD,Color("#437fa7"),Color("#dd5641"),Color("#649451")]

var road:Road
var parent:Node3D
var paint:Material
var _meshes := {}
var _prepared := {}
var _stretches := {}
var _distance := -100.
var _posts := {-1:[],1:[]}
var _reservations := {-1:[],1:[]}


func _init(owner:Node3D,route:Road,coat:Material) -> void:
	road = route
	parent = owner
	paint = coat


func register(id:String,model:Kit,finish_material:Material=null) -> void:
	var scratch := Node3D.new()
	model.flush_draw(scratch,finish_material if finish_material else paint,"Prototype",false)
	model.finish(scratch,paint)
	var draw := scratch.get_child(0) as MeshInstance3D
	_meshes[id] = draw.mesh
	scratch.free()


func stamp(id:String,pose:Transform3D,s:float,sight:=MIDDLE) -> void:
	var group := Vector2i(floori(s/STRETCH),int(sight))
	var prototypes:Dictionary = _prepared.get_or_add(group,{})
	var poses:Array = prototypes.get_or_add(id,[])
	poses.append(pose)


func street(id:String,s:float,x:float,height:float,angle:=.0,
		size:=Vector3.ONE,sight:=MIDDLE,banked:=false) -> void:
	var basis := road.frame(s) if banked else Basis(Vector3.UP,-road.yaw(s))
	var pose := basis*Basis(Vector3.UP,angle)*Basis.from_scale(size)
	stamp(id,Transform3D(pose,road.pos(s,x,height)),s,sight)


func reserve_post(side:int,s:float) -> void:
	_posts[side].append(s)


func can_trade(s:float,side:int) -> bool:
	for x:float in _posts[side]:
		if absf(s-x)<2.68:
			return false
	return true


func reserve(side:int,s:float,radius:float) -> void:
	_reservations[side].append(Vector2(s,radius))


func room_for_person(side:int,s:float) -> bool:
	for interval:Vector2 in _reservations[side]:
		if absf(s-interval.x)<interval.y:
			return false
	return true


func group(section:int,sight:float) -> Node3D:
	var key := Vector2i(section,int(sight))
	if not _stretches.has(key):
		var holder := Node3D.new()
		holder.name = "Hill_%d_%d" % [section,int(sight)]
		parent.add_child(holder)
		_stretches[key] = holder
	return _stretches[key]


func finish() -> void:
	for section:Vector2i in _prepared:
		var owner := group(section.x,section.y)
		var prototypes:Dictionary = _prepared[section]
		for id:String in prototypes:
			var poses:Array = prototypes[id]
			if poses.size()==1:
				var single := MeshInstance3D.new()
				single.name = id
				single.mesh = _meshes[id]
				single.transform = poses[0]
				single.lod_bias = .69
				owner.add_child(single)
				continue
			var models := MultiMesh.new()
			models.transform_format = MultiMesh.TRANSFORM_3D
			models.mesh = _meshes[id]
			models.instance_count = poses.size()
			for i in poses.size():
				models.set_instance_transform(i,poses[i])
			var draw := MultiMeshInstance3D.new()
			draw.name = id
			draw.multimesh = models
			draw.lod_bias = .713
			owner.add_child(draw)
	_prepared.clear()
	_meshes.clear()


func advance(s:float) -> void:
	if absf(s-_distance)<4.:
		return
	_distance = s
	for key:Vector2i in _stretches:
		_stretches[key].visible = key.x*STRETCH-s<key.y and (key.x+1)*STRETCH-s> -38.

