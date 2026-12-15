extends RefCounted

## The anglers' landing uses the same river curve as the walkable shore.
const Kit := preload("res://world/brod/urban_mesh.gd")
const Finish := preload("res://world/brod/finishes.gd")
const IRON := Color("#263d48")
const TIMBER := Color("#915338")
const CREAM := Color("#ffefd3")
const SKY := Color("#438e99")
const GOLD := Color("#ffae34")
const RED := Color("#e0522d")
const BLUE := Color("#207281")
const SAGE := Color("#519177")
const CAMP := Vector3(27.646,-.168,-8.631)
var _paint := Finish.frontage()
var _embers := ShaderMaterial.new()
var _glow := ShaderMaterial.new()
var _fire: OmniLight3D
var _bank: Callable
var _near: Callable


func build(parent: Node3D,bank_at: Callable,soil: Callable) -> void:
	_bank = bank_at
	_near = soil
	_glow.shader = preload("res://world/brod/glow.gdshader")
	_embers.shader = preload("res://world/brod/embers.gdshader")
	var b := Kit.new()
	_turnaround(b)
	_footpath(b)
	_rail(b)
	_tent(b,parent)
	_campfire(b,parent)
	_boat(b)
	_reeds(b)
	b.finish(parent,_paint)
	Kit.haloes(parent,b.bulbs,1.71,_glow)


func set_dusk(darkness: float) -> void:
	var night := smoothstep(.13,.78,darkness)
	_paint.set_shader_parameter("night",night)
	_glow.set_shader_parameter("night",night)
	if _fire:
		_fire.light_energy = .62+1.284*night


func set_weather(season: int,wet: float) -> void:
	_paint.set_shader_parameter("season",season)
	_paint.set_shader_parameter("wet",wet)
	_embers.set_shader_parameter("rain",wet)


func _turnaround(b: Kit) -> void:
	var center := Vector3(9.2,-.033,-12.42)
	b.frame(center)
	for i in 24:
		var a := i*PI/24.
		var c := (i+1)*PI/24.
		var p := Vector3(cos(a)*5.052,-.128*sin(a),-sin(a)*5.052)
		var q := Vector3(cos(c)*5.052,-.128*sin(c),-sin(c)*5.052)
		b.quad(Vector3.ZERO,p,q,q,Vector3.UP,25,Vector2.ONE,IRON,.0,true)
		b.beam(p,q,.159,CREAM,.116,Kit.PLASTER)
		b.beam(p*1.053-Vector3.UP*.06,q*1.053-Vector3.UP*.06,.413,Color("#bea176"),.21,Kit.PLASTER)
		if i%2==1:
			b.beam(p*.916+Vector3.UP*.009,q*.916+Vector3.UP*.009,.094,GOLD,.014)
	for x: float in [-3.052,-1.018,1.018,3.052]:
		for z: float in [1.136,1.844]:
			b.box(Vector3(x,-.001,z),Vector3(.082,.009,.426),Kit.SOLID,CREAM)
	b.frame(Vector3.ZERO)


func _footpath(b: Kit) -> void:
	# Rejoin the raised pavement without making a second lip at the curb.
	var line: Array[Vector3] = [
		Vector3(17.02,.008,-9.563),Vector3(20.545,.009,-9.708),
		Vector3(22.432,.011,-10.065),Vector3(24.33,-.073,-11.48),
		Vector3(25.007,-.099,-12.819),Vector3(25.017,-.101,-13.879)]
	var left := Vector3.BACK*1.13
	for i in line.size()-1:
		var start := line[i]
		var end := line[i+1]
		var right := Vector3.UP.cross(line[mini(i+2,line.size()-1)]-start).normalized()
		right = -right*lerpf(1.156,.841,i/4.)
		b.quad(start+left,end+right,end-right,start-left,Vector3.UP,15,Vector2.ONE,CREAM,.0,true)
		if i>0:
			for side: int in [-1,1]:
				var p := start+left*side
				var q := end+right*side
				b.quad(p,q,q-Vector3.UP*.29,p-Vector3.UP*.29,left*side,Kit.PLASTER,Vector2.ONE,CREAM.darkened(.28))
		left = right
	b.frame(Vector3(21.079,.011,-11.592),PI)
	b.flower_box(Vector3.ZERO,1.943,CREAM,RED,true)
	b.frame(Vector3.ZERO)


