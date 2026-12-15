extends Node3D

## The bus, seats and grips share one local coordinate system. The starboard
## wall comes off like a theatre flat for the overview. In a hand scene both
## windows, the driver's cab and the moving street remain in frame.
const B:=preload("forge.gd")
const Ride:=preload("res://sim/minibus/ride.gd")
const Z:=Vector3.BACK
const UP:=Vector3.UP
const X:=Vector3.RIGHT
const TIRE:=.376
const ASPHALT:=-.657
const WHEEL:=Vector3(-.514,.818,-3.606)
const DRIVER:=Vector3(-.514,.0,-3.214)
const CREAM:=B.CREAM
const GOLD:=B.GOLD
const INK:=B.INK
const ICE:=B.ICE
const SEA:=B.SEA
const RUBBER:=B.RUBBER
var paint:ShaderMaterial
var ceiling:Node3D
var outside:Node3D
var right:Node3D
var door:Node3D
var stairs:Node3D
var aft:Node3D
var steering:Node3D
var axle:Array[Node3D]=[]
var grips:Array[Node3D]=[]
var lamps:Array[Node3D]=[]
var chimes:Node3D
var marker:Node3D
var board:Label3D
var seat_nodes:Array[Node3D]=[]
var seat_top:Array[Vector3]=[]
var _quiet:=false
var _clock:=.0


func build(owner_material:ShaderMaterial,r:Ride)->void:
	name="LastStop"
	paint=owner_material
	_quiet=r.reduced
	ceiling=B.node(self,"Canopy")
	right=B.node(self,"Starboard")
	door=B.node(right,"Fold")
	aft=B.node(self,"Rear")
	outside=B.node(self,"RoadGear")
	_shell(r)
	_driver(r)
	_running_gear()
	_handles()
	_places()
	_details()


func _side_panel(b:B,side:float,x:float,y:float,z:float,w:float,h:float,length:float,color:Color,finish:=B.SOLID)->void:
	if side<.0:
		b.piece(x,y,z,w,h,length,color,finish)
		return
	var front:=z-length*.5
	var rear:=z+length*.5
	b.piece(x,y,(front-3.938)*.5,w,h,-3.938-front,color,finish)
	b.piece(x,y,(rear-2.643)*.5,w,h,rear+2.643,color,finish)


