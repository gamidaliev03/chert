extends RefCounted

## Cantilevered station shelters. The rear bearings stay inside the wedge
## between the two footpaths, leaving the entire kerb free for boarding.
const Kit := preload("res://world/towns/batch.gd")
const Survey := preload("res://world/towns/survey.gd")
const Transport := preload("res://sim/transport.gd")
const LOCAL := Vector2(9.34,2.49)
const COLOR := [Color("#157265"),Color("#23506c"),Color("#375251"),Color("#117ba2")]
const CAP := [Color("#d45430"),Color("#aa3f2a"),Color("#e59126"),Color("#df4846")]
const SHAFT := [Color("#4a5049"),Color("#764226"),Color("#453c35"),Color("#316687")]
const LIGHT := Color("#ffe7ae")
const MILK := Color("#fff3d6")
const GOLD := Color("#efb134")
const NIGHT := Color("#192e39")
const TIN := Color("#2e464b")
const PORCELAIN := 14
const CLOCK := 16
const MURAL := 17

var b: Kit
var t: Kit
var host: Node3D
var origin: Vector3
var style: int
var accent: Color
var shade: Color
var bearing: Color


func build(parent: Node3D, regions, base: Vector2, id: String, metal: Kit, paint: Kit) -> void:
	style = Survey.TOWNS.find(id)
	accent = CAP[style]
	shade = COLOR[style]
	bearing = SHAFT[style]
	host = parent
	b = metal
	t = paint
	var p := base+LOCAL
	var y: float = regions.height_at(p.x-.62,p.y)
	origin = Vector3(p.x,y+.087,p.y)
	_frame()
	b.collider(Vector3(.0,1.14,.013),Vector3(3.171,3.12,.233))
	b.collider(Vector3(-.597,.298,.499),Vector3(1.84,.963,.614))
	if DisplayServer.get_name()=="headless":
		return
	var title := str(regions._population.records[id].name).to_upper()
	for hand: int in [-1,1]:
		var x := hand*1.477
		var zero: float = regions.height_at(p.x,p.y+x)-origin.y
		var root := Vector3(x,zero,0)
		var shoulder := Vector3(x,2.721,.0)
		t.box(root+Vector3.UP*.117,Vector3(.307,.336,.324),Kit.METAL,TIN)
		t.box(root+Vector3.UP*.278,Vector3(.286,.056,.304),Kit.METAL,GOLD)
		t.rod(root,shoulder,.126,bearing,Kit.TIMBER if style==1 else Kit.METAL,8,.087)
		t.rod(shoulder-Vector3.UP*.267,shoulder-Vector3.UP*.191,.127,accent,Kit.METAL,8)
		t.beam(shoulder+Vector3.FORWARD*.18,shoulder+Vector3.BACK*3.047,.137,bearing)
		t.beam(Vector3(x,1.872,.0),Vector3(x,2.73,1.416),.089,bearing)
		for z: float in [.176,.37,.568,.774]:
			t.rod(Vector3(x,1.926+z*.594,z),Vector3(x,2.709,z),.018,GOLD,Kit.METAL,5)
	t.bench(Vector3(-.597,.0,.502),1.823,false)
	b.box(Vector3(.0,1.373,-.058),Vector3(2.872,2.245,.166),PORCELAIN,shade)
	for h: float in [.391,2.367]:
		t.box(Vector3(.0,h,.028),Vector3(3.12,.076,.117),Kit.METAL,LIGHT)
	for j in 4:
		t.box(Vector3(.0,.521+j*.061,.035),Vector3(2.871,.035,.052),Kit.TIMBER,bearing)
	b.panel(-.553,.798,.049,1.72,1.413,MURAL,accent,1,float(style))
	t.word(host,Vector3(-.552,2.024,.074),title,.151,1.596,MILK,21.)
	_timetable(regions._population.records,id)
	_canopy(title)
	# A second painted route panel faces pedestrians walking back to the bay.
	_frame(Vector3(.0,.0,-.166),PI)
	b.panel(.0,.521,.003,2.72,1.812,MURAL,accent,1,float(style))
	t.word(host,Vector3(.0,2.041,.034),title,.263,2.518,MILK,32.)


func _frame(at := Vector3.ZERO, yaw := .0) -> void:
	var center := origin+at.rotated(Vector3.UP,-PI*.5)
	b.frame(center,-PI*.5+yaw)
	t.frame(center,-PI*.5+yaw)


