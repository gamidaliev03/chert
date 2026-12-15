extends "res://core/council/tableau.gd"

const Model := preload("res://sim/council/roofs.gd")
const GRIP := Vector3(.0,.286,.023)
var spans: Node3D
var truck: Node3D
var cable: Node3D
var hook: Node3D
var panel: Node3D
var mother: Player
var neighbour: Player
var home: Array[Dictionary] = []
var cursor: MeshInstance3D
var sweep: MeshInstance3D
var sticks: Array[Node3D] = []
var seat: Seat


func dress(run: Session) -> void:
	var a: Model = run.act
	K.flooring(self,Vector3(.0,-.036,.0),Vector2(92.,74.),Color("#80758a"),Paint.PAVING)
	var b := B.new()
	for i in range(-2,3):
		K.home(b,Vector3(8.731*i,.0,-9.607+absf(i)*.65),.0,4-abs(i),K.AREAS[abs(i)],true)
		K.home(b,Vector3(8.607*i,.0,15.497),PI,3,K.AREAS[2-abs(i)],true)
		K.tree(b,Vector3(5.051*i+.72,.0,-5.863),4.972+cos(i)*2.22,true,3)
	for s: float in [-1.,1.]:
		K.home(b,Vector3(s*12.371,.0,-.601),-s*PI*.5,4,K.BRICK,true)
		for i in 3:
			K.tree(b,Vector3(s*(9.683+cos(i)*.27),.0,-.704+i*3.721),5.84+i*.486,true,i)
		_console(b,s)
	b.box(Vector3(.0,.042,.0),Vector3(14.49,.19,6.017),B.TIMBER,K.INK)
	b.box(Vector3(.0,.123,.0),Vector3(14.61,.119,6.16),B.PLASTER,K.BRICK)
	b.box(Vector3(.0,.188,.0),Vector3(14.433,.052,6.139),B.TRACK,K.GREEN)
	b.box(Vector3(.0,.228,.0),Vector3(14.31,.034,.904),B.METAL,K.DARK)
	for i in 21:
		b.box(Vector3(-6.79+i*.683,.264,.0),Vector3(.391,.058,.073),B.PLASTER,K.WHITE)
	for s: float in [-1.,1.]:
		for d: float in [-1.,1.]:
			for offset: float in [-.13,.13]:
				var foot := Vector3(s*7.317+offset,.0,d*3.364)
				b.rod(foot,foot+Vector3.UP*6.31,.052,K.GOLD,B.METAL,6)
			var base := Vector3(s*7.317,.0,d*3.364)
			b.box(base+Vector3.UP*.263,Vector3(.603,.531,.577),B.METAL,K.INK)
			for i in 9:
				var offset := .139 if i%2 else -.139
				b.beam(base+Vector3(offset,i*.71,.0),base+Vector3(-offset,(i+1)*.71,.0),.045,K.AMBER,.0,B.METAL)
		b.box(Vector3(7.317*s,6.23,.0),Vector3(.357,.143,7.12),B.METAL,K.GILT)
	for i in Model.BAYS*2:
		_block(b,i)
	b.finish(self,paint)
	_bridge()
	cursor = F.disc(self,2.242,K.MINT,1.,1,2.063)
	sweep = F.disc(self,2.672,K.MINT,.937,0,2.192,.26)
	actor.position = a.hero
	actor.rotation.y = .0
	deputy.position = a.official
	deputy.rotation.y = 1.548
	mother = person("valentina",Vector3(-4.216,.0,4.199),PI-.214)
	mother.shelter(true,true,K.RED)
	neighbour = person(plan.tenant,Vector3(3.807,.0,4.361),PI+.124)
	neighbour.hold("receipt")
	seat = Seat.new()
	add_child(seat)
	seat.build(paint,"toilet")
	seat.position = Vector3(7.189,.0,4.961)
	seat.rotation.y = PI*.649
	seat.crown.hide()
	for who: Player in [actor,deputy,mother,neighbour]:
		F.shadow(who,1.116,.832)


func _console(b: B, side: float) -> void:
	var center := Vector3(side*5.789,.0,3.422)
	b.box(center+Vector3.UP*.425,Vector3(1.383,.863,.385),B.METAL,K.INK)
	b.box(center+Vector3.UP*.906,Vector3(1.474,.133,.451),B.METAL,K.AMBER)
	b.box(center+Vector3(.0,.385,.212),Vector3(1.181,.451,.038),B.METAL,K.GOLD)
	for d: float in [-1.,1.]:
		if side<.0:
			var handle := K.node(self,center+Vector3(-.013+d*.218,.934,.0))
			var part := B.new()
			part.rod(Vector3.ZERO,Vector3.UP*.231,.027,K.INK,B.METAL,8)
			part.oval(Vector3.UP*.233,Vector3.ONE*.056,K.RED,B.METAL,8)
			part.finish(handle,paint)
			sticks.append(handle)
		b.rod(center+Vector3(d*.548,.92,.0),center+Vector3(d*.548,1.004,.0),.051,K.MINT if side<.0 else K.GOLD,B.BULB,8)


