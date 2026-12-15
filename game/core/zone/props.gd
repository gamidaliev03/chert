extends RefCounted
## Small objects use the same scale in close-ups and in the yard.
const Kit:=preload("res://world/brod/urban_mesh.gd")
const Finish:=preload("res://world/brod/finishes.gd")
const COAL:=Color("#303741")
const PALE:=Color("#ffe6be")
const SUN:=Color("#ffc45b")
const PEAR:=Color("#829759")
const GREEN:=Color("#32736f")
const ENAMEL:=Color("#307364")
const STEEL:=Color("#a3acac")
const RED:=Color("#ce5338")
const PLANK:=Color("#985132")
const BRASS:=Color("#c88842")
const NAVY:=Color("#374974")
const IRON:=Color("#364d52")
const CONTACT:=preload("res://world/brod/contact.gdshader")


static func child(root:Node3D,label:String,at:Vector3=Vector3.ZERO,angle:float=.0) -> Node3D:
	var node:=Node3D.new()
	node.name=label
	node.position=at
	node.rotation.y=angle
	root.add_child(node)
	return node


static func soft(b:Kit,p:Vector3,x:float,z:float,alpha:=.33) -> void:
	var a:=Vector3.RIGHT*x*.5
	var c:=Vector3.BACK*z*.5
	b.quad(p-a+c,p+a+c,p+a-c,p-a-c,Vector3.UP,Kit.SOLID,Vector2.ONE,Color("#342128"),alpha)


static func shadow(root:Node3D,w:float,h:float,opacity:=.36) -> void:
	var b:=Kit.new()
	soft(b,Vector3(.0,.018,.0),w,h,opacity)
	var material:=ShaderMaterial.new()
	material.shader=CONTACT
	b.flush_draw(root,material,"Contact",false)
	b.finish(root,material)


static func mug(b:Kit,at:Vector3,paint:Color) -> void:
	var lip:=at+Vector3.UP*.106
	b.rod(at,lip,.052,paint,Kit.METAL,12,.058)
	b.rod(lip,lip+Vector3.UP*.006,.061,COAL,Kit.METAL,12)
	b.rod(lip+Vector3.UP*.006,lip+Vector3.UP*.007,.053,Color("#863d19"),Kit.METAL,12)
	for i in 5:
		var a:=Vector3(cos(i*PI*.2-PI*.5),sin(i*PI*.2-PI*.5),.0)
		var c:=Vector3(cos((i+1)*PI*.2-PI*.5),sin((i+1)*PI*.2-PI*.5),.0)
		var p:=at+Vector3(.054,.055,.0)
		b.rod(p+a*.033,p+c*.033,.007,paint,Kit.METAL,6,-1.,false)


static func bread(b:Kit,p:Vector3,shade:=Color("#c67c32")) -> void:
	b.oval(p+Vector3.UP*.033,Vector3(.092,.049,.065),shade,Kit.TIMBER,10)
	for i in 3:
		var a:=p+Vector3(.034*(i-1),.076-.005*absf(i-1),.0)
		b.rod(a+Vector3(-.009,-.006,-.023),a+Vector3(.01,-.003,.023),.0055,PALE,Kit.SOLID,6)


static func bowl(b:Kit,at:Vector3,shade:=ENAMEL,soup:=true) -> void:
	var lip:=at+Vector3.UP*.091
	b.rod(at,lip,.073,shade,Kit.METAL,16,.128)
	b.rod(lip,lip+Vector3.UP*.009,.129,COAL,Kit.METAL,16)
	b.rod(lip+Vector3.UP*.009,lip+Vector3.UP*.012,.123,PALE,Kit.METAL,16)
	if not soup:
		return
	b.rod(lip+Vector3.UP*.012,lip+Vector3.UP*.014,.113,Color("#d1aa40"),Kit.METAL,16)
	for i in 11:
		var ray:=Vector3(cos(i*2.4),.0,sin(i*2.4))
		var p:=lip+Vector3.UP*.014+ray*(.022+i*.0073)
		b.oval(p,Vector3(.013,.004,.009),RED if i%4==0 else GREEN if i%2==1 else PALE,Kit.SOLID,5)