func _shell(r:Ride)->void:
	var b:=B.new()
	# Blue flecked non-slip floor and a ribbed gangway.
	b.piece(.0,-.064,-.52,2.355,.111,7.253,B.STEEL,B.METAL)
	b.piece(.0,-.007,-.52,2.252,.014,7.203,B.DENIM,B.CLOTH)
	for j in 26:
		b.piece(.0,.0001,3.04-j*.27,2.242,.001,.012,B.STEEL)
	b.piece(.0,-.006,-.45,.739,.016,7.,B.DEPTH,B.CLOTH)
	for side:float in [-1.,1.]:
		b.piece(.355*side,.0021,-.45,.017,.001,7.,GOLD)
		for rib in 4:
			b.piece((.064+rib*.067)*side,.0023,-.45,.009,.001,6.96,SEA)
	b.bake(self,paint,"RubberMat")
	# Individual bay shadows are painted under the actual seating pedestals.
	for side:float in [-1.,1.]:
		var panel:Node3D=self if side<0. else right
		_side_panel(b,side,side*B.PORTHOLE,.175,-.54,.105,1.30,7.268,SEA,B.METAL)
		_side_panel(b,side,side*1.115,.39,-.543,.058,.723,7.198,B.ICE)
		_side_panel(b,side,side*1.102,.043,-.51,.10,.086,7.11,B.STEEL)
		_side_panel(b,side,side*1.094,.807,-.551,.15,.086,7.25,B.DEPTH)
		_side_panel(b,side,side*1.093,.85,-.551,.134,.026,7.25,CREAM)
		_side_panel(b,side,side*1.194,.652,-.544,.074,.28,7.233,CREAM)
		_side_panel(b,side,side*1.205,.49,-.544,.065,.037,7.233,GOLD)
		_side_panel(b,side,side*1.212,-.371,-.544,.041,.079,7.233,B.DEPTH)
		b.piece(side*1.157,1.799,-.545,.128,.205,7.242,CREAM)
		b.piece(side*1.218,1.883,-.545,.052,.042,7.24,GOLD)
		b.piece(side*1.082,1.71,-.54,.119,.046,7.23,B.DEPTH)
		for i in 7:
			var z:=B.bay(i-.5)
			if side>.0 and i>=5:
				z=-2.603 if i==5 else -3.965
			b.piece(side*1.165,1.256,z,.127,.936,.104,B.DEPTH)
			b.piece(side*1.105,1.256,z,.068,.903,.042,CREAM)
			b.line(Vector3(side*1.087,1.255,z),Vector3(side*1.066,1.255,z),.011,B.STEEL)
		b.piece(side*1.122,1.565,-.576,.053,.032,7.221,B.DEPTH)
		for i in 5:
			var z:=B.bay(i)
			b.piece(side*1.061,1.58,z+.169,.035,.041,.147,B.STEEL)
			for j in 5:
				var shift:=float(j-2)*.184
				b.ball(side*1.059,1.704,z+shift,.047,.065,.101,GOLD if j%2 else B.BRASS,B.CLOTH,7)
			if side<.0:
				# Small, tied-back curtains leave the whole moving view open.
				for j in 3:
					var a:=Vector3(side*1.064,1.691,z-.463+.038*j)
					var c:=Vector3(side*1.054,1.242,z-.471+.021*j)
					b.rod(a,c,.038,CREAM if j==1 else GOLD,B.CLOTH,7,.022)
					b.rod(c,Vector3(side*1.047,.877,z-.454+.046*j),.021,CREAM if j==1 else GOLD,B.CLOTH,7,.038)
				b.beam(Vector3(side*.999,1.238,z-.501),Vector3(side*.999,1.238,z-.366),.046,B.RED,.023)
		b.bake(panel,paint,"SidePanels",true)
	b.bevel(Vector3(.0,1.985,-.54),Vector3(2.46,.21,7.365),.081,SEA,B.METAL)
	b.bevel(Vector3(.0,1.927,-.54),Vector3(2.473,.101,7.373),.037,CREAM)
	for i in 7:
		b.beam(Vector3(-1.11,1.875,B.bay(i-.5)),Vector3(1.11,1.875,B.bay(i-.5)),.038,ICE,.061)
	for i in 4:
		b.bevel(Vector3(.0,1.86,1.78-i*1.51),Vector3(.29,.046,.75),.021,B.ALLOY,B.METAL)
		b.bevel(Vector3(.0,1.835,1.78-i*1.51),Vector3(.238,.027,.665),.01,B.MILK,B.BULB)
	b.bake(ceiling,paint,"Ribs")
	b.bevel(Vector3(.0,.213,3.033),Vector3(2.406,1.341,.16),.044,SEA,B.METAL)
	b.piece(.0,.496,2.928,2.217,.685,.096,ICE)
	b.piece(.0,.824,2.899,2.282,.075,.148,B.DEPTH)
	for side:float in [-1.,1.]:
		b.piece(side*1.075,1.288,3.029,.23,1.302,.162,CREAM)
		b.piece(side*.973,1.29,3.033,.062,.915,.176,B.DEPTH)
		b.bevel(Vector3(side*.97,.207,3.119),Vector3(.201,.424,.044),.019,B.RED)
		b.piece(side*.969,.337,3.146,.143,.09,.024,GOLD,B.BULB)
		b.piece(side*.937,.306,2.846,.041,.516,.041,B.GOLD,B.METAL)
	b.piece(.0,1.817,3.036,2.314,.281,.131,CREAM)
	b.piece(.0,1.705,2.998,2.141,.064,.147,B.DEPTH)
	b.piece(.0,1.281,3.017,.043,.802,.078,B.DEPTH)
	b.piece(.0,.71,3.12,2.252,.097,.021,CREAM)
	b.bevel(Vector3(.0,-.265,3.143),Vector3(2.39,.18,.16),.056,RUBBER)
	b.bake(aft,paint,"RearDoors")
	B.plate(aft,"Escape","ВЫХОД",Vector3(.0,1.799,2.96),PI,.112,.56,B.DEPTH)
	# The operating door is proud of the side panel and slides on its track.
	stairs=B.node(outside,"Footboard",Vector3(.814,.0,-3.29))
	for j in 2:
		var x:=j*.184
		var y:=-.207-j*.163
		b.bevel(Vector3(x,y,.0),Vector3(.265,.077,1.206),.023,B.RUBBER)
		b.piece(x+.123,y+.032,.0,.033,.029,1.179,GOLD)
		for index in 9:
			b.piece(x,y+.042,(index-4)*.118,.219,.013,.026,B.ALLOY)
		for side:float in [-1.,1.]:
			b.beam(Vector3(x-.268,y+.094,side*.53),Vector3(x+.03,y-.016,side*.53),.049,B.STEEL)
	b.bake(stairs,paint,"Treads",true)
	door.position=Vector3(1.249,.0,-3.29)
	b.bevel(Vector3(.0,.282,.0),Vector3(.057,1.33,1.389),.027,B.DEPTH)
	b.piece(.016,.288,.0,.058,1.254,1.319,SEA)
	b.piece(.048,.637,.0,.008,.288,1.387,CREAM)
	b.piece(.05,.491,.0,.008,.035,1.387,GOLD)
	for s:float in [-1.,1.]:
		b.piece(.0,1.289,s*.659,.042,.867,.077,B.DEPTH)
	b.piece(.0,1.719,.0,.042,.066,1.453,B.DEPTH)
	b.bevel(Vector3(.066,.741,.494),Vector3(.04,.05,.242),.016,RUBBER)
	b.bake(door,paint,"FoldingDoor")
	B.plate(door,"Town",r.party.stop,Vector3(.054,.637,.0),PI*.5,.116,1.18,B.DEPTH)


