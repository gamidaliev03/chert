extends Node3D

## Shoes, armrests and steering grips are solved in vehicle space. Everything
## below, including a seated passenger's legs, uses the actors from the street.
const Actor:=preload("res://characters/street_skin.gd")
const IK:=preload("res://characters/street_reach.gd")
const Cabin:=preload("cabin.gd")
const B:=Cabin.B
const Ride:=Cabin.Ride
const UP:=Vector3.UP
const Z:=Vector3.BACK
const X:=Vector3.RIGHT
const COATS:=[Color("#864972"),Color("#1d747a"),Color("#c0723e"),Color("#ad3542"),Color("#477bb4")]
const JEANS:=[Color("#58395a"),Color("#273950"),Color("#3d585b"),Color("#563c47"),Color("#2a4a6d")]
const HAIR:=[Color("#c6bdab"),Color("#603222"),Color("#543523"),Color("#3d2c24"),Color("#7b3d24")]
const ANKLE:=.0805
const HIP:=.129
var paint:Material
var driver:Actor
var hero:Actor
var guests:Array[Actor]=[]
var riders:Array[Actor]=[]
var pockets:Array[Node3D]=[]
var shoes:Array[Node3D]=[]
var cheeks:Array[Node3D]=[]
var sleepy:Node3D
var panic:=.0
var cheer:=.0
var handshake:=.0
var stir:=.0
var time:=.0
var pin_gap:=.0
var driver_gap:=.0
var foot_gap:=.0
var hip_gap:=.0
var foot_y:=.0
var balance:=.0
var pinned:=0
var goal:=Vector3.INF
var _quiet:=false
var _last_hands:={}
var weight:=.0
var active_guest:Actor


func build(palette:Material,r:Ride)->void:
	paint=palette
	_quiet=r.reduced
	name="Passengers"
	for i in 5:
		var p:=r.party.people[i]
		var guest:=_actor(str(p.face),"Seat"+str(i+1),i,str(p.id),int(p.age))
		guest.position=Vector3(-B.X,.0,B.bay(i))
		guest.rotation.y=-PI*.5
		guests.append(guest)
		_accessories(guest,i)
	hero=_actor("hero","Artyom",5,"hero",27)
	hero.position=Vector3(B.X,.0,B.bay(.0))
	hero.rotation.y=PI*.5
	driver=_actor("driver_kostya","Kostya",6,"driver_kostya",45)
	driver.position=Cabin.DRIVER
	active_guest=guests[0]


func _actor(model:String,label:String,seat:int,id:String,age:int)->Actor:
	var a:=Actor.new()
	add_child(a)
	a.name=label
	a.collision_mask=0
	a.collision_layer=0
	a.set_person_solid(false)
	a.setup(model)
	var skin:={}
	if seat<5:
		a.personality("minibus/"+id,age)
		skin={"coat":COATS[seat],"jeans":JEANS[seat],"hair":HAIR[seat],"uniform":seat==1}
	a.batch_street_rig(skin if not Ride.Party.KNOWN.has(id) or id=="galya" else {})
	a.pose(.0,true,.0)
	riders.append(a)
	for side in 2:
		var sole:=B.node(self,label+"Contact"+str(side))
		var b:=B.new()
		b.dark(Vector3(.0,.0,-.029),.251,.401,.76)
		b.shade(sole)
		shoes.append(sole)
	return a


