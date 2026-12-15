extends RefCounted

## Sadovaya starts at the river and ends at the market road. The repeated
## elements share two texture sheets. Each apartment is culled independently.
const Builder := preload("res://world/brod/urban_mesh.gd")
const Finishes := preload("res://world/brod/finishes.gd")
const BIRCH := preload("res://art/canon_grove/birch.tscn")
const IRON := Color("#284353")
const CREAM := Color("#fff0d4")
const PUTTY := Color("#e8d2af")
const SHADE := Color("#67493c")
const GOLD := Color("#eea244")
const CORAL := Color("#cd4b27")
const COPPER := Color("#358275")
const SEA := Color("#4dafa1")
const HONEY := Color("#ebbb77")
const PINK := Color("#ed5371")
const COFFEE := Color("#6d3829")
const BRONZE := Color("#a68a62")
const PAPER := Color("#f2cc86")
const SKY := Color("#71aabc")
const WALLS := {
	"terracotta": Color("#d7885f"), "panel": Color("#dfb58a"), "panel_dark": Color("#da9765"),
	"ochre": Color("#edb670"), "cream": Color("#f4cf97"), "green": Color("#83b9a7"),
	"coral": Color("#e98c68"), "sky": Color("#99b4b2"), "apron": Color("#77aa98")
}

var _host
var _paint := Finishes.frontage()
var _haloes := ShaderMaterial.new()
var _street: Builder
var _lights: Array[OmniLight3D] = []


func _init(host) -> void:
	_host = host
	_haloes.shader = preload("res://world/brod/glow.gdshader")


func set_hour(hour: float) -> void:
	var night := 1. - smoothstep(.09,.69,Finishes.daylight(hour))
	_paint.set_shader_parameter("night",night)
	_haloes.set_shader_parameter("night",night)
	for lamp in _lights:
		lamp.light_energy = .69*night


func set_weather(season: int,wet: float) -> void:
	_paint.set_shader_parameter("season",season)
	_paint.set_shader_parameter("wet",wet)


func house(at: Vector3,stories: int,bays: int,key: String,yaw := .0,home := false) -> void:
	var width := bays*2.03+.85
	var depth := 7.12
	var w := Vector3(width,.0,depth).rotated(Vector3.UP,yaw).abs()
	_host._remember_building(at,w.x,w.z)
	var b := Builder.new()
	b.frame(at,yaw)
	var height := stories*2.76+.36
	var plaster: Color = WALLS[key]
	var seed := absi(roundi(at.z*3.-at.x*5.))
	var green := seed%3!=0
	var roof := COPPER if green else Color("#ac4933")
	var accent := SEA if seed%2==0 else SKY
	b.box(Vector3(0.,height*.5,0.),Vector3(width,height,depth),Builder.PLASTER,plaster,2.,true)
	b.box(Vector3(0.,.014,0.),Vector3(width+.105,.81,depth+.105),Builder.BRICK,Color("#cbad97"))
	b.box(Vector3(0.,.443,.0),Vector3(width+.18,.107,depth+.18),Builder.PLASTER,PUTTY)
	b.box(Vector3(0.,height-.119,.0),Vector3(width+.208,.192,depth+.208),Builder.PLASTER,PUTTY)
	b.box(Vector3(0.,height+.013,.0),Vector3(width+.376,.104,depth+.376),Builder.METAL,roof.darkened(.19))
	_roof(b,width,depth,height,roof,.77 if green else .93)
	_stack(b,Vector3(width*.282,height+.37,.57))
	_stack(b,Vector3(-width*.356,height+.22,-1.935))
	_aerial(b,Vector3(-width*.12,height+.63,-1.31))
	for face in 4:
		var angle := yaw+face*PI*.5
		var half := depth*.5 if face%2==0 else width*.5
		var span := width if face%2==0 else depth
		var center := at+Vector3(0.,0.,half).rotated(Vector3.UP,angle)
		b.frame(center,angle)
		var count := bays if face%2==0 else 3
		var pitch := (span-.85)/count
		var entry := -8.15-at.x if home else .0
		var number := 12 if home else 3+seed%28
		# The actual opening at Sadovaya 12 belongs to FridayPlaces.
		if face == 0 and not home:
			_door(b,Vector3(entry,.0,.0),accent.darkened(.31),number)
		if face == 0 and home:
			_entrance(b,entry)
		var balcony_slot := (seed+face)%2
		for floor_index in stories:
			var y := 1.013+floor_index*2.76
			if floor_index>0:
				b.panel(.0,y-.735,.008,span,.033,Builder.SOLID,plaster.darkened(.21),1)
			for bay in count:
				var x := (float(bay)-float(count-1)*.5)*pitch
				if face==0 and floor_index==0 and absf(x-entry)<1.605:
					continue
				var variant := seed+bay*7+face*3+floor_index*13
				var near_side := face==0 or (face%2!=0 and (center.x-at.x)*at.x<0.)
				var feature := bay==balcony_slot or (count>=5 and bay==count-1)
				var balcony := near_side and feature and floor_index>0
				var special := home or center.z>175. and center.z<222.
				var glass := Builder.FLAT if special or variant%5!=0 else 5+variant%2
				if variant%6==1 and floor_index>=2:
					glass=10
				var intensity := .79 if variant%5 in [1,2,4] else .09
				_window(b,x,y,glass,intensity,near_side or floor_index<2)
				if balcony:
					var trim := accent if variant%4!=1 else Color("#d79d67")
					_balcony(b,Vector3(x,y-.741,.0),trim,variant,special)
				elif floor_index==0 and near_side and bay%2==0:
					b.flower_box(Vector3(x,y-.121,.207),.965,accent.darkened(.25),PINK if variant%3 else GOLD)
				elif (near_side and variant%11==2) or (special and floor_index==2 and bay==1):
					_air_unit(b,Vector3(x+.133,y-.481,.0))
		if face%2==1:
			_drain(b,span*.5-.179,height)
			if at.x<0. and face==1 or at.x>0. and face==3:
				_address(b,Vector3(-span*.5+.705,2.721,.069),number)
	b.finish(_host,_paint)


