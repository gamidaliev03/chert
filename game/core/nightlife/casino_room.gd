extends "room.gd"
const Inlay:=preload("inlay.gd")
const House:=Inlay.House
const CENTER:=Vector3(-.416,.0,.0)
const DRUMS:=Vector3(.0,.035,.038)
var dealer:Actor
var other:Actor
var ring:Node3D
var ball:Node3D
var shadow:MeshInstance3D
var marker:Node3D
var drums:Array[Node3D]=[]
var lever:Node3D
var spark:Node3D
var hand:Array[Node3D]=[]
var part:Array[Node3D]=[]
var bank:Array[Node3D]=[]
var chips:Node3D
var _hand_data:Array=[]
var _hint:Label3D
var _label:Label3D
var _settled:=false
var _clock:=.0


func furnish(turn:Turn) -> void:
	var r:=turn as House
	var b:=Inlay.new()
	env.ambient_light_energy=.472
	env.ambient_light_color=Color("#f7d2da")
	sun.light_energy=.583
	sun.rotation_degrees=Vector3(-48.,32.,.0)
	_back(b,r)
	if r.id!="slots":
		_table(b,r)
	match r.id:
		"roulette": _roulette(b,r)
		"poker": _poker(b,r)
		"slots": _machine(b,r)
	b.finish(self,paint)
	light(Vector3(-.12,1.26,.112),Color("#fff4d1"),3.21,.941)
	light(Vector3(1.48,.784,-.962),Color("#ff4884"),2.841,.902)
	if not low:
		light(Vector3(-1.485,.242,-.883),Color("#4de5e1"),2.537,.766)


func _back(b:Inlay,r:House) -> void:
	floorboards(b,-.804,7.6,9.,Deco.PLUM)
	b.box(Vector3(.0,.628,-3.688),Vector3(9.,3.42,.26),Deco.CLOTH,Deco.BURGUNDY)
	for i in 43:
		var x:=(i-21.)*.204
		b.rod(Vector3(x,-.787,-3.551+.031*sin(i*2.6)),Vector3(x,2.26,-3.541),.137,Deco.BURGUNDY.lightened(.027*(i%3)),Deco.CLOTH,10,.113)
	for side:float in [-1.,1.]:
		b.shelf(Vector3(2.88*side,.0,-3.266),1.314,3)
		for j in 4:
			var x:=side*(1.39+j*.146)
			b.box(Vector3(x,.58,-3.312),Vector3(.067,3.1,.088),Deco.METAL,Deco.GOLD)
			b.star(Vector3(x,.445+.18*j,-3.249),.104,Deco.STRAW,4)
		accent(Vector3(1.636*side,1.249,-3.06),.882)
	b.badge(Vector3(.0,.779,-3.314),.72,.087,Deco.PLUM,Deco.CLOTH,52)
	b.rim(Vector3(.0,.779,-3.262),.683,.026,Deco.GOLD,Deco.METAL,true,52)
	b.rim(Vector3(.0,.779,-3.26),.616,.011,Deco.STRAW,Deco.BULB,true,52)
	for i in 12:
		var a:=TAU*i/12.
		b.star(Vector3(.51*cos(a),.779+.51*sin(a),-3.25),.048,Deco.STRAW,4)
	b.bake(self,paint,"PortWine")
	Deco.text(self,Vector3(.0,.784,-3.195),r.book.title.to_upper(),.13,1.147,Deco.STRAW)
	if r.id=="poker":
		other=actor("timur",Vector3(.0,-.787,-1.16),PI,Deco.INDIGO,Deco.DARK,39,true)
		dealer=house_actor(r,Vector3(-1.403,-.799,-1.035),-2.392)
	else:
		var place:=Vector3(-1.304,-.802,-.964) if r.id=="slots" else Vector3(-.119,-.803,-1.43)
		dealer=house_actor(r,place,-2.754 if r.id=="slots" else PI)
		other=actor("timur",Vector3(1.453,-.798,-1.024),2.423,Deco.INDIGO,Deco.DARK,39)
	for guest in [dealer,other]:
		b.box(Vector3(.0,.419,-.107),Vector3(.103,.045,.03),Deco.CLOTH,Deco.STRAW)
		b.disc(Vector3(.0,.421,-.124),.019,.035,Deco.CORAL)
		b.bake(guest._chest,paint,"BowTie")


