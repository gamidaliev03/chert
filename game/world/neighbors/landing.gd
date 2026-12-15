extends Node3D

const Plan := preload("res://core/neighbors/plan.gd")
const Kit := preload("res://world/neighbors/kit.gd")
const Stairs := preload("res://world/neighbors/stairs.gd")
const SHADE := [
	Color("#156965"),Color("#218478"),Color("#33788a"),Color("#a86445"),
	Color("#496f78"),Color("#547549"),Color("#956044"),Color("#17665f")
]
const UPPER := [Color("#efdbb4"),Color("#f0d4a1"),Color("#e9d6b8"),Color("#f4ddb6")]
const WOOD := [
	Color("#86311c"),Color("#306257"),Color("#9b4523"),Color("#582523"),
	Color("#60422c"),Color("#285866"),Color("#782635")
]
const SLOT := [Color("#c35128"),Color("#1f8c82"),Color("#d99828")]
const DARK := Color("#402423")
const STEEL := Color("#31434a")
const RAIL := Color("#683523")
const CLAY := Color("#a9341a")
const JAMB := 1.354

var level := 0
var hall: Node3D
var overhead: Node3D
var stairs: Stairs
var gate: Array[Node3D] = []
var wings: Array[Node3D] = []
var front: Array[Node3D] = []
var status: Array[MeshInstance3D] = []
var slot_pips: Array[MeshInstance3D] = []
var glow: Array[OmniLight3D] = []
var _palette: Dictionary
var _pattern := 0
var _lower: Color
var _upper: Color
var _cottage := false


func _part(host: Node3D,title: String) -> Node3D:
	var p := Node3D.new()
	p.name = title
	host.add_child(p)
	return p


func build(storey: int,home,palette: Dictionary) -> void:
	level = storey
	name = "Landing%d"%(level+1)
	_palette = palette
	_pattern = home.seed_id+(level*17)
	_lower = SHADE[_pattern%SHADE.size()]
	_upper = UPPER[(_pattern/33)%UPPER.size()]
	_cottage = home.catalog.floors==1
	hall = _part(self,"Porch")
	hall.position.y = level*Plan.STORY
	overhead = _part(hall,"Ceiling")
	stairs = Stairs.new()
	add_child(stairs)
	stairs.build(level,home.catalog.floors,palette,_lower)
	_floor()
	_post()
	for side: int in [-1,1]:
		wings.append(_part(hall,"LeftApartment" if side<0 else "RightApartment"))
		wings[-1].hide()
		front.append(_part(hall,"ClippedPanel"))
		_wall(side)
		_hinge(side,home)
		_mail_wall(side)
		_lamp(side)
	_light()


func _floor() -> void:
	var b := Kit.new()
	b.open_box(Vector3(.0,-.11,4.0),Vector3(5.72,.216,7.67),
		Kit.BOARDS if _cottage else (Kit.CHIPS if _pattern%3==0 else Kit.CHECK),
		Color("#d3a476") if _cottage else Color("#d3ad86"))
	b.box(Vector3(.0,.002,.219),Vector3(5.641,.018,.122),Kit.CHIPS,Color("#d19975"))
	for hand: int in [-1,1]:
		b.runner(Vector3(2.12*hand,.014,Plan.Z),.970,1.48,
			Kit.JAM if hand>0 else _lower.darkened(.32),false)
		b.cast(Vector3(2.625*hand,.022,1.033),1.017,1.804,.29)
		b.cast(Vector3(2.614*hand,.022,3.829),1.081,1.706,.294)
	if _pattern%2==0 or _cottage:
		b.runner(Vector3(.0,.014,3.383),2.357,2.843,Color("#ac3524"))
	else:
		for s: int in [-1,1]:
			b.box(Vector3(s*1.26,.005,3.166),Vector3(.067,.012,5.461),Kit.CHIPS,CLAY)
			b.box(Vector3(s*1.321,.005,3.166),Vector3(.045,.012,5.46),Kit.CHIPS,Kit.BUTTER)
	b.done(hall,_palette.coat,"Footing",_palette.shadow)
	b = Kit.new()
	b.open_box(Vector3(.0,Plan.STORY+.071,3.742),Vector3(5.954,.148,7.198),Kit.PLASTER,_upper)
	for s: int in [-1,1]:
		b.open_box(Vector3(s*2.716,3.258,3.78),Vector3(.201,.188,7.205),Kit.PLASTER,Kit.PARCHMENT)
		b.line(Vector3(2.584*s,3.234,.163),Vector3(s*2.584,3.234,7.279),.036,Kit.COPPER)
	b.cord(Vector3(.0,3.36,1.647),Kit.GILT,.877)
	b.done(overhead,_palette.coat,"Vault")