func _canopy(title: String) -> void:
	var ribs := 2 if style==1 else 10
	var w := 2.309
	var front := 3.316
	var rear := -.431
	var cap := shade if style!=1 else accent
	for i in ribs:
		var u := 2.*i/ribs - 1.
		var v := 2.*(i+1)/ribs - 1.
		var a := Vector3(w*u,2.994+_rise(u),rear)
		var e := Vector3(w*v,2.994+_rise(v),rear)
		var length := Vector3.BACK*(front-rear)
		var normal := Vector3(-e.y+a.y,e.x-a.x,.0).normalized()
		var thickness := Vector3.UP*.124
		t.quad(a,e,e+length,a+length,normal,Kit.METAL,Vector2.ONE,cap)
		t.quad(a-thickness,e-thickness,e+length-thickness,a+length-thickness,-normal,Kit.METAL,Vector2.ONE,LIGHT)
		t.beam(a+length,e+length,.111,LIGHT)
		t.beam(a,e,.111,LIGHT)
		if style!=1:
			t.beam(a,e,.099,cap)
			if i%2==1:
				t.beam(e,e+length,.037,bearing)
		for side: int in [0,1]:
			var z := length*side
			t.quad(a+z,e+z,Vector3(e.x,2.753,rear)+z,Vector3(a.x,2.753,rear)+z,Vector3.BACK*(2*side-1),Kit.METAL,Vector2.ONE,cap)
	if style==1:
		for hand: int in [-1,1]:
			t.beam(Vector3(.01*hand,3.768,front+.061),Vector3(w*.665*hand,2.878,front+.061),.078,bearing)
			for i in range(1,7):
				var u := hand*float(i)*.15
				var a := Vector3(u*w,2.991+_rise(u),rear)
				t.beam(a,a+Vector3.BACK*(front-rear),.042,bearing)
		t.beam(Vector3(0,2.922,front+.061),Vector3(0,3.786,front+.061),.113,bearing)
	if style==2:
		for k in 9:
			var x := -.5*4.32+float(k)*.48
			t.beam(Vector3(x,2.93,front+.068),Vector3(x+.23,3.231,front+.068),.036,GOLD)
			t.beam(Vector3(x+.23,3.231,front+.068),Vector3(x+.48,2.93,front+.068),.036,GOLD)
		t.beam(Vector3(-w,3.248,front+.055),Vector3(w,3.248,front+.055),.052,GOLD)
	# Porcelain lettering, lit soffit and an analogue dial visible from the road.
	b.open_box(Vector3(.0,2.662,front-.042),Vector3(w*2.,.524,.191),PORCELAIN,shade)
	b.panel(.0,2.425,front+.073,w*2.-.061,.44,PORCELAIN,shade,1)
	t.box(Vector3(.0,2.386,front+.013),Vector3(w*2.,.057,.178),Kit.METAL,accent)
	t.word(host,Vector3(.0,2.659,front+.102),title,.334,3.124,MILK,35.)
	for side: int in [-1,1]:
		t.box(Vector3(side*1.619,2.65,front+.096),Vector3(.035,.294,.049),Kit.METAL,GOLD)
	b.panel(-1.961,2.397,front+.106,.537,.537,CLOCK,MILK,1)
	_bus(1.955,2.412,front+.108,.489,accent)
	t.open_box(Vector3(.0,2.736,1.756),Vector3(2.42,.094,.246),Kit.METAL,TIN)
	t.open_box(Vector3(.0,2.681,1.756),Vector3(2.231,.046,.184),Kit.BULB,LIGHT)
	t.bulbs.append(t.world(Vector3(-.72,2.665,1.756)))
	t.bulbs.append(t.world(Vector3(.72,2.665,1.756)))
	for side: int in [-1,1]:
		_frame(Vector3(w*side,0,1.42),side*PI*.5)
		b.open_box(Vector3(.0,2.853 if style==2 else 2.715,-.066),Vector3(3.762,.831 if style==2 else .557,.146),PORCELAIN,shade)
		b.panel(.0,2.459,.025,3.722,.437,PORCELAIN,shade,1)
		t.box(Vector3(.0,2.437,-.008),Vector3(3.761,.047,.137),Kit.METAL,accent)
		t.word(host,Vector3(-.536,2.652,.053),title,.195,1.776,MILK,32.)
		_bus(1.201,2.48,.058,.395,accent)


func _rise(t: float) -> float:
	match style:
		1: return .811*(1.-absf(t))
		2: return .285
		3: return .289*(1.-pow(t,4.))
	return .503*(1.-t*t)


func _bus(x: float, y: float, z: float, s: float, color: Color) -> void:
	t.panel(x,y,z,s,s,Kit.METAL,color,1)
	t.panel(x,y+s*.224,z+.007,s*.648,s*.651,Kit.SOLID,MILK,1)
	t.panel(x,y+s*.46,z+.015,s*.526,s*.285,Kit.SOLID,NIGHT,1)
	for hand: int in [-1,1]:
		t.panel(x+hand*s*.176,y+s*.285,z+.018,s*.103,s*.095,Kit.BULB,GOLD,1)
		t.panel(x+hand*s*.213,y+s*.112,z+.017,s*.113,s*.135,Kit.METAL,MILK,1)


func _timetable(records: Dictionary,id: String) -> void:
	# Derive both services from the real transit schedule, including each
	# regional stop's dwell time. No saved ticket state is created or read.
	var routes: Dictionary = Transport.new({}).routes
	var x := .847
	t.box(Vector3(x,1.476,.056),Vector3(1.058,1.635,.116),Kit.METAL,TIN)
	t.panel(x,.704,.125,.976,1.533,Kit.BULB,Color("#b1a389"),1)
	t.panel(x,2.029,.136,.973,.207,Kit.METAL,accent,1)
	t.word(host,Vector3(x,2.139,.151),"ОТПРАВЛЕНИЕ",.079,.883,MILK,12.)
	var y := 1.895
	for service: String in ["regional_loop",id+"_villages"]:
		var route: Dictionary = routes[service]
		var index: int = route.stops.find(id+"_station")
		var next := str(route.stops[index+1]).trim_suffix("_station")
		t.panel(x,y-.077,.135,.966,.155,Kit.METAL,shade,1)
		t.word(host,Vector3(x,y,.157),str(records[next].name).to_upper(),.074,.914,MILK,12.)
		for i in range(0,route.starts.size(),3):
			y -= .19
			var times := PackedStringArray()
			for j in range(i,mini(i+3,route.starts.size())):
				var value := posmod(int(route.starts[j])+int(route.departures[index]),1440)
				times.append("%02d:%02d" % [value/60,value%60])
			t.word(host,Vector3(x,y,.153),"   ".join(times),.066,.872,NIGHT,12.)
		y -= .209

