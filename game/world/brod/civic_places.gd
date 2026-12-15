extends RefCounted

## The two street addresses next to the tracks and the commuter platform.
## Local +Z is the side of the entrance. The panelled quarters and leisure
## kiosks keep their own geometry and keep using the same marker positions.
const Kit := preload("res://world/brod/urban_mesh.gd")
const Finish := preload("res://world/brod/finishes.gd")
const BRASS := Color("#f0ac41")
const INK := Color("#173043")
const NAVY := Color("#214c74")
const PAPER := Color("#ffeed6")
const STUCCO := Color("#d6b282")
const RED := Color("#bc4335")
const TURQUOISE := Color("#29a7a1")
const GREEN := Color("#155e5a")
const EMERALD := Color("#123f44")
const CHERRY := Color("#992a3b")
const WHITE := Color("#fff9e0")
const COPPER := Color("#277976")
const STEEL := Color("#658489")
const SKY_TONE := Color("#428ac1")
const GOLD_TONE := Color("#ffb655")
var _paint := Finish.frontage()
var _halo := ShaderMaterial.new()


func _init() -> void:
	_halo.shader = preload("res://world/brod/glow.gdshader")


func set_hour(hour: float) -> void:
	var night := 1.-smoothstep(.131,.776,Finish.daylight(hour))
	_paint.set_shader_parameter("night",night)
	_halo.set_shader_parameter("night",night)


func set_weather(season: int,wet: float) -> void:
	_paint.set_shader_parameter("season",season)
	_paint.set_shader_parameter("wet",wet)


func address(parent: Node3D,base: Vector3,id: String) -> void:
	var b := Kit.new()
	var station := id=="precinct"
	var height := 6.582 if station else 4.968
	var wall := STUCCO if station else GREEN
	var accent := NAVY if station else EMERALD
	var trim := PAPER if station else BRASS
	var width := 9.355
	var depth := 7.461
	var front := base+Vector3.BACK*(depth*.5)
	_verge(b,front.z-.014,front.z+3.455,31.34)
	b.frame(base)
	b.box(Vector3(.0,height*.5,.0),Vector3(width,height,depth),Kit.PLASTER,wall,2.3,true)
	b.box(Vector3(.0,.076,.0),Vector3(width+.106,.959,depth+.103),Kit.BRICK,accent.lightened(.235))
	b.box(Vector3(.0,.557,.0),Vector3(width+.131,.119,depth+.131),Kit.METAL,trim)
	b.box(Vector3(.0,height-.335,.0),Vector3(width+.189,.279,depth+.184),Kit.PLASTER,trim)
	b.box(Vector3(.0,height,.0),Vector3(width+.366,.412,depth+.388),Kit.METAL,accent)
	b.box(Vector3(.0,height+.211,.0),Vector3(width+.594,.151,depth+.581),Kit.METAL,INK)
	if station:
		b.box(Vector3(.0,3.463,.0),Vector3(width+.196,.181,depth+.208),Kit.PLASTER,trim)
		for i in 2:
			var p := Vector3(2.869-5.173*i,height+.409,-1.857)
			b.box(p,Vector3(.817,.898,.727),Kit.BRICK,wall)
			b.box(p+Vector3.UP*.477,Vector3(.941,.126,.851),Kit.METAL,INK)
		var antenna := Vector3(-3.416,height+.283,.853)
		b.rod(antenna,antenna+Vector3.UP*2.643,.033,INK)
		for i in 3:
			var p := antenna+Vector3.UP*(2.533-.279*i)
			b.beam(p-Vector3.RIGHT*.353,p+Vector3.RIGHT*.353,.028,INK)
	for side in 4:
		var yaw := PI*.5*side
		var span := width if side%2==0 else depth
		var half := (depth if side%2==0 else width)*.5
		b.frame(base+Vector3.BACK.rotated(Vector3.UP,yaw)*half,yaw)
		for sign_side: int in [-1,1]:
			var x := (span*.5-.267)*sign_side
			b.box(Vector3(x,height*.5,.077),Vector3(.409,height,.176),Kit.PLASTER,wall.lightened(.194) if station else EMERALD)
			if station:
				for i in 11:
					b.box(Vector3(x,.842+i*.506,.171),Vector3(.438,.052,.023),Kit.PLASTER,PAPER)
			else:
				for j: int in [-1,1]:
					b.box(Vector3(x+.117*j,2.655,.196),Vector3(.043,3.954,.083),Kit.METAL,BRASS)
			if side!=0:
				_window(b,span*.244*sign_side,.954,1.531,1.762,accent,trim,station)
		if station:
			var count := 4 if side%2==0 else 3
			for i in count:
				_window(b,(i-(count-1)*.5)*2.046,4.017,1.386,1.613,accent,trim,false)
		elif side!=0:
			_fan(b,Vector3(.0,3.873,.116),.417,BRASS)
		if side==3:
			b.box(Vector3(.0,3.041,.336),Vector3(3.331,.747,.595),Kit.METAL,accent)
			b.sign_text(parent,Vector3(.0,3.048,.663),"ПОЛИЦИЯ" if station else "ЗОЛОТАЯ РЫБКА",.343 if station else .235,trim)
	b.frame(front)
	_door(b,accent,trim)
	if station:
		_police(b,parent)
	else:
		_casino(b,parent)
	b.finish(parent,_paint)
	Kit.haloes(parent,b.bulbs,1.284,_halo)