func _table(b:Inlay,r:House) -> void:
	b.box(Vector3(.0,-.092,.0),Vector3(2.939,.139,1.714),Deco.TIMBER,Deco.WALNUT)
	b.box(Vector3(.0,-.027,.0),Vector3(2.835,.054,1.603),Deco.FELT,Inlay.SUEDE)
	for side:float in [-1.,1.]:
		for x:float in [-1.,1.]:
			b.disc(Vector3(1.15*x,-.444,.57*side),.074,.702,Deco.GOLD,Deco.METAL,16,.085)
		b.box(Vector3(.0,.027,.845*side),Vector3(2.985,.133,.129),Deco.CLOTH,Deco.PLUM)
		b.box(Vector3(.0,.008,.772*side),Vector3(2.895,.019,.014),Deco.METAL,Deco.GOLD)
		b.box(Vector3(1.447*side,.027,.0),Vector3(.117,.133,1.627),Deco.CLOTH,Deco.PLUM)
		b.box(Vector3(1.375*side,.008,.0),Vector3(.027,.021,1.532),Deco.METAL,Deco.GOLD)
		for i in 25:
			b.star(Vector3((i-12)*.114,.094,.841*side),.022,Deco.STRAW,4,false,.0,Deco.METAL)
		b.rim(Vector3(1.165*side,.002,-.509),.081,.011,Deco.GOLD,Deco.METAL,false,18)
		b.glass(Vector3(1.165*side,.004,-.509),Deco.CORAL)
		for i in 5:
			var q:=Vector3((.958+i*.097)*side,.001,.487+.081*sin(i))
			b.chips(q,1+posmod(5+i*8,6),[Deco.IVORY,Deco.CORAL,Deco.BLUE,Deco.INDIGO][i%4])
			Deco.shade(self,q+Vector3(.014,.001,.019),.154,.145)
	if r.id=="poker":
		b.rim(Vector3(.0,.001,.0),.718,.009,Color("#b49b63"),Deco.SOLID,false,60)
		b.rim(Vector3(.0,.001,.0),.737,.003,Color("#b49b63"),Deco.SOLID,false,60)
		b.box(Vector3(.0,-.419,-1.179),Vector3(.498,.156,.477),Deco.TIMBER,Deco.OAK)
		b.box(Vector3(.0,-.069,-1.385),Vector3(.498,.728,.084),Deco.CLOTH,Deco.BURGUNDY)
	b.bake(self,paint,"WageringTable")


func _roulette(b:Inlay,r:House) -> void:
	b.dish(CENTER)
	for side:float in [-1.,1.]:
		var q:=Vector3(.546,.003,side*.488)
		b.box(q,Vector3(.737,.004,.012),Deco.METAL,Deco.GOLD)
		b.star(q+Vector3.RIGHT*.387,.04,Deco.STRAW,4,false,.0,Deco.METAL)
	for i in 3:
		b.chips(Vector3(.334+.108*i,.001,-.581),4+i*2,[Deco.IVORY,Deco.INDIGO,Deco.CORAL][i])
	b.bake(self,paint,"WalnutBowl")
	ring=Deco.item(self,"Rotor",CENTER)
	b.wheel(ring)
	b.bake(ring,paint,"ThirtySeven")
	ball=Deco.item(self,"Ivory")
	b.oval(Vector3.ZERO,Vector3.ONE*.021,Deco.IVORY,Deco.BULB,16)
	b.bake(ball,paint,"Marble")
	shadow=Deco.shade(self,Vector3.ZERO,.064,.064)
	marker=Deco.item(self,"Stake")
	b.chips(Vector3.ZERO,3,Deco.STRAW,.92)
	b.bake(marker,paint,"Jetons")
	_label=Deco.text(self,Vector3(.515,.005,.641),r.book.title.to_upper(),.065,.619,Deco.STRAW,Vector3(-PI*.5,.0,.0))


