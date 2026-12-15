extends RefCounted
## Sides and diagonals only. Two crossing lanes and the public entrance
## are reserved for walkers, including the bidirectional neighbourhood route.
const B := preload("res://world/brod/urban_mesh.gd")
const INK := Color("#193e43")
const STEEL := Color("#35716e")
const PATINA := Color("#17736b")
const SUN := Color("#ffcb61")
const BRASS := Color("#d49035")
const IVORY := Color("#ffe9c6")
const GLASS := Color("#fff1cb")
const OAK := Color("#90422a")
const TERRACOTTA := Color("#a94a36")
const LEAF := Color("#406841")
const OLIVE := Color("#879d39")
const FLOWERS := [Color("#ee5239"),Color("#ffb52f"),Color("#e25a8b"),Color("#fff2cf")]
const PLANTERS := [Vector3(10.49,.0,2.41),Vector3(10.49,.0,-2.41),Vector3(2.55,.0,-10.61)]
const POSTS := Vector3(5.165,.0,8.98)
const BENCHES := Vector3(7.06,.0,7.48)
const GATE := Vector3(2.61,.0,10.91)
var lanterns: Array[Vector3] = []


func build(host: Node3D, b: B, title: String) -> void:
	for x: float in [-1.,1.]:
		for z: float in [-1.,1.]:
			var quarter := Vector3(x,1.,z)
			_bench(b,BENCHES*quarter)
			_light(b,POSTS*quarter)
		for i in PLANTERS.size():
			var spot: Vector3 = PLANTERS[i]*Vector3(x,1.,1.)
			var order := i if x>.0 else i+3
			_tree(b,spot,order)
	_gate(host,b,title)
	_tracks(b)
	b.frame(Vector3.ZERO)


func _barrel(b: B, top: float, r: float, label: String) -> void:
	var hull := CylinderShape3D.new()
	hull.radius = r
	hull.height = top
	var shape := CollisionShape3D.new()
	shape.shape = hull
	shape.name = label
	shape.transform = Transform3D(b.rotation,b.world(Vector3.UP*top*.5))
	b.body.add_child(shape)


func _bench(b: B, at: Vector3) -> void:
	# Angled cast-iron feet, seat and sloped back have separate clearances.
	b.frame(at,atan2(-at.x,-at.z))
	for s: float in [-1.,1.]:
		var root := Vector3.RIGHT*.877*s
		for side: float in [-1.,1.]:
			var heel := root+Vector3.BACK*.187*side
			b.box(heel+Vector3.UP*.025,Vector3(.141,.05,.149),B.METAL,INK)
			b.beam(heel+Vector3.UP*.04,root+Vector3(.0,.442,.118*side),.078,INK,.077,B.METAL)
		b.beam(root+Vector3(.0,.416,-.218),root+Vector3(.0,.414,.268),.086,STEEL,.054,B.METAL)
		b.beam(root+Vector3(.0,.37,-.18),root+Vector3(.0,1.018,-.377),.069,INK,.065,B.METAL)
		b.beam(root+Vector3(.0,.415,.193),root+Vector3(.0,.647,.162),.049,INK,.055,B.METAL)
		b.beam(root+Vector3(.0,.648,.19),root+Vector3(.0,.704,-.258),.079,INK,.064,B.METAL)
		b.beam(root+Vector3(.0,.692,.192),root+Vector3(.0,.741,-.258),.064,BRASS,.045,B.TIMBER)
		b.oval(root+Vector3(.0,.646,.202),Vector3(.041,.052,.035),SUN,B.METAL,6)
		# A separate rail on each side keeps the sitting surface clear.
		b.collider(root+Vector3(.0,.56,-.031),Vector3(.077,.286,.471))
	b.box(Vector3(.0,.31,.0),Vector3(1.76,.084,.072),B.METAL,INK)
	for i in 5:
		var z := (i-2)*.108
		var y := .463+.078*z
		b.box(Vector3(.0,y,z),Vector3(2.21,.063,.097),B.TIMBER,OAK.lightened(.052*(i%3)))
		for s: float in [-1.,1.]:
			b.box(Vector3(.877*s,y+.033,z),Vector3(.026,.004,.026),B.METAL,BRASS)
	for i in 4:
		var y := .563+.124*i
		var z := -.226-i*.035
		b.box(Vector3(.0,y,z),Vector3(2.21,.111,.063),B.TIMBER,OAK.lightened(.027+.04*(i%2)))
		for s: float in [-1.,1.]:
			b.box(Vector3(.877*s,y,z+.032),Vector3(.025,.025,.006),B.METAL,SUN)
	b.collider(Vector3(.0,.241,.0),Vector3(2.21,.483,.536))
	var yaw := b.rotation
	b.rotation *= Basis(Vector3.RIGHT,-.273)
	var yoke := yaw*Vector3(.0,.744,-.281)
	b.collider(b.rotation.inverse()*yoke,Vector3(2.21,.546,.073))
	b.frame(Vector3.ZERO)


