extends "res://world/towns/batch.gd"

## A single static mesh per room or movable piece. All geometry is in
## metres and local +Z is the front edge of a wall, shelf or appliance.
const Finish := preload("res://world/brod/finishes.gd")
const LOWER := 52
const BOARDS := 53
const CHIPS := 54
const PAPER := 55
const RUG := 56
const GLAZE := 57
const FLOWER := 58
const HIDE := 60
const GLASS := 61
const CHECK := 67
const TEAL := Color("#197c75")
const AQUA := Color("#71b9a5")
const BUTTER := Color("#ffe9ad")
const PARCHMENT := Color("#f7e8c6")
const JAM := Color("#a62826")
const TOMATO := Color("#f54d25")
const OLD := Color("#312638")
const WALNUT := Color("#592e24")
const OAK := Color("#9c4b25")
const GILT := Color("#eaa445")
const STOVE := Color("#48505a")
const COPPER := Color("#ba6738")
const GARDEN := Color("#467a3c")
const SHADE := Color("#371c21")
const BRIGHT := Color("#ffdd81")

var shadows: Array = []


static func paint() -> ShaderMaterial:
	var coat := ShaderMaterial.new()
	coat.shader = preload("res://world/neighbors/interior.gdshader")
	coat.set_shader_parameter("surfaces",Finish.SURFACES)
	coat.set_shader_parameter("fronts",Finish.FRONTS)
	return coat


static func glass() -> ShaderMaterial:
	var coat := ShaderMaterial.new()
	coat.shader = preload("res://world/brod/outlook.gdshader")
	coat.set_shader_parameter("outlook",Finish.VIEW)
	coat.set_shader_parameter("travel",.071)
	coat.set_shader_parameter("width",.498)
	return coat


static func penumbra() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://world/brod/contact.gdshader")
	return mat


func done(host: Node3D,coat: Material,title: String,shadow: Material = null) -> void:
	flush_draw(host,coat,title,false)
	if not shadows.is_empty():
		frame(Vector3.ZERO)
		for record: Array in shadows:
			var q: Vector3 = record[0]
			var right: Vector3 = record[1]
			var up: Vector3 = record[2]
			quad(q-right+up,q+right+up,q+right-up,q-right-up,Vector3.UP,0,Vector2.ONE,SHADE,record[3])
		flush_draw(host,shadow if shadow else penumbra(),title+"Shade",false)
		shadows.clear()
	body.free()


func cast(at: Vector3,wide: float,deep: float,strength := .49) -> void:
	shadows.append([world(at),rotation.x*wide*.5,rotation.z*deep*.5,strength])


func line(at: Vector3,end: Vector3,r: float,tint: Color,tile := METAL) -> void:
	rod(at,end,r,tint,tile,8,-1.,false)


func loop(at: Vector3,right: Vector3,up: Vector3,r: float,tint: Color,tile := METAL,
		steps := 18,start := .0,end := TAU) -> void:
	var prior := at+cos(start)*right+sin(start)*up
	for i in range(1,steps+1):
		var theta := lerpf(start,end,float(i)/steps)
		var next := at+cos(theta)*right+sin(theta)*up
		line(prior,next,r,tint,tile)
		prior = next


func brass(at: Vector3,s := .0225) -> void:
	rod(at-Vector3.BACK*.005,at+Vector3.BACK*.052,s*.66,WALNUT,METAL,6)
	oval(at+Vector3.BACK*.053,Vector3(s,s,s*.79),GILT,METAL,8)


func enamel(p: Vector3,dim: Vector2,tint: Color) -> void:
	var w := dim.x
	var h := dim.y
	box(p,Vector3(w,h,.043),METAL,tint.darkened(.398))
	box(p+Vector3.BACK*.022,Vector3(w-.017,h-.017,.015),METAL,PARCHMENT)
	box(p+Vector3.BACK*.035,Vector3(w-.047,h-.046,.014),METAL,tint)
	for s: int in [-1,1]:
		rod(p+Vector3(.419*w*s,.0,.04),p+Vector3(.419*w*s,.0,.049),.012,GILT,METAL,6)


func runner(p: Vector3,w: float,d: float,c: Color,fringe := true) -> void:
	var a := Vector3.RIGHT*w*.5
	var b := Vector3.BACK*d*.5
	box(p-Vector3.UP*.009,Vector3(w,.014,d),CLOTH,c.darkened(.37))
	quad(p-a+b,p+a+b,p+a-b,p-a-b,Vector3.UP,RUG,Vector2.ONE,c)
	if fringe:
		for sign_: int in [-1,1]:
			for i in 25:
				var t := w*((i+.5)/25.-.5)
				var v := p+Vector3(t,-.004,(d*.5+.034)*sign_)
				box(v,Vector3(w*.023,.007,.082),CLOTH,BUTTER.darkened(.087*(i%3)))