func _driver(r:Ride)->void:
	var b:=B.new()
	b.bevel(Vector3(.0,.177,-4.137),Vector3(2.438,1.288,.247),.116,SEA,B.METAL)
	b.piece(.0,.718,-4.239,2.28,.141,.061,CREAM)
	b.piece(.0,.631,-4.243,2.276,.029,.059,GOLD)
	for side:float in [-1.,1.]:
		b.bevel(Vector3(side*1.116,1.292,-4.081),Vector3(.19,1.29,.194),.06,CREAM)
		b.piece(side*1.012,1.256,-4.148,.052,.971,.135,B.DEPTH)
		b.bevel(Vector3(.914*side,.245,-4.261),Vector3(.435,.214,.112),.048,B.DEPTH)
		b.bevel(Vector3(.873*side,.257,-4.325),Vector3(.276,.156,.047),.022,B.MILK,B.BULB)
		b.bevel(Vector3(1.051*side,.257,-4.323),Vector3(.067,.146,.05),.018,B.TANGERINE,B.BULB)
		b.line(Vector3(1.143*side,1.239,-4.128),Vector3(1.436*side,1.30,-4.24),.027,INK)
		b.bevel(Vector3(1.426*side,1.31,-4.233),Vector3(.179,.297,.093),.045,INK)
		b.bevel(Vector3(1.415*side,1.309,-4.184),Vector3(.139,.252,.016),.007,B.ALLOY)
		b.line(Vector3(.66*side,.852,-4.215),Vector3(.47*side,.919,-4.217),.013,RUBBER)
		b.beam(Vector3(.243*side,.906,-4.216),Vector3(.813*side,.979,-4.216),.021,RUBBER)
	b.bevel(Vector3(.0,-.247,-4.288),Vector3(2.413,.201,.173),.065,RUBBER)
	b.bevel(Vector3(.0,.161,-4.257),Vector3(1.15,.334,.144),.058,B.CARBON)
	for j in 4:
		b.piece(.0,.051+j*.075,-4.341,1.092,.019,.033,B.ALLOY,B.METAL)
	b.ball(.0,.387,-4.263,.134,.099,.058,GOLD,B.METAL)
	b.piece(.0,-.139,-4.369,.577,.131,.031,B.MILK)
	b.piece(.0,1.847,-4.067,2.131,.297,.211,CREAM)
	b.bevel(Vector3(.0,1.782,-4.195),Vector3(1.815,.296,.087),.037,B.DEPTH)
	b.bevel(Vector3(.0,1.781,-3.92),Vector3(1.842,.288,.059),.025,B.INK)
	b.bevel(Vector3(-.721,1.781,-3.883),Vector3(.294,.222,.039),.019,GOLD)
	b.piece(.0,.822,-4.083,2.151,.072,.213,B.DEPTH)
	
	b.bake(self,paint,"Cab",true)
	B.plate(self,"License","Б "+r.party.line.pad_zeros(3)+" РД",Vector3(.0,-.137,-4.387),PI,.095,.523)
	B.plate(self,"Line",r.party.line,Vector3(-.721,1.783,-3.852),.0,.169,.247)
	board=B.plate(self,"Stop",r.party.stop,Vector3(.14,1.781,-3.884),.0,.161,1.307,B.LEMON)
	B.plate(self,"Destination",r.party.line+"    "+r.party.stop,Vector3(.0,1.785,-4.243),PI,.156,1.695,B.LEMON)
	# Dashboard, speedometer, a thermos and the little red stop bell.
	b.bevel(Vector3(.0,.734,-3.865),Vector3(2.18,.177,.361),.066,B.DEPTH,B.METAL)
	b.bevel(Vector3(-.52,.834,-3.77),Vector3(.56,.17,.153),.069,INK)
	for i in 5:
		b.line(Vector3(-.697+.092*i,.848,-3.726),Vector3(-.697+.092*i,.848,-3.689),.038 if i==2 else .024,ICE)
	for j in 4:
		b.piece(.096+.062*j,.837,-3.766,.037,.033,.042,[B.RED,GOLD,SEA,B.MILK][j])
	b.line(Vector3(.74,.811,-3.858),Vector3(.74,1.055,-3.858),.072,RED_TEAPOT)
	b.line(Vector3(.74,1.033,-3.858),Vector3(.74,1.074,-3.858),.077,B.MILK)
	b.rim(Vector3(.811,.951,-3.858),Z,.067,.013,B.MILK)
	b.line(Vector3(-.514,.621,-3.833),WHEEL,.039,RUBBER)
	b.bevel(Vector3(-.241,1.594,-3.964),Vector3(.419,.112,.035),.017,INK)
	b.piece(-.241,1.594,-3.938,.386,.082,.018,B.ALLOY)
	b.line(Vector3(-.241,1.636,-3.953),Vector3(-.241,1.89,-3.99),.012,INK)
	b.bake(self,paint,"Dash")
	steering=B.node(self,"SteeringWheel",WHEEL)
	steering.rotation.x=-.74
	b.rim(Vector3.ZERO,Z,.217,.019,RUBBER,B.METAL,28)
	b.rod(Vector3(.0,.0,-.019),Vector3(.0,.0,.022),.058,RUBBER,B.METAL,14)
	for i in 3:
		var a:=(i+.5)*TAU/3.
		b.line(Vector3.ZERO,Vector3(.216*sin(a),.216*cos(a),.0),.016,INK)
	b.bake(steering,paint,"Wheel")
	chimes=B.node(self,"Cherries",Vector3(-.267,1.533,-3.931))
	b.line(Vector3.ZERO,Vector3(.0,-.124,.0),.003,B.CREAM)
	b.line(Vector3(.0,-.12,.0),Vector3(-.032,-.19,.0),.004,B.MOSS)
	b.line(Vector3(.0,-.12,.0),Vector3(.042,-.182,.0),.004,B.MOSS)
	b.ball(-.032,-.19,.0,.031,.034,.032,B.RED)
	b.ball(.042,-.182,.0,.032,.034,.031,B.RED)
	b.ball(.027,-.11,.0,.029,.013,.021,B.SPRING)
	b.bake(chimes,paint,"Fruit")