func _rail(b: Kit) -> void:
	for leg in [Vector2(2.731,6.174),Vector2(12.618,19.835)]:
		var distance: float = leg.y-leg.x
		var count := ceili(distance/1.63)
		var p := Vector3(leg.x,-.27,-18.23)
		for i in count+1:
			var q := Vector3(leg.x+distance*i/count,-.186,-18.23+.102*i)
			b.rod(q+Vector3.DOWN*.481,q+Vector3.UP*1.033,.066,IRON,Kit.METAL)
			b.oval(q+Vector3.UP*1.032,Vector3.ONE*.09,GOLD)
			if i>0:
				b.beam(p+Vector3.UP*.941,q+Vector3.UP*.941,.074,IRON)
				b.beam(p+Vector3.UP*.248,q+Vector3.UP*.248,.049,IRON)
				for j in 5:
					var at := p.lerp(q,(j+.5)/5.)
					b.beam(at+Vector3.UP*.247,at+Vector3.UP*.94,.028,IRON)
			p = q
		b.collider(Vector3((leg.x+leg.y)*.5,.291,-18.041),Vector3(distance,.961,.105))
	b.frame(Vector3(16.86,-.191,-16.37),PI*.923)
	b.bench(Vector3.ZERO,2.546)
	b.frame(Vector3.ZERO)
	b.lamp_post(Vector3(14.797,-.193,-16.987))
	b.lamp_post(Vector3(3.665,-.195,-16.879),-1.)
	b.string_lights(Vector3(14.797,3.616,-16.987),Vector3(3.665,3.616,-16.879),.756,15)


func _tent(b: Kit,parent: Node3D) -> void:
	b.frame(Vector3(30.27,-.117,-6.218),-2.26)
	b.box(Vector3(.0,-.13,.0),Vector3(3.285,.285,3.261),Kit.TIMBER,IRON)
	b.box(Vector3(.0,.035,.0),Vector3(3.241,.061,3.381),Kit.TIMBER,Color("#a66643"))
	b.collider(Vector3(.0,.557,-.216),Vector3(2.871,1.371,2.854))
	var peak := Vector3(.0,2.174,.0)
	for side: int in [-1,1]:
		var eave := Vector3(side*1.567,.098,.0)
		var seam := eave.lerp(peak,.561)+Vector3(.095*side,.071,.0)
		var shade := GOLD if side<0 else Color("#eba140")
		for j in 2:
			var a := seam if j else eave
			var c := peak if j else seam
			var edge := Vector3.BACK*1.722
			var n := Vector3(side,.66,.0)
			b.quad(a-edge,a+edge,c+edge,c-edge,n,Kit.SOLID,Vector2.ONE,shade.lightened(.13*j))
			b.quad(a-edge,a+edge,c+edge,c-edge,-n,Kit.SOLID,Vector2.ONE,shade.darkened(.41))
			for face: int in [-1,1]:
				b.beam(a+edge*face,c+edge*face,.062,RED)
			b.beam(a-edge,a+edge,.051,RED)
		b.quad(eave+Vector3.BACK*1.676,seam+Vector3.BACK*1.676,peak+Vector3.BACK*1.676,
			Vector3(side*.619,.066,1.676),Vector3.BACK,Kit.CLOTH,Vector2.ONE,RED)
		b.beam(Vector3(side*1.501,.103,1.689),Vector3(side*.62,.103,1.689),.093,BLUE)
		b.rod(Vector3(side*.514,.134,-.41),Vector3(side*.514,.134,.942),.204,SKY,Kit.SOLID,10)
		b.box(Vector3(side*.504,.128,.046),Vector3(.72,.167,2.188),Kit.CLOTH,BLUE)
		for j: int in [-1,1]:
			var stake := Vector3(side*1.958,-.078,1.589*j)
			b.rod(stake-Vector3.UP*.194,stake+Vector3.UP*.263,.034,IRON,Kit.METAL)
			b.beam(seam+Vector3.BACK*1.682*j,stake+Vector3.UP*.191,.021,CREAM)
	b.quad(Vector3(-1.611,.072,-1.674),Vector3(1.611,.072,-1.674),peak-Vector3.BACK*1.674,peak-Vector3.BACK*1.674,Vector3.BACK,Kit.SOLID,Vector2.ONE,IRON)
	b.beam(peak+Vector3.FORWARD*1.728,peak+Vector3.BACK*1.73,.077,RED)
	b.beam(peak,peak+Vector3.DOWN*.547,.027,IRON)
	b.oval(peak+Vector3.DOWN*.554,Vector3(.13,.092,.13),CREAM,Kit.BULB,8)
	b.frame(Vector3(28.336,-.182,-4.383),-1.732)
	b.rod(Vector3.ZERO,Vector3.UP*2.431,.053,TIMBER,Kit.TIMBER)
	b.box(Vector3(.0,2.123,.0),Vector3(2.33,.418,.097),Kit.TIMBER,BLUE)
	b.sign_text(parent,Vector3(.0,2.127,.062),"СТОЯНКА",.231,CREAM)
	b.frame(Vector3.ZERO)
	b.string_lights(Vector3(28.336,2.182,-4.383),Vector3(30.436,2.168,-6.551),.361,6)


