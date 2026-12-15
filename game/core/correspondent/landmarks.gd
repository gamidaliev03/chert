extends RefCounted

## Figurative signs seen from the road or from the water. Each pair follows
## the two sides of EDITIONS in the order they are credited to the paper.
const Stage := preload("res://core/serial_field_stage.gd")
const B := preload("res://world/brod/urban_mesh.gd")
const INK := Color("#112e3b")
const TEAL := Color("#238d92")
const MINT := Color("#abf3d4")
const TOMATO := Color("#ce4537")
const EGG := Color("#ffdf7b")
const AMBER := Color("#f09c40")
const SAND := Color("#ffe4ad")
const MILK := Color("#fff6da")
const SKY := Color("#8bceeb")
const STEEL := Color("#a5bbc2")
const CHALK := Color("#486384")
const LEAF := Color("#629542")
const WOOD := Color("#915334")
const SERVICE := {
	"brod":["home","factory"],
	"zavodskoe":["cup","coin"],
	"plyos":["peak","drop"],
	"torfyanoe":["third","stage"],
	"olkhovka":["booth","siren"],
	"tumannyi_log":["speaker","mobile"],
	"yar":["scales","thermos"],
	"kamyshi":["chair","case"],
	"bukhta":["basket","camera"],
	"kosa":["anchor","news"],
}
const ART := {
	"gorki":"КЛЮЧИ", "sad":"РАССАДА", "klyuchi":"РОДНИК",
	"vyselki":"ОРБИТА", "plotina":"СМЕНА",
	"lipki":"ПАРНАЯ", "podnozhye":"КУХНЯ", "bereg":"СОБРАНИЕ",
	"berezovka":"РЫНОК", "krutoy_log":"СВАДЬБА",
}


static func _coin(b: B, x: float, y: float, z: float, r: float, shade: Color, rim := .05) -> void:
	b.rod(Vector3(x,y,z-rim),Vector3(x,y,z),r,shade,B.METAL,18)


static func _pedestal(b: B, color: Color) -> void:
	b.box(Vector3(0,.054,0),Vector3(1.44,.108,.86),B.METAL,INK)
	b.box(Vector3(0,.145,0),Vector3(1.34,.087,.78),B.METAL,color)
	for x: float in [-.52,.52]:
		_coin(b,x,.064,.45,.027,MILK)


static func _post(b: B, p: Vector3, h: float, tint: Color) -> void:
	b.rod(p,p+Vector3.UP*h,.073,tint,B.METAL,9)


static func _slate(b: B, x: float, y: float, z: float, w: float, h: float, color: Color) -> void:
	b.box(Vector3(x,y,z),Vector3(w,h,.055),B.METAL,color)


static func _house(b: B, booth: bool) -> void:
	b.box(Vector3(.0,.615,.0),Vector3(1.14,.874,.7),B.PLASTER,TEAL if booth else SAND)
	for i: float in [-1.,1.]:
		b.beam(Vector3(.684*i,1.04,.0),Vector3(.0,1.54,.0),.122,TOMATO,.87,B.TIMBER)
	_slate(b,.0,.52,.366,.35,.67,WOOD)
	_coin(b,.094,.56,.428,.033,EGG)
	for x: float in [-.36,.36]:
		_slate(b,x,.797,.368,.24,.26,SKY)
		_slate(b,x,.797,.391,.02,.27,MILK)
	b.box(Vector3(0.,1.172,0.),Vector3(.72,.25,.61),B.PLASTER,TEAL if booth else SAND)
	if booth:
		_coin(b,.0,1.2,.354,.122,EGG)
		_coin(b,.0,1.2,.37,.07,TOMATO)
	else:
		b.box(Vector3(.386,1.34,-.06),Vector3(.16,.53,.22),B.BRICK,WOOD)


static func _press(b: B) -> void:
	b.box(Vector3(0.,.743,.0),Vector3(1.08,1.16,.68),B.TIMBER,TEAL)
	b.box(Vector3(0.,1.304,.073),Vector3(1.26,.166,.86),B.METAL,TOMATO)
	for i in 6:
		var x := -.515+i*.207
		_slate(b,x,1.163,.487,.20,.165,MILK if i%2 else TOMATO)
	_slate(b,.0,.824,.355,.99,.51,INK)
	for j in 3:
		var x := -.313+j*.30
		_slate(b,x,.715,.433,.268,.306,MILK)
		_slate(b,x,.802,.461,.199,.054,TOMATO)
		for k in 3:
			_slate(b,x,.718-k*.053,.463,.206,.021,INK)
	b.box(Vector3(.0,.49,.427),Vector3(1.12,.098,.4),B.TIMBER,WOOD)


