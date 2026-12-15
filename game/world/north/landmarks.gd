extends RefCounted

const Plan := preload("res://world/north/survey.gd")
const Kit := preload("res://world/north/batch.gd")

var ground
var host:Node3D
var finish:ShaderMaterial
var halo:ShaderMaterial
var minute_hands:Array[Node3D] = []
var hour_hands:Array[Node3D] = []
var water := ShaderMaterial.new()


func build(parent:Node3D,regions,records:Array[Dictionary],paint:ShaderMaterial,lights:ShaderMaterial) -> void:
	host = parent
	ground = regions
	finish = paint
	halo = lights
	water.shader = preload("res://world/north/spray.gdshader")
	_clock(records)
	_lookout()
	_lemonade()
	_fountain()
	_terrace()


func set_hour(hour:float) -> void:
	for hand in minute_hands:
		hand.rotation.z = -TAU*fposmod(hour,1.)
	for hand in hour_hands:
		hand.rotation.z = -TAU*fposmod(hour,12.)/12.


func _on(x:float,z:float) -> Vector3:
	return Vector3(x,Plan.walk_height(ground,x,z),z)


func _fountain() -> void:
	var plinth := Kit.new()
	var jet := Kit.new()
	var at := _on(-83.25,-94.73)
	plinth.frame(at)
	jet.frame(at)
	var stone := Color("#f0c190")
	var patina := Color("#1d756d")
	plinth.rod(Vector3.DOWN*.621,Vector3.UP*.132,1.716,stone,Kit.PLASTER,24)
	plinth.rod(Vector3.UP*.123,Vector3.UP*.41,1.551,patina,Kit.METAL,24,1.595)
	plinth.rod(Vector3.UP*.196,Vector3.UP*.239,1.589,Kit.BRASS,Kit.METAL,24)
	plinth.rod(Vector3.UP*.391,Vector3.UP*.593,1.64,stone,Kit.PLASTER,24,1.69,false)
	for i in 24:
		var a := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/24.)
		var c := Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+1)/24.)
		var up := Vector3.UP*.593
		plinth.quad(up+a*1.69,up+c*1.69,up+c*1.391,up+a*1.391,
			Vector3.UP,Kit.PLASTER,Vector2.ONE,Kit.CREAM if i%2 else Kit.BONE)
		plinth.quad(up+a*1.391,up+c*1.391,up*.64+c*1.391,up*.64+a*1.391,
			-a-c,Kit.PLASTER,Vector2.ONE,patina)
	var solid := CollisionShape3D.new()
	var basin := CylinderShape3D.new()
	basin.radius = 1.633
	basin.height = 1.297
	solid.shape = basin
	solid.position = at-Vector3.UP*.046
	plinth.body.add_child(solid)
	jet.rod(Vector3.UP*.435,Vector3.UP*.512,1.405,Color.WHITE,0,24)
	plinth.rod(Vector3.UP*.491,Vector3.UP*.742,.451,Kit.BRASS,Kit.METAL,10,.28)
	plinth.rod(Vector3.UP*.729,Vector3.UP*1.588,.319,patina,Kit.METAL,10,.117)
	plinth.rod(Vector3.UP*.802,Vector3.UP*.886,.356,Kit.BRASS,Kit.METAL,10)
	var crown := Vector3.UP*1.99
	plinth.rod(Vector3.UP*1.423,crown,.153,patina,Kit.METAL,10,.061)
	plinth.oval(crown,Vector3.ONE*.176,Kit.BRASS,Kit.BULB,8)
	for i in 3:
		var yaw := i*TAU/3.+.23
		plinth.frame(at,yaw)
		jet.frame(at,yaw)
		_carp(plinth,jet)
	Kit.haloes(host,plinth.bulbs,1.23,halo)
	plinth.publish(host,"ThreeCarp",finish,127.)
	jet.publish(host,"RunningWater",water,97.,false)