func _light(b: B, at: Vector3) -> void:
	b.frame(at,atan2(-at.x,-at.z))
	b.rod(Vector3.ZERO,Vector3.UP*.123,.214,INK,B.METAL,10,.171)
	b.rod(Vector3.UP*.118,Vector3.UP*.536,.153,STEEL,B.METAL,8,.094,false)
	b.rod(Vector3.UP*.51,Vector3.UP*2.954,.078,INK,B.METAL,8,.049,false)
	for height: float in [.17,.53,2.453,2.841]:
		var r := .156 if height<.5 else .095
		b.rod(Vector3.UP*height,Vector3.UP*(height+.053),r,BRASS,B.METAL,8,r*.89)
	for j in 2:
		var s := j*2.-1.
		var arm := Vector3(.40*s,2.843,.0)
		b.beam(Vector3.UP*2.499,arm,.038,STEEL,.038,B.METAL)
		b.beam(Vector3.UP*2.844,arm,.057,INK,.057,B.METAL)
		b.rod(arm-Vector3.UP*.059,arm+Vector3.UP*.085,.047,INK,B.METAL,8,.101)
		var globe := arm+Vector3.UP*.221
		b.oval(globe,Vector3(.166,.196,.166),GLASS,B.BULB,8)
		b.rod(globe+Vector3.UP*.154,globe+Vector3.UP*.225,.127,INK,B.METAL,8,.035)
		b.rod(globe+Vector3.UP*.223,globe+Vector3.UP*.296,.041,BRASS,B.METAL,6,.008)
	b.oval(Vector3.UP*3.04,Vector3(.073,.142,.073),SUN,B.METAL,6)
	_barrel(b,2.906,.096,"Lamp shaft")
	_barrel(b,.199,.19,"Lamp shoe")
	lanterns.append(at+Vector3.UP*2.83)


func _tree(b: B, at: Vector3, seed_index: int) -> void:
	var seed_angle := float(seed_index)*2.43
	b.frame(at,seed_angle)
	var earthen := TERRACOTTA if seed_index%3 else PATINA
	b.rod(Vector3.ZERO,Vector3.UP*.082,.733,INK,B.PLASTER,14,.741)
	b.rod(Vector3.UP*.075,Vector3.UP*.4,.704,earthen,B.PLASTER,14,.793,false)
	b.rod(Vector3.UP*.392,Vector3.UP*.476,.823,IVORY,B.PLASTER,14,.829)
	b.rod(Vector3.UP*.474,Vector3.UP*.482,.739,Color("#614331"),B.SOLID,14)
	b.rod(Vector3.UP*.136,Vector3.UP*.168,.738,BRASS,B.METAL,14,.74,false)
	_barrel(b,.48,.803,"Ceramic bed")
	_tufts(b,.539,.53,seed_index,12)
	var h := 3.71+.353*sin(seed_angle)
	b.rod(Vector3.UP*.457,Vector3.UP*(h-.97),.158,Color("#674633"),B.TIMBER,8,.104,false)
	_barrel(b,h-.871,.132,"Linden trunk")
	var crown := Color("#58802e").lerp(Color("#217353"),float(seed_index%3)*.333)
	var lean := Vector3(.247*sin(seed_angle),.61+.193*sin(2.*seed_angle),.226*cos(seed_angle))
	b.oval(Vector3.UP*h+lean,Vector3(1.296,1.23,1.21),crown.lightened(.128),B.FOLIAGE,8)
	for k in 5:
		var a := TAU*k*.2
		var out := Vector3(cos(a),.0,sin(a))
		var center := out*(.806+.218*sin(a+seed_angle))+Vector3.UP*(h+.224*sin(2.*a+seed_angle))
		var tint := crown.lightened(.073+.092*cos(a+seed_angle))
		var branch := out*.52+Vector3.UP*(h-.693)
		b.rod(Vector3.UP*(h-1.412),branch,.084,Color("#6d513a"),B.TIMBER,5,.055,false)
		b.rod(branch,center,.059,Color("#6e553e"),B.TIMBER,5,.026,false)
		var canopy := Vector3(.974,.97+.112*sin(a+seed_angle),1.016)
		b.oval(center,canopy,tint,B.FOLIAGE,8)
		for i in 6:
			var d := out.rotated(Vector3.UP,float(i)*.311-.818)
			var ray := (d+Vector3.UP*sin(seed_angle+a+i*1.657)*.634).normalized()
			var leaf := center+ray*canopy*.965
			var wing := d.cross(Vector3.UP)*.118
			var color := tint.lightened(.083+.098*cos(a+i))
			b.quad(leaf-ray*.119,leaf+wing+Vector3.UP*.066,leaf+ray*.161-Vector3.UP*.124,
				leaf-wing,ray*.71+Vector3.UP,B.FOLIAGE,Vector2.ONE,color)


