extends Node3D

# A single coloured mesh for each gate, including the striped cardboard.
const MINT := Color("#31e6be")
const HIGH := Color("#f75629")
const LOW := Color("#187cf1")
const LEMON := Color("#ffc72a")
const INK := Color("#133235")
const PAPER := Color("#fff2c9")
const GLINT := Color("#fff79a")
const FONT := preload("res://ui/fonts/GolosText.ttf")
var shape := SurfaceTool.new()
var sign_board: Label3D
var disc: Node3D
var side := .0
var what := ""
var spin := 0.0
var tearing := false
var pieces: Array[Dictionary] = []
var board: MeshInstance3D
var motor := false
var color := MINT
var elapsed := 0.0


func setup(kind:String,car:bool,direction:int) -> void:
	what=kind
	motor=car
	color = {"J":HIGH,"H":HIGH,"K":MINT,"B":LEMON,"L":LOW,"F":LEMON,"S":MINT}.get(what,MINT)
	side = 2.25 if motor else 1.31
	rotation.y = PI if direction==1 else .0
	var full:=kind in ["S","F","B","K"]
	var h:=3.42 if motor else (4.32 if kind=="H" else (2.90 if full else 1.96))
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s:float in [-1.,1.]:
		var x:=side*s
		_box(Vector3(x,.067,0),Vector3(.37,.11,.48),INK)
		_box(Vector3(x,.146,0),Vector3(.25,.10,.32),color)
		_box(Vector3(x,h*.5,0),Vector3(.058,h,.065),INK)
		_box(Vector3(x,h*.5,.035),Vector3(.032,h,.025),PAPER)
		_box(Vector3(x,h-.05,0),Vector3(.13,.13,.12),color)
		_box(Vector3(x+s*.112,h-.34,0),Vector3(.245,.34,.034),color)
		_box(Vector3(x+s*.09,h-.28,.025),Vector3(.194,.046,.029),PAPER)
		_box(Vector3(x+s*.06,h-.39,.025),Vector3(.143,.046,.029),PAPER)
	if full:
		var caption:= "ФИНИШ" if what=="F" else ("32  км/ч" if what=="B" else "СТАРТ")
		if what=="K":
			caption="ОБОРОТ"
		_box(Vector3(0,h-.14,0),Vector3(side*2,.36,.13),INK)
		_box(Vector3(0,h+.06,0),Vector3(side*2+.17,.07,.18),color)
		sign_board=_label(self,caption,Vector3(0,h-.127,.089),.0059 if motor else .0049)
		sign_board.modulate=color
		for i in 6:
			for j in 2:
				var x:=side*(1.0 if i<3 else -1.0)
				_box(Vector3(x-signf(x)*(.11+.16*(i%3)),h-.054-j*.156,.084),Vector3(.149,.146,.022),PAPER if (i+j)%2==0 else INK)
	elif kind=="H":
		_box(Vector3(0,.93,0),Vector3(side*2,.15,.09),HIGH)
		for n in 16:
			_box(Vector3((n-7.5)*.165,.93,.048),Vector3(.079,.154,.013),PAPER)
		for n in 28:
			var a:=TAU*n/28.
			_box(Vector3(sin(a)*1.23,2.37+cos(a)*1.33,.0),Vector3.ONE*.14,GLINT if n%2 else color)
	elif kind in ["J","L"]:
		var y := .285 if kind=="J" else 1.39
		var depth:=.44 if kind=="J" else .17
		_box(Vector3(0,y,0),Vector3(side*2,.41,depth),color)
		for i in 14:
			var x:float=-1.17+i*.18
			if absf(x)<.52:
				continue
			_box(Vector3(x,y,depth*.5+.02),Vector3(.096,.31,.02),GLINT if kind=="J" else PAPER)
		_box(Vector3(0,y,depth*.5+.02),Vector3(1.07,.35,.04),INK)
		sign_board=_label(self,"ПРОБЕЛ" if kind=="J" else "C",Vector3(0,y,depth*.5+.047),.0047 if kind=="J" else .006)
	for i in 11:
		_box(Vector3((i-5)*side*.179,.023,0),Vector3(side*.135,.02,.115),PAPER if i%2==0 else color)
	board=MeshInstance3D.new()
	board.mesh=_bake()
	add_child(board)
	board.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if what in ["o","L","J","H"]:
		_coin()


