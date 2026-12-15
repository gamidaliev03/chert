extends Node3D
## Small practical props. Coordinates for the rackets and utensils come
## from the articulated hands after their poses have been evaluated.
const P:=preload("props.gd")
const Kit:=P.Kit
const Chapter:=preload("chapter.gd")
const Plan:=Chapter.Plan
const Games:=Chapter.Games
const COLOURS:=[Color("#c24641"),Color("#2776a2"),Color("#f7b328"),Color("#924b97")]
const LIGHT:=[Color("#ffdcab"),Color("#ace6e6"),Color("#6e4338"),Color("#f7ceec")]
var tray:Node3D
var dishes:Array[Node3D]=[]
var soup:Array[Node3D]=[]
var socks:Array[Node3D]=[]
var boats:Dictionary={}
var sheet:Node3D
var seal:Node3D
var printing:Node3D
var imprint:Array[Node3D]=[]
var paddle:Array[Node3D]=[]
var spoons:Array[Node3D]=[]
var ball:Node3D
var shadow:Node3D
var stop:Node3D
var bun:Node3D
var _quiet:=false
var _phase:=.0


func build(paint:Material,quiet:bool) -> void:
	name="GamePieces"
	_quiet=quiet
	var b:=Kit.new()
	_rack(b,paint)
	_paperwork(b,paint)
	_table(b,paint)
	_food(b,paint)
	_station(b,paint)
	b.finish(self,paint)


func _rack(b:Kit,paint:Material) -> void:
	for i:int in 8:
		var x:float=Plan.CLOTH.x+(i%4-1.5)*.983
		var peg:=P.child(self,"Peg%d"%i,Vector3(x,2.26-.884*floori(i/4.),Plan.CLOTH.y+.027))
		socks.append(peg)
		b.frame(Vector3.ZERO)
		b.box(Vector3(.0,-.255,.0),Vector3(.329,.527,.040),Kit.CLOTH,P.PALE)
		b.box(Vector3(.078,-.557,.0),Vector3(.484,.196,.043),Kit.CLOTH,P.PALE)
		b.oval(Vector3(.315,-.557,.0),Vector3(.094,.093,.024),P.PALE,Kit.CLOTH,8)
		b.box(Vector3(.0,-.071,-.024),Vector3(.354,.113,.014),Kit.TIMBER,P.PLANK)
		for k:int in 3:
			b.box(Vector3(.0,-.327+.056*k,-.023),Vector3(.326,.023,.008),Kit.SOLID,Color("#dfb877"))
		b.sign_text(peg,Vector3(-.051,-.472,-.032),str(i+1),.146,P.PLANK,PI)
		b.flush_draw(peg,paint,"BlankSide")
		# A different shape and colour for every pair. Turn the physical
		# prop over, including its shadow, during the memory interval.
		for j in 4:
			var design:=P.child(peg,"Pattern%d"%j)
			design.visible=j==i%4
			b.box(Vector3(.0,-.262,.023),Vector3(.331,.53,.019),Kit.SOLID,COLOURS[j])
			b.box(Vector3(.079,-.557,.021),Vector3(.485,.198,.018),Kit.SOLID,COLOURS[j])
			b.oval(Vector3(.315,-.557,.021),Vector3(.095,.093,.015),LIGHT[j],Kit.SOLID,8)
			b.box(Vector3(.0,-.073,.029),Vector3(.348,.084,.023),Kit.SOLID,LIGHT[j])
			b.box(Vector3(.0,-.131,.029),Vector3(.337,.018,.013),Kit.SOLID,LIGHT[j])
			match j:
				0:
					for side:int in [-1,1]:
						var a:=Vector3(side*.125,-.228,.044)
						var c:=Vector3(-side*.125,-.459,.044)
						b.beam(a,c,.049,LIGHT[j])
				1:
					for k in 4:
						b.box(Vector3(.0,-.222-k*.082,.041),Vector3(.331,.042,.013),Kit.SOLID,LIGHT[j])
				2:
					for k in 6:
						b.rod(Vector3(.071*(k%2*2-1),-.24-.111*floori(k/2.),.035),Vector3(.071*(k%2*2-1),-.24-.111*floori(k/2.),.047),.039,LIGHT[j],Kit.SOLID,8)
				3:
					var p:=Vector3(.0,-.358,.041)
					b.quad(p+Vector3.LEFT*.145,p+Vector3.DOWN*.159,p+Vector3.RIGHT*.145,p+Vector3.UP*.16,Vector3.BACK,Kit.SOLID,Vector2.ONE,LIGHT[j])
			b.flush_draw(design,paint,"Knit")


