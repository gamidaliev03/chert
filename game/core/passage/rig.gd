extends RefCounted

## Dedicated mechanisms for the work surface. Coordinates are relative to
## the counter top. +Z is towards the camera, +Y follows the street vertical.
const P := preload("res://core/passage/props.gd")
const B := P.B
const Motion := preload("res://core/passage/motion.gd")
const X := .613
const INK := P.INK
const WOOD := P.WOOD
const TEAL := P.TEAL
const BRASS := P.BRASS
const SKY := P.SKY
const WHITE := P.WHITE
const STEEL := P.STEEL
const RUBY := P.RUBY
const MARK := Color("#74f8d6")
const ALERT := Color("#ff8262")
var root: Node3D
var focus := Vector3.ZERO
var left := Vector3.ZERO
var right := Vector3.ZERO
var grip_target := Vector3.ZERO
var prop := ""
var choice := {}
var item: Node3D
var _details: Array[Node3D] = []
var _fixed: Node3D
var _timer := .0
var _still := false
var _glow: Node3D
var _ring: Node3D
var _tool: Node3D
var _lever: Node3D
var _cord: Node3D
var _paper: Node3D
var _tile: Node3D
var _stamp: Node3D
var _reward: Node3D
var _plan := {}


func make(parent: Node3D, data: Dictionary, option: Dictionary, reduced: bool) -> void:
	choice = option
	prop = str(choice.prop)
	_plan = data
	root = P.node(parent)
	root.name = "Passage_"+str(choice.verb)
	_still = reduced
	item = P.make(root,prop)
	_fixed = P.node(root)
	_fixed.name = "Workbench"
	_spotlight()
	_build()
	if data.id=="reckoning":
		var proof := P.make(root,str(data.evidence),Vector3(.635,.093,-.13),.51)
		proof.rotation = Vector3(-.36,-.53,.11)
	if data.routes:
		var pins := B.new()
		for i in data.choices.size():
			var p := Vector3(.153*(i-(data.choices.size()-1)*.5),.041,.187+.039*sin(i*1.7))
			var selected: bool = data.choices[i].verb==option.verb
			pins.rod(p,p+Vector3.UP*(.1 if selected else .047),.006,WOOD,B.TIMBER,7)
			pins.oval(p+Vector3.UP*(.1 if selected else .047),Vector3.ONE*(.032 if selected else .019),RUBY if selected else TEAL,B.METAL,8)
		pins.finish(root,P.Finish.frontage())
	_reward = P.make(root,_prize(),Vector3.ZERO,.74)
	_reward.hide()
	preview(.0)


func _prize() -> String:
	match str(choice.verb):
		"play_crane","sweep","found": return "star"
		"rush","usual": return "box"
		"promise","dodge": return "phone"
		"borrow","collect","pocket","keep_rita_share","skim": return "money"
		"walk","borrow_car","my_car": return "poster"
		"front","delegate","reverse","pay","self_pay","seat": return "boarding"
		"horn": return "helm"
		"flowers_take": return "bouquet"
		"garage_pick": return "bag"
		"linen_take": return "roll"
		"music_take": return "vinyl"
	if choice.verb in ["play_fish","depot_ride","play_print","linen_help","flowers_deliver","play_music","garage_honest","island_stamp","island_walk","island_bank"]:
		return "seal"
	if choice.note.begins_with("+") and choice.note.contains("₽"):
		return "money"
	return prop


func _spotlight() -> void:
	_ring = P.node(root)
	_glow = P.node(root)
	var border := B.new()
	var foot := B.new()
	for j in 24:
		var a := TAU*j/24.
		var span := TAU*.74/24.
		var p := Vector3(cos(a),.0,sin(a))
		var q := Vector3(cos(a+span),.0,sin(a+span))
		foot.rod(p*.19,q*.19,.009,MARK,B.BULB,5)
		var color := P.WHITE if j%2==0 else (BRASS if choice.tone>=0 else ALERT)
		border.rod(p*.194,q*.194,.012,color,B.BULB,5)
	foot.finish(_glow,P.Finish.frontage())
	border.finish(_ring,P.Finish.frontage())
	_ring.position=Vector3(.0,.026,.075)
	_glow.position=Vector3(.0,.03,.075)