func _campfire(b: Kit,parent: Node3D) -> void:
	b.frame(CAMP)
	b.rod(Vector3.DOWN*.078,Vector3.UP*.012,.718,Color("#553626"),Kit.SOLID,16,.66)
	for i in 13:
		var phi := TAU*i/13.
		var p := Vector3(cos(phi)*.587,.076+sin(i*1.72)*.043,sin(phi)*.587)
		var stone := Color("#807672").lightened(.136+.111*sin(i))
		b.oval(p,Vector3(.164,.101,.151),stone,Kit.SOLID)
	for i in 6:
		var phi := PI*i/3.
		var p := Vector3(cos(phi)*.41,.09,sin(phi)*.41)
		var q := Vector3(.0,.327+.131*sin(i*1.338),.0)
		b.rod(p,q,.08,TIMBER.darkened(.489),Kit.TIMBER)
		b.rod(p,p*1.053,.067,Color("#d99852"),Kit.TIMBER)
		b.oval(p*.65+Vector3.UP*.031,Vector3(.117,.067,.09),RED,Kit.BULB)
	b.frame(Vector3.ZERO)
	var flame := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(.829,1.277)
	quad.material = _embers
	flame.position = CAMP+Vector3.UP*.737
	flame.mesh = quad
	flame.extra_cull_margin = .753
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(flame)
	_fire = OmniLight3D.new()
	_fire.light_color = Color("#ff872f")
	_fire.position = CAMP+Vector3.UP*.697
	_fire.omni_attenuation = 1.591
	_fire.omni_range = 5.57
	parent.add_child(_fire)
	b.frame(CAMP+Vector3(-.937,.0,1.381),-.588)
	for side: int in [-1,1]:
		var p := Vector3(.977*side,.192,.0)
		b.rod(p+Vector3.BACK*.333,p+Vector3.FORWARD*.333,.167,TIMBER,Kit.TIMBER)
	b.rod(Vector3(-1.415,.33,.0),Vector3(1.415,.33,.0),.209,TIMBER,Kit.TIMBER,12)
	b.collider(Vector3(.0,.25,.0),Vector3(2.779,.492,.456))
	b.frame(Vector3(26.318,-.158,-10.972))
	b.rod(Vector3(.0,.0,.0),Vector3(.0,.344,.0),.179,SKY,Kit.METAL,12,.226)
	b.rod(Vector3(.0,.347,.0),Vector3(.0,.368,.0),.233,CREAM,Kit.SOLID,12)
	b.rod(Vector3(.0,.366,.0),Vector3(.0,.375,.0),.217,BLUE,Kit.METAL,12)
	b.box(Vector3(.619,.106,.097),Vector3(.587,.236,.342),Kit.METAL,RED)
	b.box(Vector3(.619,.228,.097),Vector3(.597,.066,.349),Kit.METAL,CREAM)
	b.frame(Vector3.ZERO)