func _poker(b:Inlay,r:House) -> void:
	for side:float in [-1.,1.]:
		var z:=side*.358
		for i in 2:
			var x:=(i-.5)*.204
			for s:float in [-1.,1.]:
				b.box(Vector3(x+Inlay.CARD.x*.53*s,.001,z),Vector3(.004,.001,Inlay.CARD.y+.024),Deco.SOLID,Color("#947f42"))
				b.box(Vector3(x,.001,z+(Inlay.CARD.y*.5+.012)*s),Vector3(Inlay.CARD.x*1.08,.001,.004),Deco.SOLID,Color("#947f42"))
	var deck:=Vector3(-.767,.021,-.276)
	b.box(deck,Vector3(.178,.043,.268),Deco.SOLID,Deco.IVORY)
	b.box(deck+Vector3.UP*.022,Vector3(.159,.004,.249),Deco.SOLID,Deco.INDIGO)
	for i in 5:
		b.rim(deck+Vector3.UP*.0248,.019+i*.011,.003,Deco.SKY,Deco.SOLID,false,8)
	b.star(deck+Vector3.UP*.0251,.044,Deco.STRAW,8,false)
	for j in 6:
		b.chips(Vector3(.644+j*.095,.0,-.378+.066*sin(j)),3+j,[Deco.CORAL,Deco.GREEN,Deco.INDIGO][j%3])
	b.bake(self,paint,"PaddedRail")
	Deco.text(self,Vector3(.0,.004,-.168),r.book.title.to_upper(),.043,.761,Deco.STRAW,Vector3(-PI*.5,.0,.0))
	_hint=Deco.text(self,Vector3(.0,.004,.005),"ХОЛДЕМ",.128,.934,Deco.IVORY,Vector3(-PI*.5,.0,.0))
	for j in 5:
		var stack:=Deco.item(self,"Pot%d"%j)
		b.chips(Vector3.ZERO,1+j,[Deco.IVORY,Deco.CORAL,Deco.INDIGO][j%3])
		b.bake(stack,paint,"Stack")
		bank.append(stack)
	for i in 9:
		var item:=Deco.item(self,"Card%d"%i)
		hand.append(item)
		var face:=Deco.item(item,"Face")
		part.append(face)
		_hand_data.append(-1)


func _card(b:Inlay,i:int,value:int) -> void:
	if _hand_data[i]==value:
		return
	_hand_data[i]=value
	for prev:Node in part[i].get_children():
		prev.free()
	b.card(part[i],value)
	b.bake(part[i],paint,"Printed")


