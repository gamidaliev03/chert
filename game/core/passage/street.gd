extends RefCounted

## The courier can cross the shop threshold on foot or signal from the car.
## Neither action stops local movement. Take the current actor and furniture
## from SerialCast when the existing mission accepts the parcel or poster.
const P := preload("res://core/passage/props.gd")
const B := P.B
const Hands := preload("res://core/correspondent/hands.gd")
const DEPOT := Vector3(.0,1.009,.0)
const HEAD := Vector3(.0,2.489,.123)
const PAPER := Color("#fff1cf")
const BRASS := Color("#ffb83d")
const CREAM := Color("#e6a968")
const RED := Color("#cc3b2d")
const SEA := Color("#117579")
const INK := Color("#142f38")
const BOLT := Color("#8eb6b7")
const GLOW := Color("#80f5cf")
var root: Node3D
var actor: Node3D
var token: Node3D
var response: Node3D
var cover: Node3D
var needle: Node3D
var pan: Node3D
var clock := .0
var index := -1
var actor_id := ""
var origin := Vector3.ZERO
var destination := Vector3.ZERO
var landing := Vector3.ZERO
var flight := .0
var progress := .0
var status := ""
var _from_car := false
var _still := false
var _bell := false
var _received := false


static func scale_counter(parent: Node3D, foot: Vector3) -> Node3D:
	var stand := P.node(parent)
	stand.name = "BreadShopScales"
	stand.global_position=foot
	stand.rotation.y=PI*.5
	var b := B.new()
	b.box(Vector3(.0,.38,.0),Vector3(.85,.76,.555),B.TIMBER,SEA)
	b.box(Vector3(.0,.02,.0),Vector3(.89,.068,.6),B.TIMBER,INK)
	b.box(Vector3(.0,.733,.0),Vector3(.934,.078,.632),B.TIMBER,CREAM)
	b.box(Vector3(.0,.799,.0),Vector3(.69,.119,.431),B.METAL,RED)
	b.rod(Vector3(.0,.84,.0),Vector3(.0,.954,.0),.087,BOLT,B.METAL,10)
	b.box(Vector3(.0,.404,.298),Vector3(.573,.554,.148),B.METAL,RED)
	P.round_at(b,.0,.405,.269,INK,.386,.061)
	P.round_at(b,.0,.405,.239,PAPER,.423,.022)
	for j in 15:
		var a := (j-7)*.25
		var d := Vector3(sin(a),cos(a),.0)
		var c := Vector3(.0,.405,.437)
		b.rod(c+d*(.16 if j%2 else .184),c+d*.215,.006,RED if j==7 else INK,B.SOLID,6)
	for side: float in [-1.,1.]:
		b.box(Vector3(.375*side,.371,.291),Vector3(.039,.626,.033),B.METAL,BRASS)
	P.label(b,stand,Vector3(.0,.264,.445),"КГ",.088,INK)
	b.finish(stand,P.Finish.frontage())
	var arm := P.node(stand,Vector3(.0,.405,.452))
	arm.name="Needle"
	b=B.new()
	b.rod(Vector3.ZERO,Vector3(.0,.189,.0),.017,RED,B.BULB,6,.003)
	P.round_at(b,.0,.0,.029,BRASS,.013,.013)
	b.finish(arm,P.Finish.frontage())
	arm.rotation.z=1.56
	var top := P.node(stand,Vector3(.0,.981,.0))
	top.name="Tray"
	b=B.new()
	b.box(Vector3.ZERO,Vector3(.78,.054,.532),B.METAL,BOLT)
	for s: float in [-1.,1.]:
		b.box(Vector3(s*.371,.024,.0),Vector3(.041,.08,.521),B.METAL,INK)
	b.finish(top,P.Finish.frontage())
	_halo(stand,Vector3(.0,1.05,.0),.379)
	return stand


static func billboard(parent: Node3D, foot: Vector3, n: int) -> Node3D:
	var stand:=P.node(parent)
	stand.name="PosterStand%d" % (n+1)
	stand.global_position=foot
	var b:=B.new()
	b.rod(Vector3(.0,.048,.0),Vector3(.0,2.529,.0),.043,INK,B.METAL,8)
	b.rod(Vector3(.0,.012,.0),Vector3(.0,.167,.0),.301,INK,B.METAL,8,.206)
	for j in 5:
		b.rod(Vector3(.0,.19+j*.23,.0),Vector3(.0,.306+j*.23,.0),.047,BRASS,B.METAL,8)
	b.box(Vector3(.0,2.062,.0),Vector3(1.24,.974,.074),B.TIMBER,INK)
	b.box(Vector3(.0,2.062,.0),Vector3(1.16,.901,.091),B.TIMBER,SEA)
	for s: float in [-1.,1.]:
		for t: float in [-1.,1.]:
			b.box(Vector3(.53*s,2.062+.372*t,.0),Vector3(.116,.072,.11),B.METAL,BRASS)
			b.box(Vector3(.549*s,2.062+.347*t,.0),Vector3(.077,.139,.106),B.METAL,BRASS)
	for j in 3:
		b.rod(Vector3(.245*(j-1),1.81,-.067),Vector3(.245*(j-1),1.81,.067),.055,GLOW if j<=n else INK,B.BULB,9)
	for side in 2:
		b.sign_text(stand,Vector3(.0,2.179,.064 if not side else -.064),"0%d" % (n+1),.293,PAPER,PI*side)
	b.finish(stand,P.Finish.frontage())
	_halo(stand,Vector3(.0,2.589,.0),.411)
	return stand


