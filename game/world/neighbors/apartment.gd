extends Node3D

## All floor plans use the same clear walking strip. The use of the room
## changes the surrounding furniture, the interaction and the soundscape.
const Plan := preload("res://core/neighbors/plan.gd")
const Kit := preload("res://world/neighbors/kit.gd")
const Items := preload("res://world/neighbors/items.gd")
const TV := preload("res://world/neighbors/television.gd")
const INK := Color("#31293b")
const OAK := Color("#904320")
const CLOVE := Color("#73311f")
const TRIM := Color("#f6c073")
const KHAKI := Color("#88935b")
const PUCE := Color("#a2414b")
const COBALT := Color("#346380")
const BOOKS := [Kit.TEAL,Kit.JAM,KHAKI,TRIM,Kit.OAK,Kit.BUTTER,COBALT,PUCE]
const PAINTS := {
	"jar":[Color("#f1c690"),Color("#9b3924"),Color("#67412a"),Color("#edbb59")],
	"cat":[Color("#b9d4b0"),Color("#38878b"),Color("#784630"),Color("#d66047")],
	"post":[Color("#b2ba9f"),Color("#25566b"),Color("#5f3931"),Color("#b36937")],
	"leak":[Color("#bfd4c1"),Color("#287c85"),Color("#704b31"),Color("#db9323")],
	"disc":[Color("#ce926e"),Color("#8d2f48"),Color("#583626"),Color("#d45e3b")]
}
var index := 0
var seed_id := 0
var kind := ""
var hand := 1
var receiver: Node3D
var object: Node3D
var sunlight: MeshInstance3D
var shelf_light: Node3D
var record: Node3D
var _paint: Color
var _cloth: Color
var _veneer: Color
var _color: Color
var _palette: Dictionary


func build(flat: int,home,palette: Dictionary) -> void:
	_palette = palette
	index = flat
	hand = Plan.side(index)
	seed_id = home.data(flat).seed
	kind = home.data(flat).task
	name = "Inside%d"%index
	# Mirror the entire spatial arrangement for the west wing. Printed
	# lettering on movable objects is kept the right way round below.
	scale.x = float(hand)
	var tones: Array = PAINTS[kind]
	_paint = Color(tones[0]).lightened(.053*(seed_id%3))
	_cloth = Color(tones[1]).lerp(BOOKS[(seed_id/16)%8],.218)
	_veneer = Color(tones[2]).lightened(.022*((seed_id/20)%5))
	_color = tones[3]
	var b := Kit.new()
	_shell(b)
	_window(b)
	_bench(b)
	_cabinet(b,home)
	_counter(b)
	match kind:
		"jar": _pickles(b)
		"leak": _plumbing(b)
		"cat": _basket(b)
		"post": _writing(b)
		"disc": _studio(b)
	b.done(self,palette.coat,"Furnishings",palette.shadow)
	_sun()
	object = Items.make(kind,_palette.coat)
	add_child(object)
	object.position = Vector3(Plan.LEDGE.x,.958,Plan.LEDGE.y-.185)
	if kind=="disc":
		record = object
		object.position.y = 1.112


func _shell(b: Kit) -> void:
	var bg := Kit.BOARDS if kind not in ["leak","jar"] else Kit.CHECK
	b.open_box(Vector3(5.861,-.096,3.527),Vector3(6.095,.184,8.849),
		bg,Color("#bd794c") if bg==Kit.BOARDS else Color("#e2bf89"))
	b.open_box(Vector3(5.817,3.446,3.543),Vector3(6.131,.19,8.945),
		Kit.PLASTER,Kit.PARCHMENT)
	for wall in 2:
		var x := 5.837 if not wall else 8.794
		var z := -.88 if not wall else 3.519
		var w := 6.076 if not wall else 8.901
		b.frame(Vector3(x,.0,z),-PI*.5 if wall else .0)
		b.open_box(Vector3(.0,1.627,-.079),Vector3(w,3.559,.158),Kit.PAPER,_paint)
		b.box(Vector3(.0,3.268,.073),Vector3(w,.183,.161),Kit.TIMBER,Kit.PARCHMENT)
		b.box(Vector3(.0,.119,.059),Vector3(w,.241,.126),Kit.TIMBER,_veneer)
		b.box(Vector3(.0,.229,.058),Vector3(w,.061,.159),Kit.TIMBER,_veneer.lightened(.278))
		if kind in ["jar","leak"]:
			b.panel(.0,.241,.035,w,1.57,Kit.GLAZE,_paint.lightened(.164),1)
			b.box(Vector3(.0,1.811,.029),Vector3(w,.051,.061),Kit.GLAZE,_cloth)
	b.frame(Vector3.ZERO)
	b.cord(Vector3(5.271,3.368,1.827),_cloth,1.12 if kind=="cat" else .916)
	b.runner(Vector3(5.281,.017,2.362),2.869,1.81,_cloth)
	b.cast(Vector3(5.967,.024,-.477),6.76,1.87,.543)
	b.cast(Vector3(8.174,.024,2.961),1.456,5.831,.441)
	b.cast(Vector3(3.721,.026,.031),1.832,1.036,.326)


