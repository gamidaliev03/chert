extends Node3D

const Plan := preload("res://core/neighbors/plan.gd")
const Kit := preload("res://world/neighbors/kit.gd")
const PUTTY := Color("#ead8b3")
const RUST := Color("#8c4028")
const STONE := Color("#d6aa85")
const BEAD := Color("#a45e38")
const IRON := Color("#244656")

var lower: Node3D
var upper: Node3D
var back: Node3D
var bicycle: Node3D
var sidewall: Node3D
var base := 0
var _coat: ShaderMaterial
var _view: ShaderMaterial
var _shadow: ShaderMaterial
var _wall: Color


func _part(title: String) -> Node3D:
	var host := Node3D.new()
	host.name = title
	add_child(host)
	return host


func build(level: int, floors: int,palette: Dictionary,theme: Color) -> void:
	base = level
	name = "Stairs%d"%level
	position.y = level*Plan.STORY
	_coat = palette.coat
	_view = palette.view
	_shadow = palette.shadow
	_wall = theme
	lower = _part("ToHalfLanding")
	upper = _part("ToNextLevel")
	back = _part("AtTheWindow")
	sidewall = _part("Stairwell")
	bicycle = _part("Bike")
	if level+1<floors:
		_sides()
		_plate()
		_march(false)
		_march(true)
	if level==0 or level==floors-1:
		_bike_nook(-1 if level>0 and floors>1 else 1,floors==1)
	if level==floors-1:
		_last(floors==1)


func pose(here: int, on_stairs: bool,from: int,to: int,progress: float) -> void:
	var climb := on_stairs and mini(from,to)==base
	var t := progress if from<to else 1.-progress
	if on_stairs and not climb and ((base>=maxi(from,to) and t<.831) or (base<mini(from,to) and t>.169)):
		visible = false
		return
	visible = here==base or here==base+1 or climb
	lower.visible = t<.707 if climb else here==base
	upper.visible = t>.297 if climb else here==base+1
	sidewall.visible = climb or here==base
	back.visible = climb or here==base
	bicycle.visible = here==base and (not climb or t<.297)


func _sides() -> void:
	var b := Kit.new()
	for hand: int in [-1,1]:
		b.frame(Vector3(hand*2.839,.0,-2.129),-hand*PI*.5)
		b.box(Vector3(.0,1.354,-.103),Vector3(4.724,8.336,.198),Kit.PLASTER,PUTTY)
		var z := .008
		var p0 := Vector3(-2.32,2.154+.737*hand,z)
		var p1 := Vector3(2.32,2.154-.737*hand,z)
		b.quad(Vector3(-2.32,-1.98,z),Vector3(2.32,-1.98,z),p1,p0,
			Vector3.BACK,Kit.LOWER,Vector2.ONE,_wall)
		b.beam(p0,p1,.057,Kit.OAK,.047,Kit.TIMBER)
		for y: float in [.344,3.71]:
			b.line(Vector3(-2.3,y,.12),Vector3(2.35,y,.12),.024,Kit.COPPER)
		b.valves(Vector3(-2.033*hand,-1.526,.184),6.586)
	b.done(sidewall,_coat,"Sides")