func _verge(b: Kit,start: float,end: float,reach: float) -> void:
	# The road shoulders drop nineteen centimetres east of the broad walk.
	var stations: Array[Vector2] = [Vector2(18.834,.012),Vector2(22.491,.012),Vector2(24.043,-.171),Vector2(reach,-.169)]
	for i in stations.size()-1:
		var a := stations[i]
		var c := stations[i+1]
		b.quad(Vector3(a.x,a.y,start),Vector3(a.x,a.y,end),Vector3(c.x,c.y,end),Vector3(c.x,c.y,start),
			Vector3.UP,15,Vector2.ONE,WHITE)


func _window(b: Kit,x: float,y: float,w: float,h: float,frame: Color,trim: Color,bars: bool) -> void:
	b.box(Vector3(x,y+h*.5,.061),Vector3(w+.224,h+.225,.141),Kit.PLASTER,trim)
	b.box(Vector3(x,y+h*.5,.124),Vector3(w+.097,h+.126,.083),Kit.METAL,frame)
	b.panel(x,y,.176,w,h,Kit.FLAT,Color.WHITE,1,.83 if x>.0 else .341)
	b.box(Vector3(x,y-.115,.182),Vector3(w+.361,.102,.337),Kit.PLASTER,trim)
	if bars:
		for i in 8:
			var offset := x + (i-3.5)*w/8.
			b.box(Vector3(offset,y+h*.5,.224),Vector3(.026,h+.082,.021),Kit.METAL,INK)
		for j in 2:
			b.box(Vector3(x,y+h*(.224+.581*j),.213),Vector3(w+.129,.031,.019),Kit.METAL,INK)


func _door(b: Kit,shade: Color,trim: Color) -> void:
	b.box(Vector3(.0,1.196,.052),Vector3(2.065,2.392,.123),Kit.METAL,INK)
	for s: int in [-1,1]:
		var x := s*.484
		b.box(Vector3(x,1.171,.124),Vector3(.937,2.302,.063),Kit.METAL,shade)
		b.box(Vector3(x,1.369,.163),Vector3(.778,1.431,.052),Kit.METAL,trim)
		b.panel(x,.692,.198,.694,1.347,7,Color("#d2decd"),1,.574)
		b.box(Vector3(x,.342,.164),Vector3(.782,.367,.041),Kit.METAL,shade.lightened(.18))
		b.box(Vector3(x,.133,.181),Vector3(.911,.112,.036),Kit.METAL,trim)
		b.rod(Vector3(s*.185,.867,.284),Vector3(s*.185,1.263,.284),.023,trim,Kit.METAL)
		for z: float in [.871,1.258]:
			b.beam(Vector3(s*.185,z,.152),Vector3(s*.185,z,.284),.041,trim)
	b.box(Vector3(.0,.033,.407),Vector3(2.637,.036,.744),Kit.TRACK,INK)
	for i in 7:
		b.box(Vector3(.0,.056,.218+i*.087),Vector3(2.585,.008,.032),Kit.TRACK,STEEL)


