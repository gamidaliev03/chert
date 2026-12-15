extends "room.gd"
## Steam, evening tea, a sofa by the window and a passing yellow bus.
const Inn:=preload("hospitality.gd")
const After:=preload("after.gd")
const Reach:=preload("res://characters/street_reach.gd")
const COLORS:=[Color("#d84449"),Color("#228675"),Color("#555aaf")]
const HAT:=[Color("#ffefd3"),Color("#fff8ed"),Color("#f1debc")]
const ORIGIN:=Vector3(.0,.0,-.624)
var guests:Array[Actor]=[]
var ladle:Node3D
var whisk:Node3D
var puffs:Array[MeshInstance3D]=[]
var drops:Array[Node3D]=[]
var goal_ring:Node3D
var basket:Node3D
var aim:Node3D
var aim_shadow:MeshInstance3D
var saucers:Array[Node3D]=[]
var stacked:Array[Node3D]=[]
var pillows:Array[Node3D]=[]
var items:Array[Node3D]=[]
var help:Node3D
var hero:Actor
var alarm:Node3D
var bus:Node3D
var doze:Label3D
var guest_name:Label3D


func furnish(turn:Turn) -> void:
	var r:=turn as After
	var b:=Inn.new()
	floorboards(b,.0,7.,9.)
	b.planks(-1.692,Inn.OAK if r.id=="sauna" else Inn.WALNUT)
	for s:float in [-1.,1.]:
		b.frame(Vector3(3.501*s,.0,.0),-s*PI*.5)
		b.planks(.0,Inn.WALNUT)
	b.frame(Vector3.ZERO)
	b.ceiling(-1.693,Inn.OAK,Inn.WALNUT,Inn.GOLD)
	b.bake(self,paint,"PineWalls")
	if r.id=="sleepover":
		_guest_room(b,r)
		light(Vector3(.432,1.637,-.543),Inn.CLOUD,4.817,1.133)
		light(Vector3(1.241,2.173,.482),Inn.IVORY,4.432,.517)
	else:
		_lounge(b,r)
		if r.id=="sauna":
			_sauna(b)
		else:
			_tea(b,r)
		for s:float in [-1.,1.]:
			accent(Vector3(1.751*s,1.757,-1.51),.866)
			light(Vector3(1.677*s,1.689,-.426),Inn.CLOUD,3.471,.853)
	b.finish(self,paint)


func _lounge(b:Inn,r:After) -> void:
	b.bench_seat(Vector3(.0,.0,-.826),3.116)
	b.box(Vector3(.0,1.992,-1.554),Vector3(2.791,.402,.108),Inn.CLOTH,Inn.OCEAN)
	b.outline(Vector3(.0,1.992,-1.493),Vector2(2.776,.389),.032,.036,Inn.GOLD)
	b.curls(Vector3(.0,2.331,-1.591),3.818,Inn.RED_CLOTH)
	var text:="С ЛЁГКИМ ПАРОМ!" if r.id=="sauna" else r.book.title
	Deco.text(self,Vector3(.0,1.997,-1.469),text,.207,2.511,Inn.STRAW,Vector3.ZERO,true)
	for side:float in [-1.,1.]:
		var p:=Vector3(side*1.87,.0,-.703)
		b.disc(p+Vector3.UP*.329,.341,.657,Inn.OAK,Inn.TIMBER,20)
		for j in 3:
			b.disc(p+Vector3.UP*(.108+.238*j),.345,.042,Inn.GOLD,Inn.METAL,20)
		b.disc(p+Vector3.UP*.681,.355,.043,Inn.WALNUT,Inn.TIMBER,24)
		if side>0.:
			b.kettle(p+Vector3.UP*.704)
		else:
			b.flowers(p+Vector3.UP*.704,1.25)
	b.bake(self,paint,"TeaBench")
	for j in 3:
		var person:=guest_actor(r,j,["lida","olya","rita"][j],
			Vector3((j-1)*.895,.018,-.764),PI-(j-1.)*.12,COLORS[j],Inn.INDIGO,35,true)
		guests.append(person)
		if r.id=="sauna":
			var top:=Vector3(.0,.309,.0)
			b.disc(top,.193,.156,HAT[j],Inn.CLOTH,18,.084)
			b.disc(top-Vector3.UP*.051,.202,.029,r.book.company.coat(j,COLORS[j]),Inn.CLOTH,20,.191)
			b.rim(top+Vector3.UP*.092,.043,.012,HAT[j],Inn.CLOTH,true,14)
			b.bake(person._head,paint,"FeltHat")
	guest_name=Deco.text(self,Vector3(.0,1.59,-.61),"",.079,.763,Inn.STRAW,Vector3.ZERO,true)


