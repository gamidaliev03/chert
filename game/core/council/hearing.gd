extends RefCounted
# Four pieces of council equipment, each attached to the live simulation:
# a receipt press, the public-address system, an airborne key, two podiums.
const Table := preload("res://core/council/tableau.gd")
const K := Table.K
const F := Table.F
const B := Table.B
const Crest := Table.Crest
const Rule := preload("res://sim/council/square.gd")
var stage: Table
var sets: Array[Node3D] = []
var trays: Array[MeshInstance3D] = []
var preview: MeshInstance3D
var paper: Node3D
var head: Node3D
var arm: Node3D
var points: Array[Node3D] = []
var pickup: MeshInstance3D
var mic: Node3D
var leads: Array[MeshInstance3D] = []
var pulse: Array[Node3D] = []
var tape: Node3D
var gold: Node3D
var dash: MeshInstance3D
var dot: MeshInstance3D
var bob: MeshInstance3D
var route: Array[MeshInstance3D] = []
var poles: Array[Node3D] = []


func build(scene: Table) -> void:
	stage = scene
	for idx in 4:
		sets.append(K.node(stage))
	_receipts()
	_soundcheck()
	_hunt()
	_election()


func _sleeve(b: B, p: Vector3, q: Vector3, thickness: float, shade: Color) -> void:
	b.rod(p,q,thickness,shade,B.METAL,10)
	b.oval(p,Vector3.ONE*thickness*1.45,K.GOLD,B.METAL,8)
	b.oval(q,Vector3.ONE*thickness*1.445,K.GOLD,B.METAL,8)


func _receipts() -> void:
	var batch := B.new()
	var tray := sets[0]
	for col in [-1,0,1]:
		var p := Vector3(col*Rule.REACH,.0,Rule.STAMP)
		var pad := F.disc(tray,2.256,K.PAPER,.869,0,1.438,.481)
		pad.position = p+Vector3.UP*.139
		trays.append(pad)
		batch.rod(p+Vector3.UP*.073,p+Vector3.UP*.107,.903,K.INK,B.METAL,16)
		batch.rod(p+Vector3.UP*.104,p+Vector3.UP*.121,.798,K.PAPER,B.PLASTER,16)
		for side: float in [-1.,1.]:
			for j in 8:
				var pos := p+Vector3(side*.839,.094,-.631-j*.596)
				batch.box(pos,Vector3(.057,.057,.393),B.METAL,K.GOLD)
	preview = F.disc(tray,1.507,K.GOLD,.817,2,5.13)
	batch.finish(tray,stage.paint)
	head = K.node(tray)
	var seal := B.new()
	K.seal(seal,Vector3.ZERO,K.GOLD,.401)
	seal.finish(head,stage.paint)
	arm = K.node(tray)
	var link := B.new()
	link.rod(Vector3.ZERO,Vector3.UP,.056,K.GILT,B.METAL,9)
	link.finish(arm,stage.paint)
	paper = K.node(tray)
	var bill := B.new()
	for side: float in [-1.,1.]:
		# Two tilted sides and a paper fold above the bottom seam.
		var a := Vector3(-.392,.033,.032*side)
		var b := Vector3(.391,.033,.036*side)
		var c := Vector3(.643,.334,.261*side)
		var d := Vector3(-.657,.334,.259*side)
		var n := ((b-a).cross(c-a)).normalized()
		bill.quad(a,b,c,d,n,B.PLASTER,Vector2.ONE,K.WHITE)
		bill.quad(a,b,c,d,-n,B.PLASTER,Vector2.ONE,K.CREAM)
		bill.beam(c,d,.034,K.RED)
		var e := Vector3(.0,.738,.0)
		var u := Vector3(.329,.297,.0)
		var v := Vector3(-.307,.307,.0)
		bill.quad(u,v,e,e,Vector3.BACK*side,B.PLASTER,Vector2.ONE,K.PAPER)
	bill.rod(Vector3(.0,.434,.018),Vector3(.0,.434,.053),.091,K.RED,B.METAL,10)
	bill.finish(paper,stage.paint)