func _build() -> void:
	var kind := str(choice.kind)
	var fixed := B.new()
	if kind not in ["crane","balance","fish","music","route","horn","listen","press","scoop","catch"]:
		_track(fixed)
	if kind in Motion.TOSS:
		_bins(fixed)
	elif kind in Motion.TIMING:
		_paperwork(fixed,kind)
	else:
		match kind:
			"listen":
				_phone(fixed)
			"slide":
				_paper = P.make(_fixed,"blank",Vector3(.147,.231,-.031),.87)
				_paper.rotation.x = -.17
				_clips(fixed,.128)
			"crane":
				_winch(fixed)
			"sweep":
				for i in 15:
					var leaf := P.make(_fixed,"leaf",Vector3((i-7)*.057,.056,.057+.059*sin(i)),.24)
					leaf.rotation.z = i*.43
					_details.append(leaf)
			"press":
				_press(fixed)
			"fold":
				_paper = P.make(_fixed,prop,Vector3(.0,.198,-.06),.84)
				_paper.rotation.x = -.24
			"unroll","tear","zip":
				_reveal(fixed)
			"turn":
				_knob(fixed)
			"cart","drive":
				_delivery(fixed)
			"balance":
				_basket(fixed)
			"catch":
				_flowers(fixed)
			"fish":
				_fishing(fixed)
			"horn":
				_ship(fixed)
			"route":
				_tool = P.make(_fixed,"stamp",Vector3.ZERO,.83)
	fixed.finish(_fixed,P.Finish.frontage())


func _track(b: B) -> void:
	b.box(Vector3(.0,.043,.164),Vector3(1.41,.066,.16),B.TIMBER,INK)
	b.box(Vector3(.0,.074,.168),Vector3(1.31,.024,.109),B.METAL,STEEL)
	for j in 23:
		var x := (j-11)*.057
		b.box(Vector3(x,.043,.25),Vector3(.009,.047 if j%5==1 else .024,.006),B.METAL,WHITE)
	for s: float in [-1.,1.]:
		b.box(Vector3(.684*s,.087,.171),Vector3(.072,.14,.178),B.METAL,BRASS)


func _bins(b: B) -> void:
	var steps := int(choice.steps)
	var destinations := _destinations()
	for i in destinations.size():
		var x: float = destinations[i]*X
		var p := Vector3(x,.137,-.161)
		var paid: bool = choice.kind=="pay"
		var tint := RUBY if i==0 else (TEAL if i==1 else P.BLUE)
		b.box(p,Vector3(.273,.209,.121),B.TIMBER,tint)
		b.box(p+Vector3(.0,.058,.063),Vector3(.211,.038,.012),B.METAL,INK)
		if paid:
			b.box(p+Vector3(.0,.127,-.009),Vector3(.298,.071,.137),B.METAL,STEEL)
			P.label(b,_fixed,p+Vector3(.0,-.031,.071),"₽",.081,WHITE)
		else:
			P.round_at(b,x,p.y-.03,.026,WHITE,p.z+.066)
			b.oval(p+Vector3(.0,-.065,.068),Vector3(.046,.019,.012),WHITE,B.CLOTH,8)
		if steps>1 or paid:
			var form := "boarding" if choice.kind=="seats" else "money"
			var proof := P.make(_fixed,form,Vector3(x,.266,-.157),.42)
			proof.rotation.x=-.19
			_details.append(proof)
	if choice.kind=="seats":
		P.make(_fixed,"helm",Vector3(-.61,.258,-.181),.64)


func _destinations() -> Array:
	if choice.kind=="seats":
		return [-.56,.0,.56] if choice.verb!="surprise" else [.48,-.48]
	if choice.kind=="pay":
		return [-.46,.46]
	if choice.kind=="split":
		return [-.57,.0,.57] if choice.steps>1 else [-.41,.4]
	return [-.42,.29]


func _phone(b: B) -> void:
	b.box(Vector3(.0,.076,-.04),Vector3(.451,.118,.248),B.TIMBER,WOOD)
	b.box(Vector3(.0,.061,.089),Vector3(.372,.073,.021),B.METAL,INK)
	for i in 15:
		b.box(Vector3((i-7)*.021,.062,.104),Vector3(.009,.046,.016),B.METAL,STEEL)
	for s: float in [-1.,1.]:
		b.box(Vector3(.206*s,.184,-.11),Vector3(.134,.347,.105),B.TIMBER,INK)
		for y: float in [.115,.258]:
			P.round_at(b,.206*s,y,.061,P.BLUE,-.056)
			P.round_at(b,.206*s,y,.041,P.BLACK,-.049)
			P.round_at(b,.206*s,y,.018,BRASS,-.042)
	for j in 7:
		var cell := P.node(_fixed,Vector3((j-3)*.061,.139,.223))
		var level := B.new()
		level.box(Vector3(0.,.067,0.),Vector3(.046,.133,.027),B.BULB,MARK if j<5 else BRASS)
		level.finish(cell,P.Finish.frontage())
		_details.append(cell)


