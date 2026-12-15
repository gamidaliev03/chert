extends "res://core/council/tableau.gd"
# The press can put an official or someone close to the mayor in the same
# gold frame. A real second subject steps in after each exposure.
const Act := preload("res://sim/council/flash.gd")
const HANDLE := Vector3(.284,-.016,.172)
const Parade := preload("res://core/council/parade.gd")
var crew: Array[Player] = []
var producer: Player
var booth := Parade.new()
var cam: Node3D
var lens: Node3D
var ball: Node3D
var beam: MeshInstance3D
var badges: Array[Node3D] = []
var pads: Array[MeshInstance3D] = []
var shroud: MeshInstance3D
var flash: OmniLight3D
var witness: Player
var live := false


func dress(run: Session) -> void:
	K.flooring(self,Vector3(.0,-.032,.0),Vector2(90.,71.),K.CREAM,Paint.PAVING)
	var b := B.new()
	for i in range(-2,3):
		K.home(b,Vector3(8.637*i,.0,-10.6),.0,2+abs(i),K.AREAS[abs(i)])
		K.home(b,Vector3(8.637*i,.0,14.68),PI,3-abs(i)%2,K.AREAS[2-abs(i)])
		K.tree(b,Vector3(4.552*i,.0,-7.91),5.553+sin(i)*1.9,true,i+3)
	for d: float in [-1.,1.]:
		for i in 3:
			K.home(b,Vector3(14.32*d,.0,-4.608+i*7.883),-d*PI*.5,3,K.AREAS[i],true)
			K.tree(b,Vector3(10.681*d,.0,4.349*i-3.716),5.741,true,i)
	K.pennants(b,Vector3(-12.,4.69,-3.287),Vector3(12.,4.69,-3.287),.796,33,.488)
	b.box(Vector3(.0,-.186,.0),Vector3(10.846,.384,3.519),B.TIMBER,K.WOOD)
	b.box(Vector3(.0,.0,.0),Vector3(10.966,.041,3.552),B.METAL,K.PLUM)
	for d: float in [-1.,1.]:
		var fill := K.TEAL if d<.0 else K.RUBY
		var hue := K.MINT if d<.0 else K.GOLD
		for j in 8:
			b.box(Vector3((.378+j*.64)*d,1.567,-1.763),Vector3(.642,3.167,.294),B.METAL,fill if j%2 else fill.darkened(.116))
			b.box(Vector3((.067+j*.64)*d,1.333,-1.591),Vector3(.047,2.666,.083),B.METAL,fill.lightened(.249))
			b.oval(Vector3((.378+j*.64)*d,2.767,-1.524),Vector3(.076,.092,.094),K.LIGHT,B.BULB,8)
		b.box(Vector3(d*2.698,1.073,-1.564),Vector3(5.246,.131,.114),B.METAL,hue)
		b.box(Vector3(d*2.698,2.818,-1.564),Vector3(5.301,.072,.119),B.METAL,hue)
		b.box(Vector3(d*5.317,1.177,-1.638),Vector3(.237,4.168,.746),B.TIMBER,K.INK)
		var s := Vector3(2.631*d,2.346,-1.543)
		b.box(s,Vector3(3.682,.615,.146),B.METAL,K.INK)
		b.sign_text(self,s+Vector3(d*.134,.0,.113),"СМЕТАНИН" if d<.0 else "СВОИ",.302,hue)
		Crest.icon(b,"hall" if d<0. else "heart",s+Vector3(-1.591*d,.0,.138),.228,hue,K.INK)
		var leg := Vector3(5.863*d,.0,1.241)
		b.rod(leg,leg+Vector3.UP*3.061,.061,K.INK,B.METAL,9)
		b.rod(leg+Vector3.UP*2.954,leg+Vector3(-d*.526,2.771,.0),.371,K.INK,B.METAL,12,.192)
		b.rod(leg+Vector3(-d*.546,2.769,.0),leg+Vector3(-d*.603,2.731,.0),.202,K.LIGHT,B.BULB,10)
		Parade.booth(b,Vector3(8.91*d,.0,-1.217),-d,4 if d<.0 else 2)
		var mark := F.disc(self,1.76,hue,.851,0,1.476,.643)
		pads.append(mark)
		badges.append(Crest.badge(self,paint,"hall" if d<0. else "heart",.161,hue))
	# Dolly track
	for z: float in [3.51,3.873]:
		b.box(Vector3(.0,.019,z),Vector3(10.449,.059,.074),B.METAL,K.INK)
	for i in 14:
		b.box(Vector3(-4.901+i*.752,.0,3.703),Vector3(.205,.051,.798),B.TIMBER,K.WOOD)
	b.box(Vector3(.0,3.219,-1.682),Vector3(11.136,.176,.732),B.METAL,K.GOLD)
	b.box(Vector3(.0,3.73,-1.66),Vector3(6.591,.874,.472),B.METAL,K.INK)
	b.sign_text(self,Vector3(.0,3.731,-1.396),"Б Р О Д    •    Н О В О С Т И",.396,K.WHITE)
	b.rod(Vector3(.0,.0,-1.391),Vector3(.0,2.523,-1.391),.072,K.INK,B.METAL,7)
	K.arc(b,Vector3(.0,1.381,-1.321),Vector2.ONE*.752,.113,K.GOLD)
	K.star(b,Vector3(.0,1.382,-1.269),.609,K.GOLD,.0)
	b.finish(self,paint)
	booth.wheel(self,paint,Vector3(-12.24,.0,-11.714),.917,.638)
	spectator("lida",Vector3(-5.914,.0,.513),-2.423,"phone","")
	spectator("driver_kostya_yard",Vector3(-6.441,.0,.063),-2.287,"","chant")
	spectator("mikhailych",Vector3(-6.78,.0,1.584),-1.383,"phone","")
	producer = person("olya",Vector3(1.346,.0,2.182),1.196)
	for id: String in run.plan.friends:
		var model := person(id)
		crew.append(model)
		F.shadow(model,1.112,.884)
	if producer not in crew:
		F.shadow(producer,1.161,.873)
	F.shadow(deputy,1.156,.879)
	F.shadow(actor,1.317,.862)
	actor.rotation.y = .0
	beam = F.disc(self,1.719,K.PAPER,.707,1,2.952)
	shroud = F.disc(self,1.163,K.ROSE,.66,0,.866,.764)
	ball = K.balloon(self,paint,K.RED)
	ball.scale = Vector3.ONE*1.727
	var ribbon := B.new()
	K.star(ribbon,Vector3(.0,.0,.289),.142,K.LIGHT,.0)
	ribbon.finish(ball,paint)
	_tripod()
	flash = OmniLight3D.new()
	add_child(flash)
	flash.omni_range = 4.23
	flash.light_color = Color("#fff7d8")
	flash.hide()


