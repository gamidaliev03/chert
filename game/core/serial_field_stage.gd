extends RefCounted

# An isolated diorama. No camera swaps, movement or collision bodies in the
# player's world. Each set is generated only while its action is on screen.
const Assignment := preload("res://sim/serial_assignment.gd")
const B := preload("res://world/brod/urban_mesh.gd")
const Finishes := preload("res://world/brod/finishes.gd")
const Props := preload("res://core/serial_field_props.gd")
const Actor := preload("res://characters/street_skin.gd")
const Wardrobe := preload("res://characters/wardrobe.gd")
const ASPECT := 20./9.
const INK := Props.INK
const CREAM := Props.CREAM
const TEAL := Props.TEAL
const TOMATO := Props.TOMATO
const PAPER := Props.PAPER
const GOLD := Props.GOLD
const STEEL := Props.STEEL
const TONES := Props.TONES
const WOOD := Color("#a5683b")
const WARM := Color("#daaf78")
const COAL := Color("#242933")
const BLUE := Color("#276c93")
const GRASS := Color("#78944d")
const RED := Color("#c1392b")
const TRACK := Color("#829191")
const HEIGHT := 7.17
const STROKE := 5.22
const START_Z := 5.88

var run: Assignment
var view: SubViewport
var root: Node3D
var eye: Camera3D
var paint: ShaderMaterial
var actors: Array[Actor] = []
var hero: Actor
var shoulders: Array[Node3D] = []
var elbows: Array[Node3D] = []
var rig: Node3D
var body: Node3D
var brake_lights: Node3D
var wheels: Array[Node3D] = []
var gates: Array[Node3D] = []
var tether: Node3D
var magnet: Node3D
var props: Array[Node3D] = []
var pads: Array[Node3D] = []
var water: ShaderMaterial
var _time := .0
var _reduce := false
var _old := -1
var _staff := []


func install(parent: Control, assignment: Assignment, reduced: bool, staff := []) -> void:
	run = assignment
	_reduce = reduced
	_staff = staff
	view = SubViewport.new()
	view.size = Vector2i(1200,540)
	view.world_3d = World3D.new()
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.handle_input_locally = false
	parent.add_child(view)
	root = Node3D.new()
	view.add_child(root)
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color("#95d3db")
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_sky_contribution = 0.
	air.ambient_light_color = Color("#d9eaff")
	air.ambient_light_energy = .395
	view.world_3d.environment = air
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#ffdca7")
	sun.light_energy = .68
	sun.rotation_degrees = Vector3(-53., -31., 0.)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 55.
	sun.shadow_bias = .053
	root.add_child(sun)
	eye = Camera3D.new()
	root.add_child(eye)
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.keep_aspect = Camera3D.KEEP_WIDTH
	eye.size = 21.6
	var angle := deg_to_rad(18.)
	var aim_at := Vector3(0.,3.72,0.)
	if run.mode == Assignment.RIVER:
		angle = deg_to_rad(33.)
		aim_at = Vector3(0.,.36,-.75)
	elif run.mode == Assignment.ROAD:
		angle = deg_to_rad(18.)
		aim_at = Vector3(0.,1.70 if run.prop != "cabin" else 2.88,0.)
	eye.position = aim_at + Vector3(0.,sin(angle),cos(angle))*32.
	if run.mode == Assignment.ROAD:
		eye.position.x = 4.2
	eye.look_at(aim_at)
	eye.current = true
	paint = Finishes.frontage()
	rig = _node(root,Vector3.ZERO)
	_build()
	update(0.)


func _node(parent: Node3D, at: Vector3) -> Node3D:
	var model := Node3D.new()
	parent.add_child(model)
	model.position = at
	return model


func _project(point: Vector3) -> Vector2:
	return eye.unproject_position(point) / Vector2(view.size)


func aim() -> Vector2:
	return _project(Vector3(run.magnet_head(),1.62,.45))


func label(i: int) -> Vector2:
	var xx := run.target(i) if run.mode != Assignment.MAGNET else (-3.9 if run.target(i) < 0. else 3.9)
	var p := _project(Vector3(xx,0,0))
	p.y = .029 if run.mode != Assignment.MAGNET else .842
	return p

func _build() -> void:
	body = _node(rig,Vector3.ZERO)
	match run.mode:
		Assignment.ROAD:
			_street()
			_vehicle()
		Assignment.RIVER:
			_harbour()
			_boat()
		Assignment.MAGNET:
			_workshop()
			_hoist()
		Assignment.TRAY:
			_workshop()
			_tray()


func _resident(parent: Node3D, type: String, foot: Vector3, size: float, angle: float) -> Actor:
	var person := Actor.new()
	parent.add_child(person)
	if parent == root and actors.size() < _staff.size():
		var resident: Dictionary = _staff[actors.size()]
		var look := Wardrobe.look(resident)
		person.setup(str(look.model))
		if look.has("height"):
			person.proportions(look.height, look.width, look.build)
		person.personality(str(resident.id), int(resident.age))
		person.batch_street_rig(look, false)
	else:
		person.setup(type)
	person.scale = Vector3.ONE * size
	person.position = foot
	person.rotation.y = angle
	person.set_person_solid(false)
	if type != "hero":
		person.hold("receipt" if actors.size()%2 else "")
		actors.append(person)
	return person


