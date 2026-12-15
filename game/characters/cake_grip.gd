extends RefCounted
## The two palms constrain a single tray. The top tier lags behind a turn.
## Three cherries are also the lives in «До двери».
const Reach:=preload("res://characters/street_reach.gd")
const Grip:=preload("res://characters/tv_grip.gd")
const Kit:=preload("res://world/towns/batch.gd")
const CREAM:=Color("#fff1cd")
const CHERRY:=Color("#db2742")
const RIND:=Color("#ec9651")
const CHOC:=Color("#793d36")
const LEAF:=Color("#26856a")
static var _parts:={}


static func _mesh(key:String) -> Mesh:
	if _parts.has(key):
		return _parts[key]
	var m:=Kit.new()
	match key:
		"tray":
			m.rod(Vector3.UP*.056,Vector3.UP*.089,.273,Color("#288b95"),Kit.SOLID,24,.314)
			m.rod(Vector3.UP*.089,Vector3.UP*.097,.315,Color("#f5bd41"),Kit.SOLID,24)
			for dir:int in [-1,1]:
				m.beam(Vector3(.27*dir,.077,0),Vector3(.361*dir,.11,0),.051,Color("#317d76"),.044)
				m.rod(Vector3(.339*dir,.112,-.098),Vector3(.339*dir,.112,.068),.019,Color("#ffbb4f"))
			for j in 6:
				m.rod(Vector3.UP*(.097+j*.029),Vector3.UP*(.126+j*.029),.213,[CHOC,CREAM,RIND,CHERRY,RIND,CREAM][j],Kit.SOLID,20)
		"icing":
			m.rod(Vector3.ZERO,Vector3.UP*.064,.133,CHERRY,Kit.SOLID,20,.125)
			m.rod(Vector3.UP*.064,Vector3.UP*.082,.126,CREAM,Kit.SOLID,20,.120)
			for i:int in 16:
				var a:=TAU*float(i)/16.
				m.oval(Vector3(sin(a)*.181,.009,cos(a)*.181),Vector3(.032,.038 if i%2 else .03,.032),CREAM if i%2 else CHERRY,Kit.SOLID,6)
		"fruit":
			m.oval(Vector3.UP*.026,Vector3(.035,.032,.034),CHERRY,Kit.SOLID,8)
			m.rod(Vector3.UP*.053,Vector3(.012,.084,.006),.004,LEAF,Kit.SOLID,5)
			m.oval(Vector3(.026,.080,.006),Vector3(.026,.007,.011),LEAF,Kit.SOLID,6)
			m.oval(Vector3(-.021,.045,-.013),Vector3(.008,.006,.008),CREAM,Kit.SOLID,5)
	var holder:=Node3D.new()
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.vertex_color_is_srgb=true
	material.roughness=.61
	m.flush_draw(holder,material,key)
	m.body.free()
	var mesh:Mesh=holder.get_child(0).mesh
	# A reused MeshInstance3D doesn't inherit the first node's override.
	mesh.surface_set_material(0,material)
	_parts[key]=mesh
	holder.free()
	return mesh


static func _part(key:String,parent:Node3D,at:Vector3) -> Node3D:
	var obj:=MeshInstance3D.new()
	obj.mesh=_mesh(key)
	obj.position=at
	parent.add_child(obj)
	return obj


static func put(actor) -> void:
	var tray:=_part("tray",actor._prop,Vector3.ZERO)
	var top:=_part("icing",tray,Vector3.UP*.271)
	for j:int in 3:
		_part("fruit",top,Vector3(.065*(j-1),.082,.018 if j!=1 else -.028))
	if actor.is_inside_tree():
		apply(actor,.0)


static func apply(actor,cycle:float) -> void:
	var tray:Node3D=actor._prop.get_child(0)
	var top:Node3D=tray.get_child(0)
	var slip:=float(actor.get_meta("cake_tilt",.0))
	var cherries:=int(actor.get_meta("cake_fruit",3))
	for i:int in 3:
		top.get_child(i).visible=i<cherries
	top.rotation.z=-slip*.078
	top.position.x=.045*slip
	var stride:=sin(cycle)*float(actor._motion)
	actor._chest.rotation.x+=.086
	actor._chest.rotation.y*=.52
	var tr:Basis=actor.global_basis.orthonormalized()
	var local:=Vector3(.018*stride,.922+.017*stride,-.438)
	var swing:=Vector3(.023*stride,PI-.021*stride,-.128*slip+.014*stride)
	var pose:=Transform3D(tr*Basis.from_euler(swing),actor.to_global(local))
	for j in 2:
		var side:=1. if j else -1.
		var grip:=pose*Vector3(-side*.339,.108,-.055)
		Reach._aim(actor._arms[j],actor._elbows[j],Grip.PALMS[j],grip,tr*Vector3(side*.94,-.71,.78),1.)
	tray.global_transform=pose