func _soundcheck() -> void:
	var gallery := sets[1]
	for j in 4:
		var theta := j*PI*.5
		var pad := K.node(gallery,Vector3(sin(theta),.0,-cos(theta))*3.11)
		var b := B.new()
		b.rod(Vector3.UP*.074,Vector3.UP*.153,.369,K.INK,B.METAL,12)
		b.rod(Vector3.UP*.143,Vector3.UP*1.203,.044,K.GOLD,B.METAL,8)
		_sleeve(b,Vector3.UP*1.183,Vector3(.0,1.491,-.162),.038,K.INK)
		b.rod(Vector3(.0,1.462,-.069),Vector3(.0,1.511,-.273),.074,K.DARK,B.METAL,8)
		b.oval(Vector3(.0,1.517,-.273),Vector3.ONE*.112,K.RED,B.CLOTH,8)
		b.finish(pad,stage.paint)
		pad.rotation.y = -theta
		points.append(pad)
		var halo := F.disc(gallery,1.919,K.MINT,1.,1)
		halo.position = pad.position+Vector3.UP*.11
		leads.append(halo)
	mic = K.node(gallery)
	var raised := B.new()
	raised.rod(Vector3.DOWN*.043,Vector3.UP*.283,.062,K.GOLD,B.METAL,8)
	raised.oval(Vector3.UP*.379,Vector3(.127,.144,.134),K.INK,B.CLOTH,9)
	raised.box(Vector3.UP*.214,Vector3(.179,.137,.169),B.METAL,K.RED)
	raised.finish(mic,stage.paint)
	pickup = F.disc(gallery,1.511,K.LIGHT,.989,2,3.613)
	for j in 4:
		var wave := K.node(gallery)
		var ring := B.new()
		K.arc(ring,Vector3.ZERO,Vector2.ONE*.29,.037,K.LIGHT if j%2 else K.MINT,.0,TAU,16,B.BULB)
		ring.finish(wave,stage.paint)
		pulse.append(wave)


func _hunt() -> void:
	var tag := sets[2]
	tape = K.node(tag)
	var b := B.new()
	for side: float in [-1.,1.]:
		var p := Vector3(side*5.203,.071,.0)
		b.rod(p,p+Vector3.UP*.199,.209,K.INK,B.METAL,10)
		b.rod(p,p+Vector3.UP*.572,.069,K.GOLD,B.METAL,8)
		b.oval(p+Vector3.UP*.651,Vector3.ONE*.139,K.ROSE,B.BULB,8)
	for k in 26:
		var x := -5.237+k*.404
		var y := .511-.194*sin(k*PI/26.)
		b.beam(Vector3(x,y,.0),Vector3(x+.406,.511-.194*sin((k+1)*PI/26.),.0),.243,K.RED,.108,B.SOLID)
		b.beam(Vector3(x+.158,y-.112,.072),Vector3(x+.299,y+.089,.072),.088,K.WHITE,.029,B.SOLID)
	b.finish(tape,stage.paint)
	dash = F.disc(tape,10.91,K.ROSE,.743,2,.463)
	dash.position.y = .115
	gold = K.node(tag)
	var cut := B.new()
	K.key(cut,Vector3.ZERO,1.123,K.GOLD)
	K.arc(cut,Vector3.UP*.321+Vector3.BACK*.036,Vector2(.371,.361),.043,K.LIGHT,.0,TAU,18,B.BULB)
	cut.finish(gold,stage.paint)
	dot = F.disc(tag,2.527,K.GOLD,1.,1)
	bob = F.disc(tag,1.481,K.LIGHT,.876,0,1.481,.228)


func _election() -> void:
	var set := sets[3]
	for i in 2:
		var s := -1. if i==0 else 1.
		var center := Vector3(Rule.REACH*s,.0,Rule.REAR)
		var tint := K.MINT if i==0 else K.GOLD
		var disc := F.disc(set,3.826,tint,1.,1)
		disc.position = center+Vector3.UP*.16
		route.append(disc)
		var pole := K.node(set,center+Vector3(.0,.0,-1.513))
		var b := B.new()
		b.rod(Vector3.UP*.043,Vector3.UP*.114,.347,K.INK,B.METAL,12)
		b.rod(Vector3.UP*.073,Vector3.UP*1.359,.065,K.GILT,B.METAL,8)
		b.finish(pole,stage.paint)
		var emblem := Crest.badge(pole,stage.paint,"home" if i==0 else "crown",.546,tint)
		emblem.position = Vector3.UP*1.983
		poles.append(pole)


