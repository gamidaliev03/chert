extends RefCounted
# Shared language of large silhouettes. The same mint house, yellow crown,
# dispatch colors and paper boat are also on physical props in the scene.
const Old := preload("res://core/collectors/icons.gd")
const INK := Color("#162736")
const WHITE := Color("#fff4d8")
const GOLD := Color("#ffcb54")
const MINT := Color("#62e9ba")
const RED := Color("#ff735f")
const SKY := Color("#6ad1f3")


static func _shape(c: CanvasItem, p: Vector2, r: float, points: Array, tone: Color) -> void:
	var path := PackedVector2Array()
	for v: Vector2 in points:
		path.append(p+v*r)
	c.draw_colored_polygon(path,tone)


static func _bar(c: CanvasItem, p: Vector2, r: float, x: float, y: float, w: float, h: float, tone: Color) -> void:
	c.draw_rect(Rect2(p+Vector2(x-w*.5,y-h*.5)*r,Vector2(w,h)*r),tone)


static func _rod(c: CanvasItem, p: Vector2, r: float, start: Vector2, end: Vector2, width: float, tone: Color) -> void:
	c.draw_line(p+r*start,p+r*end,tone,width*r,true)


static func _spot(c: CanvasItem, p: Vector2, r: float, x: float, y: float, radius: float, tone: Color) -> void:
	c.draw_circle(p+Vector2(x,y)*r,radius*r,tone,true,-1.,true)


static func arrow(c: CanvasItem, center: Vector2, r: float, direction: Vector2, color: Color) -> void:
	var axis := direction.normalized() if direction.length_squared()>.001 else Vector2.UP
	var side := axis.orthogonal()
	_shape(c,center,r,[axis*.966,side*.786-axis*.104,side*.274-axis*.104,side*.274-axis*.827,-side*.274-axis*.827,-side*.274-axis*.104,-side*.786-axis*.104],color)