func _window(b: Builder,x: float,y: float,tile: int,intensity: float,details := true) -> void:
	b.panel(x,y-.053,.014,1.47,1.54,Builder.SOLID,SHADE,1)
	b.panel(x,y,.028,1.361,1.412,tile,Color.WHITE,1,intensity)
	b.box(Vector3(x,y-.034,.077),Vector3(1.524,.08,.244),Builder.PLASTER,PUTTY)
	if details:
		b.box(Vector3(x,y+1.454,.048),Vector3(1.527,.061,.131),Builder.PLASTER,PUTTY)
		for s: int in [-1,1]:
			b.box(Vector3(x+.707*s,y+.706,.032),Vector3(.055,1.421,.071),Builder.PLASTER,CREAM)


func _balcony(b: Builder,p: Vector3,shade: Color,variant: int,special: bool) -> void:
	var glazed := variant%5==2
	b.box(p+Vector3(.0,.0,.484),Vector3(1.882,.143,1.03),Builder.PLASTER,PUTTY)
	b.box(p+Vector3(.0,.418,.966),Vector3(1.842,.643,.059),Builder.METAL,shade)
	b.box(p+Vector3(.0,.914,.966),Vector3(1.87,.061,.068),Builder.METAL,IRON)
	for side: int in [-1,1]:
		b.box(p+Vector3(side*.886,.417,.48),Vector3(.057,.624,.944),Builder.METAL,shade.darkened(.125))
		b.box(p+Vector3(side*.883,.491,.968),Vector3(.056,.89,.061),Builder.METAL,IRON)
		b.box(p+Vector3(side*.893,.912,.487),Vector3(.054,.061,.972),Builder.METAL,IRON)
	if special:
		for i in 9:
			b.box(p+Vector3(-.748+.187*i,.414,1.001),Vector3(.023,.621,.024),Builder.METAL,shade.lightened(.157))
	for i in 6:
		b.box(p+Vector3(-.72+.288*i,.839,.966),Vector3(.027,.208,.03),Builder.METAL,IRON)
	if glazed:
		b.box(p+Vector3(.0,2.383,.5),Vector3(1.924,.096,1.12),Builder.METAL,shade)
		b.panel(p.x,p.y+.941,1.,1.777,1.415,Builder.FLAT,Color("#d4d4d8"),1,.54)
		for side: int in [-1,1]:
			b.box(p+Vector3(side*.889,1.637,.973),Vector3(.066,1.423,.068),Builder.TIMBER,PUTTY)
			b.box(p+Vector3(side*.876,1.635,.49),Vector3(.061,1.411,.955),Builder.METAL,Color("#657b85"))
	elif variant%3==0:
		b.flower_box(p+Vector3(.0,.795,1.06),1.32,shade.darkened(.33),PINK if variant%2 else GOLD)
	elif special and variant%3==1:
		var a := p+Vector3(-.85,1.991,.912)
		var d := p+Vector3(.85,1.991,.912)
		b.string_lights(a,d,.064,9,false)
		for i in 3:
			var cloth := [CREAM,SKY,CORAL][(i+variant)%3] as Color
			var length := .42 if i==1 else .68
			b.box(p+Vector3(-.506+.47*i,1.943-length*.5,.921),Vector3(.358,length,.037),Builder.SOLID,cloth)
		for side: int in [-1,1]:
			b.box(p+Vector3(side*.856,1.48,.905),Vector3(.029,1.083,.031),Builder.METAL,IRON)


func _air_unit(b: Builder,p: Vector3) -> void:
	b.box(p+Vector3(0.,0.,.21),Vector3(.73,.39,.362),Builder.METAL,Color("#d6d7c8"))
	b.rod(p+Vector3(-.11,0.,.39),p+Vector3(-.11,0.,.402),.164,IRON,Builder.SOLID,12)
	for i in 5:
		b.box(p+Vector3(-.11,.054*(i-2),.408),Vector3(.32,.014,.021),Builder.METAL,CREAM)
	b.box(p+Vector3(.212,.051,.4),Vector3(.15,.042,.016),Builder.METAL,COPPER)