func _plate() -> void:
	var b := Kit.new()
	var h := Plan.STORY*.5
	b.frame(Vector3(.0,h,.0))
	b.open_box(Vector3(.0,-.107,-3.571),Vector3(5.61,.213,2.101),Kit.CHIPS,STONE)
	b.open_box(Vector3(.0,-.102,-2.533),Vector3(5.61,.183,.037),Kit.PLASTER,BEAD)
	b.box(Vector3(.0,.977,-4.659),Vector3(5.927,8.411,.189),Kit.PLASTER,PUTTY)
	b.panel(.0,-2.116,-4.553,5.736,3.588,Kit.LOWER,_wall,1)
	b.box(Vector3(.0,1.481,-4.541),Vector3(5.692,.047,.032),Kit.TIMBER,Kit.OAK)
	b.window(back,_view,Vector3(.0,1.797,-4.427),2.495,2.18,Kit.PARCHMENT,Kit.OAK)
	b.radiator(Vector3(.0,.045,-4.287),1.988,Color("#e2bc91"))
	b.flowerpot(Vector3(-.88,.758,-4.094),RUST,Kit.TOMATO,1.32)
	b.flowerpot(Vector3(.92,.758,-4.087),Kit.TEAL,Color("#ff5591"),1.13)
	b.flowerpot(Vector3(.561,.758,-4.065),Kit.COPPER,Color("#a6285b"),.872)
	for s: int in [-1,1]:
		b.valves(Vector3(s*2.131,-1.677,-4.198),5.282)
		b.valves(Vector3(s*2.316,-1.677,-4.198),5.282,Kit.GILT.darkened(.263))
		b.box(Vector3(s*1.869,.583,-4.516),Vector3(.746,1.094,.134),Kit.TIMBER,PUTTY)
		b.line(Vector3(s*.987,.529,-4.16),Vector3(s*2.137,.529,-4.16),.028,Kit.COPPER)
	b.cast(Vector3(.0,.012,-4.317),3.163,1.123,.471)
	b.open_box(Vector3(.0,3.551,-3.513),Vector3(5.762,.134,2.203),Kit.PLASTER,PUTTY)
	b.done(back,_coat,"HalfLanding",_shadow)


func _march(second: bool) -> void:
	var b := Kit.new()
	var hand := 1 if second else -1
	var h := Plan.STORY*.5 if second else .0
	b.frame(Vector3(hand*Plan.LANE,h,Plan.END if second else Plan.START),PI if second else .0)
	for k in Plan.STEPS:
		var z := -Plan.TREAD*(k+.5)
		var y := Plan.RISE*(k+1)
		var tint := STONE.darkened(.018*(k%3))
		b.open_box(Vector3(.0,y-.143,z),Vector3(2.308,.286,Plan.TREAD+.006),Kit.CHIPS,tint)
		b.box(Vector3(.0,y-.028,z+.137),Vector3(2.311,.048,.041),Kit.CHIPS,tint.lightened(.146))
		b.box(Vector3(.0,y-.085,z+.138),Vector3(2.302,.073,.013),Kit.PLASTER,BEAD)
		for side: int in [-1,1]:
			var x := side*.999
			b.box(Vector3(x,y+.022,z),Vector3(.10,.045,.143),Kit.METAL,IRON)
			var p := Vector3(x,y,z)
			b.rod(p,p+Vector3.UP*.854,.021,IRON,Kit.METAL,6)
			if k%2==1:
				b.oval(p+Vector3.UP*.424,Vector3(.039,.083,.039),RUST,Kit.METAL)
	for s: int in [-1,1]:
		var start := Vector3(.999*s,.927,.03)
		var end := start+Vector3(.0,1.713,-2.744)
		b.beam(start,end,.081,Kit.WALNUT,.093,Kit.TIMBER)
		b.beam(start+Vector3.UP*.018,end+Vector3.UP*.018,.059,Kit.OAK,.086,Kit.TIMBER)
		for y: float in [-.227,-.662]:
			b.beam(start+Vector3.UP*y,end+Vector3.UP*y,.026,IRON)
		b.beam(start-Vector3.UP*1.112,end-Vector3.UP*1.112,.135,Kit.WALNUT,.143)
		for p: Vector3 in [start,end]:
			b.rod(p-Vector3.UP*1.027,p,.045,IRON,Kit.METAL)
			b.oval(p+Vector3.UP*.047,Vector3(.069,.075,.069),Kit.GILT,Kit.METAL,8)
	b.done(upper if second else lower,_coat,"Stairs")


