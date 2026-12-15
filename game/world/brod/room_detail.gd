extends RefCounted

## Small-scale furniture is grouped per room. Only interactive objects and
## moving clock hands are separate nodes.
const Builder := preload("res://world/brod/urban_mesh.gd")
const Finishes := preload("res://world/brod/finishes.gd")
const PAPER := Color("#ffe9bc")
const CLAY := Color("#b44926")
const AZURE := Color("#407577")
const OAT := Color("#f6dd99")
const ENAMEL := Color("#ecead3")
const DARK := Color("#352e26")
const BRONZE := Color("#c69c51")
const STEEL := Color("#79868a")
const BLUE := Color("#255477")
const DARK_WOOD := Color("#703c29")

var _parent: Node3D
var _trim := Finishes.frontage()
var _window_light := ShaderMaterial.new()
var _windows: Array[ShaderMaterial] = []
var _minute: Node3D
var _hours: Node3D
var _day := 1.
var _wet := .0


func _init(parent: Node3D) -> void:
	_parent = parent
	_window_light.shader = preload("res://world/brod/window_light.gdshader")


func set_hour(hour: float) -> void:
	if _hours != null:
		_hours.rotation.z = -fposmod(hour,12.)*TAU/12.
		_minute.rotation.z = -fposmod(hour,1.)*TAU
	_day = Finishes.daylight(hour)
	for view in _windows:
		view.set_shader_parameter("daylight",_day)
		view.set_shader_parameter("dusk",Finishes.dusk(hour))
	_window_light.set_shader_parameter("warmth",Finishes.dusk(hour))
	_window_light.set_shader_parameter("brightness",_day*(1.-_wet))
	_trim.set_shader_parameter("night",1.-_day)


func set_weather(wet: float) -> void:
	_wet = wet
	for view in _windows:
		view.set_shader_parameter("rain",wet)
	_window_light.set_shader_parameter("brightness",_day*(1.-_wet))


func outlook(at: Vector3,width: float,height: float,center := .54) -> void:
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://world/brod/outlook.gdshader")
	glass.set_shader_parameter("outlook",Finishes.VIEW)
	var height_ratio := .59 if absf(.5-center)>.18 else .86
	glass.set_shader_parameter("width",height_ratio*.425*width/height)
	glass.set_shader_parameter("crop_height",height_ratio)
	glass.set_shader_parameter("travel",.041 if height_ratio<.7 else .119)
	glass.set_shader_parameter("offset",center)
	_windows.append(glass)
	var panel := QuadMesh.new()
	panel.size = Vector2(width,height)
	panel.material = glass
	var window := MeshInstance3D.new()
	window.name = "ViewOverBrod"
	window.mesh = panel
	window.position = at
	window.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_parent.add_child(window)


func _shadow(b: Builder,at: Vector3,width: float,depth: float,strength := .41) -> void:
	var side := Vector3.RIGHT*width*.5
	var wall := Vector3.BACK*depth*.5
	b.quad(at-side+wall,at+side+wall,at+side-wall,at-side-wall,Vector3.UP,0,Vector2.ONE,Color("#211b22"),strength)


func _finish_shadows(b: Builder) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://world/brod/contact.gdshader")
	b.finish(_parent,mat)


func _sunlight(origin: Vector3,width: float,depth: float,lean: float) -> void:
	var plane := Builder.new()
	var x := Vector3.RIGHT*width*.5
	var z := Vector3(lean,.0,depth)
	plane.quad(origin-x+z,origin+x+z,origin+x,origin-x,Vector3.UP,0,Vector2.ONE,Color.WHITE)
	plane.finish(_parent,_window_light)


