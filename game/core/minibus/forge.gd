extends "res://world/brod/urban_mesh.gd"

## Cabinetry is built in metres, with local –Z as the forward axis. A single
## draw covers each rigid part. Moving toys never share a mesh with the floor.
const Finish:=preload("res://world/brod/finishes.gd")
const FONT:=preload("res://ui/fonts/GolosText.ttf")
const CONTACT:=preload("res://world/brod/contact.gdshader")
const INK:=Color("#173143")
const CARBON:=Color("#202637")
const RUBBER:=Color("#263842")
const CREAM:=Color("#ffebbb")
const MILK:=Color("#fff2da")
const GOLD:=Color("#ffc646")
const LEMON:=Color("#ffe788")
const BRASS:=Color("#e48935")
const RUSSET:=Color("#9a4c28")
const TANGERINE:=Color("#fa7c43")
const RED:=Color("#c93632")
const PINK:=Color("#f4a5af")
const MULBERRY:=Color("#802c45")
const ICE:=Color("#9bdad8")
const FOAM:=Color("#6ed9c0")
const SEA:=Color("#147778")
const DEPTH:=Color("#0b505b")
const BLUE:=Color("#357eac")
const DENIM:=Color("#315479")
const SPRING:=Color("#68a658")
const MOSS:=Color("#296657")
const ALLOY:=Color("#a6b8b2")
const STEEL:=Color("#557178")
const GRAPE:=Color("#80538b")
const UP:=Vector3.UP
const RIGHT:=Vector3.RIGHT
const Z:=Vector3.BACK
const CARD:=[TANGERINE,SEA,GRAPE,RED,BLUE]
const STEP:=1.067
const X:=.712
const TOP:=.374
const PORTHOLE:=1.174
var _shade:ShaderMaterial


func _init() -> void:
	# These pieces never create collision bodies in the host's World3D.
	body.free()


static func bay(n:float)->float:
	return (2.-n)*STEP


static func node(parent:Node3D,key:String,at:=Vector3.ZERO,yaw:=.0)->Node3D:
	var part:=Node3D.new()
	part.name=key
	part.position=at
	part.rotation.y=yaw
	parent.add_child(part)
	return part


static func plate(parent:Node3D,key:String,caption:String,at:Vector3,yaw:float,height:float,limit:float,
		shade:=INK,outline:=Color.TRANSPARENT) -> Label3D:
	var mark:=Label3D.new()
	mark.name=key
	mark.position=at
	mark.rotation.y=yaw
	mark.font=FONT
	mark.font_size=64
	mark.text=caption
	mark.modulate=shade
	mark.outline_size=3 if outline.a>.001 else 0
	mark.outline_modulate=outline
	mark.pixel_size=minf(height/64.,limit/maxf(1.,FONT.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,64).x))
	mark.double_sided=false
	mark.shaded=false
	mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mark)
	return mark


func bake(parent:Node3D,material:Material,key:String,shadow:=false) -> void:
	flush_draw(parent,material,key,shadow)
	frame(Vector3.ZERO)


func dark(at:Vector3,w:float,d:float,power:=.47)->void:
	var dx:=RIGHT*w*.5
	var dz:=Z*d*.5
	quad(at-dx-dz,at+dx-dz,at+dx+dz,at-dx+dz,UP,SOLID,Vector2.ONE,Color("#271a26"),power)


func shade(parent:Node3D,tag:="Contact")->void:
	if _shade==null:
		_shade=ShaderMaterial.new()
		_shade.shader=CONTACT
	bake(parent,_shade,tag)


func piece(x:float,y:float,z:float,w:float,h:float,d:float,paint:Color,finish:=SOLID)->void:
	box(Vector3(x,y,z),Vector3(w,h,d),finish,paint)


func ball(x:float,y:float,z:float,w:float,h:float,d:float,paint:Color,finish:=SOLID,n:=8)->void:
	oval(Vector3(x,y,z),Vector3(w,h,d),paint,finish,n)


func line(a:Vector3,c:Vector3,r:float,paint:Color,finish:=METAL,edges:=8)->void:
	rod(a,c,r,paint,finish,edges)


func rim(center:Vector3,normal:Vector3,r:float,width:float,paint:Color,finish:=METAL,n:=22)->void:
	var u:=normal.cross(RIGHT if absf(normal.x)<.55 else UP).normalized()
	var v:=u.cross(normal).normalized()
	var old:=center+u*r
	for i in range(1,n+1):
		var angle:=float(i)*TAU/n
		var pos:=center+(u*cos(angle)+v*sin(angle))*r
		rod(old,pos,width,paint,finish,6,-1.,false)
		old=pos


func bevel(at:Vector3,size:Vector3,roundness:float,paint:Color,kind:=SOLID)->void:
	# The corner normals are derived in object space, so piping and board
	# edges remain smooth even when a toy is rotated right up to the camera.
	var half:=size*.5
	var radius:=minf(roundness,minf(half.x,minf(half.y,half.z))*.982)
	var inner:=half-Vector3.ONE*radius
	for k:int in 3:
		var j:=(k+1)%3
		var l:=(k+2)%3
		var xs:=[-half[j],-inner[j],inner[j],half[j]]
		var ys:=[-half[l],-inner[l],inner[l],half[l]]
		for sign_side:float in [-1.,1.]:
			var pts:Array[Vector3]=[]
			var ns:Array[Vector3]=[]
			for ix in 4:
				for iy in 4:
					var p:=Vector3.ZERO
					p[k]=sign_side*half[k]
					p[j]=xs[ix]
					p[l]=ys[iy]
					var q:=p.clamp(-inner,inner)
					var n:=(p-q).normalized()
					pts.append(q+at+n*radius)
					ns.append(n)
			for ix in 3:
				for iy in 3:
					var a:=ix*4+iy
					var row:=[a,a+4,a+5,a+1]
					var first:=vertices.size()
					quad(pts[a],pts[a+4],pts[a+5],pts[a+1],ns[a],kind,Vector2.ONE,paint)
					for e in 4:
						normals[first+e]=rotation*ns[row[e]]


func stitches(start:Vector3,end:Vector3,weight:float,color:Color,n:int)->void:
	for i in n:
		var pos:=float(i)/n
		beam(start.lerp(end,pos),start.lerp(end,pos+.57/n),weight,color,.0,CLOTH)


func daisy(at:Vector3,size:float,paint:Color=CREAM)->void:
	for i in 6:
		var a:=TAU*i/6.
		oval(at+Vector3(sin(a),cos(a),.0)*size*.61,Vector3(.37,.36,.14)*size,paint,SOLID,6)
	oval(at+Z*size*.11,Vector3(.38,.38,.21)*size,GOLD,SOLID,8)
