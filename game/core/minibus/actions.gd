extends Node3D

## Rigid handles, moving props and gaze targets all live in the bus frame.
## No screen-facing substitute is used for the objects in a passenger's hands.
const Cast:=preload("cast.gd")
const Ride:=Cast.Ride
const B:=Cast.B
const Actor:=Cast.Actor
const Game:=Ride.Game
const Props:=preload("props.gd")
const X:=Vector3.RIGHT
const U:=Vector3.UP
const Z:=Vector3.BACK
const PARKED:=["pies","punch","catch","song","camera"]
const POSE:=[.697,.694,.716,.797,.736]
const SCALE:=[.665,.621,.936,.768,.933]
const GRIP:=[.383,.374,.193,.346,.134]
const MOMENT:=[.012,-.036,-.03,.0,.0]
const EDGES:={"pie":.088,"print":.121,"score":.093,"ticket":.103,"film":.053}
var cast:Cast
var pieces:={}
var props:Props
var station:Array[Node3D]=[]
var confetti:Array[Node3D]=[]
var hanger:Node3D
var cue_target:=Vector3.ZERO
var press:=.0
var recoil:=.0
var rasp:=.0
var age:=.0
var _impact:=Vector3.ZERO
var _fly:=.0
var _puff:=false
var _z:=.0
var _quiet:=false


func build(material:Material,players:Cast,quiet:bool)->void:
	name="AtArmsLength"
	props=Props.new(material)
	cast=players
	_quiet=quiet
	for key:String in ["pies","pie","punch","ticket","catch","score","song","camera","film","print","wallet","frog",
		"left","right","candy","phone","coin"]:
		var thing:=props.make(self,key)
		thing.visible=false
		pieces[key]=thing
	for i in 5:
		var duplicate:Node3D=pieces[PARKED[i]].duplicate()
		duplicate.name="OnLap"+str(i)
		add_child(duplicate)
		station.append(duplicate)
	duplicate_setup()
	for i in (5 if _quiet else 13):
		var g:=props.make(self,"star" if i%4==0 else "feather")
		g.visible=false
		confetti.append(g)
	var b:=B.new()
	hanger=B.node(self,"Coil")
	b.line(Vector3.ZERO,U*.18,.006,B.BRASS)
	for j in 16:
		var a:=TAU*j/4.
		var e:=TAU*(j+1)/4.
		b.line(Vector3(cos(a)*.017,.18*j/16.,sin(a)*.017),Vector3(cos(e)*.017,.18*(j+1)/16.,sin(e)*.017),.004,B.DEPTH)
	b.bake(hanger,material,"Compression")
	hanger.hide()


func duplicate_setup()->void:
	station[0].get_node("Rolling").position=Vector3(.0,.078,.072)
	station[0].get_node("Shade").position.z=.071
	for i in 3:
		station[1].get_node("Hole"+str(i)).hide()
		station[2].get_node("Drop"+str(i)).hide()
	station[1].get_node("Slider").position.x=-.095
	_play_notes(station[3],.0,-1)


func _prop(key:String,pos:Vector3,rot:=Vector3.ZERO,amount:=1.)->Node3D:
	var item:Node3D=pieces[key]
	item.visible=true
	item.transform=Transform3D(Basis.from_euler(rot).scaled_local(Vector3.ONE*amount),pos)
	return item


func _lap(guest:int,shift:=.0)->void:
	var item:=station[guest]
	var actor:=cast.guests[guest]
	item.visible=true
	var y:=float(POSE[guest])
	var slide:=.0
	if guest==3:
		slide=.013*sin(age*2.9)
		y+=slide
		_play_notes(item,.035*sin(age*2.9),-1)
	var depth_z:=B.bay(guest)
	var wanted:=Vector3(-.436,y,depth_z)
	var rotation_y:=PI*.5 if guest not in [2] else .0
	item.transform=Transform3D(Basis(U,rotation_y).scaled_local(Vector3.ONE*float(SCALE[guest])),wanted)
	for hand in 2:
		var side:=1.-2.*hand
		var grip_at:=Vector3(side*float(GRIP[guest]),float(MOMENT[guest]),.0)
		if guest==2:
			grip_at=Vector3(-.139,-.023,-side*.192)
		if guest==3:
			grip_at.x=side*(.346+.035*sin(age*2.9))
		cast.grip(actor,hand,item.transform*grip_at,1.-shift if hand==1 else 1.)


func _carry_point(r:Ride)->Vector3:
	var step:=r.cross
	var y:=lerpf(.764,1.051,step)
	return cast.hero.position+cast.hero.basis*Vector3(-.184,y,-.30)