func _window(b: Kit) -> void:
	var p := Vector3(4.209,1.996,-.748)
	b.window(self,_palette.view,p,1.723,1.712,Kit.PARCHMENT,_veneer,true)
	b.radiator(Vector3(4.249,.224,-.598),1.616,Color("#ebd7b1"))
	b.flowerpot(Vector3(3.654,1.19,-.395),_color,Color("#e53863"),1.161)
	b.flowerpot(Vector3(4.711,1.19,-.359),_cloth,Kit.TOMATO,.864)
	b.valves(Vector3(3.19,.0,-.661),3.358,_veneer)
	if seed_id%2:
		b.mug(Vector3(4.357,1.19,-.381),Kit.TEAL,.957)
	else:
		b.jam(Vector3(4.241,1.19,-.464),1.17,Kit.GARDEN)


func _bench(b: Kit) -> void:
	# Low furniture by the foreground wall stays below the sightline.
	var p := Vector3(4.616,.0,4.594)
	for s: int in [-1,1]:
		for t: int in [-1,1]:
			var leg := p+Vector3(.794*s,.0,.237*t)
			b.rod(leg,leg+Vector3.UP*.335,.053,_veneer,Kit.TIMBER,6,.074)
	b.open_box(p+Vector3.UP*.31,Vector3(1.964,.157,.802),Kit.TIMBER,_veneer)
	b.open_box(p+Vector3.UP*.436,Vector3(1.819,.134,.767),Kit.CLOTH,_cloth)
	for side: int in [-1,1]:
		b.open_box(p+Vector3(.929*side,.438,.0),Vector3(.102,.174,.82),Kit.TIMBER,_veneer)
	b.cast(p+Vector3.UP*.021,2.716,1.297,.654)
	if seed_id%2:
		b.book_stack(p+Vector3(-.32,.519,-.151),3,BOOKS)
	else:
		b.oval(p+Vector3(-.454,.581,.013),Vector3(.326,.111,.26),_color,Kit.FLOWER,8)
	var desk := Vector3(7.996,.0,4.09)
	b.cast(desk+Vector3.UP*.026,1.972,1.813,.705)
	b.open_box(desk+Vector3.UP*.378,Vector3(1.136,.542,1.155),Kit.CLOTH,_cloth.darkened(.133))
	for s: int in [-1,1]:
		b.oval(desk+Vector3(.0,.59,s*.489),Vector3(.498,.171,.136),_cloth,Kit.CLOTH,8)
	b.open_box(desk+Vector3(.486,.825,.0),Vector3(.236,.879,1.084),Kit.FLOWER,_cloth)
	b.oval(desk+Vector3(.251,.793,.071),Vector3(.144,.258,.293),_color,Kit.CLOTH,8)
	b.frame(Vector3(8.741,1.981,3.849),-PI*.5)
	b.enamel(Vector3.ZERO,Vector2(1.363,1.129),_veneer)
	b.panel(.0,-.496,.061,1.26,.991,Kit.RUG,_cloth,1)
	b.frame(Vector3.ZERO)