func _sauna(b:Inn) -> void:
	var p:=Vector3(.0,.0,.198)
	b.box(p+Vector3.UP*.221,Vector3(1.93,.442,.791),Inn.TIMBER,Inn.OAK)
	b.box(p+Vector3.UP*.458,Vector3(2.063,.036,.856),Inn.METAL,Inn.COPPER)
	b.box(p+Vector3.UP*.484,Vector3(2.024,.033,.814),Inn.METAL,Inn.STOVE)
	b.curls(p+Vector3(.0,.112,.402),1.83,Inn.RED_CLOTH)
	for j in 11:
		b.box(p+Vector3((j-5)*.159,.306,.404),Vector3(.038,.146,.028),Inn.METAL,Inn.COPPER)
	for i in 42:
		var q:=p+Vector3((i%11-5.)*.165,.528+.019*sin(i*3.676),(floorf(i/11.)-1.5)*.158)
		b.oval(q,Vector3(.126,.064+.032*sin(i*2.51),.105),Inn.STOVE.lightened(.15+.082*sin(i*.87)),Inn.SOLID,8)
	b.bake(self,paint,"RockTray")
	for j in (9 if low else 18):
		puffs.append(Deco.bloom(self,Vector3.ZERO,.633,.554,Color(Inn.CLOUD,.146)))
	ladle=Deco.item(self,"Ladle")
	b.disc(Vector3.ZERO,.158,.136,Inn.COPPER,Inn.METAL,18,.189)
	b.rim(Vector3.UP*.071,.189,.013,Inn.GOLD,Inn.METAL,false,18)
	b.disc(Vector3.UP*.069,.179,.006,Inn.SKY,Inn.GLAZE,18)
	b.rod(Vector3(.133,.032,.0),Vector3(.648,.153,.084),.037,Inn.OAK,Inn.TIMBER)
	b.rod(Vector3(.417,.1,.045),Vector3(.649,.154,.084),.041,Inn.COPPER,Inn.METAL)
	b.bake(ladle,paint,"CopperDip")
	for i in 8:
		var drop:=Deco.item(self,"WaterDrop")
		b.oval(Vector3.ZERO,Vector3(.021,.039,.019),Inn.SKY,Inn.GLAZE,8)
		b.bake(drop,paint,"Drop")
		drops.append(drop)
	whisk=Deco.item(self,"BirchFan")
	b.rod(Vector3(-.525,-.133,.0),Vector3(-.111,.031,.0),.037,Inn.WALNUT,Inn.TIMBER)
	for i in 14:
		var tip:=Vector3(.328*cos(i*.337)+.071,.147+.089*sin(i*1.131),.136*sin(i*.836))
		b.rod(Vector3(-.23,-.039,.0),tip,.007,Inn.HONEY,Inn.TIMBER,6)
		b.oval(tip,Vector3(.117,.066,.084),Inn.FERN.lightened(.077*(i%3)),Inn.FOLIAGE,8)
	b.bake(whisk,paint,"FreshLeaves")


func _tea(b:Inn,r:After) -> void:
	b.table(Vector3(.0,.0,.043),2.945,1.356,Inn.RED_CLOTH)
	for side:float in [-1.,1.]:
		var p:=Vector3(1.196*side,.747,.387)
		b.saucer(p,.208)
		for i in 4:
			b.ringbread(p+Vector3.UP*(.063+i*.059),.119,Inn.HONEY)
	b.bake(self,paint,"Table")
	for i in 3:
		var p:=Deco.item(self,"PlaceSetting")
		b.saucer(Vector3.DOWN*.036,.218,r.book.company.coat(i,COLORS[i]))
		b.teacup(Vector3(.0,-.04,.39),1.146,r.book.company.coat(i,COLORS[i]),true)
		b.bake(p,paint,"PlateAndTea")
		saucers.append(p)
		var food:=Deco.item(p,"Bread")
		b.ringbread(Vector3.UP*.037,.132,Inn.HONEY)
		b.bake(food,paint,"Bagel")
		stacked.append(food)
	basket=Deco.item(self,"BagelInFlight")
	b.ringbread(Vector3.ZERO,.137,Inn.HONEY)
	b.bake(basket,paint,"Bagel")
	aim_shadow=Deco.shade(self,Vector3.ZERO,.371,.316)
	aim=Deco.item(self,"Target")
	b.rim(Vector3.ZERO,.113,.018,Inn.CYAN,Inn.NEON,false,24)
	b.star(Vector3.UP*.031,.052,Inn.CYAN,4)
	b.bake(aim,paint,"Ring")
	goal_ring=Deco.item(self,"GoldenTray")
	b.rim(Vector3.ZERO,.231,.021,Inn.STRAW,Inn.BULB,false,32)
	b.bake(goal_ring,paint,"GoldenRing")