func _parcel(key:String)->float:
	match key:
		"film":return 1.041
		"pie":return .921
		"print":return .82
	return 1.


func _carry(r:Ride)->void:
	if r.parcel.is_empty():
		return
	var pt:=_carry_point(r)
	var yaw:=cast.hero.rotation.y-PI*.5
	var dir:=cast.hero.basis*Vector3.FORWARD
	cast.grip(cast.hero,0,pt)
	_prop(r.parcel,pt+dir*.036+U*.037,Vector3(-.148,yaw,.046),_parcel(r.parcel))


func _grip(a:Actor,n:Node3D,hand:int,local:Vector3)->void:
	cast.grip(a,hand,n.transform*local)


func _both(n:Node3D,granny:float,hero:float,y:float,z:float)->void:
	for i in 2:
		var side:=2.*i-1.
		_grip(cast.active_guest,n,i,Vector3(granny,y,side*z))
		_grip(cast.hero,n,i,Vector3(hero,y,-side*z))


func _pies(m:Game)->void:
	var tilt:=-.33*(m.roll+.64*m.spring)
	var p:=_prop("pies",Vector3(.0,.788+sin(age*4.)*.009,_z),Vector3(.0,.0,tilt))
	var item:=p.get_node("Rolling") as Node3D
	var fall:=.0
	if not m.good:
		fall=clampf((.302-m.flash)*3.,.0,1.)
	item.position=Vector3(.269*m.x,.076+.082*sin(fall*PI),.076+.039*fall)
	item.rotation.z=-m.x*1.264+fall
	p.get_node("Shade").position=Vector3(item.position.x,.0,.072)
	_both(p,-.383,.383,.011,.116)
	cast.goal=p.transform*item.position
	cue_target=p.transform*Vector3(.0,.105,.219)


func _punch(m:Game)->void:
	var base:=_prop("punch",Vector3(.0,.761,_z),Vector3(-.087,.0,.0))
	var slide:=base.get_node("Slider") as Node3D
	var pin:=base.get_node("Target") as Node3D
	var down:=.067*sin(clampf(press/.27,.0,1.)*PI)
	slide.position=Vector3(.257*m.x,-down,.0)
	pin.position=Vector3(.257*m.target,.0,.0)
	for j in 3:
		var mark:=base.get_node("Hole"+str(j)) as Node3D
		mark.visible=m.progress>j
		mark.position=Vector3(.257*float(Game.LANES[m.pattern][j]),.035,.0)
	pin.visible=m.progress<3 and m.ready()
	for i in 2:
		_grip(cast.active_guest,base,i,Vector3(-.39,-.032,(2.*i-1.)*.166))
	_grip(cast.hero,base,0,Vector3(.389,-.069,.146))
	_grip(cast.hero,base,1,slide.position+Vector3(.334,.179,.0))
	cast.goal=base.transform*(slide.position+U*.122)
	cue_target=base.transform*(pin.position+Z*.154)


func _catch(m:Game)->void:
	var basket:=_prop("catch",Vector3(.122+.245*m.x,.762+.13*m.charge,_z),Vector3(.0,.0,-.046*m.v))
	for i in 2:
		_grip(cast.hero,basket,i,Vector3(.162,-.023,(1.-2.*i)*.193))
	var item:=mini(2,m.progress)
	if m.good and not m.ready():
		item=maxi(0,m.progress-1)
	var wanted:=.124+.245*m.target
	var airborne:=m.ready() or not m.good
	var t:=clampf(1.-m.y,.0,1.)
	var fade:=smoothstep(.0,.53,m.age)
	var origin:=Vector3(-.829,1.718,_z-.144)
	var toward:=Vector3(wanted,1.436,_z-.036)
	var at:=origin.lerp(toward,fade)
	at.y=.805+m.y*.64+sin(fade*PI)*.063+.274*(1.-fade)
	at.x=lerpf(at.x,wanted,smoothstep(.17,.72,t))
	if not airborne:
		at=basket.position+U*.069
	elif not m.ready():
		var shake:=1.-m.flash/.29
		at.y-=.224*shake
		at.z+=.159*shake
	for j in 3:
		var item_node:=basket.get_node("Drop"+str(j)) as Node3D
		item_node.visible=j==item
		if j!=item:
			continue
		var flip:=t*TAU*(.29 if _quiet else 1.)*(.0 if not airborne else 1.)
		var angle:=Vector3(flip+(.85 if j==0 else .0),flip*.41,.103*sin(age*7.))
		item_node.transform=basket.transform.affine_inverse()*Transform3D(Basis.from_euler(angle),at)
	cast.goal=at
	cue_target=Vector3(wanted,.786,_z+.114)