func _accessories(a:Actor,i:int)->void:
	var b:=B.new()
	var chest:=a._chest
	var head:=a._head
	match i:
		0:
			# Rosy bow, knitted band and a small gold brooch.
			b.ball(.0,.226,.015,.201,.065,.179,B.RED,B.CLOTH,12)
			for side:float in [-1.,1.]:
				b.ball(.145*side,.151,.065,.046,.099,.11,B.RED,B.CLOTH)
				b.ball(.157*side,.082,-.017,.019,.024,.021,B.GOLD,B.METAL)
			b.daisy(Vector3(-.108,.214,-.127),.051,B.CREAM)
			b.bake(head,paint,"Headscarf")
			b.ball(.0,.361,.0,.204,.077,.167,B.SEA,B.CLOTH,12)
			b.beam(Vector3(-.12,.411,-.112),Vector3(.059,.066,-.216),.089,B.SEA,.056,B.CLOTH)
			b.beam(Vector3(.15,.411,-.112),Vector3(-.043,.111,-.201),.078,B.SEA,.052,B.CLOTH)
			b.daisy(Vector3(.0,.222,-.212),.047,B.GOLD)
		1:
			b.ball(.0,.227,.023,.181,.061,.155,B.DEPTH,B.CLOTH,12)
			b.ball(.0,.202,-.131,.151,.017,.103,B.DEPTH,B.CLOTH,11)
			b.piece(.0,.222,-.135,.081,.047,.019,B.GOLD,B.METAL)
			b.bake(head,paint,"TicketCap")
			b.beam(Vector3(.132,.405,-.105),Vector3(-.184,-.03,-.206),.046,B.BRASS,.023,B.TIMBER)
			b.bevel(Vector3(.108,.236,-.17),Vector3(.125,.076,.027),.012,B.CREAM)
			b.piece(.099,.241,-.188,.087,.009,.008,B.RED)
			b.piece(.092,.225,-.188,.068,.009,.008,B.BLUE)
		2:
			b.ball(.0,.245,.031,.182,.074,.164,B.GOLD,B.CLOTH,10)
			b.ball(-.076,.206,-.113,.122,.024,.114,B.BRASS,B.CLOTH)
			b.ball(.042,.302,.084,.048,.051,.047,B.RED,B.CLOTH)
			sleepy=B.node(head,"Nightcap")
			b.bake(sleepy,paint,"PomPom")
			b.ball(.0,.385,.017,.192,.061,.181,B.DENIM,B.CLOTH,10)
			b.beam(Vector3(-.12,.341,-.112),Vector3(-.036,.13,-.181),.071,B.DENIM,.052,B.CLOTH)
		3:
			for side:float in [-1.,1.]:
				b.beam(Vector3(.136*side,.417,-.087),Vector3(.128*side,.043,-.163),.041,B.INK,.016,B.CLOTH)
				b.ball(side*.048,.341,-.143,.054,.042,.023,B.GOLD,B.CLOTH)
			b.ball(.0,.342,-.149,.032,.036,.031,B.RED,B.CLOTH)
			b.bake(chest,paint,"Braces")
			b.rod(Vector3(.0,.228,.014),Vector3(.0,.315,.018),.167,B.INK,B.CLOTH,14,.144)
			b.ball(.0,.229,-.007,.205,.018,.182,B.RUBBER,B.CLOTH,12)
			b.bake(head,paint,"BandHat")
		_:
			for s:float in [-1.,1.]:
				b.beam(Vector3(.14*s,.409,-.109),Vector3(.011*s,.218,-.212),.021,B.GOLD,.019,B.CLOTH)
			b.bevel(Vector3(.0,.167,-.181),Vector3(.14,.129,.031),.009,B.SEA)
			b.piece(.0,.174,-.201,.106,.082,.011,B.CREAM)
			b.ball(.0,.172,-.217,.027,.025,.015,B.RED)
	b.bake(chest,paint,"Lapel")
	# A conspicuous concert prop, sewn on like an animal in a puppet show.
	var pouch:=B.node(chest,"FairPocket",Vector3(.118,.17,-.154))
	pockets.append(pouch)
	b.bevel(Vector3.ZERO,Vector3(.143,.119,.047),.019,B.CARD[(i+1)%5],B.CLOTH)
	b.piece(.0,.043,-.028,.15,.019,.016,B.CREAM,B.CLOTH)
	b.stitches(Vector3(-.047,-.044,-.024),Vector3(.052,-.044,-.024),.006,B.LEMON,6)
	b.bake(pouch,paint,"Patch")
	var eyes:=B.node(pouch,"Peep",Vector3(.0,.051,-.006))
	for side:float in [-1.,1.]:
		b.ball(.028*side,.021,.0,.027,.027,.023,B.SPRING)
		b.ball(.028*side,.023,-.016,.018,.018,.013,B.MILK)
		b.ball(.028*side,.023,-.024,.009,.01,.009,B.INK)
	b.bake(eyes,paint,"FrogEyes")
	cheeks.append(eyes)


