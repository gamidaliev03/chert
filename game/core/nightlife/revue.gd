extends "room.gd"
const Reach:=preload("res://characters/street_reach.gd")
const Stage:=preload("marquee.gd")
const Show:=preload("rhythm.gd")
var hero:Actor
var lead:Actor
var trio:Array[Actor]=[]
var spots:Array[MeshInstance3D]=[]
var dj:Actor
var feathers:Node3D
var thermometers:Array[Node3D]=[]
var props:Array[Node3D]=[]
var records:Array[Node3D]=[]
var marque:Label3D
var subtitle:Label3D
var applause:=.0
var bow:=.0
var meter:=.0
var pass_clock:=.028
var pass_phase:=.0
var last_stunt:=-9.
var spin_from:=-8.
var spin_number:=0
var passed_by:Actor
var pass_hand:=-1
var pass_point:=Vector3.ZERO
var _old_line:=""


func furnish(turn:Turn) -> void:
	var r:=turn as Show
	var b:=Stage.new()
	var profile:=r.id
	var dancers:=profile=="club"
	var show:=profile=="cabaret"
	var colors:=[Stage.CYAN,Stage.MAGENTA] if dancers else [Stage.GOLD,Stage.CORAL] if show else [Stage.SKY,Stage.LILAC]
	sun.rotation_degrees=Vector3(-34.,-29.,.0)
	sun.light_energy=.641 if dancers else .76
	env.ambient_light_energy=.49 if dancers else .476
	env.ambient_light_color=Color("#c9c2ee") if dancers else Color("#f5cbed")
	if dancers:
		_discotheque(b,r)
	elif show:
		_theatre(b,r)
	else:
		_harbour(b,r)
	if not r.book.disturbance.started:
		b.ceiling(-2.811 if show else -2.58,Deco.PLUM if show else Deco.INDIGO,Deco.WALNUT if show else Deco.DARK,colors[1],not show)
		var front:=2.291 if dancers else 2.649 if show else 2.506
		for i in 3:
			var edge:=Vector3(.0,-.103-.174*i,front+.389*i)
			b.box(edge-Vector3.BACK*.216,Vector3(9.,.199,.43),Deco.CLOTH,Deco.PLUM if show else Deco.INDIGO)
			b.box(edge+Vector3(.0,.071,.011),Vector3(8.513,.022,.025),Deco.METAL if show else Deco.NEON,colors[i%2])
			for j in range(-7,8):
				b.badge(edge+Vector3(j*.331,-.012,.014),.027,.024,colors[(i+j)%2],Deco.BULB,8)
		b.box(Vector3(.0,-.599,4.391),Vector3(10.,.124,3.227),Deco.CLOTH,Deco.INDIGO)
	b.bake(self,paint,"Showcase")
	for j in 2:
		var s:float=j*2.-1.
		b.frame(Vector3(s*3.068,.0,-.761),-.291*s)
		b.speaker(Vector3.ZERO,1.16,colors[1-j])
		b.frame(Vector3.ZERO)
		b.palms(Vector3(s*3.824,.0,-.868),1.39,Color("#1f8865"))
		b.stage_rail(Vector3(s*3.25,.0,.533),1.79,colors[j])
		b.bake(self,paint,"Amplifier%d"%j)
		var spot:=Deco.bloom(self,Vector3(s*1.765,1.579,-.614),2.296,4.839,Color(colors[j],.437),Vector3(.0,.0,-.49*s),true)
		spots.append(spot)
		light(Vector3(s*1.56,1.861,.441),colors[j],3.748,1.231)
	light(Vector3(.0,1.799,1.625),Deco.IVORY,3.147,.779)
	hand_lights(b,colors)
	_cast(b,r)
	if not r.book.disturbance.started:
		for j in trio.size():
			trio[j].join_show(r,j)
	if show:
		_tricks(b)
	b.finish(self,paint)