func _play_notes(n:Node3D,extra:float,note:int)->void:
	var a:=.222+extra
	n.get_node("Left").position.x=-a
	n.get_node("Right").position.x=a
	n.get_node("Bellows").scale.x=(a-.076)/.156
	for i in 3:
		var key:=n.get_node("Key"+str(i)) as Node3D
		key.position=Vector3((i-1)*.109,.0,.124+(.027 if i==note else .0))
		key.scale=Vector3.ONE*(1.28 if note==i else 1.)


func _song(m:Game)->void:
	var extra:=.042*sin(age*3.54)+.116*rasp
	var active:=1+int(m.target)
	var item:=_prop("song",Vector3(.0,.841+sin(age*4.)*.011,_z),Vector3(-.056,.0,.049*sin(age*4.)))
	_play_notes(item,extra,active)
	_both(item,-.339-extra,.339+extra,.0,.116)
	cast.goal=item.position
	cue_target=item.transform*Vector3((active-1)*.11,.0,.186)


func _photo(m:Game)->void:
	var center:=Vector3(.566,.959,-2.511)
	var camera:=_prop("camera",center,Vector3(-.049,PI-.037*m.x,.0),.78)
	for j in 2:
		_grip(cast.hero,camera,j,Vector3(.144*(1.-2.*j),.0,.0))
	cast.goal=Vector3(.37,1.37,-4.)
	cue_target=camera.position


func _offer(r:Ride)->void:
	# A novelty pocket show. The guest presents the leaping puppet.
	# Its eyes are stitched into the patch until the spring uncoils.
	var pocket:=cast.pockets[r.selected]
	var a:=cast.active_guest
	var stage:=to_local(pocket.to_global(Vector3(.0,.071,-.013)))
	var t:=smoothstep(.045,.606,r.age)
	var bounce:=.0 if _quiet else .028*sin(r.age*4.9)
	var at:=stage.lerp(Vector3(-.113,.904+bounce,_z+.128),t)
	at.y=lerpf(stage.y,.904+bounce,smoothstep(.231,.97,t))-.024*sin(t*PI)
	at.z+=.053*sin(t*PI)
	var toy:=_prop("frog",at,Vector3(.027,.14,.076*sin(age*3.72)),lerpf(.376,1.133,t))
	for sign_side:int in [-1,1]:
		toy.get_node("Leg"+str(sign_side)).rotation.z=sign_side*(.43+sin(age*8.33)*.31)
	cast.grip(a,1,toy.transform*Vector3(-.084,-.026,.0))
	cast.grip(a,0,toy.transform*Vector3(-.036,-.044,-.041))
	cast.goal=at
	cue_target=at


func _wallet(m:Game)->void:
	var stall:=_prop("wallet",Vector3(.0,.717,_z))
	_both(stall,-.366,.366,.0,.134)
	stall.get_node("Hoop").position.x=.329*m.target
	stall.get_node("Hoop/Amber").visible=m.aligned()
	var wallet:=stall.get_node("Hopper") as Node3D
	wallet.position=Vector3(.329*m.x,.141+.171*m.y,.018)
	wallet.rotation=Vector3(.07*sin(age*8.1),.0,m.roll)
	wallet.scale=Vector3(1.-.068*m.y,.93+.147*m.y,1.)
	for side:int in [-1,1]:
		wallet.get_node("Leg"+str(side)).rotation.z=side*(.22+.541*m.y)
	cast.goal=stall.transform*wallet.position
	cue_target=stall.position+Vector3(.329*m.target,.204,.057)
	hanger.visible=true
	hanger.position=stall.position+Vector3(wallet.position.x,.021,.018)
	hanger.scale.y=maxf(.18,(wallet.position.y-.083)/.18)
	stall.get_node("Shadow").position.x=wallet.position.x


func _duel(m:Game)->void:
	var return_home:=1.
	var reaction:=.0
	if not m.ready():
		return_home=clampf(recoil/.298,.0,1.)
		var joined:=m.x if m.tip>.0 else m.flying
		reaction=m.tip*sin(PI*return_home)*minf(.087,.163*joined)
	var y:=.778+.009*sin(age*8.4)
	for i in 2:
		var side:=1. if i==1 else -1.
		var actor:=cast.hero if i else cast.active_guest
		var velocity:=m.x if i else m.flying
		var charge:=m.charge if i else m.opponent
		var launch_offset:=minf(1.,velocity)*return_home
		var x:=(.298+.049*charge-.342*launch_offset)*side+reaction
		var pos:=Vector3(x,y-.042*charge+.039*launch_offset,_z)
		var pillow:=_prop("right" if i else "left",pos,Vector3(.117*charge,.0,side*(charge*.193-recoil*.379)))
		pillow.scale=Vector3(1.-recoil*.744,1.+recoil*.362,1.+recoil*.307)
		for j in 2:
			_grip(actor,pillow,j,Vector3(.112*side,.0,(1.-j*2.)*side*.139))
	cast.goal=Vector3(.0,.863,_z)
	cue_target=cast.goal