func _wall(hand: int) -> void:
	var angle := -hand*PI*.5
	var height := 1.318 if _cottage else 1.404
	for k in 2:
		var b := Kit.new()
		var span := 4.651 if k else 1.211
		var start := Plan.Z+Plan.WIDTH*.5 if k else Plan.Z-Plan.WIDTH*.5-span
		var offset := Vector3(hand*Plan.DOOR,.0,start+span*.5)
		b.frame(offset,angle)
		b.open_box(Vector3(.0,1.66,-.068),Vector3(span,3.41,.161),Kit.PLASTER,_upper)
		b.panel(.0,-.124,.024,span,.139+height,Kit.BOARDS if _cottage else Kit.LOWER,_lower,1)
		b.box(Vector3(.0,.087,.042),Vector3(span,.174,.114),Kit.TIMBER,RAIL)
		b.box(Vector3(.0,.176,.088),Vector3(span,.029,.049),Kit.TIMBER,Kit.COPPER)
		b.box(Vector3(.0,height,.034),Vector3(span,.064,.039),Kit.TIMBER,Kit.WALNUT)
		b.box(Vector3(.0,height+.058,.036),Vector3(span,.054,.047),Kit.TIMBER,Kit.PARCHMENT)
		if k==1:
			b.valves(Vector3(-hand*1.273,.0,.201),3.366)
			b.valves(Vector3(-hand*1.115,.0,.192),3.366,_lower.lightened(.16))
			b.radiator(Vector3(.0,.188,.154),1.337,Kit.PARCHMENT)
		else:
			b.enamel(Vector3(.0,1.657,.085),Vector2(.293,.362),STEEL)
			b.rod(Vector3(.0,1.657,.13),Vector3(.0,1.657,.187),.077,_lower,Kit.METAL,12)
			b.rod(Vector3(.0,1.657,.187),Vector3(.0,1.657,.201),.049,Kit.BUTTER,Kit.BULB,12)
			b.line(Vector3(.0,1.82,.069),Vector3(.0,3.225,.069),.012,Kit.OLD)
			b.line(Vector3(.0,3.212,.074),Vector3(hand*1.892,3.212,.074),.012,Kit.OLD)
		b.done(front[-1] if k else hall,_palette.coat,"Panelling")
	var bridge := Kit.new()
	bridge.frame(Vector3(hand*Plan.DOOR,.0,Plan.Z),angle)
	bridge.open_box(Vector3(.0,2.853,-.07),Vector3(Plan.WIDTH,1.05,.163),Kit.PLASTER,_upper)
	for s: int in [-1,1]:
		bridge.box(Vector3(s*(Plan.WIDTH*.5+.041),1.189,.043),Vector3(.129,2.377,.255),Kit.TIMBER,RAIL)
		bridge.box(Vector3(s*(Plan.WIDTH*.5+.048),1.188,.175),Vector3(.055,2.365,.031),Kit.TIMBER,Kit.OAK)
	bridge.open_box(Vector3(.0,2.368,.076),Vector3(Plan.WIDTH+.291,.156,.211),Kit.TIMBER,RAIL)
	bridge.open_box(Vector3(.0,2.443,.107),Vector3(Plan.WIDTH+.384,.069,.233),Kit.TIMBER,Kit.OAK)
	bridge.box(Vector3(.0,.036,.04),Vector3(Plan.WIDTH,.061,.346),Kit.TIMBER,Kit.OAK)
	bridge.done(hall,_palette.coat,"Lintel")


