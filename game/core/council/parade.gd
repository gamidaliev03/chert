extends RefCounted

const K := preload("res://core/council/kit.gd")
const Crest := preload("res://core/council/crest.gd")
const B := K.B
const SPOKES := 14
var rim: Node3D
var gondolas: Array[Node3D] = []


func wheel(parent: Node3D, paint: Material, at: Vector3, scale := 1., yaw := .0) -> void:
	var park := K.node(parent,at)
	park.rotation.y = yaw
	park.scale = Vector3.ONE*scale
	var base := B.new()
	var center := Vector3.UP*9.637
	for s: float in [-1.,1.]:
		for v: float in [-1.,1.]:
			base.beam(Vector3(4.6*s,.0,v*2.803),center+Vector3.BACK*(.837*v),.4,K.PAPER,.0,B.METAL)
			base.beam(Vector3(.0,6.05,v*1.54),Vector3(s*2.57,4.1,v*1.96),.245,K.RED,.0,B.METAL)
	base.rod(center+Vector3.FORWARD*1.47,center+Vector3.BACK*1.47,.912,K.GOLD,B.METAL,16)
	K.star(base,center+Vector3.BACK*1.54,.756,K.RED,.0)
	base.finish(park,paint)
	rim = K.node(park,center)
	var bars := B.new()
	for radius: float in [7.664,8.201]:
		K.arc(bars,Vector3.ZERO,Vector2.ONE*radius,.137,K.PAPER,.0,TAU,SPOKES*2)
	for i in SPOKES:
		var a := TAU*i/SPOKES
		var p := Vector3(sin(a),cos(a),.0)*8.09
		bars.beam(Vector3.ZERO,p,.117,K.GOLD,.0,B.METAL)
		var small := Vector3(sin(a+.224),cos(a+.224),.0)
		bars.beam(p,small*7.591,.076,K.RED)
		bars.beam(p,small*6.751,.047,K.PAPER)
		bars.oval(small*8.175,Vector3.ONE*.179,K.LIGHT,B.BULB,7)
		var cabin := K.node(rim,p)
		var holder := B.new()
		var shade: Color = K.PALETTE[(i*3+1)%K.PALETTE.size()]
		holder.box(Vector3.DOWN*1.062,Vector3(1.232,.64,.971),B.METAL,shade)
		holder.box(Vector3.DOWN*.71,Vector3(1.299,.083,1.03),B.METAL,K.LIGHT)
		holder.rod(Vector3.DOWN*.215,Vector3.UP*.06,.847,shade,B.METAL,6,.12)
		for s: float in [-1.,1.]:
			holder.beam(Vector3(.45*s,-.84,.33),Vector3(.45*s,-.14,.33),.067,K.PAPER)
		holder.finish(cabin,paint)
		gondolas.append(cabin)
	bars.finish(rim,paint)


func turn(t: float) -> void:
	var theta := t*.091
	rim.rotation.z = theta
	for i in gondolas.size():
		gondolas[i].rotation.z = -theta+.056*sin(t*1.333+i*.61)


