extends RefCounted

## The same folded ticket, score, pastry and portrait leave one passenger's
## hands and arrive at the next seat. Use the articulated handles as targets,
## rather than moving the objects with screen coordinates.
const B:=preload("forge.gd")
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const BRASS:=B.BRASS
const GOLD:=B.GOLD
const INK:=B.INK
const MILK:=B.MILK
var paint:Material


func _init(palette:Material)->void:
	paint=palette


func make(parent:Node3D,key:String)->Node3D:
	var part:=B.node(parent,key)
	var b:=B.new()
	match key:
		"pies":_tray(b,part)
		"pie":_bun(b)
		"punch":_punch(b,part)
		"ticket":_ticket(b)
		"catch":_basket(b,part)
		"score":_page(b)
		"song":_accordion(b,part)
		"camera":_camera(b)
		"film":_film(b)
		"print":_snapshot(b,part)
		"wallet":_arcade(b,part)
		"frog":_frog(b,part)
		"left","right":_pillow(b,key=="right")
		"candy":_wrapper(b)
		"phone":_phone(b)
		"coin":_coin(b)
		"star":_star(b)
		"feather":_feather(b)
	b.bake(part,paint,"Body")
	return part


func _bun(b:B,color:=Color("#ce692b"))->void:
	b.ball(.0,.0,.0,.092,.049,.066,color,B.SOLID,12)
	b.ball(.0,.014,.0,.085,.039,.062,Color("#ee9d41"),B.SOLID,12)
	for j in 4:
		var x:=float(j-1.5)*.028
		var y:=.054-x*x*3.26
		b.beam(Vector3(x-.013,y-.009,-.027),Vector3(x+.011,y,.026),.009,B.RUSSET)
		b.ball(x,y,.029,.009,.005,.007,B.LEMON)
	b.ball(.067,.025,.012,.017,.008,.013,BRASS)


func _tray(b:B,part:Node3D)->void:
	# The base and both handles stay rigid. Only the roll on top moves.
	b.bevel(Vector3.ZERO,Vector3(.709,.039,.38),.019,B.SEA,B.METAL)
	b.bevel(Vector3(.0,.021,.0),Vector3(.674,.014,.331),.006,MILK,B.METAL)
	b.bevel(Vector3(.0,.012,.183),Vector3(.692,.065,.024),.011,B.SEA,B.METAL)
	for side:float in [-1.,1.]:
		b.line(Vector3(-.339,.047,.184*side),Vector3(.339,.047,.184*side),.009,MILK)
		b.line(Vector3(.342*side,.012,-.16),Vector3(.342*side,.012,.16),.018,B.SEA)
		for z:float in [-.129,.129]:
			b.line(Vector3(.322*side,.011,z),Vector3(.383*side,.011,z),.012,GOLD)
		b.line(Vector3(.383*side,.011,-.142),Vector3(.383*side,.011,.142),.022,BRASS)
	for i in 3:
		b.daisy(Vector3((i-1)*.063,.012,.196),.025,MILK)
	b.bake(part,paint,"Enamel")
	for j in 3:
		var fixed:=self.make(part,"pie")
		fixed.position=Vector3(float(j-1)*.207,.071,-.083)
		fixed.rotation.y=.12*(j-1)
		fixed.scale=Vector3.ONE*.945
	var loose:=make(part,"pie")
	loose.name="Rolling"
	var shade:=B.node(part,"Shade")
	b.dark(Vector3(.0,.03,.0),.224,.15,.65)
	b.shade(shade)


func _ticket(b:B)->void:
	b.bevel(Vector3.ZERO,Vector3(.218,.116,.012),.005,B.CREAM)
	b.piece(-.061,.0,.007,.048,.116,.004,B.RED)
	b.piece(.0,.032,.007,.042,.008,.004,INK)
	b.piece(.032,.0,.008,.11,.013,.004,INK)
	b.piece(.012,-.029,.008,.073,.009,.004,BRASS)
	for side:float in [-1.,1.]:
		b.stitches(Vector3(.085*side,-.042,.011),Vector3(.085*side,.051,.011),.005,B.RUSSET,7)
	b.line(Vector3(.066,.029,.007),Vector3(.066,.029,.016),.021,B.SEA)