func _hang_picture(b: Builder,p: Vector3,extent: Vector2,scene: Texture2D) -> void:
	b.box(p,Vector3(extent.x+.12,extent.y+.12,.063),Builder.TIMBER,DARK_WOOD)
	b.box(p+Vector3.BACK*.031,Vector3(extent.x+.07,extent.y+.06,.026),Builder.SOLID,PAPER)
	var panel := QuadMesh.new()
	panel.size = extent
	var print_paint := StandardMaterial3D.new()
	print_paint.albedo_texture = scene
	print_paint.albedo_color = Color("#f2e2c6")
	print_paint.roughness = .96
	panel.material = print_paint
	var canvas := MeshInstance3D.new()
	canvas.mesh = panel
	canvas.name = "HolidayPhotograph"
	canvas.transform = Transform3D(b.rotation,b.world(p+Vector3.BACK*.048))
	_parent.add_child(canvas)


func _clock(b: Builder,center: Vector3) -> void:
	b.rod(center,center+Vector3.BACK*.069,.318,AZURE,Builder.METAL,32)
	b.rod(center+Vector3.BACK*.07,center+Vector3.BACK*.084,.294,PAPER,Builder.SOLID,32)
	var face := center+Vector3.BACK*.089
	for i in 12:
		var d := Vector3(cos(i*PI/6.),sin(i*PI/6.),0.)
		b.beam(face+d*(.205 if i%3==0 else .236),face+d*.271,.018,DARK)
	for minute in [true,false]:
		var holder := Node3D.new()
		holder.name = "MinuteHand" if minute else "HourHand"
		_parent.add_child(holder)
		holder.position = b.world(face+Vector3.BACK*(.025 if minute else .011))
		var dial := Builder.new()
		var length := .222 if minute else .158
		dial.box(Vector3.UP*length*.43,Vector3(.015 if minute else .026,length,.011),Builder.METAL,CLAY if minute else DARK)
		dial.finish(holder,_trim)
		if minute:
			_minute = holder
		else:
			_hours = holder
	b.rod(face,face+Vector3.BACK*.047,.023,BRONZE,Builder.METAL)


func _spices(b: Builder,p: Vector3,kind: int) -> void:
	var color := [CLAY,AZURE,DARK_WOOD,BLUE,Color("#a2a44c")][kind%5] as Color
	var top := .149 + (kind%3)*.021
	b.rod(p,p+Vector3.UP*top,.064,color,Builder.METAL,10)
	b.rod(p+Vector3.UP*.027,p+Vector3.UP*(top-.035),.066,OAT,Builder.SOLID,10)
	b.rod(p+Vector3.UP*top,p+Vector3.UP*(top+.024),.069,BRONZE,Builder.METAL,10)


func _cup(b: Builder,p: Vector3,shade: Color) -> void:
	b.rod(p,p+Vector3.UP*.115,.047,shade,Builder.METAL,12,.052)
	b.rod(p+Vector3.UP*.114,p+Vector3.UP*.119,.043,DARK_WOOD,Builder.SOLID,12)
	var last := p+Vector3(.046,.025,0.)
	for i in range(1,8):
		var t := i/7.
		var at := p+Vector3(.046+.039*sin(PI*t),.025+.073*t,.0)
		b.beam(last,at,.013,shade)
		last = at


func _flowerpot(b: Builder,p: Vector3,petals: Color) -> void:
	b.rod(p,p+Vector3.UP*.199,.089,CLAY,Builder.PLASTER,12,.128)
	b.rod(p+Vector3.UP*.171,p+Vector3.UP*.221,.141,Color("#da653d"),Builder.PLASTER,12)
	b.rod(p+Vector3.UP*.219,p+Vector3.UP*.223,.125,DARK_WOOD,Builder.SOLID,12)
	for i in 7:
		var d := Vector3(.098*cos(i*1.69),.316+.084*(i%3),.067*sin(i*1.69))
		b.beam(p+Vector3.UP*.22,p+d,.015,Color("#365930"))
		b.oval(p+d+Vector3(.044,-.069,.022),Vector3(.079,.039,.047),Color("#657f32"))
		b.oval(p+d+Vector3(-.039,-.044,.013),Vector3(.055,.047,.068),Color("#2f6d48"))
		b.oval(p+d,Vector3(.048,.037,.048),petals.lightened(.11*(i%3)),Builder.SOLID,8)


