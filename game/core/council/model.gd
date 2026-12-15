extends "res://core/council/tableau.gd"

const Dispatch := preload("res://sim/council/shift.gd")
const LEVEL := .793
const BADGES := ["cross","home","crown","bus"]
const COLORS := [Color("#ff737a"),Color("#66e0bb"),Color("#ffc849"),Color("#6ad2ff")]
const COATS := [Color("#be3336"),Color("#168379"),Color("#aa5e20"),Color("#1e668b")]
const LEVER := Vector3(-3.477,.873,2.312)
const BUTTON := Vector3(-3.734,.873,1.989)
const GRIP := Vector3(.0,.322,.022)
const PRESS := Vector3.UP*.031
var bridge: Node3D
var knob: Node3D
var button: Node3D
var lamp: MeshInstance3D
var signs: Array[Node3D] = []
var roofs: Array[Node3D] = []
var cars: Array[Node3D] = []
var alert: Array[MeshInstance3D] = []
var glints: Array[Node3D] = []
var open_depot: Array[Node3D] = []
var reporter: Player
var chief: Player
var mama: Player
var driver: Player
var officer: Player


func dress(run: Session) -> void:
	sun.light_energy = .489
	sun.rotation_degrees = Vector3(-57.,21.,.0)
	camera.environment.ambient_light_energy = .567
	var a: Dispatch = run.act
	actor.position = a.hero
	actor.rotation.y = -.901
	deputy.position = a.official
	deputy.rotation.y = 1.387
	reporter = person("olya",Vector3(-1.489,.0,4.733),-2.773)
	chief = person("ambulance_chief",Vector3(-2.865,.0,-4.671),-2.019)
	mama = person("valentina",Vector3(-4.831,.0,1.166),-1.669)
	driver = person("driver_kostya",Vector3(-4.902,.0,-1.493),-1.985)
	officer = person("officer_lavrin",Vector3(4.971,.0,-1.861),1.976)
	for who: Player in [actor,deputy,reporter,chief,mama,driver,officer]:
		F.shadow(who,1.178,.813)
	_room()
	_avenues()
	_bridge()
	for i in 4:
		_stop(i)
		var badge := Crest.badge(self,paint,BADGES[i],.432,COLORS[i])
		badge.position = Dispatch.lane(i,3.616)+Vector3.UP*(LEVEL+.553)
		badge.rotation.x = -.817
		signs.append(badge)
		var marker := F.disc(self,1.95,COLORS[i],1.,1,1.95)
		marker.position = Dispatch.lane(i,2.651)+Vector3.UP*(LEVEL+.079)
		alert.append(marker)
		var car := _vehicle(i)
		cars.append(car)
	for i in 4:
		var office := K.node(self)
		office.rotation.y = -float(i)*PI*.5
		_small_world(office,i)
	lamp = F.disc(self,3.979,K.MINT,.916,1,3.979)
	lamp.position = Vector3.UP*(LEVEL+.078)