func _drain(b: Builder,x: float,h: float) -> void:
	b.rod(Vector3(x,.35,.13),Vector3(x,h,.13),.076,IRON,Builder.METAL)
	b.rod(Vector3(x,.37,.13),Vector3(x,.16,.33),.075,IRON,Builder.METAL)
	for i in ceili(h/2.76):
		b.rod(Vector3(x,.81+i*2.76,.13),Vector3(x,.914+i*2.76,.13),.092,BRONZE,Builder.METAL)


func _stack(b: Builder,p: Vector3) -> void:
	b.box(p+Vector3.UP*.512,Vector3(.86,1.39,.64),Builder.BRICK,Color("#f2d5b5"))
	b.box(p+Vector3.UP*1.171,Vector3(.952,.119,.731),Builder.PLASTER,PUTTY)
	for x in [-.212,.212]:
		b.rod(p+Vector3(x,1.214,0.),p+Vector3(x,1.48,0.),.159,IRON,Builder.METAL)


func _aerial(b: Builder,p: Vector3) -> void:
	b.beam(p,p+Vector3.UP*2.76,.039,IRON)
	b.beam(p+Vector3(-.99,2.62,.0),p+Vector3(.99,2.62,.0),.042,IRON)
	for i in 4:
		var x := -.836+.51*i
		b.beam(p+Vector3(x,2.62,-.42),p+Vector3(x,2.62,.42),.036,IRON)
	b.beam(p+Vector3(-.53,1.74,.0),p+Vector3(.53,1.74,.0),.031,IRON)


func _roof(b: Builder,width: float,depth: float,y: float,color: Color,rise: float) -> void:
	var half := width*.5+.27
	var end := depth*.5+.24
	var ridge := half-minf(end*.71,half*.78)
	var a := Vector3(-ridge,y+rise,.0)
	var d := Vector3(ridge,y+rise,.0)
	b.beam(a,d,.117,color.lightened(.135))
	for s: int in [-1,1]:
		var left := Vector3(-half,y,end*s)
		var right := Vector3(half,y,end*s)
		var top := d if s>0 else a
		var side := Vector3(half*s,y,-end)
		var peak := Vector3(half*s,y,end)
		b.quad(left,right,d,a,Vector3(.0,end,rise*s),Builder.METAL,Vector2.ONE,color)
		b.quad(side,peak,top,top,Vector3(rise*s,half-ridge,0.),Builder.METAL,Vector2.ONE,color.lightened(.029))
		b.beam(left,a,.083,color.lightened(.161))
		b.beam(right,d,.083,color.lightened(.161))
		b.beam(left,right,.088,color.darkened(.17))
		for i in range(1,ceili(ridge*2.0)):
			var x := i-ridge
			b.beam(Vector3(x,y,end*s),Vector3(x,y+rise,.0),.035,color.lightened(.13))


func _door(b: Builder,p: Vector3,tone: Color,number: int) -> void:
	b.box(p+Vector3(.0,1.127,.069),Vector3(1.343,2.254,.159),Builder.METAL,IRON)
	b.box(p+Vector3(.0,1.113,.147),Vector3(1.115,2.11,.051),Builder.METAL,tone)
	b.box(p+Vector3(.0,1.637,.181),Vector3(.751,.612,.034),Builder.METAL,Color("#30465a"))
	b.box(p+Vector3(.0,1.637,.197),Vector3(.041,.621,.017),Builder.METAL,CREAM)
	b.box(p+Vector3(.412,1.098,.225),Vector3(.055,.27,.061),Builder.METAL,CREAM)
	b.box(p+Vector3(.0,2.384,.446),Vector3(1.878,.124,1.04),Builder.METAL,COPPER)
	b.box(p+Vector3(.0,2.298,.429),Vector3(.409,.056,.248),Builder.BULB,Color("#ffbb6d"))
	b.box(p+Vector3(.0,.052,.28),Vector3(1.366,.104,.615),Builder.PLASTER,PUTTY)
	b.box(p+Vector3(-.876,1.748,.082),Vector3(.251,.298,.105),Builder.METAL,IRON)
	b.sign_text(_host,p+Vector3(-.876,1.748,.141),str(number),.135,CREAM)


func _address(b: Builder,p: Vector3,number: int) -> void:
	b.box(p,Vector3(1.394,.372,.091),Builder.SOLID,PUTTY)
	b.box(p+Vector3.BACK*.043,Vector3(1.349,.333,.033),Builder.METAL,Color("#195267"))
	b.sign_text(_host,p+Vector3.BACK*.068,"САДОВАЯ  %d" % number,.124,CREAM)