func _punch(b:B,part:Node3D)->void:
	b.bevel(Vector3(.0,-.066,.0),Vector3(.711,.091,.201),.022,B.DEPTH,B.METAL)
	b.bevel(Vector3(-.361,.018,.0),Vector3(.078,.211,.246),.028,B.SEA,B.METAL)
	b.line(Vector3(-.352,.041,-.114),Vector3(-.352,.041,.127),.078,B.ALLOY)
	b.line(Vector3(-.352,.041,.121),Vector3(-.352,.041,.141),.044,BRASS)
	b.line(Vector3(.0,.023,-.14),Vector3(.0,.023,.13),.024,B.STEEL)
	b.line(Vector3(-.39,-.032,-.182),Vector3(-.39,-.032,.182),.021,B.DEPTH)
	b.line(Vector3(.389,-.069,-.142),Vector3(.389,-.069,.153),.021,B.DEPTH)
	b.bevel(Vector3(.0,.029,.085),Vector3(.648,.118,.018),.008,MILK)
	for i in 19:
		b.piece((i-9)*.033,-.011,.099,.006,.018,.008,BRASS)
		b.piece((i-9)*.033,.076,.099,.007,.014,.008,BRASS)
	b.bake(part,paint,"Tickets")
	var slider:=B.node(part,"Slider")
	b.bevel(Vector3(.0,.085,-.068),Vector3(.083,.219,.133),.022,INK)
	b.bevel(Vector3(.0,.188,.011),Vector3(.127,.068,.261),.019,B.RED,B.METAL)
	b.bevel(Vector3(.0,.151,.121),Vector3(.079,.058,.073),.012,BRASS)
	b.line(Vector3(.0,.201,.0),Vector3(.0,.279,.0),.024,B.ALLOY)
	b.bevel(Vector3(.0,.287,.0),Vector3(.115,.041,.074),.019,GOLD,B.CLOTH)
	b.line(Vector3(.0,.287,.0),Vector3(.266,.199,.0),.014,BRASS)
	b.line(Vector3(.256,.204,.0),Vector3(.376,.165,.0),.027,B.RED)
	b.line(Vector3(.0,.116,.12),Vector3(.0,.153,.119),.019,INK)
	b.bake(slider,paint,"Lever")
	var goal:=B.node(part,"Target")
	b.rim(Vector3(.0,.034,.104),Z,.032,.007,B.SEA,B.METAL,16)
	b.rim(Vector3(.0,.034,.104),Z,.041,.004,B.GOLD,B.METAL,16)
	b.bake(goal,paint,"Seal")
	for i in 3:
		var punched:=B.node(part,"Hole"+str(i))
		b.line(Z*.101,Z*.11,.026,INK)
		b.rim(Z*.112,Z,.028,.004,B.BRASS,B.SOLID,12)
		b.bake(punched,paint,"Snip")


func _basket(b:B,part:Node3D)->void:
	# An upturned conductor's cap becomes a springy rescue net.
	b.ball(.0,-.033,.0,.172,.097,.136,B.DENIM,B.CLOTH,12)
	b.rod(Vector3(.0,-.031,.0),Vector3(.0,.028,.0),.156,B.BLUE,B.CLOTH,14,.184)
	b.line(Vector3(.0,.028,.0),Vector3(.0,.031,.0),.176,B.INK)
	b.rim(Vector3(.0,.029,.0),U,.181,.014,GOLD,B.METAL,20)
	b.ball(.0,-.036,.156,.122,.021,.086,B.DEPTH)
	b.daisy(Vector3(.0,-.026,.177),.042,B.CREAM)
	for sign_side:float in [-1.,1.]:
		var end:=Vector3(.155,-.023,sign_side*.195)
		b.line(Vector3(.047,-.013,sign_side*.159),end,.011,BRASS)
		b.line(end-X*.028,end+X*.04,.022,B.RUSSET)
	b.bake(part,paint,"Cap")
	for i in 3:
		var stuff:=B.node(part,"Drop"+str(i))
		match i:
			0:
				b.rod(-U*.017,U*.022,.071,B.GOLD,B.METAL,12)
				b.line(U*.022,U*.029,.057,B.CREAM)
				b.ball(.0,.0,.086,.022,.023,.027,BRASS)
				b.beam(Vector3(.0,.029,.0),Vector3(.032,.029,.01),.009,B.INK)
				b.beam(Vector3(.0,.029,.0),Vector3(-.006,.029,.043),.01,B.RED)
			1:
				for s:float in [-1.,1.]:
					b.ball(.052*s,.0,.0,.059,.046,.037,B.RED,B.CLOTH,10)
					b.ball(.069*s,.023,.029,.011,.011,.011,B.PINK)
				b.ball(.0,.0,.0,.029,.031,.031,B.BRASS)
			_:
				_page(b)
		b.bake(stuff,paint,"Treasure")