func _room() -> void:
	K.flooring(self,Vector3.ZERO,Vector2(41.,39.),K.CREAM,Paint.PLANKS)
	K.flooring(self,Vector3.UP*.006,Vector2(12.491,10.684),K.RUBY,Paint.CARPET)
	var b := B.new()
	for i in 4:
		b.frame(Vector3.ZERO,i*PI*.5)
		var back := Vector3(.0,.0,-7.617)
		b.box(back+Vector3.UP*2.787,Vector3(15.801,5.883,.487),B.PLASTER,K.CREAM)
		b.box(back+Vector3.UP*.707,Vector3(15.657,1.576,.594),B.TIMBER,K.WOOD)
		b.box(back+Vector3.UP*1.49,Vector3(15.657,.103,.711),B.METAL,K.AMBER)
		if i!=2:
			b.box(back+Vector3.UP*8.662,Vector3(15.801,6.182,.487),B.PLASTER,K.CREAM)
			b.box(back+Vector3.UP*5.553,Vector3(15.93,.244,.776),B.PLASTER,K.PAPER)
			b.box(back+Vector3.UP*5.264,Vector3(15.727,.096,.687),B.METAL,K.GILT)
			for j in 5:
				b.box(back+Vector3(-5.827+j*2.913,7.38,.324),Vector3(2.214,2.343,.313),B.TIMBER,K.WOOD)
				b.box(back+Vector3(-5.827+j*2.913,7.38,.495),Vector3(2.034,2.104,.161),B.METAL,K.TEAL)
				K.star(b,back+Vector3(-5.827+j*2.913,7.38,.604),.622,K.GOLD,.0)
		if i%2==0:
			for k in 4:
				var p := back+Vector3(-5.937+k*3.921,2.948,.278)
				b.box(p,Vector3(2.872,3.76,.238),B.TIMBER,K.WOOD)
				b.box(p+Vector3.BACK*.168,Vector3(2.608,3.491,.159),B.BULB,K.PAPER)
				for side: float in [-1.,1.]:
					b.box(p+Vector3(side*.45,.0,.309),Vector3(.074,3.596,.119),B.TIMBER,K.WOOD)
					b.box(p+Vector3(side*1.306,.0,.337),Vector3(.416,3.759,.26),B.METAL,K.RUBY)
				b.box(p+Vector3(.0,.634,.368),Vector3(2.472,.127,.124),B.TIMBER,K.WOOD)
				b.box(p+Vector3(.0,-1.844,.409),Vector3(3.182,.164,.686),B.PLASTER,K.PAPER)
		else:
			for k in 5:
				var p := back+Vector3(-5.846+k*2.91,1.517,.48)
				b.box(p,Vector3(2.413,3.02,.657),B.TIMBER,K.WOOD)
				b.box(p+Vector3(.0,.114,.35),Vector3(2.239,2.61,.091),B.METAL,K.INK)
				for j in 6:
					var q := p+Vector3(.0,-1.021+j*.406,.402)
					b.box(q,Vector3(2.221,.034,.188),B.TIMBER,K.CREAM)
					for m in 8:
						b.box(q+Vector3(-.964+m*.257,.172,.044),Vector3(.237,.307,.096),B.SOLID,K.PALETTE[(j+m+k)%K.PALETTE.size()])
		K.pier(b,Vector3(6.685,.0,-6.653),5.57,K.WHITE)
	b.frame(Vector3.ZERO)
	K.clock_face(b,Vector3(.0,3.913,-7.029),.765,1.742)
	b.box(Vector3(.0,2.376,-7.211),Vector3(4.416,.671,.284),B.METAL,K.INK)
	b.sign_text(self,Vector3(.0,2.411,-7.022),"Б Р О Д   •   0 1",.367,K.GOLD)
	b.finish(self,paint)


func _avenues() -> void:
	var b := B.new()
	b.rod(Vector3.UP*.042,Vector3.UP*(LEVEL-.172),4.268,K.WOOD,B.TIMBER,36)
	b.rod(Vector3.UP*(LEVEL-.239),Vector3.UP*(LEVEL-.083),4.42,K.GILT,B.METAL,32)
	b.rod(Vector3.UP*(LEVEL-.082),Vector3.UP*(LEVEL-.048),4.447,K.GOLD,B.METAL,32)
	b.rod(Vector3.UP*(LEVEL-.052),Vector3.UP*(LEVEL-.014),4.413,K.GRASS,B.FOLIAGE,36)
	K.ring(b,Vector3.UP*LEVEL,4.331,4.331,.088,K.INK,40)
	b.rod(Vector3.UP*(LEVEL-.024),Vector3.UP*(LEVEL+.019),1.873,K.SKY,B.METAL,32)
	for i in 4:
		b.frame(Vector3.UP*LEVEL,-i*PI*.5)
		b.box(Vector3(.0,.0,-3.041),Vector3(1.013,.027,2.478),B.SOLID,K.INK)
		for side: float in [-1.,1.]:
			b.box(Vector3(.526*side,.039,-3.082),Vector3(.064,.07,2.445),B.PLASTER,K.WHITE)
		for j in 6:
			b.box(Vector3(.0,.019,-1.982-j*.378),Vector3(.047,.013,.193),B.PLASTER,K.WHITE)
			if j%2==0:
				b.box(Vector3(.0,.021,-3.787-j*.089),Vector3(.873,.016,.087),B.SOLID,K.PAPER)
	b.frame(Vector3.ZERO)
	b.frame((LEVER+BUTTON)*.5,-.901)
	b.box(Vector3.DOWN*.221,Vector3(.874,.428,.421),B.METAL,K.TEAL)
	b.box(Vector3.DOWN*.027,Vector3(.901,.061,.449),B.METAL,K.GOLD)
	b.frame(Vector3.ZERO)
	b.rod(LEVER,LEVER+Vector3.UP*.033,.188,K.INK,B.METAL,12)
	b.rod(BUTTON,BUTTON+Vector3.UP*.179,.136,K.INK,B.METAL,12)
	b.finish(self,paint)
	button = K.node(self,BUTTON)
	var switch := B.new()
	switch.rod(Vector3.ZERO,Vector3.DOWN*.092,.107,K.MINT,B.BULB,12)
	switch.finish(button,paint)
	knob = K.node(self,LEVER)
	var handle := B.new()
	handle.rod(Vector3.ZERO,Vector3.UP*.25,.035,K.GOLD,B.METAL,7)
	handle.oval(Vector3.UP*.259,Vector3.ONE*.073,K.RED,B.METAL,10)
	handle.finish(knob,paint)