func _paperwork(b:Kit,paint:Material) -> void:
	sheet=P.child(self,"Blank",Plan.xyz(Plan.STAND,.892))
	b.frame(Vector3.ZERO)
	b.box(Vector3.ZERO,Vector3(1.763,.029,.728),Kit.TIMBER,P.PLANK)
	b.box(Vector3.UP*.029,Vector3(1.722,.011,.682),Kit.SOLID,Color("#ffe4ac"))
	b.box(Vector3(.0,.041,-.304),Vector3(1.614,.004,.011),Kit.SOLID,P.NAVY)
	var title:=b.sign_text(sheet,Vector3(-.453,.047,-.212),"БРОД   •   ДЕЛО № 12",.048,P.NAVY)
	title.rotation.x=-PI*.5
	for i in 3:
		b.box(Vector3(.0,.041,-.123+i*.139),Vector3(1.583,.004,.006),Kit.SOLID,Color("#a49484"))
	b.flush_draw(sheet,paint,"CaseFile")
	seal=P.child(sheet,"Stamp")
	b.rod(Vector3.ZERO,Vector3.UP*.054,.107,P.NAVY,Kit.METAL,20)
	b.rod(Vector3.UP*.054,Vector3.UP*.086,.096,P.BRASS,Kit.METAL,16,.074)
	b.rod(Vector3.UP*.086,Vector3.UP*.198,.035,P.PLANK,Kit.TIMBER,16,.055)
	b.oval(Vector3.UP*.207,Vector3(.066,.061,.066),P.PLANK,Kit.TIMBER,10)
	b.flush_draw(seal,paint,"Handle")
	printing=P.child(sheet,"BlueBox")
	b.box(Vector3.ZERO,Vector3(.402,.006,.223),Kit.SOLID,Color("#70b399"))
	b.box(Vector3.UP*.003,Vector3(.37,.006,.193),Kit.SOLID,Color("#dfd281"))
	b.flush_draw(printing,paint,"AlignmentBox")
	for i in 7:
		var node:=P.child(sheet,"Imprint%d"%i)
		for k in 22:
			var a:=TAU*k/22.
			var c:=a+TAU/22.
			b.beam(Vector3(cos(a),.0,sin(a))*.096,Vector3(cos(c),.0,sin(c))*.096,.01,P.RED)
		var number:=b.sign_text(node,Vector3.UP*.009,"12",.073,P.RED)
		number.rotation.x=-PI*.5
		b.flush_draw(node,paint,"Ink",false)
		imprint.append(node)


func _table(b:Kit,paint:Material) -> void:
	for i in 2:
		var bat:=P.child(self,"Racket")
		b.rod(Vector3.DOWN*.105,Vector3.UP*.031,.021,P.PLANK,Kit.TIMBER,8,.018)
		b.rod(Vector3(.0,.086,-.016),Vector3(.0,.086,.016),.114,P.PALE,Kit.TIMBER,20)
		for side:int in [-1,1]:
			b.rod(Vector3(.0,.086,.016*side),Vector3(.0,.086,.021*side),.109,P.RED if i==0 else P.NAVY,Kit.SOLID,20)
		b.flush_draw(bat,paint,"RacketFace")
		paddle.append(bat)
		var spoon:=P.child(self,"Spoon")
		P.spoon(b,Vector3(.0,.009,.046),Vector3(.0,.0,-.242),true)
		b.flush_draw(spoon,paint,"KitchenPercussion")
		spoons.append(spoon)
	ball=P.child(self,"Ball")
	b.oval(Vector3.ZERO,Vector3.ONE*.043,Color("#ffbb35"),Kit.BULB,10)
	b.flush_draw(ball,paint,"Ping")
	shadow=P.child(self,"Shadow")
	P.shadow(shadow,.21,.18,.648)