func _return_prop(r:Ride,t:float)->void:
	# The right hand presents and the left takes. At the midpoint both
	# palms share the object. Continue to carry it in the overview.
	var item:=r.parcel
	var hero:=cast.hero
	var guest:=cast.active_guest
	var carry:=_carry_point(r)
	var goal:=carry-X*.036+U*.037
	var from:=Vector3(-.216,.835,_z+.186)
	if r.mode=="give":
		if item=="pie":
			from=Vector3(-.364,1.032,_z+.105)
		elif item=="ticket":
			from.y=.957
		elif item=="score":
			from.y=1.041
	var center:=Vector3(.0,.881,_z+.171)
	var give:=smoothstep(.0,.398,t)
	var take:=smoothstep(.426,1.,t)
	var where:=from.lerp(center,give).lerp(goal,take)
	var shift:=float(EDGES[item])
	where.y+=.066*sin(PI*t)
	var object:=_prop(item,where,Vector3(-.081,.093*sin(t*PI),-.13*sin(t*TAU)),_parcel(item))
	var hand:=object.transform*(-X*shift)
	hand=hand.lerp(Vector3(-.439,.661,_z+.168),take)
	cast.grip(guest,1,hand)
	var right_hand:=object.transform*(X*shift)
	right_hand=right_hand.lerp(carry,take)
	right_hand=Vector3(.389,.717,_z+.172).lerp(right_hand,give)
	cast.grip(hero,0,right_hand)
	cast.goal=where


func _lens_pass(t:float)->void:
	var handoff:=smoothstep(.432,.973,t)
	var load_film:=smoothstep(.027,.425,t)
	var present_camera:=smoothstep(.0,.277,t)
	var who:=cast.active_guest
	var hero:=cast.hero
	var place:=Vector3(-.269,.789,_z+.019).lerp(Vector3(-.067,.859,_z+.019),present_camera)
	place=place.lerp(Vector3(.329,.903,_z+.027),handoff)
	place.y+=.067*sin(handoff*PI)
	var camera:=_prop("camera",place,Vector3(.028,.177,.036),.957)
	for i in 2:
		var contact:=camera.transform*Vector3(-.138,-.013,(2.*i-1.)*.046)
		var back:=who.position+who.basis*Vector3((2.*i-1.)*.183,.675,-.303)
		cast.grip(who,i,contact.lerp(back,smoothstep(.218,.431,handoff)))
		var hand:=hero.position+hero.basis*Vector3((2.*i-1.)*.18,.722,-.322)
		var at:=camera.transform*Vector3(.145,-.012,(1.-2.*i)*.046)
		cast.grip(hero,i,hand.lerp(at,smoothstep(.015,.196,handoff)))
	if t<.456:
		var carry:=hero.position+hero.basis*Vector3(-.184,.764,-.30)
		var target:=camera.transform*Vector3(.154,.011,.014)
		var point:=(carry-X*.036+U*.037).lerp(target,load_film)
		point.y+=.198*sin(load_film*PI)
		var roll:=_prop("film",point,Vector3(.094,.152+load_film*PI,.15),1.-.81*smoothstep(.814,1.,load_film))
		cast.grip(hero,0,point+X*.057)
		cast.goal=roll.position
	else:
		cast.goal=place


func _present(r:Ride)->void:
	var progress:=clampf(r.age/(1.285 if _quiet else 2.178),.0,1.)
	var t:=smoothstep(.125,.68,progress)
	var giving:=cast.hero.position+Vector3(-.367,.841,.164)
	var taking:=cast.active_guest.position+Vector3(.394,.877,.169)
	var point:=giving.lerp(taking,t)+U*sin(t*PI)*.095
	var up:=smoothstep(.75,1.,progress)
	var card:=_prop("print",point,Vector3(-.054,.087+up*.31,.109),.94)
	var right_tip:=card.transform*(X*.119)
	var left_tip:=card.transform*(-X*.119)
	cast.grip(cast.hero,0,right_tip.lerp(giving,smoothstep(.462,.657,t)))
	cast.grip(cast.active_guest,1,taking.lerp(left_tip,smoothstep(.294,.541,t)))
	cast.goal=point


