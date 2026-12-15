extends RefCounted

# Set dressing shared across the fair, the old courtyard and the final
# meeting. Vertices use Brod's existing fabric, brick and plaster atlas.
const B := preload("res://world/brod/urban_mesh.gd")
const Paint := preload("res://world/brod/finishes.gd")
const INK := Color("#173143")
const MID := Color("#35617a")
const SKY := Color("#6cb6cf")
const RED := Color("#c63235")
const RUBY := Color("#832838")
const PLUM := Color("#5d2541")
const ROSE := Color("#ef6468")
const AMBER := Color("#ef962d")
const GOLD := Color("#ffc44a")
const GILT := Color("#b66920")
const LIGHT := Color("#fff09c")
const PAPER := Color("#fff1d1")
const CREAM := Color("#edc99e")
const WHITE := Color("#fff9e6")
const WOOD := Color("#955841")
const BRICK := Color("#b75943")
const WALL := Color("#ebbda0")
const BLUE := Color("#42628e")
const TEAL := Color("#197e79")
const MINT := Color("#5ae3bd")
const DARK := Color("#24383c")
const LEAF := Color("#427747")
const LIME := Color("#9dbb51")
const GRASS := Color("#649f60")
const GREEN := Color("#32593e")
const PALETTE := [TEAL,RED,GOLD,MINT,ROSE,SKY,AMBER]
const AREAS := [Color("#6e958b"),Color("#c9836c"),Color("#b9986d"),Color("#a57369")]


static func node(parent: Node3D, at := Vector3.ZERO, title := "") -> Node3D:
	var holder := Node3D.new()
	if not title.is_empty():
		holder.name = title
	parent.add_child(holder)
	holder.position = at
	return holder


static func material(color: Color, dark := false) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	if not dark:
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return paint


static func flooring(parent: Node3D, center: Vector3, size: Vector2, color: Color, surface: int) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = size
	var set_floor := MeshInstance3D.new()
	set_floor.position = center
	set_floor.mesh = mesh
	set_floor.material_override = Paint.surface(color,surface,.67)
	set_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(set_floor)
	return set_floor


static func label(parent: Node3D, text: String, at: Vector3, scale: float, color := PAPER, yaw := .0, depth := 0) -> Label3D:
	var plate := B.new()
	var word := plate.sign_text(parent,at,text,scale,color,yaw,depth)
	plate.body.free()
	return word


static func arc(b: B, center: Vector3, radius: Vector2, width: float, tint: Color, start := .0, end := TAU, segments := 24, surface := B.METAL) -> void:
	var last := center+Vector3(cos(start)*radius.x,sin(start)*radius.y,.0)
	for i in range(1,segments+1):
		var theta := lerpf(start,end,float(i)/segments)
		var next := center+Vector3(cos(theta)*radius.x,sin(theta)*radius.y,.0)
		b.beam(last,next,width,tint,.0,surface)
		last = next


static func ring(b: B, center: Vector3, width: float, depth: float, rim: float, tint: Color, segments := 24, surface := B.METAL) -> void:
	var last := center+Vector3.RIGHT*width
	for i in range(1,segments+1):
		var angle := TAU*i/segments
		var next := center+Vector3(cos(angle)*width,.0,sin(angle)*depth)
		b.beam(last,next,rim,tint,.0,surface)
		last = next


static func star(b: B, origin: Vector3, r: float, color: Color, yaw := -PI*.5) -> void:
	for j in 5:
		var angle := yaw+j*TAU/5.
		var v := Vector3(sin(angle),cos(angle),.0)
		b.rod(origin+v*r*.13,origin+v*r,r*.382,color,B.METAL,5,r*.034)
	b.oval(origin,Vector3(.4,.4,.22)*r,color,B.METAL,8)


static func pennants(b: B, start: Vector3, end: Vector3, sag: float, amount: int, height := .44) -> void:
	var base := start
	var d := end-start
	for i in range(1,amount+1):
		var t := float(i)/amount
		var next := start+d*t+Vector3.DOWN*sag*sin(PI*t)
		var mid := base.lerp(next,.5)+Vector3(.04*cos(1.2*i),-height*(.87+.16*sin(i)),.08*sin(i*2.57))
		b.beam(base,next,.024,CREAM)
		var l := base.lerp(next,.1)
		var r := base.lerp(next,.9)
		var tint: Color = PALETTE[i%PALETTE.size()]
		var n := ((mid-l).cross(r-l)).normalized()
		b.quad(l,r,mid,mid,n,B.CLOTH,Vector2.ONE,tint)
		b.quad(l,r,mid,mid,-n,B.CLOTH,Vector2.ONE,tint)
		if i%3==0:
			b.oval(base,Vector3(.052,.085,.052),PAPER,B.BULB,5)
		base = next