func _food(b:Kit,paint:Material) -> void:
	tray=P.child(self,"Tray")
	P.serving(b,Vector3.ZERO,.712,.416)
	for x in [-.21,-.08,.076,.219]:
		P.bread(b,Vector3(x,.021,.114))
	b.flush_draw(tray,paint,"Buns")
	for i:int in 3:
		var bowl:=P.child(tray,"Bowl%d"%i,Vector3((i-1)*.213,.019,-.071))
		P.bowl(b,Vector3.ZERO,P.ENAMEL if i!=1 else Color("#386694"))
		b.flush_draw(bowl,paint,"Porcelain")
		bowl.scale=Vector3.ONE*.817
		soup.append(bowl)
		var desk:=P.child(self,"Served%d"%i,Plan.xyz(Plan.DESKS[i],.818))
		P.bowl(b,Vector3.ZERO)
		P.bread(b,Vector3(.219,.0,.024))
		P.steam(desk,Vector3.UP*.091)
		b.flush_draw(desk,paint,"Lunch")
		dishes.append(desk)
	bun=P.child(self,"Bun",Plan.xyz(Plan.BAR+Vector2(-.294,-.121),.819))
	P.bread(b,Vector3.ZERO)
	b.flush_draw(bun,paint,"Bread")


func _station(b:Kit,paint:Material) -> void:
	for id:String in Plan.JETS:
		var point:=P.child(self,id,Plan.xyz(Plan.JETS[id],.053))
		boats[id]=point
		for s:int in [-1,1]:
			var a:=Vector3(-.251,.151,s*.092)
			var left:=Vector3(-.145,.0,s*.051)
			var right:=Vector3(.145,.0,s*.051)
			var c:=Vector3(.251,.151,s*.092)
			b.quad(a,left,right,c,Vector3(.0,.16,s),Kit.SOLID,Vector2.ONE,Color("#f6db87"))
			b.quad(a,left,right,c,Vector3(.0,-.16,-s),Kit.SOLID,Vector2.ONE,P.PALE)
			var apex:=Vector3.UP*.329
			b.quad(left,right,apex,apex,Vector3.BACK*s,Kit.SOLID,Vector2.ONE,P.PALE)
			b.beam(a,c,.015,P.RED)
			b.rod(Vector3(.0,.083,.079*s),Vector3(.0,.087,.096*s),.047,P.RED,Kit.METAL,8)
		b.flush_draw(point,paint,"Origami")
	stop=P.child(self,"AtYourFeet")
	for k in 36:
		var a:=TAU*k/36.
		var c:=a+TAU/36.*.91
		var da:=Vector3(cos(a),.0,sin(a))
		var dc:=Vector3(cos(c),.0,sin(c))
		b.quad(da*.594,dc*.594,dc*.67,da*.67,Vector3.UP,Kit.BULB,Vector2.ONE,Color("#ffd374"))
	b.flush_draw(stop,paint,"ServingRing",false)


func _sock_update(ch:Chapter,dt:float) -> void:
	var active:=ch.mode=="pairs"
	for i:int in 8:
		var peg:=socks[i]
		var show:=not active or ch.action.peek>.0 or i in ch.action.picked or i in ch.action.paired
		var variant:=i%4 if not active else int(ch.action.socks[i])
		for j in 4:
			peg.get_node("Pattern%d"%j).visible=j==variant
		var target:=.0 if show else PI
		peg.rotation.y=lerpf(peg.rotation.y,target,1.-exp(-dt*22.31))
		peg.rotation.x=(.015 if _quiet else .067)*sin(_phase*2.23+i*1.2)
		var highlighted:=active and ch.action.index==i
		peg.scale=Vector3.ONE*(1.112 if highlighted else 1.)


