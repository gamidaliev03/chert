extends Node3D

const K := preload("res://core/council/kit.gd")
const B := K.B
const HEIGHT := .659
const BAR := Vector3(.0,1.126,.584)
const GRIP := BAR+Vector3(.0,.026,.019)
var body: Node3D
var crown: Node3D
var rollers: Array[Node3D] = []
var steps: Array[Dictionary] = []
var legs := false
var ceremonial := false
var rider_height := .141
var lid: Node3D


func build(paint: Material, kind: String) -> void:
	name = "Кресло"
	legs = kind=="throne"
	ceremonial = kind!="chair"
	body = K.node(self)
	if not ceremonial:
		_rally(paint)
		rider_height = .124
		return
	if legs:
		_podium(paint)
		body.position.y = HEIGHT
		body.scale = Vector3.ONE*1.216
		rider_height = .937
	else:
		_chassis(paint)
		rider_height = .173
	_bowl(paint)
	_tapestry(paint)


func _rally(paint: Material) -> void:
	# The clerk has removed both armrests. The player can lean down to
	# accelerate without pushing his elbows through a pair of plastic rails.
	var frame := B.new()
	for i in 5:
		var a := TAU*i/5.
		var joint := Vector3(cos(a)*.302,.071,sin(a)*.302)
		frame.beam(Vector3(.0,.173,.0),joint+Vector3.UP*.051,.048,K.MID,.0,B.METAL)
		frame.rod(joint+Vector3.UP*.057,joint,.029,K.AMBER,B.METAL,7)
		var roller := K.node(self,joint)
		var part := B.new()
		part.rod(Vector3.LEFT*.041,Vector3.RIGHT*.041,.072,K.DARK,B.SOLID,10)
		part.rod(Vector3.LEFT*.043,Vector3.RIGHT*.043,.041,K.MINT,B.METAL,10)
		part.rod(Vector3(-.046,.018,.0),Vector3(.046,.018,.0),.011,K.RED,B.METAL,6)
		part.finish(roller,paint)
		rollers.append(roller)
	frame.rod(Vector3.UP*.098,Vector3.UP*.442,.069,K.INK,B.METAL,10,.053)
	frame.rod(Vector3.UP*.225,Vector3.UP*.391,.072,K.MID,B.METAL,10)
	frame.oval(Vector3(.0,.459,.031),Vector3(.348,.092,.318),K.INK,B.SOLID,14)
	frame.oval(Vector3(.0,.506,.026),Vector3(.34,.089,.297),K.TEAL,B.CLOTH,14)
	frame.beam(Vector3(.0,.397,.192),Vector3(.0,.947,.355),.084,K.INK)
	frame.oval(Vector3(.0,.824,.354),Vector3(.333,.36,.092),K.INK,B.SOLID,14)
	frame.oval(Vector3(.0,.835,.322),Vector3(.324,.331,.094),K.TEAL,B.CLOTH,14)
	K.star(frame,Vector3(.0,.857,.447),.189,K.MINT,.0)
	frame.finish(body,paint)


func _chassis(paint: Material) -> void:
	var b := B.new()
	b.box(Vector3(0.,.196,.023),Vector3(.843,.091,.847),B.METAL,K.GILT)
	b.box(Vector3(0.,.237,.023),Vector3(.873,.067,.887),B.METAL,K.GOLD)
	for s: float in [-1.,1.]:
		b.beam(Vector3(s*.371,.217,.394),BAR+Vector3.RIGHT*s*.373,.055,K.AMBER,.0,B.METAL)
	b.beam(BAR+Vector3.LEFT*.436,BAR+Vector3.RIGHT*.436,.049,K.INK)
	for s: float in [-1.,1.]:
		b.rod(BAR+Vector3.RIGHT*s*.138,BAR+Vector3.RIGHT*s*.326,.031,K.RED,B.CLOTH,8)
	for s: float in [-1.,1.]:
		for v: float in [-1.,1.]:
			var slot := Vector3(s*.36,.138,v*.329)
			var roller := K.node(self,slot)
			var part := B.new()
			part.rod(Vector3.LEFT*.063,Vector3.RIGHT*.063,.139,K.INK,B.METAL,14)
			part.rod(Vector3.LEFT*.074,Vector3.RIGHT*.074,.094,K.GOLD,B.METAL,14)
			part.rod(Vector3(0.,.0,.046)-Vector3.RIGHT*.083,Vector3.RIGHT*.083+Vector3(.0,.0,.046),.022,K.RUBY,B.METAL,8)
			part.finish(roller,paint)
			rollers.append(roller)
	b.finish(body,paint)


func _bowl(paint: Material) -> void:
	var b := B.new()
	b.oval(Vector3(.0,.287,.024),Vector3(.31,.074,.347),K.GILT,B.METAL,14)
	b.rod(Vector3(.0,.284,.019),Vector3(.0,.417,-.016),.242,K.GOLD,B.METAL,20,.211)
	b.oval(Vector3(.0,.478,-.067),Vector3(.362,.179,.403),K.AMBER,B.METAL,16)
	b.oval(Vector3(.0,.52,-.067),Vector3(.372,.127,.41),K.GOLD,B.METAL,18)
	b.oval(Vector3(.0,.567,-.067),Vector3(.293,.075,.353),K.GILT,B.METAL,16)
	K.ring(b,Vector3(.0,.614,-.067),.323,.366,.094,K.LIGHT)
	b.box(Vector3(.0,.747,.279),Vector3(.569,.484,.248),B.METAL,K.AMBER)
	b.box(Vector3(.0,1.012,.279),Vector3(.617,.083,.276),B.METAL,K.GOLD)
	b.oval(Vector3(.0,1.07,.28),Vector3(.052,.034,.046),K.CREAM,B.METAL,10)
	for s: float in [-1.,1.]:
		b.rod(Vector3(.364*s,.278,-.161),Vector3(.399*s,.89,-.214),.067,K.GILT,B.METAL,10,.034)
		b.beam(Vector3(.403*s,.894,-.347),Vector3(.349*s,.971,.237),.098,K.GOLD,.109,B.METAL)
		b.oval(Vector3(.403*s,.899,-.356),Vector3(.082,.081,.088),K.GOLD,B.METAL,10)
		b.oval(Vector3(.411*s,.949,-.039),Vector3(.057,.044,.254),K.RED,B.CLOTH,9)
	b.finish(body,paint)
	lid = K.node(body,Vector3(.0,.622,.174))
	var seat := B.new()
	seat.oval(Vector3(.0,.302,.0),Vector3(.329,.346,.059),K.GOLD,B.METAL,14)
	seat.oval(Vector3(.0,.292,-.047),Vector3(.28,.304,.059),K.RUBY,B.CLOTH,12)
	seat.finish(lid,paint)