func _last(single: bool) -> void:
	var b := Kit.new()
	var z := -1.968 if single else -3.021
	b.box(Vector3(.0,-.09,-1.49),Vector3(5.688,.18,3.357),Kit.CHIPS,STONE)
	b.box(Vector3(.0,2.351,z-.132),Vector3(5.886,8.18,.252),Kit.PLASTER,PUTTY)
	b.panel(.0,-.15,z,5.754,1.596,Kit.LOWER,_wall,1)
	b.box(Vector3(.0,1.46,z),Vector3(5.754,.047,.067),Kit.TIMBER,Kit.OAK)
	b.window(back,_view,Vector3(-.176,1.908,z+.079),2.271,1.811,Kit.PARCHMENT,Kit.OAK,single)
	b.flowerpot(Vector3(-.851,1.055,z+.413),RUST,Kit.TOMATO,1.14)
	b.flowerpot(Vector3(.497,1.055,z+.451),Kit.COPPER,Color("#d92e79"),1.243)
	b.radiator(Vector3(-.02,.069,z+.193),1.502,Kit.PARCHMENT)
	for s: int in [-1,1]:
		b.box(Vector3(s*2.894,1.16,-1.59),Vector3(.221,5.184,3.654),Kit.PLASTER,PUTTY)
	b.done(back,_coat,"Dormer")


func _bike_nook(hand: int,single: bool) -> void:
	var b := Kit.new()
	b.frame(Vector3(1.493*hand,.0,-.714),-.142*hand)
	if not single:
		b.box(Vector3(.0,-.106,-.381),Vector3(2.724,.179,2.406),Kit.CHIPS,STONE)
		b.box(Vector3(.0,.841,-1.484),Vector3(2.728,1.756,.094),Kit.LOWER,_wall.darkened(.17))
	b.cast(Vector3(.0,.023,.04),2.434,.938,.51)
	for s: int in [-1,1]:
		var hub := Vector3(s*.559,.363,.0)
		b.loop(hub,Vector3.RIGHT*.341,Vector3.UP*.341,.032,Kit.OLD,Kit.SOLID,23)
		b.loop(hub,Vector3.RIGHT*.318,Vector3.UP*.318,.014,Kit.PARCHMENT,Kit.METAL,22)
		for k in 12:
			var angle := k*TAU/12.
			b.beam(hub,hub+Vector3(.323*cos(angle),.323*sin(angle),.0),.006,Kit.STOVE)
		b.rod(hub-Vector3.BACK*.076,hub+Vector3.BACK*.077,.037,Kit.GILT,Kit.METAL)
		b.loop(hub,Vector3.RIGHT*.382,Vector3.UP*.381,.021,Kit.JAM,Kit.METAL,15,.186,2.959)
	var fork := Vector3(.383,.914,.0)
	var saddle := Vector3(-.273,.913,.0)
	var axle := Vector3(-.061,.337,.0)
	var rear := Vector3(-.562,.363,.0)
	var red := Kit.TOMATO
	for pair: Array in [[rear,saddle],[rear,axle],[saddle,axle],[saddle,fork],
			[axle,fork],[fork,Vector3(.559,.363,.0)]]:
		b.line(pair[0],pair[1],.029,red)
	b.line(saddle,saddle+Vector3(-.039,.121,.0),.023,Kit.STOVE)
	b.oval(saddle+Vector3(-.025,.121,.0),Vector3(.157,.046,.094),Kit.WALNUT,Kit.TIMBER,8)
	b.line(fork,fork+Vector3(-.044,.212,.0),.023,Kit.STOVE)
	var bar := fork+Vector3(-.044,.212,.0)
	b.line(bar+Vector3.FORWARD*.224,bar+Vector3.BACK*.225,.021,Kit.STOVE)
	for sign_: int in [-1,1]:
		b.line(bar+Vector3.BACK*.197*sign_,bar+Vector3(-.134,.02,.247*sign_),.027,Kit.OLD)
	b.rod(axle+Vector3.BACK*.043,axle+Vector3.BACK*.082,.116,Kit.WALNUT,Kit.METAL,12)
	b.loop(axle+Vector3.BACK*.084,Vector3.RIGHT*.114,Vector3.UP*.114,.009,Kit.GILT)
	b.beam(axle+Vector3.BACK*.106,axle+Vector3(-.106,-.118,.114),.02,Kit.STOVE)
	b.box(axle+Vector3(-.106,-.118,.117),Vector3(.11,.026,.137),Kit.METAL,Kit.OLD)
	b.done(bicycle,_coat,"RedBicycle",_shadow)