func _carp(b:Kit,jet:Kit) -> void:
	# Each open mouth carries a short parabolic jet to the edge of the bowl.
	var fin := Color("#ad5229")
	var fish := Vector3(.0,1.479,.429)
	b.oval(fish,Vector3(.169,.226,.318),Kit.BRASS,Kit.METAL,10)
	b.oval(fish+Vector3(.0,-.23,-.193),Vector3(.113,.223,.147),Kit.COPPER,Kit.METAL)
	for side:int in [-1,1]:
		var eye := fish+Vector3(.128*side,.066,.165)
		b.oval(eye,Vector3.ONE*.046,Kit.INK,Kit.METAL,6)
		var span := Vector3.RIGHT*side
		var root := fish-Vector3.UP*.051+span*.117
		var end := root+span*.203+Vector3(.0,-.102,-.228)
		b.quad(root,root+Vector3(.0,-.1,-.116),end,root+Vector3(.0,.021,-.068),
			Vector3.UP+span,Kit.METAL,Vector2.ONE,fin)
		var tail := fish+Vector3(.0,-.379,-.229)
		var tip := tail+Vector3(.199*side,-.204,.163)
		b.quad(tail,tail+span*.12,tip,tail+Vector3(.0,-.13,.114),
			Vector3.BACK,Kit.METAL,Vector2.ONE,Kit.BRASS)
	var mouth := fish+Vector3(.0,.077,.305)
	b.rod(mouth-Vector3.BACK*.083,mouth,.071,fin,Kit.METAL,10,.102)
	b.rod(mouth,mouth+Vector3.BACK*.006,.072,Kit.INK,Kit.METAL,8)
	var prev := mouth
	for i in range(1,11):
		var t := i*.1
		var p := mouth.lerp(Vector3(.0,.508,1.199),t)+Vector3.UP*2.877*t*(1.-t)
		jet.rod(prev,p,.038,Color.WHITE,1,6,-1.,false)
		prev = p
	jet.oval(prev,Vector3(.099,.085,.097),Color.WHITE,1,5)