func speaker(id:String)->Actor:
	match id:
		"seat","gift":return guests[0]
		"punch":return guests[1]
		"nap":return guests[2]
		"song","band":return guests[3]
		"lens_f","lens_m":return guests[4]
		"dare","call","call_m","dare_f":return active_guest
	return driver


func react(code:String)->void:
	match code:
		"memory":
			active_guest.silent_reaction(2.42,"curious")
			hero.silent_reaction(1.31,"shy")
		"alarm","bonk":
			panic=1.
			active_guest.silent_reaction(1.38,"angry")
			hero.silent_reaction(1.17,"shy")
		"puff","coin","ding","punch","solve","photo":
			cheer=.79
			active_guest.silent_reaction(1.56,"kind")
			hero.silent_reaction(1.17,"kind")
		"swish","miss","spill","sprout":
			stir=.42
			hero.silent_reaction(.62,"curious")
		"note1","note2","note3","wrong":
			handshake=.29
			for a in guests:
				a.silent_reaction(.47,"kind" if code!="wrong" else "shy")


static func socket(hand:int)->Vector3:
	return Vector3(.011 if hand else -.011,-.295,-.038)


func palm(a:Actor,hand:int)->Vector3:
	return to_local(a._elbows[hand].to_global(socket(hand)))


func grip(a:Actor,hand:int,point:Vector3,weight_in:=1.,required:=true)->Vector3:
	var s:=2.*hand-1.
	var pole:=a.global_basis*Vector3(s*.98,-.78,.349)
	IK._aim(a._arms[hand],a._elbows[hand],socket(hand),to_global(point),pole,weight_in)
	var actual:=palm(a,hand)
	if required and weight_in>.999:
		pinned+=1
		var gap:=actual.distance_to(point)
		if a==driver:
			driver_gap=maxf(driver_gap,gap)
		else:
			pin_gap=maxf(pin_gap,gap)
		_last_hands[a.name+str(hand)]=gap
	return actual


func _leg(a:Actor,i:int,chair:int,aim:Vector3,foot_basis:Basis,lift:float)->void:
	var foot:=a._feet[i]
	var side:=2.*i-1.
	var target:=aim+UP*(lift+ANKLE*a._hips.get_parent_node_3d().global_basis.y.length())
	var pole:=a.global_basis*Vector3(.087*side,.0,-1.)
	IK._aim(a._legs[i],a._knees[i],foot.position,to_global(target),pole,1.)
	foot.global_basis=foot_basis.scaled_local(a._hips.get_parent_node_3d().global_basis.get_scale())
	var contact:=to_local(foot.to_global(Vector3(.0,-ANKLE,.0)))
	foot_gap=maxf(foot_gap,contact.distance_to(aim+UP*lift))
	foot_y=minf(foot_y,contact.y)
	if a==hero:
		balance=minf(balance,contact.y)
	var shadow:=shoes[chair*2+i]
	shadow.position=Vector3(contact.x,.005,contact.z)
	shadow.rotation.y=foot_basis.get_euler().y
	shadow.scale=Vector3.ONE*(1.-lift*3.1)


func _seat(a:Actor,chair:int)->void:
	var hips:=a._hips
	var y_scale:=hips.get_parent_node_3d().global_basis.y.length()
	hips.position=Vector3(.0,B.TOP/y_scale+HIP,.0)
	hips.rotation=Vector3.ZERO
	hip_gap=maxf(hip_gap,absf(to_local(hips.to_global(Vector3.DOWN*HIP)).y-B.TOP))
	for hand in 2:
		var side:=2.*hand-1.
		var position_local:=a.position+a.basis*Vector3(side*.118,.0,-.363)
		if a==driver:
			position_local+=Vector3(.0,.0,.067)
		_leg(a,hand,chair,position_local,a.global_basis.rotated(UP,-.115*side),.0)