func _cabinet(b: Kit,home) -> void:
	var pos := Vector3(Plan.TV.x,.0,Plan.TV.y)
	var yaw := -.981
	b.cast(pos+Vector3.UP*.025,1.982,1.89,.692)
	b.frame(pos,yaw)
	for s: int in [-1,1]:
		for z: float in [-.251,.251]:
			b.rod(Vector3(s*.469,.0,z),Vector3(s*.381,.242,z*.861),.038,_veneer,Kit.TIMBER,8,.056)
	b.open_box(Vector3(.0,.441,.0),Vector3(1.066,.485,.588),Kit.TIMBER,_veneer)
	b.open_box(Vector3(.0,.705,.0),Vector3(1.176,.083,.701),Kit.TIMBER,_veneer.lightened(.033))
	for i in 3:
		var q := Vector3(.0,.299+i*.148,.3)
		b.box(q,Vector3(1.016,.132,.046),Kit.TIMBER,_veneer.lightened(.091))
		for s: int in [-1,1]:
			b.brass(q+Vector3(s*.329,.0,.032),.018)
	var obj: Dictionary = home.receiver(index)
	if not obj.is_empty():
		receiver = TV.make(obj.model,obj.condition)
		add_child(receiver)
		receiver.position = pos+Vector3.UP*.754
		receiver.rotation.y = yaw
		receiver.scale.x = float(hand)
	else:
		b.book_stack(Vector3(-.156,.747,.0),3,BOOKS)
		b.flowerpot(Vector3(.219,.752,.0),Kit.TEAL,Kit.BUTTER,.924)
	b.frame(Vector3.ZERO)
	b.frame(Vector3(8.72,2.381,1.849),-PI*.5)
	b.enamel(Vector3.ZERO,Vector2(1.441,.877),_veneer)
	var art := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = preload("res://art/canon_sky/evening_valley.jpg") if seed_id%2 else preload("res://art/canon_sky/ranges_and_bay.jpg")
	var quad := QuadMesh.new()
	quad.size = Vector2(1.278,.756)
	quad.material = mat
	art.mesh = quad
	art.transform = Transform3D(b.rotation,b.world(Vector3(.0,.0,.056)))
	add_child(art)
	b.frame(Vector3.ZERO)


func _counter(b: Kit) -> void:
	var p := Vector3(6.351,.0,-.369)
	b.open_box(p+Vector3.UP*.488,Vector3(2.593,.835,.747),Kit.TIMBER,_veneer)
	b.open_box(p+Vector3.UP*.916,Vector3(2.743,.086,.817),Kit.TIMBER,
		_veneer.lightened(.15) if kind in ["disc","post"] else Kit.PARCHMENT)
	for i in 4:
		var door := p+Vector3((i-1.5)*.626,.503,.401)
		var col := _cloth if kind in ["jar","leak"] else _veneer
		b.box(door,Vector3(.607,.717,.061),Kit.TIMBER,col.lightened(.094))
		b.box(door+Vector3.BACK*.031,Vector3(.502,.579,.033),Kit.TIMBER,col)
		b.brass(door+Vector3((1 if i%2==0 else -1)*.208,.244,.055))
	b.cast(p+Vector3.UP*.031,3.137,1.764,.562)
	# Fridge or tall bookcase in the rear corner.
	var case_ := Vector3(8.155,.0,-.223)
	if kind in ["jar","leak","cat"]:
		b.open_box(case_+Vector3.UP*1.083,Vector3(.895,2.144,1.057),Kit.METAL,
			Kit.PARCHMENT.darkened(.202))
		for box_: Array in [[.774,1.473],[1.832,.589]]:
			var q := case_+Vector3(.0,box_[0],.569)
			b.box(q,Vector3(.874,box_[1],.111),Kit.METAL,Kit.PARCHMENT)
			b.rod(q+Vector3(-.346,-.168,.118),q+Vector3(-.346,.164,.118),
				.023,Kit.STOVE,Kit.METAL,8)
		for i in 5:
			var mag := case_+Vector3(.128+.097*sin(i*3.74),.883+.166*i,.633)
			b.box(mag,Vector3(.17,.116,.022),Kit.METAL,BOOKS[(i+seed_id)%8])
			b.box(mag+Vector3.BACK*.019,Vector3(.092,.058,.013),Kit.CLOTH,Kit.CREAM)
		b.flowerpot(case_+Vector3(.0,2.162,.0),_cloth,_color,1.293)
	else:
		_shelves(b,case_+Vector3(.0,.0,-.031))
	b.cast(case_+Vector3.UP*.021,1.465,1.864,.567)