func _clock(records:Array[Dictionary]) -> void:
	var b := Kit.new()
	var p := _on(-86.64,-109.64)-Vector3.BACK*3.04
	records.append({"kind":"building","start":Vector2(p.x-3.04,p.z-3.04),"end":Vector2(p.x+3.04,p.z+3.04)})
	b.frame(p)
	var terra := Color("#d55d32")
	var patina := Color("#16625c")
	b.box(Vector3(0.,5.69,.0),Vector3(6.08,19.38,6.08),Kit.PLASTER,terra,2.,true)
	b.box(Vector3(0.,.14,.0),Vector3(6.19,6.48,6.19),Kit.BRICK,Kit.CREAM)
	for side:int in [-1,1]:
		for hand:int in [-1,1]:
			b.box(Vector3(2.839*hand,6.46,side*2.839),Vector3(.627,17.66,.627),Kit.PLASTER,Kit.BONE)
	for y:float in [3.35,9.59,15.12]:
		b.box(Vector3(.0,y,.0),Vector3(6.551,.282,6.551),Kit.PLASTER,Kit.CREAM)
		b.box(Vector3(.0,y+.17,.0),Vector3(6.739,.079,6.739),Kit.METAL,patina)
	b.box(Vector3(.0,15.447,.0),Vector3(6.904,.21,6.904),Kit.METAL,patina)
	for face in 4:
		var angle := face*PI*.5
		var axis := Basis(Vector3.UP,angle)
		b.frame(p+axis.z*3.058,angle)
		for x:float in [-1.32,.0,1.32]:
			b.panel(x,5.73,.006,1.059,3.042,42,Kit.CREAM,1,.68)
			b.box(Vector3(x,5.665,.091),Vector3(1.16,.147,.22),Kit.PLASTER,Kit.BONE)
		var pivot := Vector3(.0,12.439,.131)
		b.rod(pivot-Vector3.BACK*.127,pivot,2.368,Kit.INK,Kit.METAL,24)
		b.rod(pivot,pivot+Vector3.BACK*.045,2.232,Kit.BRASS,Kit.METAL,24)
		b.rod(pivot+Vector3.BACK*.045,pivot+Vector3.BACK*.069,2.093,Kit.CREAM,Kit.BULB,24)
		for mark in 12:
			var ray := Vector3.UP.rotated(Vector3.BACK,TAU*mark/12.)
			b.beam(pivot+ray*(1.54 if mark%3==0 else 1.73)+Vector3.BACK*.098,
				pivot+ray*1.982+Vector3.BACK*.098,.107,Kit.INK,.074)
		b.rod(pivot+Vector3.BACK*.07,pivot+Vector3.BACK*.246,.19,Kit.SCARLET,Kit.METAL)
		_hands(b.world(pivot)+axis.z*.142,angle)
		if face==0:
			b.panel(.0,-.38,.092,2.36,2.317,Kit.TIMBER,Kit.INK,1)
			b.panel(.0,-.38,.096,2.109,2.257,9,Kit.LAGOON,1)
			b.box(Vector3(.0,4.212,.142),Vector3(5.462,1.049,.23),Kit.METAL,Kit.INK)
			b.word(host,Vector3(.0,4.21,.28),"ЗАРЕЧЬЕ",.751,5.103,Kit.CREAM,.0,125.)
			_portal(b.origin)
	# Octagonal lantern, open colonnade and a green copper spire.
	b.frame(p)
	b.rod(Vector3.UP*15.50,Vector3.UP*16.847,4.06,patina,Kit.METAL,8,2.21)
	b.rod(Vector3.UP*16.72,Vector3.UP*16.978,2.442,Kit.BRASS,Kit.METAL,8)
	b.rod(Vector3.UP*16.96,Vector3.UP*20.28,1.255,Kit.INK,Kit.METAL,8)
	for i in 8:
		var ray := Vector3.BACK.rotated(Vector3.UP,TAU*i/8.)
		var q := Vector3.UP*16.96+ray*1.984
		b.rod(q,q+Vector3.UP*3.27,.201,Kit.CREAM,Kit.PLASTER,6,.163)
		b.rod(q+Vector3.UP*.37,q+Vector3.UP*2.925,.211,Kit.BONE,Kit.PLASTER,6,.145)
		b.oval(q+Vector3.UP*1.479-ray*.594,Vector3(.212,.478,.212),Kit.BRASS,Kit.BULB)
	b.rod(Vector3.UP*20.184,Vector3.UP*20.463,2.541,Kit.BONE,Kit.PLASTER,8)
	b.rod(Vector3.UP*20.46,Vector3.UP*21.7,2.798,patina,Kit.METAL,8,1.565)
	b.rod(Vector3.UP*21.7,Vector3.UP*24.66,1.565,patina,Kit.METAL,8,.575)
	b.rod(Vector3.UP*24.617,Vector3.UP*27.152,.645,Kit.BRASS,Kit.METAL,8,.079)
	b.oval(Vector3.UP*27.183,Vector3.ONE*.323,Kit.BRASS,Kit.BULB,8)
	b.rod(Vector3.UP*27.18,Vector3.UP*29.087,.071,Kit.INK,Kit.METAL,6)
	var tip := Vector3(2.265,28.445,.184)
	for face:int in [-1,1]:
		b.quad(Vector3.UP*28.945,Vector3.UP*27.941,tip,tip,Vector3.BACK*face,Kit.SOLID,Vector2.ONE,Kit.SCARLET)
	Kit.haloes(host,b.bulbs,1.98,halo)
	b.publish(host,"ChimingTower",finish,520.)