func _winch(b: B) -> void:
	for s: float in [-1.,1.]:
		var base := Vector3(.483*s,.026,-.095)
		b.rod(base,base+Vector3.UP*.853,.029,RUBY,B.METAL,8)
		for i in 6:
			b.rod(base+Vector3.UP*(.12*i+.037),base+Vector3.UP*(.12*i+.097),.032,WHITE,B.METAL,8)
	b.box(Vector3(.0,.867,-.088),Vector3(1.188,.076,.151),B.METAL,TEAL)
	b.box(Vector3(.0,.845,.002),Vector3(1.132,.019,.029),B.METAL,STEEL)
	for i in 13:
		b.oval(Vector3((i-6)*.084,.879,-.002),Vector3.ONE*.013,BRASS,B.BULB)
	b.box(Vector3(.0,.046,.021),Vector3(1.29,.08,.39),B.TIMBER,RUBY)
	for j in 4:
		var p := Vector3(-.531+j*.325,.129,.034)
		b.oval(p,Vector3(.076,.062,.083),[BRASS,P.BLUE,SKY,RUBY][j],B.CLOTH,8)
	_tool = P.node(_fixed)
	var claw := B.new()
	claw.rod(Vector3(.0,.139,.0),Vector3.ZERO,.064,STEEL,B.METAL,12,.028)
	claw.rod(Vector3(.0,.021,.0),Vector3(.0,-.015,.0),.048,RUBY,B.BULB,12)
	for s: float in [-1.,1.]:
		var half := P.node(_tool)
		var jaw := B.new()
		jaw.beam(Vector3(.0,.062,.0),Vector3(s*.103,.009,.0),.021,STEEL,.026,B.METAL)
		jaw.beam(Vector3(s*.103,.009,.0),Vector3(s*.082,-.069,.0),.021,INK,.028,B.METAL)
		jaw.finish(half,P.Finish.frontage())
		_details.append(half)
	claw.finish(_tool,P.Finish.frontage())
	_tile = P.node(_fixed)
	var cart := B.new()
	cart.box(Vector3(.0,.0,-.054),Vector3(.133,.083,.152),B.METAL,BRASS)
	cart.finish(_tile,P.Finish.frontage())
	_cord = line(_fixed,.008,INK)
	_knob(b)


func _knob(b: B) -> void:
	var p := Vector3(-.565,.087,.287)
	b.box(p,Vector3(.231,.117,.158),B.METAL,TEAL)
	b.box(p+Vector3.UP*.054,Vector3(.244,.034,.181),B.METAL,STEEL)
	_lever = P.node(_fixed,p+Vector3.UP*.059)
	var lever := B.new()
	lever.rod(Vector3.ZERO,Vector3.UP*.147,.014,INK,B.METAL,8)
	lever.oval(Vector3.UP*.148,Vector3.ONE*.048,RUBY,B.METAL,9)
	lever.finish(_lever,P.Finish.frontage())


func _press(b: B) -> void:
	for s: float in [-1.,1.]:
		b.rod(Vector3(.207*s,.09,-.114),Vector3(.207*s,.668,-.114),.024,STEEL,B.METAL,10)
	b.box(Vector3(.0,.646,-.115),Vector3(.556,.072,.098),B.METAL,TEAL)
	b.box(Vector3(.0,.073,.035),Vector3(.615,.121,.421),B.METAL,INK)
	b.box(Vector3(.0,.137,.037),Vector3(.55,.027,.402),B.METAL,STEEL)
	_tool=P.node(_fixed)
	var plate := B.new()
	plate.box(Vector3(.0,.028,.0),Vector3(.393,.054,.212),B.METAL,RUBY)
	plate.rod(Vector3(.0,.03,-.078),Vector3(.0,.317,-.078),.042,STEEL,B.METAL,10)
	plate.finish(_tool,P.Finish.frontage())
	_lever=P.node(_fixed,Vector3(-.206,.49,.16))
	var handle := B.new()
	handle.rod(Vector3.ZERO,Vector3(-.313,.0,.0),.017,STEEL,B.METAL,9)
	handle.rod(Vector3(-.312,.0,.0),Vector3(-.455,.0,.0),.031,WOOD,B.TIMBER,9)
	handle.finish(_lever,P.Finish.frontage())
	_stamp=P.make(_fixed,"star",Vector3(.0,.29,.16),.5)