func _block(b: B, index: int) -> void:
	var p := Model.roof(index)
	var public_building := index<Model.BAYS
	var tone := K.MINT if public_building else K.GOLD
	var fill := K.TEAL if public_building else K.RUBY
	var lights := K.node(self,p)
	var lamps := B.new()
	if public_building:
		b.box(p+Vector3.DOWN*.635,Vector3(1.992,1.17,1.69),B.PLASTER,K.AREAS[index%4])
		b.box(p+Vector3(.0,-.901,.882),Vector3(.347,.551,.064),B.TIMBER,K.WOOD)
		for i in 4:
			var loc := Vector3(-.757+.504*i,-.421,.887)
			b.box(p+loc,Vector3(.339,.314,.085),B.METAL,K.INK)
			lamps.box(loc+Vector3.BACK*.052,Vector3(.23,.262,.057),B.BULB,K.LIGHT)
			if i==0 or i==3:
				b.box(p+loc+Vector3.DOWN*.502,Vector3(.339,.314,.085),B.METAL,K.INK)
				lamps.box(loc+Vector3(.0,-.5,.052),Vector3(.25,.242,.057),B.BULB,K.LIGHT)
	else:
		b.box(p+Vector3.DOWN*1.109,Vector3(2.123,.177,1.911),B.CLOTH,K.RED)
		b.rod(p+Vector3.DOWN*1.008,p+Vector3.DOWN*.62,.312,K.GOLD,B.METAL,8)
		b.rod(p+Vector3.DOWN*.621,p+Vector3.DOWN*.523,.592,K.PAPER,B.CLOTH,12)
		for s: float in [-1.,1.]:
			for v: float in [-1.,1.]:
				b.rod(p+Vector3(s*.928,-1.207,v*.759),p+Vector3(s*.928,.0,v*.746),.058,K.GOLD,B.METAL,7)
				lamps.oval(Vector3(.497*s,-.267,.744*v),Vector3.ONE*.112,K.LIGHT,B.BULB,8)
	b.box(p+Vector3.DOWN*.099,Vector3(2.203,.185,1.876),B.PLASTER,fill)
	b.box(p+Vector3.DOWN*.148,Vector3(2.245,.117,1.885),B.METAL,tone)
	lamps.finish(lights,paint)
	var board := Crest.badge(self,paint,"home" if public_building else "crown",.608,tone)
	board.position = p+Vector3.UP*.036
	board.rotation.x = -PI*.5
	var roof := _roof(tone,fill)
	roof.position = p
	home.append({"lit":lights,"badge":board,"roof":roof,"where":p})


func _roof(tone: Color, hue: Color) -> Node3D:
	var shade := K.node(self)
	var b := B.new()
	b.box(Vector3.UP*.067,Vector3(2.296,.131,1.942),B.METAL,hue)
	for v: float in [-1.,1.]:
		b.beam(Vector3(.0,.518,.0),Vector3(.0,.107,1.073*v),2.436,hue,.103,B.METAL)
		for j in range(-3,4):
			b.beam(Vector3(.393*j,.553,.0),Vector3(.393*j,.173,1.063*v),.038,tone,.034,B.METAL)
		b.box(Vector3(.0,.117,v*1.024),Vector3(2.457,.103,.087),B.METAL,tone)
	b.box(Vector3(.0,.552,.0),Vector3(2.488,.123,.127),B.METAL,tone)
	b.finish(shade,paint)
	return shade