func _witnesses(left: Vector3, right: Vector3, scale := 1.) -> void:
	var locals := ["retired","student","foreman","neighbour","inspector","tenant","gardener","courier"]
	_resident(root,locals[run.course],left,scale,-2.59)
	_resident(root,locals[posmod(run.course+3,locals.size())],right,scale,2.61)


func _tree(b: B, pos: Vector3, h: float, snow := false) -> void:
	b.rod(pos,pos+Vector3.UP*h*.83,.13,WOOD,B.TIMBER,10,.07)
	for i in 5:
		var offset := Vector3(cos(1.7*i),.0,sin(1.7*i)) * (.17 if i else 0.)
		var mid := pos + Vector3.UP*h*(.63+.07*i)+offset*h
		var tint := Color("#498374") if i%2 else Color("#87aa58")
		b.oval(mid, Vector3(.21,.239,.194)*h, tint,B.FOLIAGE,8)
		if snow:
			b.oval(mid+Vector3.UP*h*.146,Vector3(.20,.114,.184)*h,PAPER,B.SOLID,8)


func _pennants(b: B, from: Vector3, to: Vector3, n: int) -> void:
	var past := from
	for i in range(1,n+1):
		var u := float(i)/n
		var next := from.lerp(to,u) + Vector3.DOWN * (1.8*u*(1.-u))
		var point := past.lerp(next,.5) + Vector3.DOWN*.49
		var col: Color = [TOMATO,GOLD,CREAM,TEAL][i%4]
		b.rod(past,next,.018,INK,B.METAL,6)
		b.quad(past,next,point,point,Vector3.BACK,B.CLOTH,Vector2.ONE,col)
		past = next


func _town(b: B, z: float) -> void:
	var snow := run.prop == "cabin"
	var colors := [Color("#c88a5f"),Color("#9cada3"),Color("#eac48c"),Color("#c6724c"),Color("#779da3")]
	for i in 6:
		var x := i*5.8-14.5
		var tint: Color = colors[posmod(i+run.course,colors.size())]
		var h := (3.2 if run.mode == Assignment.RIVER else 5.8) + 1.34*posmod(i+run.course,3)
		b.box(Vector3(x,h*.5,z-2.3),Vector3(5.65,h,4.4),B.PLASTER,tint)
		b.box(Vector3(x,h,z-2.3),Vector3(5.93,.33,4.7),B.METAL,CREAM if snow else INK)
		b.box(Vector3(x+1.45,h+.32,z-2.),Vector3(.66,.72,.68),B.BRICK,WOOD)
		b.box(Vector3(x,1.3,z+.042),Vector3(5.4,2.59,.18),B.SHOP,CREAM,3.2)
		b.box(Vector3(x,2.73,z+.16),Vector3(5.9,.17,.62),B.CLOTH,CREAM)
		for floor_id in 2:
			var y := 3.96 + 2.11*floor_id
			if y > h-.65:
				break
			for j in 3:
				var cx := x+(j-1)*1.76
				b.box(Vector3(cx,y,z-.04),Vector3(1.26,1.57,.18),B.FLAT,CREAM,1.5)
				b.box(Vector3(cx,y-.78,z+.14),Vector3(1.46,.108,.32),B.SOLID,CREAM)
	for i in 5:
		var tx := -10.8+i*5.16
		_tree(b,Vector3(tx,0,z+1.62),3.24+sin(i+run.course)*.95,snow)