func _walk(r:Ride)->void:
	var a:=hero
	var f:=clampf(r.age/r.span,.0,1.)
	var rise:=r.cross
	var distance:float=absf(r.end-r.start)*B.STEP
	var to_front:=signf(r.end-r.start)
	var steps:=maxi(2,ceili(distance/.662))
	var phase:=r.pace*steps
	var seated:=B.TOP/a._hips.get_parent_node_3d().global_basis.y.length()+HIP
	var angle:=smoothstep(.035,.23,f)*(1.-smoothstep(.77,.965,f))
	a.rotation.y=PI*.5*(1.-angle*to_front)
	a.position.x=lerpf(B.X,.087,smoothstep(.0,.8,rise))
	a.position.z=B.bay(r.bay)
	a._hips.position=Vector3(.0,lerpf(seated,.835-.019*cos(phase*TAU*2.),rise),.0)
	a._hips.rotation=Vector3.ZERO
	a._chest.rotation.x-=sin(rise*PI)*.235
	var stride_dir:=Basis(UP,.0 if to_front>.0 else PI)
	for i in 2:
		var side:=2.*i-1.
		# A shoe is locked in the aisle throughout the support interval.
		# Only the swinging ankle advances, then it touches down on the tread.
		var p:=phase+float(i)*.5
		var k:=floorf(p)+smoothstep(.25,.75,fposmod(p,1.))-float(i)*.5
		var foot_pos:=Vector3(.087,.0,B.bay(r.start)-k*distance/steps*to_front)+stride_dir*X*(side*.107)
		var swing:=sin(PI*smoothstep(.25,.75,fposmod(p,1.)))
		var chair_pos:=Vector3(B.X-.363,.0,B.bay(r.bay)-side*.118)
		var order:=i if to_front>.0 else 1-i
		var change:=order*.099
		var leg_phase:=smoothstep(.012+change,.109+change,f)*(1.-smoothstep(.891-change,.988-change,f))
		var goal_pos:=chair_pos.lerp(foot_pos,leg_phase)
		var lift:=.071*maxf(.0,swing)*smoothstep(.209,.262,f)*(1.-smoothstep(.738,.791,f))
		lift+=.034*sin(leg_phase*PI)
		_leg(a,i,5,goal_pos,a.global_basis.rotated(UP,-.115*side*(1.-rise)),lift)


func _rest(a:Actor,index:int,mode:String,busy:bool)->void:
	var amount:=.057*sin(time*1.83+index)
	var watch:=index!=2 or mode=="play"
	for j in 2:
		var side:=2.*j-1.
		var wave:=.0
		var offset:=.0
		if not busy and a!=hero:
			if watch:
				wave=cheer*.12+panic*.15
			if index==3 or mode=="return":
				wave+=.29*handshake
				offset=sin(time*14.5+j*PI)*.033
		var grip_point:=a.position+a.basis*Vector3(side*(.179+offset),.599+wave+amount*.2,-.325-.11*wave)
		if a==hero and mode=="walk":
			grip_point=grip_point.lerp(a.position+a.basis*Vector3(side*.267,.761,-.211+side*.123*sin(time*9.441)),weight)
		grip(a,j,grip_point,1.,false)