func _entrance(b: Builder,x: float) -> void:
	var base := Vector3(x,.0,.0)
	_address(b,base+Vector3(1.99,2.386,.154),12)
	b.box(base+Vector3(1.074,1.468,.532),Vector3(.248,.49,.069),Builder.METAL,IRON)
	b.box(base+Vector3(1.074,1.62,.573),Vector3(.18,.081,.022),Builder.BULB,SEA)
	for j in 4:
		for i in 3:
			b.box(base+Vector3(1.028+i*.044,1.35+.05*j,.577),Vector3(.033,.031,.027),Builder.METAL,CREAM)
	b.box(base+Vector3(-1.834,1.53,.218),Vector3(.966,1.379,.124),Builder.TIMBER,COFFEE)
	b.box(base+Vector3(-1.834,1.53,.285),Vector3(.875,1.298,.028),Builder.PLASTER,Color("#bd9a74"))
	b.sign_text(_host,base+Vector3(-1.834,2.058,.308),"ОБЪЯВЛЕНИЯ",.073,IRON)
	for i in 4:
		var poster := base+Vector3(-2.014+.392*(i%2),1.22+.478*floori(i/2.),.308)
		b.box(poster,Vector3(.338,.424,.023),Builder.SOLID,PAPER if i%2 else CREAM)
		for j in 5:
			b.box(poster+Vector3(.0,.115-j*.051,.017),Vector3(.169+.023*((i+j)%4),.012,.01),Builder.SOLID,CORAL if j==0 else IRON)
	b.box(base+Vector3(.0,2.764,.812),Vector3(2.958,.195,.189),Builder.METAL,COPPER)
	b.box(base+Vector3(.0,2.848,.328),Vector3(3.03,.082,1.283),Builder.METAL,COPPER)
	b.sign_text(_host,base+Vector3(.0,2.758,.912),"ПОДЪЕЗД  2",.111,CREAM)
	for side: int in [-1,1]:
		b.beam(base+Vector3(side*1.29,2.25,.199),base+Vector3(side*1.29,2.719,.832),.051,IRON)
	b.flower_box(base+Vector3(2.518,.0,.233),1.96,PUTTY,PINK)
	b.flower_box(base+Vector3(-2.076,.0,.451),1.4,PUTTY,CORAL,true)


func public_hall(at: Vector3,yaw: float,baths := false) -> void:
	var b := Builder.new()
	b.frame(at,yaw)
	var width := 16.1 if baths else 12.95
	var height := 6.92 if baths else 5.16
	var depth := 7.68
	var w := Vector3(width,.0,depth).rotated(Vector3.UP,yaw).abs()
	_host._remember_building(at,w.x,w.z)
	var walls := Color("#e9c89b") if baths else Color("#edb783")
	var patina := Color("#38847a") if baths else Color("#397569")
	b.box(Vector3(0.,height*.5,0.),Vector3(width,height,depth),Builder.PLASTER,walls,2.,true)
	b.box(Vector3(0.,.157,0.),Vector3(width+.151,.996,depth+.163),Builder.PLASTER,Color("#c49e7f"))
	b.box(Vector3(0.,.667,.0),Vector3(width+.235,.121,depth+.227),Builder.PLASTER,PUTTY)
	b.box(Vector3(0.,height-.284,.0),Vector3(width+.213,.193,depth+.219),Builder.PLASTER,CREAM)
	b.box(Vector3(0.,height-.073,.0),Vector3(width+.371,.173,depth+.312),Builder.PLASTER,PUTTY)
	b.box(Vector3(0.,height+.093,.0),Vector3(width+.481,.131,depth+.476),Builder.METAL,patina.darkened(.25))
	_roof(b,width,depth,height+.132,patina,1.55 if baths else 1.97)
	if baths:
		var p := Vector3(width*.273,height,-1.149)
		for i in 11:
			b.rod(p+Vector3.UP*i*1.039,p+Vector3.UP*(i+1)*1.039,.872-i*.031,CREAM if i%3==1 else Color("#e5b9a5"),Builder.PLASTER if i%3==1 else Builder.BRICK,16,.872-(i+1)*.031)
		b.rod(p+Vector3.UP*11.32,p+Vector3.UP*11.55,.677,IRON,Builder.METAL,16)
		b.rod(p+Vector3.UP*11.55,p+Vector3.UP*11.62,.51,COFFEE,Builder.SOLID,16)
		_stack(b,Vector3(-4.7,height+.43,1.92))
	else:
		b.box(Vector3(.0,height+.45,1.98),Vector3(1.785,.981,1.216),Builder.PLASTER,PUTTY)
		b.box(Vector3(.0,height+1.004,1.978),Vector3(1.94,.188,1.472),Builder.METAL,patina.darkened(.22))
		b.panel(.0,height+.274,2.591,.909,.583,28,Color.WHITE,1)
	for side in 4:
		var half := depth*.5 if side%2==0 else width*.5
		var span := width if side%2==0 else depth
		var angle := yaw+PI*.5*side
		b.frame(at+Vector3(.0,.0,half).rotated(Vector3.UP,angle),angle)
		for i in [-1,1]:
			b.box(Vector3(i*(span*.5-.232),height*.5,.071),Vector3(.46,height-.45,.211),Builder.PLASTER,PUTTY)
			for h in 5:
				b.box(Vector3(i*(span*.5-.247),.856+h*.423,.191),Vector3(.537,.364,.063),Builder.PLASTER,CREAM)
		var bays := 3 if side%2==1 else (7 if baths else 5)
		for slot in bays:
			var x := (slot-(bays-1)*.5)*(span-1.11)/bays
			if side==0 and absf(x)<.3:
				continue
			_arch(b,x,.97,1.473,4.67 if baths else 3.053)
		if side!=0:
			continue
		b.box(Vector3(.0,2.14,.153),Vector3(1.994,2.965,.16),Builder.TIMBER,COFFEE)
		for s: int in [-1,1]:
			b.box(Vector3(.454*s,2.12,.253),Vector3(.834,2.746,.09),Builder.TIMBER,Color("#a66336"))
			b.box(Vector3(.454*s,2.558,.302),Vector3(.653,1.55,.042),Builder.METAL,Color("#345262"))
			b.box(Vector3(.454*s,1.23,.306),Vector3(.612,.742,.054),Builder.TIMBER,COFFEE)
			b.rod(Vector3(s*.092,1.51,.385),Vector3(s*.092,1.93,.385),.028,GOLD,Builder.METAL)
		for x in [-1.64,1.64]:
			var p := Vector3(x,.618,1.236)
			b.box(p,Vector3(.661,.469,.693),Builder.PLASTER,PUTTY)
			b.rod(p+Vector3.UP*.23,p+Vector3.UP*(height-1.31),.253,CREAM,Builder.PLASTER,12,.197)
			b.rod(p+Vector3.UP*.24,p+Vector3.UP*.389,.323,PUTTY,Builder.PLASTER,12)
			b.rod(p+Vector3.UP*(height-1.456),p+Vector3.UP*(height-1.277),.316,PUTTY,Builder.PLASTER,12)
			b.box(p+Vector3.UP*(height-1.221),Vector3(.667,.151,.661),Builder.PLASTER,CREAM)
			b.box(Vector3(x,2.844,.316),Vector3(.083,.493,.681),Builder.METAL,IRON)
			b.oval(Vector3(x,2.74,.648),Vector3(.156,.271,.152),Color("#ffc376"),Builder.BULB,10)
		b.box(Vector3(.0,height-.324,.81),Vector3(4.524,.54,1.891),Builder.PLASTER,PUTTY)
		b.box(Vector3(.0,height+.004,.835),Vector3(4.765,.143,1.968),Builder.METAL,patina)
		b.sign_text(_host,Vector3(.0,height-.313,1.766),"1936" if baths else "1912",.238,COFFEE)
		for i in 5:
			b.box(Vector3(.0,.062+i*.139,1.25-.144*i),Vector3(4.076,.157,2.898-.328*i),Builder.PLASTER,PUTTY.lightened(.023*i))
		b.collider(Vector3(0.,.349,1.26),Vector3(4.066,.69,2.82))
		for hand: int in [-1,1]:
			b.flower_box(Vector3(hand*3.433,.0,.866),1.79,PUTTY,CORAL,true)
			b.collider(Vector3(hand*3.433,.171,.866),Vector3(1.76,.341,.527))
	Builder.haloes(_host,b.bulbs,1.67,_haloes)
	b.finish(_host,_paint)