static func pan(b:Kit,at:Vector3,shade:Color=STEEL,open:=true) -> void:
	var p:=at+Vector3.UP*.341
	b.rod(at,p,.207,shade,Kit.METAL,20,.225)
	b.rod(p,p+Vector3.UP*.018,.235,COAL,Kit.METAL,20)
	if open:
		b.rod(p+Vector3.UP*.018,p+Vector3.UP*.021,.213,Color("#ad932f"),Kit.METAL,20)
		for i in 13:
			var ray:=Vector3(cos(i*2.42),.0,sin(i*2.42))
			b.oval(p+ray*(.067+.10*sin(i*7.22))+Vector3.UP*.023,Vector3(.026,.009,.021),PEAR if i%2==0 else PALE,Kit.SOLID,5)
	else:
		b.rod(p+Vector3.UP*.018,p+Vector3.UP*.054,.229,shade,Kit.METAL,20,.16)
		b.oval(p+Vector3.UP*.068,Vector3(.04,.034,.04),COAL,Kit.SOLID,8)
	for side:int in [-1,1]:
		var handle:=p+Vector3(.22*side,-.057,.0)
		for z in [-.061,.061]:
			b.rod(handle+Vector3.BACK*z,handle+Vector3(.069*side,.012,z),.015,COAL,Kit.METAL)
		b.rod(handle+Vector3(.069*side,.012,-.074),handle+Vector3(.069*side,.012,.074),.018,COAL,Kit.METAL)


static func spoon(b:Kit,p:Vector3,q:Vector3,large:=false) -> void:
	var s:=1.74 if large else 1.
	b.rod(p,q,.009*s,STEEL,Kit.METAL,8,.006*s)
	b.oval(q,Vector3(.024,.013,.042)*s,Color("#c7d4da"),Kit.METAL,8)


static func serving(b:Kit,at:Vector3,width:float,depth:float) -> void:
	b.box(at,Vector3(width,.023,depth),Kit.METAL,Color("#85979a"))
	for s:int in [-1,1]:
		b.box(at+Vector3(.0,.022,depth*.48*s),Vector3(width,.037,.016),Kit.METAL,STEEL)
		b.box(at+Vector3(width*.49*s,.022,.0),Vector3(.017,.037,depth),Kit.METAL,STEEL)


static func picnic(b:Kit,width:=2.38) -> void:
	for i in 5:
		b.box(Vector3(.0,.775,(i-2)*.159),Vector3(width,.071,.152),Kit.TIMBER,PLANK.lightened(.026*i))
	for side:int in [-1,1]:
		var x:=width*.36*side
		b.box(Vector3(x,.705,.0),Vector3(.113,.12,.827),Kit.TIMBER,PLANK.darkened(.21))
		b.box(Vector3(x,.354,.0),Vector3(.093,.121,1.79),Kit.TIMBER,PLANK.darkened(.27))
		for d:int in [-1,1]:
			b.beam(Vector3(x,.016,.62*d),Vector3(x,.727,.255*d),.094,PLANK.darkened(.085),.132,Kit.TIMBER)
			for k in 3:
				b.rod(Vector3(x,.811,.317*(k-1)),Vector3(x,.816,.317*(k-1)),.014,COAL,Kit.METAL,6)
		for i in 3:
			b.box(Vector3(0.,.436,side*(.592+.13*i)),Vector3(width,.062,.121),Kit.TIMBER,PLANK.lightened(.052*i))


static func paper(b:Kit,p:Vector3,w:=.206,h:=.142,c:Color=PALE) -> void:
	b.box(p,Vector3(w,.012,h),Kit.SOLID,c)
	for i:int in 6:
		var length:=.64*w if i%3 else .38*w
		b.box(p+Vector3((length-.74*w)*.5,.007,h*(i-2.5)*.111),Vector3(length,.0016,.0029),Kit.SOLID,NAVY)


static func steam(root:Node3D,p:Vector3,large:=false) -> MeshInstance3D:
	var draw:=MeshInstance3D.new()
	var q:=QuadMesh.new()
	q.size=Vector2(.48,.68) if large else Vector2(.264,.393)
	var material:=ShaderMaterial.new()
	material.shader=preload("res://world/brod/steam.gdshader")
	q.material=material
	draw.mesh=q
	draw.position=p+Vector3.UP*q.size.y*.47
	draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(draw)
	return draw