func _file(ch:Chapter) -> void:
	sheet.visible=ch.mode=="stamp"
	if not sheet.visible:
		return
	var g:=ch.action
	var route:=minf(.86,g.press*2.057)
	seal.position=Vector3(g.stamp_x*.737,.06+.209*(1.-sin(route*PI)),.008)
	printing.position=Vector3(g.stamp_spot*.737,.053,.008)
	printing.scale.x=g.stamp_w*.737/.2
	for i:int in imprint.size():
		imprint[i].visible=i<g.ink.size()
		if imprint[i].visible:
			imprint[i].position=Vector3(g.ink[i]*.737,.064+i*.004,.016*i)
			imprint[i].rotation.y=.079*i


func _hands(ch:Chapter,cast) -> void:
	var tennis:=ch.mode in ["table","crown"]
	var hero:Node3D=cast.hero
	var on_tray:=ch.mode=="tray"
	tray.visible=on_tray
	if on_tray:
		var hands:Vector3=cast.palm(cast.hero,0).lerp(cast.palm(cast.hero,1),.5)
		tray.position=hands+Vector3.UP*.012-hero.basis.z*.058
		var q:=ch.action.slosh.rotated(hero.rotation.y)
		tray.rotation=Vector3(q.y*.164,hero.rotation.y,-q.x*.164)
		for i:int in soup.size():
			soup[i].visible=i>=ch.action.bowls
	for i in 2:
		var actor=cast.hero if i==0 else cast.roster.table
		var sees:=tennis or i==1 and ch.mode!="closing" and ch.mode!="result"
		paddle[i].visible=sees
		if sees:
			var bat:=paddle[i]
			bat.position=cast.palm(actor,1)
			bat.rotation=Vector3(-.261,actor.rotation.y,-.218)
			if tennis:
				var g:=ch.action.game
				var force:=g.player_swing if i==0 else g.rival_swing
				bat.rotation.x+=force*2.83
				bat.rotation.y+=.324*sin(force*12.)
			else:
				bat.rotation.z=-.693
		spoons[i].visible=ch.mode=="beat" or i==1 and ch.mode not in ["closing","result"]
		if spoons[i].visible:
			var cook=cast.hero if i==0 else cast.roster.beat
			spoons[i].position=cast.palm(cook,1)
			spoons[i].rotation=Vector3(-.398+cast.lift[i],cook.rotation.y,.0)
	if tennis:
		ball.visible=true
		ball.position=Plan.xyz(Plan.TABLE)+ch.action.game.ball
		shadow.position=Plan.xyz(Plan.TABLE,.759)+ch.action.game.ball*Vector3(1.,.0,1.)
		shadow.visible=absf(ch.action.game.ball.z)<1.355
	else:
		shadow.visible=false
		ball.visible=ch.mode not in ["closing","result"]
		ball.position=Plan.xyz(Plan.TABLE+Vector2(-.28,.692),.819)


func update(ch:Chapter,cast,dt:float) -> void:
	_phase+=dt
	_sock_update(ch,dt)
	_file(ch)
	_hands(ch,cast)
	bun.visible=ch.book.card.bun=="shared"
	for id:String in boats:
		var held:=ch.mode=="talk" and ch.spot==id
		var boat:Node3D=boats[id]
		boat.visible=held or ch.book.card.post and id not in ch.book.card.boats and not ch.book.snitch()
		if held:
			var grip:Vector3=cast.palm(cast.hero,1)
			boat.position=grip.lerp(cast.palm(cast.hero,0),.5)+Vector3.UP*.009
			boat.rotation=Vector3(.106,cast.hero.rotation.y,.031)
			boat.scale=Vector3.ONE*.761
		else:
			boat.rotation.y=sin(_phase*.614)*.301
			boat.position.y=.048 if _quiet else .043+.032*sin(_phase*1.56)
	for i:int in dishes.size():
		dishes[i].visible=i<(int(ch.action.bowls) if ch.mode=="tray" else (3 if ch.book.done("tray") else 0))
	stop.visible=ch.mode=="tray" and ch.action.bowls<3
	if stop.visible:
		stop.position=Plan.xyz(ch.target(),.02)
		stop.scale=Vector3.ONE*(1. if _quiet else 1.+.076*sin(_phase*4.14))