func _paperwork(b: B, kind: String) -> void:
	if kind=="music":
		b.box(Vector3(.0,.235,-.014),Vector3(.65,.455,.124),B.TIMBER,WOOD)
		b.box(Vector3(.0,.237,.052),Vector3(.616,.411,.021),B.METAL,INK)
		P.round_at(b,.0,.234,.185,P.BLACK,.079)
		P.round_at(b,.232,.391,.034,STEEL,.089)
		_tool=P.node(_fixed,Vector3(.237,.39,.142))
		var arm := B.new()
		arm.beam(Vector3.ZERO,Vector3(-.139,-.185,.0),.018,STEEL,.021,B.METAL)
		arm.box(Vector3(-.139,-.185,.0),Vector3(.041,.054,.032),B.METAL,BRASS)
		arm.finish(_tool,P.Finish.frontage())
		for i in 5:
			var note := P.node(_fixed)
			var jingle := B.new()
			P.round_at(jingle,.0,.0,.021,BRASS,.0)
			jingle.box(Vector3(.017,.03,.0),Vector3(.009,.086,.011),B.BULB,BRASS)
			jingle.box(Vector3(.034,.068,.0),Vector3(.043,.014,.012),B.BULB,BRASS)
			jingle.finish(note,P.Finish.frontage())
			_details.append(note)
		return
	if kind=="scoop":
		_paper=P.make(_fixed,"pot",Vector3(.0,.192,-.017),1.17)
		_tool=P.make(_fixed,"leaf",Vector3(.0,.25,.0),.33)
		return
	if kind=="pin":
		b.rod(Vector3(-.64,.446,.0),Vector3(.64,.446,.0),.009,WHITE,B.CLOTH,6)
		for j in 2:
			b.rod(Vector3(-.64+j*1.28,.0,.0),Vector3(-.64+j*1.28,.495,.0),.023,WOOD,B.TIMBER,6)
	_tool = P.make(_fixed,"pin" if kind=="pin" else "stamp",Vector3.ZERO,.69)
	for i in int(choice.steps):
		var part := P.make(_fixed,"pin" if kind=="pin" else "seal",Vector3.ZERO,.36 if kind!="pin" else .54)
		_details.append(part)
	_clips(b,.0)


func _clips(b: B, x: float) -> void:
	for side: float in [-1.,1.]:
		b.box(Vector3(x+side*.144,.22,-.136),Vector3(.074,.379,.049),B.TIMBER,WOOD)
		b.box(Vector3(x+side*.144,.392,-.109),Vector3(.043,.086,.029),B.METAL,STEEL)


func _reveal(b: B) -> void:
	var type := "blank"
	match str(choice.verb):
		"music_take": type="vinyl"
		"walk": type="manifest"
		"garage_pick": type="leaf"
		"towel","banner": type="wash"
		"island_bank": type="credit"
		_: type="receipt"
	_paper = P.make(_fixed,type,Vector3(.0,.26,.012),.87)
	if choice.kind=="tear":
		_tool = P.make(_fixed,"scissors",Vector3.ZERO,.62)
	elif choice.kind=="zip":
		_tool = P.make(_fixed,"leaf",Vector3.ZERO,.42)
	else:
		var roller := B.new()
		_tool=P.node(_fixed)
		roller.rod(Vector3(.0,-.185,.0),Vector3(.0,.185,.0),.035,BRASS,B.TIMBER,10)
		roller.finish(_tool,P.Finish.frontage())
	b.box(Vector3(.0,.078,.0),Vector3(.642,.084,.219),B.TIMBER,WOOD)


func _delivery(b: B) -> void:
	b.box(Vector3(.0,.091,.0),Vector3(1.291,.059,.249),B.METAL,INK)
	for i in 9:
		b.box(Vector3((i-4)*.138,.124,.067),Vector3(.074,.006,.021),B.SOLID,WHITE)
	if choice.kind=="drive":
		var sign := Vector3(.43,.191,-.143)
		b.rod(sign-Vector3.UP*.081,sign+Vector3.UP*.25,.012,STEEL,B.METAL,9)
		b.box(sign+Vector3.UP*.20,Vector3(.244,.117,.029),B.METAL,P.BLUE)
		P.label(b,_fixed,sign+Vector3(.0,.204,.018),"23",.059,WHITE)
		_knob(b)
	else:
		_tool = P.node(_fixed)
		var rack := B.new()
		rack.box(Vector3(.0,.055,.0),Vector3(.354,.046,.234),B.METAL,TEAL)
		for side: float in [-1.,1.]:
			P.round_at(rack,.121*side,.014,.044,INK,.103,.042)
			P.round_at(rack,.121*side,.014,.016,STEEL,.13,.017)
		rack.beam(Vector3(-.172,.063,.0),Vector3(-.239,.277,.0),.018,STEEL,.021,B.METAL)
		rack.rod(Vector3(-.239,.273,-.063),Vector3(-.239,.273,.105),.021,WOOD,B.TIMBER,9)
		rack.finish(_tool,P.Finish.frontage())
		if prop=="pocket":
			_paper = P.make(_fixed,"chairs",Vector3.ZERO,.48)