const RED_TEAPOT:=Color("#cc4333")


func _running_gear()->void:
	var b:=B.new()
	b.bevel(Vector3(.0,-.306,-.58),Vector3(2.061,.363,7.091),.12,B.CARBON)
	b.bake(outside,paint,"Chassis",true)
	b.dark(Vector3(.0,ASPHALT+.006,-.61),3.63,9.08,.77)
	b.shade(outside)
	for s:float in [-1.,1.]:
		for bay:float in [-2.119,1.669]:
			var wheel:=B.node(outside,"Tire",Vector3(1.195*s,ASPHALT+TIRE,bay))
			axle.append(wheel)
			b.rod(X*-.116,X*.116,TIRE,RUBBER,B.SOLID,24)
			b.rod(X*-.129,X*.129,TIRE*.674,B.CARBON,B.SOLID,20)
			b.rod(X*-.137,X*.137,TIRE*.573,B.ALLOY,B.METAL,18)
			b.rod(X*-.15,X*.15,.079,B.DEPTH,B.METAL,14)
			for j in 7:
				var pin:=Vector3(.0,.138*cos(j*TAU/7.),.138*sin(j*TAU/7.))
				b.line(pin-X*.147,pin+X*.147,.028,INK)
			b.bake(wheel,paint,"Rim",true)
			b.dark(Vector3(1.19*s,ASPHALT+.004,bay),.611,.682,.73)
			b.shade(outside,"WheelShade")
			b.frame(Vector3(1.253*s,ASPHALT+TIRE,bay))
			for j in 12:
				var a:=PI*j/12.
				var c:=PI*(j+1)/12.
				b.line(Vector3(.0,.419*sin(a),.419*cos(a)),Vector3(.0,.419*sin(c),.419*cos(c)),.044,B.DEPTH)
			b.bake(outside,paint,"Arch")


