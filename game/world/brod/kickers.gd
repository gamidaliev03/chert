extends RefCounted

# Lane centre, southern base, length, rise and painted edge. The same vertices
# define the steel riding surface and the collision shape. The curve steepens
# towards the launch edge, so the wheel's last supported travel gives the lift.
const Kit := preload("res://world/brod/urban_mesh.gd")
const INK := Color("#153c4e")
const STRIPE := Color("#fff3bd")
const LANES := [
	[52.,191.70,4.0,.80,Color("#ff693d")],
	[60.,191.70,4.15,1.36,Color("#ffbd32")],
	[68.,197.25,3.5,1.05,Color("#32dfbb")],
	[68.,182.98,3.70,1.25,Color("#32dfbb")],
]
const HALF := 1.86

static func build(_parent:Node3D, b:Kit) -> void:
	for lane:Array in LANES:
		_ramp(b,lane[0],lane[1],lane[2],lane[3],lane[4])
	b.frame(Vector3.ZERO)


static func _point(length:float,rise:float,t:float) -> Vector3:
	return Vector3(.0,.022+rise*(t*.42+t*t*.58),-length*t)


static func _ramp(b:Kit,x:float,z:float,length:float,rise:float,colour:Color) -> void:
	b.frame(Vector3(x,0,z))
	var layers:=8
	var w:=Vector3.RIGHT*HALF
	for i in layers:
		var p:=_point(length,rise,float(i)/layers)
		var q:=_point(length,rise,float(i+1)/layers)
		var n:Vector3=Vector3.RIGHT.cross(q-p).normalized()
		var uv:=Vector2(HALF,(q-p).length()*.61)
		var skin:=Color("#d89654") if i%2 else Color("#e1a766")
		if i==layers-1:
			skin=colour
		b.quad(p-w,p+w,q+w,q-w,n,Kit.TIMBER,uv,skin,.0,true)
		for side:float in [-1.,1.]:
			var rim:=w*side
			var trim:=Vector3.RIGHT*side*.165
			var a:=p+rim
			var c:=q+rim
			b.quad(a,c,c-Vector3.UP*c.y,a-Vector3.UP*a.y,Vector3.RIGHT*side,Kit.METAL,Vector2.ONE,INK,.0,true)
			var m:=n*.009
			b.quad(a+m,c+m,c+m-trim,a+m-trim,n,Kit.SOLID,Vector2.ONE,colour if i%3 else STRIPE)
			b.rod(a,c,.032,INK,Kit.METAL,6)
			if i in [1,4,6]:
				var inner:=p.lerp(q,.25)+n*.013+Vector3.RIGHT*.94*side
				var centre:=p.lerp(q,.82)+n*.013
				var diff:=(q-p)*.31
				b.quad(inner,inner+diff,centre+diff,centre,n,Kit.SOLID,Vector2.ONE,STRIPE)
	var lip:=_point(length,rise,1.)
	var at:=lip-Vector3.UP*lip.y
	b.quad(lip-w,lip+w,at+w,at-w,Vector3.FORWARD,Kit.METAL,Vector2.ONE,INK,.0,true)
	b.rod(lip-w,lip+w,.04,colour,Kit.METAL,8)
	for i in 13:
		var spot:=at+Vector3((i-6)*.264,.29,-.02)
		b.beam(spot-Vector3(.05,.09,0),spot+Vector3(.05,.09,0),.124,colour,.04)

