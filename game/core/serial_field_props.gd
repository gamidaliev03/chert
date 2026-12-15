extends RefCounted

# Small objects from the twenty assignments, modelled at their enlarged
# newspaper scale. Their local origin sits on the receiving tray.
const B := preload("res://world/brod/urban_mesh.gd")
const INK := Color("#1e3d48")
const BLACK := Color("#22262b")
const TEAL := Color("#0a897c")
const MINT := Color("#7ed6af")
const TOMATO := Color("#da3f25")
const CREAM := Color("#fff1c9")
const PAPER := Color("#fffbf0")
const BLUE := Color("#4d9bb6")
const OCHRE := Color("#ce7139")
const STEEL := Color("#a9bdc2")
const GOLD := Color("#ffc13b")
const TONES := [Color("#38c99f"),Color("#fc7040")]


static func _disc(b: B, y: float, h: float, r: float, color: Color, top := -1., x := 0.) -> void:
	b.rod(Vector3(x,y,0),Vector3(x,y+h,0),r,color,B.METAL,20,top)


static func _circle(b: B, pos: Vector3, r: float, color: Color, d := .05) -> void:
	b.rod(pos,pos+Vector3.BACK*d,r,color,B.METAL,20)


static func _pot(b: B, color: Color, water := false) -> void:
	_disc(b,0,.08,.375,INK)
	_disc(b,.07,.57,.376,color,.55)
	_disc(b,.63,.06,.56,CREAM)
	_disc(b,.68,.015,.51,BLUE if water else BLACK)
	for i in 11:
		var a := PI*i/11.
		var t := PI*(i+1)/11.
		b.rod(Vector3(.52*cos(a),.60+.56*sin(a),0),Vector3(.52*cos(t),.60+.56*sin(t),0),.035,STEEL)


static func _card(b: B, owner: Node3D, caption: String, color: Color) -> void:
	b.box(Vector3(0,.52,0),Vector3(1.32,.99,.16),B.CLOTH,CREAM)
	b.box(Vector3(0,.76,.091),Vector3(1.34,.42,.04),B.SOLID,color)
	b.sign_text(owner,Vector3(0,.76,.119),caption,.235,PAPER)
	_circle(b,Vector3(-.395,.30,.09),.155,color)
	for i in 3:
		b.box(Vector3(.152,.188+i*.1,.10),Vector3(.60 if i else .40,.045,.03),B.SOLID,INK)
	b.box(Vector3(0,1.04,0),Vector3(.52,.1,.19),B.METAL,STEEL)


static func _award(b: B, owner: Node3D, caption: String, color: Color) -> void:
	var base := Vector3(0,.623,.05)
	_circle(b,base,.642,GOLD,.18)
	_circle(b,base+Vector3.BACK*.18,.548,color,.07)
	_circle(b,base+Vector3.BACK*.248,.488,CREAM)
	b.sign_text(owner,base+Vector3.BACK*.309, caption, .265, INK)
	for i in 16:
		var p := TAU*i/16.
		b.oval(base+Vector3(.584*sin(p),.584*cos(p),.188),Vector3.ONE*.026,CREAM)


static func _star(b: B, color: Color) -> void:
	var center := Vector3(0,.66,0)
	for i in 10:
		var a := TAU*i/10.
		var t := TAU*(i+1)/10.
		var v := center + (.72 if i%2==0 else .33)*Vector3(sin(a),cos(a),0)
		var w := center + (.72 if i%2 else .33)*Vector3(sin(t),cos(t),0)
		var crown := center + Vector3.BACK*.245
		b.quad(v,w,crown,crown,(v-crown).cross(w-crown).normalized().abs()*Vector3(.1,.2,1.),B.METAL,Vector2.ONE,
			color.lightened(.14) if i%2==0 else color)
		b.beam(v,w,.055,GOLD)
	_circle(b,center+Vector3.BACK*.202,.115,GOLD)