func _portal(at:Vector3) -> void:
	var b := Kit.new()
	b.frame(at)
	var center := Vector3(.0,1.901,.203)
	var amber := Color("#ffd379")
	var green := Color("#106864")
	b.rod(center-Vector3.BACK*.103,center,.998,Kit.INK,Kit.METAL,20)
	b.rod(center,center+Vector3.BACK*.031,.903,Kit.LAGOON,Kit.METAL,20)
	# The fanlight repeats the sun on the terrace. Cut the stone arch into
	# voussoirs so its reveal reads from both ends of the street.
	for i in 13:
		var start := Vector3.RIGHT.rotated(Vector3.BACK,PI*i/13.+.005)
		var end := Vector3.RIGHT.rotated(Vector3.BACK,PI*(i+1)/13.-.005)
		var key := i==6
		var shade := Kit.CREAM if i%2 else Kit.BONE
		var inside := .902 if key else .984
		var outside := 1.355 if key else 1.227
		var front := center+Vector3.BACK*(.218 if key else .147)
		b.quad(front+start*inside,front+end*inside,front+end*outside,front+start*outside,
			Vector3.BACK,Kit.PLASTER,Vector2.ONE,shade)
		for radius:float in [inside,outside]:
			var a := front+start*radius
			var c := front+end*radius
			b.quad(a,c,c-Vector3.BACK*.355,a-Vector3.BACK*.355,
				(start+end)*(-1. if radius==inside else 1.),Kit.PLASTER,Vector2.ONE,shade.darkened(.117))
		if i%2==0:
			var ray := (start+end).normalized()
			var base := center+Vector3.BACK*.052
			b.beam(base,base+ray*.956,.044,Kit.BRASS)
	b.rod(center+Vector3.BACK*.032,center+Vector3.BACK*.122,.313,amber,Kit.BULB,16)
	b.box(Vector3(.0,.865,.203),Vector3(2.007,2.108,.192),Kit.TIMBER,Kit.INK)
	b.box(Vector3(.0,1.901,.348),Vector3(2.114,.103,.158),Kit.METAL,Kit.BRASS)
	b.box(Vector3(.0,.006,.477),Vector3(2.491,.133,.898),Kit.PLASTER,Kit.BONE)
	for s:int in [-1,1]:
		var x := s*.492
		b.box(Vector3(s*1.11,.877,.226),Vector3(.266,2.093,.241),Kit.PLASTER,Kit.BONE)
		b.box(Vector3(s*1.11,1.87,.238),Vector3(.394,.212,.359),Kit.PLASTER,Kit.CREAM)
		b.box(Vector3(s*1.11,.188,.241),Vector3(.379,.487,.358),Kit.PLASTER,Kit.CREAM)
		b.box(Vector3(x,.925,.315),Vector3(.927,1.794,.063),Kit.TIMBER,green)
		for y:float in [.516,1.368]:
			b.panel(x,y-.371,.353,.718,.737,Kit.METAL,Kit.BRASS,1)
			b.panel(x,y-.343,.369,.669,.683,Kit.TIMBER,Kit.LAGOON,1)
			b.panel(x,y-.29,.374,.536,.573,Kit.TIMBER,green,1)
		b.beam(Vector3(s*.148,.742,.454),Vector3(s*.148,1.144,.454),.065,Kit.BRASS)
		for y:float in [.742,1.144]:
			b.rod(Vector3(s*.148,y,.342),Vector3(s*.148,y,.48),.066,Kit.BRASS,Kit.METAL,8)
		var lamp := Vector3(s*1.856,2.113,.428)
		b.box(lamp+Vector3.FORWARD*.322,Vector3(.268,.583,.142),Kit.METAL,Kit.INK)
		b.beam(lamp+Vector3(-.0,-.219,-.298),lamp-Vector3.UP*.219,.088,Kit.BRASS)
		b.rod(lamp-Vector3.UP*.298,lamp-Vector3.UP*.182,.081,Kit.INK,Kit.METAL,6,.191)
		b.rod(lamp-Vector3.UP*.184,lamp+Vector3.UP*.199,.144,amber,Kit.BULB,6,.211)
		b.rod(lamp+Vector3.UP*.188,lamp+Vector3.UP*.352,.263,Kit.INK,Kit.METAL,6,.044)
		b.bulbs.append(b.world(lamp))
		b.box(Vector3(.0,4.212+s*.492,.269),Vector3(5.447,.051,.033),Kit.METAL,Kit.BRASS)
	Kit.haloes(host,b.bulbs,1.59,halo)
	b.publish(host,"ClockmakersDoor",finish,111.)


func _hands(at:Vector3,angle:float) -> void:
	var face := Node3D.new()
	face.transform = Transform3D(Basis(Vector3.UP,angle),at)
	host.add_child(face)
	for minute:int in [0,1]:
		var hand := Node3D.new()
		face.add_child(hand)
		if minute:
			minute_hands.append(hand)
		else:
			hour_hands.append(hand)
		var b := Kit.new()
		var height := 1.58 if minute else 1.12
		b.box(Vector3(.0,height*.5-.088,.047*minute),Vector3(.116 if minute else .169,height+.171,.046),Kit.SOLID,Kit.INK)
		b.publish(hand,"Hand",finish,228.,false)