func animate(run: Table.Session) -> void:
	var a: Rule = run.act
	for i in sets.size():
		sets[i].visible = i==a.wave and run.state=="live"
	if run.state!="live":
		return
	match a.wave:
		0: _stamp(a)
		1: _broadcast(a)
		2: _catch(a)
		3: _vote(a)


func _stamp(a: Rule) -> void:
	var pressing := 1.-a.action/.33
	var drop := sin(PI*clampf(pressing,.0,1.))
	head.position = a.hero+Vector3(.0,1.141-.973*drop,Rule.STAMP-Rule.SEAT)
	var joint := stage.to_local(stage.actor.palm())
	var extension := head.position+Vector3.UP*.811-joint
	arm.position = joint
	arm.basis = Basis(Quaternion(Vector3.UP,extension.normalized())).scaled_local(Vector3(1.,extension.length(),1.))
	var landing := a.ready()
	for i in trays.size():
		var selected := i==a.lane
		var hue := K.MINT if landing else K.GOLD
		F.glow(trays[i],stage.ticks,.734 if selected else .14,hue if selected else K.TEAL)
	preview.position = Vector3(a.side,.133,-1.251)
	preview.visible = a.pause<=.0 and not a._scored
	F.glow(preview,stage.ticks,.573,K.MINT if landing else K.GOLD)
	paper.visible = a.pause<=.0 and a.breath<1.
	paper.position = a.boat+Vector3.UP*.063
	paper.rotation.z = .119*sin(stage.ticks*6.16)+a.breath*TAU
	paper.rotation.y = .228*sin(stage.ticks*4.816)+a.breath*PI


func _broadcast(a: Rule) -> void:
	for j in points.size():
		var active := j==a.column
		var angle := a.lens if active else j*PI*.5
		points[j].position = Vector3(sin(angle),.0,-cos(angle))*3.11
		points[j].rotation.y = -angle
		leads[j].position = points[j].position+Vector3.UP*.154
		F.glow(leads[j],stage.ticks,a.answer if active else .0,K.MINT if active and a.ready() else (K.GOLD if active else K.MID))
	pickup.position = Vector3(sin(a.facing),.0,-cos(a.facing))*1.851+Vector3.UP*.116
	pickup.rotation.y = -a.facing
	F.glow(pickup,-stage.ticks,.57,K.MINT if a.ready() else K.GOLD)
	mic.position = stage.to_local(stage.actor.palm())
	mic.rotation.y = -a.facing
	mic.rotation.x = -.435
	for j in pulse.size():
		var link := pulse[j]
		var f := fposmod(stage.ticks*1.65+.25*j,1.)
		link.position = a.target.lerp(mic.position+Vector3.UP*.283,f)
		link.rotation.y = -a.lens
		link.scale = Vector3.ONE*(.423+.831*sin(f*PI))
		link.visible = not stage.calm and (a.answer>.0 or f<.549)


func _catch(a: Rule) -> void:
	tape.position.z = a.sail
	tape.visible = a.sail<3.873 and not a._scored and a.pause<=.0
	F.glow(dash,stage.ticks,.381)
	gold.position = a.key_position
	gold.rotation = Vector3(.0,.543*sin(stage.ticks*3.159),.315*sin(stage.ticks*4.285))
	var hand := stage.to_local(stage.actor.palm())
	if a._scored:
		gold.position = a.key_position.lerp(hand+Vector3.UP*.221,a.breath)
	gold.scale = Vector3.ONE*(1.-.559*a.breath)
	var place := a.target*Vector3(1.,.0,1.)
	dot.position = place+Vector3.UP*.165
	bob.position = place+Vector3.UP*.134
	dot.visible = not a._scored
	bob.visible = not a._scored
	F.glow(dot,stage.ticks,.914,K.MINT if a.ready() else K.GOLD)
	F.glow(bob,-stage.ticks,.732)


func _vote(a: Rule) -> void:
	for i in 2:
		var chosen := a.podium==("city" if i==0 else "throne")
		F.glow(route[i],stage.ticks,1. if chosen else .291)
		poles[i].rotation.z = sin(stage.ticks*3.16+i)*.08
		poles[i].scale = Vector3.ONE*(1.+.173*a.permission if chosen else 1.)