func _window(b:Inn) -> void:
	var p:=Vector3(.076,1.733,-1.476)
	b.box(p,Vector3(2.869,1.292,.111),Inn.PAGE,Color("#ffba77"))
	for i in 11:
		var x:=(i-5.)*.243
		var h:=.29+.215*absf(cos(i*3.458))
		var base:=p+Vector3(x,-.587,.083)
		b.box(base+Vector3.UP*h*.5,Vector3(.262,h,.032),Inn.PAGE,Inn.INK_BLUE.lightened(.18))
		for k in 6:
			if k%3==1 and i%2:
				continue
			var q:=Vector3((k%3-1)*.066,.148+floori(float(k)/3.)*.092,.022)
			b.box(base+q,Vector3(.036,.052,.019),Inn.BULB,Inn.STRAW)
	b.badge(p+Vector3(.593,.167,.118),.207,.03,Inn.IVORY,Inn.BULB,30)
	Deco.bloom(self,p+Vector3(.589,.118,.162),1.418,1.383,Color(Inn.STRAW,.557))
	b.outline(p+Vector3.BACK*.182,Vector2(2.861,1.308),.082,.135,Inn.IVORY,Inn.TIMBER)
	for i in 2:
		b.box(p+Vector3((i*2.-1.)*.517,.0,.173),Vector3(.051,1.292,.166),Inn.TIMBER,Inn.IVORY)
	b.box(p+Vector3(.0,.0,.173),Vector3(2.774,.037,.165),Inn.TIMBER,Inn.IVORY)
	b.box(p+Vector3(.0,-.641,.233),Vector3(3.133,.09,.344),Inn.TIMBER,Inn.OAK)
	for s:float in [-1.,1.]:
		for i in 6:
			var xx:=s*(1.321+i*.087)+p.x
			b.rod(Vector3(xx,.881,-1.136),Vector3(xx,2.514,-1.121),.082,
				Inn.LINEN if i%2 else Inn.CERAMIC,Inn.CLOTH,10,.069)
	b.bake(self,paint,"MorningWindow")
	bus=Deco.item(self,"EarlyBus")
	b.box(Vector3.ZERO,Vector3(.561,.175,.073),Inn.PAGE,Inn.LEMON)
	b.box(Vector3(.0,.019,.041),Vector3(.503,.079,.025),Inn.PAGE,Inn.SEA)
	for i in 7:
		b.box(Vector3((i-3.)*.075,.023,.052),Vector3(.012,.079,.028),Inn.PAGE,Inn.LEMON)
	for s:float in [-1.,1.]:
		b.badge(Vector3(s*.176,-.081,.0),.047,.035,Inn.INDIGO)
	b.bake(bus,paint,"YellowBus")