func kitchen(origin: Vector3) -> void:
	var b := Builder.new()
	b.frame(origin)
	# Stove hood and suspended rail. The tea is still hot when Sanya wakes.
	b.box(Vector3(.23,2.47,-3.75),Vector3(.39,1.14,.33),Builder.METAL,Color("#9aa49b"))
	b.box(Vector3(.23,1.98,-3.58),Vector3(.81,.138,.68),Builder.METAL,ENAMEL)
	b.box(Vector3(.21,1.934,-3.231),Vector3(.77,.042,.021),Builder.METAL,STEEL)
	for i in 4:
		b.box(Vector3(.063+.077*i,1.99,-3.22),Vector3(.050,.039,.03),Builder.SOLID,CLAY if i==3 else DARK)
	b.box(Vector3(-.684,1.79,-3.73),Vector3(.786,.061,.247),Builder.TIMBER,DARK_WOOD)
	for side: int in [-1,1]:
		var knob := Vector3(-1.89+.082*side,2.04,-3.348)
		b.rod(knob,knob+Vector3.BACK*.038,.026,BRONZE,Builder.METAL)
	b.box(Vector3(.256,1.35,-3.73),Vector3(.78,.052,.16),Builder.METAL,STEEL)
	for i in 3:
		_spices(b,Vector3(.009+.216*i,1.38,-3.717),2+i)
	for i in 4:
		_spices(b,Vector3(-.966+.184*i,1.824,-3.704),i)
	b.rod(Vector3(-1.58,1.55,-3.62),Vector3(-.45,1.55,-3.62),.019,STEEL,Builder.METAL,8)
	for i in 4:
		var p := Vector3(-1.493+i*.091,1.547,-3.62)
		b.rod(p,p+Vector3.DOWN*.263,.011,STEEL,Builder.METAL,6)
		b.oval(p+Vector3.DOWN*.302,Vector3(.036,.066,.01),STEEL,Builder.METAL)
	b.box(Vector3(-.79,1.305,-3.63),Vector3(.324,.508,.071),Builder.CLOTH,AZURE)
	b.box(Vector3(-1.37,.984,-3.41),Vector3(.380,.032,.316),Builder.TIMBER,Color("#cb9057"))
	for i in 4:
		b.oval(Vector3(-1.401+i*.057,1.06,-3.43),Vector3(.041,.062,.059),CLAY,Builder.SOLID,8)
	b.box(Vector3(-1.37,1.123,-3.43),Vector3(.131,.017,.027),Builder.SOLID,Color("#436337"))
	_cup(b,Vector3(-.985,.97,-3.55),ENAMEL)
	var kettle := Vector3(.15,1.125,-3.442)
	b.oval(kettle,Vector3(.152,.143,.152),CLAY,Builder.METAL,12)
	b.rod(kettle+Vector3(-.032,.008,0),kettle+Vector3(-.217,.109,0),.048,CLAY,Builder.METAL,8,.021)
	b.rod(kettle+Vector3.UP*.114,kettle+Vector3.UP*.138,.103,BRONZE,Builder.METAL)
	b.rod(kettle+Vector3.UP*.138,kettle+Vector3.UP*.17,.029,DARK)
	var last := kettle+Vector3.BACK*.125
	for i in range(1,9):
		var a := PI*i/8.
		var to := kettle+Vector3(.0,.246*sin(a),.125*cos(a))
		b.beam(last,to,.027,DARK)
		last = to
	_steam(origin+kettle+Vector3(-.219,.362,0.))
	# Pot holders and a woven blind over the sill.
	b.box(Vector3(2.66,1.298,-3.58),Vector3(2.54,.076,.46),Builder.TIMBER,PAPER)
	_flowerpot(b,Vector3(1.86,1.34,-3.486),Color("#e32951"))
	_flowerpot(b,Vector3(3.47,1.34,-3.461),Color("#ef9a21"))
	for i in 13:
		b.box(Vector3(1.821+.138*i,.69,-3.811),Vector3(.112,.774,.212),Builder.METAL,ENAMEL)
	for h in [.48,1.021]:
		b.rod(Vector3(1.61,h,-3.786),Vector3(4.603,h,-3.786),.034,ENAMEL)
	for i in 7:
		var p := Vector3(-4.135+(i%4)*.158,1.71 if i<4 else 1.1,-2.282)
		b.rod(p,p+Vector3.BACK*.025,.042,[AZURE,CLAY,BLUE,OAT][i%4])
	# A small radio and folded shopping note.
	b.box(Vector3(-3.784,1.976,-2.63),Vector3(.556,.263,.177),Builder.TIMBER,DARK_WOOD)
	b.box(Vector3(-3.783,1.972,-2.537),Vector3(.49,.197,.027),Builder.SOLID,OAT)
	for i in 12:
		b.box(Vector3(-3.997+.019*i,1.973,-2.52),Vector3(.008,.151,.006),Builder.SOLID,DARK)
	for x in [-3.69,-3.599]:
		b.rod(Vector3(x,1.982,-2.528),Vector3(x,1.982,-2.493),.034,AZURE)
	b.beam(Vector3(-3.963,2.08,-2.65),Vector3(-4.273,2.519,-2.652),.012,STEEL)
	b.box(Vector3(-4.012,.846,-2.301),Vector3(.238,.333,.013),Builder.SOLID,PAPER)
	for i in 6:
		b.box(Vector3(-4.018,.961-.031*i,-2.292),Vector3(.13+.013*(i%3),.005,.005),Builder.SOLID,DARK_WOOD)
	_clock(b,Vector3(-.731,2.602,-3.964))
	# Red enamel pendant and pleated rim.
	b.rod(Vector3(.9,3.25,-.77),Vector3(.9,2.87,-.77),.024,DARK)
	b.rod(Vector3(.9,2.70,-.77),Vector3(.9,2.975,-.77),.393,CLAY,Builder.METAL,24,.093,false)
	b.rod(Vector3(.9,2.686,-.77),Vector3(.9,2.71,-.77),.407,BRONZE,Builder.METAL,24)
	b.oval(Vector3(.9,2.66,-.77),Vector3(.216,.088,.216),Color("#ffc966"),Builder.BULB,12)
	_curtains(b, Vector3(2.66,2.84,-3.444))
	_pantry(b)
	_meal(b)
	_wall_decor(b,origin)
	b.finish(_parent,_trim)
	var shadows := Builder.new()
	shadows.frame(origin)
	for spot: Array in [[-.061,-.091,.622,.619,.91],[-.029,-.027,.725,.667,.395],
			[-.159,.266,.345,.325,.94],[-.13,.277,.417,.354,.56],
			[.248,.245,.18,.185,.87],[.27,.281,.245,.253,.37],
			[.506,-.076,.541,.523,.83],[.532,-.036,.68,.627,.35],
			[-.522,.146,.163,.302,.83],[-.431,-.185,.214,.116,.69],
			[-.623,-.318,.217,.192,.81],[-.56,-.265,.241,.29,.40]]:
		_shadow(shadows,Vector3(2.45+spot[0],.812,-.54+spot[1]),spot[2],spot[3],spot[4])
	_shadow(shadows,Vector3(2.45,.009,-.54),2.25,1.68,.43)
	for z in [-1.51,.4]:
		_shadow(shadows,Vector3(2.45,.011,z),.92,.93,.39)
	_shadow(shadows,Vector3(-3.82,.011,-2.74),1.96,1.95,.68)
	_shadow(shadows,Vector3(-.95,.01,-3.56),4.99,1.96,.61)
	_shadow(shadows,Vector3(2.65,.007,-3.85),3.18,1.54,.44)
	_shadow(shadows,Vector3(.0,.007,3.96),7.6,1.46,.26)
	for side: int in [-1,1]:
		_shadow(shadows,Vector3(side*4.51,.007,.0),1.42,11.2,.46)
	_finish_shadows(shadows)
	_sunlight(origin+Vector3(2.93,.014,-2.78),2.09,2.82,-2.135)


