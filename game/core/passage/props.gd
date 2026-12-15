extends RefCounted

## Small props are built to fit a .40 m presentation space. A single material
## batch carries the painted parts, cloth, timber, bulbs and steel of an item.
const B := preload("res://world/brod/urban_mesh.gd")
const Finish := preload("res://world/brod/finishes.gd")
const Treats := preload("res://core/passage/treats.gd")
const Loan := preload("res://core/correspondent/parcel.gd")
const INK := Color("#102b39")
const BLACK := Color("#17242a")
const TEAL := Color("#147b7a")
const RUBY := Color("#c5382c")
const BRASS := Color("#eba036")
const SKY := Color("#80d8d3")
const WHITE := Color("#ffefd2")
const PAPER := Color("#f6dfaa")
const BLUE := Color("#295f93")
const WOOD := Color("#935539")
const COPPER := Color("#ae4d28")
const STEEL := Color("#9cb6ba")
const PINK := Color("#f2a4a8")
const PEACH := Color("#e89b6a")
const MINT := Color("#87dcbd")
const MOSS := Color("#4b9259")
const DEEP := Color("#23503f")
const BOOKS := ["deed","receipt","manifest","badge","names","blank","secret","bill","letter","credit",
	"duplicate","extract","hero","mother","friend","tagged","cheque"]
const NOTES := ["shares","double","repay","fund","pocket","deposit","loan","money"]
const CLOTH := ["wash","towel","banner","lines","roll","poster"]
const COUPONS := ["boarding","stub","pass","tickets"]