static func booth(b: B, at: Vector3, side: float, index: int) -> void:
	b.frame(at,side*PI*.5)
	var hue: Color = K.PALETTE[index%K.PALETTE.size()]
	b.box(Vector3(.0,.442,.0),Vector3(3.87,.884,1.61),B.TIMBER,K.WOOD)
	b.box(Vector3(.0,.482,.793),Vector3(3.698,.741,.079),B.CLOTH,hue)
	b.box(Vector3(.0,.93,.0),Vector3(4.023,.093,1.847),B.TIMBER,K.CREAM)
	for s: float in [-1.,1.]:
		for m: float in [-1.,1.]:
			b.box(Vector3(s*1.871,1.731,m*.711),Vector3(.087,1.57,.087),B.METAL,K.INK)
	for i in 10:
		var x := -1.871+i*.416
		var color: Color = hue if i%2==0 else K.WHITE
		for m: float in [-1.,1.]:
			b.beam(Vector3(x,3.128,.0),Vector3(x,2.554,m*1.228),.418,color,.072,B.CLOTH)
		b.box(Vector3(x,2.449,1.229),Vector3(.416,.266,.058),B.CLOTH,color)
		if i%2==0:
			b.oval(Vector3(x,2.227,1.177),Vector3(.076,.133,.08),K.LIGHT,B.BULB,5)
	for i in 3:
		var p := Vector3(-1.21+1.21*i,1.086,.33)
		b.box(p,Vector3(1.081,.216,.897),B.TIMBER,K.CREAM)
		var shade: Color = [K.RED,K.LIME,K.AMBER][(i+index)%3]
		for k in 6:
			b.oval(p+Vector3(-.336+.32*(k%3),.167,.22 if k%2 else -.18),Vector3(.157,.147,.151),shade,B.SOLID,5)
	b.frame(Vector3.ZERO)


static func ring_roll(parent: Node3D, paint: Material, index: int) -> Node3D:
	var pastry := K.node(parent)
	var b := B.new()
	K.arc(b,Vector3.ZERO,Vector2.ONE*.498,.337,K.GILT,.0,TAU,18,B.SOLID)
	K.arc(b,Vector3.BACK*.081,Vector2.ONE*.496,.327,K.AMBER,.0,TAU,22,B.SOLID)
	K.arc(b,Vector3.BACK*.172,Vector2.ONE*.489,.185,K.ROSE if index%2 else K.PAPER,.0,TAU,19,B.SOLID)
	for i in 24:
		var a := TAU*i/24.
		var p := Vector3(sin(a)*(.478+cos(i)*.053),cos(a)*(.478+cos(i)*.05),.273)
		b.beam(p,p+Vector3(.061*sin(i),.065*cos(i),.0),.034,K.PALETTE[i%K.PALETTE.size()])
	b.finish(pastry,paint)
	return pastry


static func passages(parent: Node3D, paint: Material, z: float, office := false) -> Node3D:
	var endpoint := K.node(parent,Vector3(.0,.0,z))
	var b := B.new()
	for side: float in [-1.,1.]:
		var color: Color = K.GOLD if side>0. else K.MINT
		var fill: Color = K.RUBY if side>0. else K.TEAL
		var middle := Vector3(side*2.327,.0,.0)
		b.box(middle+Vector3(.0,.014,.0),Vector3(4.384,.024,4.439),B.CLOTH,fill)
		for s: float in [-1.,1.]:
			var foot := middle+Vector3(s*2.123,.0,.0)
			b.rod(foot,foot+Vector3.UP*3.322,.119,fill,B.METAL,8)
			b.box(foot+Vector3.UP*.273,Vector3(.323,.552,.321),B.METAL,color)
			for j in 4:
				b.oval(foot+Vector3.UP*(1.15+j*.498),Vector3(.17,.141,.166),color,B.BULB,7)
		var banner := middle+Vector3.UP*3.382
		b.box(banner,Vector3(4.342,.911,.233),B.METAL,fill)
		var label := "К СЕБЕ" if side>.0 else "К ЛЮДЯМ"
		if office:
			label = "МОЙ БРОД" if side>.0 else "ОБЩИЙ БРОД"
		b.sign_text(endpoint,banner+Vector3(.0,.0,.155),label,.315 if office else .364,K.PAPER)
		var at := banner+Vector3.UP*.978
		b.rod(at,at+Vector3.BACK*.128,.726,K.INK,B.METAL,16)
		b.rod(at,at+Vector3.BACK*.183,.641,color,B.BULB,16)
		Crest.icon(b,"envelope" if side>.0 else "home",at+Vector3.BACK*.249,.586,K.INK,color)
		for s: float in [-1.,1.]:
			b.box(middle+Vector3(s*1.873,.044,.0),Vector3(.091,.026,3.68),B.CLOTH,color)
	b.finish(endpoint,paint)
	return endpoint