func hand_lights(b:Stage,colors:Array) -> void:
	for i in 2:
		var s:=i*2.-1.
		var source:=Vector3(s*2.636,2.796,-1.243)
		b.rod(source,source+Vector3.UP*.88,.037,Deco.DARK,Deco.METAL)
		b.rod(source,source+Vector3(-s*.104,-.168,.08),.14,Deco.DARK,Deco.METAL,14,.206)
		b.badge(source+Vector3(-s*.11,-.164,.167),.152,.049,colors[i],Deco.NEON,14)
		b.bake(self,paint,"Overhead%d"%i)
		Deco.bloom(self,source+Vector3(-s*.106,-.164,.235),1.34,1.27,Color(colors[i],.58))


func _discotheque(b:Stage,r:Show) -> void:
	b.tiles(Stage.HAZE)
	b.box(Vector3(.0,1.582,-2.75),Vector3(10.,4.,.239),Deco.CLOTH,Color("#221736"))
	for i in 41:
		var x:=(i-20)*.211
		var h:=.281+.458*(sin(i*6.995)+1.)+.576*absf(cos(i*3.075))
		b.box(Vector3(x,h*.5,-2.606),Vector3(.132,h,.066),Deco.CLOTH,Stage.HAZE)
		for j in ceili(h/.146):
			var p:=Vector3(x,.153+j*.145,-2.522)
			var color:=Stage.MAGENTA.lerp(Stage.CYAN,(sin(i*.646+1.86)+1.)*.5)
			b.box(p,Vector3(.12,.091,.012),Deco.FLOOR,color.darkened(.06*(j%4)))
	for j in 2:
		var p:=Vector3(.0,.0,-1.994)
		var tone:=Stage.MAGENTA if j==0 else Stage.CYAN
		b.rim(p,2.631-j*.116,.057,tone,Deco.NEON,true,54,PI)
		b.mercury((j*2.-1.)*2.547,-1.499,tone)
		var glow:=Deco.item(self,"Centigrade%d"%j,Vector3((j*2.-1.)*2.547,.51,-1.443))
		b.bake(self,paint,"Equalizer%d"%j)
		b.box(Vector3(.0,.5,.0),Vector3(.112,1.,.034),Deco.BULB,tone)
		b.bake(glow,paint,"Degrees")
		thermometers.append(glow)
		b.box(Vector3(.0,.012,-1.936),Vector3(5.406,.079,.398),Deco.METAL,Deco.INDIGO)
	b.box(Vector3(.0,2.231,-1.857),Vector3(3.848,.756,.127),Deco.CLOTH,Deco.INDIGO)
	b.outline(Vector3(.0,2.231,-1.765),Vector2(3.839,.731),.037,.044,Stage.CYAN,Deco.NEON)
	b.outline(Vector3(.0,2.231,-1.756),Vector2(3.695,.621),.019,.041,Stage.MAGENTA,Deco.NEON)
	var title:=r.book.title.to_upper()
	marque=Deco.text(self,Vector3(.0,2.233,-1.754),title,.418,3.386,Deco.IVORY)
	Deco.bloom(self,Vector3(.0,2.22,-1.719),5.927,1.772,Color(Stage.MAGENTA,.321))
	for side:float in [-1.,1.]:
		var p:=Vector3(side*3.34,2.057,-1.98)
		var orb:=Deco.item(self,"Mirror",p)
		b.rod(p,p+Vector3.UP*1.36,.013,Deco.IVORY,Deco.METAL)
		b.bake(self,paint,"Cove")
		b.ball(.387)
		b.bake(orb,paint,"Facets")
		records.append(orb)
		Deco.bloom(self,p+Vector3.BACK*.129,1.507,1.532,Color(Stage.SKY,.213))
	# A small booth upstage leaves the front pads clear for the player.
	b.box(Vector3(.0,.589,-1.106),Vector3(2.28,1.124,.388),Deco.CLOTH,Deco.INDIGO)
	for j in 2:
		var x:=j*2.-1.
		b.disc(Vector3(.71*x,1.166,-1.112),.178,.033,Deco.DARK,Deco.RECORD)
		b.disc(Vector3(.71*x,1.183,-1.112),.051,.009,Stage.MAGENTA,Deco.METAL)
		b.box(Vector3(.0,.133+.89*j,-.909),Vector3(2.186,.027,.04),Deco.NEON,Stage.CYAN)
	for i in 6:
		b.star(Vector3((i-2.5)*.376,.605,-.902),.148,Stage.MAGENTA if i%2 else Stage.CYAN,4)
	for i in 2:
		var slider:=Vector3(-.699+(1.-i*2.)*.246,1.166,-.967)
		b.box(slider,Vector3(.107,.033,.098),Deco.METAL,Deco.DARK)
		b.box(slider+Vector3.UP*.018,Vector3(.072,.009,.014),Deco.NEON,Stage.CYAN if i else Stage.MAGENTA)
		b.disc(slider+Vector3.UP*.027,.023,.031,Deco.IVORY,Deco.GLAZE,10)