static func node(parent: Node3D, at := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = at
	return n


static func make(parent: Node3D, shape: String, at := Vector3.ZERO, scale := 1.) -> Node3D:
	var item := node(parent,at)
	item.name = "Item_"+shape
	item.scale = Vector3.ONE*scale
	var b := B.new()
	if Treats.Supplies.PRODUCTS.has(shape):
		Treats.draw(b,shape)
	elif shape=="bun":
		b.oval(Vector3.ZERO,Vector3(.162,.11,.132),BRASS,B.SOLID,11)
		for j in 3:
			b.box(Vector3(.048*(j-1),.091,.013),Vector3(.014,.017,.103),B.SOLID,WOOD)
	elif shape in BOOKS:
		_page(b,item,shape)
	elif shape in NOTES:
		_note(b,item,shape)
	elif shape in COUPONS:
		_coupon(b,item,shape)
	elif shape in CLOTH:
		_linen(b,shape)
	else:
		match shape:
			"keys":
				Loan._keys(b)
			"star","hoist","flower":
				Loan._star(b,"star" if shape=="hoist" else shape)
			"phone":
				_phone(b)
			"brush":
				_brush(b)
			"fast_box","box":
				_crate(b,shape=="fast_box")
			"wallet":
				Loan._wallet(b)
				round_at(b,.0,.0,.045,BRASS,.031)
				label(b,item,Vector3(.0,.0,.038),"₽",.048,INK)
			"wheel","helm":
				_wheel(b,shape=="helm")
			"chairs","chair":
				if shape=="chair":
					_chair(b,Vector3.ZERO,RUBY)
				else:
					for j in 3:
						_chair(b,Vector3((j-1)*.071,.033*j,-.06*j),[RUBY,BRASS,TEAL][j])
			"fish":
				_fish(b)
			"ladle":
				b.oval(Vector3(-.031,-.101,.0),Vector3(.084,.041,.079),STEEL,B.METAL,12)
				b.rod(Vector3(-.031,-.104,.0),Vector3(.067,.194,.0),.012,STEEL,B.METAL,8)
				b.rod(Vector3(.036,.097,.0),Vector3(.079,.218,.0),.017,WOOD,B.TIMBER,9)
				Loan._ring(b,Vector3(.067,.181,.0),.04,.008,BRASS)
			"pot","lid":
				_pot(b,shape=="lid")
			"bouquet","roses":
				_bouquet(b,shape=="roses")
			"sleeve":
				_sleeve(b)
			"vinyl","advert":
				_record(b,shape=="advert")
			"bag","tagged_bag":
				Loan._satchel(b,"yar")
				if shape=="tagged_bag":
					tile(b,.102,.018,.115,.107,PAPER,.13)
					label(b,item,Vector3(.102,.018,.135),"₽",.069,INK)
			"bus":
				_bus(b,item)
			"horn":
				_bell(b)
			"camera":
				_camera(b)
			"picnic":
				_picnic(b)
			"crowd","cabin":
				_boat(b,shape=="crowd")
			"handset":
				_handset(b)
			"stamp":
				_stamp(b)
			"scissors":
				for s: float in [-1.,1.]:
					Loan._ring(b,Vector3(s*.041,-.085,.0),.032,.013,RUBY)
					b.beam(Vector3(s*.041,-.075,.0),Vector3(-s*.049,.169,.0),.021,STEEL,.012,B.METAL)
				round_at(b,.0,.015,.018,INK,.011)
			"seal":
				round_at(b,.0,.0,.145,RUBY,.0,.034)
				Loan._ring(b,Vector3(0.,0.,.023),.119,.008,BRASS)
				round_at(b,.0,.0,.071,BRASS,.03)
			"leaf":
				for side: float in [-1.,1.]:
					b.oval(Vector3(side*.06,.014,.0),Vector3(.079,.053,.016),MOSS,B.FOLIAGE,8)
					b.rod(Vector3.ZERO,Vector3(side*.12,.04,.018),.006,DEEP,B.FOLIAGE)
			"ball":
				b.oval(Vector3.ZERO,Vector3(.087,.088,.087),BRASS,B.METAL,12)
			"pin":
				for s: float in [-1.,1.]:
					b.beam(Vector3(0.,-.11,s*.002),Vector3(.0,.11,s*.033),.023,WOOD,.018,B.TIMBER)
				round_at(b,.0,.012,.024,STEEL,.016)
			_:
				push_warning("Unknown passage prop "+shape)
				_page(b,item,"bill")
	b.finish(item,Finish.frontage())
	return item


static func tile(b: B, x: float, y: float, width: float, h: float, color: Color, z := .02) -> void:
	b.box(Vector3(x,y,z),Vector3(width,h,.003),B.SOLID,color)


static func round_at(b: B, x: float, y: float, radius: float, color: Color, z := .02, depth := .004) -> void:
	var p := Vector3(x,y,z)
	b.rod(p-Vector3.BACK*depth*.5,p+Vector3.BACK*depth*.5,radius,color,B.SOLID,16)


static func label(b: B, item: Node3D, at: Vector3, words: String, size: float, color: Color) -> void:
	var sign := b.sign_text(item,at,words,size,color)
	sign.double_sided = false
	sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _face(b: B, x: float, y: float, tone: Color, factor := 1.) -> void:
	round_at(b,x,y,.036*factor,tone,.024)
	round_at(b,x,y+.009*factor,.013*factor,WHITE,.029)
	b.oval(Vector3(x,y-.014*factor,.029),Vector3(.022,.011,.005)*factor,WHITE,B.CLOTH,9)


static func _page(b: B, item: Node3D, shape: String) -> void:
	var tint := RUBY if shape in ["secret","deed","duplicate","credit","hero","letter"] else TEAL
	if shape in ["bill","receipt","extract","blank"]:
		tint=BLUE
	b.box(Vector3(.0,-.003,-.014),Vector3(.307,.415,.021),B.TIMBER,tint)
	b.box(Vector3(.002,.0,.003),Vector3(.285,.387,.015),B.SOLID,PAPER)
	tile(b,.0,.149,.25,.047,tint,.014)
	tile(b,.0,.104,.246,.008,tint,.014)
	if shape=="blank":
		for i in 6:
			tile(b,.0,.074-i*.038,.231,.003,STEEL)
		return
	if shape in ["manifest","names","hero","mother","friend","secret"]:
		var selected := shape in ["hero","mother","friend"]
		for row in 4:
			for j in 3:
				var x := (j-1)*.082
				var y := .063-row*.063
				var shade: Color = [RUBY,BLUE,TEAL,WOOD][(row*3+j)%4]
				if row==3 and j==2 and not selected:
					Loan._ring(b,Vector3(x,y,.023),.024,.004,BRASS)
				elif selected and row==0 and j==0:
					round_at(b,x,y,.035,BRASS,.019)
					_face(b,x,y,{"hero":RUBY,"mother":MOSS,"friend":BLUE}[shape],.8)
				else:
					_face(b,x,y,shade,.73)
		var top := "11 + 1" if not selected else {"hero":"А.","mother":"В.","friend":"Л."}[shape] as String
		label(b,item,Vector3(.0,.149,.019),top,.033,WHITE)
		if shape=="secret":
			tile(b,.0,.011,.245,.082,INK,.037)
			for j in 4:
				tile(b,(j-1.5)*.049,.017,.021,.021,BRASS,.042)
	elif shape=="badge":
		_face(b,.0,.012,BLUE,2.)
		tile(b,.0,-.103,.149,.012,INK,.027)
		tile(b,.0,-.136,.114,.009,INK,.027)
		label(b,item,Vector3(.0,.149,.021),"03",.032,WHITE)
	else:
		var columns := 2 if shape in ["duplicate","deed"] else 1
		for col in columns:
			for j in 7:
				var w := (.138 if j%3==0 else .223)/columns
				var x := -.11+col*.12+w*.5
				tile(b,x,.081-j*.021,w,.005,INK)
		Loan._ring(b,Vector3(.063,-.101,.027),.042,.005,tint)
		tile(b,-.061,-.125,.117,.009,tint)
		tile(b,-.061,-.146,.096,.005,tint)
		if shape=="credit":
			label(b,item,Vector3(.0,.149,.021),"₽   ₽   ₽",.029,WHITE)
		elif shape=="receipt":
			for j in 6:
				tile(b,-.092+j*.037,.146,.019,.021,WHITE,.019)


static func _note(b: B, item: Node3D, shape: String) -> void:
	var tint := TEAL if shape not in ["pocket","double","repay"] else RUBY
	var value := str({"shares":"400","double":"400","pocket":"5 000","loan":"500","deposit":"500"}.get(shape,"₽"))
	var stack := shape not in ["deposit","loan","money"]
	b.box(Vector3(.0,.0,-.008),Vector3(.362,.184,.047 if stack else .012),B.SOLID,tint)
	tile(b,.0,.0,.345,.166,WHITE,.019)
	tile(b,.0,.0,.329,.151,tint,.022)
	tile(b,-.04,.0,.231,.134,MINT,.025)
	for i in 6:
		tile(b,-.13+i*.035,.0,.007,.119,SKY,.028)
	round_at(b,.113,.0,.044,PAPER,.029)
	round_at(b,.113,.0,.025,BRASS,.033)
	label(b,item,Vector3(-.041,.002,.036),value,.052,INK)
	if stack:
		for j in 2:
			b.box(Vector3((j*2.-1.)*.162,.0,.007),Vector3(.024,.189,.076),B.SOLID,PAPER)


static func _coupon(b: B, item: Node3D, shape: String) -> void:
	var shade := RUBY if shape in ["stub","pass"] else BLUE
	b.box(Vector3.ZERO,Vector3(.415,.221,.021),B.SOLID,PAPER)
	for x: float in [-.198,.195]:
		tile(b,x,.0,.016,.225,shade,.015)
	tile(b,-.049,.072,.272,.038,shade,.018)
	tile(b,-.031,-.078,.301,.018,shade,.018)
	for i in 9:
		tile(b,.104,-.089+i*.022,.008,.012,INK)
	for i in 6:
		tile(b,-.158+i*.039,-.012,.019,.062,shade if i%2==0 else BRASS)
	label(b,item,Vector3(.15,.012,.018),"12" if shape=="boarding" else "2",.052,INK)
	if shape=="boarding":
		tile(b,-.038,.005,.21,.081,TEAL,.026)
		label(b,item,Vector3(-.04,.0,.031),"КАТЕР",.031,WHITE)


static func _phone(b: B) -> void:
	b.box(Vector3.ZERO,Vector3(.202,.356,.034),B.METAL,INK)
	tile(b,.0,.004,.181,.307,BLACK,.019)
	tile(b,.0,.164,.047,.006,STEEL,.021)
	round_at(b,-.075,.164,.006,SKY,.021)
	round_at(b,.0,-.098,.034,RUBY,.024)
	round_at(b,.0,-.098,.017,WHITE,.028)
	round_at(b,-.061,.12,.012,RUBY,.027)
	for j in 15:
		var height := .018+.081*absf(sin(j*58.1)*cos(.51*j))
		tile(b,.011*(j-7),.029,.006,height,MINT,.024)
	tile(b,.0,-.037,.152,.006,STEEL,.025)
	round_at(b,.036,-.037,.009,WHITE,.027)


static func _handset(b: B) -> void:
	b.beam(Vector3(-.13,.0,.0),Vector3(.13,.0,.0),.048,RUBY,.04)
	for s: float in [-1.,1.]:
		b.rod(Vector3(.115*s,.01,.0),Vector3(.128*s,-.076,.0),.043,RUBY,B.SOLID,10,.065)
		for k in 4:
			tile(b,s*.124+(k-1.5)*.013,-.05,.007,.022,INK,.062)


static func _brush(b: B) -> void:
	b.rod(Vector3(.0,-.071,.0),Vector3(.0,.204,.0),.022,WOOD,B.TIMBER)
	b.box(Vector3(.0,-.05,.0),Vector3(.24,.048,.086),B.TIMBER,TEAL)
	tile(b,.0,-.05,.12,.016,BRASS,.046)
	for j in 13:
		var p := Vector3((j-6)*.017,-.063,.0)
		b.rod(p,p+Vector3((j-6)*.007,-.113,.0),.013,PAPER if j%2 else BRASS,B.CLOTH,6,.017)


static func _crate(b: B, rush: bool) -> void:
	b.box(Vector3.ZERO,Vector3(.364,.276,.252),B.TIMBER,Color("#ba8041"))
	b.box(Vector3(.0,.129,.0),Vector3(.37,.029,.264),B.TIMBER,Color("#d99561"))
	for x: float in [-.111,.111]:
		b.box(Vector3(x,.003,.0),Vector3(.031,.289,.269),B.CLOTH,INK)
	tile(b,.0,.011,.177,.132,PAPER,.133)
	for x: float in [-.031,.031]:
		tile(b,x,.012,.018,.088,RUBY if rush else TEAL,.137)
		b.rod(Vector3(x,.077,.14),Vector3(x,.032,.14),.001,RUBY if rush else TEAL,B.SOLID,4,.033)


static func _wheel(b: B, helm: bool) -> void:
	var shade := WOOD if helm else INK
	Loan._ring(b,Vector3.ZERO,.147,.022,shade)
	round_at(b,.0,.0,.052,BRASS if helm else STEEL,.0,.046)
	var count := 8 if helm else 3
	for i in count:
		var direction := Vector3(cos(i*TAU/count),sin(i*TAU/count),.0)
		b.rod(direction*.037,direction*(.205 if helm else .15),.014,shade,B.METAL,7)
		if helm:
			b.oval(direction*.192,Vector3.ONE*.021,BRASS,B.METAL,8)


static func _chair(b: B, at: Vector3, color: Color) -> void:
	for s: float in [-1.,1.]:
		var leg := at+Vector3(.083*s,.0,.0)
		b.rod(leg+Vector3(.0,-.121,-.076),leg+Vector3(.0,.066,.067),.011,STEEL,B.METAL)
		b.rod(leg+Vector3(.0,-.121,.076),leg+Vector3(.0,.181,-.103),.012,STEEL,B.METAL)
	b.box(at+Vector3(.0,.051,.0),Vector3(.206,.031,.167),B.TIMBER,color)
	b.box(at+Vector3(.0,.154,-.086),Vector3(.208,.088,.027),B.TIMBER,color)


static func _linen(b: B, shape: String) -> void:
	var tint := TEAL if shape in ["towel","wash"] else RUBY
	if shape=="lines":
		tint = BLUE
	if shape=="poster":
		tint = BRASS
	b.box(Vector3.ZERO,Vector3(.36,.289,.026),B.CLOTH,tint)
	for s: float in [-1.,1.]:
		tile(b,.0,s*.106,.36,.021,WHITE,.016)
		for j in 11:
			b.rod(Vector3(.026*(j-5),s*.138,.0),Vector3(.026*(j-5),s*.161,.0),.006,PAPER,B.CLOTH,6)
	if shape=="towel":
		for j in 3:
			var p := Vector3((j-1)*.041,.0,.023)
			b.oval(p,Vector3(.029,.046,.014),DEEP,B.FOLIAGE,8)
			b.rod(p+Vector3(.0,-.069,.008),p+Vector3(.0,.032,.008),.004,WHITE)
	else:
		round_at(b,.0,.0,.072,WHITE,.024)
		round_at(b,.0,.0,.047,tint,.028)
		tile(b,.0,.0,.11,.017,WHITE,.032)


static func _fish(b: B) -> void:
	b.oval(Vector3(.0,.0,.0),Vector3(.153,.073,.052),SKY,B.METAL,12)
	b.rod(Vector3(-.138,.0,.0),Vector3(-.214,.0,.0),.017,TEAL,B.METAL,3,.083)
	for s: float in [-1.,1.]:
		b.rod(Vector3(-.014,s*.038,.0),Vector3(-.073,s*.105,.0),.045,TEAL,B.METAL,4,.002)
	for j in 4:
		tile(b,-.081+j*.037,.003,.009,.064,TEAL,.052)
	round_at(b,.091,.012,.024,WHITE,.05)
	round_at(b,.098,.012,.012,INK,.057)


static func _pot(b: B, only_lid: bool) -> void:
	if not only_lid:
		b.rod(Vector3(.0,-.13,.0),Vector3(0.,.065,.0),.139,TEAL,B.METAL,18,.158)
		b.rod(Vector3(.0,.059,.0),Vector3(0.,.08,.0),.168,STEEL,B.METAL,18)
		for s: float in [-1.,1.]:
			b.box(Vector3(s*.177,.023,.0),Vector3(.073,.031,.062),B.METAL,INK)
		round_at(b,.0,-.024,.042,PAPER,.157)
		round_at(b,.0,-.024,.029,RUBY,.161)
	b.rod(Vector3(.0,.081,.0),Vector3(0.,.126,.0),.172,STEEL,B.METAL,18,.071)
	b.oval(Vector3(.0,.137,.0),Vector3(.041,.029,.041),INK,B.TIMBER,10)


static func _bouquet(b: B, for_olya: bool) -> void:
	b.rod(Vector3(.0,-.191,.0),Vector3(.0,.03,.0),.048,PAPER,B.CLOTH,7,.161)
	for i in 5:
		var p := Vector3((i-2)*.061,.118-.026*absf(i-2),.062 if i%2 else -.012)
		b.rod(Vector3(.0,-.089,.0),p,.007,MOSS,B.FOLIAGE)
		var tint := (RUBY if for_olya else [PINK,BRASS,WHITE,BRASS,PINK][i]) as Color
		for j in 6:
			var offset := Vector3(cos(j*TAU/6.),sin(j*TAU/6.),.0)*.043
			b.oval(p+offset,Vector3.ONE*.032,tint,B.BLOOM,7)
		round_at(b,p.x,p.y,.028,BRASS,p.z+.043)
	b.box(Vector3(.0,-.064,.0),Vector3(.16,.038,.118),B.CLOTH,TEAL)
	round_at(b,.0,-.064,.026,PAPER,.071)


static func _sleeve(b: B) -> void:
	b.box(Vector3.ZERO,Vector3(.336,.338,.021),B.TIMBER,BLUE)
	tile(b,.0,.0,.309,.3,INK,.013)
	for j in 5:
		tile(b,(j-2)*.052,.006,.034,.219*sin(j*.68+.21),[BRASS,TEAL,RUBY,MINT,WHITE][j],.018)
	tile(b,.0,-.123,.278,.012,WHITE,.019)


static func _record(b: B, ad: bool) -> void:
	Loan._record(b,"krutoy_log" if ad else "lipki")
	if ad:
		tile(b,.0,.0,.084,.054,RUBY,.019)
		tile(b,.0,.0,.051,.019,PAPER,.024)


static func _bus(b: B, parent: Node3D) -> void:
	b.box(Vector3.ZERO,Vector3(.422,.182,.157),B.METAL,BRASS)
	b.box(Vector3(.0,.064,.0),Vector3(.426,.083,.16),B.SOLID,PAPER)
	for j in 5:
		tile(b,(j-2)*.079,.065,.071,.064,INK,.084)
	for side: float in [-1.,1.]:
		round_at(b,side*.127,-.089,.047,INK,.079,.042)
		round_at(b,side*.127,-.089,.025,STEEL,.107)
	tile(b,.0,-.019,.406,.014,RUBY,.082)
	tile(b,.203,-.038,.018,.022,WHITE,.086)
	label(b,parent,Vector3(.0,.016,.092),"23",.022,INK)


static func _bell(b: B) -> void:
	b.rod(Vector3(.0,-.083,.0),Vector3(.0,.084,.0),.137,BRASS,B.METAL,18,.072)
	b.rod(Vector3(.0,-.101,.0),Vector3(.0,-.081,.0),.153,COPPER,B.METAL,18)
	b.oval(Vector3(.0,.084,.0),Vector3(.073,.051,.073),BRASS,B.METAL,10)
	b.oval(Vector3(.0,-.108,.0),Vector3.ONE*.034,INK,B.METAL,10)
	Loan._ring(b,Vector3(.0,.145,.0),.039,.013,COPPER)


static func _camera(b: B) -> void:
	b.box(Vector3.ZERO,Vector3(.327,.221,.132),B.METAL,INK)
	b.box(Vector3(.0,.093,.0),Vector3(.331,.051,.141),B.METAL,STEEL)
	b.box(Vector3(.0,.126,.0),Vector3(.114,.048,.085),B.SOLID,INK)
	for i in 4:
		round_at(b,.023,.0,.102-i*.018,[BLACK,STEEL,TEAL,INK][i],.094+.027*i,.029)
	round_at(b,.041,.016,.018,SKY,.195)
	tile(b,.118,.087,.044,.03,PAPER,.074)
	tile(b,-.121,.087,.04,.018,RUBY,.074)


static func _picnic(b: B) -> void:
	Loan._ring(b,Vector3(.0,.047,.0),.109,.013,WOOD,.0,PI)
	b.box(Vector3(.0,-.042,.0),Vector3(.341,.179,.225),B.TIMBER,WOOD)
	for j in 8:
		tile(b,(j-3.5)*.042,-.042,.023,.173,BRASS,.117)
	for j in 3:
		tile(b,.0,-.091+j*.048,.346,.013,PAPER,.122)
	b.box(Vector3(.0,.055,.0),Vector3(.361,.038,.244),B.CLOTH,RUBY)
	for j in 7:
		tile(b,(j-3)*.054,.054,.021,.037,WHITE,.127)


static func _boat(b: B, crowd: bool) -> void:
	b.box(Vector3(.0,-.044,.0),Vector3(.352,.083,.142),B.TIMBER,TEAL)
	for j in 5:
		b.box(Vector3(.164+.009*j,-.069+.015*j,.0),Vector3(.031,.022,.139),B.METAL,TEAL)
	b.box(Vector3(-.021,.04,.0),Vector3(.24,.093,.13),B.METAL,PAPER)
	b.box(Vector3(-.021,.092,.0),Vector3(.28,.023,.157),B.SOLID,RUBY)
	b.rod(Vector3(-.076,.09,.0),Vector3(-.076,.17,.0),.009,WOOD)
	tile(b,-.114,.151,.072,.037,BRASS,.01)
	for j in 4:
		tile(b,-.107+j*.057,.045,.044,.056,INK,.071)
		if crowd or j==0:
			round_at(b,-.101+j*.057,.044,.013,PEACH,.077)
	for x: float in [-.102,.108]:
		Loan._ring(b,Vector3(x,-.044,.084),.033,.009,WHITE)


static func _stamp(b: B) -> void:
	b.box(Vector3(.0,-.082,.0),Vector3(.171,.043,.107),B.TIMBER,WOOD)
	b.box(Vector3(.0,-.109,.0),Vector3(.168,.015,.101),B.SOLID,INK)
	b.rod(Vector3(.0,-.073,.0),Vector3(.0,.082,.0),.041,WOOD,B.TIMBER,12,.024)
	b.oval(Vector3(.0,.074,.0),Vector3(.061,.052,.062),RUBY,B.TIMBER,10)