func _lookout() -> void:
	var b := Kit.new()
	var prev:Vector3
	for j in 22:
		var at := _on(-116.+2.*j,-89.192)
		b.box(at+Vector3.DOWN*.965,Vector3(.423,3.995,.446),Kit.PLASTER,Kit.BONE)
		b.box(at+Vector3.UP*1.045,Vector3(.528,.115,.52),Kit.PLASTER,Kit.CREAM)
		if j>0:
			b.beam(prev+Vector3.UP*.961,at+Vector3.UP*.961,.107,Kit.LAGOON)
			b.beam(prev+Vector3.UP*.231,at+Vector3.UP*.231,.111,Kit.INK)
			for k in 5:
				var base := prev.lerp(at,(k+.5)*.2)
				b.beam(base+Vector3.UP*.205,base+Vector3.UP*.935,.055,Kit.INK)
			b.barrier(prev,at,1.007,.16)
		prev = at
	for x:float in [-109.8,-103.8,-95.2,-88.6,-83.1]:
		var p := _on(x,-91.38)
		b.bench(p,2.14)
	# The twin optical tubes face out over the town and share a cast base.
	var scope := _on(-99.83,-91.3)
	b.frame(scope,.492)
	b.rod(Vector3.DOWN*.08,Vector3.UP*.111,.396,Kit.INK,Kit.METAL,12,.291)
	b.rod(Vector3.UP*.105,Vector3.UP*1.253,.138,Kit.LAGOON,Kit.METAL,12,.082)
	b.rod(Vector3.UP*1.176,Vector3.UP*1.35,.151,Kit.BRASS,Kit.METAL,12,.18)
	b.rod(Vector3(-.296,1.411,.0),Vector3(.296,1.411,.0),.093,Kit.BRASS,Kit.METAL,10)
	for hand:int in [-1,1]:
		var eye := Vector3(.091*hand,1.53,-.281)
		var glass := Vector3(.153*hand,1.417,.334)
		b.rod(eye,glass,.071,Kit.LAGOON,Kit.METAL,12,.145)
		b.rod(eye-Vector3.BACK*.069,eye,.063,Kit.INK,Kit.METAL,12)
		b.rod(eye-Vector3.BACK*.076,eye-Vector3.BACK*.069,.047,Kit.BLUE,Kit.METAL,10)
		b.rod(eye-Vector3.BACK*.078+Vector3(.01,.016,.0),eye-Vector3.BACK*.077+Vector3(.01,.016,.0),
			.012,Kit.CREAM,Kit.BULB,6)
		b.rod(eye.lerp(glass,.348),eye.lerp(glass,.429),.107,Kit.BRASS,Kit.METAL,12,.114)
		b.rod(glass,glass+Vector3.BACK*.064,.156,Kit.BRASS,Kit.METAL,12)
		b.rod(glass+Vector3.BACK*.06,glass+Vector3.BACK*.07,.139,Kit.INK,Kit.METAL,12)
		var grip := Vector3(.292*hand,1.411,.0)
		b.rod(grip-Vector3.UP*.076,grip+Vector3.UP*.076,.038,Kit.INK,Kit.METAL,8)
		b.rod(grip+Vector3.DOWN*.086,grip-Vector3(.0,.237,.057),.038,Kit.BRONZE,Kit.TIMBER,8,.053)
	for y:float in [.135,.894,1.118]:
		b.rod(Vector3.UP*y,Vector3.UP*(y+.031),.149-.044*y,Kit.BRASS,Kit.METAL,10)
	b.collider(Vector3.UP*.793,Vector3(.496,1.59,.513))
	b.frame(Vector3.ZERO)
	b.publish(host,"Panorama",finish,242.)