func _theatre(b:Stage,r:Show) -> void:
	floorboards(b,.0,5.3,9.6,Deco.WALNUT)
	b.curtain(Vector3(.0,.0,-2.78),4.2,43)
	b.curtain(Vector3(3.722,.0,-1.161),3.7,7)
	b.curtain(Vector3(-3.722,.0,-1.161),3.7,7)
	for side:float in [-1.,1.]:
		var x:=side*2.622
		b.box(Vector3(x,1.467,-2.239),Vector3(.321,3.15,.166),Deco.CLOTH,Deco.PLUM)
		for i in 13:
			b.badge(Vector3(x,.196+i*.214,-2.103),.065,.051,Deco.IVORY,Deco.NEON,12)
		for j in 3:
			b.box(Vector3(x+(.201+j*.09)*side,1.7,-2.126),Vector3(.049,3.4,.105),Deco.METAL,Deco.GOLD)
	b.disc(Vector3(.0,.011,-.748),2.374,.034,Stage.RED_VELVET,Deco.CLOTH,56)
	for rad in [2.153,2.246]:
		b.rim(Vector3(.0,.033,-.748),rad,.023,Deco.GOLD,Deco.METAL,false,56)
	for i in 25:
		var angle:=PI*(i-12.)/25.
		b.star(Vector3(sin(angle)*2.079,.031,cos(angle)*2.079-.748),.062,Deco.GOLD,4,false)
	b.bake(self,paint,"RedVelvet")
	feathers=Deco.item(self,"Sunburst",Vector3(.0,.067,-1.913))
	b.fan(2.023)
	b.bake(feathers,paint,"Plumes")
	b.box(Vector3(.0,2.39,-2.16),Vector3(3.879,.615,.194),Deco.CLOTH,Deco.PLUM)
	b.outline(Vector3(.0,2.39,-2.056),Vector2(3.871,.62),.048,.043,Deco.GOLD)
	for i in 22:
		b.badge(Vector3((i-10.5)*.169,2.609,-2.031),.019,.026,Deco.STRAW,Deco.NEON,8)
	marque=Deco.text(self,Vector3(.0,2.347,-2.034),r.book.title.to_upper(),.288,3.489,Deco.STRAW)