func _basket(b: B) -> void:
	_tool = P.node(_fixed)
	var tray := B.new()
	tray.box(Vector3(.0,.0,.0),Vector3(.789,.036,.266),B.TIMBER,WOOD)
	for s: float in [-1.,1.]:
		tray.box(Vector3(.391*s,.015,.0),Vector3(.041,.068,.265),B.METAL,STEEL)
	tray.finish(_tool,P.Finish.frontage())
	if prop in ["pot","lid"]:
		for j in 4:
			var cloud:=P.node(_fixed)
			var steam := B.new()
			steam.oval(Vector3.ZERO,Vector3(.016,.026,.014),WHITE,B.SOLID,8)
			steam.finish(cloud,P.Finish.frontage())
			_details.append(cloud)
	b.box(Vector3(.0,.049,.018),Vector3(1.142,.055,.275),B.TIMBER,RUBY)


func _flowers(b: B) -> void:
	_tool=P.node(_fixed)
	var vase:=B.new()
	vase.rod(Vector3(.0,.0,.0),Vector3(.0,.166,.0),.118,P.BLUE,B.METAL,13,.153)
	vase.rod(Vector3(.0,.118,.0),Vector3(.0,.141,.0),.151,BRASS,B.METAL,13,.155)
	vase.finish(_tool,P.Finish.frontage())
	for j in 3:
		_details.append(P.make(_tool,"bun" if prop=="snacks" else "flower",Vector3(.092*(j-1),.221+.037*(j%2),.03),.43))
	b.box(Vector3(.0,.061,.038),Vector3(1.27,.043,.265),B.TIMBER,STEEL)


func _fishing(b: B) -> void:
	b.box(Vector3(.0,.063,.0),Vector3(1.17,.082,.427),B.TIMBER,WOOD)
	b.box(Vector3(.0,.109,.0),Vector3(1.083,.027,.381),B.METAL,SKY)
	for j in 3:
		b.box(Vector3(-.41+j*.304,.123,.134),Vector3(.156,.008,.041),B.BULB,WHITE)
	_lever = P.node(_fixed,Vector3(-.535,.218,.194))
	var stick := B.new()
	stick.rod(Vector3.ZERO,Vector3(.599,.344,-.073),.024,WOOD,B.TIMBER,8,.006)
	stick.rod(Vector3(-.061,-.036,.0),Vector3(.045,.027,.0),.034,TEAL,B.SOLID,8)
	P.round_at(stick,.117,.046,.046,STEEL,.045,.027)
	stick.finish(_lever,P.Finish.frontage())
	_cord = line(_fixed,.006,INK)
	_tool=P.node(_fixed)
	var cork := B.new()
	cork.rod(Vector3(.0,-.021,.0),Vector3(.0,.024,.0),.031,WHITE,B.CLOTH,8)
	cork.rod(Vector3(.0,.024,.0),Vector3(.0,.061,.0),.018,RUBY,B.BULB,9)
	cork.finish(_tool,P.Finish.frontage())


func _ship(b: B) -> void:
	b.rod(Vector3(.254,.01,.0),Vector3(.254,.7,.0),.028,STEEL,B.METAL,9)
	b.rod(Vector3(.286,.68,.0),Vector3(-.301,.68,.0),.021,BRASS,B.METAL,9)
	_cord = line(_fixed,.012,P.PAPER)
	_tool = P.node(_fixed)
	var handle := B.new()
	handle.rod(Vector3(-.109,.0,.0),Vector3(.109,.0,.0),.027,WOOD,B.TIMBER,9)
	P.Loan._ring(handle,Vector3(-.117,.0,.0),.034,.011,BRASS)
	handle.finish(_tool,P.Finish.frontage())
	_paper=P.make(_fixed,"helm",Vector3(.46,.244,-.016),.91)


static func line(parent: Node3D, radius: float, shade: Color) -> Node3D:
	var rod := P.node(parent)
	var b := B.new()
	b.rod(Vector3.ZERO,Vector3.UP,radius,shade,B.CLOTH,6)
	b.finish(rod,P.Finish.frontage())
	return rod


static func join(rod: Node3D, start: Vector3, end: Vector3) -> void:
	var delta := end-start
	if delta.length_squared()<.000001:
		rod.hide()
		return
	rod.show()
	rod.transform = Transform3D(Basis(Quaternion(Vector3.UP,delta.normalized()))*Basis.from_scale(Vector3(1.,delta.length(),1.)),start)


