extends RefCounted

## These are the things a neighbour actually lends the reporter. The handle
## varies by silhouette. +Z faces the viewer. Dimensions are in metres.
const B := preload("res://world/brod/urban_mesh.gd")
const Finish := preload("res://world/brod/finishes.gd")
const Paper := preload("res://sim/serial_towns.gd")
const INK := Color("#112633")
const TEAL := Color("#218f8b")
const BLUE := Color("#2859a9")
const AMBER := Color("#ffc84b")
const RED := Color("#ce4437")
const MINT := Color("#82e9bf")
const CREAM := Color("#ffeabc")
const WHITE := Color("#fffbea")
const PINE := Color("#367046")
const BROWN := Color("#93523c")
const BRASS := Color("#c6994d")
const STEEL := Color("#8ea9b6")
const NAVY := Color("#213a55")
const MODES := {
	"brod":"tickets", "lipki":"disc", "klyuchi":"star", "zavodskoe":"route",
	"yar":"bag", "berezovka":"album", "krutoy_log":"disc", "plotina":"magnet",
	"plyos":"pass", "vyselki":"orbit", "gorki":"keys", "podnozhye":"pan",
	"tumannyi_log":"cd", "kamyshi":"bag", "torfyanoe":"badge", "olkhovka":"disc",
	"bereg":"vote", "sad":"flower", "bukhta":"cooler", "kosa":"notes",
}


static func grip(id: String, side: float) -> Vector3:
	match str(MODES[id]):
		"keys":
			return Vector3(side*.045,.107,.0)
		"bag","cooler":
			return Vector3(side*.058,.159,.0)
		"pan":
			return Vector3(side*.064,.169,.0)
		"magnet":
			return Vector3(side*.11,.026,.0)
		"badge":
			return Vector3(side*.062,.158,.0)
		"disc","cd":
			return Vector3(side*.106,-.113,-.025)
		_:
			return Vector3(side*.101,-.094,-.013)


static func make(parent: Node3D, id: String, kind := "") -> Node3D:
	var item := Node3D.new()
	parent.add_child(item)
	var shape := str(MODES[id]) if kind.is_empty() else kind
	item.name = "Loan_" + shape
	var b := B.new()
	match shape:
		"disc", "cd":
			_record(b,id)
		"star", "orbit", "badge", "flower":
			_star(b,shape)
		"bag", "cooler":
			_satchel(b,id)
		"keys":
			_keys(b)
		"pan":
			_pan(b)
		"magnet":
			_magnet(b)
		"wallet":
			_wallet(b)
		"paper":
			_newsprint(item,b,id)
		_:
			_book(b,shape)
	b.finish(item, Finish.frontage())
	return item


static func _disc(b: B, at: Vector3, radius: float, color: Color, depth := .005) -> void:
	b.rod(at - Vector3.BACK*depth, at, radius, color, B.METAL, 24)


static func _ring(b: B, at: Vector3, radius: float, thick: float, color: Color, angle := .0, arc := TAU) -> void:
	for i in 20:
		var p := angle+i*arc/20.
		var q := angle+(i+1)*arc/20.
		b.rod(at + Vector3(cos(p),sin(p),0.)*radius, at + Vector3(cos(q),sin(q),0.)*radius,thick,color,B.METAL,6)


static func _rect(b: B, x: float, y: float, w: float, h: float, shade: Color, z := .017) -> void:
	b.box(Vector3(x,y,z),Vector3(w,h,.002),B.SOLID,shade)


static func _record(b: B, id: String) -> void:
	var rim := STEEL if id == "tumannyi_log" else INK
	var label: Color = {"lipki":MINT, "tumannyi_log":BLUE, "krutoy_log":RED, "olkhovka":AMBER}[id]
	_disc(b,Vector3(0.,.0,.009),.173,rim,.018)
	for j in 4:
		_ring(b,Vector3(.0,.0,.010),.081+.021*j,.002,Color("#36516a") if id!="tumannyi_log" else WHITE)
	_disc(b,Vector3(0.,0.,.013),.069,label)
	_disc(b,Vector3(0.,0.,.014),.014,CREAM)
	if id == "krutoy_log":
		for x: float in [-.024,.024]:
			_ring(b,Vector3(x,.023,.015),.031,.005,AMBER)
	else:
		_disc(b,Vector3(-.032,-.024,.018),.012,INK)
		_rect(b,-.023,.003,.006,.058,INK)
		_rect(b,-.006,.032,.036,.007,INK)
		_rect(b,.011,.011,.006,.043,INK)
		_disc(b,Vector3(.002,-.012,.018),.012,INK)