func _page(b:B)->void:
	b.bevel(Vector3(.0,.0,.0),Vector3(.197,.164,.012),.005,B.CREAM)
	b.piece(-.084,.0,.007,.024,.164,.01,B.DENIM)
	b.piece(.0,.06,.009,.107,.01,.005,B.RED)
	for j in 4:
		b.piece(.005,.029-j*.021,.009,.152,.004,.003,B.RUSSET)
	for j in 3:
		var u:=Vector3(-.04+.046*j,-.032+.011*j,.015)
		b.ball(u.x,u.y,u.z,.016,.011,.007,INK)
		b.line(u+X*.012,u+X*.012+U*.039,.004,INK)


func _accordion(b:B,part:Node3D)->void:
	var hood:=B.node(part,"Bellows")
	for j in 13:
		var x:=(j-6)*.024
		var outer:bool=j%2==0
		var tint:Color=B.MULBERRY if outer else B.RED
		b.bevel(Vector3(x,.0,.0),Vector3(.028,.234 if outer else .208,.198 if outer else .175),.012,tint,B.CLOTH)
		if outer:
			b.piece(x,.0,.099,.005,.214,.006,GOLD)
	b.bake(hood,paint,"Pleats")
	for s:int in [-1,1]:
		var housing:=B.node(part,"Left" if s<0 else "Right")
		b.bevel(Vector3(.0,.0,.0),Vector3(.174,.308,.231),.029,B.SEA if s<0 else B.MULBERRY,B.METAL)
		b.bevel(Vector3(.0,.0,.109),Vector3(.139,.262,.029),.014,B.DEPTH,B.METAL)
		b.line(Vector3(.119*s,.0,-.153),Vector3(.119*s,.0,.143),.023,B.DEPTH)
		for sign_side:float in [-1.,1.]:
			b.line(Vector3(.077*s,.0,.119*sign_side),Vector3(.119*s,.0,.137*sign_side),.016,BRASS)
		if s<0:
			for j in 4:
				for k in 3:
					var at:=Vector3((k-1)*.033,(j-1.5)*.054,.123)
					b.line(at,at+Z*.016,.013,B.MILK if k!=1 else B.GOLD)
		else:
			for j in 9:
				b.piece(.003,(j-4)*.027,.136,.107,.025,.019,MILK)
				if j in [0,1,3,4,5,7]:
					b.piece(-.016,(j-3.5)*.027,.149,.062,.016,.019,B.INK)
		b.bake(housing,paint,"Reeds")
	for note in 3:
		var key:=B.node(part,"Key"+str(note))
		b.rod(Z*-.016,Z*.027,.0465,B.INK,B.METAL,12)
		b.rod(Z*.027,Z*.038,.038,[B.TANGERINE,B.GOLD,B.FOAM][note],B.METAL,12)
		b.ball(.0,.0,.038,.013,.013,.01,MILK)
		b.bake(key,paint,"Tone")


func _film(b:B)->void:
	# A festival film roll, with a folded leader and perforated edges.
	b.rod(-U*.069,U*.069,.057,B.GOLD,B.METAL,12)
	for s:float in [-1.,1.]:
		b.rod(U*.065*s,U*.078*s,.064,B.INK,B.METAL,12)
		b.rod(U*.078*s,U*.093*s,.029,B.ALLOY,B.METAL,12)
	b.piece(-.009,.0,.055,.048,.042,.013,B.RED)
	b.piece(.087,.0,-.044,.142,.112,.008,B.MULBERRY)
	for j in 3:
		var x:=.053+j*.04
		b.piece(x,.0,-.036,.034,.064,.006,B.RED)
		for k in 2:
			for sign_side:float in [-1.,1.]:
				b.piece(x-.011+k*.021,.044*sign_side,-.037,.012,.009,.009,B.CREAM)
	b.daisy(Vector3(.0,.0,.062),.018,B.MILK)