func _guest_room(b:Inn,r:After) -> void:
	_window(b)
	b.bench_seat(ORIGIN,2.677,true)
	b.box(Vector3(.0,.011,.53),Vector3(4.066,.03,2.126),Inn.CLOTH,Inn.RED_CLOTH)
	for side:float in [-1.,1.]:
		var p:=Vector3(1.751*side,.0,-.392)
		b.box(p+Vector3.UP*.363,Vector3(.523,.726,.541),Inn.TIMBER,Inn.WALNUT)
		b.box(p+Vector3.UP*.745,Vector3(.59,.072,.613),Inn.TIMBER,Inn.OAK)
		b.box(p+Vector3(.0,.489,.282),Vector3(.469,.341,.032),Inn.TIMBER,Inn.OAK)
		b.badge(p+Vector3(.0,.471,.311),.038,.048,Inn.GOLD,Inn.METAL,12)
		if side>0.:
			b.flowers(p+Vector3.UP*.782,.978)
		else:
			b.saucer(p+Vector3(.13,.781,-.089),.128)
			b.teacup(p+Vector3(.13,.801,-.089),.936)
		b.box(Vector3(side*1.926,.028,.569),Vector3(.039,.009,1.959),Inn.CLOTH,Inn.GOLD)
		b.box(Vector3(.0,.028,.534+side*.94),Vector3(3.911,.009,.034),Inn.CLOTH,Inn.GOLD)
		Deco.shade(self,p+Vector3.UP*.026,.878,.842)
	for j in 5:
		var q:Vector3=After.CUSHIONS[j]
		b.disc(Vector3(q.x,.207,q.z),.247,.369,Inn.WALNUT,Inn.TIMBER,20,.269)
		b.disc(Vector3(q.x,.386,q.z),.266,.051,Inn.OAK,Inn.TIMBER,20)
		b.rim(Vector3(q.x,.414,q.z),.229,.012,Inn.GOLD,Inn.METAL,false,24)
	b.bake(self,paint,"GuestRoom")
	alarm=Deco.item(self,"Alarm")
	_clock(b)
	b.bake(alarm,paint,"AlarmBells")
	if r.book.company.tab:
		var receipt:=Deco.item(self,"Bill",Vector3(1.724,.812,-.197))
		b.box(Vector3.ZERO,Vector3(.239,.008,.138),Inn.PAGE,Inn.IVORY)
		b.bake(receipt,paint,"Receipt")
		Deco.text(receipt,Vector3(.0,.01,.0),"%d ₽"%r.book.company.tab,.039,.214,Inn.CORAL,Vector3(-PI*.5,.0,.0))
	for i in 5:
		var prop:=Deco.item(self,"Cushion%d"%i)
		b.cushion([Inn.INDIGO,Inn.RED_CLOTH,Inn.HONEY,Inn.SEA,Inn.MAGENTA][i])
		b.bake(prop,paint,"Cover")
		pillows.append(prop)
		var thing:=Deco.item(self,"Belonging%d"%i)
		_object(b,thing,i)
		b.bake(thing,paint,"Thing")
		items.append(thing)
	help=Deco.item(self,"Search")
	b.rim(Vector3.ZERO,.273,.019,Inn.STRAW,Inn.BULB,false,36)
	b.star(Vector3(.0,.166,.0),.059,Inn.IVORY,4)
	b.bake(help,paint,"WhichOne")
	var support:=Deco.item(self,"TravelPillow",Vector3(.679,.507,-.431),.152)
	b.cushion(Inn.HONEY)
	b.bake(support,paint,"TravelCushion")
	hero=actor("hero",ORIGIN,PI,Inn.CORAL,Inn.INDIGO,31,true)
	var girl:=guest_actor(r,0,"rita",Vector3(-1.817,.027,.187),-2.304,Inn.INK_BLUE,Inn.INDIGO,35)
	guests.append(girl)
	doze=Deco.text(self,Vector3(.891,1.186,-.281),"хр-р",.113,.499,Inn.STRAW,Vector3(.0,.0,.168),true)
	if r.book.company.tab:
		guest_name=Deco.text(self,Vector3(1.567,1.655,.132),"Счёт  ·  %d ₽"%r.book.company.tab,.079,.942,Inn.CORAL,Vector3.ZERO,true)


func _clock(b:Inn) -> void:
	b.badge(Vector3.ZERO,.113,.074,Inn.CORAL,Inn.GLAZE,24)
	b.badge(Vector3.BACK*.046,.094,.024,Inn.IVORY,Inn.PAGE,24)
	for s:float in [-1.,1.]:
		b.oval(Vector3(s*.089,.102,.0),Vector3(.052,.031,.047),Inn.GOLD,Inn.METAL,12)
		b.rod(Vector3(s*.058,-.079,.0),Vector3(s*.079,-.128,.0),.013,Inn.GOLD,Inn.METAL,8)
	for k in 12:
		var p:=Vector3(cos(k*TAU/12.)*.076,sin(k*TAU/12.)*.076,.059)
		b.badge(p,.006,.01,Inn.DARK,Inn.SOLID,8)
	b.rod(Vector3.BACK*.064,Vector3(.0,.069,.064),.006,Inn.DARK)
	b.rod(Vector3.BACK*.064,Vector3(.027,-.042,.064),.008,Inn.DARK)