func begin(r:Ride,cabin:Cabin,dt:float,steer:float)->void:
	time+=dt
	cheer=maxf(.0,cheer-dt)
	panic=maxf(.0,panic-dt)
	stir=maxf(.0,stir-dt)
	handshake=maxf(.0,handshake-dt)
	pin_gap=.0
	driver_gap=.0
	hip_gap=.0
	foot_gap=.0
	foot_y=.0
	balance=INF
	pinned=0
	_last_hands.clear()
	active_guest=guests[r.selected]
	var busy:=r.mode in ["play","return","caught","present","offer","give"]
	weight=r.cross
	var roll:=steer*(.136 if not _quiet else .034)
	var dance:bool=r.view!=null and r.view.kind=="song"
	var timer:float=r.view.clock if r.view else time
	var on_air:=dance or r.parcel in ["camera","print"]
	var gift:=r.mode=="return" and r.delivery=="help"
	for index in riders.size():
		var a:=riders[index]
		var mine:=a==hero
		var selected:=mine or a==active_guest
		if index<5:
			# Near-camera seats beyond the cutaway are also hidden by Cabin.
			var ahead:=not busy or index>=r.selected
			a.visible=ahead
			shoes[index*2].visible=ahead
			shoes[index*2+1].visible=ahead
		if mine and r.mode!="walk":
			a.position=Vector3(B.X,.0,B.bay(r.bay))
			a.rotation.y=PI*.5
		if a==driver:
			a.set_meta("look_at_point",to_global(Vector3(.56*steer,.943,-5.416)))
		elif selected and goal.is_finite() and busy:
			a.set_meta("look_at_point",to_global(goal))
		else:
			var focus:=Vector3(-B.X,.954,B.bay(r.bay)) if mine else Vector3(B.X,1.002,B.bay(r.bay))
			a.set_meta("look_at_point",to_global(focus))
		a.pose(.0,true,dt)
		if mine and r.mode=="walk":
			_walk(r)
		else:
			_seat(a,index)
		a._chest.rotation.z+=roll*(1. if mine else -1.)
		if a==driver:
			a._chest.rotation.x-=.091
			a._head.rotation.y+=.11*steer
			for j in 2:
				var grip_on_wheel:=Vector3((2.*j-1.)*.201,.081,.0)
				grip(a,j,to_local(cabin.steering.to_global(grip_on_wheel)))
			continue
		if index<5:
			cheeks[index].visible=r.party.available(index) and not (selected and r.mode=="offer")
			cheeks[index].position.y=.041+.015*maxf(.0,sin(time*2.7+index))
			pockets[index].rotation.z=sin(time*4.+index)*.068
		if not mine and index==2:
			var asleep:=r.party.helped.size()<=2 and not (busy and selected)
			stir=clampf(stir,.0,.76)
			var slump:=(.085+.053*sin(time*2.23)) if asleep else .0
			a._chest.rotation.x-=slump
			a._head.rotation.x-=slump*.634
			a._head.rotation.z+=slump*1.655
			sleepy.rotation.z=-.045+slump*.219
		if selected and r.mode in ["present","offer","give"]:
			a._chest.rotation.x-=.21 if mine else .274
		elif selected and busy:
			a._chest.rotation.x-=.151 if mine else .218
			if gift:
				a._chest.rotation.x-=.112*smoothstep(.11,.65,r.age)
			if r.view.kind=="photo" and mine and (not gift or r.age<=(.171 if _quiet else .23)):
				a._chest.rotation.y-=1.151
				a._head.rotation.y=-.381
			if r.view.kind=="catch" and mine:
				a._chest.rotation.x-=.112*maxf(.0,-r.view.x)
			if r.view.kind=="fight":
				a._chest.rotation.x+=.162
				var shove:=r.view.tip if r.view.tip!=.0 else 0.
				if (shove>0. and mine) or (shove<0. and not mine):
					# The pillow compresses before the shoulders recoil.
					var since:=.29-r.view.flash if r.mode=="play" else r.age
					var recoil:=sin(PI*clampf(since/.328,.0,1.))
					a._chest.rotation.x+=.388*recoil
					a._head.rotation.x+=.212*recoil
				else:
					a._chest.rotation.x-=.226*clampf(r.view.x if mine else r.view.flying,.0,1.)
			elif r.mode=="caught":
				a._head.rotation.z+=.14*sin(time*8.)*(1. if mine else -1.)
		if on_air and not _quiet:
			a._head.rotation.z+=.064*sin(timer*7.87+index*.38)
			a._chest.rotation.z+=.053*sin(timer*7.87+index*.639)
			a._head.rotation.x+=handshake*.411
		_rest(a,index,r.mode,busy and selected)


func finish()->void:
	for a in riders:
		a._sync_pose()
