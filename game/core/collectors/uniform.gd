extends RefCounted

# Fabric, brass and enamel follow the imported character's own joints.
const B := preload("res://world/brod/urban_mesh.gd")
const INK := Color("#162c40")
const PLUM := Color("#762842")
const BERRY := Color("#a33947")
const GOLD := Color("#f3b955")
const VELVET := Color("#424477")
const PAPER := Color("#ffefd0")
const TEAL := Color("#198079")
const MINT := Color("#79e2bd")
const CHARCOAL := Color("#25252e")
const JADE := Color("#174842")
const TOMATO := Color("#e64c31")
const COATS := [
	"#963f37","#184e65","#c8772c","#3f475d","#76516a","#366b74","#f3d5a8"
]
const HEIGHT := [1.,1.041,.974,1.042,.98,1.02,1.172]
const WIDTH := [1.,.99,.96,1.12,1.025,.954,1.312]
const DEPTH := [1.,1.,1.,1.13,1.02,.973,1.17]


static func add_costume(who, index: int, mat: Material) -> void:
	who.proportions(HEIGHT[index],WIDTH[index],DEPTH[index])
	who.personality("collectors/"+str(index),55 if index==6 else 28+index*2)
	if index==0:
		return
	var dye := {"coat":Color(COATS[index]),"hair":Color("#492d24"),
		"jeans":Color("#38364a") if index%2 else Color("#303d56"),"uniform":false}
	who.batch_street_rig(dye)
	if index==6:
		_director(who,mat)
		return
	var jacket := B.new()
	var chest: Node3D = who._chest
	var deep := -.148 if index in [3,4] else -.128
	var strap := MINT if index%2 else GOLD
	for side: float in [-1.,1.]:
		jacket.beam(Vector3(side*.13,.46,deep*.54),Vector3(.015,.24,deep-.022),.023,strap,.015)
	var badge := Vector3(.021,.174,deep-.025)
	jacket.box(badge,Vector3(.125,.129,.018),B.METAL,PAPER)
	jacket.box(badge+Vector3(.0,.052,-.014),Vector3(.125,.024,.011),B.SOLID,MINT if index%2 else TOMATO)
	jacket.oval(badge+Vector3(-.029,.0,-.018),Vector3(.022,.026,.01),TEAL,B.SOLID,8)
	for j in 3:
		jacket.box(badge+Vector3(.023,.019-j*.016,-.018),Vector3(.044,.007,.007),B.SOLID,INK)
	if index==3:
		for side: float in [-1.,1.]:
			jacket.beam(Vector3(side*.172,.45,deep*.54),Vector3(side*.136,.015,deep*.85),.041,GOLD,.026)
			jacket.beam(Vector3(side*.152,.28,deep*.78),Vector3(side*.148,.225,deep*.84),.042,PAPER,.022)
	jacket.finish(chest,mat)
	var detail := B.new()
	var head: Node3D = who._head
	if index in [1,4]:
		_glasses(detail,INK,1.)
		if index==1:
			detail.oval(Vector3(.082,.09,-.015),Vector3(.024,.038,.029),INK,B.METAL,10)
			detail.beam(Vector3(.097,.085,-.019),Vector3(.053,.058,-.112),.009,INK)
			detail.oval(Vector3(.052,.058,-.112),Vector3.ONE*.012,CHARCOAL)
	elif index==5:
		detail.oval(Vector3(.0,.183,.0),Vector3(.110,.041,.115),GOLD,B.SOLID,12)
		detail.oval(Vector3(.0,.179,-.106),Vector3(.099,.012,.088),TEAL,B.SOLID,12)
	else:
		detail.rod(Vector3(.0,.207,-.091),Vector3(.0,.207,-.106),.032,TEAL,B.METAL,16)
		detail.beam(Vector3(-.012,.196,-.109),Vector3(.025,.218,-.109),.008,PAPER)
	detail.finish(head,mat)


static func _glasses(b: B, shade: Color, thickness: float) -> void:
	for s: float in [-1.,1.]:
		var center := Vector3(.041*s,.117,-.108)
		for j in 16:
			var a := TAU*j/16.
			var e := a+TAU/16.
			var circle := Vector3(.038,.032,.0)
			b.beam(center+circle*Vector3(cos(a),sin(a),.0),
				center+circle*Vector3(cos(e),sin(e),.0),.006*thickness,shade)
		b.beam(center+Vector3(.037*s,.0,.0),Vector3(.094*s,.12,.012),.0056,shade)
	b.beam(Vector3(-.008,.126,-.117),Vector3(.008,.126,-.117),.006,shade)


static func _seam(radius: Vector3, at: Vector3, a: float, b: float) -> Vector3:
	return at+Vector3(sin(a)*cos(b),sin(b),-cos(a)*cos(b))*radius