func _handles()->void:
	var b:=B.new()
	for side:float in [-1.,1.]:
		var piece:=self if side<.0 else right
		b.line(Vector3(side*.574,1.77,2.728),Vector3(side*.574,1.77,-3.118),.019,B.BRASS)
		for slot in 6:
			var z:=B.bay(slot-.5)
			b.line(Vector3(side*.574,1.769,z),Vector3(side*1.164,1.769,z),.014,B.BRASS)
			b.ball(side*.574,1.77,z,.029,.029,.029,INK)
		b.bake(piece,paint,"GrabRail")
		for slot in 5:
			var at:=Vector3(side*.574,1.771,B.bay(slot)-.297)
			var grip:=B.node(piece,"Strap",at)
			grips.append(grip)
			b.bevel(Vector3(.0,-.042,.0),Vector3(.038,.122,.057),.011,INK)
			b.line(Vector3(.0,-.101,.0),Vector3(.0,-.18,.082),.012,GOLD)
			b.line(Vector3(.0,-.101,.0),Vector3(.0,-.18,-.082),.012,GOLD)
			b.line(Vector3(.0,-.18,-.084),Vector3(.0,-.18,.084),.014,GOLD)
			b.bake(grip,paint,"Ring")


func _places()->void:
	var b:=B.new()
	for id in 5:
		for s:float in [-1.,1.]:
			var center:=Vector3(B.X*s,.0,B.bay(id))
			var chair:=B.node(self,"PassengerSeat"+str(id+1) if s<.0 else "FoldingSeat"+str(id+1),center,s*PI*.5)
			seat_nodes.append(chair)
			seat_top.append(center+UP*B.TOP)
			_seat(chair,id,s>.0)
			b.dark(center+UP*.004,.84,.93,.48)
	b.dark(DRIVER+UP*.004,.79,.77,.55)
	b.shade(self,"FloorShade")
	_seat(B.node(self,"DriverSeat",DRIVER),0,false,true)
	# Numbers are fixed enamel tags attached above the actual bench.
	for i in 5:
		var badge:=B.node(self,"Seat"+str(i+1),Vector3(-.766,1.532,B.bay(i)+.316),PI*.5)
		b.line(Vector3(.0,.045,.0),Vector3(.0,.234,.0),.008,B.STEEL)
		b.line(Vector3(.0,.231,.0),Vector3(.0,.231,.201),.009,B.STEEL)
		b.rod(Z*-.014,Z*.014,.103,B.DEPTH,B.METAL,18)
		b.rod(Z*.013,Z*.021,.087,CREAM,B.METAL,18)
		b.bake(badge,paint,"Badge")
		B.plate(badge,"Number",str(i+1),Vector3(.0,.0,.024),.0,.121,.105)
		var lit:=B.node(badge,"Selected")
		lamps.append(lit)
		b.rim(Z*.023,Z,.098,.012,GOLD,B.BULB,16)
		b.bake(lit,paint,"On")


func _seat(chair:Node3D,index:int,fold:bool,driver:=false)->void:
	var b:=B.new()
	var cover:Color=B.DENIM if driver else (SEA if fold else B.CARD[index])
	var trim:=cover.darkened(.38)
	var width:=.626 if not fold else .545
	var back:=.324 if fold else .632
	# Exactly one floor contact, two braces, and a foam pad with a stitched edge.
	b.bevel(Vector3(.0,.044,.0),Vector3(.383,.079,.319),.032,RUBBER)
	b.rod(UP*.068,UP*.291,.068,B.ALLOY,B.METAL,12)
	b.bevel(Vector3(.0,.279,.0),Vector3(width-.082,.067,.398),.021,B.DEPTH)
	b.bevel(Vector3(.0,B.TOP-.052,-.017),Vector3(width,.104,.483),.039,cover,B.CLOTH)
	b.beam(Vector3(-width*.442,B.TOP-.044,-.257),Vector3(width*.442,B.TOP-.044,-.257),.008,CREAM,.012,B.CLOTH)
	b.bevel(Vector3(.0,B.TOP+back*.5,.24),Vector3(width,back,.128),.048,trim,B.CLOTH)
	b.bevel(Vector3(.0,B.TOP+back*.5,.18),Vector3(width-.038,back-.044,.097),.041,cover,B.CLOTH)
	for side:float in [-1.,1.]:
		var x:=side*(width*.5-.062)
		b.stitches(Vector3(x,B.TOP+.067,.131),Vector3(x,B.TOP+back-.063,.131),.009,CREAM,11)
		b.line(Vector3(x,.293,.229),Vector3(x,B.TOP+back-.07,.272),.023,B.ALLOY)
		if fold:
			continue
		b.line(Vector3(x,.432,.263),Vector3(x,1.062,.262),.019,B.ALLOY)
		b.line(Vector3(x,.436,.19),Vector3(x,.532,.19),.018,B.BRASS)
		b.line(Vector3(side*(width*.5+.008),.537,.185),Vector3(side*(width*.5+.008),.537,-.136),.024,B.DEPTH)
	if not fold:
		b.line(Vector3(-width*.41,1.061,.262),Vector3(width*.41,1.061,.262),.023,B.ALLOY)
		b.bevel(Vector3(.0,.979,.147),Vector3(width*.779,.128,.074),.027,CREAM,B.CLOTH)
		b.daisy(Vector3(-width*.275,.996,.102),.037,B.TANGERINE)
	b.bake(chair,paint,"Seat",true)
	b.dark(Vector3(.0,B.TOP+.001,.0),.537,.44,.61)
	b.shade(chair,"Contact")