func _harbour(b:Stage,r:Show) -> void:
	floorboards(b,.0,5.,9.,Deco.PLUM)
	b.skyline()
	for i in 5:
		var x:=(i-2.)*1.839
		b.box(Vector3(x,1.424,-2.49),Vector3(.087,3.422,.093),Deco.METAL,Deco.INDIGO)
		b.box(Vector3(x-.046,1.424,-2.429),Vector3(.012,3.381,.013),Deco.NEON,Stage.CYAN)
	for y in [.661,.855,2.517]:
		b.box(Vector3(.0,y,-2.472),Vector3(9.,.066,.09),Deco.TIMBER,Deco.INDIGO)
	for i in 2:
		var hi:=i*2.-1.
		for j in 4:
			var p:=Vector3(hi*(2.03+j*.149),1.548,-1.834)
			b.rod(p+Vector3.DOWN*1.535,p+Vector3.UP*(.122+.173*j),.041,Stage.CYAN if j%2 else Stage.LILAC,Deco.NEON)
		b.string_lights(Vector3(.0,3.,-1.927),Vector3(hi*4.317,2.916,-1.194),.247,11)
	b.box(Vector3(.0,2.178,-1.881),Vector3(3.894,.777,.152),Deco.CLOTH,Deco.INDIGO)
	b.outline(Vector3(.0,2.178,-1.779),Vector2(3.886,.777),.041,.048,Stage.LILAC,Deco.NEON)
	marque=Deco.text(self,Vector3(.0,2.341,-1.767),r.book.title.to_upper(),.285,3.61,Deco.IVORY)
	subtitle=Deco.text(self,Vector3(.0,2.038,-1.738),"К А Р А О К Е",.132,3.63,Stage.CYAN)
	b.disc(Vector3(.0,.013,-.288),1.81,.024,Deco.INDIGO,Deco.CLOTH,44)
	for j in 2:
		b.rim(Vector3(.0,.029,-.288),1.701+.067*j,.023,Stage.CYAN if j else Stage.MAGENTA,Deco.NEON,false,44)
	for i in 2:
		var p:=Vector3((i*2.-1.)*.661,.029,.572)
		b.disc(p,.179,.019,Deco.DARK,Deco.METAL)
		b.rod(p,p+Vector3.UP*1.266,.016,Deco.GOLD,Deco.METAL,10)
		b.disc(p+Vector3.UP*1.263,.024,.119,Deco.DARK,Deco.METAL)
		b.rod(p+Vector3(.0,1.261,.0),p+Vector3((1.-2.*i)*.022,1.444,-.107),.021,Deco.GOLD,Deco.METAL)
		b.oval(p+Vector3((1.-2.*i)*.022,1.444,-.107),Vector3(.055,.053,.091),Deco.IVORY,Deco.METAL,12)


func _cast(b:Stage,r:Show) -> void:
	var theatre:=r.id=="cabaret"
	var song:=r.id=="karaoke"
	var driver:=r.book.venue=="leisure_brod_shalman"
	var footing:=.026 if song else .029 if theatre else .002
	hero=actor("hero",Vector3(-.629 if song else .0,footing,.229 if song else .178),PI,Deco.CORAL)
	var partner:="driver_kostya" if driver else "lida" if theatre or song else "olya"
	lead=guest_actor(r,0,partner,Vector3(.657 if song else 1.329 if theatre else 1.219,footing,.222 if song else -.209),3.07 if song else 2.93,Stage.MAGENTA if not theatre else Stage.RED_VELVET,Deco.INDIGO,38,false,1.028,Color("#70351f"))
	trio=[hero,lead]
	if song:
		var backing:=guest_actor(r,1,"timur",Vector3(-1.934,.01,-.739),-2.649,Deco.BLUE,Deco.INDIGO,37)
		var other:=house_actor(r,Vector3(1.903,.01,-.729),2.651)
		trio.append(backing)
		trio.append(other)
		for person in [backing,other]:
			b.frame(Vector3(.0,-.244,-.054))
			b.rotation=Basis(Vector3.RIGHT,-.246)
			b.mike()
			b.bake(person._elbows[1],paint,"RadioMic")
			b.frame(Vector3.ZERO)
	elif theatre:
		trio.append(house_actor(r,Vector3(-1.374,footing,-.211),-2.916))
		for i in trio.size():
			var person:=trio[i]
			if i>0:
				b.frame(Vector3(.0,.196,.011))
				b.rotation=Basis(Vector3.FORWARD,.087 if i==1 else -.096)
				b.topper(Stage.RED_VELVET if i==1 else Deco.INDIGO)
				b.bake(person._head,paint,"SilkHat")
				b.frame(Vector3.ZERO)
			var collar:=Vector3(.0,.406,-.126)
			b.box(collar,Vector3(.14,.058,.076),Deco.CLOTH,Deco.STRAW)
			b.oval(collar-Vector3.BACK*.045,Vector3.ONE*.037,Deco.BURGUNDY,Deco.METAL,8)
			b.bake(person._chest,paint,"SilkBow")
	else:
		trio.append(guest_actor(r,1,"lekha",Vector3(-1.259,.0,-.232),-2.96,Deco.STRAW,Deco.INDIGO,34))
		dj=house_actor(r,Vector3(-.702,.002,-1.423),PI)
		b.rod(Vector3(-.158,.054,.02),Vector3(-.158,.209,.02),.062,Deco.DARK)
		for side:float in [-1.,1.]:
			b.oval(Vector3(side*.144,.087,.0),Vector3(.042,.079,.073),Stage.MAGENTA,Deco.GLAZE,10)
		b.rim(Vector3(.0,.104,.0),.167,.029,Deco.DARK,Deco.METAL,true,16,PI)
		b.bake(dj._head,paint,"Phones")
		for i in 2:
			for j in 2:
				var side:=i*2.-1.
				var x:=side*(2.168+j*.394)
				var extra:=guest_actor(r,2+i*2+j,["driver_kostya","zhenya","valentina","mikhail"][i*2+j],Vector3(x,.0,-.861+j*.718),PI+side*.257,[Stage.SKY,Deco.CORAL,Deco.INDIGO,Deco.LAGOON][i*2+j],Deco.DARK,36+j*14,false,.911+j*.058)
				trio.append(extra)
				if low:
					break