func _street() -> void:
	var b := B.new()
	var snow := run.prop == "cabin"
	var rail := run.prop == "rail"
	_town(b,-8.9)
	b.box(Vector3(0,-.27,0),Vector3(31.,.40,26.),B.TRACK,Color("#b9c8cf") if snow else TRACK)
	b.box(Vector3(0,.008,-4.98),Vector3(31.,.156,5.14),11,PAPER if snow else WARM,1.87)
	for i in 26:
		var x := float(i)-12.5
		b.box(Vector3(x,.065,-2.42),Vector3(.973,.188,.185),B.PLASTER,CREAM if i%2 else INK)
		if not rail and not snow:
			b.box(Vector3(x,-.048,2.49),Vector3(.75,.045,.111),B.SOLID,PAPER)
	for x in [-8.2,8.2]:
		b.rod(Vector3(x,0,-4.56),Vector3(x,6.56,-4.56),.072,INK,B.METAL,10,.052)
		b.rod(Vector3(x,5.48,-4.56),Vector3(x,5.81,-3.28),.065,COAL,B.METAL)
		b.oval(Vector3(x,5.79,-3.25), Vector3(.23,.112,.35),CREAM,B.BULB,8)
	_pennants(b,Vector3(-8.2,5.12,-4.56),Vector3(8.2,5.12,-4.56),25)
	# Two coloured stopping boxes are placed at the actual scoring limits.
	for i in 2:
		var x := run.target(i)
		var col: Color = TONES[i]
		b.box(Vector3(x,.0,.0),Vector3(2.72,.018,3.26),B.SOLID,col)
		for side: float in [-1.,1.]:
			b.box(Vector3(x+1.307*side,.025,0),Vector3(.084,.023,3.12),B.SOLID,CREAM)
			b.rod(Vector3(x+1.24*side,.02,-2.76),Vector3(x+1.24*side,2.81,-2.76),.055,TEAL,B.METAL)
		b.box(Vector3(x,2.75,-2.78),Vector3(3.06,.62,.23),B.METAL,col)
		b.sign_text(root,Vector3(x,2.754,-2.632),run.targets[i].to_upper(),.18,INK)
		b.box(Vector3(x,.62,-3.47),Vector3(2.68,.16,.49),B.TIMBER,WOOD)
		for side: float in [-1.,1.]:
			b.box(Vector3(x+side,.35,-3.47),Vector3(.15,.61,.32),B.METAL,INK)
			b.box(Vector3(x,0.035,1.47*side),Vector3(2.76,.03,.16),B.SOLID,PAPER)
		# Lower stripe stays visible with a vehicle covering the zone.
		for j in 6:
			var a := Vector3(x-1.28+.446*j,.05,1.75)
			b.beam(a,a+Vector3(.22,0,.43),.212,col,.032)
	if rail:
		for i in 37:
			b.box(Vector3(-11.7+i*.65,.028,.0),Vector3(.225,.09,2.36),B.TIMBER,WOOD)
		for z in [-.695,.695]:
			b.box(Vector3(0,.122,z),Vector3(26.,.117,.106),B.METAL,STEEL)
	elif snow:
		for x in [-9.5,9.5]:
			b.box(Vector3(x,2.86,-1.65),Vector3(.21,5.75,.22),B.METAL,RED)
			b.box(Vector3(x,5.76,-.74),Vector3(.26,.27,2.57),B.METAL,INK)
		b.rod(Vector3(-12.,5.71,0.),Vector3(12.,5.71,0.),.065,COAL,B.METAL)
		for i in 12:
			b.oval(Vector3(i*1.9-10,.11,5.08), Vector3(2.,.38+.20*sin(i),.90), Color("#b7cbd5"),B.SOLID,10)
	# Foreground posts and a promenade, leaving the centre of the stage clear.
	b.box(Vector3(0,.01,8.4),Vector3(30.,.16,9.8),11,PAPER if snow else WARM,2.)
	for i in 4:
		var x := (float(i)-1.5)*5.25
		b.box(Vector3(x,.34,6.80),Vector3(3.71,.51,1.04),B.TIMBER,WOOD)
		for j in 14:
			var stem := Vector3(x-1.71+float(j)*.26,.63,6.8+.28*sin(i*2.+j))
			b.oval(stem,Vector3(.34,.26,.36),GRASS if j%2 else TEAL,B.FOLIAGE,8)
			b.oval(stem+Vector3.UP*.225,Vector3.ONE*.138,
				CREAM if snow else (GOLD if j%3 else RED),B.CLOTH,8)
	for i in 11:
		var x := -10.+i*2.
		b.rod(Vector3(x,0.,3.53),Vector3(x,.76,3.53),.057,TEAL,B.METAL)
		b.oval(Vector3(x,.757,3.53),Vector3.ONE*.094,CREAM)
	for y in [.34,.69]:
		b.rod(Vector3(-12.,y,3.53),Vector3(12.,y,3.53),.037,TEAL,B.METAL)
	b.finish(root,paint)
	_witnesses(Vector3(-5.9,.09,-3.01),Vector3(7.4,.09,-3.01),1.07)