func _arch(b: Builder,x: float,bottom: float,width: float,height: float) -> void:
	var p := Vector3(x,bottom,.035)
	var radius := width*.5
	var arc := p+Vector3.UP*(height-radius)
	b.panel(x,bottom,.029,width,height,42,Color("#b3c8c2"),1,.53)
	for s: int in [-1,1]:
		b.box(p+Vector3(radius*s,(height-radius)*.5,.041),Vector3(.117,height-radius,.187),Builder.PLASTER,CREAM)
		b.box(p+Vector3(radius*s*.42,(height-radius*.56)*.5,.052),Vector3(.049,height-radius*.56,.061),Builder.TIMBER,PUTTY)
	for i in 4:
		b.box(p+Vector3(.0,(height-radius)*(.24+i*.248),.056),Vector3(width,.056,.073),Builder.TIMBER,PUTTY)
	var last := arc+Vector3.RIGHT*radius
	for i in range(1,11):
		var next := arc+Vector3(cos(PI*i/10.),sin(PI*i/10.),.0)*radius
		b.beam(last,next,.124,CREAM,.151)
		last = next
	b.box(p+Vector3(.0,-.04,.068),Vector3(width+.34,.107,.253),Builder.PLASTER,CREAM)


func shop(at: Vector3,size: Vector3,key: String,title: String,hours: String) -> void:
	var b := Builder.new()
	var tone: Color = WALLS[key]
	var mark := Color("#287f58") if title=="АПТЕКА" else (Color("#a73c2d") if title=="ХЛЕБ" else Color("#2d687b"))
	_host._remember_building(at,size.x,size.z)
	b.frame(at)
	b.box(Vector3.UP*size.y*.5,size,Builder.PLASTER,tone,1.,true)
	b.box(Vector3.UP*.061,Vector3(size.x+.121,.627,size.z+.148),Builder.BRICK,Color("#d7aaa1"))
	b.box(Vector3.UP*(size.y+.022),Vector3(size.x+.276,.214,size.z+.281),Builder.METAL,IRON)
	b.box(Vector3.UP*(size.y-.132),Vector3(size.x+.167,.176,size.z+.207),Builder.PLASTER,PUTTY)
	_roof(b,size.x,size.z,size.y+.12,mark.darkened(.19),.71)
	_stack(b,Vector3(size.x*.292,size.y+.267,-1.586))
	for side in 4:
		var angle := side*PI*.5
		var span := size.x if side%2==0 else size.z
		var offset := size.z if side%2==0 else size.x
		b.frame(at+Vector3(.0,.0,offset*.5).rotated(Vector3.UP,angle),angle)
		var facing := side==0 or (at.x<.0 and side==1) or (at.x>.0 and side==3)
		if not facing:
			for i in 3:
				_window(b,span*.247*(i-1),.819,6,.18)
			_drain(b,span*.5-.243,size.y)
			continue
		var entrance := -size.x*.22
		if side==0:
			_door(b,Vector3(entrance,0.,0.),mark,8+roundi(absf(at.x)))
		for i in 3:
			var x := span*(i-1)*.272
			if side==0 and absf(x-entrance)<1.567:
				continue
			b.box(Vector3(x,1.377,.059),Vector3(1.969,1.757,.127),Builder.METAL,mark)
			var tile := Builder.SHOP if title=="ХЛЕБ" else 7
			b.panel(x,.578,.131,1.813,1.604,tile,Color.WHITE,1,.78)
			b.box(Vector3(x,.535,.136),Vector3(2.037,.09,.319),Builder.PLASTER,CREAM)
			if title!="ХЛЕБ":
				b.box(Vector3(x,1.367,.151),Vector3(.055,1.591,.073),Builder.METAL,CREAM)
		b.canopy(Vector3(.0,2.651,.04),span-.67,.825,mark,.275)
		b.box(Vector3(.0,size.y-.511,.088),Vector3(span*.764,.553,.213),Builder.METAL,mark)
		b.sign_text(_host,Vector3(.0,size.y-.511,.202),title,.323,CREAM)
		if side==0:
			b.box(Vector3(span*.192,1.371,.194),Vector3(1.964,.266,.041),Builder.SOLID,PAPER)
			b.sign_text(_host,Vector3(span*.192,1.371,.222),hours,.117,IRON)
		else:
			b.flower_box(Vector3(.0,.0,.413),1.719,PUTTY,PINK,true)
	b.finish(_host,_paint)