func _bridge() -> void:
	bridge = K.node(self,Vector3.UP*LEVEL)
	var b := B.new()
	b.rod(Vector3(.0,.0,.0),Vector3.UP*.124,.897,K.GILT,B.METAL,20)
	b.rod(Vector3.UP*.123,Vector3.UP*.146,.823,K.TEAL,B.METAL,20)
	b.box(Vector3(.0,.116,-.891),Vector3(1.086,.089,2.054),B.TIMBER,K.CREAM)
	for side: float in [-1.,1.]:
		b.box(Vector3(.496*side,.213,-1.106),Vector3(.102,.128,1.701),B.METAL,K.AMBER)
		for j in 6:
			b.oval(Vector3(.498*side,.286,-.396-.294*j),Vector3.ONE*.059,K.LIGHT,B.BULB,6)
	b.finish(bridge,paint)
	var arrow := B.new()
	Crest.icon(arrow,"arrow",Vector3.ZERO,.457,K.INK)
	var raw := K.node(bridge,Vector3(.0,.198,-1.417))
	raw.rotation.x = -PI*.5
	arrow.finish(raw,paint)


func _stop(i: int) -> void:
	var p := Dispatch.lane(i,4.088)
	var zone := K.node(self,p+Vector3.UP*LEVEL)
	zone.rotation.y = -float(i)*PI*.5
	var b := B.new()
	for side: float in [-1.,1.]:
		b.rod(Vector3(side*.677,.0,.0),Vector3(side*.677,.737,.0),.066,COATS[i],B.METAL,8)
		b.box(Vector3(side*.691,.209,-.007),Vector3(.241,.471,.222),B.PLASTER,K.WHITE)
	b.box(Vector3(.0,.76,.0),Vector3(1.656,.184,.214),B.METAL,COATS[i])
	b.finish(zone,paint)
	var lit := B.new()
	for j in 6:
		lit.oval(Vector3(-.643+.255*j,.926,.0),Vector3(.074,.101,.074),COLORS[i],B.BULB,8)
	var shine := K.node(zone)
	lit.finish(shine,paint)
	glints.append(shine)
	var barrier := K.node(zone,Vector3(-.526,.285,.0))
	var warn := B.new()
	for j in 6:
		warn.box(Vector3(.086+.177*j,.0,.0),Vector3(.179,.077,.052),B.METAL,K.RED if j%2 else K.WHITE)
	warn.finish(barrier,paint)
	open_depot.append(barrier)


func _small_world(parent: Node3D, id: int) -> void:
	var b := B.new()
	for i in 3:
		var p := Vector3(1.153+i*.856,LEVEL,-2.889+i*.765)
		var height := 1.002+sin(i*1.219+id*2.19)*.34
		b.box(p+Vector3.UP*height*.5,Vector3(.797,height,.787),B.PLASTER,K.AREAS[(i+id)%4])
		b.box(p+Vector3.UP*height,Vector3(.849,.114,.829),B.METAL,COATS[id])
		for k in 2:
			for y in 2:
				b.box(p+Vector3(-.212+k*.416,height*(.347+.297*y),.406),Vector3(.183,.139,.043),B.BULB,K.PAPER)
				b.box(p+Vector3(-.407,height*(.347+.297*y),-.192+k*.388),Vector3(.041,.144,.186),B.BULB,K.CREAM)
		if i==0:
			Crest.icon(b,BADGES[id],p+Vector3(.0,height+.242,.0),.231,COLORS[id])
	for i in 4:
		var p := Vector3(1.213+.529*i,LEVEL,-1.812+.304*i)
		b.rod(p,p+Vector3.UP*.441,.048,K.WOOD,B.TIMBER,5)
		b.oval(p+Vector3.UP*.457,Vector3(.153,.361,.177),K.LEAF if i%2 else K.LIME,B.FOLIAGE,7)
	if id==2:
		b.rod(Vector3(2.63,LEVEL,-2.416),Vector3(2.63,LEVEL+.689,-2.416),.317,K.GOLD,B.METAL,9,.092)
		K.star(b,Vector3(2.63,LEVEL+.891,-2.416),.312,K.GOLD,.0)
	b.finish(parent,paint)