func _details()->void:
	# Yellow hand call and enamel fare box, next to the seating row.
	var b:=B.new()
	b.frame(Vector3(1.014,.0,.0))
	b.line(Vector3(.0,-.001,-2.72),Vector3(.0,1.873,-2.72),.025,GOLD)
	b.bevel(Vector3(.0,.097,-2.72),Vector3(.138,.198,.177),.025,B.DEPTH)
	b.bevel(Vector3(.0,1.209,-2.704),Vector3(.151,.198,.121),.043,RUBBER)
	b.rod(Vector3(.0,1.21,-2.659),Vector3(.0,1.21,-2.618),.054,B.RED,B.SOLID,14)
	b.bake(self,paint,"Bell")
	marker=B.node(self,"AisleArrow")
	for j in 3:
		var p:=Vector3(-.164+j*.115,.006,.0)
		for side:float in [-1.,1.]:
			b.beam(p,p+Vector3(.074,.0,.094*side),.025,GOLD,.008,B.BULB)
	b.bake(marker,paint,"Arrow")
	# Rails give the photo spot and the sleeper's parcel shelf a real socket.
	var z:=B.bay(2)-.156
	b.bevel(Vector3(-.824,1.658,z),Vector3(.371,.041,.793),.016,B.BRASS)
	for sign_side:float in [-1.,1.]:
		b.line(Vector3(-.708,1.651,z+sign_side*.349),Vector3(-1.117,1.754,z+sign_side*.349),.016,B.BRASS)
	b.bake(self,paint,"HatRack")


func pose(r:Ride,dt:float,odometer:float,steer:float)->void:
	_clock+=dt
	var outer:=r.mode in ["intro","exit","slip"]
	var overview:=r.mode in ["aisle","walk"]
	for id in 5:
		var ahead:=outer or overview or id>=r.selected
		seat_nodes[id*2].visible=ahead
		seat_nodes[id*2+1].visible=ahead
	ceiling.visible=not overview
	right.visible=not overview
	aft.visible=outer or overview or r.bay>1.49
	outside.visible=outer
	for i in lamps.size():
		lamps[i].visible=i==r.selected and overview
	marker.visible=overview
	marker.position.z=B.bay(r.bay)
	for part:Node3D in axle:
		part.rotation.x=-odometer/TIRE
	var t:=r.age/(.438 if r.reduced else 1.)
	var open:=1.-smoothstep(.405,1.274,t) if r.mode=="intro" else .0
	if r.mode=="exit":
		open=smoothstep(.624,1.826,t)
	elif r.mode=="slip":
		open=1.
	door.position=Vector3(1.249+.167*smoothstep(.0,.175,open),.0,-3.29+1.364*smoothstep(.147,.844,open))
	stairs.position.x=.814+.456*smoothstep(.74,1.,open)
	steering.rotation.z=steer
	for i in grips.size():
		var grip:=grips[i]
		grip.rotation.z=(steer*.59+.056*sin(_clock*2.72+i*.67))*(.22 if _quiet else 1.)
		grip.rotation.x=.028*sin(_clock*3.1+i*.773)
	chimes.rotation.z=steer*.78+.049*sin(_clock*4.21)
