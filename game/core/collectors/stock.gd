extends RefCounted

const B := preload("res://world/brod/urban_mesh.gd")
const Outfit := preload("res://core/collectors/uniform.gd")
const INK := Outfit.INK
const GOLD := Outfit.GOLD
const PAPER := Outfit.PAPER
const TEAL := Outfit.TEAL
const MINT := Outfit.MINT
const RED := Outfit.TOMATO
const BLACK := Outfit.CHARCOAL
const GREEN := Color("#4d754e")
const WOOD := Color("#98613b")
const HIDE := Color("#954027")
const CLAY := Color("#db9254")
const STEEL := Color("#95acb9")
const CORAL := Color("#fb7842")
const ICE := Color("#77b3db")


static func node(parent: Node3D, pos := Vector3.ZERO) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	pivot.position = pos
	return pivot


static func percent(b: B, where: Vector3, scale: float, col: Color, bg: Color) -> void:
	for sign_side: float in [-1.,1.]:
		var pivot := where + Vector3(-.183*sign_side,.206*sign_side,.0)*scale
		b.rod(pivot,pivot+Vector3.BACK*.051*scale,.154*scale,col,B.SOLID,16)
		b.rod(pivot+Vector3.BACK*.051*scale,pivot+Vector3.BACK*.059*scale,.063*scale,bg,B.SOLID,14)
	b.beam(where+Vector3(-.257,-.346,.036)*scale,where+Vector3(.257,.346,.036)*scale,.094*scale,col)


static func carton(b: B, foot: Vector3, size := Vector3(.786,.61,.54), shade := CLAY) -> void:
	var centre := foot + Vector3.UP*size.y*.5
	b.box(centre,size,B.TIMBER,shade)
	b.box(centre,Vector3(size.x*.21,size.y+.009,size.z+.013),B.SOLID,shade.lightened(.35))
	b.box(centre+Vector3.UP*size.y*.504,Vector3(size.x+.009,.013,size.z*.16),B.SOLID,shade.lightened(.28))
	var face := centre+Vector3(size.x*.29,.0,size.z*.511)
	b.box(face,Vector3(size.x*.252,size.y*.29,.017),B.SOLID,PAPER)
	for i in 5:
		var y := face+Vector3(size.x*(.086-.044*i),.0,.011)
		b.box(y,Vector3(.006+.004*posmod(i,3),size.y*.197,.009),B.SOLID,BLACK)
	for i in 2:
		var p := centre+Vector3((- .37+.117*i)*size.x,-.02,size.z*.515)
		b.beam(p,p+Vector3.UP*.121,.018,INK)
		b.beam(p+Vector3(-.03,.077,.0),p+Vector3.UP*.121,.017,INK)
		b.beam(p+Vector3(.03,.077,.0),p+Vector3.UP*.121,.017,INK)


static func chair(b: B) -> void:
	for i in 5:
		var a := TAU*i/5.
		var end := Vector3(cos(a)*.354,.103,sin(a)*.354)
		b.beam(Vector3(.0,.156,.0),end,.049,STEEL)
		b.oval(end+Vector3.DOWN*.042,Vector3(.055,.061,.068),BLACK,B.SOLID,8)
	b.rod(Vector3(.0,.096,.0),Vector3(.0,.442,.0),.066,BLACK,B.METAL,10,.053)
	b.rod(Vector3(.0,.232,.0),Vector3(.0,.387,.0),.068,STEEL,B.METAL,10)
	b.oval(Vector3(.0,.47,.0),Vector3(.37,.089,.331),INK,B.SOLID,14)
	b.oval(Vector3(.0,.522,.0),Vector3(.358,.089,.321),TEAL,B.SOLID,14)
	b.beam(Vector3(.0,.398,-.197),Vector3(.0,.917,-.37),.076,BLACK)
	b.oval(Vector3(.0,.824,-.358),Vector3(.353,.361,.099),INK,B.SOLID,16)
	b.oval(Vector3(.0,.837,-.315),Vector3(.339,.332,.094),TEAL,B.SOLID,16)
	for s: float in [-1.,1.]:
		b.beam(Vector3(.289*s,.402,.0),Vector3(.393*s,.766,.0),.049,STEEL)
		b.oval(Vector3(.381*s,.754,.031),Vector3(.067,.045,.204),BLACK,B.SOLID,12)
	percent(b,Vector3(.0,.861,-.214),.481,PAPER,TEAL)


static func cart(b: B) -> void:
	for x: float in [-.365,.365]:
		for z: float in [-.448,.448]:
			var at := Vector3(x,.137,z)
			b.rod(at-Vector3.RIGHT*.051,at+Vector3.RIGHT*.051,.134,BLACK,B.SOLID,14)
			b.rod(at-Vector3.RIGHT*.057,at+Vector3.RIGHT*.057,.074,STEEL,B.METAL,12)
			b.box(at+Vector3.UP*.142,Vector3(.076,.121,.061),B.METAL,STEEL)
		b.rod(Vector3(x,.268,-.483),Vector3(x,1.144,-.618),.032,STEEL)
		b.beam(Vector3(x,.621,-.496),Vector3(x,.621,.474),.038,STEEL)
		b.beam(Vector3(x,.621,.479),Vector3(x,.275,.479),.044,STEEL)
	b.rod(Vector3(-.389,1.145,-.616),Vector3(.389,1.145,-.616),.062,TEAL)
	b.box(Vector3(.0,.31,.0),Vector3(.87,.106,1.18),B.METAL,RED)
	b.box(Vector3(.0,.367,.0),Vector3(.79,.024,1.131),B.METAL,INK)
	carton(b,Vector3(.0,.375,.247),Vector3(.638,.28,.497))
	for i in 5:
		b.box(Vector3(sin(i)*.026,.41+i*.095,-.242),Vector3(.631,.097,.431),B.SOLID,PAPER)
		b.box(Vector3(sin(i)*.026,.463+i*.095,-.242),Vector3(.667,.023,.471),B.SOLID,TEAL if i%2 else ICE)
	for i in 7:
		var tint: Color = [RED,MINT,GOLD,ICE][i%4]
		b.box(Vector3(.10*i-.299,.748,.283),Vector3(.092,.272,.303),B.SOLID,tint)
		b.box(Vector3(.10*i-.299,.801,.438),Vector3(.059,.122,.018),B.SOLID,PAPER)