func flowerpot(p: Vector3,tint: Color,petals: Color,scale := 1.) -> void:
	var radius := .127*scale
	var soil := p+Vector3.UP*.197*scale
	rod(p,soil,radius*.69,tint,SOLID,10,radius)
	rod(soil-Vector3.UP*.05*scale,soil,radius*1.08,tint.lightened(.13),SOLID,10)
	rod(soil,soil+Vector3.UP*.007,radius*.94,SHADE,SOLID,10)
	for j in 7:
		var theta := j*2.394
		var arm := Vector3(cos(theta),.0,sin(theta))*scale
		var q := soil+arm*(.12+.024*sin(j*3.))+Vector3.UP*scale*(.076+.047*cos(j))
		line(soil,q,.008*scale,GARDEN,SOLID)
		oval(q,Vector3(.089,.056,.087)*scale,GARDEN.lightened(.091*(j%4)),FOLIAGE)
	for j in 3:
		var q := soil+Vector3((j-1)*.089,.288+.081*sin(j*2.38),.041*cos(j))*scale
		line(soil,q,.009*scale,GARDEN)
		for k in 5:
			var a := k*TAU/5.
			var f := q+Vector3(cos(a),sin(a),.21)*scale*.034
			oval(f,Vector3(.031,.035,.028)*scale,petals.lightened(.1*(k%3)),BLOOM)
		oval(q+Vector3.BACK*.034*scale,Vector3.ONE*.021*scale,GILT,BLOOM)


func cord(p: Vector3,tint: Color,scale := 1.) -> void:
	rod(p,p-Vector3.UP*.051,.079,STOVE,METAL)
	var hub := p-Vector3.UP*.418*scale
	line(p,hub,.012,OLD)
	rod(hub+Vector3.UP*.075,hub,.042,GILT,METAL)
	rod(hub,hub-Vector3.UP*.202*scale,.107*scale,tint,CLOTH,14,.295*scale,false)
	var rim := hub-Vector3.UP*.20*scale
	rod(rim,rim-Vector3.UP*.024,.301*scale,tint.lightened(.347),CLOTH,14)
	for k in 14:
		var dir := Vector3(cos(k*TAU/14.),.0,sin(k*TAU/14.))
		beam(hub+dir*.109*scale,rim+dir*.296*scale,.012,tint.darkened(.168))
	oval(rim-Vector3.UP*.021,Vector3(.069,.078,.069)*scale,BUTTER,BULB,8)


func window(host: Node3D,glass_mat: Material,p: Vector3,w: float,h: float,
		pane := PARCHMENT,trim := OAK,curtains := false) -> void:
	# A recessed sash, a transom, catches and two panes of real parallax
	# outlook rather than a flat painted square on the back wall.
	box(p,Vector3(w+.21,h+.19,.14),TIMBER,trim.darkened(.38))
	box(p+Vector3.BACK*.064,Vector3(w+.135,h+.142,.09),TIMBER,pane)
	box(p+Vector3.BACK*.116,Vector3(w+.013,h+.014,.053),TIMBER,STOVE)
	var glass := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2(w,h)
	plane.material = glass_mat
	glass.mesh = plane
	glass.name = "CourtyardView"
	glass.transform = Transform3D(rotation,world(p+Vector3.BACK*.149))
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(glass)
	for side: int in [-1,1]:
		box(p+Vector3(.5*w*side,.0,.163),Vector3(.053,h+.053,.112),TIMBER,pane)
		box(p+Vector3(.0,.5*h*side,.163),Vector3(w+.053,.051,.112),TIMBER,pane)
	box(p+Vector3(-w*.098,.0,.163),Vector3(.087,h,.092),TIMBER,pane)
	box(p+Vector3(.0,h*.183,.165),Vector3(w,.071,.092),TIMBER,pane)
	box(p+Vector3(.157*w,-h*.159,.161),Vector3(.034,h*.64,.087),TIMBER,pane)
	brass(p+Vector3(-w*.098,-h*.122,.219))
	var sill := p+Vector3(.0,-h*.5-.039,.157)
	box(sill,Vector3(w+.326,.097,.544),TIMBER,trim)
	box(sill+Vector3.UP*.061,Vector3(w+.318,.038,.539),TIMBER,pane)
	if curtains:
		var rail := p+Vector3(.0,.5*h+.17,.323)
		line(rail-Vector3.RIGHT*(w*.5+.32),rail+Vector3.RIGHT*(w*.5+.32),.027,trim)
		for s: int in [-1,1]:
			for i in 8:
				var x := s*(w*.5-.205+.0625*i)
				var dy := .04*sin(i*.954)
				var a := rail+Vector3(x,-.022,.045*cos(i*2.57))
				var b := a-Vector3.UP*(h+.079-dy)
				rod(a,b,.046,CREAM.darkened(.042*(i%3)),CLOTH,6,.073,false)
				rod(b,b-Vector3.UP*.056,.073,trim.darkened(.038*(i%2)),CLOTH,6)