func preview(dt: float) -> void:
	_timer+=dt
	var bob := .0 if _still else .017*sin(_timer*2.66)
	_fixed.hide()
	_reward.hide()
	_glow.hide()
	_ring.show()
	_ring.position=Vector3(.0,.039,.08)
	_ring.rotation.y=.0 if _still else _timer*.8
	item.show()
	item.scale = Vector3.ONE*1.21
	item.position=Vector3(.0,.286+bob,.094)
	item.rotation=Vector3(-.128,.0 if _still else .139*sin(_timer*1.69),.041)
	focus=item.position
	left=Vector3(-.274,.193,.208)
	right=Vector3(.155,.231+bob,.114)
	grip_target = item.position


func play(m: Motion, dt: float, reveal: float) -> void:
	_timer+=dt
	_fixed.show()
	_glow.show()
	_ring.hide()
	item.show()
	item.rotation=Vector3(-.12,.0,.0)
	item.scale=Vector3.ONE
	item.position=Vector3(m.x*X,.245,.079)
	var impact := sin(clampf(m.age/.285,.0,1.)*PI) if m.stage=="land" else .0
	var height := .109
	var target := m.target*X
	var beat := .0 if _still else .019*sin(_timer*4.01)
	var hand_set := false
	right=Vector3(.416,.129,.143)
	match m.kind:
		"listen":
			item.position=Vector3(.0,.342,.071)
			item.scale=Vector3.ONE*1.036
			if prop=="deposit":
				item.position=Vector3(.0,.317,.069)
				item.scale=Vector3.ONE*.717
			for i in _details.size():
				var light := _details[i]
				var level := absf(sin(_timer*(5.+i)+2.73*i)*.74) if not _still and m.pressed else .16
				light.scale.y = .15+level if m.amount>(i+.04)/7. else .077
			left=Vector3(m.x*.21-.129,.234,.126)
			hand_set=true
		"slide":
			item.position=Vector3(m.x*X,.243,.099)
			item.rotation.z=-.04*m.v
			_paper.position.x=target
		"sweep":
			item.position=Vector3(m.x*X,.237,.13)
			item.rotation.z=clampf(-m.v*.066,-.23,.23)
			for i in _details.size():
				var part := _details[i]
				var side := 1. if m.count==0 else -1.
				var original := (i-7)*.057
				var swept := maxf(original*side,minf(.574,item.position.x*side+.06))
				part.position.x = swept*side
				part.position.y = .073+absf(sin((swept-original*side)*5.+i*.71))*.055
				part.rotation.z = i*1.397+swept*3.12
		"crane":
			height=.087
			item.position=Vector3(target,.196,.071)
			item.scale=Vector3.ONE*.75
			_tile.position=Vector3(m.x*X,.844,.016)
			_tool.position=Vector3(m.cursor()*X,.517-.261*m.y,.072)
			_tool.rotation.z=m.swing
			_lever.rotation.z=-m.v*.21
			left=_lever.transform*(Vector3.UP*.148)
			hand_set=true
			join(_cord,_tile.position,_tool.position+Vector3.UP*.123)
			for i in 2:
				_details[i].rotation.z = (-1. if i==0 else 1.)*(.34-.46*smoothstep(.42,.55,m.age) if m.stage=="winch" else .27)
			if m.success:
				item.position=_tool.position+Vector3(.0,-.091,.0)
		"press":
			var depth := m.amount if m.stage!="land" else lerpf(m.amount,.0,smoothstep(.094,.27,m.age))
			item.position=Vector3(.0,.248,.039)
			item.scale=Vector3.ONE*.711
			_tool.position=Vector3(.0,.55-.191*depth,.012)
			_lever.rotation.z=-.19+depth*.99
			_stamp.position.y=_tool.position.y-.04
			_stamp.rotation.x=-.22
			left=_lever.transform*Vector3(-.39,.0,.0)
			hand_set=true
			target=.0
		"cart","drive":
			item.position=Vector3(m.x*X,.235,.055)
			item.scale=Vector3.ONE*.85
			item.rotation.z=m.swing
			if m.kind=="cart":
				_tool.position=Vector3(m.x*X,.152,.084)
				item.position.y=.334
				item.scale=Vector3.ONE*.76
				left = _tool.position+Vector3(-.238,.273,.052)
				left.x=minf(-.113,left.x)
				if _paper:
					_paper.position=item.position+Vector3(.0,-.039,-.041)
					item.position+=Vector3(.0,.027,.12)
				hand_set=true
			else:
				_lever.rotation.z=-m.v*.21
				left=_lever.transform*(Vector3.UP*.148)
				hand_set=true
		"turn":
			item.position=Vector3(.0,.283,.067)
			item.rotation.z=m.rotation
			if prop in ["picnic","wash"]:
				item.rotation=Vector3(-.046,m.rotation,.0)
			_lever.rotation.z=sin(m.rotation)*.47
			left=_lever.transform*(Vector3.UP*.148)
			hand_set=true
			target=.0
		"fold":
			var progress := m.amount
			var direction := -1. if m.count%2 else 1.
			item.position=Vector3(.138*cos(PI*progress)*direction,.26,.078+.107*sin(PI*progress))
			item.rotation.y=PI*progress*direction
			item.scale=Vector3(.63,.84,1.)
			_paper.position.x=-.103*direction
			_paper.scale=Vector3(.63,.84,1.)
		"unroll","tear","zip":
			item.position=Vector3(m.x*.244,.253,.114)
			var opened := m.amount
			_paper.position.x=-.17*opened
			if m.kind=="unroll":
				item.rotation.y=-.317*opened
				item.position.x=.142*opened
				_tool.position=Vector3(item.position.x-.181,.258,.119)
			elif m.kind=="tear":
				_tool.position=Vector3(.0,.435-opened*.327,.176)
				_tool.rotation.z=PI
				_paper.position.x=-.158*opened
				item.position.x=.158*opened
				item.rotation.z=-.148*opened
			else:
				item.position=Vector3(.0,.225,.094)
				_paper.position=Vector3(.0,.212+.223*opened,.078)
				_paper.rotation.z=.89*opened
				_tool.position=Vector3(m.x*.242,.294,.196)
		"stamp","seal","punch","pin":
			item.position=Vector3(.0,.239,.014)
			item.scale=Vector3(1.66 if m.kind=="pin" else 1.3,.91,.74)
			if m.kind=="pin":
				item.position.y=.305
			_tool.position=Vector3(m.x*X,.51-.185*impact,.151)
			_tool.rotation.x=.23
			for j in _details.size():
				var imprint := _details[j]
				imprint.visible = j<m.count or (j==m.count and m.success and m.stage=="land" and m.age>.131)
				if not imprint.visible:
					continue
				var offset := .0
				if m.steps==2:
					offset = (-.079 if j==0 else .079)
				elif m.steps==3:
					offset = (j-1)*(.24 if m.kind=="pin" else .124)
				imprint.position=Vector3(offset,.408 if m.kind=="pin" else .235,.09)
				imprint.rotation.z=.18*((j%2)-.5)
			left=_tool.position+Vector3(-.036,.052,.026)
			left.x = minf(-.106,left.x)
			hand_set=true
		"scoop":
			item.position=Vector3(m.x*.213,.352+m.y*.11-.081*impact,.135)
			item.rotation.z=.42*m.x
			_tool.position=item.position+Vector3(-.05,-.061,.0)
			_tool.visible=m.stage=="land" and m.success
			target*=.41
		"music":
			item.position=Vector3(.0,.236,.104)
			item.rotation=Vector3(.0,.0,.09*sin(m.rotation) if prop=="speakers" else -m.rotation)
			_tool.rotation.z=-.23+.28*impact
			for j in _details.size():
				var note := _details[j]
				var u := fmod(.71*_timer+j*.2,1.)
				note.visible = not _still and m.count>=j-1
				note.position=Vector3(-.33+.14*j,.407+.181*u,.062)
				note.rotation.z=.14+.35*sin(_timer*5.2+j)
				note.scale=Vector3.ONE*maxf(.01,sin(u*PI))
			right=_tool.position+Vector3(.018,-.01,.025)
			left=Vector3(-.142,.316-.051*impact,.115)
			hand_set=true
		"fish":
			height=.138
			item.position=Vector3(m.swing*.68,.118+.315*m.amount,.063)
			item.rotation.z=sin(_timer*6.+m.amount)*.14-.49*m.amount
			item.scale=Vector3.ONE*.776
			_tool.position=item.position+Vector3(.123,.082,.0)
			_lever.rotation.z=m.x*.144+.18*m.amount
			join(_cord,_lever.transform*Vector3(.599,.344,-.073),_tool.position)
			left=_lever.position
			hand_set=true
			target = _tool.position.x
		"balance":
			_tool.position=Vector3(-.109+m.amount*.218,.239+m.y,.118)
			_tool.rotation.z=m.swing
			item.position=_tool.transform*Vector3(.0,.198,.0)
			item.scale=Vector3.ONE*.91
			item.rotation.z=m.swing
			for j in _details.size():
				var cloud:=_details[j]
				var u:=fmod(_timer*.68+.25*j,1.)
				cloud.visible=not _still
				cloud.position=item.position+Vector3(-.12+.072*j+.022*sin(u*TAU),.136+u*.197,.0)
				cloud.scale=Vector3.ONE*maxf(.012,sin(u*PI))
			left=_tool.transform*Vector3(-.387,.012,.0)
			left.x=minf(-.082,left.x)
			right=_tool.transform*Vector3(.387,.012,.0)
			right.x=maxf(.082,right.x)
			hand_set=true
		"catch":
			_tool.position=Vector3(m.x*X,.103,.109)
			item.position=Vector3(target,.267+.395*m.y,.117)
			item.scale=Vector3.ONE*.59
			item.rotation.z=m.age*2.5
			for j in _details.size():
				_details[j].visible=j<m.count
			left = _tool.position+Vector3(-.12,.061,.012)
			left.x=minf(-.099,left.x)
			hand_set=true
		"throw","pay","split","seats":
			var flight := m.stage in ["flight","land"]
			var t := m.amount if flight else .0
			var origin := -.386 if m.kind=="throw" else .0
			item.position = Vector3(m.x*X if flight else origin,.254+.263*m.y,.281-.397*t)
			item.scale=Vector3.ONE*(.77-.35*t)
			item.rotation.z=m.rotation if m.kind=="throw" else -.09
			item.rotation.x=-.63*t
			for j in _details.size():
				var paid := false
				for i in m.count:
					var recipient := _recipient(m,i)
					if absf(_details[j].position.x-recipient*X)<.089:
						paid=true
				_details[j].visible=paid
			left=Vector3(lerpf(-.27,-.148,t),.223+beat+.09*m.y,.302-.18*t)
			right=Vector3(.345,.272,-.015)
			hand_set=true
		"horn":
			item.position=Vector3(-.041,.511,.0)
			item.rotation.z=.361*m.amount*sin(_timer*15.)
			_tool.position=Vector3(-.23,.444-.297*m.amount,.17)
			join(_cord,item.position+Vector3(-.122,-.011,.0),_tool.position)
			left=_tool.position+Vector3(-.041,.0,.0)
			right=_paper.position+Vector3(.165,.065,.0)
			hand_set=true
			target=-.232
		"route":
			item.position=Vector3(.0,.267,.011)
			_tool.position=Vector3(-.211,.546-.324*m.amount,.129)
			_tool.rotation.x=.31
			left=_tool.position+Vector3(-.019,.046,.0)
			hand_set=true
			target=-.225
	if not hand_set:
		left=Vector3(clampf(item.position.x-.126,-.55,-.117),maxf(.13,item.position.y-.043),item.position.z+.043)
		if item.position.x>.104:
			right=item.position+Vector3(.094,-.056,.033)
	if m.stage=="land" and not m.success and not _still:
		item.rotation.z+=.12*impact*sin(31.*m.age)
	_glow.position = Vector3(target,height,.048)
	_glow.scale = Vector3.ONE*(.71+.22*float(m.aligned())+beat*.79)
	_glow.rotation.y=.0 if _still else _timer*1.18
	focus = item.position
	grip_target = _glow.position
	if reveal>.0:
		_finish(reveal)