func _bridge() -> void:
	spans = K.node(self)
	var b := B.new()
	for v: float in [-1.,1.]:
		b.box(Vector3(.0,.177,.131*v),Vector3(14.963,.104,.091),B.METAL,K.AMBER)
		b.box(Vector3(.0,.542,.131*v),Vector3(14.971,.092,.083),B.METAL,K.GOLD)
		for i in 37:
			b.beam(Vector3(-7.372+.4*i,.177,.131*v),Vector3(-7.174+.4*i,.562,.131*v),.046,K.AMBER,.0,B.METAL)
	b.finish(spans,paint)
	truck = K.node(self)
	var carriage := B.new()
	carriage.box(Vector3(.0,.279,.0),Vector3(.764,.703,.647),B.METAL,K.GOLD)
	carriage.box(Vector3(.0,.142,.0),Vector3(.796,.184,.673),B.METAL,K.INK)
	carriage.oval(Vector3.UP*.681,Vector3(.124,.112,.124),K.ROSE,B.BULB,8)
	carriage.finish(truck,paint)
	cable = K.node(self)
	var cord := B.new()
	cord.rod(Vector3.ZERO,Vector3.UP,.035,K.DARK,B.METAL,7)
	cord.finish(cable,paint)
	hook = K.node(self)
	var part := B.new()
	part.box(Vector3(.0,-.061,.0),Vector3(.379,.24,.288),B.METAL,K.GOLD)
	for side: float in [-1.,1.]:
		part.beam(Vector3(.0,-.054,.0),Vector3(side*.851,-.647,.0),.041,K.INK)
	part.finish(hook,paint)
	panel = _roof(K.PAPER,K.BLUE)


func animate(run: Session, dt: float) -> void:
	var a: Model = run.act
	var loaded := not a.complete and a.grace<.374
	var falling := a.falling
	var anchor := a.anchor
	spans.position = Vector3(.0,anchor.y,anchor.z)
	truck.position = anchor
	var diff := a.cursor+Vector3.UP*1.196-anchor
	var retract := .0
	if falling:
		retract = smoothstep(.0,.394,a.gap)
	elif a.grace>.0:
		retract = smoothstep(.0,.552,a.grace)
	if a.complete:
		retract = 1.
	hook.position = anchor+diff.lerp(Vector3.DOWN*.36,retract)
	cable.position = hook.position
	var length := anchor-hook.position
	cable.basis = Basis(Quaternion(Vector3.UP,length.normalized())).scaled_local(Vector3(1.,length.length(),1.))
	panel.position = a.cursor
	panel.visible = loaded
	panel.rotation.z = -.127*a.lag.x
	panel.rotation.x = .112*a.lag.y
	panel.scale = Vector3.ONE*maxf(.034,smoothstep(.438,.0,a.grace))
	for j in home.size():
		var here := a.bins.has(j)
		var blade: Node3D = home[j].roof
		blade.visible = here
		home[j].lit.visible = here
		home[j].badge.visible = not here
		if here:
			var t := a.clock-float(a.bins[j])
			blade.position = home[j].where+Vector3.UP*.176*absf(sin(t*13.28))*exp(-t*6.4)
	actor.lever(dt,a.stick,a.action*1.98)
	deputy.pose(.0,false,dt)
	mother.pose(.0,false,dt)
	neighbour.pose(.0,false,dt)
	if run.state=="ending":
		neighbour.position.x = lerpf(3.807,2.596,run.finale)
		neighbour.rotation.y = -.686
		neighbour.pose(1.1 if run.finale<.78 else .0,false,dt)
	else:
		neighbour.position.x = 3.807
		neighbour.rotation.y = PI+.124
	for lever in sticks:
		lever.rotation.z = -a.stick.x*.473
		lever.rotation.x = a.stick.y*.544
	actor.grips(sticks[0].to_global(GRIP),sticks[1].to_global(GRIP))
	for who: Player in [actor,deputy,mother,neighbour]:
		who.glance(to_global(a.cursor))
	cursor.position = a.target+Vector3.UP*.242
	var color := K.ROSE if a.spot<0 else (K.MINT if a.spot<Model.BAYS else K.GOLD)
	cursor.visible = not a.complete
	sweep.visible = a.spot>=0 and cursor.visible
	F.glow(cursor,ticks,.444,color)
	if sweep.visible:
		sweep.position = Model.roof(a.spot)+Vector3.UP*.114
		F.glow(sweep,ticks,1.,color)


func frame(run: Session, _dt: float) -> void:
	var a: Model = run.act
	if run.state=="opening":
		if run.phase<3.68:
			closeup(mother,Vector3(-.236,.023,2.172),43.,-.113)
		else:
			shot(Vector3(3.513,1.789,4.723),Vector3(5.927,1.203,3.843),43.,1.136)
	elif run.state=="ending":
		var row := 1.427 if a.keep else -1.866
		var z := row+(3.877 if a.keep else 2.433)
		var x := a.target.x*.718
		shot(Vector3(x+1.42,3.837,z),Vector3(x,1.029,row),48.,1.354)
	else:
		shot(Vector3(.0,12.8,11.021),Vector3(.0,1.417,.234),44.,1.531)


func signal_event(_run: Session, cue: Dictionary) -> void:
	if cue.kind in ["home","private"]:
		var public_work: bool = cue.kind=="home"
		mother.gesture("give" if public_work else "point")
		deputy.gesture("point" if public_work else "give")
		neighbour.gesture("give")