func _police(b: Kit,parent: Node3D) -> void:
	for s: int in [-1,1]:
		_window(b,s*3.029,.974,1.721,1.545,NAVY,PAPER,true)
		b.box(Vector3(s*1.197,1.189,.113),Vector3(.217,2.375,.271),Kit.PLASTER,PAPER)
		b.rod(Vector3(s*1.161,2.178,.271),Vector3(s*1.161,2.457,.682),.038,INK,Kit.METAL)
		b.box(Vector3(s*1.668,2.117,.147),Vector3(.189,.311,.196),Kit.METAL,NAVY)
		b.oval(Vector3(s*1.668,2.139,.259),Vector3(.127,.166,.119),WHITE,Kit.BULB,8)
	b.box(Vector3(.0,2.431,.431),Vector3(3.822,.144,.971),Kit.METAL,NAVY)
	b.box(Vector3(.0,2.471,.917),Vector3(3.891,.09,.071),Kit.METAL,BRASS)
	b.box(Vector3(.0,2.892,.226),Vector3(3.637,.742,.449),Kit.METAL,PAPER)
	b.box(Vector3(.0,2.897,.459),Vector3(3.548,.654,.047),Kit.METAL,NAVY)
	b.sign_text(parent,Vector3(.0,2.918,.498),"ПОЛИЦИЯ",.422,PAPER)
	b.box(Vector3(1.666,1.565,.089),Vector3(.611,.379,.108),Kit.METAL,NAVY)
	b.sign_text(parent,Vector3(1.665,1.561,.151),"ДЕЖУРНАЯ\nЧАСТЬ",.071,PAPER)
	b.box(Vector3(-1.666,1.498,.167),Vector3(.299,.614,.257),Kit.METAL,INK)
	b.box(Vector3(-1.666,1.626,.306),Vector3(.146,.13,.041),Kit.BULB,TURQUOISE)
	for i in 3:
		b.box(Vector3(-1.666,1.435-.051*i,.308),Vector3(.201,.023,.041),Kit.METAL,STEEL)
	# River colours on the town pennant above the duty office.
	var pole := Vector3(.0,3.634,.129)
	var end := pole+Vector3(.0,1.731,1.249)
	b.rod(pole,end,.041,INK,Kit.METAL)
	b.oval(end,Vector3.ONE*.069,BRASS)
	for i in 6:
		var p := end+Vector3(-i*.212,-.097-.027*i,sin(i*1.346)*.107)
		var q := end+Vector3(-(i+1)*.212,-.124-.027*i,sin((i+1)*1.346)*.107)
		var h := Vector3(.0,-.253,-.165)
		for band in 3:
			for side: int in [-1,1]:
				b.quad(p+h*band,q+h*band,q+h*(band+1),p+h*(band+1),Vector3.BACK*side,Kit.SOLID,Vector2.ONE,[SKY_TONE,PAPER,TURQUOISE][band])


func _casino(b: Kit,parent: Node3D) -> void:
	for s: int in [-1,1]:
		var x := 3.178*s
		b.box(Vector3(x,1.657,.146),Vector3(1.898,2.131,.327),Kit.METAL,BRASS)
		b.box(Vector3(x,1.657,.316),Vector3(1.811,2.05,.084),Kit.METAL,EMERALD)
		b.panel(x,.694,.377,1.67,1.909,Kit.FLAT,Color("#deb9aa"),1,1.)
		b.canopy(Vector3(x,2.835,.248),2.181,.914,CHERRY,.367)
		b.box(Vector3(x,.604,.389),Vector3(2.063,.136,.395),Kit.METAL,BRASS)
		b.flower_box(Vector3(x,.697,.413),1.79,EMERALD,Color("#fc5f53"))
		for i in 3:
			b.box(Vector3(s*(1.217+i*.173),1.614,.21),Vector3(.131,2.946,.331),Kit.METAL,BRASS if i!=1 else EMERALD)
		for i in 2:
			b.oval(Vector3(1.398*s,1.693+i*.297,.402),Vector3(.091,.116,.099),GOLD_TONE,Kit.BULB,8)
	b.box(Vector3(.0,2.846,.893),Vector3(4.121,.549,1.848),Kit.METAL,EMERALD)
	b.box(Vector3(.0,2.91,1.827),Vector3(4.249,.574,.138),Kit.METAL,BRASS)
	b.box(Vector3(.0,2.91,1.916),Vector3(4.136,.477,.071),Kit.METAL,CHERRY)
	b.sign_text(parent,Vector3(.0,2.925,1.963),"ЗОЛОТАЯ РЫБКА",.292,WHITE)
	for i in 18:
		b.oval(Vector3(-1.992+.233*i,2.573,1.831),Vector3.ONE*.051,WHITE,Kit.BULB)
	for y in [3.239,3.517]:
		b.box(Vector3(.0,y,.096),Vector3(9.221,.094,.151),Kit.METAL,BRASS)
	_fan(b,Vector3(.0,4.191,.346),1.224,BRASS)
	_fish(b,Vector3(.0,4.145,.491))
	for s: int in [-1,1]:
		for i in 3:
			b.box(Vector3(s*(1.534+i*.927),4.148,.106),Vector3(.733,.879,.251),Kit.METAL,EMERALD)
			b.panel(s*(1.534+i*.927),3.79,.253,.574,.726,7,PAPER,1,.93)