static func cargo(owner: Node3D, material: Material, shape: String) -> Node3D:
	var deck := Node3D.new()
	owner.add_child(deck)
	var b := B.new()
	match shape:
		"paper":
			# Folded copies, bound to the bow so the wind can't take them.
			for i in 6:
				b.box(Vector3(.022*cos(i),.04+i*.064,.0),Vector3(.932,.061,.59),B.SOLID,CREAM if i%2 else PAPER)
			b.box(Vector3(.0,.403,-.21),Vector3(.77,.027,.106),B.SOLID,TOMATO)
			for i in 4:
				b.box(Vector3(.0,.402,-.074+.093*i),Vector3(.713,.02,.044),B.SOLID,INK)
			for x: float in [-.217,.217]:
				b.box(Vector3(x,.205,.0),Vector3(.051,.431,.604),B.CLOTH,OCHRE)
		"scales":
			b.box(Vector3(.0,.14,.0),Vector3(.624,.28,.39),B.METAL,TOMATO)
			_circle(b,Vector3(0.,.368,.06),.341,BLACK)
			_circle(b,Vector3(0.,.368,.114),.281,CREAM)
			for j in 7:
				var angle := -2.1+j*.7
				_circle(b,Vector3(.223*sin(angle),.368+.223*cos(angle),.163),.021,INK)
			b.beam(Vector3(.0,.37,.203), Vector3(.155,.505,.203),.04,TOMATO)
			_disc(b,.703,.062,.32,STEEL,.465)
		"camera","ferry":
			_disc(b,.0,.094,.36,PAPER,.49)
			_disc(b,.094,.017,.407,BLUE if shape=="ferry" else CREAM)
			var fish := TOMATO if shape=="ferry" else TEAL
			b.oval(Vector3(.066,.264,.0),Vector3(.414,.195,.124),fish,B.METAL,12)
			b.rod(Vector3(-.504,.26,.0),Vector3(-.258,.26,.0),.22,fish,B.METAL,6,.064)
			_circle(b,Vector3(.298,.312,.073),.064,PAPER)
			_circle(b,Vector3(.312,.317,.115),.036,BLACK)
			if shape=="camera":
				_disc(b,.108,.077,.133,GOLD,-1.,-.293)
				b.box(Vector3(.32,.114,.311),Vector3(.29,.228,.161),B.METAL,INK)
				_circle(b,Vector3(.32,.13,.392),.084,STEEL)
				_circle(b,Vector3(.32,.13,.442),.052,BLACK)
			else:
				b.box(Vector3(.0,.19,.236),Vector3(.445,.24,.012),B.SOLID,CREAM)
				b.sign_text(deck,Vector3(.0,.193,.251),"№ 1",.158,INK)
	b.finish(deck,material)
	return deck