static func _halo(stand: Node3D, pos: Vector3, radius: float) -> void:
	var high := P.node(stand,pos)
	high.name="Target"
	var b:=B.new()
	for j in 20:
		var a:=TAU*j/20.
		var f:=a+TAU*.795/20.
		b.rod(Vector3(cos(a),.0,sin(a))*radius,Vector3(cos(f),.0,sin(f))*radius,.021,GLOW if j%2 else BRASS,B.BULB,6)
	for s: float in [-1.,1.]:
		b.beam(Vector3(.0,.13,.0),Vector3(.194*s,.29,.0),.057,GLOW,.042,B.BULB)
	b.finish(high,P.Finish.frontage())


func _roll() -> void:
	var b:=B.new()
	token=P.node(root)
	token.name="UnrollingPoster"
	for s:float in [-1.,1.]:
		b.rod(Vector3(.48*s,.0,.0),Vector3(.59*s,.0,.0),.054,BRASS,B.TIMBER,10)
	b.rod(Vector3(-.51,.0,.0),Vector3(.51,.0,.0),.067,PAPER,B.CLOTH,10)
	for s:float in [-1.,1.]:
		b.rod(Vector3(.29*s,.0,.0),Vector3(.343*s,.0,.0),.07,RED,B.CLOTH,10)
	b.finish(token,P.Finish.frontage())
	cover=P.node(root,Vector3(.0,2.493,.0))
	for i in 2:
		var side:=P.node(cover,Vector3(.0,.0,(.081 if i==0 else -.081)))
		side.rotation.y=PI*i
		b=B.new()
		P.tile(b,.0,-.434,1.048,.856,PAPER,.0)
		P.tile(b,.0,-.106,.996,.159,RED,.013)
		P.tile(b,.0,-.769,.996,.123,SEA,.013)
		P.label(b,side,Vector3(.0,-.106,.031),"ПРОВОДЫ",.101,PAPER)
		P.label(b,side,Vector3(.0,-.77,.031),"0%d    /    03" % (index+1),.084,PAPER)
		P.round_at(b,.295,-.329,.126,BRASS,.007)
		P.tile(b,-.04,-.563,.718,.121,RED,.019)
		P.tile(b,-.052,-.467,.452,.114,INK,.02)
		P.tile(b,-.126,-.388,.246,.066,SEA,.019)
		for j in 3:
			P.round_at(b,-.187+.131*j,-.466,.031,PAPER,.028)
		for s: float in [-1.,1.]:
			b.beam(Vector3(.288*s-.041,-.591,.021),Vector3(.397*s-.041,-.491,.021),.085,RED,.024,B.CLOTH)
		b.finish(side,P.Finish.frontage())
	cover.hide()


func start(serial, who: String, point: Vector3, number: int) -> void:
	clear(serial)
	index=number
	actor_id=who
	_still=bool(serial.game.hud.reduced)
	_from_car=bool(serial.game.driving)
	var cast=serial.cast
	root=cast.pennant
	cast.pennant=null
	if not is_instance_valid(root):
		if not point.is_finite():
			return
		if index<0:
			root=scale_counter(serial.world.regions,point)
		else:
			root=billboard(serial.world.regions,point,index)
	var halo := root.get_node_or_null("Target") as Node3D
	if is_instance_valid(halo):
		halo.hide()
	actor=cast.cast.get(who)
	if is_instance_valid(actor):
		cast.cast.erase(who)
		cast.retiring=who
		actor.call("set_person_solid",false)
		if actor.is_in_group("conflict_residents"):
			actor.remove_from_group("conflict_residents")
		actor.reparent(root,true)
		actor.call("hold","")
		actor.call("gesture","receive")
	if index<0:
		token=P.make(root,"fast_box" if serial.rules.data.flags.rush_bonus else "box",Vector3.ZERO,1.43)
		needle=root.get_node("Needle")
		pan=root.get_node("Tray")
		landing=DEPOT+Vector3.UP*.203
	else:
		_roll()
		landing=HEAD
	var source := serial.game.player.visual as Node3D
	var from := source.to_global(Vector3(-.18,1.154,-.382))
	if _from_car:
		var car := serial.game.car as Node3D
		from=car.global_position+Vector3.UP*1.33+car.global_basis.x*.714
	else:
		source.call("gesture","give" if index<0 else "wave")
	origin=root.to_local(from)
	destination=landing
	if is_instance_valid(actor):
		destination=actor.position+Vector3.UP*1.191
		destination+=Vector3(destination.direction_to(landing).x,.0,destination.direction_to(landing).z)*.39
	var distance:=origin.distance_to(destination)
	flight=(.174 if _still else clampf(.352+distance*.061,.37,.851))
	clock=.0
	progress=.0
	status="flying"
	_bell=false
	_received=false
	response=P.make(root,"star",Vector3.ZERO,.79)
	response.hide()
	serial.game.sound.cue("flip" if index>=0 else "land",-17.)
	step(serial,.0)