func _label(parent:Node3D,caption:String,at:Vector3,px:float) -> Label3D:
	var label:=Label3D.new()
	parent.add_child(label)
	label.font=FONT
	label.text=caption
	label.font_size=43
	label.outline_size=4
	label.outline_modulate=INK
	label.modulate=PAPER
	label.pixel_size=px
	label.position=at
	label.double_sided=true
	return label


func _coin() -> void:
	disc=Node3D.new()
	add_child(disc)
	var radius:=.283 if motor else .21
	for i in 3:
		var coin:=MeshInstance3D.new()
		var body:=CylinderMesh.new()
		body.height=[.052,.072,.089][i]
		body.top_radius=radius-i*.022
		body.bottom_radius=body.top_radius
		body.radial_segments=20
		body.rings=0
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=[Color("#d3600c"),GLINT,LEMON][i]
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		coin.mesh=body
		coin.material_override=mat
		coin.rotation.x=PI*.5
		coin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		disc.add_child(coin)
	for z:float in [-.049,.049]:
		var logo:=_label(disc,"₽",Vector3(0,.0,z),.0073 if motor else .0065)
		logo.rotation.y=0 if z>0 else PI
		logo.modulate=INK
		logo.outline_size=0


func _bake() -> ArrayMesh:
	shape.generate_normals()
	var mesh:=shape.commit()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0,mat)
	return mesh


func _box(at:Vector3,dims:Vector3,tint:Color) -> void:
	var h:=dims*.5
	for face in [
		[Vector3(h.x,0,0),Vector3(0,h.y,0),Vector3(0,0,h.z)],
		[Vector3(0,0,h.z),Vector3(h.x,0,0),Vector3(0,h.y,0)],
		[Vector3(0,h.y,0),Vector3(0,0,h.z),Vector3(h.x,0,0)]]:
		var x:Vector3=face[0]
		var y:Vector3=face[1]
		var z:Vector3=face[2]
		for s:float in [1.,-1.]:
			var middle:=at+z*s
			shape.set_color(tint if z.z>0 else tint.darkened(.16 if z.y>0 else .31))
			for corner:Vector3 in [x+y,-x+y,x-y,-x+y,-x-y,x-y]:
				shape.add_vertex(middle+corner)


func split() -> void:
	tearing=true
	elapsed=.0
	board.hide()
	if sign_board: sign_board.hide()
	if disc: disc.hide()
	for i in 10:
		var panel:=MeshInstance3D.new()
		var piece:=BoxMesh.new()
		piece.size=Vector3(side*.198,.28,.089)
		panel.mesh=piece
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=color if i%2==0 else PAPER
		panel.material_override=mat
		panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(panel)
		panel.position=Vector3((i-4.5)*side*.20,1.3 if what=="L" else .29,0)
		pieces.append({"node":panel,"v":Vector3(panel.position.x*1.4,randf_range(1.5,4.),randf_range(-4.5,-1.8)),"r":Vector3(randf_range(-6.,6.),float(i),randf_range(-6.,6.))})


func animate(delta:float) -> void:
	elapsed+=delta
	if tearing:
		for p:Dictionary in pieces:
			var part:Node3D=p.node
			var v:Vector3=p.v
			v.y-=delta*14.0
			part.position+=v*delta
			if part.position.y<.08:
				part.position.y=.08
				v.y=absf(v.y)*.31
				v.x*=.53
				v.z*=.53
			p.v=v
			part.rotation+=Vector3(p.r)*delta
			part.scale=Vector3.ONE*(1.-smoothstep(.48,.96,elapsed))
		if elapsed>.96:
			queue_free()
		return
	if disc:
		spin=fmod(spin+delta*3.1,TAU)
		disc.rotation.y=spin
		disc.position.y=(2.51 if what=="H" else (1.48 if what=="J" else .60 if what=="L" else 1.06))+.071*sin(spin*1.7)

