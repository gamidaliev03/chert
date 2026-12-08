extends RefCounted

const PLACE := {
	"door": Vector3(24.5,0,152.82), "origin": Vector3(-380,0,-14870),
	"spawn": Vector3(0,.03,4.20), "exit": Vector3(0,0,5.65),
	"points": {"registration": Vector3(-3.23,0,1.55), "water": Vector3(4.98,0,2.65),
		"doctor": Vector3(3.13,0,-3.29), "bed": Vector3(1.35,.03,-2.05), "bench": Vector3(-3.63,0,-2.63)}
}
const COLORS := {"tile_white":"#cdd7c9", "tile_green":"#85a99c", "hospital_blue":"#3c6a77","night_glass":"#384c57","medical_seat":"#698e84"}

static func build(p) -> void:
	var door: Vector3 = PLACE.door - Vector3(0,0,.69)
	p._shell_exterior(door,10.4,6.35,3.72,"tile_white","blue_steel")
	p._door_frame(door+Vector3(0,0,.22),"hospital",false,"hospital_blue")
	p._box("hospital_blue",door+Vector3(0,2.99,.12),Vector3(7.62,.77,.20))
	p._text("ПРИЁМНОЕ ОТДЕЛЕНИЕ",door+Vector3(0,3.03,.234),.0059,48,"#e5efe3")
	p._text("РАЙОННАЯ БОЛЬНИЦА   •   КРУГЛОСУТОЧНО",door+Vector3(0,2.76,.237),.0031,23,"#d0d8c5")
	p._box("blue_steel",door+Vector3(0,2.59,.55),Vector3(3.7,.11,1.44))
	for side in [-1,1]:
		var w: Vector3 = door + Vector3(side*3.22,1.52,.263)
		p._box("hospital_blue",w,Vector3(2.75,1.22,.073))
		p._box("night_glass",w+Vector3(0,0,.044),Vector3(2.57,1.04,.047))
		for x in [-.86,0,.86]:
			p._box("enamel",w+Vector3(x,0,.076),Vector3(.043,1.04,.025))
		p._box("enamel",w+Vector3(0,.14,.076),Vector3(2.59,.031,.025))
		p._box("concrete",w+Vector3(0,-.65,.07),Vector3(2.92,.089,.25))
	p._path(door+Vector3(-2.5,.012,1.68),Vector2(10.5,2.02))
	var bay: Vector3 = door + Vector3(4.0,0,3.30)
	p._path(bay,Vector2(3.46,4.12))
	p._sign_post(bay+Vector3(1.59,0,.89),"ВЪЕЗД 03","hospital_blue")
	p._lamp(door+Vector3(-1.03,2.42,.74),"#ffecc6",4.5,.98)
	p._flush()

	var o: Vector3 = PLACE.origin
	p._room("hospital",12.7,12.35,3.50,"tile_white","tile_green","enamel")
	# One real passage at the end of the screen gives access to the observation bay.
	p._box("tile_green",o+Vector3(2.18,1.21,-.81),Vector3(3.86,2.42,.14),true)
	p._box("chrome",o+Vector3(2.18,2.45,-.81),Vector3(3.93,.055,.16))
	p._text("НАБЛЮДЕНИЕ   →",o+Vector3(2.19,1.72,-.71),.0051,32,"#234d50")
	var desk: Vector3 = o + Vector3(-3.49,0,.23)
	p._box("hospital_blue",desk+Vector3(0,.54,0),Vector3(3.14,1.08,.81),true)
	p._box("enamel",desk+Vector3(0,1.10,0),Vector3(3.24,.10,.91))
	p._desk_monitor(desk+Vector3(-.53,1.15,-.05),-.13)
	p._box("paper",desk+Vector3(.43,1.16,.18),Vector3(.39,.022,.27),false,.1)
	p._box("hospital_blue",desk+Vector3(0,.71,.417),Vector3(2.50,.45,.02))
	p._text("РЕГИСТРАТУРА",desk+Vector3(0,.72,.44),.0048,34,"#dce7de")
	for x in [-4.65,-3.74,-2.83]:
		p._chair(o+Vector3(x,0,-2.62),0,"medical_seat")
	var cot: Vector3 = o + Vector3(2.85,0,-3.80)
	p._box("blue_steel",cot+Vector3(0,.39,0),Vector3(1.02,.10,2.12),true)
	p._box("enamel",cot+Vector3(0,.51,0),Vector3(1.00,.14,2.03),true)
	p._box("tile_green",cot+Vector3(0,.60,.40),Vector3(.98,.09,1.14))
	p._box("paper",cot+Vector3(0,.61,-.72),Vector3(.77,.14,.39))
	for x in [-.41,.41]:
		for z in [-.82,.82]:
			p._box("chrome",cot+Vector3(x,.21,z),Vector3(.053,.37,.053))
			p._cyl("rubber",cot+Vector3(x,.065,z),Vector3(.104,.12,.104))
	var cooler: Vector3 = o + Vector3(5.63,0,2.66)
	p._box("enamel",cooler+Vector3(0,.54,0),Vector3(.51,1.04,.49),true)
	p._cyl("tinted_glass",cooler+Vector3(0,1.32,0),Vector3(.43,.49,.43))
	p._box("night_glass",cooler+Vector3(0,.87,.252),Vector3(.19,.22,.015))
	p._text("ВОДА",cooler+Vector3(0,.63,.266),.004,16,"#2d6269")
	var back: Vector3 = o + Vector3(0,0,-5.99)
	p._box("hospital_blue",back+Vector3(-2.4,2.1,.10),Vector3(4.4,.78,.10))
	p._text("ПРИЁМНЫЙ ПОКОЙ",back+Vector3(-2.4,2.11,.16),.0069,38,"#e2e9d9")
	p._box("chrome",back+Vector3(4.10,1.0,.54),Vector3(.73,.12,.74),true)
	p._box("enamel",back+Vector3(4.10,.49,.55),Vector3(.65,.91,.65),true)
	p._box("screen",back+Vector3(4.10,1.46,.56),Vector3(.51,.39,.20))
	p._text("72",back+Vector3(4.1,1.45,.67),.0045,32,"#8fc4a4")
	p._lamp(o+Vector3(0,3.03,2.35),"#ffefce",9.3,2.1)
	p._lamp(o+Vector3(2.76,2.93,-3.38),"#e4f3ff",5.6,1.4)
	p._flush()
