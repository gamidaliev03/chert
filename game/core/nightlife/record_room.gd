extends "room.gd"
const Stage:=preload("marquee.gd")
const Vinyl:=preload("vinyl.gd")
const ALUMINIUM:=Color("#93a3b7")
const SLATE:=Color("#213243")
const SIDES:=[Stage.CYAN,Stage.MAGENTA]
const STYLUS:=.359
var records:Array[Node3D]=[]
var arms:Array[Node3D]=[]
var needles:Array[Node3D]=[]
var meters:Array[Node3D]=[]
var groove:Node3D
var fader:Node3D
var pointer:Node3D
var levels:Array[Node3D]=[]
var _arm_angle:=[.0,.0]
var _heights:=[.0,.0]


func furnish(turn:Turn) -> void:
	var r:=turn as Vinyl
	var b:=Stage.new()
	env.ambient_light_energy=.48
	sun.light_energy=.667
	sun.rotation_degrees=Vector3(-53.,-18.,.0)
	var side:=Stage.MAGENTA
	b.box(Vector3(.0,-.087,.0),Vector3(2.63,.153,1.311),Deco.TIMBER,Deco.WALNUT)
	b.box(Vector3(.0,-.063,.585),Vector3(2.643,.022,.16),Deco.BULB,side)
	b.box(Vector3(.0,-.122,.589),Vector3(2.642,.011,.16),Deco.METAL,Deco.GOLD)
	floorboards(b,-.946,7.12,9.6,Deco.PLUM)
	for j in 2:
		var s:=j*2.-1.
		var col:Color=SIDES[j]
		b.frame(Vector3(1.03*s,-.009,-.298),-.189*s)
		b.speaker(Vector3.ZERO,.774,col)
		b.frame(Vector3.ZERO)
		b.glass(Vector3(s*.949,-.009,.254),col)
		b.glass(Vector3(s*1.068,-.009,.329),Deco.CORAL)
		b.palms(Vector3(s*1.729,-.893,-1.204),1.299,Deco.CLOVER)
	b.box(Vector3(.0,.63,-2.617),Vector3(7.32,3.21,.322),Deco.TIMBER,Deco.VELVET)
	b.outline(Vector3(.0,.77,-2.412),Vector2(2.333,.527),.032,.041,Stage.CYAN,Deco.NEON)
	b.box(Vector3(.0,.77,-2.467),Vector3(2.36,.552,.083),Deco.CLOTH,Deco.PLUM)
	Deco.text(self,Vector3(.0,.769,-2.398),r.book.title.to_upper(),.188,1.536,Deco.STRAW)
	for i in 19:
		var p:=Vector3((i-9)*.31,.204,-2.416)
		b.badge(p,.147,.056,Deco.LICORICE,Deco.METAL)
		b.badge(p+Vector3.BACK*.033,.057,.018,Stage.BEADS[i%4],Deco.NEON)
		b.rim(p+Vector3.BACK*.034,.116,.004,ALUMINIUM,Deco.METAL,true,18)
		b.box(Vector3(p.x,-.212,-2.416),Vector3(.281,.287,.066),Deco.CLOTH,Stage.BEADS[(i+1)%4])
		b.star(Vector3(p.x,-.211,-2.379),.096,Deco.STRAW)
	for j in 4:
		b.box(Vector3(.0,.16,-2.184+j*.059),Vector3(6.19,.027,.021),Deco.METAL,Deco.GOLD)
	b.bake(self,paint,"HotWax")
	guest_actor(r,0,"lida",Vector3(-.818,-.952,-1.431),-2.587,Stage.MAGENTA,Deco.INDIGO,37)
	house_actor(r,Vector3(.802,-.949,-1.431),2.65)
	_console(b)
	for j in 2:
		_record(b,j)
	b.finish(self,paint)
	light(Vector3(.0,1.044,.837),Deco.IVORY,3.294,.626)
	for j in 2:
		var s:=j*2.-1.
		light(Vector3(s*.977,.886,-.512),SIDES[j],2.173,.727)


