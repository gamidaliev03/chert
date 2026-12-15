extends "res://world/north/batch.gd"
## Indexed indoor meshes. A complete room, including trim, shares its
## material; only items with their own motion need a separate draw.
const FELT:=47
const NEON:=48
const RECORD:=49
const GLAZE:=50
const FLOOR:=51
const PAGE:=52
const MIRROR:=53
const IVORY:=Color("#fff6de")
const STRAW:=Color("#ffca60")
const GOLD:=Color("#dea34d")
const CORAL:=Color("#f44848")
const EMBER:=Color("#ff8252")
const GREEN:=Color("#41dcc1")
const SKY:=Color("#83c7ff")
const INDIGO:=Color("#272650")
const PLUM:=Color("#361529")
const BURGUNDY:=Color("#931e3b")
const WALNUT:=Color("#74361f")
const OAK:=Color("#aa5732")
const DARK:=Color("#161523")
const LICORICE:=Color("#0c0b13")
const VELVET:=Color("#08384a")
const FONT:=preload("res://ui/fonts/GolosText.ttf")
static var _font:FontVariation
static var _soft:StandardMaterial3D


static func paint() -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("lacquer.gdshader")
	mat.set_shader_parameter("fabrics",preload("res://art/city_detail/surfaces.png"))
	return mat


static func item(host:Node3D,title:String,p:=Vector3.ZERO,yaw:=.0) -> Node3D:
	var thing:=Node3D.new()
	thing.name=title
	host.add_child(thing)
	thing.position=p
	thing.rotation.y=yaw
	return thing


static func text(host:Node3D,p:Vector3,caption:String,height:float,width:float,tint:=IVORY,angle:=Vector3.ZERO,weight:=false) -> Label3D:
	if not _font:
		_font=FontVariation.new()
		_font.base_font=FONT
		_font.variation_opentype={0x77676874:847.}
	var label:=Label3D.new()
	label.font=_font
	label.font_size=72
	label.outline_size=7 if weight else 0
	label.outline_modulate=DARK
	label.modulate=tint
	label.text=caption
	label.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	size_text(label,height,width)
	host.add_child(label)
	label.position=p
	label.rotation=angle
	return label


static func size_text(label:Label3D,height:float,width:float) -> void:
	var extent:=label.font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.font_size).x
	label.pixel_size=minf(height/(.734*label.font_size),width/maxf(1.,extent))


static func shade(host:Node3D,p:Vector3,width:float,depth:float) -> MeshInstance3D:
	if not _soft:
		_soft=StandardMaterial3D.new()
		_soft.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		_soft.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		var color:=Gradient.new()
		color.offsets=PackedFloat32Array([.0,.48,.76,1.])
		color.colors=PackedColorArray([Color(.04,.02,.05,.66),Color(.07,.03,.12,.49),Color(.06,.02,.08,.157),Color(.04,.02,.1,.0)])
		var image:=GradientTexture2D.new()
		image.gradient=color
		image.width=64
		image.height=64
		image.fill=GradientTexture2D.FILL_RADIAL
		image.fill_from=Vector2(.5,.5)
		image.fill_to=Vector2(1.,.5)
		_soft.albedo_texture=image
	return patch(host,p,width,depth,_soft,Vector3(-PI*.5,0.,0.))


static func patch(host:Node3D,p:Vector3,w:float,h:float,mat:Material,angle:=Vector3.ZERO) -> MeshInstance3D:
	var piece:=MeshInstance3D.new()
	var panel:=QuadMesh.new()
	panel.size=Vector2(w,h)
	panel.material=mat
	piece.mesh=panel
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(piece)
	piece.position=p
	piece.rotation=angle
	return piece


static func bloom(host:Node3D,p:Vector3,w:float,h:float,tint:Color,angle:=Vector3.ZERO,streak:=false) -> MeshInstance3D:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("spill.gdshader")
	mat.set_shader_parameter("tint",tint)
	mat.set_shader_parameter("streak",streak)
	return patch(host,p,w,h,mat,angle)


func bake(parent:Node3D,mat:Material,title:String,shadows:=false) -> MeshInstance3D:
	var start:=parent.get_child_count()
	flush_draw(parent,mat,title,shadows)
	return parent.get_child(-1) as MeshInstance3D if start<parent.get_child_count() else null


func disc(p:Vector3,r:float,h:float,tint:Color,kind:=SOLID,sides:=28,top:=-1.) -> void:
	rod(p-Vector3.UP*h*.5,p+Vector3.UP*h*.5,r,tint,kind,sides,top)


func badge(p:Vector3,r:float,h:float,tint:Color,kind:=SOLID,sides:=28) -> void:
	rod(p-Vector3.BACK*h*.5,p+Vector3.BACK*h*.5,r,tint,kind,sides)


func rim(p:Vector3,r:float,breadth:float,tint:Color,kind:=METAL,vertical:=false,parts:=36,arc:=TAU,offset:=.0) -> void:
	for i in parts:
		var a:=offset+arc*i/parts
		var b:=offset+arc*(i+1)/parts
		band(p,a,b,r-breadth*.5,r+breadth*.5,tint,kind,vertical)


func band(p:Vector3,a:float,b:float,inner:float,outer:float,tint:Color,kind:=SOLID,vertical:=false) -> void:
	var n:=Vector3.BACK if vertical else Vector3.UP
	var x:=Vector3(cos(a),sin(a),.0) if vertical else Vector3(sin(a),.0,cos(a))
	var y:=Vector3(cos(b),sin(b),.0) if vertical else Vector3(sin(b),.0,cos(b))
	quad(p+x*inner,p+x*outer,p+y*outer,p+y*inner,n,kind,Vector2.ONE,tint)