func _tricks(b:Stage) -> void:
	for i in 3:
		var prop:=Deco.item(self,["Topper","Baton","Parasol"][i])
		match i:
			0: b.topper(Deco.INDIGO)
			1:
				b.rod(Vector3.DOWN*.468,Vector3.UP*.468,.021,Deco.DARK,Deco.METAL,12)
				for s:float in [-1.,1.]:
					b.disc(Vector3.UP*.416*s,.027,.104,Deco.GOLD,Deco.METAL,10)
					b.oval(Vector3.UP*.477*s,Vector3.ONE*.062,Deco.IVORY,Deco.BULB,12)
			2: b.parasol()
		b.bake(prop,paint,"Flying")
		props.append(prop)


func _artist(person:Actor,i:int,r:Show) -> void:
	var side:=1. if i%2 else -1.
	var front:=i==0
	var song:=r.id=="karaoke"
	var theatre:=r.id=="cabaret"
	var home:Vector3=person.get_meta("home")
	var angle:float=person.get_meta("heading")
	var t:=person.local_beat
	var tempo:=PI*t
	var weight:=person.energy*(.49 if reduced else 1.)
	var sway:=sin(tempo)*person.handed()
	var lift:=absf(sway)
	var roll:=sin(tempo-.384*person.handed())
	var hit:=person.echo
	var lane:=person.echo_lane
	var direct:=1. if lane==3 else -1. if lane==0 else .0
	var breath:=sin(person._elapsed*2.831+.229*i)
	var bend:=hit if lane==1 else .0
	var throw_up:=hit if lane==2 else .0
	var feeling:=person.wobble*person.wobble
	# A small rotation of the shoulders follows a glance. The weight reaches
	# the planted leg before the opposite knee, elbow and wrist follow.
	person.dance(t,person.handed()<.0)
	person._chest.rotation.y+=person.twist
	person._head.rotation.y+=person.gaze*.892
	person._head.rotation.z+=feeling*.192
	if song:
		var singer:=i<2
		var duration:=r.playing-(r.beat_at if front else r.friend_at)
		var phrase:=1.-smoothstep(.0,.966,duration)
		var singing:=front and (phrase>.122 or r.held_lane>=0) or i==1 and r.partner and phrase>.143
		person.position=home+Vector3(.033*sway*weight,.0,.0)
		person.rotation.y=angle+sin(tempo*.491)*.101*weight+person.twist*.497
		person._hips.position.x*=.39
		person._hips.rotation.z*=.272
		person._chest.rotation.z*=.313
		person._chest.rotation.x=-.079-.108*phrase-.15*bow
		person._head.rotation.x=.112*lift+.059*breath+.154*bow
		person._head.rotation.y=.079*sway+.827*person.gaze
		if singing:
			person.speaking(.157,"kind")
		for j in 2:
			var arm:Node3D=person._arms[j]
			if singer:
				arm.rotation.x=.13+.078*breath+.663*phrase+.171*person.lift
				arm.rotation.z=(.192+.543*phrase+.52*person.open_arms)*(j*2.-1.)
				person._elbows[j].rotation.x=.46+.56*lift+.28*person.lift
			elif j==1:
				arm.rotation=Vector3(.82,-.412,.331)
				person._elbows[j].rotation=Vector3(1.399,.171,-.124)
			else:
				arm.rotation.z=lerpf(-.179,-1.318,.5+.5*sin(tempo*.25))
				arm.rotation.x=.249+.241*hit
		if i==1 and r.exchanging:
			person.rotation.y+=.38
	else:
		var active:=r.phase=="play"
		var slide:=.092*sway+.095*hit*direct
		var shoulder:=sin(.5*tempo+.379*person.handed())
		if i>=3:
			slide*=.49
		var center:=Vector3(slide+.019*breath,.0,.039*lift)*weight
		if theatre:
			center.x+=.069*shoulder*side
			center.z+=.087*breath
		elif r.variant==1:
			center.x+=.069*cos(tempo*.5)*weight
		person.position=home+center
		person.rotation.y=angle+weight*(.136*sway+.087*direct*hit)+.473*person.twist
		var spin:=(r.playing-r.trick_at-(.0 if front else .144+.048*i))/1.332
		# Acrobats turn while the prop is airborne, completing the
		# rotation before either arm needs to reach for it.
		if theatre:
			spin=(pass_clock-spin_from)/.596
		var together:=spin_number%2==0 if theatre else r.tricks%2==0
		var spinning:=(active or theatre) and not reduced and spin>=.0 and spin<=1. and (front or i<=2 and together)
		if spinning:
			person.rotation.y+=TAU*smoothstep(.0,1.,spin)*side
		if r.exchanging and not front and not reduced:
			person.rotation.y+=TAU*smoothstep(7.25,9.,r.playing)
			spinning=true
		person._hips.position.x*=weight
		person._hips.position.y-=weight*(.054*bend+.037*feeling)
		person._hips.rotation.y+=.178*person.tap*roll*weight
		person._chest.rotation.z+=weight*(.086*shoulder-.227*hit*direct-.133*feeling)
		person._chest.rotation.x-=weight*(.201*bend-.083*throw_up+.149*feeling)
		person._head.rotation.x+=.106*lift*person.lift+.084*throw_up
		person._head.rotation.y+=.087*breath
		var high_step:=.353 if active and (r.variant==2 or theatre) else .073
		var low_step:=.074+.141*person.lift+.091*hit
		for j in 2:
			var hand:=j*2.-1.
			var arm:Node3D=person._arms[j]
			var accent:=clampf(.436+.38*hand*shoulder+.169*person.open_arms,.0,1.)
			var lead:=1. if lane==2 or hand*direct<.0 else .0
			var sweep:=hit*lead
			var reach:=clampf(weight*(.449*accent+.448*person.open_arms+.167*lift+.834*sweep),.0,1.591)
			arm.rotation.z=hand*(.133+reach)
			arm.rotation.x=.284+weight*(.241*roll+.68*accent+.389*sweep+.26*person.lift)
			arm.rotation.y=hand*(.11+.239*roll*person.tap-.215*person.lift)
			if theatre:
				arm.rotation.z+=hand*(.077+.209*sin(tempo*.25))
				arm.rotation.x+=.161
			var elbow:Node3D=person._elbows[j]
			elbow.rotation.x=clampf(.844+.304*(1.-accent)+.34*person.lift-.457*reach,.287,1.572)
			elbow.rotation.z=-hand*(.271*person.lift+.145*throw_up)
			var lifted:=maxf(.0,-hand*sway)
			var knee:=lifted*(high_step+.347*person.tap+.122*throw_up)
			var flex:=low_step*lift+.316*bend+.107*feeling
			person._legs[j].rotation.x=weight*(.624*flex+knee)
			person._legs[j].rotation.y=hand*(.094+.144*lifted*person.lift)
			person._knees[j].rotation.x=-weight*(1.143*flex+.93*knee)
			person._feet[j].rotation.x=weight*(.519*flex+.173*knee)
		if not spinning:
			_footwork(person,home,angle)
		if theatre and bow>.0:
			person._chest.rotation.x-=.657*bow
			person._head.rotation.x-=.117*bow
	_plant(person,home.y)
	if song and i<2:
		var hand_index:=1 if i==0 else 0
		_grip(person,hand_index,Vector3(-.661 if i==0 else .661,1.146+.023*breath,.572),1.)
	elif not theatre and not reduced and person.applaud>.036 and not front:
		Reach.apply(person,{"weight":person.applaud,"move":"applaud","time":t*.318+person._manner*.127})
	person._sync_pose()


