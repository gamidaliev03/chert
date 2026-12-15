extends RefCounted

## Shared indoor, street and pawnshop prop. Box and vents are modelled on
## all sides so the set can be lifted, put down or turned on a counter.
## Its pivot is the centre of the feet. The convex glass faces local +Z.
const Kit := preload("res://world/towns/batch.gd")
const SHADER := preload("res://world/neighbors/receiver.gdshader")
const SIZE := Vector3(.74,.53,.49)
const TITLES := ["ЗАРЯ","СПУТНИК","ЭХО","ВОЛНА"]
const CASES := [Color("#904526"),Color("#2a8587"),Color("#393d50"),Color("#ad3839")]
const TRIM := [Color("#e4b877"),Color("#ffe7b7"),Color("#c4d0cc"),Color("#f2c684")]
const ASH := Color("#242432")
const GRILL := Color("#383844")
const GLASS := 47
static var _sets := {}


static func make(model: int, condition: int = 100) -> Node3D:
	var id := posmod(model,CASES.size())
	var obj := MeshInstance3D.new()
	obj.name = "Receiver%d"%id
	obj.set_meta("model",id)
	var coat := ShaderMaterial.new()
	coat.shader = SHADER
	if not _sets.has(id):
		_sets[id] = _model(id)
	obj.mesh = _sets[id]
	obj.material_override = coat
	set_condition(obj,condition)
	var b := Kit.new()
	b.word(obj,Vector3(.265,.446,.214),TITLES[id],.024,.113,TRIM[id],14.)
	b.body.free()
	return obj


static func set_condition(obj: Node3D, condition: int) -> void:
	if obj is MeshInstance3D and obj.material_override is ShaderMaterial:
		obj.set_meta("condition",clampi(condition,0,100))
		obj.material_override.set_shader_parameter("wear",1.-clampf(condition*.01,.0,1.))


static func _shape(width: float,height: float,fillet: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for k in 4:
		var corner := Vector2((1 if k==0 or k==3 else -1)*(width*.5-fillet),
			(1 if k<2 else -1)*(height*.5-fillet))
		for t in 5:
			points.append(corner+Vector2.from_angle((k+t*.25)*PI*.5)*fillet)
	return points


static func _layer(b: Kit,center: Vector3,width: float,height: float,thickness: float,
		radius: float,c: Color,tile: int,scale_back := 1.) -> void:
	var edge := _shape(width,height,radius)
	var f := center+Vector3.BACK*thickness*.5
	var back := center-Vector3.BACK*thickness*.5
	for i in edge.size():
		var a := Vector3(edge[i].x,edge[i].y,.0)
		var d := Vector3(edge[(i+1)%edge.size()].x,edge[(i+1)%edge.size()].y,.0)
		var first := f+a
		var second := f+d
		var tail := back+a*scale_back
		var end := back+d*scale_back
		var normal := (tail-first).cross(second-first).normalized()
		b.quad(first,second,end,tail,normal,tile,Vector2.ONE,c)
		b.quad(first,second,f,f,Vector3.BACK,tile,Vector2.ONE,c)
		b.quad(tail,end,back,back,Vector3.FORWARD,tile,Vector2.ONE,c.darkened(.18))


static func _model(id: int) -> Mesh:
	var b := Kit.new()
	var center := Vector3(.0,.274,.0)
	var wood := Kit.TIMBER if id==0 else Kit.METAL
	var finish: Color = CASES[id]
	var trim: Color = TRIM[id]
	var radius: float = [.031,.062,.018,.049][id]
	for s: int in [-1,1]:
		for z: float in [-.116,.129]:
			b.rod(Vector3(s*.281,.006,z),Vector3(s*.27,.056,z),.024,ASH,Kit.SOLID,8,.036)
	_layer(b,center+Vector3.BACK*.037,.74,.474,.308,radius,finish,wood,.975)
	_layer(b,center-Vector3.BACK*.159,.687,.421,.127,.032,GRILL,Kit.SOLID,.8)
	_layer(b,center-Vector3.BACK*.217,.441,.295,.055,.04,ASH,Kit.SOLID,.884)
	for k in 15:
		for s: int in [-1,1]:
			b.box(center+Vector3((k-7)*.022,s*.089,-.243),Vector3(.011,.052,.0032),
				Kit.SOLID,GRILL.lightened(.078))
	for s: int in [-1,1]:
		b.rod(center+Vector3(.163*s,-.033,-.242),center+Vector3(.163*s,-.033,-.245),
			.01,trim,Kit.METAL,8)
	_layer(b,center+Vector3.BACK*.19,.708,.444,.015,radius*.78,trim,Kit.METAL)
	_layer(b,center+Vector3.BACK*.199,.692,.43,.011,radius*.69,ASH,Kit.SOLID)
	var tube := Vector3(-.067,.276,.205)
	_layer(b,tube,.538,.404,.009,radius+.024,trim.darkened(.24),Kit.METAL)
	_layer(b,tube+Vector3.BACK*.005,.524,.393,.018,radius+.028,ASH,Kit.SOLID)
	var contour := _shape(.491,.357,.061)
	for i in contour.size():
		var from := Vector3(contour[i].x,contour[i].y,.0)
		var to := Vector3(contour[(i+1)%contour.size()].x,contour[(i+1)%contour.size()].y,.0)
		for j in 4:
			var wide := 1.-j*.25
			var inset := wide-.25
			var high := tube+Vector3.BACK*(.04-.027*wide*wide)
			var low := tube+Vector3.BACK*(.04-.027*inset*inset)
			var normal := (Vector3.BACK+(from+to)*.39*(wide+inset)).normalized()
			b.quad(high+from*wide,high+to*wide,low+to*inset,low+from*inset,
				normal,GLASS,Vector2.ONE,Color.WHITE)
	var strip := Vector3(.267,.213,.209)
	b.open_box(strip+Vector3.UP*.029,Vector3(.126,.361,.012),Kit.METAL,GRILL)
	for i in 11:
		b.box(strip+Vector3(.0,-.135+.0115*i,.008),Vector3(.103,.0038,.003),
			Kit.METAL,trim.darkened(.16))
	for k in 2:
		var p := strip+Vector3(.0,.04+k*.095,.01)
		b.rod(p-Vector3.BACK*.005,p+Vector3.BACK*.008,.043,trim,Kit.METAL,16)
		b.rod(p+Vector3.BACK*.005,p+Vector3.BACK*.017,.036,ASH,Kit.SOLID,16)
		b.rod(p+Vector3.BACK*.015,p+Vector3.BACK*.023,.03,trim.darkened(.25),Kit.METAL,16)
		var a := Vector2.from_angle(.59*k-.32+id*.35)*.024
		var step := Vector3(a.x,a.y,.0)
		b.beam(p+Vector3.BACK*.022-step,p+Vector3.BACK*.022+step,.006,ASH)
	b.rod(Vector3(.315,.202,.212),Vector3(.315,.202,.221),.008,Color("#ff513c"),Kit.BULB)
	for k in 12:
		b.open_box(Vector3((k-5.5)*.034,.51,-.021),Vector3(.016,.005,.101),Kit.SOLID,ASH)
	if id in [1,3]:
		b.open_box(Vector3(.0,.52,.091),Vector3(.283,.019,.027),Kit.METAL,trim)
		for s: int in [-1,1]:
			b.open_box(Vector3(.132*s,.51,.091),Vector3(.024,.028,.027),Kit.METAL,trim)
	var container := Node3D.new()
	b.flush_draw(container,null,"Receiver")
	b.body.free()
	var mesh := (container.get_child(0) as MeshInstance3D).mesh
	container.free()
	return mesh