func _vehicle() -> void:
	var b := B.new()
	var rail := run.prop == "rail"
	var cabin := run.prop == "cabin"
	var tint: Color = [TEAL,RED,BLUE,TOMATO,Color("#678857"),Color("#be6832")][run.course]
	var width := 2.44 if cabin else 3.94
	b.box(Vector3(0,.806,0),Vector3(width,.874,1.475),B.METAL,tint)
	b.box(Vector3(0,1.113,0),Vector3(width+.048,.163,1.51),B.METAL,CREAM)
	b.box(Vector3(0,.42,0),Vector3(width+.12,.16,1.511),B.METAL,INK)
	b.box(Vector3(0,.61,0),Vector3(width+.017,.086,1.52),B.METAL,GOLD)
	var rear := -width*.5
	var front := width*.5 - (1.76 if rail else .0)
	var span := front-rear
	var mid := (front+rear)*.5
	var pairs := 2 if cabin or rail else 4
	for i in range(pairs+1):
		var x := lerpf(rear+.048,front-.048,float(i)/pairs)
		b.box(Vector3(x,1.625,.69),Vector3(.104,.9,.112),B.METAL,CREAM)
	b.box(Vector3(mid,1.62,-.65),Vector3(span,.89,.148),B.METAL,Color("#325666"))
	b.box(Vector3(mid,2.053,0),Vector3(span+.104,.17,1.64),B.METAL,CREAM)
	b.box(Vector3(mid,2.182,0),Vector3(span-.146,.103,1.34),B.METAL,STEEL)
	b.box(Vector3(mid,2.04,.83),Vector3(1.67,.312,.068),B.SOLID,INK)
	var name := str({"bus":"ВЫПУСКНИКИ" if run.id=="brod" else "КОНЕЧНАЯ","rail":"ТОРФ   № 3",
		"cabin":"СНЕЖНЫЙ ПЛЁС", "van":"РАДИО КУНИС"}[run.prop])
	b.sign_text(body,Vector3(mid,2.045,.877),name,.155,CREAM)
	b.sign_text(body,Vector3(mid,.862,.773),str(23+run.course),.274,PAPER)
	for i in [-1.,1.]:
		b.rod(Vector3(i*width*.49,.729,.49),Vector3(i*(width*.5+.043),.729,.49),.122,CREAM if i>0 else RED,B.BULB,12)
		b.box(Vector3(i*(width*.5-.13),.79,.742),Vector3(.155,.25,.05),B.METAL,RED if i<0 else GOLD)
		b.box(Vector3(i*(width*.5-.43),1.01,.757),Vector3(.18,.036,.038),B.METAL,INK)
	if rail:
		b.box(Vector3(1.15,1.41,0.),Vector3(1.46,.42,1.14),B.METAL,tint)
		for j in 6:
			b.box(Vector3(.70+j*.16,1.401,.59),Vector3(.07,.292,.05),B.METAL,INK)
		b.rod(Vector3(1.28,1.52,0),Vector3(1.28,2.034,0),.158,INK,B.METAL,12)
	elif cabin:
		b.rod(Vector3(0,2.18,0),Vector3(0,3.732,0),.068,INK,B.METAL)
		b.box(Vector3(0,3.652,0.),Vector3(.82,.32,.31),B.METAL,INK)
	elif run.prop == "van":
		for x in [-.95,-.29]:
			b.rod(Vector3(x,2.349,0),Vector3(x,2.349,.533),.088,TEAL,B.METAL,12,.279)
			b.rod(Vector3(x,2.349,.508),Vector3(x,2.349,.563),.237,INK,B.METAL,12)
		b.rod(Vector3(1.40,2.19,0),Vector3(1.1,3.04,0),.025,INK)
	else:
		b.box(Vector3(-.66,2.244,0), Vector3(1.62,.13,.91),B.METAL,INK)
		for i in 4:
			b.box(Vector3(-1.2+i*.35,2.326,0),Vector3(.2,.035,.80),B.METAL,STEEL)
	b.finish(body,paint)
	brake_lights = _node(body,Vector3.ZERO)
	var brakes := B.new()
	for side: float in [-1.,1.]:
		brakes.box(Vector3(side*(width*.5-.13),.79,.773),Vector3(.162,.257,.051),B.BULB,Color("#ff4a20"))
	brakes.finish(brake_lights,paint)
	if not cabin:
		for x in ([-1.34,-.64,.64,1.34] if rail else [-1.27,1.27]):
			var wheel := _node(rig,Vector3(x,.34,.718))
			wheels.append(wheel)
			var tyre := B.new()
			tyre.rod(Vector3(0,0,-.16),Vector3(0,0,.13),.35,COAL,B.SOLID,20)
			tyre.rod(Vector3(0,0,.122),Vector3(0,0,.154),.217,STEEL,B.METAL,18)
			for i in 5:
				var p := TAU*i/5.
				tyre.oval(Vector3(.143*sin(p),.143*cos(p),.157),Vector3.ONE*.037,INK)
			tyre.finish(wheel,paint)
	hero = _resident(body,"hero",Vector3(front-.43,.472,.32),.91,-PI*.53)
	hero.pose(0.,true,1.)
	if run.prop == "bus":
		var passenger := _resident(body,"retired",Vector3(rear+.49,.492,.27),.9,-2.58)
		passenger.pose(0.,true,1.)


