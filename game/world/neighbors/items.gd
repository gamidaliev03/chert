extends RefCounted

const Kit := preload("res://world/neighbors/kit.gd")
const RED := Color("#cc351d")
const TIN := Color("#608994")
const BEIGE := Color("#f0deb3")
const LABEL := Color("#144a54")
const GLAZE := Color("#96dce2")


static func make(kind: String,coat: Material) -> Node3D:
	var node := Node3D.new()
	node.name = kind.capitalize()
	var b := Kit.new()
	match kind:
		"jar":
			_preserves(b)
		"post","mail":
			_papers(b,kind=="mail")
		"cat":
			_bowl(b,false)
		"leak":
			_bowl(b,true)
		"disc":
			_record(b)
		"drop":
			b.oval(Vector3.ZERO,Vector3(.079,.091,.081),Color("#3bcfea"),Kit.GLASS,8)
			b.rod(Vector3(.0,.038,.0),Vector3(.0,.199,.0),.068,Color("#39b7ec"),Kit.GLASS,8,.004)
			b.oval(Vector3(-.035,.03,.062),Vector3(.014,.029,.017),Color("#d4fcff"),Kit.BULB)
	b.done(node,coat,"Object")
	return node


static func _preserves(b: Kit) -> void:
	var center := Vector3(.0,.179,.0)
	b.rod(Vector3.UP*.015,Vector3.UP*.299,.105,Color("#7e291a"),Kit.GLASS,14)
	for i in 3:
		for k in 5:
			var a := k*TAU/5.+i*.562
			var p := Vector3(.081*cos(a),.071+.098*i,.081*sin(a))
			var tint := RED.lightened(.066*((i+k)%4))
			b.oval(p,Vector3(.057,.057,.056),tint,Kit.GLASS,8)
			b.oval(p+Vector3.UP*.047,Vector3(.033,.013,.031),Kit.GARDEN)
			var glow := p+Vector3(.049*cos(a),.021,.049*sin(a))
			b.oval(glow,Vector3.ONE*.011,Color("#ff9461"),Kit.SOLID)
	for base: float in [.013,.311]:
		b.loop(Vector3.UP*base,Vector3.RIGHT*.133,Vector3.BACK*.133,.009,GLAZE,Kit.GLASS,16)
	b.rod(Vector3.UP*.313,Vector3.UP*.333,.124,Color("#80a994"),Kit.GLASS,14,.097)
	b.rod(Vector3.UP*.333,Vector3.UP*.357,.108,Kit.GILT,Kit.METAL,14,.113)
	b.rod(Vector3.UP*.357,Vector3.UP*.371,.113,Color("#ffca58"),Kit.METAL,14)
	for i in 20:
		var v := Vector3(cos(i*PI*.1),.0,sin(i*PI*.1))*.114
		b.beam(v+Vector3.UP*.336,v+Vector3.UP*.365,.006,Kit.OAK)
	for i in [1,4,7,10]:
		var v := Vector3(cos(i*TAU/12.),.0,sin(i*TAU/12.))*.137
		b.rod(v+Vector3.UP*.038,v+Vector3.UP*.304,.006,Color("#b8ddd0"),Kit.GLASS,6)
	b.box(center+Vector3.BACK*.137,Vector3(.133,.075,.012),Kit.CLOTH,BEIGE)
	b.box(center+Vector3.BACK*.145,Vector3(.078,.019,.006),Kit.CLOTH,Kit.TOMATO)


static func _papers(b: Kit,single: bool) -> void:
	for i in (1 if single else 4):
		var p := Vector3(.016*cos(i*3.27),.007+i*.019,.021*sin(i*2.981))
		b.open_box(p,Vector3(.303,.017,.176),Kit.PAPER,BEIGE.lightened(.073*i))
		b.beam(p+Vector3(-.15,.012,-.086),p+Vector3(.0,.012,.044),.005,Kit.OAK)
		b.beam(p+Vector3(.15,.012,-.086),p+Vector3(.0,.012,.044),.005,Kit.OAK)
		b.box(p+Vector3(.09,.017,.046),Vector3(.047,.006,.052),Kit.CLOTH,RED if i%2 else TIN)
		b.box(p+Vector3(.09,.021,.046),Vector3(.028,.003,.029),Kit.CLOTH,BEIGE)
	if not single:
		b.open_box(Vector3(-.053,.041,.0),Vector3(.013,.088,.201),Kit.CLOTH,RED)
		b.rod(Vector3(-.053,.067,.004),Vector3(-.053,.093,.004),.027,RED,Kit.SOLID,8)


static func _bowl(b: Kit,large: bool) -> void:
	var r := .29 if large else .156
	var y := .153 if large else .098
	var shade: Color = Color("#4094b0") if large else Kit.TOMATO
	b.rod(Vector3.ZERO,Vector3.UP*y,r*.687,shade,Kit.METAL,14,r,false)
	b.rod(Vector3.UP*y,Vector3.ZERO,r*.946,Kit.PARCHMENT,Kit.METAL,14,r*.636,false)
	b.rod(Vector3.ZERO,Vector3.UP*.023,r*.701,Kit.PARCHMENT,Kit.METAL,14)
	b.loop(Vector3.UP*y,Vector3.RIGHT*r,Vector3.BACK*r,.013,BEIGE,Kit.METAL,16)
	if large:
		b.rod(Vector3.UP*.018,Vector3.UP*.042,r*.746,Color("#418695"),Kit.GLASS,12)
		for s: int in [-1,1]:
			var p := Vector3(s*r*.969,y*.691,.0)
			b.loop(p,Vector3.RIGHT*.071,Vector3.BACK*.081,.013,BEIGE,Kit.METAL,10)
	else:
		for k in 23:
			var p := Vector3(.094*cos(k*2.32),.064+.02*sin(k),.084*sin(k*3.24))
			b.oval(p,Vector3(.023,.018,.022),Color("#b4662f").darkened(.093*(k%4)))


static func _record(b: Kit) -> void:
	b.rod(Vector3.ZERO,Vector3.UP*.017,.219,Kit.OLD,Kit.GLASS,24)
	for i in 4:
		var r := .11+.026*i
		b.loop(Vector3.UP*.018,Vector3.RIGHT*r,Vector3.BACK*r,.0018,TIN,Kit.METAL,24)
	b.rod(Vector3.UP*.018,Vector3.UP*.022,.069,RED,Kit.SOLID,14)
	b.box(Vector3(.0,.025,.041),Vector3(.082,.003,.013),Kit.CLOTH,Kit.BUTTER)
	b.rod(Vector3.UP*.023,Vector3.UP*.047,.009,Kit.GILT,Kit.METAL,8)