func _footwork(person:Actor,home:Vector3,angle:float) -> void:
	# Shift weight from the foot leaving the floor to its opposite. Anchors
	# are local to each dancer's stance, including angled pairs at the side.
	var left:=person._feet[0].global_position
	var right:=person._feet[1].global_position
	var blend:=smoothstep(-.024,.024,right.y-left.y)
	var contact:=right.lerp(left,blend)-global_position
	var width:=.201*person._model.global_basis.y.length()
	var anchor:=home+Vector3(width*(1.-2.*blend),.0,-.021).rotated(Vector3.UP,angle)
	var move:=(anchor-contact)*Vector3(1.,.0,1.)
	person.position+=move.limit_length(.269)*.958


func _plant(person:Actor,surface:float) -> void:
	# Rotate the free leg with the phrase, but pin the lower of the two
	# physical soles. This compensates for different shoes and body scales.
	var heel:=.082*person._model.global_basis.y.length()
	var left:=person._feet[0].global_position.y
	var right:=person._feet[1].global_position.y
	person.position.y+=surface+global_position.y+heel-minf(left,right)


func lift_bar(t:float,i:int) -> float:
	return sin(PI*t+float(i)*PI)


func _grip(person:Actor,hand_index:int,target:Vector3,weight:float) -> void:
	var side:=hand_index*2.-1.
	var socket:=Vector3(side*.012,-.291,-.037)
	var pole:=person.global_basis*Vector3(side,-1.,.192)
	Reach._aim(person._arms[hand_index],person._elbows[hand_index],socket,to_global(target),pole,weight)
	person._sync_pose()