func _hinge(hand: int,home) -> void:
	var index := level*2+int(hand>0)
	var face: Dictionary = home.data(index)
	var root := _part(hall,"Apt%02d"%(index+1))
	gate.append(root)
	root.position = Vector3(Plan.DOOR*hand,.0,JAMB)
	var b := Kit.new()
	var w := Plan.WIDTH-.043
	b.frame(Vector3(.0,.0,Plan.WIDTH*.5),-hand*PI*.5)
	var tone: Color = WOOD[(index*3+_pattern)%WOOD.size()]
	b.open_box(Vector3(.0,1.176,.0),Vector3(w,2.329,.102),Kit.TIMBER,tone.darkened(.371))
	b.box(Vector3(.0,1.191,.058),Vector3(w-.096,2.218,.029),Kit.HIDE,tone)
	b.box(Vector3(.0,1.173,-.063),Vector3(w-.093,2.195,.033),Kit.TIMBER,tone.lightened(.067))
	for s: int in [-1,1]:
		b.box(Vector3(.0,1.184+s*.994,.083),Vector3(w-.179,.027,.024),Kit.METAL,Kit.COPPER)
		b.box(Vector3(s*(w*.5-.119),1.186,.083),Vector3(.027,2.023,.023),Kit.METAL,Kit.COPPER)
		b.box(Vector3(.0,1.173+s*.565,-.089),Vector3(w-.331,.914,.027),Kit.TIMBER,tone.darkened(.07))
		b.box(Vector3(.0,1.174+s*.559,-.111),Vector3(w-.397,.828,.026),Kit.TIMBER,tone.lightened(.18))
	for y: float in [.248,1.166,2.102]:
		b.rod(Vector3(-.849*hand,y-.068,.086),Vector3(-.849*hand,y+.069,.086),.027,
			Kit.GILT,Kit.METAL,8)
	var grip := Vector3(.588*hand,1.01,.106)
	b.box(grip,Vector3(.116,.261,.057),Kit.METAL,Kit.GILT)
	b.rod(grip,grip+Vector3.BACK*.118,.032,Kit.COPPER,Kit.METAL)
	b.rod(grip+Vector3.BACK*.112,grip+Vector3(-.177*hand,.0,.112),.023,Kit.GILT,Kit.METAL)
	b.rod(Vector3(.0,1.51,.059),Vector3(.0,1.51,.098),.046,Kit.GILT,Kit.METAL,10)
	b.rod(Vector3(.0,1.51,.098),Vector3(.0,1.51,.102),.027,Kit.OLD,Kit.GLASS,10)
	b.enamel(Vector3(.0,1.856,.103),Vector2(.416,.289),Kit.OLD.darkened(.26))
	b.word(root,Vector3(.0,1.864,.164),str(index+1),.207,.288,Kit.BUTTER,18.)
	b.done(root,_palette.coat,"Upholstery")
	var lamp := Kit.new()
	lamp.frame(Vector3(hand*Plan.DOOR,.0,Plan.Z),-hand*PI*.5)
	lamp.enamel(Vector3(.0,2.771,.095),Vector2(1.254,.396),_lower.darkened(.533))
	var sign_ := str(face.name).get_slice(" ",1)
	lamp.word(hall,Vector3(.0,2.783,.154),sign_.to_upper(),.13,1.063,Kit.PARCHMENT,18.)
	lamp.done(hall,_palette.coat,"Plate")
	var pip := MeshInstance3D.new()
	var lamp_mesh := SphereMesh.new()
	lamp_mesh.radius = .061
	lamp_mesh.height = .122
	lamp_mesh.radial_segments = 10
	lamp_mesh.rings = 5
	pip.mesh = lamp_mesh
	pip.position = Vector3(hand*(Plan.DOOR-.181),2.767,Plan.Z+.752)
	hall.add_child(pip)
	status.append(pip)


func _post() -> void:
	var b := Kit.new()
	b.frame(Vector3(.0,.0,.013))
	b.box(Vector3(.0,1.478,-.074),Vector3(.721,3.835,.346),Kit.PLASTER,_upper)
	b.box(Vector3(.0,.371,.036),Vector3(.774,.753,.302),Kit.LOWER,_lower)
	b.enamel(Vector3(.0,2.311,.171),Vector2(.614,.611),_lower.darkened(.24))
	b.word(hall,Vector3(.0,2.315,.225),str(level+1),.448,.436,Kit.BUTTER,28.)
	b.box(Vector3(.0,1.311,.162),Vector3(.833,1.214,.18),Kit.METAL,STEEL)
	for i in 3:
		var row := Vector3(.0,1.311+(i-1)*.365,.279)
		var c: Color = SLOT[i]
		b.box(row,Vector3(.774,.347,.065),Kit.METAL,c)
		b.box(row+Vector3(.0,.053,.035),Vector3(.527,.065,.021),Kit.METAL,c.lightened(.24))
		b.box(row+Vector3(.0,.043,.046),Vector3(.493,.039,.017),Kit.METAL,Kit.OLD)
		b.box(row+Vector3(.0,-.081,.036),Vector3(.194,.061,.023),Kit.METAL,Kit.PARCHMENT)
		b.brass(row+Vector3(.288,-.083,.046))
		var icon := MeshInstance3D.new()
		var glow_mesh := BoxMesh.new()
		glow_mesh.size = Vector3(.541,.027,.029)
		icon.mesh = glow_mesh
		icon.position = row+Vector3(.0,.108,.061)
		hall.add_child(icon)
		slot_pips.append(icon)
	b.box(Vector3(.0,1.953,.153),Vector3(.904,.054,.378),Kit.TIMBER,RAIL)
	b.cast(Vector3(.0,.017,.231),1.413,1.197,.48)
	b.done(hall,_palette.coat,"LetterBoxes",_palette.shadow)