func _harbour() -> void:
	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(29.,22.)
	plane.subdivide_width = 58
	plane.subdivide_depth = 54
	sea.mesh = plane
	water = ShaderMaterial.new()
	water.shader = preload("res://core/serial_stream.gdshader")
	water.set_shader_parameter("tint", [Color("#3c829c"),Color("#258a80"),Color("#24748c"),Color("#286d7f")][run.course])
	sea.material_override = water
	root.add_child(sea)
	var b := B.new()
	_town(b,-11.)
	b.box(Vector3(0,.04,-9.3),Vector3(28.,.72,5.64),B.BRICK,WOOD)
	b.box(Vector3(0,.40,-9.3),Vector3(28.38,.126,5.88),11,CREAM)
	for i in 2:
		var x := run.target(i)
		for j in 8:
			b.box(Vector3(x,.43,-7.6+j*.33),Vector3(3.6,.161,.312),B.TIMBER,WARM if j%2 else WOOD)
		for side: float in [-1.,1.]:
			b.rod(Vector3(x+side*1.59,-.223,-5.2),Vector3(x+side*1.59,1.19,-5.2),.17,WOOD,B.TIMBER,12)
			b.rod(Vector3(x+side*1.59,.88,-5.2),Vector3(x+side*1.59,1.21,-5.2),.175,TONES[i],B.METAL,12)
			b.rod(Vector3(x+side*1.59,1.18,-5.2),Vector3(x+side*1.59,1.252,-5.2),.177,PAPER,B.METAL,12)
		b.box(Vector3(x,.56,-5.42),Vector3(3.65,.087,.50),B.METAL,TONES[i])
		var side := -1. if i == 0 else 1.
		var bank := side*9.97
		b.box(Vector3(bank,.04,0),Vector3(2.82,1.0,22.),B.BRICK,WOOD)
		b.box(Vector3(bank,.53,0),Vector3(2.86,.15,22.),11,GRASS)
		for k in 6:
			b.box(Vector3(side*7.59,.368,-7.02+.36*k),Vector3(1.78,.19,.339),B.TIMBER,WARM)
		for k in 10:
			var mid := Vector3(side*(9.56+.44*sin(k)),.64,-6.+k*1.34)
			b.oval(mid,Vector3(.85,.34,.58),Color("#458250") if k%2 else GRASS,B.FOLIAGE,10)
			b.oval(mid+Vector3(-side*.43,.25,.0),Vector3.ONE*.126,GOLD,B.BLOOM,8)
		for j in 14:
			var z := -6.7+j*1.04
			b.oval(Vector3(bank-side*1.37,.0,z),Vector3(.49,.4,.683),TRACK,B.SOLID,8)
			if posmod(j+i+run.course,3)==0:
				_tree(b,Vector3(bank,.42,z),2.31+.48*sin(j))
			for blade in 5:
				var dx := -side*(1.35+.096*blade)
				var a := Vector3(bank+dx,.03,z-.22+.12*blade)
				b.rod(a,a+Vector3(.067*sin(j+blade),.8+.24*cos(blade+j+run.course),.18),.031,GRASS,B.FOLIAGE,6,.012)
			if j%3==2:
				for k in 3:
					b.oval(Vector3(bank-side*(2.30+.34*k),.088,z+.16*k),Vector3(.24,.047,.19),GRASS,B.FOLIAGE,10)
				b.oval(Vector3(bank-side*2.56,.159,z+.157),Vector3(.092,.102,.081),CREAM)
	b.finish(root,paint)
	for pos: Vector2 in run.gates:
		var buoy := _node(root,Vector3(pos.x,0.,START_Z-pos.y))
		var build := B.new()
		build.rod(Vector3(0,-.18,0),Vector3(0,.254,0),.394,TOMATO,B.METAL,16,.32)
		for j in 3:
			build.rod(Vector3(0,.231+.206*j,0),Vector3(0,.236+.206*(j+1),0),.135,CREAM if j==1 else RED,B.METAL,12)
		build.oval(Vector3(0,.93,0),Vector3.ONE*.163,GOLD,B.BULB,10)
		build.finish(buoy,paint)
		gates.append(buoy)
	_witnesses(Vector3(-7.59,.46,-5.56),Vector3(7.65,.46,-5.51),.96)


func _boat() -> void:
	var b := B.new()
	var color: Color = [RED,TEAL,BLUE,Color("#c86c2e")][run.course]
	for side: float in [-1.,1.]:
		var p := Vector3(side*.626,.47,1.10)
		var q := Vector3(side*.687,.47,-.71)
		var s := Vector3(0.,.61,-1.49)
		var base := Vector3(0.,-.14,0)
		b.quad(p,q,base,base,Vector3(side,.17,.0),B.METAL,Vector2.ONE,color)
		b.quad(q,s,base,base,Vector3(side,.17,-.76).normalized(),B.METAL,Vector2.ONE,color)
		b.beam(p,q,.095,PAPER)
		b.beam(q,s,.095,PAPER)
		b.beam(p,p*Vector3(1.,.12,1.),.055,CREAM)
		b.rod(Vector3(side*.34,.76,-.75),Vector3(side*.34,1.07,-.75),.026,INK)
	b.box(Vector3(0,.271,.174),Vector3(1.13,.207,1.67),B.TIMBER,WARM)
	b.box(Vector3(0,.195,1.089),Vector3(1.237,.48,.083),B.METAL,color)
	b.box(Vector3(0,.45,.57),Vector3(1.23,.12,.30),B.TIMBER,WOOD)
	b.box(Vector3(0,.45,-.613),Vector3(1.22,.17,.37),B.TIMBER,WOOD)
	b.box(Vector3(0,.61,-.713),Vector3(.795,.295,.373),B.METAL,color)
	var cargo := Props.cargo(body,paint,run.prop)
	cargo.position = Vector3(.0,.762,-.73)
	b.box(Vector3(0,.471,1.20),Vector3(.40,.44,.33),B.METAL,INK)
	b.box(Vector3(0,.62,1.20),Vector3(.422,.105,.36),B.METAL,RED)
	b.rod(Vector3(.46,.43,1.),Vector3(.46,1.53,1.),.026,STEEL)
	b.box(Vector3(.684,1.36,1.),Vector3(.43,.254,.037),B.CLOTH,GOLD)
	b.finish(body,paint)
	hero = _resident(body,"hero",Vector3(0.,.08,.47),.86,.0)
	hero.pose(0.,true,1.)
	for bone: String in ["L","R"]:
		shoulders.append(hero.find_child("Shoulder"+bone+"_hero",true,false))
		elbows.append(hero.find_child("Elbow"+bone+"_hero",true,false))
	for side: float in [-1.,1.]:
		var oar := _node(body,Vector3(.59*side,.58,.238))
		var wood := B.new()
		wood.rod(Vector3(-.31*side,.22,0),Vector3(.68*side,-.436,0),.04,WARM,B.TIMBER)
		wood.beam(Vector3(.607*side,-.388,0),Vector3(.995*side,-.615,0),.104,CREAM,.235)
		wood.finish(oar,paint)
		wheels.append(oar)