func street() -> void:
	_street = Builder.new()
	# Keep the taxi stand, the ambulance yard, the rail approach and the shared
	# leisure lots free. Secondary courtyards open to the west grid.
	house(Vector3(-10.33,.0,203.14),4,5,"ochre",.0,true)
	house(Vector3(-10.44,.0,189.98),4,6,"green")
	house(Vector3(-8.63,.0,173.65),5,5,"coral",PI*.5)
	house(Vector3(-24.3,-.125,168.19),4,8,"cream",PI*.5)
	house(Vector3(-31.76,-.112,201.3),5,7,"sky",PI*.5)
	house(Vector3(-24.76,-.11,128.29),3,7,"cream")
	house(Vector3(-27.23,-.129,93.),4,6,"terracotta",PI*.5)
	house(Vector3(-13.82,.0,32.68),4,5,"ochre")
	house(Vector3(32.97,-.163,165.19),5,6,"cream",-PI*.5)
	house(Vector3(25.23,-.14,166.97),3,4,"terracotta")
	house(Vector3(33.94,-.132,200.12),5,5,"ochre",-PI*.5)
	house(Vector3(39.82,.0,216.07),4,7,"green")
	house(Vector3(25.63,-.148,15.),4,4,"green",PI)
	public_hall(Vector3(26.81,-.12,211.84),-PI*.5)
	public_hall(Vector3(36.22,-.147,182.93),-PI*.5,true)
	_private_garden()
	_street.flush_draw(_host,_paint,"YardBench")
	_poles()
	_street.flush_draw(_host,_paint,"UtilityPoles")
	_approach()
	_street.flush_draw(_host,_paint,"CivicSquare")
	_ambulance()
	_pawnshop()
	_plantings()
	preload("res://world/brod/wayfinding.gd").sadovaya(_street,_host,_paint)
	Builder.haloes(_host,_street.bulbs,1.64,_haloes)
	_street.finish(_host,_paint)
	_street = null


func lamp_post(point: Vector3,direction: float) -> void:
	var b := Builder.new()
	b.lamp_post(point,direction)
	Builder.haloes(_host,b.bulbs,2.49,_haloes)
	b.finish(_host,_paint)