func _tufts(b: B, r: float, h: float, variant: int, count: int) -> void:
	# A ring of calendula and pink geraniums keeps the tree bases visible
	# above walking height. Leaf and petal triangles drop out at distance.
	for k in count:
		var a := k*TAU/count
		var out := Vector3(cos(a),.0,sin(a))
		var side := out.cross(Vector3.UP)
		var p := out*r+Vector3.UP*(h+.023*sin(k+variant))
		var tint := LEAF.lerp(OLIVE,.36+.26*cos(k*2.33))
		b.oval(p,Vector3(.188,.148,.179),tint,B.FOLIAGE,5)
		for i in 3:
			var d := out*(.24+.044*sin(k*2.17))+side*((i-1)*.146)
			var end := p+d+Vector3.UP*(.117-i*.054)
			var mid := p.lerp(end,.61)+Vector3.UP*.145
			b.quad(p,mid-side*.078,end,mid+side*.078,out+Vector3.UP,B.FOLIAGE,Vector2.ONE,tint.lightened(.14))
		var petal: Color = FLOWERS[(variant+floori(k/3.))%FLOWERS.size()]
		b._flower(p+Vector3.UP*(.183+.031*cos(k*1.56)),.116,k*2.17,petal)
		if k%2==0:
			b._flower(p+out*.146+Vector3.UP*.141,.083,k*1.35,IVORY)


func _gate(host: Node3D, b: B, title: String) -> void:
	# The gate spans the south walk. Its legs sit in the urns, behind the
	# route which runs from the courtyard to the corner shop, not on it.
	b.frame(Vector3(.0,.0,GATE.z))
	for x: float in [-1.,1.]:
		b.frame(Vector3(GATE.x*x,.0,GATE.z))
		b.rod(Vector3.ZERO,Vector3.UP*.441,.376,PATINA,B.PLASTER,12,.432)
		b.rod(Vector3.UP*.407,Vector3.UP*.489,.458,IVORY,B.PLASTER,12,.461)
		_tufts(b,.29,.521,3 if x>.0 else 2,8)
		_barrel(b,.485,.455,"Gate planter")
		b.rod(Vector3.UP*.48,Vector3.UP*3.494,.099,INK,B.METAL,8,.084)
		_barrel(b,3.55,.102,"Entrance")
		for y: float in [.73,.866,2.765,3.386]:
			b.rod(Vector3.UP*y,Vector3.UP*(y+.092),.135,BRASS,B.METAL,8,.127)
		b.oval(Vector3.UP*3.597,Vector3(.139,.191,.139),GLASS,B.BULB,8)
		b.rod(Vector3.UP*3.763,Vector3.UP*3.859,.091,SUN,B.METAL,6,.007)
		for z: float in [-1.,1.]:
			var join := Vector3(-.728*x,3.035,.067*z)
			b.beam(Vector3(.0,2.778,.067*z),join,.036,PATINA,.045,B.METAL)
			b.beam(Vector3(.0,3.042,.067*z),join,.047,INK,.072,B.METAL)
		b.string_lights(Vector3(.0,3.335,.0),Vector3((POSTS.x-GATE.x)*x,2.81,POSTS.z-GATE.z),
			.441,8,true)
	b.frame(Vector3(.0,.0,GATE.z))
	b.box(Vector3(.0,3.234,.0),Vector3(3.952,.543,.142),B.METAL,BRASS)
	b.box(Vector3(.0,3.248,.0),Vector3(3.878,.448,.172),B.METAL,INK)
	b.box(Vector3(.0,3.249,.0),Vector3(3.798,.403,.178),B.PLASTER,Color("#146565"))
	b.collider(Vector3(.0,3.251,.0),Vector3(3.96,.576,.176))
	for side: float in [-1.,1.]:
		b.sign_text(host,Vector3(.0,3.206,.093*side),title.to_upper(),.216,GLASS,
			PI if side<.0 else .0)
		for x: float in [-1.,1.]:
			var center := Vector3(x*1.76,3.241,.094*side)
			b.oval(center,Vector3(.066,.066,.025),SUN,B.METAL,6)
	var middle := Vector3.UP*3.436
	var last := Vector3.ZERO
	for k in 17:
		var a := k*PI/16.
		var out := Vector3(cos(a),sin(a),.0)
		var v := middle+out*.636
		if k:
			b.beam(last,v,.048,BRASS,.054,B.METAL)
			b.beam(middle+out*.217,middle+out*(.522 if k%2 else .62),.031,SUN,.034,B.METAL)
		last = v
	b.oval(middle+Vector3.UP*.053,Vector3(.298,.297,.102),Color("#c57c39"),B.BULB,10)


func _tracks(b: B) -> void:
	# brod.129 is restoring three old tiles and promised not to erase the
	# paw prints. Snap each of them to a real radial course in the paving.
	for turn in range(10,13):
		var ring := 12.
		var phase := (turn+.5)*TAU/60.
		var point := Vector3(cos(phase),.0,sin(phase))*((ring+.5)*.4)
		b.frame(point,phase+.164*sin(turn*3.1))
		var stain := Color("#783f2a")
		b.oval(Vector3(.0,.004,.02),Vector3(.067,.002,.048),stain,B.SOLID,7)
		for toe in 4:
			var p := Vector3((toe-1.5)*.046,.004,-.052+.026*absf(toe-1.5))
			b.oval(p,Vector3(.017,.002,.027),stain,B.SOLID,6)