func _machine(b:Inlay,r:House) -> void:
	# The drum faces are actual facets; the line reads the same stop
	# index as the simulation, including when a result is settled early.
	b.box(Vector3(.0,-.078,-.071),Vector3(1.02,1.441,.482),Deco.TIMBER,Deco.WALNUT)
	b.box(Vector3(.0,-.058,.077),Vector3(.91,1.231,.232),Deco.METAL,Deco.GOLD)
	b.box(Vector3(.0,.016,.166),Vector3(.86,1.122,.083),Deco.METAL,Deco.PLUM)
	for side:float in [-1.,1.]:
		b.box(Vector3(.0,.035+.342*side,.258),Vector3(.796,.267,.142),Deco.METAL,Deco.BURGUNDY)
		b.box(Vector3(.0,.035+.209*side,.283),Vector3(.813,.031,.112),Deco.METAL,Deco.GOLD)
		b.box(Vector3(.368*side,.035,.273),Vector3(.122,.441,.113),Deco.METAL,Deco.BURGUNDY)
		b.box(Vector3(.319*side,.035,.334),Vector3(.023,.436,.018),Deco.METAL,Deco.GOLD)
		b.box(Vector3(.104*side,.035,.308),Vector3(.015,.431,.018),Deco.METAL,Deco.GOLD)
		b.box(Vector3(.438*side,.034,.257),Vector3(.052,.986,.129),Deco.METAL,Deco.GOLD)
		b.disc(Vector3(.488*side,.0,.118),.029,1.33,Deco.GOLD,Deco.METAL,18)
		for i in 13:
			b.badge(Vector3(.392*side,.036+(i-6)*.071,.339),.018,.028,Deco.STRAW if i%2 else Deco.CORAL,Deco.NEON,12)
		b.star(Vector3(.343*side,.036,.353),.031,Deco.STRAW,3,true,PI*.5*side)
	b.box(Vector3(.0,-.477,.302),Vector3(.898,.078,.14),Deco.METAL,Deco.GOLD)
	b.box(Vector3(.0,-.551,.229),Vector3(.688,.079,.177),Deco.CLOTH,Deco.LICORICE)
	b.box(Vector3(.0,-.62,.302),Vector3(.86,.064,.27),Deco.METAL,Deco.WALNUT)
	for i in 9:
		b.chip(Vector3(.061*(i-4),-.58,.37+.041*sin(i*13.)),Deco.GOLD,.74)
	b.badge(Vector3(.0,.603,.071),.316,.226,Deco.GOLD,Deco.METAL,38)
	b.badge(Vector3(.0,.603,.209),.287,.076,Deco.VELVET,Deco.SOLID,36)
	b.rim(Vector3(.0,.603,.249),.248,.011,Deco.STRAW,Deco.BULB,true,42)
	b.frame(Vector3(.0,.69,.264))
	b.rotation=Basis.IDENTITY.scaled(Vector3.ONE*2.75)
	b.symbol(1)
	b.frame(Vector3.ZERO)
	b.box(Vector3(.0,.481,.332),Vector3(.831,.194,.052),Deco.METAL,Deco.GOLD)
	b.box(Vector3(.0,.481,.361),Vector3(.798,.164,.019),Deco.CLOTH,Deco.INDIGO)
	Deco.text(self,Vector3(.0,.493,.38),"ЗОЛОТОЙ КАРАСЬ",.062,.704,Deco.STRAW)
	Deco.text(self,Vector3(.0,.323,.341),r.book.title.to_upper(),.037,.606,Deco.IVORY)
	for i in 4:
		var x:=(i-1.5)*.154
		b.frame(Vector3(x,-.233,.348))
		b.rotation=Basis.IDENTITY.scaled(Vector3.ONE*.55)
		b.symbol(i)
		b.frame(Vector3.ZERO)
		Deco.text(self,Vector3(x,-.336,.372),"×%d"%House.AWARDS[i],.051,.126,Deco.STRAW)
	b.bake(self,paint,"Goldfish")
	lever=Deco.item(self,"Handle",Vector3(.498,-.213,.041))
	b.rod(Vector3.ZERO,Vector3(.107,.0,.0),.068,Deco.GOLD,Deco.METAL,16)
	b.rod(Vector3(.095,.0,.0),Vector3(.15,.462,.0),.022,Deco.GOLD,Deco.METAL,12)
	b.oval(Vector3(.15,.475,.0),Vector3.ONE*.079,Deco.CORAL,Deco.GLAZE,16)
	b.bake(lever,paint,"Pull")
	for i in 3:
		var drum:=Deco.item(self,"Stop%d"%i,DRUMS+Vector3.RIGHT*(i-1)*.209)
		b.drum()
		b.bake(drum,paint,"BrassDrum")
		drums.append(drum)
	spark=Deco.item(self,"Payout")
	for i in 18:
		var angle:=TAU*i/18.
		var p:=Vector3(sin(angle)*.717,.028+cos(angle)*.687,.273)
		b.star(p,.048 if i%2 else .092,Deco.STRAW,4)
	b.bake(spark,paint,"Jackpot")
	Deco.bloom(self,Vector3(.0,.695,.289),1.099,.77,Color(Deco.GOLD,.261))