func _object(b:Inn,parent:Node3D,i:int) -> void:
	match i:
		0:
			b.rim(Vector3.ZERO,.059,.013,Inn.GOLD,Inn.METAL,true,22)
			for s:float in [-1.,1.]:
				b.rod(Vector3(.033*s,-.042,.0),Vector3(.062*s,-.169,.0),.013,Inn.GOLD,Inn.METAL)
				b.rod(Vector3(.062*s,-.161,.0),Vector3(.104*s,-.151,.0),.016,Inn.STRAW,Inn.METAL)
		1:
			b.box(Vector3.ZERO,Vector3(.312,.151,.014),Inn.PAGE,Inn.LEMON)
			b.outline(Vector3.BACK*.009,Vector2(.299,.136),.007,.004,Inn.WALNUT)
			Deco.text(parent,Vector3(.0,.011,.014),"БИЛЕТ",.044,.232,Inn.INDIGO)
			for k in 13:
				b.box(Vector3((k-6)*.013,-.041,.012),Vector3(.006,.021,.002),Inn.SOLID,Inn.INDIGO)
		2:
			b.box(Vector3.ZERO,Vector3(.293,.167,.099),Inn.CLOTH,Inn.INDIGO)
			b.box(Vector3(.0,-.018,.061),Vector3(.27,.083,.024),Inn.CLOTH,Inn.BLUE)
			b.box(Vector3(.0,.019,.073),Vector3(.037,.039,.017),Inn.METAL,Inn.GOLD)
			b.rim(Vector3.UP*.078,.071,.017,Inn.GOLD,Inn.METAL,true,16,PI)
		3:
			for s:float in [-1.,1.]:
				b.badge(Vector3.RIGHT*.077*s,.066,.018,Inn.CYAN,Inn.GLAZE)
				b.rim(Vector3(.077*s,.0,.013),.065,.014,Inn.DARK,Inn.METAL,true,20)
			b.box(Vector3.ZERO,Vector3(.053,.017,.008),Inn.METAL,Inn.DARK)
		4:
			_clock(b)



func animate(turn:Turn,_dt:float) -> void:
	var r:=turn as After
	if r.id=="sleepover":
		_wake(r)
		return
	for i in guests.size():
		var person:=guests[i]
		var ask:=r.target==i and r.phase=="play"
		var event:=r.target*13+int(r.steam>.05)+int(r.flight>.0)*3
		var focus:=r.bagel if r.id=="lounge" else Vector3(.438,1.223,.19)
		if ask and r.id=="sauna":
			focus=Vector3(.0,1.47,1.844)
		person.attend(to_global(focus),guests[i-1],event,r.warmth<.86 and not r.missed,reduced,r.book.rng.seed)
		person._head.rotation.z+=.073*sin(elapsed*2.357+i) if ask else .037
		person._chest.rotation.x+=.062*sin(elapsed*3.236+i)
		if ask:
			person._arms[1].rotation.x+=.739
			person._elbows[1].rotation.x+=.75+.107*sin(elapsed*6.14)
		person._sync_pose()
	guest_name.visible=r.phase=="play"
	guest_name.position.x=(r.target-1)*.895
	guest_name.position.y=1.642 if r.id=="sauna" else 1.569
	if guest_name.text!=r.guest:
		guest_name.text=r.guest
		Deco.size_text(guest_name,.081,.774)
	if r.id=="sauna":
		_steam(r)
	else:
		_serve(r)


func _steam(r:After) -> void:
	var scoop:=sin(PI*r.use_ladle/.617)
	var wave:=sin(PI*r.use_fan/.597)
	ladle.position=Vector3(.824-.458*scoop,.823+.141*scoop,.36)
	ladle.rotation=Vector3(.15,.13,1.117*scoop)
	whisk.position=Vector3(-.741+.269*wave,.781+.047*wave,.456)
	whisk.rotation=Vector3(-.21,-.532*wave,.72*wave-.276)
	for i in drops.size():
		var t:=(.617-r.use_ladle-.121-.029*i)/.261
		drops[i].visible=t>.0 and t<1.
		if drops[i].visible:
			var start:=ladle.position+Vector3(-.164,-.042,.0)
			drops[i].position=start.lerp(Vector3(.19+.107*sin(i*3.9),.565,.346),t*t)
	for i in puffs.size():
		var t:=fposmod(elapsed*(.411+.049*(i%5))+i*.378,1.)
		var s:=.027+sin(t*PI)*(.424+r.steam*.839+r.warmth*.503)
		var p:=Vector3(.732*sin(i*2.2),.58,.268+.126*cos(i*3.127))
		p+=Vector3(t*(.092*sin(3.12*i+elapsed)+r.breeze*.471),t*(.447+.555*r.steam),.0)
		puffs[i].position=p
		puffs[i].scale=Vector3(s,s*(.6+.785*t),1.)
	pose(Vector3(.0,1.519,3.358),Vector3(.0,1.011,-.362),37.364)