func _vehicle(id: int) -> Node3D:
	var car := K.node(self)
	var b := B.new()
	b.box(Vector3(.0,.218,.0),Vector3(.591,.248,.896),B.METAL,COATS[id])
	b.box(Vector3(.0,.363,.048),Vector3(.563,.284,.741),B.METAL,K.MID)
	b.box(Vector3(.0,.511,.04),Vector3(.579,.086,.757),B.METAL,COLORS[id])
	for v: float in [-1.,1.]:
		for s: float in [-1.,1.]:
			b.rod(Vector3(s*.287,.122,.292*v),Vector3(s*.347,.122,.292*v),.113,K.INK,B.SOLID,8)
			b.oval(Vector3(.197*s,.235,.461*v),Vector3(.051,.062,.057),K.LIGHT if v<.0 else K.RED,B.BULB,6)
		b.box(Vector3(.297*v,.386,.073),Vector3(.033,.248,.048),B.METAL,COATS[id])
	b.finish(car,paint)
	var emblem := Crest.badge(car,paint,BADGES[id],.31,COLORS[id],false)
	emblem.position = Vector3(.0,.631,.0)
	emblem.rotation.x = -PI*.5
	roofs.append(emblem)
	return car


func animate(run: Session, dt: float) -> void:
	var a: Dispatch = run.act
	bridge.rotation.y = -a.turn
	knob.rotation.z = -sin(a.turn)*.47
	knob.rotation.x = cos(a.turn)*-.39
	button.position = BUTTON+Vector3.UP*(.247-.053*sin(PI*a.action/.55))
	var t := 1.-a.pulse/1.26
	for i in 4:
		var p := Dispatch.lane(i)
		var vehicle := cars[i]
		vehicle.visible = i==a.at
		if vehicle.visible:
			var mix := smoothstep(.0,.91,t) if a.locked else .0
			var lane := Dispatch.lane(a.chosen)
			var cruise := lane*(mix*4.16)
			vehicle.position = cruise+Vector3.UP*(LEVEL+.182-.137*smoothstep(.17,.56,mix))
			vehicle.rotation.y = -a.turn if not a.locked else -a.chosen*PI*.5
			roofs[i].rotation.y = -vehicle.rotation.y
			var scale_x := 1.-smoothstep(.696,1.,mix) if a.locked else (.625+.375*smoothstep(.0,.381,a.opening))
			vehicle.scale = Vector3.ONE*maxf(.002,scale_x)
		var doors: Node3D = open_depot[i]
		doors.rotation.z = smoothstep(.0,.38,t)*1.53 if a.locked and a.chosen==i else .0
		var target := a.focus==i and not a.locked
		var demand := a.at==i
		var crest := signs[i]
		crest.position = p*3.614+Vector3.UP*(LEVEL+.695+.068*sin(ticks*4.323+i))
		crest.scale = Vector3.ONE*(1.217 if demand else 1.)
		glints[i].visible = target or a.locked and a.chosen==i
		alert[i].visible = target or demand or i==2
		F.glow(alert[i],ticks,.9 if demand else .143,COLORS[i] if demand or i==2 else K.ROSE)
	F.glow(lamp,ticks,.772,COLORS[a.at])
	actor.lever(dt,a.stick,a.action*1.392)
	actor.grips(button.to_global(PRESS),knob.to_global(GRIP))
	for who: Player in [reporter,chief,mama,deputy,driver,officer]:
		who.glance(to_global(a.cursor+Vector3.UP*LEVEL))
		who.pose(.0,false,dt)


func frame(run: Session, _dt: float) -> void:
	var a: Dispatch = run.act
	if run.state=="opening":
		if run.phase<4.5:
			closeup(reporter,Vector3(1.107,.462,1.721),39.,-.107)
		else:
			closeup(deputy,Vector3(-1.634,.232,.453),42.,-.149)
	elif run.state=="ending":
		var focus := deputy if a.keep else mama
		var offset := Vector3(-2.226,1.224,1.326) if a.keep else Vector3(2.016,1.117,.938)
		closeup(focus,offset,42.,-.156)
	else:
		shot(Vector3(.0,12.466,7.126),Vector3(.0,.963,.0),44.4,1.273)


func signal_event(_run: Session, cue: Dictionary) -> void:
	if cue.kind=="home":
		for who: Player in [mama,driver,chief]:
			who.gesture("give")
	elif cue.kind=="private":
		deputy.gesture("point")
		officer.gesture("point")