func _curtains(b: Builder,rail: Vector3) -> void:
	var cloth := Builder.new()
	cloth.frame(b.origin)
	b.rod(rail+Vector3(-1.427,.073,0.),rail+Vector3(1.427,.073,0.),.028,DARK_WOOD)
	for side: int in [-1,1]:
		b.oval(rail+Vector3(side*1.431,.073,.0),Vector3.ONE*.064,BRONZE,Builder.METAL,8)
		for i in 8:
			b.rod(rail+Vector3(side*(.763+i*.082),.039,.0),rail+Vector3(side*(.763+i*.082),.113,.0),.018,BRONZE)
		for i in 28:
			var a := float(i)/28.
			var c := float(i+1)/28.
			var last_a := rail+Vector3((.711+a*.691)*side,.049,.057*cos(a*TAU*5.))
			var last_c := rail+Vector3((.711+c*.691)*side,.049,.057*cos(c*TAU*5.))
			for row in 10:
				var t := float(row+1)/10.
				var pull := .81*sin(PI*t*.86)
				var end_a := rail+Vector3(side*(.711+a*.691+pull*(.424-.267*a)),-1.39*t,.057*cos(a*TAU*5.)+.077*t)
				var end_c := rail+Vector3(side*(.711+c*.691+pull*(.424-.267*c)),-1.39*t,.057*cos(c*TAU*5.)+.077*t)
				var n := (end_a-last_a).cross(end_c-end_a)*side
				var tint := Color("#63844d").lightened(.096*cos(a*TAU*5.))
				if row == 6:
					b.quad(last_a,last_c,end_c,end_a,n,Builder.SOLID,Vector2.ONE,BRONZE)
				else:
					var first := cloth.vertices.size()
					cloth.quad(last_a,last_c,end_c,end_a,n,Builder.CLOTH,Vector2.ONE,tint)
					cloth.uv[first] = Vector2(a,t-.1)
					cloth.uv[first+1] = Vector2(c,t-.1)
					cloth.uv[first+2] = Vector2(c,t)
					cloth.uv[first+3] = Vector2(a,t)
				last_a = end_a
				last_c = end_c
	var weave := ShaderMaterial.new()
	weave.shader = preload("res://world/brod/cotton.gdshader")
	cloth.finish(_parent,weave)