func _camera(b:B)->void:
	b.bevel(Vector3.ZERO,Vector3(.311,.192,.126),.026,B.DEPTH)
	b.bevel(Vector3(.0,.081,.0),Vector3(.306,.049,.132),.02,MILK)
	b.bevel(Vector3(.057,.117,.0),Vector3(.085,.049,.078),.017,B.DEPTH)
	b.rod(Vector3(-.109,.095,.0),Vector3(-.109,.127,.0),.024,B.RED,B.METAL,12)
	b.rod(Z*.05,Z*.086,.089,B.ALLOY,B.METAL,16)
	b.rod(Z*.086,Z*.114,.076,INK,B.METAL,16)
	b.rod(Z*.114,Z*.126,.051,B.BLUE,B.METAL,16)
	b.ball(-.017,.025,.129,.013,.009,.004,MILK)
	b.piece(.061,.096,.069,.034,.029,.012,B.INK)
	b.piece(.0,-.064,-.066,.22,.015,.016,INK)
	b.bevel(Vector3(.0,.017,-.069),Vector3(.24,.104,.019),.009,B.ALLOY)
	b.piece(.0,.017,-.082,.189,.084,.025,B.BLUE)


func _snapshot(b:B,part:Node3D)->void:
	b.bevel(Vector3.ZERO,Vector3(.254,.232,.012),.005,MILK)
	b.piece(.0,-.083,.009,.095,.009,.004,B.INK)
	b.bake(part,paint,"PrintBorder")
	var illustration:=B.node(part,"Illustration")
	b.piece(.0,.019,.007,.21,.162,.005,B.BLUE)
	b.piece(.0,-.04,.011,.212,.059,.006,B.SPRING)
	b.ball(-.076,.07,.015,.016,.016,.011,B.GOLD)
	b.piece(.0,.003,.014,.109,.091,.007,B.CREAM)
	b.piece(.0,-.036,.021,.037,.049,.006,B.RED)
	for s:float in [-1.,1.]:
		b.line(Vector3(.0,.089,.011),Vector3(s*.066,.052,.011),.008,B.SEA)
	b.line(Vector3(.0,.021,.019),Vector3(.0,.021,.026),.019,B.DEPTH)
	b.line(Vector3(.0,.021,.026),Vector3(.0,.021,.032),.014,B.GOLD)
	b.bake(illustration,paint,"Clock")


func _arcade(b:B,part:Node3D)->void:
	b.bevel(Vector3(.0,-.032,.0),Vector3(.809,.076,.27),.032,INK)
	b.bevel(Vector3(.0,.013,.0),Vector3(.778,.014,.241),.006,B.FOAM)
	for i in 9:
		b.ball((i-4)*.078,-.023,.131,.013,.013,.009,B.GOLD if i%2 else MILK,B.BULB)
	for s:float in [-1.,1.]:
		b.line(Vector3(s*.366,.0,-.178),Vector3(s*.366,.0,.178),.024,BRASS)
		b.bevel(Vector3(s*.361,.054,.0),Vector3(.077,.087,.212),.027,B.RED)
		b.ball(s*.361,.111,.0,.043,.044,.041,B.GOLD)
	b.bake(part,paint,"Booth")
	var frame:=B.node(part,"Hoop")
	b.line(Vector3(.0,.0,-.121),Vector3(.0,.169,-.121),.013,B.GOLD)
	b.rim(Vector3(.0,.201,-.118),Z,.157,.018,B.FOAM,B.BULB,20)
	for i in 8:
		b.ball(.159*sin(i*PI*.25),.201+.159*cos(i*PI*.25),-.103,.017,.017,.015,MILK,B.BULB)
	b.bake(frame,paint,"HoopLight")
	var amber:=B.node(frame,"Amber")
	b.rim(Vector3(.0,.201,-.117),Z,.186,.012,B.GOLD,B.BULB,24)
	for j in 8:
		b.ball(.196*sin(j*PI*.25),.201+.196*cos(j*PI*.25),-.106,.012,.013,.013,B.GOLD,B.BULB)
	b.bake(amber,paint,"Win")
	var frog:=make(part,"frog")
	frog.name="Hopper"
	var foot:=B.node(part,"Shadow")
	b.dark(Vector3(.0,.021,.0),.234,.153,.72)
	b.shade(foot)