func _tripod() -> void:
	cam = K.node(self)
	var stand := B.new()
	stand.box(Vector3(.0,.118,.0),Vector3(.692,.132,.561),B.METAL,K.INK)
	for s: float in [-1.,1.]:
		for z: float in [-1.,1.]:
			var at := Vector3(s*.32,.086,z*.231)
			stand.rod(at+Vector3.FORWARD*.038,at+Vector3.BACK*.045,.091,K.RUBY,B.METAL,7)
			stand.beam(at,Vector3.UP*1.026,.036,K.AMBER,.0,B.METAL)
	stand.rod(Vector3.UP*.792,Vector3.UP*1.337,.044,K.INK,B.METAL,8)
	stand.finish(cam,paint)
	lens = K.node(cam,Vector3.UP*1.306)
	var film := B.new()
	film.box(Vector3.ZERO,Vector3(.484,.331,.416),B.METAL,K.DARK)
	film.box(Vector3(.0,.061,.211),Vector3(.318,.184,.039),B.BULB,K.MINT)
	film.rod(Vector3.FORWARD*.127,Vector3.FORWARD*.425,.181,K.INK,B.METAL,14)
	film.rod(Vector3.FORWARD*.282,Vector3.FORWARD*.396,.192,K.GOLD,B.METAL,14)
	film.rod(Vector3.FORWARD*.424,Vector3.FORWARD*.451,.131,K.SKY,B.METAL,12)
	film.box(Vector3(.0,.261,.0),Vector3(.093,.204,.086),B.METAL,K.INK)
	film.box(Vector3(.0,.317,.0),Vector3(.22,.137,.139),B.METAL,K.INK)
	film.box(Vector3(.0,.317,-.069),Vector3(.187,.113,.069),B.BULB,K.WHITE)
	film.oval(Vector3(.187,.186,.159),Vector3.ONE*.041,K.RED,B.BULB,7)
	for s: float in [-1.,1.]:
		var grip := HANDLE*Vector3(s,1.,1.)
		film.beam(grip,grip-Vector3.RIGHT*s*.052,.063,K.GOLD,.0,B.METAL)
		film.rod(grip+Vector3.DOWN*.109,grip+Vector3.UP*.107,.034,K.TEAL,B.CLOTH,8)
		film.oval(grip+Vector3.UP*.117,Vector3.ONE*.03,K.RED,B.BULB,8)
	film.finish(lens,paint)