func _console(b:Stage) -> void:
	b.box(Vector3(.0,.032,.028),Vector3(1.581,.073,.688),Deco.TIMBER,Deco.OAK)
	b.box(Vector3(.0,.058,.027),Vector3(1.537,.044,.668),Deco.METAL,SLATE)
	for j in 2:
		var side:=j*2.-1.
		b.box(Vector3(side*.754,.08,.024),Vector3(.011,.014,.654),Deco.METAL,Deco.GOLD)
		b.box(Vector3(.0,.082,.024+side*.316),Vector3(1.503,.013,.009),Deco.METAL,Deco.GOLD)
		for i in 3:
			var x:=side*(.048+i*.282)
			var p:=Vector3(x,.098,.311)
			for k in 2:
				b.box(p+Vector3(.0,.0,k*.012),Vector3(.128,.006,.006),Deco.METAL,ALUMINIUM)
		for k in 5:
			var press:=Vector3(side*.118,.103,k*.076-.147)
			b.disc(press,.026,.033,Deco.DARK,Deco.METAL,12)
			b.disc(press+Vector3.UP*.016,.021,.004,ALUMINIUM,Deco.METAL,14)
			b.box(press+Vector3(.0,.022,.008),Vector3(.005,.003,.015),Deco.NEON,SIDES[j])
		for k in 5:
			var y:=k*.019+.081
			b.box(Vector3(side*.621,y,-.184),Vector3(.022,.017,.041),Deco.METAL,Deco.INDIGO)
		for k in 3:
			var button:=Vector3(side*(.558+k*.067),.095,.284)
			b.box(button,Vector3(.056,.026,.048),Deco.NEON,Stage.BEADS[(k+j)%4])
		b.box(Vector3(side*.684,.082,.007),Vector3(.019,.015,.384),Deco.CLOTH,Deco.LICORICE)
		for k in 17:
			b.box(Vector3(side*.717,.086,.006-.18+.0225*k),Vector3(.021,.009,.004),Deco.PAGE,Deco.IVORY)
		b.disc(Vector3(side*.713,.089,-.242),.024,.019,Deco.CORAL,Deco.GLAZE)
		b.bake(self,paint,"Master")
		var rpm:=Deco.item(self,"Pitch%d"%j)
		b.box(Vector3.ZERO,Vector3(.079,.031,.034),Deco.METAL,ALUMINIUM)
		b.box(Vector3.UP*.016,Vector3(.067,.004,.006),Deco.NEON,SIDES[j])
		b.bake(rpm,paint,"Rail")
		levels.append(rpm)
	for k in 5:
		var x:=(k-2)*.032
		b.box(Vector3(x,.084,-.009),Vector3(.024,.011,.354),Deco.CLOTH,Deco.LICORICE)
		b.bake(self,paint,"Graph")
		var meter:=Deco.item(self,"Level%d"%k,Vector3(x,.092,.149))
		for i in 12:
			var tint:=Stage.CYAN if i<7 else Deco.STRAW if i<10 else Stage.MAGENTA
			b.box(Vector3(.0,.0,-i*.028),Vector3(.021,.009,.022),Deco.NEON,tint)
		b.bake(meter,paint,"Lights")
		meters.append(meter)
	b.box(Vector3(.0,.086,.227),Vector3(.26,.007,.021),Deco.SOLID,Deco.LICORICE)
	for i in 13:
		b.box(Vector3((i-6)*.018,.087,.256),Vector3(.004,.006,.021),Deco.SOLID,Deco.IVORY)
	b.bake(self,paint,"Blend")
	fader=Deco.item(self,"BlendRail")
	b.box(Vector3(.0,.0,.0),Vector3(.037,.039,.079),Deco.METAL,ALUMINIUM)
	b.box(Vector3(.0,.021,.0),Vector3(.008,.005,.07),Deco.SOLID,Deco.INDIGO)
	b.bake(fader,paint,"Knob")
	groove=Deco.item(self,"CuePoint")
	b.rim(Vector3.ZERO,1.,.054,Deco.STRAW,Deco.BULB,false,84)
	b.bake(groove,paint,"Guide")
	pointer=Deco.item(self,"CueRing")
	b.rim(Vector3.ZERO,.047,.006,Deco.IVORY,Deco.BULB,false,32)
	b.bake(pointer,paint,"Moving")