func _serve(r:After) -> void:
	for i in 3:
		saucers[i].position=r.cup(i)
		stacked[i].visible=r.caught[i]>0
	basket.visible=r.phase!="result" and not (r.mode=="settle" and r.hoped)
	basket.position=r.bagel
	basket.rotation.y=r.flight*PI*5.52
	aim_shadow.visible=basket.visible
	aim_shadow.position=Vector3(r.bagel.x,.752,r.bagel.z)
	aim.visible=r.mode=="aim" and r.phase=="play"
	aim.position=r.target_mark
	goal_ring.visible=r.phase=="play"
	goal_ring.position=r.cup(r.target)
	goal_ring.scale=Vector3.ONE*(1.+.075*pulse)
	pose(Vector3(.0,2.242,2.808),Vector3(.0,1.012,-.24),40.71)


func _wake(r:After) -> void:
	var t:=r.sleep
	var awake:=1.-t
	var shimmy:=sin(elapsed*2.927)*.009
	doze.visible=t>.883
	doze.position.y=1.037+shimmy*5.
	hero.basis=Basis(Vector3.BACK,-PI*.5*t)*Basis(Vector3.UP,PI)
	if is_instance_valid(hero._eyes):
		hero._eyes.scale.y=minf(hero._eyes.scale.y,1.-.967*t)
	hero._head.rotation.x+=.23*t+.076*sin(elapsed*2.34)
	hero._arms[0].rotation.x+=.287*t
	hero._arms[1].rotation.x+=1.548*awake
	hero._elbows[1].rotation.x+=.227+awake*.926
	var hip:=hero.to_local(hero._hips.global_position)
	hero.position=Vector3(.0,lerpf(.584,.657+shimmy,t),-.456-.064*t)-hero.basis*hip
	hero._sync_pose()
	if guests:
		guests[0].attend(hero._head.global_position,hero,1 if r.mode=="wake" else 2 if r.mode=="search" else 0,true,reduced,r.book.rng.seed)
		guests[0]._head.rotation.z+=.114*sin(elapsed*3.)
		guests[0]._arms[0].rotation.x+=1.376
		guests[0]._elbows[0].rotation.x+=.831+.276*sin(elapsed*5.39)
		guests[0]._sync_pose()
	var ring:=1. if r.mode=="wake" else .0
	alarm.position=Vector3(-1.821,.912+.074*ring*absf(sin(elapsed*20.)),-.224)
	alarm.rotation.z=ring*.319*sin(elapsed*39.)
	bus.position=Vector3(1.45-fposmod(elapsed*.384,2.862),1.301,-1.325)
	for i in 5:
		var p:Vector3=After.CUSHIONS[i]
		var lift:=float(r.lifted[i])
		pillows[i].position=p+Vector3(.0,.045+.039*sin(lift*PI)-.034*lift,-.357*lift)
		pillows[i].rotation.x=-.772*lift
		if r.objects.is_empty():
			items[i].visible=false
			continue
		var thing:=items[int(r.objects[i])]
		thing.visible=lift>.066
		thing.position=p+Vector3(.0,.059+.138*lift+shimmy,.057+.089*lift)
		thing.rotation=Vector3(-.311-.669*(1.-lift),.184*sin(elapsed*1.75+i),.0)
	help.visible=r.mode=="search"
	help.position=After.CUSHIONS[r.selected]+Vector3(.0,.087,.019)
	help.scale=Vector3.ONE*(1.+.058*pulse)
	if r.mode in ["search","peek","inspect"]:
		pose(Vector3(.0,1.597,3.354),Vector3(-.079,.899,.182),43.43,1.751)
	else:
		pose(Vector3(.0,1.406,3.771),Vector3(.0,.986,-.184),40.72)


func interaction(p:Vector2) -> Vector2:
	return floor_point(p,.544 if hero else .782)