static func _camera(b: B) -> void:
	b.box(Vector3(0,.66,0),Vector3(1.33,.80,.50),B.METAL,INK)
	b.box(Vector3(.04,1.062,0),Vector3(.564,.26,.354),B.METAL,STEEL)
	b.box(Vector3(-.47,1.099,0),Vector3(.264,.125,.24),B.METAL,TOMATO)
	_coin(b,.056,.659,.32,.355,STEEL,.11)
	_coin(b,.056,.659,.43,.295,INK,.13)
	_coin(b,.056,.659,.461,.185,TEAL)
	_coin(b,.112,.737,.5,.049,MILK)
	_slate(b,-.468,.921,.279,.18,.087,EGG)


static func _scales(b: B) -> void:
	_post(b,Vector3(0,.162,0),1.30,AMBER)
	b.rod(Vector3(-.598,1.37,.0),Vector3(.598,1.37,.0),.043,INK,B.METAL,8)
	_coin(b,0.,1.36,.092,.124,EGG)
	for side: float in [-1.,1.]:
		var centre := Vector3(side*.476,.61,.0)
		for d: float in [-1.,1.]:
			b.rod(centre+Vector3(.23*d,0,0),Vector3(side*.476,1.37,0),.018,INK,B.METAL,6)
		b.rod(centre-Vector3.UP*.115,centre,.115,AMBER,B.METAL,12,.257)
		b.rod(centre,centre+Vector3.UP*.028,.259,EGG,B.METAL,12)


static func _peak(b: B, downhill: bool) -> void:
	for side: float in [-1.,1.]:
		var x := .277*side
		var height := 1.30 if side>0 else .91
		b.rod(Vector3(x,.194,0.),Vector3(x,height*.8,0.),.53,CHALK,B.SOLID,5,.175)
		b.rod(Vector3(x,height*.8,0.),Vector3(x,height,0.),.18,MILK,B.SOLID,5,.004)
	var sign_y := -1. if downhill else 1.
	var high := 1.052 if downhill else .95
	b.rod(Vector3(-.28,high-.32*sign_y,.439),Vector3(.3,high+.29*sign_y,.439),.061,TOMATO,B.METAL,8)
	b.rod(Vector3(.26,high+.249*sign_y,.439),Vector3(.478,high+.49*sign_y,.439),.19,TOMATO,B.METAL,6,.001)


static func _basket(b: B) -> void:
	for j in 5:
		b.box(Vector3(.0,.243+.107*j,0),Vector3(1.245,.095,.62),B.TIMBER,AMBER if j%2 else WOOD)
	for x: float in [-.51,.51]:
		_slate(b,x,.425,.321,.09,.533,SAND)
	for j in 2:
		var y := .792+.223*j
		b.oval(Vector3(.06,y,.0),Vector3(.936,.318,.32),SKY if j else STEEL,B.METAL,12)
		b.rod(Vector3(-.653,y,0),Vector3(-.203,y,0),.157,TEAL,B.METAL,5,.008)
		_coin(b,.275,y+.021,.17,.058,INK)