static func _director(who, mat: Material) -> void:
	var coat := B.new()
	var origin := Vector3(.0,.156,-.046)
	var radii := Vector3(.324,.341,.279)
	var around := 40
	var rows := 20
	for j in rows:
		var low := -PI*.5+PI*float(j)/rows
		var high := low+PI/rows
		for i in around:
			var a := -PI+TAU*i/around
			var e := a+TAU/around
			var p := _seam(radii,origin,a,low)
			var q := _seam(radii,origin,e,low)
			var r := _seam(radii,origin,e,high)
			var s := _seam(radii,origin,a,high)
			var normal := ((p+q+r+s)*.25-origin)/(radii*radii)
			var shade := PLUM.lightened(.042) if i%2 else PLUM
			if j<=2:
				shade = INK
			if j>=10 and absf(a+.095)<.228*(j-9):
				shade = PAPER
			coat.quad(p,q,r,s,normal.normalized(),B.SOLID,Vector2.ONE,shade)
	# The watch and chain hug the curved waistcoat instead of floating
	# over the belly or cutting through it when he leans back.
	for i in 6:
		var anchor := _seam(radii,origin,0.,-.575+i*.227)
		coat.oval(anchor,Vector3(.017,.017,.014),GOLD,B.METAL,10)
	for side: float in [-1.,1.]:
		for j in 10:
			var alpha := j/10.
			var a := _seam(radii*1.008,origin,side*(.032+.78*alpha),.422+.654*alpha)
			var e := _seam(radii*1.008,origin,side*(.032+.78*(alpha+.1)),.422+.654*(alpha+.1))
			coat.beam(a,e,.038,BERRY,.022)
	var watch := _seam(radii*1.028,origin,.81,-.072)
	for i in 18:
		var f := i/17.
		var w := _seam(radii*1.031,origin,.81*f,.03-.25*sin(f*PI))
		coat.oval(w,Vector3(.011,.007,.01),GOLD,B.METAL,8)
	var outward := (watch-origin).normalized()
	coat.rod(watch,watch+outward*.024,.052,GOLD,B.METAL,16)
	coat.rod(watch+outward*.024,watch+outward*.027,.039,PAPER,B.SOLID,16)
	coat.beam(watch+outward*.028,watch+outward*.03+Vector3.UP*.029,.007,CHARCOAL)
	coat.beam(watch+outward*.028,watch+outward*.03+Vector3(.018,.011,.017),.006,CHARCOAL)
	var tie := Vector3(.0,.435,-.228)
	coat.rod(Vector3(.0,.442,-.019),Vector3(.0,.506,-.025),.113,PAPER,B.SOLID,18,.082)
	coat.oval(Vector3(.0,.349,.0),Vector3(.297,.118,.151),PLUM,B.SOLID,16)
	for side: float in [-1.,1.]:
		coat.rod(tie,tie+Vector3(.102*side,.018,.013),.026,TEAL,B.SOLID,8,.058)
	coat.oval(tie,Vector3.ONE*.038,MINT,B.SOLID,10)
	coat.finish(who._chest,mat)
	for i in 2:
		var s := -1. if i==0 else 1.
		var elbow: Node3D = who._elbows[i]
		var shoulder: Node3D = who._arms[i]
		shoulder.position.x = .278*s
		who._legs[i].position.x = .131*s
		var b := B.new()
		b.rod(Vector3.ZERO,elbow.position,.097,PAPER,B.SOLID,14,.077)
		b.oval(Vector3.ZERO,Vector3(.096,.083,.091),PAPER,B.SOLID,12)
		b.rod(elbow.position*.73,elbow.position*.79,.086,BERRY,B.SOLID,12)
		b.finish(shoulder,mat)
		b = B.new()
		b.oval(Vector3.ZERO,Vector3(.077,.063,.081),PAPER,B.SOLID,12)
		b.rod(Vector3.ZERO,Vector3(.015*s,-.209,-.016),.077,PAPER,B.SOLID,12,.06)
		b.rod(Vector3(.013*s,-.19,-.012),Vector3(.015*s,-.218,-.017),.066,TEAL,B.METAL,12)
		b.oval(Vector3(.013*s,-.2,-.08),Vector3.ONE*.017,GOLD,B.METAL,10)
		b.finish(elbow,mat)
	var detail := B.new()
	_glasses(detail,GOLD,1.34)
	# The green accountant's visor, waxed moustache and pencil are his
	# personal uniform. The player never has the same cap or silhouette.
	detail.rod(Vector3(.0,.172,.0),Vector3(.0,.204,.0),.113,JADE,B.SOLID,20,.111)
	detail.oval(Vector3(.0,.171,-.112),Vector3(.119,.013,.102),TEAL,B.METAL,18)
	detail.oval(Vector3(.0,.186,-.119),Vector3(.026,.028,.016),GOLD,B.METAL,12)
	for s: float in [-1.,1.]:
		detail.oval(Vector3(s*.032,.077,-.111),Vector3(.038,.014,.012),CHARCOAL,B.SOLID,12)
		detail.beam(Vector3(.055*s,.075,-.105),Vector3(.078*s,.087,-.10),.013,CHARCOAL)
	detail.rod(Vector3(.099,.134,-.087),Vector3(.096,.153,.106),.008,GOLD,B.SOLID,8)
	detail.finish(who._head,mat)
	who._head.scale *= Vector3(1.12,1.13,1.13)