func _shelves(b: Kit,p: Vector3) -> void:
	b.box(p+Vector3(.0,1.327,-.344),Vector3(1.074,2.647,.178),Kit.TIMBER,_veneer.darkened(.38))
	for s: int in [-1,1]:
		b.box(p+Vector3(.493*s,1.327,.0),Vector3(.074,2.647,.818),Kit.TIMBER,_veneer)
	for k in 6:
		var shelf := p+Vector3.UP*(.184+.464*k)
		b.open_box(shelf,Vector3(.969,.061,.804),Kit.TIMBER,_veneer)
		if k==5:
			b.book_stack(shelf+Vector3(.0,.042,.0),3,BOOKS)
			continue
		for i in 6:
			var h := .212+.179*absf(cos(i*k+seed_id%21))
			var q := shelf+Vector3((i-2.5)*.139,.034+h*.5,.08)
			b.box(q,Vector3(.117,h,.47),Kit.CLOTH,BOOKS[(seed_id+k*11+i)%8])
			b.box(q+Vector3(.0,h*.19,.24),Vector3(.08,h*.184,.017),Kit.PAPER,Kit.CREAM)


func _plumbing(b: Kit) -> void:
	for s: int in [-1,1]:
		b.valves(Vector3(6.29+s*1.179,.96,-.361),2.428,Kit.COPPER)
	for y: float in [2.772,2.983]:
		b.rod(Vector3(5.04,y,-.187),Vector3(7.588,y,-.187),.058,Kit.COPPER,Kit.METAL)
	for i in 3:
		var tap := Vector3(6.04+(i-1)*.962,2.791,-.183)
		b.rod(tap,tap+Vector3.BACK*.942,.049,Kit.COPPER,Kit.METAL)
		b.rod(tap+Vector3.BACK*.937,tap+Vector3(.0,-.153,.937),.065,
			[Kit.JAM,Kit.TEAL,Kit.GILT][i],Kit.METAL)
	b.box(Vector3(6.226,.965,-.349),Vector3(1.041,.031,.563),Kit.METAL,Kit.STOVE)
	b.loop(Vector3(6.446,1.014,-.663),Vector3.RIGHT*.119,Vector3.UP*.322,.023,
		Kit.STOVE,Kit.METAL,12,.0,PI)
	b.bottle(Vector3(5.292,.968,-.314),1.47,Kit.TEAL)
	b.mug(Vector3(7.124,.963,-.396),_color,1.357)


func _pickles(b: Kit) -> void:
	for k in 2:
		var p := Vector3(6.41,1.819+.507*k,-.582)
		b.open_box(p,Vector3(2.421,.061,.532),Kit.TIMBER,_veneer)
		for i in 8:
			var q := p+Vector3((i-3.5)*.279,.032,.063*sin(i*2.67))
			var tint: Color = [Kit.JAM,Kit.GARDEN,Kit.GILT][(i+seed_id+k)%3]
			b.jam(q,1.105+.553*absf(sin(k+i*2.31)),tint)
	b.kettle(Vector3(5.509,.959,-.34),_cloth,1.709)
	b.mug(Vector3(5.831,.96,-.204),Kit.PARCHMENT,1.178)
	b.bottle(Vector3(7.425,.963,-.57),1.576,Kit.GARDEN)
	for i in 3:
		b.oval(Vector3(7.19+i*.104,1.038,.0-.405*i*.5),Vector3(.084,.069,.093),Kit.TOMATO)


func _basket(b: Kit) -> void:
	var p := Vector3(Plan.MAT.x,.05,Plan.MAT.y)
	b.cast(p-Vector3.UP*.02,1.524,1.238,.509)
	b.oval(p,Vector3(.558,.104,.387),_cloth,Kit.CLOTH,10)
	for j in 3:
		b.loop(p+Vector3.UP*(.025+.047*j),Vector3.RIGHT*.518,Vector3.BACK*.354,
			.033,_color.darkened(.086*j),Kit.TIMBER,16)
	b.oval(p+Vector3.UP*.047,Vector3(.471,.116,.328),Kit.BUTTER,Kit.FLOWER,8)
	for k in 3:
		var shelf := Vector3(5.536+.746*k,1.779+.46*posmod(2*k+1,3),-.609)
		b.open_box(shelf,Vector3(.748,.074,.611),Kit.TIMBER,_veneer)
		b.flowerpot(shelf+Vector3.UP*.05,_cloth,_color,1.052)
	b.book_stack(Vector3(5.624,.963,-.396),4,BOOKS)
	b.mug(Vector3(7.037,.966,-.31),_cloth,1.487)
	b.bottle(Vector3(7.339,.965,-.548),1.21,Kit.TEAL)