static func glyph(c: CanvasItem, key: String, p: Vector2, r: float, tone := WHITE, contrast := INK) -> void:
	match key:
		"home","city","hall":
			_shape(c,p,r,[Vector2(-.969,-.141),Vector2(.0,-.943),Vector2(.969,-.141),Vector2(.701,.031),Vector2(.701,.824),Vector2(.198,.824),Vector2(.198,.222),Vector2(-.198,.222),Vector2(-.198,.824),Vector2(-.701,.824),Vector2(-.701,.031)],tone)
		"throne","crown":
			_shape(c,p,r,[Vector2(-.889,-.344),Vector2(-.422,-.043),Vector2(.0,-.741),Vector2(.422,-.043),Vector2(.889,-.344),Vector2(.714,.426),Vector2(-.714,.426)],tone)
			_bar(c,p,r,.0,.684,1.488,.259,tone)
			for s in [-1.,.0,1.]:
				_spot(c,p,r,.793*s,-.491 if s!=.0 else -.777,.166,tone)
		"camera","tv":
			_bar(c,p,r,.0,.126,1.869,1.218,tone)
			_bar(c,p,r,-.19,-.582,.821,.378,tone)
			_spot(c,p,r,.0,.128,.481,contrast)
			_spot(c,p,r,.0,.128,.27,tone)
			_spot(c,p,r,.674,-.247,.119,contrast)
		"cross":
			_bar(c,p,r,.0,.0,.636,1.73,tone)
			_bar(c,p,r,.0,.0,1.73,.636,tone)
		"bus","wheel":
			_bar(c,p,r,.0,-.078,1.541,1.274,tone)
			_bar(c,p,r,.0,-.743,1.327,.272,tone)
			for s: float in [-1.,1.]:
				_bar(c,p,r,.341*s,-.338,.529,.481,contrast)
				_bar(c,p,r,.521*s,.674,.287,.277,tone)
				_spot(c,p,r,.501*s,.257,.123,contrast)
		"heart":
			for s: float in [-1.,1.]:
				_spot(c,p,r,.381*s,-.241,.478,tone)
			_shape(c,p,r,[Vector2(-.734,.09),Vector2(.0,.884),Vector2(.734,.09)],tone)
		"chair":
			_bar(c,p,r,.0,.241,1.53,.297,tone)
			_bar(c,p,r,.0,-.408,.961,.814,tone)
			_bar(c,p,r,.0,.528,.194,.41,tone)
			_bar(c,p,r,.0,.688,1.227,.143,tone)
			for s: float in [-1.,1.]:
				_bar(c,p,r,.703*s,.0,.194,.481,tone)
				_spot(c,p,r,.557*s,.783,.155,tone)
		"drop":
			_bar(c,p,r,.0,-.839,1.762,.211,tone)
			_rod(c,p,r,Vector2(.0,-.671),Vector2(-.67,-.07),.127,tone)
			_rod(c,p,r,Vector2(.0,-.671),Vector2(.67,-.07),.127,tone)
			_bar(c,p,r,.0,.057,1.746,.324,tone)
			_shape(c,p,r,[Vector2(-.53,.407),Vector2(.53,.407),Vector2(.0,.907)],tone)
		"push","boost","jump":
			for y in [-.461,.304]:
				_shape(c,p,r,[Vector2(-.718,y),Vector2(.0,y-.443),Vector2(.718,y),Vector2(.718,y+.434),Vector2(.0,y),Vector2(-.718,y+.434)],tone)
		"brake":
			c.draw_arc(p,r*.823,.0,TAU,32,tone,r*.174,true)
			_bar(c,p,r,.0,-.195,.224,.714,tone)
			_spot(c,p,r,.0,.386,.136,tone)
		"mic":
			_bar(c,p,r,.0,-.367,.631,.526,tone)
			_spot(c,p,r,.0,-.626,.315,tone)
			_spot(c,p,r,.0,-.098,.315,tone)
			c.draw_arc(p+Vector2.UP*.152*r,.601*r,.0,PI,20,tone,r*.157,true)
			_bar(c,p,r,.0,.604,.188,.373,tone)
			_bar(c,p,r,.0,.862,.784,.174,tone)
		"key":
			c.draw_arc(p+Vector2(-.243,-.284)*r,r*.487,.0,TAU,24,tone,.221*r,true)
			_rod(c,p,r,Vector2(.0,.0),Vector2(.786,.817),.247,tone)
			_rod(c,p,r,Vector2(.49,.709),Vector2(.825,.394),.209,tone)
		"fork":
			for s: float in [-1.,1.]:
				arrow(c,p+Vector2(.437*s,-.084)*r,.643*r,Vector2(s,-1.),tone)
		"side":
			arrow(c,p,r,Vector2.LEFT,tone)
		"ship":
			_shape(c,p,r,[Vector2(-.931,-.066),Vector2(.931,-.066),Vector2(.497,.741),Vector2(-.489,.741)],tone)
			_shape(c,p,r,[Vector2(.0,-.951),Vector2(.477,-.188),Vector2(-.477,-.188)],tone)
		"envelope":
			_bar(c,p,r,.0,.0,1.729,1.269,tone)
			for s: float in [-1.,1.]:
				_rod(c,p,r,Vector2(.0,.16),Vector2(.771*s,-.47),.137,contrast)
		"coin":
			c.draw_arc(p,.843*r,.0,TAU,32,tone,.162*r,true)
			_bar(c,p,r,-.129,.0,.176,1.121,tone)
			_bar(c,p,r,.0,-.457,.428,.181,tone)
			_bar(c,p,r,.0,.018,.427,.176,tone)
			_bar(c,p,r,-.029,.314,.765,.133,tone)
			c.draw_arc(p+Vector2(.161,-.216)*r,.237*r,-PI*.5,PI*.5,14,tone,.176*r,true)
		"tick":
			_rod(c,p,r,Vector2(-.741,-.077),Vector2(-.181,.554),.284,tone)
			_rod(c,p,r,Vector2(-.288,.546),Vector2(.811,-.657),.283,tone)
		"arrow":
			arrow(c,p,r,Vector2.UP,tone)
		_:
			Old.glyph(c,key if key in ["pause","dash","stamp","paper","warn","star","play"] else "star",p,r,tone,contrast)