func _private_garden() -> void:
	var b := _street
	b.frame(Vector3(-6.31,.0,209.977))
	b.flower_box(Vector3.ZERO,4.26,PUTTY,PINK,true)
	b.collider(Vector3(.0,.183,.0),Vector3(4.26,.366,.514))
	for side: int in [-1,1]:
		var p := Vector3(2.168*side,.0,.0)
		b.box(p+Vector3.UP*.34,Vector3(.167,.68,.584),Builder.BRICK,CREAM)
		b.box(p+Vector3.UP*.699,Vector3(.223,.082,.69),Builder.PLASTER,CREAM)
	b.box(Vector3(.0,.489,.226),Vector3(4.22,.048,.051),Builder.METAL,IRON)
	for i in 14:
		b.box(Vector3((i-6.5)*.3,.57,.221),Vector3(.029,.476,.031),Builder.METAL,IRON)
	b.box(Vector3(.0,.802,.223),Vector3(4.22,.036,.051),Builder.METAL,IRON)
	b.frame(Vector3(-10.53,.0,211.1))
	b.bench(Vector3.ZERO,2.42)
	b.frame(Vector3(-4.66,.0,210.83),PI*.5)
	b.bench(Vector3(.0,.0,.0),1.35)
	b.frame(Vector3.ZERO)
	b.string_lights(Vector3(-5.28,4.427,206.91),Vector3(-4.86,4.611,209.83),.45,8)
	var light := OmniLight3D.new()
	light.position = Vector3(-7.98,2.25,207.83)
	light.omni_range = 4.86
	light.light_color = Color("#ffca82")
	light.distance_fade_enabled = true
	light.distance_fade_begin = 26.
	light.distance_fade_length = 13.
	_host.add_child(light)
	_lights.append(light)


func _poles() -> void:
	var b := _street
	var previous := Vector3.ZERO
	for z: float in [14.8,49.13,98.17,124.4,168.3,202.1,221.2]:
		var at := Vector3(-2.988,.0,z)
		b.rod(at+Vector3.DOWN*.15,at+Vector3.UP*7.18,.13,Color("#9d9b8c"),Builder.PLASTER,8,.087)
		b.collider(at+Vector3.UP*3.47,Vector3(.167,7.09,.17))
		b.box(at+Vector3.UP*6.76,Vector3(1.19,.083,.096),Builder.METAL,IRON)
		for side: int in [-1,1]:
			var end := at+Vector3(.476*side,6.791,.0)
			b.rod(end,end+Vector3.UP*.203,.069,CREAM,Builder.METAL)
			if previous!=Vector3.ZERO:
				var lower := previous+Vector3(.476*side,6.919,.0)
				b.string_lights(lower,end+Vector3.UP*.128,.74,12,false)
		if z in [202.1]:
			b.string_lights(at+Vector3.UP*6.84,Vector3(-5.05,6.106,z+.54),.274,8,false)
		previous = at


func _approach() -> void:
	var b := _street
	# House number on the end wall, decorative metalwork at the entrance and
	# a footpath to the small civic square on the eastern side of the road.
	b.frame(Vector3(20.24,-.063,211.84),-PI*.5)
	for side: int in [-1,1]:
		var p := Vector3(side*4.623,.0,.0)
		b.lamp_post(p,-side)
		b.collider(p+Vector3.UP*1.81,Vector3(.19,3.62,.19))
		b.flower_box(p+Vector3(side*.869,.0,.15),1.409,Color("#d3baa0"),PINK,true)
		b.frame(Vector3(20.67,-.077,211.84+side*2.773),-PI*.5)
		b.bench(Vector3.ZERO,2.162)
		b.frame(Vector3(20.24,-.063,211.84),-PI*.5)
	b.frame(Vector3.ZERO)
	for side: int in [-1,1]:
		for i in 3:
			var at := Vector3(19.434,-.13,211.84+side*(2.20+i*.886))
			b.rod(at,at+Vector3.UP*.78,.064,IRON,Builder.METAL)
			b.rod(at+Vector3.UP*.70,at+Vector3.UP*.765,.082,GOLD,Builder.METAL)
	b.frame(Vector3.ZERO)


func _ambulance() -> void:
	var b := Builder.new()
	b.frame(Vector3(-9.,.0,142.99))
	for side: int in [-1,1]:
		var x := float(side)*3.62
		b.box(Vector3(x,1.94,.316),Vector3(.581,.242,.141),Builder.SOLID,CREAM)
		b.box(Vector3(x,1.94,.317),Vector3(.237,.584,.139),Builder.SOLID,CREAM)
		b.box(Vector3(x,1.94,.405),Vector3(.481,.167,.052),Builder.METAL,CORAL)
		b.box(Vector3(x,1.94,.406),Vector3(.164,.472,.052),Builder.METAL,CORAL)
		b.panel(side*2.24,1.135,.381,1.653,1.254,Builder.FLAT,Color.WHITE,1,.42)
		b.canopy(Vector3(side*2.73,2.659,.29),1.66,.693,COPPER,.16)
		if side < 0:
			b.flower_box(Vector3(side*2.75,.0,.821),1.471,PUTTY,PINK,true)
			b.collider(Vector3(side*2.72,.18,.81),Vector3(1.44,.36,.55))
		else:
			b.flower_box(Vector3(2.22,.94,.423),1.47,COPPER,CORAL)
	b.frame(Vector3(-4.896,.0,139.11),PI*.5)
	for i in 3:
		_window(b,(i-1)*2.17,1.114,Builder.FLAT,.46)
	b.box(Vector3(.0,3.365,.139),Vector3(5.436,.642,.211),Builder.METAL,COPPER)
	b.sign_text(_host,Vector3(.0,3.365,.249),"СКОРАЯ ПОМОЩЬ",.345,CREAM)
	b.frame(Vector3(-9.,4.315,138.93))
	_roof(b,8.22,8.16,.112,COPPER,.932)
	_aerial(b,Vector3(-1.74,.555,.38))
	b.finish(_host,_paint)