func _tapestry(paint: Material) -> void:
	var b := B.new()
	var y := 1.26 if legs else .927
	var r := .49 if legs else .367
	var origin := Vector3(.0,y,.398)
	b.oval(origin,Vector3(r,r*1.103,.071),K.GILT,B.METAL,18)
	b.oval(origin+Vector3.FORWARD*.036,Vector3(r*.92,r*.972,.068),K.RUBY,B.METAL,16)
	K.arc(b,origin-Vector3.BACK*.097,Vector2(r*.975,r*1.061),.041,K.GOLD)
	K.arc(b,origin+Vector3.BACK*.064,Vector2(r*.791,r*.856),.067,K.AMBER)
	b.oval(origin+Vector3.BACK*.069,Vector3(r*.684,r*.719,.046),K.PLUM,B.METAL,14)
	b.sign_text(body,origin+Vector3.BACK*.129,"Б",r*.801,K.LIGHT)
	for i in 16:
		var angle := TAU*i/16.
		var pos := origin+Vector3(sin(angle)*r*.858,cos(angle)*r*.913,-.085)
		b.oval(pos,Vector3.ONE*.021,K.GOLD,B.METAL,6)
	for side: float in [-1.,1.]:
		var x := side*r
		b.beam(Vector3(x*.78,.284,.316),Vector3(x,y+.178,.42),.063,K.AMBER,.0,B.METAL)
		b.oval(Vector3(x,y+.173,.42),Vector3.ONE*.074,K.GOLD,B.METAL,8)
	b.finish(body,paint)
	crown = K.node(body,origin+Vector3.UP*(1.048*r))
	var top := B.new()
	for side: float in [-1.,1.]:
		K.arc(top,Vector3(.111*side,.021,.0),Vector2(.089,.082),.026,K.GOLD,.0,TAU,11)
	K.star(top,Vector3(.0,.077,-.011),.128,K.LIGHT,.0)
	top.finish(crown,paint)


func _podium(paint: Material) -> void:
	var frame := B.new()
	frame.rod(Vector3.UP*.394,Vector3.UP*.545,.954,K.GILT,B.METAL,14,.983)
	frame.rod(Vector3.UP*.543,Vector3.UP*.616,.994,K.PLUM,B.CLOTH,14,.994)
	frame.rod(Vector3.UP*.621,Vector3.UP*.67,1.027,K.GOLD,B.METAL,14)
	frame.box(Vector3(.0,.812,-.637),Vector3(.863,.216,.476),B.METAL,K.GILT)
	frame.box(Vector3(.0,.926,-.654),Vector3(.883,.074,.49),B.METAL,K.RED)
	for i in 6:
		var angle := i*TAU/6.
		var at := Vector3(cos(angle),.0,sin(angle))*.674
		var ankle := K.node(self,at)
		ankle.rotation.y = -angle
		var leg := B.new()
		leg.rod(Vector3(.0,.476,.0),Vector3(.297,.202,.0),.072,K.INK,B.METAL,8)
		leg.oval(Vector3(.297,.209,.0),Vector3.ONE*.119,K.GOLD,B.METAL,10)
		leg.rod(Vector3(.297,.221,.0),Vector3(.313,.074,.0),.074,K.RUBY,B.METAL,8)
		leg.oval(Vector3(.369,.077,.0),Vector3(.19,.098,.142),K.INK,B.METAL,11)
		leg.oval(Vector3(.481,.104,.0),Vector3(.103,.047,.119),K.AMBER,B.METAL,8)
		leg.finish(ankle,paint)
		steps.append({"foot":ankle,"p":at,"sign":-1. if i%2 else 1.})
		var beacon := Vector3(sin(angle+.25),.0,cos(angle+.25))*.974+Vector3.UP*.537
		frame.oval(beacon,Vector3.ONE*.064,K.LIGHT,B.BULB,7)
	frame.finish(self,paint)


func drive(spin: float, lean: float, walking := .0, speed := .0) -> void:
	# The lower caster frame belongs on the ground even in a tight turn.
	body.rotation.z = lean if legs else clampf(lean*.31,-.049,.049)
	if not ceremonial:
		body.rotation.z = .0
	for wheel in rollers:
		wheel.rotation.x = -spin
	if not legs:
		return
	var t := sin(walking)
	var step_size := minf(1.,speed*.4)
	for joint in steps:
		var amount: float = float(joint.sign)*t
		joint.foot.position = Vector3(joint.p)+step_size*Vector3(.0,maxf(.0,amount)*.131,-cos(walking)*float(joint.sign)*.212)
		joint.foot.rotation.z = amount*.213*step_size
	body.position.y = HEIGHT+step_size*.041*absf(t)