func _boat(b: Kit) -> void:
	b.frame(Vector3(32.68,-.417,-15.799),-.812)
	var edge := Vector3(.0,.486,-2.531)
	for side: int in [-1,1]:
		var last := edge
		var inner := last
		for i in 6:
			var p := Vector3(side*[.45,.659,.69,.699,.583,.479][i],.326+.171*absf(i-2.5)/3.,-1.782+i*.701)
			var a := Vector3(last.x*.731,-.119,last.z+.148)
			var c := Vector3(p.x*.731,-.119,p.z+.148)
			var n := Vector3(side,.0,-.471+i*.143)
			b.quad(a,last,p,c,n,Kit.TIMBER,Vector2.ONE,BLUE.darkened(.187))
			b.quad(a,last,p,c,-n,Kit.TIMBER,Vector2.ONE,SKY)
			b.beam(last,p,.071,CREAM)
			b.beam(last.lerp(a,.235),p.lerp(c,.235),.056,RED)
			b.beam(last.lerp(a,.641),p.lerp(c,.641),.115,TIMBER)
			inner = c
			last = p
		if side==1:
			var mirror := Vector3(-1.,1.,1.)
			b.quad(last,last*mirror,inner*mirror,inner,Vector3.BACK,Kit.TIMBER,Vector2.ONE,BLUE)
			b.beam(last,last*mirror,.079,CREAM)
	for z: float in [-1.143,.083,1.134]:
		b.box(Vector3(.0,.199,z),Vector3(1.147,.065,.312),Kit.TIMBER,TIMBER)
	b.box(Vector3(.0,.065,.023),Vector3(.941,.044,3.427),Kit.TIMBER,IRON)
	b.collider(Vector3(.0,.026,-.231),Vector3(1.168,.57,3.49))
	for side: int in [-1,1]:
		var p := Vector3(side*.31,.293,-.849)
		var end := Vector3(side*.467,.344,1.49)
		b.rod(p,end,.037,CREAM)
		b.beam(end,end+Vector3.BACK*.47,.165,TIMBER,.043)
	var tie := b.world(Vector3(.0,.426,1.730))
	b.frame(Vector3.ZERO)
	var post := Vector3(30.524,-.127,-12.667)
	b.rod(post-Vector3.UP*.61,post+Vector3.UP*.512,.069,TIMBER)
	b.beam(post+Vector3.UP*.42,tie,.025,CREAM)


func _reeds(b: Kit) -> void:
	for i in 28:
		var x := 6.34+i*1.251
		if (x>19. and x<28.) or (x>30. and x<34.):
			continue
		var depth := .463+.571*sin(i*2.135)
		var p := Vector3(x,_near.call(x,depth)-.041,_bank.call(x)+depth)
		var h := .276+.131*cos(i*.297)
		var col := Color("#648446").lightened(.22+.154*sin(i))
		for j in 9:
			var v := Vector3(sin(j*4.15),.0,cos(j*4.15))
			var start := p + v*(.068+.094*sin(j*.664))
			var middle := start+Vector3.UP*h+v*.073
			var end := start+Vector3.UP*(h*(1.735+.319*sin(j)))+v*.288
			var wing := Vector3.UP.cross(v)*.029
			b.quad(start,middle+wing,end,middle-wing,v,Kit.FOLIAGE,Vector2.ONE,col)
			b.quad(start,middle+wing,end,middle-wing,-v,Kit.FOLIAGE,Vector2.ONE,col)
		b.rod(p,p+Vector3.UP*(h*2.124),.012,col,Kit.FOLIAGE,4)
		b.rod(p+Vector3.UP*(h*2.025),p+Vector3.UP*(h*2.435),.031,TIMBER,Kit.SOLID,6)