func _row(i: int, side: float) -> void:
	# Two-link reach. First solve the elbow on the outward side, then
	# rotate the lower arm to put the centre of the palm on the handle.
	var shoulder := shoulders[i]
	var elbow := elbows[i]
	if not is_instance_valid(shoulder) or not is_instance_valid(elbow):
		return
	var handle := wheels[i].to_global(Vector3(-side*.3,.212,.0))
	var joint := shoulder.global_position
	var upper := elbow.global_position - joint
	var palm := Vector3(.011*side,-.284,-.035)
	var a := upper.length()
	var b := elbow.global_basis * palm
	var gap := handle - joint
	var direction := gap.normalized()
	var length := clampf(gap.length(),.05,a+b.length()-.001)
	var along := (a*a-b.length_squared()+length*length)*.5/length
	var outward := body.global_basis * Vector3(.6*side,-1.,.4)
	var bend := outward.slide(direction).normalized()
	var goal := along*direction + sqrt(maxf(.0,a*a-along*along))*bend
	shoulder.global_basis = Basis(Quaternion(upper.normalized(),goal.normalized())) * shoulder.global_basis
	var forearm := (elbow.global_basis*palm).normalized()
	var grip := (handle-elbow.global_position).normalized()
	elbow.global_basis = Basis(Quaternion(forearm,grip)) * elbow.global_basis


func _workshop() -> void:
	var b := B.new()
	var lift := run.mode == Assignment.MAGNET
	var color: Color = [TEAL,BLUE,Color("#455582"),Color("#95713b"),Color("#699259")][run.course]
	b.box(Vector3(0.,-.4,-.46),Vector3(25.,.8,8.66),B.TIMBER,WARM)
	b.box(Vector3(0.,-.42,3.767),Vector3(25.,.77,.164),B.METAL,INK)
	b.box(Vector3(0.,3.81,-4.32),Vector3(25.,9.37,.35),B.BRICK,color.lightened(.18))
	for j in 39:
		var shade := color if j%2 else color.lightened(.06)
		b.box(Vector3(-10.64+j*.56,3.76,-4.059),Vector3(.534,7.42,.143),B.TIMBER,shade)
	for j in 3:
		b.box(Vector3(0,1.09+j*2.98,-3.85),Vector3(24.,.104,.152),B.METAL,INK)
	for side: float in [-1.,1.]:
		var x := 8.73*side
		b.box(Vector3(x,3.66,-.71),Vector3(.33,7.74,.46),B.METAL,INK)
		b.box(Vector3(x,.33,-.71),Vector3(.64,.63,.79),B.METAL,STEEL)
		for j in 10:
			b.box(Vector3(x,.72+.63*j,-.46),Vector3(.332,.27,.051),B.METAL,GOLD)
		# Workbench, dial and the witness's hatch.
		b.box(Vector3(x,1.13,-2.5),Vector3(3.22,2.28,1.64),B.TIMBER,WOOD)
		b.box(Vector3(x,2.24,-2.5),Vector3(3.38,.18,1.82),B.TIMBER,WARM)
		b.box(Vector3(x,3.65,-3.74),Vector3(3.26,2.9,.18),B.FLAT,CREAM,2.95)
		for j in 4:
			var px := side*(7.46+.47*j)
			b.rod(Vector3(px,2.33,-2.02),Vector3(px,2.82,-2.02),.175,CREAM if j%2 else color,B.METAL,12)
			b.rod(Vector3(px,2.82,-2.02),Vector3(px,2.97,-2.02),.175,GOLD,B.METAL,12,.074)
		var dial_x := x-side*1.02
		b.rod(Vector3(dial_x,5.67,-2.77),Vector3(dial_x,5.67,-2.31),.61,INK,B.METAL,20)
		b.rod(Vector3(dial_x,5.67,-2.312),Vector3(dial_x,5.67,-2.25),.48,CREAM,B.METAL,20)
		b.beam(Vector3(dial_x,5.67,-2.223),Vector3(dial_x+.2*side,5.95,-2.223),.061,RED)
		b.oval(Vector3(dial_x,5.67,-2.21),Vector3.ONE*.07,COAL)
		var crate := side * 5.85
		b.box(Vector3(crate,.43,-3.19),Vector3(1.46,.82,1.20),B.TIMBER,WOOD)
		b.beam(Vector3(crate-.61,.12,-2.55),Vector3(crate+.61,.75,-2.55),.105,WARM)
		if not lift:
			var outlet := run.target(0 if side*run.target(0)>0 else 1)
			b.box(Vector3(outlet,6.846,-1.35),Vector3(2.57,.45,1.89),B.METAL,INK)
			b.box(Vector3(outlet,6.542,-1.35),Vector3(2.761,.185,2.09),B.METAL,GOLD)
	for i in 30:
		b.box(Vector3(-11.+i*.76,7.835,-1.03),Vector3(.75,.9,2.78),B.CLOTH,CREAM if i%2 else RED)
		b.oval(Vector3(-11.+i*.76,7.295,.29),Vector3.ONE*.094,GOLD,B.BULB,8)
	if lift:
		b.box(Vector3(0.,7.16,0),Vector3(18.05,.273,.41),B.METAL,STEEL)
		for i in 2:
			var x := -3.585 if i==0 else 3.585
			b.box(Vector3(x,.082,.10),Vector3(6.17,.17,1.70),B.METAL,INK)
			for j in 17:
				var xx := x-2.9+.36*j
				b.rod(Vector3(xx,.10,-.71),Vector3(xx,.10,.87),.088,STEEL,B.METAL,10)
	else:
		b.box(Vector3(0.,.17,0.),Vector3(16.7,.34,1.55),B.METAL,TEAL)
		b.box(Vector3(0.,.344,0.),Vector3(17.,.026,1.77),B.TIMBER,WARM)
		b.box(Vector3(0.,.25,1.056),Vector3(17.17,.19,.17),B.METAL,INK)
		b.sign_text(root,Vector3(0.,5.20,-3.72),"ВЫДАЧА",.27,CREAM)
	_pennants(b,Vector3(-7.,6.75,-3.42),Vector3(7.,6.75,-3.42),23)
	b.finish(root,paint)
	_witnesses(Vector3(-9.45,0.,1.12),Vector3(9.45,0.,1.12),1.22)