func _exchange(person:Actor,side:float,switching:float) -> Vector3:
	# A shared mark on stage lets the catcher anticipate the flight.
	# At centre stage a performer passes the prop through both hands.
	var home:Vector3=person.get_meta("home")
	var swap:=smoothstep(.0,.124,switching) if person==hero else 1.
	return home+Vector3(.269*side*swap,1.306+.067*swap,.325+.012*swap)


func _pass(r:Show) -> void:
	for i in props.size():
		props[i].visible=i==r.variant
	var active:=props[r.variant]
	var raw:=fposmod(pass_clock,1.)
	var cycle:=posmod(floori(pass_clock),4)
	var src:Actor=trio[[0,1,0,2][cycle]]
	var dst:Actor=trio[[1,0,2,0][cycle]]
	var side:=signf(dst.position.x-src.position.x)
	var from:=_exchange(src,side,raw)
	var to:=_exchange(dst,-side,1.-raw)
	var engage:=1.-smoothstep(.131,.228,raw)
	var receive:=smoothstep(.772,.869,raw)
	var start:=0 if side>0 else 1
	if engage>.0:
		_grip(src,start,from,engage)
		if src==hero and raw<.083:
			_grip(src,1-start,from,1.-smoothstep(.0,.083,raw))
	if receive>.0:
		_grip(dst,1-start,to,receive)
		if dst==hero and raw>.917:
			_grip(dst,start,to,smoothstep(.917,1.,raw))
	var arc:=clampf((raw-.127)/.746,.0,1.)
	pass_phase=arc
	passed_by=src if arc==.0 else dst if arc==1. else null
	pass_hand=start if arc==.0 else 1-start if arc==1. else -1
	# The parasol has greater drag than the hat or the baton. No jumps
	# when changing hands or moving between the menu and performance.
	var duration:=120.*.746/r.bpm
	var g:=3.74 if r.variant==2 else 9.81
	var apex:=.125*g*duration*duration
	var velocity:=4.*apex*arc*(1.-arc)
	var tilt:=.366*sin(TAU*arc) if r.variant==2 else (TAU*arc if not reduced else .4*sin(PI*arc))
	active.rotation=Vector3(.124*sin(pass_clock*TAU),pass_clock*3.22,tilt)
	pass_point=from.lerp(to,arc)+Vector3(.0,velocity,.064*sin(PI*arc))
	active.position=pass_point
	if r.variant==2:
		active.position+=active.basis.y*.457