func _fan(b: Kit,at: Vector3,r: float,tint: Color) -> void:
	b.rod(at-Vector3.BACK*.19,at,r,tint,Kit.METAL,20)
	b.rod(at,at+Vector3.BACK*.036,r*.938,EMERALD,Kit.METAL,20)
	for i in 18:
		var a := TAU*i/18.
		var v := Vector3(cos(a),sin(a),.0)*r
		b.beam(at+v*.621+Vector3.BACK*.052,at+v*.881+Vector3.BACK*.052,.029,tint)


func _fish(b: Kit,p: Vector3) -> void:
	b.oval(p+Vector3.RIGHT*.093,Vector3(.633,.337,.112),BRASS,Kit.BULB,10)
	var fold := p+Vector3.LEFT*.391
	for s: int in [-1,1]:
		var tip := p+Vector3(-.796,.29*s,.0)
		b.quad(fold,tip,p+Vector3.LEFT*.701,fold,Vector3.BACK,Kit.BULB,Vector2.ONE,BRASS)
		b.quad(p+Vector3(-.269,.204*s,.0),p+Vector3(-.104,.514*s,.0),p+Vector3(.224,.171*s,.0),p+Vector3(.17,.14*s,.0),Vector3.BACK,Kit.BULB,Vector2.ONE,GOLD_TONE)
	b.oval(p+Vector3(.414,.071,.126),Vector3.ONE*.083,EMERALD,Kit.METAL,8)
	b.oval(p+Vector3(.429,.077,.191),Vector3.ONE*.029,WHITE,Kit.BULB)


func platform(parent: Node3D,at: Vector3) -> void:
	var b := Kit.new()
	b.frame(Vector3(39.053,at.y,123.962),-PI*.5)
	b.box(Vector3(.0,.002,.0),Vector3(12.571,.098,3.452),15,PAPER)
	b.box(Vector3(.0,.062,-1.557),Vector3(12.443,.019,.121),Kit.METAL,BRASS)
	for i in 44:
		b.box(Vector3(-6.141+.282*i,.079,-1.557),Vector3(.143,.017,.118),Kit.SOLID,WHITE)
	b.box(Vector3(.0,3.206,.0),Vector3(11.931,.208,3.748),Kit.METAL,COPPER)
	b.box(Vector3(.0,3.153,.0),Vector3(12.088,.076,3.87),Kit.METAL,INK)
	for i in 19:
		b.box(Vector3((i-9)*.627,3.329,.0),Vector3(.057,.074,3.72),Kit.METAL,TURQUOISE)
	for i in 3:
		for s: int in [-1,1]:
			var p := Vector3((i-1)*5.438,.0,-1.05 if s<0 else 1.194)
			b.rod(p,p+Vector3.UP*3.153,.077,INK,Kit.METAL)
			b.rod(p,p+Vector3.UP*.356,.15,COPPER,Kit.METAL,8,.108)
			b.rod(p+Vector3.UP*.34,p+Vector3.UP*.421,.123,BRASS)
			b.collider(p+Vector3.UP*1.574,Vector3(.17,3.148,.17))
			for k: int in [-1,1]:
				b.beam(p+Vector3.UP*2.193,p+Vector3(k*.674,3.127,-s*.641),.069,COPPER)
	for i in 5:
		b.oval(Vector3((i-2)*2.147,3.069,.0),Vector3(.276,.098,.194),WHITE,Kit.BULB,8)
	b.box(Vector3(.0,3.355,1.859),Vector3(5.749,.864,.137),Kit.METAL,RED)
	b.box(Vector3(.0,3.355,1.951),Vector3(5.62,.721,.076),Kit.METAL,INK)
	b.sign_text(parent,Vector3(.0,3.367,2.003),"СОЛНЕЧНЫЙ БРОД",.362,PAPER)
	b.box(Vector3(-3.631,1.564,1.164),Vector3(1.753,1.518,.096),Kit.METAL,NAVY)
	b.box(Vector3(-3.631,1.447,1.231),Vector3(1.672,1.173,.057),Kit.METAL,PAPER)
	b.sign_text(parent,Vector3(-3.631,2.184,1.255),"ЭЛЕКТРИЧКИ",.152,PAPER)
	b.sign_text(parent,Vector3(-3.631,1.857,1.271),"БРОД  —  ЗАВОДСКОЕ",.092,NAVY)
	for i in 8:
		b.box(Vector3(-3.628,1.688-.106*i,1.27),Vector3(1.514,.054,.019),Kit.SOLID,STEEL if i%3 else RED)
	b.collider(Vector3(-3.631,1.586,1.171),Vector3(1.741,1.489,.117))
	b.bench(Vector3(-2.571,.047,-.883),2.873)
	b.frame(Vector3.ZERO)
	b.finish(parent,_paint)
	Kit.haloes(parent,b.bulbs,1.857,_halo)