func _record(b:Stage,i:int) -> void:
	var col:Color=SIDES[i]
	var side:=i*2.-1.
	var p:Vector2=Vinyl.CENTERS[i]
	var center:=Vector3(p.x,.0,p.y)
	var pivot:=Vector3(side*.668,.131,-.227)
	b.disc(center+Vector3.UP*.096,.267,.037,ALUMINIUM,Deco.METAL,60)
	b.disc(center+Vector3.UP*.111,.257,.011,Deco.LICORICE,Deco.METAL,64)
	b.disc(pivot,.057,.078,ALUMINIUM,Deco.METAL,22)
	b.disc(pivot+Vector3.UP*.046,.039,.021,Deco.DARK,Deco.METAL,18)
	b.bake(self,paint,"Deck%d"%i)
	var vinyl:=Deco.item(self,"Platter%d"%i,center+Vector3.UP*.123)
	b.disc(Vector3.ZERO,.249,.013,Deco.LICORICE,Deco.RECORD,72)
	for ring in 14:
		var width:=.0032 if ring%5==0 else .0012
		b.rim(Vector3.UP*.007,.096+.0107*ring,width,Deco.INDIGO,Deco.METAL,false,64)
	for n in 4:
		var at:=Vector3(.0,.009,Vinyl.RADII[n])
		b.rim(Vector3.UP*.008,Vinyl.RADII[n],.005,col.darkened(.44),Deco.RECORD,false,76)
		b.star(at,.008,col,4,false)
	b.disc(Vector3.UP*.008,.083,.009,col,Deco.CLOTH,34)
	b.rim(Vector3.UP*.014,.071,.004,Deco.IVORY,Deco.BULB,false,34)
	b.disc(Vector3.UP*.019,.009,.029,Deco.GOLD,Deco.METAL,12)
	Deco.text(vinyl,Vector3(.0,.014,-.034),"БРОД",.021,.104,Deco.IVORY,Vector3(-PI*.5,.0,.0))
	b.box(Vector3(.0,.012,.166),Vector3(.015,.004,.159),Deco.NEON,col)
	b.star(Vector3(.0,.015,.209),.034,Deco.IVORY,3,false,PI*.5)
	b.bake(vinyl,paint,"Grooves")
	records.append(vinyl)
	var arm:=Deco.item(self,"Stylus%d"%i,pivot)
	b.rod(Vector3(.0,.032,-.063),Vector3(.0,.032,STYLUS-.035),.011,Deco.GOLD,Deco.METAL,10)
	b.rod(Vector3(.0,.032,-.074),Vector3(.0,.032,-.026),.025,ALUMINIUM,Deco.METAL,14)
	b.box(Vector3(.0,.031,STYLUS-.008),Vector3(.037,.033,.073),Deco.METAL,Deco.DARK)
	b.box(Vector3(.0,.046,STYLUS),Vector3(.028,.009,.044),Deco.NEON,col)
	b.rod(Vector3(.0,.019,STYLUS),Vector3(.0,.003,STYLUS),.006,Deco.IVORY)
	b.bake(arm,paint,"Cartridge")
	arms.append(arm)
	needles.append(Deco.item(arm,"Diamond",Vector3(.0,.003,STYLUS)))


func _set_arm(r:Vinyl,i:int,dt:float) -> void:
	var on:=r.phase=="play" and i==r.side
	var center:Vector2=Vinyl.CENTERS[i]
	var origin:=Vector2(arms[i].position.x,arms[i].position.z)
	var d:=center-origin
	var radius:=.175
	var lift:=.0
	if on:
		radius=lerpf(Vinyl.RADII[0],Vinyl.RADII[-1],r.hand/3.)
		lift=.037*(1.-r.drop)
	var distance:=d.length()
	var offset:=acos(clampf((distance*distance+STYLUS*STYLUS-radius*radius)/(2.*distance*STYLUS),-1.,1.))
	var angle:=atan2(d.x,d.y)+offset*(i*2.-1.)
	var fraction:=1. if not warmed else 1.-exp(-dt*17.)
	_arm_angle[i]=lerp_angle(_arm_angle[i],angle,fraction)
	_heights[i]=lerpf(_heights[i],lift,fraction)
	arms[i].rotation.y=_arm_angle[i]
	arms[i].position.y=.131+_heights[i]
	levels[i].position=Vector3((i*2.-1.)*.684,.113,.011-.291*(r.motor-1. if on else .0))
	if on and r.mode in ["seek","drop"]:
		groove.visible=true
		groove.position=Vector3(center.x,.141,center.y)
		groove.scale=Vector3.ONE*Vinyl.RADII[r.target]
		pointer.visible=true
		pointer.position=to_local(needles[i].global_position)+Vector3.UP*.052


func animate(turn:Turn,dt:float) -> void:
	var r:=turn as Vinyl
	var sway:=.0 if reduced else .057*sin(elapsed*.692)
	paint.set_shader_parameter("spin",elapsed*.189)
	if r.phase=="play":
		pose(Vector3(.0,1.329,.774),Vector3(.0,.1,.038),37.694)
	else:
		pose(Vector3(sway,.69,1.623),Vector3(.0,.226,-.326),36.57)
	for j in cast.size():
		cast[j].dance(beat*.674,j%2==1)
	fader.position=Vector3((r.cross-.5)*.226,.106,.228)
	groove.hide()
	pointer.hide()
	for i in 2:
		records[i].rotation.y=r.clocks[i]
		_set_arm(r,i,dt)
	for i in meters.size():
		meters[i].scale.z=clampf(.628+.26*pulse+.109*sin(beat*PI+i*1.47),.167,1.)


func interaction(p:Vector2) -> Vector2:
	return floor_point(p,.14)