func animate(turn:Turn,dt:float) -> void:
	var r:=turn as House
	var sway:=.0 if reduced else sin(elapsed*.581)
	other.rotation.y=other.get_meta("heading",PI)+.073*sway
	dealer.rotation.y=dealer.get_meta("heading",PI)-.051*sway
	match r.id:
		"roulette":
			var shot:=r.phase=="play"
			if shot:
				pose(Vector3(-.383,1.799,.964),Vector3(-.418,.026,-.026),38.74)
			else:
				pose(Vector3(-.068,1.724,1.144),Vector3(.0,.023,-.058),41.772)
			ring.rotation.y=r.wheel
			var center:=CENTER+Vector3(sin(r.marble)*r.radius,.049,cos(r.marble)*r.radius)
			ball.position=center+Vector3.UP*(.012+r.elevation)
			shadow.position=center-Vector3.UP*.005
			marker.position=Vector3(-.127,-.007,.483)
			marker.visible=r.phase!="play"
			if r.phase=="result":
				var p:=Vector3(sin(r.marble),.0,cos(r.marble))
				marker.position=CENTER+p*.473+Vector3.UP*.112
		"slots":
			pose(Vector3(.024*sway,.153,2.347),Vector3(.0,.052,.0),45.41)
			for i in 3:
				drums[i].rotation.x=-TAU*float(r.reels[i])/10.
			lever.rotation.x=r.levers*1.665
			spark.visible=r.phase=="result" and r.win
			spark.rotation.z=elapsed*.31 if not reduced else .0
			if spark.visible:
				spark.scale=Vector3.ONE*(1.+(pulse-.5)*.12)
		"poker":
			if r.phase=="ready":
				pose(Vector3(.071,1.08,1.796),Vector3(.0,.134,-.297),43.86)
			else:
				pose(Vector3(.0,1.703,1.21),Vector3(.0,.0,-.006),39.287)
			_move_cards(r,dt)
	var event:=r.book.rounds*9+int(r.phase=="play")+int(r.waiting)
	var position_on_table:=ball.global_position if r.id=="roulette" else to_global(Vector3(.0,.051,-.031))
	dealer.attend(position_on_table,other,event,r.win,reduced,r.book.rng.seed)
	other.attend(position_on_table,dealer,event,not r.win,reduced,r.book.rng.seed)


func _move_cards(r:House,dt:float) -> void:
	var present:=r.phase!="ready" and not r.cards.hand.is_empty()
	_hint.visible=not present
	var b:Inlay
	var shuffled:=r.cards
	if r.phase=="result":
		_clock+=dt
	else:
		_clock=.0
	for i in 9:
		var node:=hand[i]
		var opponent:=i in [2,3]
		var board:=i>=4
		node.visible=present and (not board or i-4<shuffled.shown)
		if not node.visible:
			continue
		var value:int=shuffled.board[i-4] if board else shuffled.other[i-2] if opponent else shuffled.hand[i]
		if _hand_data[i]!=value:
			if not b:
				b=Inlay.new()
			_card(b,i,value)
		var target:=Vector3((i-6)*.204,.007,.0) if board else Vector3((i%2-.5)*.204,.007,-.358 if opponent else .358)
		var show:=(shuffled.street==0 and i<4) or (shuffled.street==1 and i>=4 and i<=6) or (shuffled.street==2 and i==7) or (shuffled.street==3 and i==8)
		var order:=float([0,2,1,3,0,1,2,0,0][i])
		var throw_weight:=smoothstep(.14*order,.48+.15*order,r.dial) if r.mode=="deal" and show else 1.
		var visible_face:=not opponent or shuffled.revealed
		var reveal:=smoothstep(.06,.926,r.dial) if opponent and r.mode=="show" else 1.
		var flip:=(1.-throw_weight if not opponent else 1.-reveal if visible_face else 1.)
		var zfold:=smoothstep(.0,.87,r.dial) if shuffled.folded and i<2 or r.rival_folded and opponent else .0
		if zfold>.0:
			target=target.lerp(Vector3(-.752,.054+i*.007,-.286),zfold)
			flip=maxf(flip,zfold)
		var start:=Vector3(-.756,.049+.003*i,-.285)
		node.position=start.lerp(target,throw_weight)
		node.position.y+=.192*sin(PI*throw_weight)+.144*sin(PI*flip)
		node.rotation=Vector3(.0,(1.-throw_weight)*.657+.025*(i%2-.5),PI*flip)
		if r.phase=="result" and (r.win or r.split) and visible_face and i not in [2,3] and value in shuffled.evaluation.cards:
			node.position.y+=.026*(1.-exp(-_clock*8.))
		node.scale=Vector3.ONE*minf(1.,throw_weight*3.66)
	if b:
		b.finish(self,paint)
	for i in bank.size():
		var pile:=bank[i]
		pile.visible=present and i<mini(5,1+shuffled.street)
		var center:=Vector3(.626+.081*(i%2),.004,.31-.129*i)
		var hand_side:=1. if r.win else -1.
		if r.phase=="result" and not r.split:
			center=center.lerp(Vector3(.376+(i-2)*.074,.002,.479*hand_side),smoothstep(.0,.92,_clock))
		pile.position=center


func effect(kind:String) -> void:
	other.speaking(.834,"kind" if kind=="lost" else "curious")
	dealer.gesture("talk")