func _terrace() -> void:
	var b := Kit.new()
	for table:int in 2:
		var p := _on(-107.78+table*4.081,-94.864-table*.231)
		var shade := Kit.SCARLET if table==0 else Kit.LAGOON
		b.frame(p)
		b.rod(Vector3.DOWN*.086,Vector3.UP*.095,.338,Kit.INK,Kit.METAL,10,.143)
		b.rod(Vector3.UP*.084,Vector3.UP*2.771,.067,Kit.BRONZE,Kit.TIMBER,8,.038)
		b.rod(Vector3.UP*.711,Vector3.UP*.783,.548,shade,Kit.METAL,16)
		b.rod(Vector3.UP*.773,Vector3.UP*.799,.534,Kit.CREAM,Kit.PLASTER,16)
		b.collider(Vector3.UP*.457,Vector3(.915,.914,.916))
		_parasol(b,shade)
		for hand:int in [-1,1]:
			var pos := Vector3(.319*hand,.799,-.142*hand)
			b.rod(pos,pos+Vector3.UP*.023,.143,Kit.BRASS,Kit.METAL,8)
			b.rod(pos+Vector3.UP*.024,pos+Vector3.UP*.248,.066,shade,Kit.METAL,8,.089)
			b.rod(pos+Vector3.UP*.161,pos+Vector3.UP*.212,.089,Kit.CREAM,Kit.METAL,8)
			b.beam(pos+Vector3.UP*.24,pos+Vector3(.062,.383,.0),.014,Kit.SCARLET)
		for hand:int in [-1,1]:
			var angle := (1.368 if table==0 else .943)+(.0 if hand>0 else PI)
			var loc := p-Vector3.BACK.rotated(Vector3.UP,angle)*.954
			b.frame(_on(loc.x,loc.z),angle)
			_chair(b,shade)
	b.publish(host,"SunTerrace",finish,112.)


func _parasol(b:Kit,shade:Color) -> void:
	var tip := Vector3.UP*2.769
	var edge := Vector3.UP*2.269
	b.rod(tip-Vector3.UP*.072,tip+Vector3.UP*.093,.095,Kit.BRASS,Kit.METAL,8,.037)
	for i in 14:
		var a := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/14.)
		var c := Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+1)/14.)
		var tint := shade if i%2==0 else Kit.CREAM
		var mid := tip-Vector3.UP*.151
		var left := edge+a*1.526
		var right := edge+c*1.526
		var out := (a+c).normalized()
		var flap := (left+right)*.5-Vector3.UP*.217
		for s:int in [-1,1]:
			var color := tint if s==1 else tint.darkened(.264)
			b.quad(tip,mid+a*.827,mid+c*.827,tip,(Vector3.UP+out*.184)*s,Kit.SOLID,Vector2.ONE,color)
			b.quad(mid+a*.827,left,right,mid+c*.827,(Vector3.UP+out*.447)*s,Kit.SOLID,Vector2.ONE,color)
			b.quad(left,right,flap,flap,out*s,Kit.SOLID,Vector2.ONE,color)
		if i%2==0:
			b.beam(Vector3.UP*2.069,mid+a*.823,.026,Kit.BRONZE)
			b.beam(mid+a*.823,left,.024,Kit.BRONZE)


func _chair(b:Kit,shade:Color) -> void:
	for side:int in [-1,1]:
		var at := Vector3.RIGHT*.214*side
		b.beam(at+Vector3(.0,-.024,.209),at+Vector3(.0,.463,-.218),.046,Kit.INK)
		b.beam(at+Vector3(.0,-.024,-.201),at+Vector3(.0,.463,.217),.046,Kit.INK)
		b.beam(at+Vector3(.0,.415,-.182),at+Vector3(.0,.913,-.326),.056,Kit.INK)
	for j in 3:
		b.box(Vector3(.0,.466,.142*(j-1)),Vector3(.503,.058,.121),Kit.TIMBER,Kit.COPPER)
	for j in 2:
		b.box(Vector3(.0,.691+.142*j,-.273-.041*j),Vector3(.505,.118,.058),Kit.TIMBER,shade)
	b.collider(Vector3(.0,.43,-.034),Vector3(.472,.864,.501))