func _hoist() -> void:
	rig.position.y = HEIGHT
	var b := B.new()
	b.box(Vector3.ZERO,Vector3(1.62,.67,.64),B.METAL,GOLD)
	b.box(Vector3(0.,0.,.356),Vector3(1.23,.49,.14),B.METAL,INK)
	b.sign_text(body,Vector3(0.,0.,.44),"БРОД",.215,CREAM)
	for side: float in [-1.,1.]:
		b.rod(Vector3(side*.485,-.19,-.42),Vector3(side*.485,-.19,.06),.27,COAL,B.METAL,14)
	b.finish(body,paint)
	magnet = _node(root,Vector3.ZERO)
	b = B.new()
	b.rod(Vector3(0.,-.12,0.),Vector3(0.,.12,0.),.555,INK,B.METAL,20)
	b.rod(Vector3(0.,.12,0.),Vector3(0.,.36,0.),.554,RED,B.METAL,20,.31)
	b.rod(Vector3(0.,.27,0.),Vector3(0.,.68,0.),.216,GOLD,B.METAL,16)
	for i in 4:
		b.rod(Vector3(0.,.35+.077*i,0.),Vector3(0.,.39+.077*i,0.),.251,INK,B.METAL,16)
	b.finish(magnet,paint)
	tether = _node(root,Vector3.ZERO)
	b = B.new()
	b.rod(Vector3.LEFT*.065,Vector3.LEFT*.065+Vector3.DOWN,.036,INK,B.METAL)
	b.rod(Vector3.RIGHT*.065,Vector3.RIGHT*.065+Vector3.DOWN,.036,STEEL,B.METAL)
	b.finish(tether,paint)
	for i in 2:
		var pad := _node(root,Vector3.ZERO)
		pads.append(pad)
		b = B.new()
		b.rod(Vector3(0,.195,.0),Vector3(0,.344,.0),.965,TONES[i],B.METAL,24)
		b.rod(Vector3(0,.344,.0),Vector3(0,.377,.0),.77,INK,B.METAL,24)
		b.finish(pad,paint)
		props.append(Props.object(root,paint,run.prop,i==1))


