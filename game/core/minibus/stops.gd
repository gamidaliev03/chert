extends RefCounted

## Two real kerbs, rather than a destination label over the same background.
## The wooden shelter is behind the rear axle. The folding step has a clear
## landing at the front of the vehicle, next to the town name and route.
const Ride:=preload("res://sim/minibus/ride.gd")
const B:=preload("forge.gd")
const HEIGHT:=.142
const EDGE:=1.602
const YELLOW:=Color("#ffe374")
const X:=Vector3.RIGHT
const U:=Vector3.UP
const Z:=Vector3.BACK
var origin:Node3D
var destination:Node3D
var town:Label3D
var landmark:Label3D
var _detour:=false


func _init(root:Node3D,material:Material,r:Ride)->void:
	origin=B.node(root,"Departure")
	destination=B.node(root,"Arrival")
	_build(origin,material,r.party.origin,r.party.source,r.party.line,false)
	_build(destination,material,r.party.stop,r.party.destination,r.party.line,true)
	destination.hide()


static func _local(id:String)->String:
	for row:Array in Ride.Party.Census.ATLAS:
		if row[0]==id:
			return row[6]
	return "Автостанция"


func _build(root:Node3D,material:Material,nameplate:String,city:String,number:String,arrival:bool)->void:
	var b:=B.new()
	var tint:Color=B.CARD[posmod(city.hash(),B.CARD.size())]
	var deck:=Vector3(3.399,HEIGHT*.5,.741)
	var walk:=Color("#c4a987") if arrival else Color("#b7bab0")
	b.piece(deck.x,deck.y,deck.z,2.*(deck.x-EDGE),HEIGHT,13.219,walk)
	for j in 17:
		var z:=-5.449+j*.771
		b.piece(EDGE+.071,HEIGHT*.51,z,.146,.147,.762,B.MILK if j%2==0 else B.DEPTH)
		b.piece(3.505,HEIGHT+.002,z+.373,3.201,.004,.012,B.STEEL)
		b.piece(EDGE+.274,HEIGHT+.005,z,.159,.008,.752,YELLOW)
		for i in 5:
			b.piece(EDGE+.274,HEIGHT+.011,z+(i-2)*.141,.061,.006,.047,B.BRASS)
	# Facing the arriving vehicle, clear of the door and handrails.
	var anchor:=B.node(root,"Shelter",Vector3(3.271,HEIGHT,3.422))
	b.bake(root,material,"Landing",true)
	for side:float in [-1.,1.]:
		for leg:float in [-1.,1.]:
			var p:=Vector3(side*1.275,.0,.594*leg)
			b.line(p,p+U*2.513,.054,tint)
			b.rod(p,p+U*.151,.084,B.DEPTH,B.METAL,8,.064)
		b.piece(1.272*side,1.047,.0,.051,.074,1.246,tint)
		b.piece(1.272*side,.44,.0,.051,.047,1.246,tint)
		for leg:float in [-1.,1.]:
			b.piece(side*.725,.237,.182+.194*leg,.061,.474,.074,B.DEPTH)
	for i in 5:
		b.piece(.0,.488,.014+i*.084,2.02,.062,.071,B.WOOD,B.TIMBER)
		b.piece(.0,.58+i*.09,.397,2.02,.076,.044,B.WOOD,B.TIMBER)
	for side:float in [-1.,1.]:
		b.piece(side*.725,.695,.419,.061,.527,.041,B.DEPTH)
	for i in 14:
		b.piece((i-6.5)*.174,1.268,.641,.158,1.684,.047,walk if i%2 else B.CREAM)
	b.bevel(U*2.539,Vector3(3.025,.171,1.855),.073,tint,B.METAL)
	b.piece(.0,2.455,-.902,2.914,.042,.062,YELLOW)
	b.bevel(Vector3(.0,2.113,-.704),Vector3(2.685,.639,.13),.039,B.DEPTH,B.METAL)
	b.bevel(Vector3(.0,2.13,-.782),Vector3(2.585,.493,.037),.018,B.CREAM)
	b.bevel(Vector3(-.685,1.462,.553),Vector3(.736,.845,.037),.016,B.MILK)
	b.piece(-.685,1.759,.525,.673,.168,.029,tint)
	for j in 4:
		b.piece(-.69,1.605-j*.117,.519,.562,.036,.029,B.DEPTH)
		b.ball(-.922,1.603-j*.117,.489,.051,.051,.018,B.TANGERINE)
	b.rod(Vector3(.737,1.449,.615),Vector3(.737,1.449,.51),.312,tint,B.METAL,16)
	b.rod(Vector3(.737,1.449,.509),Vector3(.737,1.449,.471),.251,B.MILK,B.METAL,16)
	# A travelling case on the bench, with brass corners and a leather grip.
	b.bevel(Vector3(.332,.789,.135),Vector3(.774,.543,.267),.056,tint,B.METAL)
	for side:float in [-1.,1.]:
		var x:=.332+.221*side
		b.piece(x,.783,.135,.059,.545,.275,B.WOOD)
		b.piece(x,.869,-.012,.079,.081,.039,B.GOLD)
		b.line(Vector3(.332+.104*side,1.039,.135),Vector3(.332+.104*side,1.138,.135),.018,B.DEPTH)
	b.line(Vector3(.228,1.138,.135),Vector3(.436,1.138,.135),.023,B.DEPTH)
	# Pot and pansies sit on the concrete at the edge of the shelter.
	for i in 2:
		var x:=-1.081+i*2.151
		var pot:=Vector3(x,.0,-.876)
		b.rod(pot,pot+U*.382,.13,tint,B.METAL,10,.219)
		b.rod(pot+U*.353,pot+U*.407,.239,B.CREAM,B.METAL,10)
		b.rod(pot+U*.409,pot+U*.415,.208,B.RUSSET,B.SOLID,10)
		for j in 5:
			var leaf:=pot+Vector3(.142*cos(j*2.41),.58+.093*(j%3),.138*sin(j*2.41))
			b.line(pot+U*.387,leaf,.019,B.MOSS)
			b.ball(leaf.x,leaf.y-.095,leaf.z,.109,.102,.113,B.SPRING,B.FOLIAGE)
			b.ball(leaf.x,leaf.y,leaf.z,.077,.079,.083,[B.GOLD,B.RED,B.MILK][j%3],B.BLOOM)
	b.bake(anchor,material,"Bench",true)
	var locality:=B.plate(anchor,"Town",nameplate,Vector3(.0,2.179,-.811),PI,.233,2.414,B.DEPTH)
	var stop:=B.plate(anchor,"Landmark",_local(city),Vector3(.0,1.989,-.811),PI,.117,2.261,B.RUSSET)
	B.plate(anchor,"Number",number,Vector3(.737,1.449,.46),PI,.296,.43,B.DEPTH)
	if arrival:
		town=locality
		landmark=stop


func move(r:Ride,travel:float,speed:float,stopping:bool)->void:
	origin.visible=not stopping and travel<29.5
	origin.position.z=travel
	destination.visible=stopping
	destination.position.z=-speed*speed/(2.*9.418)
	if not _detour and r.outcome in ["reported","jailed"]:
		town.text="Дежурная часть"
		landmark.text="Рейс окончен"
		_detour=true