func _cupboard(b: Builder,center: Vector3,width: float,height: float) -> void:
	var mint := Color("#80ae90")
	var deep := Color("#4f7968")
	for side: int in [-1,1]:
		b.box(center+Vector3(side*width,.0,.0),Vector3(.044,height*2.+.043,.019),Builder.SOLID,mint)
		b.box(center+Vector3(.0,side*height,.0),Vector3(width*2.,.047,.02),Builder.SOLID,mint)
		b.box(center+Vector3((width-.028)*side,.0,-.002),Vector3(.011,height*2.-.046,.014),Builder.SOLID,deep)
		b.box(center+Vector3(.0,(height-.029)*side,-.002),Vector3(width*2.-.04,.011,.015),Builder.SOLID,deep)


func _ivy(b: Builder,at: Vector3,length: float) -> void:
	b.rod(at,at+Vector3.UP*.151,.084,CLAY,Builder.METAL,10,.113)
	b.rod(at+Vector3.UP*.126,at+Vector3.UP*.16,.122,BRONZE,Builder.METAL,10)
	for j in 3:
		var last := at+Vector3.UP*.14
		for i in 9:
			var k := float(i)/8.
			var point := at+Vector3((j-1)*(.152+.16*k)+.058*sin(i*1.85),.216+.074*sin(k*TAU)-pow(k,1.19)*length*(.69+j*.19),.142+.177*k)
			var shade := Color("#3f813b") if (i+j)%2 else Color("#809b40")
			b.beam(last,point,.012,shade)
			var aim := (Vector3.RIGHT*(-1. if i%2 else 1.)+Vector3.DOWN*.671).normalized()
			var across := Vector3.BACK.cross(aim)*.045
			var mid := point+aim*.059+Vector3.BACK*.034
			b.quad(point,mid+across,point+aim*.119,mid-across,Vector3.BACK,Builder.SOLID,Vector2.ONE,shade)
			b.oval(point,Vector3(.045,.041,.037),shade.darkened(.12),Builder.SOLID,5)
			last = point