static func tree(b: B, at: Vector3, height: float, poplar := false, kind := 0) -> void:
	var stem := at+Vector3.UP*height*.565
	b.rod(at,stem,.124,WOOD,B.TIMBER,7,.062)
	for i in (6 if poplar else 7):
		var theta := float(i)*2.39996+kind
		var d := height*(.061 if poplar else .18)
		var y := height*(.338+.076*i if poplar else .586+i*.041)
		var tip := at+Vector3(cos(theta)*d,y,sin(theta)*d)
		var tint: Color = [LEAF,GREEN,GRASS,LIME][mini(3,i/2)]
		var width := .079 if poplar else .21
		b.rod(at+Vector3.UP*(y-height*.229),tip,.051,WOOD,B.TIMBER,5,.033)
		b.oval(tip,Vector3(width,.197,width)*height,tint,B.FOLIAGE,6)
	if poplar:
		b.oval(at+Vector3.UP*height*.844,Vector3(.069,.182,.059)*height,GRASS,B.FOLIAGE,7)


static func pier(b: B, at: Vector3, height: float, tone := CREAM, thick := .32) -> void:
	b.rod(at,at+Vector3.UP*height,thick,tone,B.PLASTER,14,thick*.883)
	for y: float in [.072,.238,height-.064,height-.227]:
		b.rod(at+Vector3.UP*(y-.059),at+Vector3.UP*(y+.059),thick*1.248,CREAM if y==.238 else tone,B.PLASTER,12)
	for i in 6:
		var angle := i*TAU/6.
		var side := Vector3(sin(angle),.0,cos(angle))*thick
		b.beam(at+side+Vector3.UP*.24,at+side*.913+Vector3.UP*(height-.243),.047,tone.lightened(.116))
	b.box(at+Vector3.UP*.082,Vector3(thick*2.86,.161,thick*2.86),B.PLASTER,INK)
	b.box(at+Vector3.UP*(height-.043),Vector3(thick*2.88,.146,thick*2.88),B.PLASTER,PAPER)


static func clock_face(b: B, p: Vector3, r: float, minute: float) -> void:
	b.rod(p,p+Vector3.BACK*.12,r,INK,B.METAL,28)
	b.rod(p+Vector3.BACK*.121,p+Vector3.BACK*.127,r*.94,PAPER,B.PLASTER,28)
	arc(b,p+Vector3.BACK*.136,Vector2.ONE*r*.928,.068,GOLD)
	for i in 12:
		var v := Vector3(sin(i*PI/6.),cos(i*PI/6.),.0)
		var at := p+Vector3.BACK*.136
		b.beam(at+v*r*.78,at+v*r*.875,.036,INK)
	var center := p+Vector3.BACK*.154
	b.beam(center,center+Vector3(sin(minute),cos(minute),.0)*r*.773,.036,INK)
	b.beam(center,center+Vector3(-.72,-.61,.0)*r*.584,.052,RUBY)
	b.oval(center,Vector3.ONE*(r*.067),GOLD,B.METAL,7)


static func home(b: B, point: Vector3, yaw: float, floors: int, tint: Color, lit := false) -> void:
	b.frame(point,yaw)
	var height := 2.733*floors+.76
	b.box(Vector3(.0,height*.5,-1.96),Vector3(7.84,height,3.92),B.PLASTER,tint)
	b.box(Vector3(.0,.23,.032),Vector3(7.92,.53,.163),B.BRICK,BRICK)
	for f in floors:
		var y := .71+f*2.733
		b.box(Vector3(.0,y-.197,.043),Vector3(7.944,.136,.206),B.PLASTER,CREAM)
		for i in 4:
			var x := -2.96+i*1.974
			var window := f==0 and i==1
			b.box(Vector3(x,y+.84,.064),Vector3(1.29,1.882,.147),B.PLASTER,CREAM)
			b.panel(x,y+.012,.144,1.094,1.648,B.FLAT,PAPER,1,1. if lit and (i+f)%3!=1 else .0)
			b.box(Vector3(x,y+.75,.174),Vector3(.034,1.44,.043),B.TIMBER,WOOD)
			b.box(Vector3(x,y+.014,.242),Vector3(1.30,.074,.286),B.PLASTER,CREAM)
			if i%2==0 and f>0 and f%2==1:
				b.box(Vector3(x,y+.019,.392),Vector3(1.66,.126,.73),B.PLASTER,PAPER)
				b.box(Vector3(x,y+.793,.719),Vector3(1.71,.052,.066),B.METAL,INK)
				for j in 9:
					b.box(Vector3(x-.78+j*.192,y+.392,.719),Vector3(.028,.789,.027),B.METAL,INK)
			if window:
				b.box(Vector3(x,1.09,.342),Vector3(1.16,2.212,.11),B.TIMBER,WOOD)
				b.box(Vector3(x,1.497,.421),Vector3(.9,.764,.078),B.FLAT,PAPER)
	b.box(Vector3(.0,height-.071,.0),Vector3(8.1,.246,.578),B.PLASTER,CREAM)
	b.box(Vector3(.0,height+.061,-1.77),Vector3(8.22,.27,4.51),B.METAL,RUBY)
	b.box(Vector3(1.7,height+.53,-.649),Vector3(.589,.938,.64),B.BRICK,BRICK)
	b.box(Vector3(1.7,height+1.026,-.649),Vector3(.766,.121,.77),B.METAL,INK)
	b.frame(Vector3.ZERO)