static func _star(b: B, name: String) -> void:
	var tint := AMBER if name != "flower" else RED
	var centre := Vector3(.0,-.015,.0)
	if name == "badge":
		for s: float in [-1.,1.]:
			b.beam(Vector3(s*.061,.187,-.02),centre,.041,BLUE,.009,B.CLOTH)
		_rect(b,.0,.163,.188,.021,BRASS)
	if name == "orbit":
		_ring(b,centre,.168,.008,TEAL)
		b.oval(Vector3(.134,.08,0.),Vector3.ONE*.046,RED,B.METAL,10)
	for j in 5:
		var a := TAU*j/5.+PI*.5
		var direction := Vector3(cos(a),sin(a),0.)
		b.rod(centre+direction*.023,centre+direction*.159,.077,tint,B.METAL,5,.002)
		if name == "flower":
			b.oval(centre+direction*.099, Vector3(.126,.111,.042),Color("#e84645"),B.CLOTH,10)
	_disc(b,centre+Vector3.BACK*.079,.047,RED if name!="flower" else AMBER)
	_disc(b,centre+Vector3.BACK*.084,.031,CREAM if name!="flower" else BROWN)


static func _keys(b: B) -> void:
	_ring(b, Vector3(.0,.096,.0),.057,.008,STEEL)
	for j in 3:
		var x := -.036+j*.036
		var p := Vector3(x,.057,.013*j)
		var d := Vector3(.416*(j-1),-1.,.0).normalized()
		_ring(b,p,.037,.012,AMBER)
		b.rod(p+d*.027,p+d*.232,.014,AMBER,B.METAL,8)
		for k in 2:
			var end := p+d*(.18+.038*k)
			b.rod(end,end+Vector3(.037,.0,.0),.012,BRASS,B.METAL,8)
	_rect(b,.062,.055,.087,.058,TEAL,.058)
	_rect(b,.062,.055,.045,.009,CREAM,.06)


static func _satchel(b: B, id: String) -> void:
	var tint := BLUE if id=="bukhta" else (TEAL if id=="kamyshi" else PINE)
	for s: float in [-1.,1.]:
		b.rod(Vector3(s*.137,.015,.0),Vector3(s*.07,.159,.0),.013,BROWN,B.CLOTH,8)
	b.rod(Vector3(-.082,.159,0),Vector3(.082,.159,0),.017,BROWN,B.CLOTH,8)
	b.box(Vector3(.0,-.046,.0), Vector3(.391,.251,.156),B.CLOTH,tint)
	b.box(Vector3(.0,.039,.0), Vector3(.401,.094,.176),B.TIMBER,WHITE if id=="bukhta" else CREAM)
	for x: float in [-.119,.119]:
		_rect(b,x,-.023,.044,.128,BROWN,.091)
		_rect(b,x,-.038,.056,.036,BRASS,.094)
	if id == "kamyshi":
		_ring(b,Vector3(.0,-.036,.102),.052,.017,RED)
		for j in 4:
			b.oval(Vector3(cos(j*PI*.5)*.051,-.036+sin(j*PI*.5)*.051,.102),Vector3.ONE*.035,WHITE,B.CLOTH,8)
	elif id == "bukhta":
		for i in 3:
			var a := PI*i/3.
			var d := Vector3(cos(a),sin(a),.0)*.065
			var p := Vector3(.0,-.044,.103)
			b.rod(p-d,p+d,.007,WHITE,B.SOLID,6)
	else:
		b.oval(Vector3(.02,-.053,.096),Vector3(.131,.051,.023),MINT,B.METAL,9)
		b.rod(Vector3(-.087,-.053,.095),Vector3(-.02,-.053,.095),.033,MINT,B.METAL,5,.002)