func animate(run: Session, dt: float) -> void:
	var a: Act = run.act
	var focus := a.shutter>.0 or run.state=="ending"
	var open := run.state=="opening"
	var current := mini(a.stage,Act.SHOTS-1)
	witness = crew[current]
	var motion := .0 if focus or open or not a.started else (1.098 if not a.secondary else .443)
	var aim := to_global(a.hero+Vector3.UP*1.442)
	var stage_displacement := a.figure(1)
	deputy.position = a.official+Vector3.UP*.022
	deputy.glance(aim)
	deputy.rotation.y = PI+sin(a.reel*1.474)*.26
	deputy.pose(motion,false,dt)
	for i in crew.size():
		var subject := crew[i]
		if subject==producer and subject!=witness:
			continue
		if subject==witness:
			subject.position = stage_displacement+Vector3.UP*.022
			subject.rotation.y = PI+sin(a.reel*1.474+1.28)*.256
			subject.glance(aim)
			subject.pose(motion,false,dt)
		else:
			subject.position = Vector3(6.436+sin(i)*.356,.0,.644+i*.934)
			subject.rotation.y = 1.061
			subject.pose(.0,false,dt)
	if producer!=witness:
		producer.position = Vector3(1.55,.0,2.326) if open else Vector3(-5.57,.0,2.412)
		producer.glance(aim)
		producer.rotation.y = 2.314 if open else -1.469
		producer.pose(.0,false,dt)
	actor.position = a.hero+Vector3(.0,.0,.328)
	actor.glance(to_global(a.target))
	actor.lens(dt,absf(a.velocity),.12,a.action)
	cam.position = a.hero+Vector3(.0,.0,-.308)
	lens.rotation.y = a.velocity*-.021
	lens.rotation.x = a.contact*.376
	actor.grips(lens.to_global(HANDLE*Vector3(-1.,1.,1.)),lens.to_global(HANDLE))
	flash.position = a.cursor+Vector3(.0,.319,1.836)
	flash.visible = a.contact>.05 and not calm
	flash.light_energy = 6.9*a.contact
	beam.position = Vector3(a.x,.093,.0)
	beam.visible = not focus
	F.glow(beam,ticks,.623,K.ROSE if a.hidden else (K.MINT if a.ready() else K.PAPER))
	for j in 2:
		var point := deputy.position if j==0 else witness.position
		pads[j].position = point+Vector3.UP*.054
		var selected := a.focused==j and not a.hidden
		F.glow(pads[j],ticks,1. if selected else .17)
		badges[j].position = point+Vector3(.0,1.927+.035*sin(ticks*3.46+j),.0)
		badges[j].scale = Vector3.ONE*(1.246 if selected else 1.)
		badges[j].visible = not focus and not open
	ball.position = a.balloon()
	ball.rotation.z = -.248*cos(a.reel)
	ball.visible = not focus and not open
	shroud.visible = ball.visible
	shroud.position = ball.position*Vector3(1.,.0,1.)+Vector3.UP*.081
	booth.turn(ticks)


func frame(run: Session, _dt: float) -> void:
	var a: Act = run.act
	if run.state=="opening":
		if run.phase<4.07:
			shot(Vector3(-.827,1.578,3.035),Vector3(1.42,1.285,2.362),39.,1.137)
		else:
			shot(deputy.position+Vector3(-1.14,1.417,2.613),deputy.position+Vector3(.0,1.331,.0),38.,1.302)
	elif a.shutter>.0 or run.state=="ending":
		var picked := deputy if a.winner=="smetanin" else witness
		var point := to_local(picked.face())
		var q := a.shutter/1.73 if a.shutter>.0 else .0
		shot(point+Vector3(.0,.17,1.772+.46*q),point+Vector3(.0,-.174,.0),37.,.767)
	else:
		# The sight line is always exactly the X of the physical rail.
		shot(Vector3(a.x,2.892,7.473-a.depth),a.cursor,45.,1.263)


func signal_event(_run: Session, cue: Dictionary) -> void:
	if cue.kind=="shutter":
		var model := face(cue.id)
		if model:
			model.gesture("point")
			model.silent_reaction(.83,"anger")
		flares.spray(cue.at,K.PAPER,11,"burst")