func animate(turn:Turn,dt:float) -> void:
	var r:=turn as Show
	var song:=r.id=="karaoke"
	var club:=r.id=="club"
	var theatre:=r.id=="cabaret"
	var live:=r.phase=="play"
	var t:=r.playing+4. if live else beat
	if reduced:
		t*=.7
	var sway:=.0 if reduced else sin(elapsed*.816)*.152
	var center:=.982 if live else .966
	var y:=1.521 if live else 1.399
	pose(Vector3(sway,y,4.093 if live else 4.476),Vector3(.0,center,-.287),44.96 if live else 43.64)
	if song:
		pose(Vector3(sway,1.413,3.816 if live else 4.058),Vector3(.0,1.004,-.218),44.77)
	var finish:=r.phase=="result"
	bow=lerpf(bow,1. if finish and theatre and r.status=="won" else .0,1.-exp(-dt*3.23))
	if theatre:
		pass_clock+=dt*r.bpm/120.*(.7 if reduced else 1.)
		if r.trick_at!=last_stunt:
			last_stunt=r.trick_at
			if live and r.tricks>0 and not reduced:
				spin_from=ceilf(pass_clock-.201)+.202
				spin_number=r.tricks
	for i in trio.size():
		var partner:=1 if i==0 else 0 if i<=2 else (i+1 if i%2 else i-1)
		if partner>=trio.size():
			partner=1
		trio[i].listen(r,t,dt,trio[partner],reduced)
		_artist(trio[i],i,r)
	for i in spots.size():
		var s:=i*2.-1.
		spots[i].rotation.z=-s*.467+.228*s*sin(t*.427)
		spotlights[i].light_energy=1.171+.427*pulse
		if not reduced:
			spotlights[i].position.x=s*(1.641+.441*cos(t*.653))
	if is_instance_valid(dj):
		var watching:=hero._chest.global_position if r.streak>=2 else to_global(Vector3(-.677,1.164,-.949))
		dj.attend(watching,lead,r.tricks*61+r.mistakes+r.missed_notes,not r.last_bad,reduced,r.book.rng.seed)
		dj._head.rotation.z+=(.091+.097*dj.response)*sin(t*PI*.5)
		for i in 2:
			_grip(dj,i,Vector3(-.699+(1.-i*2.)*.246,1.231+.017*lift_bar(t,i),-.964),1.)
	if theatre:
		feathers.rotation.z=.031*sin(t*.382)
		_pass(r)
	elif club:
		meter=lerpf(meter,clampf(.238+.096*r.streak,.0,1.),1.-exp(-dt*2.511))
		for x in thermometers:
			x.scale.y=1.841*meter+.096*pulse
		for orb in records:
			orb.rotation.y=t*.29
	else:
		var caption:=r.lyric if live and r.lyric!="" else r.heading
		if caption!=_old_line:
			_old_line=caption
			subtitle.text=caption
			Deco.size_text(subtitle,.157,3.596)


func effect(kind:String) -> void:
	applause=1.
	lead.speaking(.862,"kind" if kind=="won" else "curious")