func radiator(p: Vector3,w: float,shade: Color) -> void:
	for y: float in [.082,.508]:
		line(p+Vector3(-w*.543,y,.0),p+Vector3(w*.543,y,.0),.031,COPPER)
	var n := maxi(4,roundi(w/.093))
	for i in n:
		var q := p+Vector3(w*((i+.5)/n-.5),.293,.0)
		box(q,Vector3(w*.719/n,.585,.14),METAL,shade.darkened(.103*(i%2)))
		box(q+Vector3.BACK*.082,Vector3(w*.573/n,.47,.039),METAL,shade.lightened(.15))
		for t: int in [-1,1]:
			box(q+Vector3(.0,.211*t,.021),Vector3(w*.79/n,.047,.167),METAL,shade)


func kettle(p: Vector3,tint: Color,s := 1.) -> void:
	var q := p+Vector3.UP*.104*s
	oval(q,Vector3(.132,.124,.132)*s,tint,METAL,10)
	rod(q+Vector3.UP*.083*s,q+Vector3.UP*.132*s,.092*s,tint.lightened(.08),METAL,10,.048*s)
	oval(q+Vector3.UP*.149*s,Vector3(.042,.031,.043)*s,OLD)
	rod(q+Vector3.RIGHT*.082*s,q+Vector3(.211,.151,.0)*s,.047*s,tint,METAL,8,.022*s)
	loop(q,Vector3.RIGHT*.109*s,Vector3.UP*.248*s,.015*s,OLD,METAL,12,.226,2.977)


func mug(p: Vector3,tint: Color,s := 1.) -> void:
	var high := p+Vector3.UP*.118*s
	rod(p,high,.051*s,tint,METAL,10,.062*s)
	rod(high,high+Vector3.UP*.004,.052*s,WALNUT,SOLID,10)
	loop(p+Vector3(.055,.061,.0)*s,Vector3.RIGHT*.04*s,Vector3.UP*.045*s,
		.009*s,tint,SOLID,9,-1.767,1.767)


func bottle(p: Vector3,s: float,c: Color) -> void:
	var top := p+Vector3.UP*.21*s
	rod(p,top,.057*s,c,GLASS,8,.052*s)
	rod(top,top+Vector3.UP*.069*s,.052*s,c,GLASS,8,.021*s)
	rod(top+Vector3.UP*.061*s,top+Vector3.UP*.129*s,.022*s,c,GLASS,8)
	rod(top+Vector3.UP*.119*s,top+Vector3.UP*.147*s,.025*s,GILT,METAL,8)
	rod(p+Vector3.UP*.068*s,p+Vector3.UP*.147*s,.059*s,CREAM,SOLID,8)


func jam(p: Vector3,s: float,c := JAM) -> void:
	var top := p+Vector3.UP*.156*s
	rod(p,top,.073*s,c,GLASS,10,.067*s)
	rod(top-Vector3.UP*.012*s,top+Vector3.UP*.024*s,.072*s,GILT,METAL,10,.059*s)
	rod(top+Vector3.UP*.024*s,top+Vector3.UP*.044*s,.06*s,CREAM,METAL,10)
	box(p+Vector3(.0,.078,.066)*s,Vector3(.076,.06,.012)*s,CLOTH,PARCHMENT)
	box(p+Vector3(.0,.078,.075)*s,Vector3(.047,.016,.003)*s,SOLID,c)


func book_stack(p: Vector3,n: int,palette: Array) -> void:
	for j in n:
		var v := p+Vector3(.02*cos(j*5.),j*.052+.026,.02*sin(j*3.))
		var tone: Color = palette[j%palette.size()]
		box(v,Vector3(.292,.047,.188),CLOTH,tone)
		box(v+Vector3(.009,.0,.005),Vector3(.273,.028,.195),PAPER,CREAM)


func valves(p: Vector3,high: float,c := COPPER) -> void:
	rod(p,p+Vector3.UP*high,.047,c,METAL,8)
	for t: float in [.159,.478,.835]:
		var slot := p+Vector3.UP*high*t
		rod(slot-Vector3.UP*.034,slot+Vector3.UP*.032,.069,c.lightened(.15),METAL,8)
		box(slot-Vector3.BACK*.082,Vector3(.162,.058,.15),METAL,INK)
	var v := p+Vector3.UP*1.048
	line(v,v+Vector3.BACK*.143,.023,GILT)
	loop(v+Vector3.BACK*.154,Vector3.RIGHT*.108,Vector3.UP*.108,.016,JAM)
	line(v+Vector3(-.106,.0,.154),v+Vector3(.106,.0,.154),.015,JAM)
	line(v+Vector3(.0,-.106,.154),v+Vector3(.0,.106,.154),.015,JAM)