static func mascot(b: B) -> void:
	b.rod(Vector3(0.,.01,0.),Vector3(0.,.167,0.),.361,INK,B.METAL,16,.304)
	b.rod(Vector3(0.,.171,0.),Vector3(0.,.45,0.),.099,STEEL,B.METAL,12)
	b.oval(Vector3(.0,.791,.0),Vector3(.489,.483,.427),CORAL,B.SOLID,16)
	for side: float in [-1.,1.]:
		b.oval(Vector3(.427*side,.77,.0),Vector3(.165,.14,.136),PAPER,B.SOLID,12)
		b.oval(Vector3(.14*side,1.038,.287),Vector3(.104,.131,.091),PAPER,B.SOLID,10)
		b.oval(Vector3(.14*side,1.025,.368),Vector3(.044,.046,.038),INK,B.SOLID,10)
		b.oval(Vector3(.178*side,.42,.242),Vector3(.162,.112,.173),TEAL,B.SOLID,12)
	b.rod(Vector3(.0,1.209,.0),Vector3(.0,1.309,.0),.271,TEAL,B.METAL,16,.231)
	b.oval(Vector3(.0,1.24,.216),Vector3(.264,.042,.257),MINT,B.SOLID,12)
	percent(b,Vector3(.0,.729,.42),.491,PAPER,CORAL)


static func prop(parent: Node3D, paint: Material, key: String) -> Node3D:
	var out := node(parent)
	out.name = key
	var b := B.new()
	match key:
		"chair": chair(b)
		"cart": cart(b)
		"box": carton(b,Vector3.ZERO)
		"mascot": mascot(b)
	b.finish(out,paint)
	return out


static func satchel(parent: Node3D, mat: Material) -> Node3D:
	# Origin at handgrip. Both faces are detailed, since either can face
	# the lens during the dash from the van to the copier.
	var out := node(parent)
	out.name = "Портфель"
	var b := B.new()
	b.box(Vector3(.0,-.278,.0),Vector3(.588,.389,.171),B.SOLID,HIDE)
	b.box(Vector3(.0,-.19,.0),Vector3(.608,.194,.188),B.SOLID,HIDE.lightened(.08))
	for side: float in [-1.,1.]:
		b.beam(Vector3(.097*side,.0,.0),Vector3(.097*side,-.11,.0),.037,BLACK)
		b.box(Vector3(.104*side,-.081,.0),Vector3(.071,.026,.064),B.METAL,GOLD)
		b.box(Vector3(.209*side,-.275,.0),Vector3(.047,.397,.207),B.SOLID,HIDE.darkened(.45))
		for y: float in [-.447,-.126]:
			b.box(Vector3(.278*side,y,.0),Vector3(.073,.067,.198),B.METAL,GOLD)
	for z: float in [-.107,.107]:
		b.box(Vector3(.0,-.272,z),Vector3(.146,.083,.026),B.METAL,GOLD)
		b.box(Vector3(.0,-.256,z*1.14),Vector3(.065,.047,.026),B.METAL,INK)
		for j in 2:
			b.box(Vector3(.0,-.455+.33*j,z),Vector3(.557,.011,.006),B.METAL,GOLD)
		for side: float in [-1.,1.]:
			b.box(Vector3(.213*side,-.331,z),Vector3(.066,.049,.019),B.METAL,GOLD)
	b.rod(Vector3(-.11,.0,.0),Vector3(.11,.0,.0),.027,HIDE.darkened(.36),B.SOLID,12)
	b.finish(out,mat)
	return out


static func copy(parent: Node3D, paint: Material) -> Node3D:
	var out := node(parent)
	var b := B.new()
	b.box(Vector3(.0,.0,.0),Vector3(.474,.665,.023),B.SOLID,PAPER)
	b.box(Vector3(.0,.0,-.019),Vector3(.502,.704,.024),B.SOLID,GOLD)
	for j in 4:
		b.box(Vector3(-.034,-.233+j*.075,.019),Vector3(.325,.024,.009),B.SOLID,INK)
	b.box(Vector3(.0,.234,.02),Vector3(.392,.079,.015),B.SOLID,TEAL)
	b.rod(Vector3(.128,-.179,.025),Vector3(.128,-.179,.054),.105,RED,B.METAL,16)
	b.beam(Vector3(.066,-.188,.066),Vector3(.117,-.219,.066),.027,PAPER)
	b.beam(Vector3(.101,-.215,.066),Vector3(.17,-.137,.066),.027,PAPER)
	b.finish(out,paint)
	return out