func _prize(r:Ride,t:float)->void:
	var change:=smoothstep(.09,.49,t)
	var main:=Vector3(.06,.893,_z)
	var at:=main.lerp(Vector3(.226,.824,_z+.127),change)
	var purse:=_prop("frog",at,Vector3(-.051,-.234*change,.052*change),1.126)
	cast.grip(cast.hero,0,at+Vector3(.091,-.038,.023))
	var empty:=int(r.party.attempts.back().amount)==0
	var reveal:=smoothstep(.36,.83,t)
	var prize:=purse.position+Vector3(.053*reveal,.059+.177*reveal,-.08*reveal)
	_prop("candy" if empty else "coin",prize,Vector3(.0,.463*reveal,.157*reveal),maxf(.01,reveal))
	cast.grip(cast.hero,1,prize+Vector3(.043,.0,-.027))
	cast.goal=prize


func _phone()->void:
	var a:=cast.active_guest
	var ear:=to_local(a._head.to_global(Vector3(.163,.086,-.018)))
	var mobile:=_prop("phone",ear,Vector3(.15,-.089,-.147),.878)
	cast.grip(a,1,mobile.position-U*.068)
	cast.goal=ear


func pose(r:Ride,dt:float)->void:
	age+=dt
	press=maxf(.0,press-dt)
	recoil=maxf(.0,recoil-dt)
	rasp=maxf(.0,rasp-dt)
	_z=B.bay(r.bay)
	var busy:=r.mode in ["play","return","caught","present","offer","give"]
	station[0].get_node("Rolling").visible=r.party.helped.is_empty()
	station[0].get_node("Shade").visible=r.party.helped.is_empty()
	var post:=r.mode=="return" and r.age>(.171 if _quiet else .23)
	var t:=clampf((r.age-(.171 if _quiet else .23))/(.811 if _quiet else 1.339),.0,1.)
	cast.goal=Vector3.INF
	for item:Node3D in pieces.values():
		item.visible=false
	hanger.hide()
	for id in 5:
		var visible_seat:=not busy or id>=r.selected
		var occupied:=busy and id==r.selected
		var giving:=occupied and ((post and r.delivery=="help") or (r.mode=="give" and r.selected!=4))
		station[id].visible=false
		if visible_seat and (not occupied or giving):
			_lap(id,1. if giving else .0)
	if r.mode=="give":
		var given:=clampf(r.age/r.pass_time(),.0,1.)
		if r.selected==4:
			_lens_pass(given)
		else:
			_return_prop(r,1.-smoothstep(.035,.904,given))
	elif r.mode=="offer":
		_offer(r)
	elif r.mode=="present":
		_present(r)
	elif not busy:
		_carry(r)
		if r.party.recipient>=0:
			var actor:=cast.guests[r.party.recipient]
			var print_at:=actor.position+Vector3(.266,.879,.163)
			_prop("print",print_at,Vector3(-.116,.4,.21),.813)
			cast.grip(actor,1,print_at-X*.086)
	elif post:
		if r.delivery=="help":
			_return_prop(r,t)
		else:
			_prize(r,t)
	elif r.mode=="caught" and r.delivery=="reported":
		_phone()
	else:
		var m:=r.view
		match m.kind:
			"pies":_pies(m)
			"punch":_punch(m)
			"catch":_catch(m)
			"song":_song(m)
			"photo":_photo(m)
			"wallet":_wallet(m)
			"fight":_duel(m)
	_effect(dt)


func react(code:String)->void:
	if code in ["punch","miss"]:
		press=.268
	if code in ["note1","note2","note3","wrong"]:
		rasp=.338
	if code in ["bonk","puff"]:
		recoil=.304
		_impact=Vector3(.0,.949,_z)
		_fly=.836
		_puff=true
	elif code in ["solve","coin","ding","croak"]:
		_impact=Vector3(.0,.938,_z)
		_fly=.592
		_puff=false


func _effect(dt:float)->void:
	_fly=maxf(.0,_fly-dt)
	for j in confetti.size():
		var item:=confetti[j]
		item.visible=_fly>.0 and (_puff or j%4==0)
		if not item.visible:
			continue
		var t:=(.836 if _puff else .592)-_fly
		var a:=2.39*j+.616
		var direction:=Vector3(cos(a)*.76,1.29+sin(a)*.391,.421*cos(a*.781))
		item.position=_impact+direction*t-U*(2.315*t*t)
		item.rotation=Vector3(.0,.0,a+t*5.316)
		item.scale=Vector3.ONE*clampf(_fly*3.86,.005,1.)*(.54 if _quiet else .81)