func step(serial, delta: float) -> void:
	if status.is_empty():
		return
	if not is_instance_valid(root) or not root.is_inside_tree():
		clear(serial)
		return
	var gap:=root.global_position.distance_squared_to(serial.game.player.global_position)
	if gap>4225. or (status=="done" and gap>484.) or not serial.story.room.is_empty():
		clear(serial)
		return
	var dt:=minf(delta,.15)
	clock+=dt
	if status=="done":
		return
	var after:=maxf(.0,clock-flight)
	var t:=minf(1.,clock/flight)
	var placing:=smoothstep(.0,.29,after)
	var hit:=maxf(.0,after-.29)
	var spring:=exp(-hit*8.)*sin(hit*24.) if not _still else .0
	token.position=origin.lerp(destination,t)
	token.position.y+=(.0 if _still else .5*9.8*flight*flight*t*(1.-t))
	token.rotation.z=.0 if _still else sin(PI*t)*(.165 if index<0 else .55)
	token.rotation.y=.0 if _still else lerpf(.66,.0,t)
	if t>=1. and not _received:
		_received=true
		status="catch"
		serial.game.sound.cue("latch",-19.)
	if t>=1.:
		token.position=destination.lerp(landing,placing)
		token.position.y+=.184*4.*placing*(1.-placing)
	if placing>=1. and not _bell:
		_bell=true
		status="settle"
		var tipped: bool = (index<0 and serial.rules.data.flags.get("rush_bonus",false)) or (index==2 and serial.rules.data.flags.get("wheel",false))
		serial.game.sound.cue("earn" if tipped else ("clatter" if index<0 else "flip"),-14.)
		if is_instance_valid(actor):
			actor.call("gesture","wave" if index==2 else "nod")
			actor.call("speaking",.73,"kind")
	if index<0:
		progress=smoothstep(.0,.278,hit)
		needle.rotation.z=lerpf(1.56,-.28,progress)-.357*spring
		pan.position.y=.981-.061*spring
		if placing>=1.:
			token.position.y=landing.y-.061*spring
	else:
		progress=smoothstep(.0,.429,hit)
		if progress>.001:
			status="unroll"
			cover.show()
			cover.scale.y=progress
			token.position.y=HEAD.y-.831*progress-.034*spring
			token.rotation.x=-progress*TAU*2.
			token.visible=progress<.998
	if is_instance_valid(actor):
		actor.set_meta("look_at_point",token.global_position)
		actor.call("pose",.0,false,dt)
		if t>.58 and placing<1.:
			_arms(token.global_position)
	if _bell:
		var applause:=smoothstep(.12,.52,hit)
		response.visible=applause>.0 and hit<1.26
		response.position=Vector3(.0,1.48 if index<0 else 2.6,.0)+Vector3.UP*applause*.37
		response.scale=Vector3.ONE*maxf(.02,sin(PI*clampf((hit-.12)/1.14,.0,1.))*1.89)
		response.rotation.y=.0 if _still else TAU*smoothstep(.0,.73,hit)
		if hit>1.28:
			response.hide()
			status="done"


func _arms(p: Vector3) -> void:
	var shoulders: Array=actor.get("_arms")
	var elbows: Array=actor.get("_elbows")
	if shoulders.size()<2 or elbows.size()<2:
		return
	for i in 2:
		var at:=p+actor.global_basis.x*(1. if i else -1.)*(.23 if index<0 else .156)
		Hands.reach(actor,i,shoulders[i],elbows[i],at)
	if actor.has_method("_sync_pose") and actor.get("_skeleton")!=null:
		actor.call("_sync_pose")


func clear(serial) -> void:
	if actor_id!="" and serial.cast.retiring==actor_id:
		serial.cast.retiring=""
		if is_instance_valid(serial.story.street_people) and serial.story.street_people.has_method("reserve_serial"):
			serial.story.street_people.reserve_serial(serial.cast.cast.keys())
	if is_instance_valid(root):
		root.hide()
		root.queue_free()
	root=null
	actor=null
	actor_id=""
	token=null
	response=null
	cover=null
	needle=null
	pan=null
	status=""
