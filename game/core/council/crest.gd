extends RefCounted
# Flat enamel signs are modelled in world space. They still read without
# lettering, including when the crowd holds them above the speaker's head.
const K := preload("res://core/council/kit.gd")
const B := K.B
const RIM := .073


static func _line(b: B, p: Vector3, r: float, a: Vector2, d: Vector2, size: float, color: Color) -> void:
	b.beam(p+Vector3(a.x,a.y,.01)*r,p+Vector3(d.x,d.y,.01)*r,r*size,color,r*RIM,B.SOLID)


static func icon(b: B, key: String, p: Vector3, r: float, shade := K.INK, contrast := K.WHITE) -> void:
	match key:
		"cross":
			b.box(p,Vector3(.533,1.6,.086)*r,B.SOLID,shade)
			b.box(p+Vector3.BACK*.01*r,Vector3(1.6,.533,.086)*r,B.SOLID,shade)
		"home","hall":
			b.box(p+Vector3.DOWN*r*.18,Vector3(1.081,.939,.073)*r,B.SOLID,shade)
			b.box(p+Vector3(.0,-.417,.064)*r,Vector3(.38,.487,.065)*r,B.SOLID,contrast)
			for s: float in [-1.,1.]:
				_line(b,p,r,Vector2(.0,.715),Vector2(s*.76,.104),.235,shade)
		"bus","wheel":
			b.box(p,Vector3(1.55,.947,.103)*r,B.SOLID,shade)
			b.box(p+Vector3.UP*r*.346,Vector3(1.273,.681,.076)*r,B.SOLID,shade)
			for s: float in [-1.,1.]:
				b.box(p+Vector3(s*.298,.283,.088)*r,Vector3(.472,.425,.092)*r,B.SOLID,contrast)
				b.rod(p+Vector3(s*.423,-.545,.046)*r,p+Vector3(s*.423,-.545,.125)*r,r*.216,shade,B.SOLID,8)
				b.rod(p+Vector3(s*.564,-.22,.124)*r,p+Vector3(s*.564,-.22,.153)*r,r*.105,contrast,B.SOLID,7)
		"coin","ear":
			K.arc(b,p,Vector2.ONE*r*.687,.172*r,shade,.0,TAU,16)
			_line(b,p,r,Vector2(-.106,-.458),Vector2(-.106,.454),.141,shade)
			K.arc(b,p+Vector3(.09,.176,.0)*r,Vector2(.212,.203)*r,.119*r,shade,-PI*.5,PI*.5,8)
			_line(b,p,r,Vector2(-.107,.38),Vector2(.112,.38),.137,shade)
			_line(b,p,r,Vector2(-.108,-.025),Vector2(.11,-.025),.144,shade)
			_line(b,p,r,Vector2(-.291,-.223),Vector2(.188,-.223),.123,shade)
		"mint","note","private","phone","tv","camera","envelope":
			var panel := Vector3(.89,1.49,.088) if key=="phone" else Vector3(1.672,1.107,.088)
			b.box(p,panel*r,B.SOLID,shade)
			b.box(p+Vector3.BACK*.063*r,(panel-Vector3(.224,.23,.018))*r,B.SOLID,contrast)
			var raised := p+Vector3.BACK*.131*r
			if key in ["private","envelope"]:
				for s: float in [-1.,1.]:
					_line(b,raised,r,Vector2(.0,-.166),Vector2(s*.73,.41),.103,shade)
			elif key in ["tv","phone"]:
				for s: float in [-1.,1.]:
					_line(b,raised,r,Vector2(.0,.496 if key=="tv" else -.65),Vector2(s*.31,.897 if key=="tv" else -.65),.116,shade)
			else:
				b.rod(raised,raised+Vector3.BACK*.046*r,.29*r,shade,B.SOLID,12)
				if key=="camera":
					b.box(p+Vector3(-.333,.594,.0)*r,Vector3(.437,.16,.083)*r,B.SOLID,shade)
		"heart":
			for s: float in [-1.,1.]:
				b.rod(p+Vector3.RIGHT*s*.338*r+Vector3.UP*.157*r,p+Vector3(s*.338,.157,.099)*r,.424*r,shade,B.SOLID,12)
				_line(b,p,r,Vector2(s*.452,.084),Vector2(-s*.133,-.547),.475,shade)
		"ship":
			b.box(p+Vector3.DOWN*.265*r,Vector3(1.432,.35,.11)*r,B.SOLID,shade)
			b.box(p+Vector3(-.149,.12,.0)*r,Vector3(.82,.538,.08)*r,B.SOLID,shade)
			_line(b,p,r,Vector2(-.376,.29),Vector2(-.376,.728),.203,shade)
			_line(b,p,r,Vector2(.629,-.355),Vector2(.835,.0),.156,shade)
		"crown","gem":
			b.box(p+Vector3.DOWN*.374*r,Vector3(1.287,.407,.117)*r,B.SOLID,shade)
			for i in [-1,0,1]:
				_line(b,p,r,Vector2(i*.514,-.29),Vector2(i*.68,.57),.279,shade)
				b.rod(p+Vector3(i*.68,.563,.0)*r,p+Vector3(i*.68,.563,.108)*r,.159*r,shade,B.SOLID,8)
				_line(b,p,r,Vector2(.0,.306),Vector2(i*.47,-.267),.246,shade)
		"arrow":
			for side: float in [-1.,1.]:
				_line(b,p,r,Vector2(.0,.747),Vector2(side*.682,.09),.19,shade)
			_line(b,p,r,Vector2(.0,.615),Vector2(.0,-.78),.214,shade)
		_:
			K.star(b,p,r*.811,shade,.0)


static func badge(parent: Node3D, paint: Material, key: String, radius: float, hue: Color, border := true) -> Node3D:
	var emblem := K.node(parent)
	var b := B.new()
	if border:
		b.rod(Vector3.FORWARD*radius*.091,Vector3.BACK*radius*.079,radius*1.112,K.INK,B.SOLID,18)
	b.rod(Vector3.ZERO,Vector3.BACK*radius*.103,radius,hue,B.SOLID,18)
	icon(b,key,Vector3.BACK*.159*radius,radius,K.INK,hue)
	b.finish(emblem,paint)
	return emblem


static func board(parent: Node3D, paint: Material, entry: Dictionary, flip: bool, print_title := false) -> Node3D:
	var post := K.node(parent)
	var b := B.new()
	var paper := K.PAPER if flip else K.WHITE
	var p := Vector3(.0,.882,.0)
	b.box(Vector3(.0,.154,-.05),Vector3(.053,1.061,.05),B.TIMBER,K.WOOD)
	b.box(p,Vector3(1.221,.961,.056),B.TIMBER,K.WOOD)
	b.box(p+Vector3.BACK*.027,Vector3(1.201,.94,.036),B.CLOTH,paper)
	var center := p+Vector3(.0,.056 if print_title else .0,.082)
	var r := .335 if print_title else .408
	icon(b,entry.icon,center,r*.929,K.INK,paper)
	if entry.claim:
		K.arc(b,center+Vector3.BACK*.084,Vector2.ONE*r,.062,K.RED,.0,TAU,18)
		b.beam(center+Vector3(-r*.732,-r*.679,.097),center+Vector3(r*.732,r*.679,.097),.066,K.RED)
	else:
		for side: float in [-1.,1.]:
			K.star(b,p+Vector3(side*.401,.11,.083),.113,K.TEAL,.0)
	b.finish(post,paint)
	if print_title:
		K.label(post,str(entry.sign),p+Vector3(.0,-.362,.091),.108 if str(entry.sign).length()<13 else .09,K.INK)
	return post