static func town_hall(b: B, root: Node3D, z: float, night := false) -> void:
	var body := Vector3(.0,.0,z)
	b.box(body+Vector3(.0,4.61,-1.838),Vector3(19.83,9.65,4.868),B.PLASTER,WALL)
	for i in 3:
		b.box(body+Vector3(.0,.137+i*.23,1.36-i*.37),Vector3(17.72-i*.44,.219,3.19-i*.31),B.PLASTER,CREAM)
	for i in range(-4,5):
		var x := float(i)*2.04
		for f in 2:
			b.box(body+Vector3(x,2.238+f*3.38,.618),Vector3(1.514,2.914,.291),B.PLASTER,CREAM)
			b.panel(x,1.016+f*3.38,z+.782,1.192,2.42,B.FLAT,PAPER,1,1. if night else .0)
	for x: float in [-7.23,-5.17,-3.11,-1.06,1.06,3.11,5.17,7.23]:
		pier(b,body+Vector3(x,.697,1.813),6.317,PAPER,.318)
	b.box(body+Vector3(.0,7.291,1.21),Vector3(16.382,.614,2.632),B.PLASTER,CREAM)
	b.box(body+Vector3(.0,7.981,1.21),Vector3(16.42,.926,2.72),B.PLASTER,TEAL)
	b.sign_text(root,body+Vector3(.0,7.942,2.635),"С О Л Н Е Ч Н Ы Й     Б Р О Д",.439,LIGHT)
	b.box(body+Vector3(.0,8.95,.024),Vector3(18.66,.38,4.61),B.METAL,RED)
	b.box(body+Vector3(.0,10.837,.39),Vector3(3.736,3.48,2.991),B.PLASTER,PAPER)
	clock_face(b,body+Vector3(.0,10.879,1.952),1.29,1.63)
	b.rod(body+Vector3(.0,12.61,.39),body+Vector3(.0,14.1,.39),2.719,TEAL,B.METAL,4,.144)
	b.rod(body+Vector3(.0,13.75,.39),body+Vector3(.0,15.45,.39),.046,AMBER,B.METAL,8)
	b.box(body+Vector3(.727,15.11,.39),Vector3(1.43,.71,.046),B.CLOTH,RED)
	b.box(body+Vector3(.727,14.887,.412),Vector3(1.43,.221,.067),B.CLOTH,GOLD)


static func label_post(b: B, root: Node3D, at: Vector3, title: String, color: Color, width := 2.127) -> void:
	for side: float in [-1.,1.]:
		b.box(at+Vector3(side*width*.39,.697,.0),Vector3(.069,1.42,.076),B.METAL,INK)
	b.box(at+Vector3.UP*1.38,Vector3(width,.661,.122),B.METAL,color)
	b.box(at+Vector3(.0,1.071,.012),Vector3(width,.067,.144),B.METAL,AMBER)
	b.sign_text(root,at+Vector3(.0,1.39,.083),title,.251,PAPER)


static func balloon(parent: Node3D, paint: Material, color: Color) -> Node3D:
	var item := node(parent)
	var b := B.new()
	b.oval(Vector3.ZERO,Vector3(.305,.387,.302),color,B.METAL,10)
	b.oval(Vector3(-.111,.167,.235),Vector3(.056,.093,.021),PAPER,B.SOLID,7)
	b.rod(Vector3.DOWN*.372,Vector3.DOWN*.429,.016,color,B.CLOTH,6,.076)
	b.beam(Vector3(.0,-.398,.0),Vector3(.0,-1.94,.0),.009,CREAM)
	b.finish(item,paint)
	return item


static func key(b: B, at: Vector3, r: float, color := GOLD) -> void:
	var h := at+Vector3(0.,r*.29,.0)
	arc(b,h,Vector2(.323,.317)*r,.116*r,color)
	b.beam(at+Vector3.DOWN*.037*r,at+Vector3.DOWN*.794*r,.154*r,color,.0,B.METAL)
	for i in 2:
		var notch := at+Vector3.DOWN*(.47+i*.262)*r
		b.beam(notch,notch+Vector3.RIGHT*(.221+i*.064)*r,.138*r,color,.0,B.METAL)


static func seal(b: B, at: Vector3, color: Color, radius := .221) -> void:
	var height := radius*1.94
	b.rod(at,at+Vector3.UP*height*.213,radius,RED,B.CLOTH,16)
	b.rod(at+Vector3.UP*height*.217,at+Vector3.UP*height*.372,radius,color,B.METAL,16)
	b.rod(at+Vector3.UP*height*.372,at+Vector3.UP*height*.898,radius*.46,WOOD,B.TIMBER,12,radius*.291)
	b.oval(at+Vector3.UP*height,Vector3(.64,.49,.64)*radius,color,B.METAL,10)