func _mail_wall(hand: int) -> void:
	var b := Kit.new()
	b.frame(Vector3(hand*Plan.DOOR,.0,4.26),-hand*PI*.5)
	if hand<0:
		b.box(Vector3(.0,1.648,.118),Vector3(1.842,1.372,.18),Kit.METAL,STEEL)
		for row in 3:
			for i in 4:
				var p := Vector3((i-1.5)*.441,2.07-row*.433,.23)
				var tint := _lower.darkened(.041*((row*2+i)%4))
				b.box(p,Vector3(.414,.408,.062),Kit.LOWER,tint)
				b.box(p+Vector3(.0,.081,.046),Vector3(.309,.041,.02),Kit.METAL,Kit.OLD)
				b.box(p+Vector3(.0,-.086,.044),Vector3(.161,.085,.021),Kit.CLOTH,Kit.PARCHMENT)
				b.brass(p+Vector3(.137,-.111,.03),.017)
				if (13*row+i+_pattern)%5==0:
					b.box(p+Vector3(.0,.118,.062),Vector3(.24,.084,.018),Kit.CLOTH,Kit.CREAM)
	else:
		b.enamel(Vector3(-.217,1.882,.11),Vector2(1.235,.94),Kit.WALNUT)
		for i in 5:
			var p := Vector3(-.539+i%3*.33,2.071-i/3*.351,.184)
			b.box(p,Vector3(.288,.303,.015),Kit.CLOTH,Kit.CREAM if i%2 else Kit.BUTTER)
			for k in 4:
				b.box(p+Vector3(.0,.067-k*.045,.016),Vector3(.141 if k else .223,.016,.008),
					Kit.CLOTH,Kit.STOVE if k else Kit.JAM)
			b.oval(p+Vector3(.0,.123,.023),Vector3.ONE*.019,Kit.TOMATO)
	b.done(front[-1],_palette.coat,"Notice")


func _lamp(hand: int) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(5.736*hand,2.616,1.652)
	lamp.light_color = Color("#ffdbac")
	lamp.light_energy = .968
	lamp.omni_range = 5.25
	lamp.omni_attenuation = .922
	lamp.shadow_enabled = false
	hall.add_child(lamp)
	glow.append(lamp)


func _light() -> void:
	var bulb := OmniLight3D.new()
	bulb.name = "Globe"
	bulb.position = Vector3(.0,2.673,1.64)
	bulb.light_color = Color("#ffcf89")
	bulb.light_energy = .918
	bulb.omni_range = 5.819
	bulb.omni_attenuation = .972
	hall.add_child(bulb)
	glow.append(bulb)
	var sill := OmniLight3D.new()
	sill.name = "WindowBounce"
	sill.position = Vector3(-.86,2.618,-2.062)
	sill.light_color = Color("#ffecb7")
	sill.light_energy = 1.543
	sill.omni_range = 5.177
	sill.omni_attenuation = .952
	hall.add_child(sill)
	glow.append(sill)


func pose(run,focus_x: float) -> void:
	var climbing: bool = run.state=="steps"
	var here: bool = run.level==level
	var t: float = run.flight
	var y: float = run.position.y-level*Plan.STORY
	hall.visible = here and (not climbing or y>-.966)
	overhead.visible = not climbing
	stairs.pose(run.level,climbing,run.from_level,run.to_level,t)
	if not hall.visible:
		return
	for i in 2:
		var hand := -1 if i==0 else 1
		var index := level*2+i
		var angle: float = smoothstep(.0,1.,run.swing[index])
		gate[i].rotation.y = angle*hand*1.554
		if run.state=="knock" and run.flat==index:
			var age: float = maxf(.0,run.age-run._approach)
			gate[i].rotation.y += .026*hand*sin(age*38.)*exp(-2.309*age)
		front[i].visible = focus_x*hand<1.923 and not (angle>.247 and run.position.x*hand>1.26)
		wings[i].visible = angle>.002 or focus_x*hand>=1.923
		glow[i].visible = wings[i].visible
		var face: Dictionary = run.home.data(index)
		var outside: bool = face.away
		status[i].material_override = _palette.dormant if outside else (
			_palette.sleeping if face.asleep and angle<.27 else _palette.active)
		glow[i].light_color = Color("#ffdbac").lerp(Color("#8bbde6"),run.darkness if outside else .0)
		glow[i].light_energy = lerpf(.962,.425 if outside else 1.186,run.darkness)
	for i in 3:
		var lit: bool = run.favor!=null and run.favor.kind=="post" and run.favor.lane==i
		slot_pips[i].material_override = _palette.active if lit else _palette.dormant
	glow[2].light_energy = .688+.343*run.darkness
	glow[3].light_energy = 1.161-.947*run.darkness
	glow[3].light_color = Color("#ffefb4").lerp(Color("#9abfea"),run.darkness)