static func object(owner: Node3D, material: Material, shape: String, wrong: bool) -> Node3D:
	var node := Node3D.new()
	owner.add_child(node)
	var b := B.new()
	match shape:
		"bottle":
			if wrong:
				_disc(b,0,.08,.38,INK)
				_disc(b,.07,.72,.17,STEEL)
				b.rod(Vector3(0,.64,0),Vector3(.55,.64,0),.145,STEEL)
				b.rod(Vector3(.55,.64,0),Vector3(.55,.4,0),.122,STEEL)
				_disc(b,.78,.33,.085,GOLD)
				b.rod(Vector3(-.41,1.11,0),Vector3(.41,1.11,0),.092,TOMATO)
				b.oval(Vector3(.55,.24,0),Vector3(.075,.113,.072),BLUE)
			else:
				_disc(b,0,.84,.402,TEAL,.50)
				_disc(b,.83,.07,.534,PAPER)
				_disc(b,.90,.01,.486,BLUE)
				b.box(Vector3(.58,.46,0),Vector3(.28,.49,.08),B.METAL,TEAL)
				_circle(b,Vector3(0,.446,.407),.27,CREAM)
				b.sign_text(node,Vector3(0,.45,.48),"100",.20,TOMATO)
		"badge":
			if wrong:
				_card(b,node,"ЗУЕВ",TOMATO)
			else:
				_star(b,TOMATO)
		"keys":
			var count := 1 if wrong else 3
			for i in count:
				var x := (i-(count-1.)*.5)*.37
				var col := OCHRE if wrong else GOLD
				_circle(b,Vector3(x,.89,0),.20,col,.12)
				_circle(b,Vector3(x,.90,.115),.084,INK)
				b.box(Vector3(x,.436,.04),Vector3(.133,.755,.123),B.METAL,col)
				for j in 2:
					b.box(Vector3(x+.125,.10+.167*j,.04),Vector3(.176,.099,.124),B.METAL,col)
			if wrong:
				b.box(Vector3(-.33,.60,-.02),Vector3(.58,.445,.08),B.TIMBER,INK)
				b.sign_text(node, Vector3(-.33,.60,.04),"№1",.213,PAPER)
		"orbit":
			if wrong:
				_award(b,node,"ТЁМА",TOMATO)
			else:
				b.oval(Vector3(0,.60,0),Vector3.ONE*.51,TOMATO,B.METAL,16)
				for i in 24:
					var a := TAU*i/24.
					var t := TAU*(i+1)/24.
					b.rod(Vector3(.79*cos(a),.6+.28*cos(a),.59*sin(a)),Vector3(.79*cos(t),.6+.28*cos(t),.59*sin(t)),.04,GOLD)
		"flower":
			_disc(b,0,.35,.25,OCHRE,.397)
			_disc(b,.31,.09,.42,CREAM)
			b.rod(Vector3(0,.35,0),Vector3(0,1.07,0),.052,TEAL if wrong else Color("#559937"))
			if wrong:
				for i in 7:
					var d := Vector3(cos(TAU*i/7.),0,sin(TAU*i/7.))
					var a := Vector3(0,1.04,0)
					b.beam(a,a+d*.35+Vector3.UP*.12,.174,MINT,.077)
					b.beam(a+d*.35+Vector3.UP*.12,a+d*.739-Vector3.UP*.197,.17,TEAL,.061)
			else:
				b.oval(Vector3(-.197,.66,0),Vector3(.27,.101,.089),MINT)
				b.oval(Vector3(.165,.51,0),Vector3(.24,.10,.087),TEAL)
				for i in 8:
					var p := TAU*i/8.
					b.oval(Vector3(sin(p)*.257,1.053+.257*cos(p),.04),Vector3(.157,.151,.096),TOMATO,B.SOLID,8)
				_circle(b,Vector3(0,1.05,.10),.158,GOLD)
		"mushroom":
			if wrong:
				_pot(b,STEEL)
			else:
				_disc(b,0,.65,.166,CREAM,.104)
				b.oval(Vector3(0,.67,0),Vector3(.56,.244,.48),OCHRE,B.SOLID,16)
				_disc(b,.58,.075,.547,GOLD,.52)
		"bath":
			if wrong:
				b.box(Vector3(0,.39,0),Vector3(1.33,.42,.42),B.METAL,INK)
				for x in [-.46,.46]:
					_circle(b,Vector3(x,.40,.20),.089,STEEL)
				for i in 4:
					b.box(Vector3(-.49+i*.319,.68,0),Vector3(.284,.20,.37),B.METAL,BLACK)
			else:
				_disc(b,0,.48,.30,TEAL,.485)
				_disc(b,.495,.014,.449,BLUE)
				b.rod(Vector3(.348,.372,0),Vector3(.89,.666,0),.065,OCHRE)
		"glass":
			if wrong:
				_card(b,node,"ВЫЗОВ",INK)
				for i in 3:
					_circle(b,Vector3(.02+i*.166,.23,.126),.085,GOLD)
			else:
				_disc(b,0,.05,.29,PAPER)
				_disc(b,.05,.428,.036,STEEL)
				_disc(b,.44,.57,.089,CREAM,.35)
				_disc(b,.51,.406,.13,GOLD,.31)
				_disc(b,1.01,.035,.36,PAPER)
		"soup":
			if wrong:
				_pot(b,TOMATO,true)
			else:
				b.oval(Vector3(0,.448,0),Vector3(.65,.302,.22),BLUE,B.METAL,12)
				b.rod(Vector3(-.81,.44,0),Vector3(-.43,.44,0),.338,TEAL,B.SOLID,8,.12)
				_circle(b, Vector3(.4,.52,.17), .08, PAPER)
				_circle(b, Vector3(.4,.52,.21), .049, BLACK)
		"vote":
			if wrong:
				b.oval(Vector3(0,.18,0),Vector3(.737,.185,.49),OCHRE,B.SOLID,16)
				b.box(Vector3(0,.35,0),Vector3(1.13,.11,.755),B.SOLID,GOLD)
				b.box(Vector3(0,.42,0),Vector3(1.17,.07,.78),B.SOLID,MINT)
				b.oval(Vector3(0,.592,0),Vector3(.731,.219,.482),CREAM,B.SOLID,16)
				b.rod(Vector3(0,.71,0),Vector3(0,1.11,0),.027,OCHRE)
				b.oval(Vector3(0,.936,0),Vector3.ONE*.137,TOMATO,B.SOLID,10)
			else:
				_card(b,node,"ГОЛОС",TEAL)
	b.finish(node, material)
	return node