func _frog(b:B,part:Node3D)->void:
	b.bevel(Vector3(.0,.0,.0),Vector3(.214,.142,.085),.035,B.SEA,B.CLOTH)
	b.ball(.0,.0,.031,.095,.063,.027,B.SPRING,B.CLOTH,10)
	for s:float in [-1.,1.]:
		b.ball(.063*s,.071,.011,.043,.047,.034,B.SPRING)
		b.ball(.063*s,.077,.036,.034,.034,.022,MILK)
		b.ball(.063*s,.073,.055,.018,.017,.009,INK)
		b.ball(.063*s,.081,.061,.005,.005,.004,MILK)
		b.ball(.069*s,.004,.057,.018,.009,.006,B.PINK)
		b.ball(.023*s,.089,-.017,.016,.017,.017,B.GOLD,B.METAL)
		b.line(Vector3(.0,.095,-.017),Vector3(.077*s,.083,-.017),.008,BRASS)
	b.ball(.0,-.017,.058,.044,.018,.011,B.MULBERRY)
	b.ball(.0,-.024,.068,.027,.01,.007,B.PINK)
	b.bake(part,paint,"Pocketbook")
	for s:int in [-1,1]:
		var foot:=B.node(part,"Leg"+str(s),Vector3(s*.078,-.045,.0))
		b.ball(s*.017,-.029,.0,.029,.039,.026,B.SPRING)
		b.ball(s*.038,-.053,.02,.041,.016,.041,B.FOAM)
		b.bake(foot,paint,"Foot")


func _pillow(b:B,right:bool)->void:
	var color:=B.TANGERINE if right else B.SEA
	var edge:=B.RED if right else B.DENIM
	b.bevel(Vector3.ZERO,Vector3(.253,.287,.337),.117,color,B.CLOTH)
	b.rim(Vector3(.0,.0,.0),X,.143,.011,edge,B.CLOTH,20)
	for i in 4:
		var y:=.115*(-1. if i%2 else 1.)
		var z:=.139*(-1. if i<2 else 1.)
		b.ball(.0,y,z,.058,.046,.051,edge,B.CLOTH)
		b.ball(.0,y*1.154,z*1.18,.026,.026,.023,B.LEMON,B.CLOTH)
	b.daisy(Vector3(.0,.0,.167),.049,B.CREAM)
	var side:=1. if right else -1.
	b.line(Vector3(.112*side,.0,-.148),Vector3(.112*side,.0,.148),.02,edge,B.CLOTH)


func _wrapper(b:B)->void:
	b.ball(.0,.0,.0,.052,.045,.034,B.PINK)
	for s:float in [-1.,1.]:
		b.rod(X*.041*s,X*.096*s,.014,B.RED,B.CLOTH,8,.049)
	b.ball(.0,.01,.026,.021,.015,.011,B.GOLD)


func _coin(b:B)->void:
	b.rod(Z*-.018,Z*.018,.068,BRASS,B.METAL,16)
	b.rod(Z*.018,Z*.025,.06,B.GOLD,B.METAL,16)
	b.rod(Z*-.023,Z*-.018,.06,B.GOLD,B.METAL,16)
	_star(b,.042,Z*.028)


func _phone(b:B)->void:
	b.bevel(Vector3.ZERO,Vector3(.096,.191,.029),.014,B.INK)
	b.piece(.0,.01,.016,.082,.144,.004,B.ICE)
	b.ball(.0,-.051,.021,.021,.015,.004,B.RED)
	b.piece(.0,.048,.022,.046,.008,.005,B.DEPTH)
	b.piece(.0,.021,.022,.031,.009,.005,B.DEPTH)


func _star(b:B,r:=.071,origin:=Vector3.ZERO)->void:
	for i in 5:
		var u:=Vector3(sin(TAU*i/5.),cos(TAU*i/5.),.0)
		b.rod(origin+u*r*.149,origin+u*r,r*.434,B.GOLD,B.BULB,6,.002)


func _feather(b:B)->void:
	b.oval(Vector3.ZERO,Vector3(.013,.046,.007),MILK,B.CLOTH,8)
	b.line(-U*.054,U*.039,.003,B.LEMON)