func _tray() -> void:
	var b := B.new()
	b.box(Vector3(0.,.542,0),Vector3(3.17,.23,1.68),B.TIMBER,WOOD)
	b.box(Vector3(0.,.67,0),Vector3(3.09,.065,1.56),B.METAL,CREAM)
	for side: float in [-1.,1.]:
		b.box(Vector3(side*1.57,.703,0),Vector3(.12,.31,1.76),B.METAL,TOMATO)
		b.box(Vector3(side*1.78,.773,0),Vector3(.38,.084,.51),B.METAL,INK)
		b.rod(Vector3(side*1.114,.288,.88),Vector3(side*1.114,.288,1.157),.206,COAL,B.METAL,12)
		b.rod(Vector3(side*1.114,.288,1.15),Vector3(side*1.114,.288,1.19),.119,STEEL,B.METAL,12)
	b.finish(body,paint)
	for i in 2:
		var pad := _node(root,Vector3.ZERO)
		pads.append(pad)
		b = B.new()
		b.rod(Vector3(0,.36,0),Vector3(0,.385,0),.55,TONES[i],B.METAL,20)
		b.finish(pad,paint)
		var item := Props.object(root,paint,run.prop,i==1)
		props.append(item)
		b = B.new()
		b.rod(Vector3(0.,-.085,0),Vector3(0.,.005,0),.642,TONES[i],B.METAL,18)
		b.finish(item,paint)
	for j in 2:
		var caught := Props.object(body,paint,run.prop,j==1)
		caught.scale = Vector3.ONE*.71
		caught.position = Vector3(-.81+j*1.62,.715,-.056)
		props.append(caught)


func update(delta: float) -> void:
	var dt := clampf(delta,0.,.17)
	_time += dt
	var pulse := 0. if _reduce else 1.
	var t := _time*pulse
	var hit := run.event != _old
	var done := run.result >= 0
	_old = run.event
	if is_instance_valid(hero):
		hero.pose(0.,true,dt)
	for i in actors.size():
		var actor := actors[i]
		if hit or posmod(int(t*2.),8)==i and fposmod(t,.5)<dt:
			actor.gesture("wave" if run.result != 1 else "receive")
		if actor.get_parent() == root:
			var d := Vector3(run.x,0.,0.) - actor.position
			if run.mode in [Assignment.TRAY,Assignment.MAGNET]:
				d.z = 4.
			actor.rotation.y = lerp_angle(actor.rotation.y,atan2(-d.x,-d.z),minf(1.,dt*5.))
		actor.pose(0.,actor.get_parent()==body,dt)
	match run.mode:
		Assignment.ROAD:
			rig.position.x = run.x
			brake_lights.visible = run.brake or done
			rig.position.y = .177 if run.prop=="rail" else (2.07 if run.prop=="cabin" else 0.)
			body.rotation.z = .013*sin(5.*run.x)*minf(absf(run.speed),1.)*pulse
			if run.brake:
				body.rotation.z -= pulse*run.speed*.0081
			if run.prop == "cabin":
				body.rotation.z = pulse*(.015*sin(t*2.)+.013*run.speed)
			for wheel in wheels:
				wheel.rotation.z = -run.rotation
		Assignment.RIVER:
			var z := START_Z-run.progress
			water.set_shader_parameter("clock",t)
			water.set_shader_parameter("ferry",Vector2(run.x,z))
			water.set_shader_parameter("strength",.0 if done or run.stage == "ready" else 1.)
			body.position = Vector3(run.x,.08+.063*sin(t*2.76),z)
			body.rotation.y = clampf(-run.speed*.17,-.57,.57)
			body.rotation.z = .04*sin(t*2.52)+run.bump*.116*sin(t*15.)
			body.rotation.x = .022*cos(t*3.17)
			var stroke := run.elapsed*STROKE*pulse
			for j in wheels.size():
				var oar := wheels[j]
				var side := -1. if j==0 else 1.
				oar.rotation.y = side*.74*sin(stroke) if run.stage=="play" and not run.brake else .0
				oar.rotation.z = -side*.107*cos(stroke)
				_row(j,side)
			for j in gates.size():
				gates[j].position.y = .062*sin(2.73*t+j)
				gates[j].rotation.x = .085*cos(2.23*t-j)
		Assignment.MAGNET:
			rig.position.x = run.x
			var end := Vector3(run.magnet_head(),HEIGHT-Assignment.CABLE*cos(run.swing)-run.drop*2.66,.0)
			magnet.position = end
			tether.position = rig.position
			tether.scale.y = rig.position.distance_to(end)
			tether.rotation.z = atan2(end.x-run.x,HEIGHT-end.y)
			for i in 2:
				pads[i].position.x = run.target(i)
				props[i].position = end-Vector3.UP*1.36 if run.picked==i else Vector3(run.target(i),.40,0.)
				props[i].rotation.y = .083*sin(t*2.+i)
		Assignment.TRAY:
			rig.position.x = run.x
			body.position.y = -.18*run.bump
			for i in 2:
				var falling := i==run.parcel()
				pads[i].visible = falling and not done
				pads[i].position.x = run.item_x()
				pads[i].scale.x = 1.5-run.item_height()*.113
				props[i].visible = falling
				props[i].scale = Vector3.ONE*(.71 if done else 1.)
				if done:
					props[i].position = Vector3(run.x+.81-i*1.62,.747,-.056)
					props[i].rotation = Vector3(.0,.28 if i else -.32,.0)
				else:
					props[i].position = Vector3(run.item_x(),.783+run.item_height(),0.)
					props[i].rotation = Vector3(.0,.0,.226*sin(t*5.7)*clampf(run.item_height(),.0,1.))
				props[i+2].visible = run.score[i]>0 and (not done or run.result==i)
				props[i+2].rotation.y = -.32 if i else .28