static func _pan(b: B) -> void:
	b.rod(Vector3(0.,-.153,0.),Vector3(0.,.023,0.),.117,STEEL,B.METAL,16,.173)
	b.rod(Vector3(0.,.023,0.),Vector3(0.,.047,0.),.178,INK,B.METAL,16)
	b.rod(Vector3(0.,.047,0.),Vector3(0.,.081,0.),.17,STEEL,B.METAL,16,.079)
	_ring(b,Vector3(.0,.018,.0),.172,.007,INK,.0,PI)
	b.oval(Vector3(0.,.089,.0),Vector3(.083,.058,.061),INK,B.TIMBER,10)


static func _magnet(b: B) -> void:
	_ring(b,Vector3(.0,-.024,.0),.113,.048,RED,PI,PI)
	for s: float in [-1.,1.]:
		b.rod(Vector3(s*.113,-.024,.0),Vector3(s*.113,.094,.0),.048,RED,B.METAL,10)
		b.rod(Vector3(s*.113,.094,.0),Vector3(s*.113,.158,.0),.049,STEEL,B.METAL,10)


static func _book(b: B, kind: String) -> void:
	var tint: Color = {"tickets":TEAL, "route":RED, "album":PINE,"pass":BLUE,
		"vote":RED,"notes":INK}.get(kind,NAVY)
	b.box(Vector3.ZERO,Vector3(.252,.331,.029),B.TIMBER,tint)
	_rect(b,.006,.0,.225,.30,CREAM)
	_rect(b,.006,.116,.191,.036,tint,.02)
	for i in 4:
		_rect(b,.004,-.062-.019*i,.179 if i<3 else .119,.006,NAVY,.022)
	match kind:
		"album":
			b.box(Vector3(.0,.0,.021), Vector3(.042,.082,.009),B.SOLID,BROWN)
			b.rod(Vector3(.0,.025,.024),Vector3(.0,.082,.024),.079,RED,B.METAL,14,.024)
		"pass":
			for s: float in [-1.,1.]:
				b.rod(Vector3(s*.036,-.032,.022),Vector3(s*.036,.065,.022),.061,TEAL,B.METAL,4,.004)
		"tickets", "route":
			for j in 4:
				_disc(b,Vector3(-.074+j*.05,.052,.026),.013,NAVY)
			_rect(b,.0,.007,.175,.026,tint,.025)
		_:
			_disc(b,Vector3(.0,.048,.029),.035,BRASS)
			b.oval(Vector3(.0,-.012,.028),Vector3(.128,.06,.006),TEAL,B.CLOTH,8)
	if kind in ["tickets","notes"]:
		for i in 7:
			b.box(Vector3(-.119,.131-i*.043,.0),Vector3(.048,.014,.059),B.METAL,STEEL)


static func _wallet(b: B) -> void:
	b.box(Vector3(.0,.0,.0),Vector3(.342,.198,.046),B.TIMBER,BROWN)
	_rect(b,.0,.0,.013,.202,INK,.025)
	for side: float in [-1.,1.]:
		_rect(b,.09*side,-.003,.143,.134,BROWN.lightened(.23),.025)
		for k in 3:
			_rect(b,.09*side,.048-k*.036,.125,.008,BROWN,.029)


static func _newsprint(owner: Node3D, b: B, id: String) -> void:
	b.box(Vector3.ZERO,Vector3(.346,.403,.023),B.TIMBER,CREAM)
	_rect(b,.0,.132,.304,.084,RED)
	b.sign_text(owner,Vector3(.0,.132,.022),"КРАЙ",.054,WHITE)
	_rect(b,-.079,.014,.146,.102,TEAL)
	for j in 6:
		_rect(b,.079,.061-j*.019,.126,.006,INK)
	for j in 3:
		for i in 7:
			_rect(b,-.104+j*.101,-.066-i*.018,.085,.006,INK)
	b.sign_text(owner,Vector3(.0,.079,.024),str(Paper.NEWS[id][0]),.014,INK)