static func build(parent: Node3D, stage: Stage, i: int) -> Node3D:
	var id: String = stage.run.id
	var part := str(SERVICE[id][i])
	var sign := Node3D.new()
	sign.name = part
	parent.add_child(sign)
	var b := B.new()
	var tint: Color = Stage.TONES[i]
	_pedestal(b,tint)
	match part:
		"home","booth":
			_house(b,part=="booth")
		"news":
			_press(b)
		"camera":
			_camera(b)
		"scales":
			_scales(b)
		"basket":
			_basket(b)
		"peak","drop":
			_peak(b,part=="drop")
		"factory":
			b.box(Vector3(0.,.445,0),Vector3(1.245,.531,.59),B.BRICK,WOOD)
			for j in 3:
				var x := -.415+j*.415
				_slate(b,x,.52,.302,.292,.145,EGG)
				for h in 4:
					b.box(Vector3(x,.772+h*.143,.0),Vector3(.205,.147,.26),B.METAL,TOMATO if h%2 else MILK)
		"cup":
			_post(b,Vector3(0,.162,0),.52,AMBER)
			b.rod(Vector3(0,.6,0),Vector3(0,1.312,0),.109,AMBER,B.METAL,14,.431)
			b.rod(Vector3(0,1.312,0),Vector3(0,1.376,0),.446,EGG,B.METAL,14)
			for s: float in [-1.,1.]:
				_coin(b,s*.424,1.072,.024,.199,AMBER)
				_coin(b,s*.424,1.072,.038,.125,INK)
		"coin":
			_coin(b,0.,.782,.10,.602,AMBER,.24)
			_coin(b,0.,.782,.125,.519,EGG)
			b.sign_text(sign,Vector3(.0,.77,.186),"₽",.601,INK)
		"third":
			_post(b,Vector3(0,.174,0),.74,STEEL)
			b.box(Vector3(.0,1.029,0),Vector3(1.01,.844,.13),B.METAL,CHALK)
			b.sign_text(sign,Vector3(.0,1.037,.089),"3",.61,MILK)
		"stage":
			for j in 3:
				var x := -.435+j*.435
				var h := 1.01 if j==1 else (.62 if j==0 else .423)
				b.box(Vector3(x,.194+h*.5,.0),Vector3(.42,h,.52),B.METAL,AMBER if j==1 else CHALK)
				b.sign_text(sign,Vector3(x,.20+h*.5,.279),str([2,1,3][j]),.261,MILK)
		"siren":
			b.rod(Vector3(0,.23,0),Vector3(0,.46,0),.463,STEEL,B.METAL,12)
			b.rod(Vector3(0,.46,0),Vector3(0,.924,0),.396,TOMATO,B.BULB,12,.363)
			b.oval(Vector3(0,.92,0),Vector3(.72,.54,.72),TOMATO,B.BULB,12)
			for n in 5:
				var d := Vector3(cos(n*PI/4.),sin(n*PI/4.),.0)
				b.rod(Vector3(0,.89,0)+d*.47,Vector3(0,.89,0)+d*.655,.038,EGG,B.BULB,5)
		"speaker":
			b.box(Vector3(.0,.828,.0),Vector3(.894,1.266,.61),B.TIMBER,INK)
			for j in 2:
				var y := .62+j*.58
				var r := .326 if j==0 else .155
				_coin(b,.0,y,.36,r,AMBER)
				_coin(b,.0,y,.391,r*.82,CHALK)
				_coin(b,.0,y,.416,r*.47,INK)
		"mobile":
			b.box(Vector3(.0,.862,.0),Vector3(.739,1.342,.162),B.METAL,INK)
			_slate(b,.0,.882,.112,.607,1.08,SKY)
			_coin(b,.0,.269,.129,.038,MILK)
			for j in 3:
				_slate(b,-.13+.128*j,.733+.087*j,.163,.076,.154+j*.174,TEAL)
		"thermos":
			b.rod(Vector3(.0,.187,.0),Vector3(.0,1.182,.0),.327,TOMATO,B.METAL,14)
			b.rod(Vector3(.0,1.182,.0),Vector3(.0,1.45,.0),.262,STEEL,B.METAL,14)
			b.rod(Vector3(.0,.68,.0),Vector3(.0,.912,.0),.329,SAND,B.CLOTH,14)
			_slate(b,.407,.84,0.,.085,.553,INK)
		"chair":
			b.box(Vector3(.0,.448,.0),Vector3(1.025,.471,.77),B.CLOTH,TEAL)
			b.box(Vector3(.0,.944,-.285),Vector3(1.025,.775,.287),B.CLOTH,TEAL)
			for x: float in [-.446,.446]:
				b.box(Vector3(x,.724,.0),Vector3(.176,.382,.78),B.TIMBER,WOOD)
			_coin(b,.0,1.035,-.104,.137,EGG)
		"case":
			b.box(Vector3(.0,.611,.0),Vector3(1.232,.865,.51),B.CLOTH,WOOD)
			for x: float in [-.385,.385]:
				b.box(Vector3(x,.611,.0),Vector3(.112,.891,.535),B.CLOTH,AMBER)
			_slate(b,.0,1.155,.0,.367,.155,INK)
			_slate(b,.0,.73,.267,.23,.181,EGG)
		"anchor":
			_post(b,Vector3(.0,.254,.0),1.03,CHALK)
			_coin(b,.0,1.307,.086,.21,INK)
			_coin(b,.0,1.307,.091,.113,SKY)
			_slate(b,.0,1.02,.0,.848,.098,CHALK)
			for x: float in [-1.,1.]:
				b.beam(Vector3(.0,.28,.0),Vector3(.48*x,.52,.0),.10,CHALK,.14)
				b.rod(Vector3(.47*x,.47,.0),Vector3(.588*x,.746,.0),.153,INK,B.METAL,5,.003)
	b.finish(sign,stage.paint)
	return sign