func _jam(b: Builder,at: Vector3,flavour: Color) -> void:
	b.rod(at,at+Vector3.UP*.192,.081,flavour,Builder.METAL,12,.085)
	b.rod(at+Vector3.UP*.191,at+Vector3.UP*.215,.085,flavour.lightened(.12),Builder.METAL,12,.066)
	b.rod(at+Vector3.UP*.214,at+Vector3.UP*.237,.073,BRONZE,Builder.METAL,12)
	b.rod(at+Vector3.UP*.064,at+Vector3.UP*.125,.085,PAPER,Builder.SOLID,12)
	for i in 3:
		b.box(at+Vector3(.0,.08+.013*i,.085),Vector3(.059 if i==1 else .046,.005,.006),Builder.SOLID,DARK_WOOD)


func _pantry(b: Builder) -> void:
	for i in 5:
		_cupboard(b,Vector3(-2.24+i*.64,.45,-3.079),.242,.337)
		var p := Vector3(-2.24+i*.64,.727,-3.031)
		b.rod(p+Vector3.LEFT*.099,p+Vector3.RIGHT*.099,.016,BRONZE,Builder.METAL,8)
		for side: int in [-1,1]:
			b.box(p+Vector3(side*.087,.0,-.033),Vector3(.019,.029,.07),Builder.METAL,BRONZE)
	for x: float in [-2.30,-1.49]:
		_cupboard(b,Vector3(x,2.19,-3.355),.33,.223)
	b.box(Vector3(-1.89,2.514,-3.597),Vector3(1.698,.072,.449),Builder.TIMBER,DARK_WOOD)
	b.box(Vector3(-1.89,1.872,-3.597),Vector3(1.685,.061,.434),Builder.TIMBER,DARK_WOOD)
	b.box(Vector3(-1.89,1.837,-3.418),Vector3(1.474,.027,.046),Builder.BULB,OAT)
	_ivy(b,Vector3(-2.572,2.552,-3.57),.96)
	for i in 4:
		_jam(b,Vector3(-2.18+i*.267,2.554,-3.609),[CLAY,AZURE,Color("#842937"),Color("#789331")][i])
	# A dish towel tucked under the brass drawer pull.
	for i in 8:
		var p := Vector3(-.404+.025*i,.477,-2.984+.027*cos(i*2.39))
		b.box(p,Vector3(.034,.523,.023),Builder.SOLID,ENAMEL.darkened(.108*(i%2)))
		for j in 2:
			b.box(p+Vector3(.0,-.209+.035*j,.012),Vector3(.034,.017,.013),Builder.SOLID,CLAY)
	# A copper frying pan on the hook next to the sink.
	var hook := Vector3(-2.96,2.056,-3.769)
	b.rod(hook,hook+Vector3.BACK*.09,.027,BRONZE,Builder.METAL)
	b.rod(hook+Vector3.BACK*.06,hook+Vector3(.0,-.31,.062),.027,DARK_WOOD,Builder.TIMBER)
	var pan := hook+Vector3(.0,-.426,.0)
	b.rod(pan,pan+Vector3.BACK*.122,.177,Color("#b16c3a"),Builder.METAL,18,.148)
	b.rod(pan+Vector3.BACK*.122,pan+Vector3.BACK*.132,.122,DARK,Builder.METAL,18)