func star(p:Vector3,r:float,tint:Color,points:=5,vertical:=true,angle:=.0,kind:=BULB,small:=.45) -> void:
	var n:=Vector3.BACK if vertical else Vector3.UP
	for i in points:
		var a:=i*TAU/points+angle+PI*.5
		var x:=Vector3(cos(a),sin(a),.0) if vertical else Vector3(sin(a),.0,cos(a))
		var l:=x.rotated(n,PI/points)
		var h:=x.rotated(n,-PI/points)
		quad(p,p+l*r*small,p+x*r,p+h*r*small,n,kind,Vector2.ONE,tint)


func outline(p:Vector3,size:Vector2,w:float,d:float,tint:Color,kind:=METAL) -> void:
	for side:float in [-1.,1.]:
		box(p+Vector3.RIGHT*size.x*.5*side,Vector3(w,size.y+w,d),kind,tint)
		box(p+Vector3.UP*size.y*.5*side,Vector3(size.x-w,w,d),kind,tint)


func comfort(p:Vector3,w:float,h:float,d:float,tint:Color) -> void:
	box(p,Vector3(w,h,d),CLOTH,tint)
	for i in ceili(w/.181):
		for j in ceili(h/.183):
			var q:=p+Vector3(-w*.5+.088+i*.181,-h*.5+.082+j*.183,d*.498)
			oval(q,Vector3(.091,.102,.036),tint,CLOTH,8)
			oval(q+Vector3(.0,.0,.034),Vector3(.012,.012,.009),GOLD,METAL,6)


func glass(p:Vector3,juice:=CORAL) -> void:
	disc(p+Vector3.UP*.063,.042,.118,IVORY,GLAZE,16,.052)
	disc(p+Vector3.UP*.126,.048,.01,juice,GLAZE,16)
	for i in 3:
		oval(p+Vector3(.019*cos(i*2.2),.133,.017*sin(i*2.2)),Vector3(.012,.009,.012),SKY,GLAZE)
	rod(p+Vector3(.014,.12,.018),p+Vector3(.059,.218,.034),.004,EMBER)


func bottle(p:Vector3,scale:float,tint:Color,label:=IVORY) -> void:
	var d:=Vector3.UP*scale
	rod(p,p+d*.197,.047*scale,tint,GLAZE,12)
	rod(p+d*.194,p+d*.239,.047*scale,tint,GLAZE,12,.018*scale)
	rod(p+d*.239,p+d*.312,.018*scale,tint,GLAZE,12)
	rod(p+d*.269,p+d*.317,.019*scale,GOLD,METAL,12)
	rod(p+d*.052,p+d*.144,.048*scale,label,SOLID,12)
	rod(p+d*.113,p+d*.134,.049*scale,BURGUNDY,SOLID,12)


func shelf(p:Vector3,w:float,rows:=3) -> void:
	box(p+Vector3.UP*.201*rows,Vector3(w,.402*rows+.08,.22),TIMBER,WALNUT)
	for j in rows:
		var origin_row:=p+Vector3(.0,j*.402,.144)
		box(origin_row,Vector3(w+.055,.048,.234),TIMBER,OAK)
		box(origin_row+Vector3(.0,.0,.119),Vector3(w,.025,.009),METAL,GOLD)
		for i in floori(w/.165):
			var seed_value:=j*11+i*13
			var color:Color=[INDIGO,LAGOON,BURGUNDY,COPPER,VELVET][posmod(seed_value,5)]
			var q:=origin_row+Vector3(.12-w*.5+.165*i,.023,.025)
			bottle(q,.88+.176*sin(seed_value),color,IVORY if (i+j)%3 else STRAW)



## Visible only in tall frames. Keep roof, beams and light in the existing
## static room mesh, with the same material and no extra light passes.
func ceiling(back:float,lining:Color,beam:Color,trim:Color,electric:=false,height:=3.839) -> void:
	var top:=Vector3(.0,height,back)
	var skin:=CLOTH if electric else TIMBER
	var alloy:=METAL if electric else TIMBER
	box(top+Vector3(.0,-.369,.012),Vector3(11.,.886,.104),skin,lining)
	box(top+Vector3(.0,.056,4.461),Vector3(11.,.112,9.),skin,lining)
	box(top+Vector3(.0,-.752,.087),Vector3(10.81,.145,.147),alloy,beam)
	box(top+Vector3(.0,-.733,.17),Vector3(10.27,.034,.021),METAL,trim)
	for i in 6:
		var p:=top+Vector3(.0,-.06,.147+i*1.396)
		box(p,Vector3(11.,.131,.129),alloy,beam)
		if electric:
			box(p-Vector3.UP*.069,Vector3(9.811,.014,.052),NEON,trim if i%2 else SKY)
		else:
			box(p+Vector3(.0,-.038,.072),Vector3(11.,.021,.027),METAL,GOLD)
	for j in range(-3,4):
		box(top+Vector3(j*1.57,-.088,4.451),Vector3(.073,.105,9.),alloy,beam)
	var lamp:=top+Vector3(.0,-.122,3.618)
	disc(lamp,.714,.122,beam,METAL,24)
	disc(lamp-Vector3.UP*.077,.62,.053,trim,NEON if electric else GLAZE,24)
	disc(lamp-Vector3.UP*.127,.544,.073,lining,CLOTH,24)
	disc(lamp-Vector3.UP*.164,.426,.065,IVORY,BULB,24,.389)
	disc(lamp-Vector3.UP*.222,.071,.061,GOLD,METAL,12)
	for j in 12:
		var angle:=j*TAU/12.
		var dot:=lamp+Vector3(.499*cos(angle),-.173,.499*sin(angle))
		disc(dot,.022,.019,trim,BULB,6)