func _plantings() -> void:
	var b := _street
	for p: Vector2 in [Vector2(-3.31,189.44),Vector2(-3.42,168.93),Vector2(-3.21,164.81),Vector2(-3.61,132.76),Vector2(-3.28,122.37),Vector2(-3.29,85.45),Vector2(-3.65,49.92),Vector2(-3.45,32.51),Vector2(19.57,188.91),Vector2(19.73,168.44),Vector2(19.91,115.429),Vector2(19.86,70.25),Vector2(19.78,48.46)]:
		if roundi(p.y) in [133,85,189]:
			_street.flush_draw(_host,_paint,"StreetGarden")
		b.frame(Vector3(p.x,.0,p.y),PI*.5*signf(-p.x))
		b.flower_box(Vector3.ZERO,1.984,PUTTY,PINK if p.x<0. else CORAL,true)
		b.collider(Vector3(.0,.18,.0),Vector3(1.963,.368,.526))
	b.frame(Vector3.ZERO)
	for p: Vector2 in [Vector2(-4.244,212.912),Vector2(21.78,217.8),Vector2(21.48,205.20),Vector2(20.65,195.58),Vector2(28.43,190.41),Vector2(-17.99,205.08),Vector2(-5.22,193.83),Vector2(-14.77,178.23),Vector2(-15.05,164.32),Vector2(-16.69,141.83),Vector2(-20.46,125.78),Vector2(-21.45,110.79),Vector2(-11.51,106.32),Vector2(-19.72,92.15),Vector2(-23.2,78.43),Vector2(-16.35,58.414),Vector2(-21.22,43.61),Vector2(-10.63,40.31),Vector2(31.97,102.51),Vector2(32.46,86.32),Vector2(34.79,69.97),Vector2(33.44,44.6)]:
		var tree: Node3D = BIRCH.instantiate()
		tree.position = Vector3(p.x,-.079 if absf(p.x)<22.5 else -.24,p.y)
		tree.scale = Vector3.ONE*(.588+.098*sin(p.y))
		tree.rotation.y = p.y*1.47
		_host.add_child(tree)


func _pawnshop() -> void:
	var kiosk := Builder.new()
	var center := Vector3(-4.804,.0,147.972)
	_host._remember_building(center,2.86,3.49)
	kiosk.frame(center,PI*.5)
	kiosk.box(Vector3.UP*1.451,Vector3(3.49,2.90,2.86),Builder.PLASTER,Color("#dcb97a"),1.,true)
	kiosk.box(Vector3.UP*.247,Vector3(3.557,.57,2.924),Builder.BRICK,PUTTY)
	kiosk.box(Vector3.UP*2.902,Vector3(3.67,.13,3.05),Builder.METAL,IRON)
	_roof(kiosk,3.51,2.87,2.963,Color("#90482e"),.453)
	kiosk.frame(center+Vector3.BACK*1.745,.0)
	kiosk.box(Vector3(.0,2.325,.032),Vector3(2.671,.535,.083),Builder.TIMBER,COFFEE)
	kiosk.box(Vector3(.0,2.325,.083),Vector3(2.569,.456,.035),Builder.METAL,Color("#822f25"))
	kiosk.sign_text(_host,Vector3(.0,2.325,.108),"ЛОМБАРД",.273,CREAM)
	for side in 2:
		var angle := (1.+side)*PI*.5
		var depth := 1.43 if side==0 else 1.745
		kiosk.frame(center+Vector3.BACK.rotated(Vector3.UP,angle)*depth,angle)
		kiosk.box(Vector3(.0,1.548,.052),Vector3(2.217,1.272,.127),Builder.TIMBER,COFFEE)
		kiosk.panel(.0,1.039,.126,2.027,1.071,7,Color.WHITE,1,.8)
		kiosk.box(Vector3(.0,1.003,.172),Vector3(2.242,.095,.37),Builder.TIMBER,COFFEE)
		for i in 8:
			kiosk.box(Vector3(-.937+.268*i,1.587,.153),Vector3(.019,1.116,.026),Builder.METAL,IRON)
		kiosk.box(Vector3(.0,2.584,.083),Vector3(2.702,.449,.121),Builder.METAL,Color("#822f25"))
		kiosk.sign_text(_host,Vector3(.0,2.584,.146),"ЛОМБАРД",.257,CREAM)
		kiosk.canopy(Vector3(.0,2.341,.06),2.557,.41,Color("#934518"),.065)
	kiosk.finish(_host,_paint)