func _lemonade() -> void:
	var b := Kit.new()
	var at := _on(-134.,-108.55)
	b.frame(at)
	b.box(Vector3(.0,.179,.0),Vector3(2.57,1.647,.656),Kit.TIMBER,Kit.LAGOON,2.,true)
	b.box(Vector3(.0,1.025,.0),Vector3(2.679,.117,.78),Kit.TIMBER,Kit.BONE)
	b.box(Vector3(.0,.655,.348),Vector3(2.324,.426,.051),Kit.METAL,Kit.INK)
	b.word(host,Vector3(.0,.655,.384),"СИРОПЫ  •  СО ЛЬДОМ",.157,2.185)
	for i in 4:
		var q := Vector3(-.73+.32*i,1.088,.0)
		var syrup:Color = [Kit.SCARLET,Kit.BRASS,Kit.CLOVER,Kit.PINK][i]
		b.rod(q,q+Vector3.UP*.353,.109,syrup,Kit.METAL,10)
		b.rod(q+Vector3.UP*.318,q+Vector3.UP*.396,.115,Kit.BRASS,Kit.METAL,10,.096)
		b.rod(q+Vector3.UP*.391,q+Vector3.UP*.519,.023,Kit.INK,Kit.METAL,6)
		b.beam(q+Vector3.UP*.519,q+Vector3(.0,.521,.13),.027,Kit.INK)
		b.rod(q+Vector3.UP*.082,q+Vector3.UP*.123,.111,Kit.CREAM,Kit.SOLID,10)
	for i in 3:
		var q := Vector3(.523+.147*i,1.087,.124)
		b.rod(q,q+Vector3.UP*.214,.053,Kit.CREAM,Kit.SOLID,8,.082)
		b.rod(q+Vector3.UP*.088,q+Vector3.UP*.153,.078,Kit.SCARLET,Kit.SOLID,8)
		b.beam(q+Vector3.UP*.19,q+Vector3(.065,.348,.0),.015,Kit.SCARLET)
	for side:int in [-1,1]:
		var pot := Vector3(2.212*side,.0,-.161)
		_citrus(b,pot,side)
	b.publish(host,"Syrups",finish,78.)


func _citrus(b:Kit,pot:Vector3,side:int) -> void:
	# Scatter individual leaves around eleven branching shoots. Fruit hangs
	# below the outer stems, bright against the shaded shop window.
	b.rod(pot-Vector3.UP*.073,pot+Vector3.UP*.489,.225,Kit.COPPER,Kit.PLASTER,12,.331)
	b.rod(pot+Vector3.UP*.299,pot+Vector3.UP*.377,.308,Kit.LAGOON,Kit.METAL,12,.324)
	b.rod(pot+Vector3.UP*.429,pot+Vector3.UP*.526,.349,Kit.BONE,Kit.PLASTER,12)
	b.rod(pot+Vector3.UP*.516,pot+Vector3.UP*.534,.287,Kit.BRONZE,Kit.TIMBER,12)
	b.rod(pot+Vector3.UP*.503,pot+Vector3.UP*1.469,.046,Kit.BRONZE,Kit.TIMBER,7,.016)
	b.collider(pot+Vector3.UP*.582,Vector3(.555,1.19,.535))
	for i in 11:
		var dir := Vector3.BACK.rotated(Vector3.UP,i*2.4+side*.274)
		var back := pot+Vector3.UP*(.767+i*.061)
		var joint := back+Vector3.UP*.185+dir*.137
		var tip := back+Vector3.UP*(.262+.141*absf(sin(i*1.39)))+dir*(.343 if i<8 else .14)
		b.rod(back,joint,.023,Kit.BRONZE,Kit.TIMBER,5,.015,false)
		b.rod(joint,tip,.016,Kit.BRONZE,Kit.TIMBER,5,.009,false)
		for j in 16:
			var k := (j+i*16)*2.39996+side*.413
			var ray := Vector3.BACK.rotated(Vector3.UP,k)
			var rise := .53-.92*sin(k*2.11)
			var length := .176+.069*sin(k*4.73)
			var stem := joint.lerp(tip,(j+.34)/16.)
			var leaf := stem+length*(ray+Vector3.UP*rise)
			var mid := stem.lerp(leaf,.47)+Vector3.UP*.083
			var wing := Vector3.UP.cross(ray)*(.063+.029*sin(k*1.36))
			wing += Vector3.UP*.037*sin(1.791*k)
			var shade := Color("#45862c").lerp(Color("#b4dc4b"),.46+.43*sin(k*.827))
			var normal := (wing.cross(leaf-stem)).normalized()
			for face:int in [-1,1]:
				b.quad(stem,mid-wing,leaf,mid+wing,normal*face,Kit.FOLIAGE,Vector2.ONE,shade)
		if dir.z>-.48:
			var lemon := tip+dir*.088+Vector3.DOWN*.101
			b.rod(tip,lemon,.009,Kit.BRONZE,Kit.TIMBER,4)
			b.oval(lemon,Vector3(.072,.094,.071),Color("#ffdc27"),Kit.BLOOM,8)
			b._flower(tip+Vector3(.058,.062,.061),.048,.29,Kit.CREAM)