func _writing(b: Kit) -> void:
	b.enamel(Vector3(6.544,2.132,-.799),Vector2(1.923,1.227),_veneer)
	for i in 6:
		var at := Vector3(5.983+(i%3)*.572,2.382-.467*(i/3),-.713)
		b.box(at,Vector3(.394,.376,.018),Kit.PAPER,Kit.PARCHMENT)
		for k in 5:
			b.box(at+Vector3(.0,.095-k*.054,.015),Vector3(.28-.027*(k%3),.017,.012),
				Kit.CLOTH,Kit.JAM if k==0 else Kit.STOVE)
		b.oval(at+Vector3(.0,.157,.021),Vector3.ONE*.026,Kit.TOMATO)
	b.book_stack(Vector3(7.124,.966,-.36),5,BOOKS)
	b.mug(Vector3(7.477,.96,-.295),_color,1.205)
	var at := Vector3(5.473,.961,-.416)
	b.rod(at,at+Vector3.UP*.056,.182,_veneer,Kit.TIMBER,12)
	b.line(at,at+Vector3.UP*.49,.032,Kit.GILT)
	b.line(at+Vector3.UP*.49,at+Vector3(.242,.557,.016),.024,Kit.GILT)
	b.oval(at+Vector3(.242,.499,.016),Vector3(.242,.127,.133),Kit.TEAL,Kit.GLASS,10)


func _studio(b: Kit) -> void:
	b.open_box(Vector3(6.384,1.023,-.27),Vector3(1.056,.155,.628),Kit.TIMBER,Kit.OAK)
	b.open_box(Vector3(6.377,1.093,-.254),Vector3(1.076,.035,.636),Kit.METAL,Kit.STOVE)
	b.rod(Vector3(6.706,1.111,-.494),Vector3(6.706,1.158,-.494),.042,Kit.STOVE,Kit.METAL)
	b.beam(Vector3(6.706,1.158,-.494),Vector3(6.549,1.165,-.165),.025,Kit.GILT)
	for s: int in [-1,1]:
		var p := Vector3(6.384+s*.911,1.393,-.369)
		b.open_box(p,Vector3(.543,.91,.517),Kit.TIMBER,_veneer)
		for k in 2:
			var q := p+Vector3(.0,-.19+k*.478,.268)
			var r := .201 if not k else .104
			b.rod(q,q+Vector3.BACK*.026,r,INK,Kit.METAL,16)
			b.rod(q+Vector3.BACK*.026,q+Vector3.BACK*.047,r*.681,Kit.STOVE,Kit.SOLID,14,r*.39)
			b.oval(q+Vector3.BACK*.044,Vector3(r*.397,r*.397,.044),INK,Kit.GLASS,8)
	for i in 3:
		var c := Vector3(5.536+.816*i,2.463,-.797)
		b.enamel(c,Vector2(.721,.728),BOOKS[(i*3+seed_id)%8])
		b.rod(c+Vector3.BACK*.045,c+Vector3.BACK*.068,.271,INK,Kit.GLASS,18)
		b.rod(c+Vector3.BACK*.068,c+Vector3.BACK*.084,.091,_color,Kit.SOLID,12)


func _sun() -> void:
	var b := Kit.new()
	var origin := Vector3(4.344,.025,-.512)
	var x := Vector3.RIGHT*1.022
	var z := Vector3(.906,.0,4.749)
	b.quad(origin-x+z,origin+x+z,origin+x,origin-x,Vector3.UP,0,Vector2.ONE,Color.WHITE)
	b.done(self,_palette.sunlight,"WindowLight")


func pose(run) -> void:
	var carrying: bool = run.cargo!=null and run.cargo.origin==index
	if receiver:
		receiver.visible = not (carrying and run.heavy())
	object.visible = not carrying or kind=="disc" or run.heavy()
	if run.favor and run.flat==index:
		if kind=="leak":
			object.hide()
		if record:
			record.rotation.y -= .05