func _meal(b: Builder) -> void:
	var table := Vector3(2.45,.811,-.54)
	for side: int in [-1,1]:
		b.box(table+Vector3(.0,-.113,side*.516),Vector3(1.65,.22,.024),Builder.CLOTH,CLAY)
		b.box(table+Vector3(side*.807,-.099,.0),Vector3(.027,.192,1.029),Builder.CLOTH,CLAY)
	var linen := table+Vector3(.599,.004,.322)
	b.box(linen,Vector3(.242,.008,.244),Builder.SOLID,PAPER)
	for i in 3:
		b.box(linen+Vector3(.098-.012*i,.0045,.0),Vector3(.004,.001,.239),Builder.SOLID,AZURE)
	# There is no longer room for the fruit on the table.
	_steam(b.world(table+Vector3(.248,.249,.245)),Vector2(.113,.249))
	var plate := Vector3(-.467,.972,-3.428)
	b.rod(plate,plate+Vector3.UP*.056,.151,PAPER,Builder.METAL,16,.201)
	b.rod(plate+Vector3.UP*.056,plate+Vector3.UP*.06,.173,AZURE,Builder.SOLID,16)
	for i in 6:
		b.oval(plate+Vector3(.10*cos(i*1.72),.098+i*.011,.08*sin(i*1.72)),Vector3(.075,.065,.07),
			[Color("#dc2a18"),Color("#e59d24"),Color("#a7b532")][i%3],Builder.SOLID,8)
	_cup(b,Vector3(-2.52,.972,-3.45),BLUE)


func _wall_decor(b: Builder,origin: Vector3) -> void:
	b.frame(origin+Vector3(-4.525,0.,.0),PI*.5)
	_hang_picture(b,Vector3(.48,2.039,.0),Vector2(1.974,.753),preload("res://art/canon_sky/evening_valley.jpg"))
	b.box(Vector3(-.04,1.352,.19),Vector3(2.63,.085,.389),Builder.TIMBER,DARK_WOOD)
	for x in [-1.13,.973]:
		b.box(Vector3(x,1.24,.14),Vector3(.068,.224,.231),Builder.TIMBER,DARK_WOOD)
	for i in 8:
		b.box(Vector3(-.67+i*.058,1.496,.169),Vector3(.055,.215+.034*(i%3),.142),Builder.SOLID,[BLUE,AZURE,OAT,CLAY][i%4])
	_flowerpot(b,Vector3(-1.089,1.395,.17),Color("#cc2647"))
	_cup(b,Vector3(.911,1.395,.196),CLAY)
	b.frame(origin+Vector3(4.54,0.,.0),-PI*.5)
	_hang_picture(b,Vector3(-1.11,2.071,.0),Vector2(1.954,.759),preload("res://art/canon_sky/ranges_and_bay.jpg"))
	_hang_picture(b,Vector3(-2.726,1.804,.0),Vector2(.749,.419),preload("res://art/brod/paper.png"))
	b.box(Vector3(-1.098,1.208,.147),Vector3(2.086,.066,.325),Builder.TIMBER,DARK_WOOD)
	for x: float in [-1.919,-.35]:
		b.beam(Vector3(x,.995,.033),Vector3(x,1.19,.287),.042,BRONZE)
	_ivy(b,Vector3(-.31,1.248,.176),.672)
	for i in 4:
		_jam(b,Vector3(-1.937+i*.219,1.246,.174),[CLAY,AZURE,Color("#932937"),Color("#718435")][i])
	for i in 4:
		b.box(Vector3(-.974+i*.067,1.371,.14),Vector3(.063,.267-.023*(i%3),.184),Builder.SOLID,[AZURE,OAT,CLAY,BLUE][i])
	b.frame(origin+Vector3(0.,0.,3.94),PI)
	_hang_picture(b,Vector3(-2.61,1.9,.0),Vector2(1.55,.74),Finishes.VIEW)
	b.box(Vector3(2.43,1.98,.068),Vector3(1.874,.167,.137),Builder.TIMBER,DARK_WOOD)
	for i in 5:
		b.rod(Vector3(1.69+.36*i,1.975,.11),Vector3(1.69+.36*i,2.022,.243),.021,BRONZE,Builder.METAL)
	for x in [1.73,2.783]:
		b.box(Vector3(x,1.43,.177),Vector3(.268,.94,.111),Builder.CLOTH,AZURE if x<2. else CLAY)
	b.frame(origin)