func _recipient(m: Motion, i: int) -> float:
	if m.steps==1:
		return m.target
	match m.verb:
		"together","fair":return float([-.56,.0,.56][i])
		"keep_rita_share":return -.57 if i==0 else .0
		"self_pay","surprise":return .46 if i==0 else -.46
	return m.target


func _finish(time: float) -> void:
	var turn := smoothstep(.0,.79,time)
	var pocket: bool = choice.tone<0
	var take: bool = pocket or choice.verb in ["borrow_car","my_car","walk","rush","usual","list","play_crane","sweep","flowers_take","garage_pick","music_take","linen_take"]
	_reward.show()
	_fixed.visible = time<.18
	item.visible=false
	_glow.hide()
	_reward.position=Vector3(lerpf(.0,-.337 if take else .337,turn),.28+.073*sin(PI*turn)-(.173*turn if pocket else .0),.256)
	_reward.rotation=Vector3(-.17,-.34*turn if take else .32*turn,.128*sin(turn*PI))
	_reward.scale=Vector3.ONE*lerpf(.51,1.,smoothstep(.0,.21,time))
	left=Vector3(minf(-.112,_reward.position.x-.071),_reward.position.y-.037,.267)
	right=Vector3(maxf(.112,_reward.position.x+.071),_reward.position.y-.033,.254)
	focus=_reward.position


func release() -> void:
	if is_instance_valid(root):
		root.hide()
		root.queue_free()
	_details.clear()