func _steam(at: Vector3,size := Vector2(.34,.515)) -> void:
	var steam := ShaderMaterial.new()
	steam.shader = preload("res://world/brod/steam.gdshader")
	var shape := QuadMesh.new()
	shape.size = size
	shape.material = steam
	var jet := MeshInstance3D.new()
	jet.name = "TeaSteam"
	jet.mesh = shape
	jet.position = at
	jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_parent.add_child(jet)


func office(origin: Vector3) -> void:
	var b := Builder.new()
	b.frame(origin)
	for i in 17:
		var p := Vector3(3.57+.087*i,2.022,-4.55)
		b.box(p,Vector3(.081,.342,.236),Builder.SOLID,[BLUE,AZURE,CLAY,OAT][i%4])
		b.box(p+Vector3(.0,.04,.121),Vector3(.054,.129,.011),Builder.SOLID,PAPER)
		b.box(p+Vector3(.0,-.097,.121),Vector3(.041,.039,.012),Builder.SOLID,DARK)
	for i in 6:
		b.box(Vector3(-3.94+.173*i,1.56,-4.75),Vector3(.13,.223,.047),Builder.SOLID,[BLUE,AZURE,OAT][i%3])
	b.box(Vector3(-3.5,1.68,2.164),Vector3(1.86,.392,.021),Builder.METAL,PAPER)
	for side: int in [-1,1]:
		b.rod(Vector3(-3.5+side*.819,1.01,2.13),Vector3(-3.5+side*.819,1.69,2.13),.028,STEEL)
	_cup(b,Vector3(2.599,.811,-1.369),AZURE)
	_cup(b,Vector3(-3.628,1.042,2.06),CLAY)
	_flowerpot(b,Vector3(-1.63,1.431,-4.74),Color("#cc3452"))
	_flowerpot(b,Vector3(-4.77,1.431,-4.74),Color("#ffd53a"))
	b.box(Vector3(1.319,2.39,-4.99),Vector3(1.51,1.10,.084),Builder.TIMBER,DARK_WOOD)
	b.box(Vector3(1.319,2.39,-4.936),Vector3(1.417,1.014,.051),Builder.METAL,AZURE)
	b.sign_text(_parent,Vector3(1.315,2.74,-4.903),"ДЕЖУРСТВА",.114,PAPER)
	for i in 3:
		var dx := .881+.436*i
		b.box(Vector3(dx,2.318,-4.897),Vector3(.349,.551,.021),Builder.SOLID,ENAMEL)
		for j in 6:
			b.box(Vector3(dx,2.511-.065*j,-4.884),Vector3(.164+.031*((i+j)%4),.011,.007),Builder.SOLID,BLUE)
		b.rod(Vector3(dx,2.586,-4.88),Vector3(dx,2.586,-4.862),.023,CLAY)
	b.frame(origin+Vector3(-5.927,0.,.0),PI*.5)
	_hang_picture(b,Vector3(2.29,2.013,.0),Vector2(2.23,.81),preload("res://art/canon_sky/evening_valley.jpg"))
	b.frame(origin+Vector3(5.927,.0,.0),-PI*.5)
	_hang_picture(b,Vector3(-.86,2.12,.0),Vector2(2.43,.97),preload("res://art/canon_sky/ranges_and_bay.jpg"))
	b.finish(_parent,_trim)
	var shadow := Builder.new()
	shadow.frame(origin)
	_shadow(shadow,Vector3(2.754,.008,-1.29),3.94,2.33,.43)
	_shadow(shadow,Vector3(-3.50,.008,1.85),3.69,1.93,.51)
	_shadow(shadow,Vector3(4.34,.008,-4.65),2.99,1.89,.57)
	_shadow(shadow,Vector3(-4.92,.008,2.81),1.03,1.02,.48)
	_finish_shadows(shadow)
	for x in [-3.91,-.89]:
		_sunlight(origin+Vector3(x,.012,-4.59),2.32,3.32,1.38)

