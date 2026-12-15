extends "cast.gd"
## Reuse the cabin's original face, palette and accessories. The host and
## Artyom each have an explicit shoe contact on the sloping paving.
const Plaza:=preload("plaza_props.gd")
const Round:=preload("res://sim/minibus/plaza_round.gd")
var _clock:=.0
var _height:=[1.,1.]


func present(card:Dictionary,material:Material,meet:bool)->void:
	paint=material
	var i:=int(card.seat)
	active_guest=_actor(card.face,"Попутчик",i,card.id,card.age)
	active_guest.set_meta("clock_id",str(card.id))
	_accessories(active_guest,i)
	guests.append(active_guest)
	if meet:
		active_guest.set_person_solid(true)
	else:
		hero=_actor("hero","Артём",5,"hero",27)
	for j in riders.size():
		_height[j]=riders[j]._hips.get_parent_node_3d().global_basis.y.length()
		for k in 2:
			shoes[j*2+k].rotation.x=atan(Plaza.PITCH)


func _body(slot:int,at:Vector3,yaw:float,dt:float,hip:float,lean:float,roll:float)->void:
	var a:=riders[slot]
	a.position=at
	a.rotation.y=yaw
	a.pose(.0,false,dt)
	a._hips.position=Vector3(.0,hip,.0)
	a._hips.rotation=Vector3.ZERO
	a._chest.rotation=Vector3(lean+.017*sin(_clock*2.71+slot),.0,roll)
	a._head.rotation.x-=.319*lean


func _bends(distance:float)->float:
	return Plaza.walking_z(distance/Round.DIST)


func _stance(slot:int,step_pos:=.0,span:=.0,raise:=.0,mat:=.0,curve:=-1.)->void:
	var a:=riders[slot]
	for i in 2:
		var side:=2.*i-1.
		var f:=step_pos+i*.5
		var move:=smoothstep(.225,.775,fposmod(f,1.))
		var fraction:=floorf(f)+move-i*.5
		var heel:=a.position+a.basis*Vector3(side*.113,.0,.011)
		var stride:=(fraction-step_pos)*span
		heel.x+=stride
		if curve>=.0:
			heel.z+=_bends(curve+stride)-_bends(curve)
		heel.y=mat-Plaza.PITCH*heel.z
		var lift:=maxf(.0,sin(move*PI))*raise
		var basis:=Basis(X,atan(Plaza.PITCH))*a.basis.rotated(UP,-.076*side)
		_leg(a,i,slot,heel,basis,lift)
		var foot:=shoes[slot*2+i]
		foot.position.y=heel.y+.008
		foot.basis=basis.scaled_local(Vector3.ONE*(1.-lift*2.5))


func wait_for_hero(heading:float,dt:float,welcoming:bool,calm:bool)->void:
	_clock+=dt
	var q:=fposmod(_clock,5.3)
	var wave:=smoothstep(.0,.41,q)*(1.-smoothstep(1.729,2.131,q))
	if not welcoming:
		wave=.0
	if calm:
		wave*=.246
	var a:=active_guest
	_body(0,Vector3.ZERO,heading,dt,.874,-.049,.023*sin(_clock*2.12))
	_stance(0)
	a._head.rotation.y*=.39
	var palm_target:=Vector3(-.373+sin(_clock*10.)*.085,1.654,-.172)
	grip(a,0,a.transform*palm_target,wave,false)
	a._sync_pose()


func setup_pose(r:Round,dt:float)->void:
	_clock+=dt
	pin_gap=.0
	foot_gap=.0
	pinned=0
	_last_hands.clear()
	if r.state=="won" and r.age<=dt+.038:
		active_guest.silent_reaction(1.82,"kind")
		hero.silent_reaction(1.19,"kind")


func tea(r:Round,dt:float,tray:Node3D,cup:Node3D,tea_at:Vector3,source_y:float)->void:
	var motion:=r.progress
	var leave:=smoothstep(.323,.868,r.time)*(1.-smoothstep(.891,1.,motion))
	var load:=smoothstep(.039,.523,r.time)*(1.-smoothstep(.08,.863,r.lowering))
	var z:=_bends(r.distance)
	var angle:=-PI*.5*leave
	var q:=r.distance/.692
	var walk:=r.speed*load
	var at:=Plaza.path(Plaza.START+r.distance,z)
	_body(1,at,angle,dt,.811+.051*load-.022*walk*cos(q*TAU*2.),-.263+.136*load,.29*r.tilt*load)
	hero._head.rotation.x=-.189-.142*absf(r.tilt)
	_stance(1,q,.692*leave,.074*leave*smoothstep(.0,.411,walk),.0,r.distance)
	var at_height:=source_y+Plaza.DESK+.0195
	var steady:=1.129+.011*sin(q*TAU*2.)+.022*smoothstep(.32,.461,absf(r.tilt))
	var reach_z:=lerpf(Plaza.TRAY_Z-Plaza.STANCE_Z,-.397,load)
	var center:=Vector3(.0,lerpf(at_height-at.y,steady,load),reach_z)
	tray.position=hero.transform*center
	tray.basis=hero.basis*Basis(Z,r.tilt*load)
	for i in 2:
		grip(hero,i,tray.transform*Vector3((i*2.-1.)*Plaza.RAIL,Plaza.GRIP,.039))
	for j in 3:
		var limon:=tray.get_node("Лимонад"+str(j)) as Node3D
		limon.rotation.z=r.rock*(.86+.108*j)*load
		limon.position.y=.028+absf(sin(limon.rotation.z))*.049
		limon.position.x=(j-1)*.196+r.rock*.241
	var guest_at:=Plaza.path(Plaza.END,-.937)
	var sip:=.0
	if r.state=="won":
		sip=smoothstep(.0,.617,r.age)*(1.-smoothstep(1.421,1.953,r.age))
	_body(0,guest_at,PI,dt,.851,-.093-.118*(1.-sip),.029*sin(_clock*2.127))
	_stance(0)
	var a:=active_guest
	a._head.rotation.y=lerpf(.637,.0,smoothstep(.49,.983,motion))
	a._head.rotation.x=.142*sip
	var toast:=a.transform*Vector3(-.068,1.427*_height[0],-.21)
	cup.position=tea_at.lerp(toast,sip)
	cup.rotation=Vector3(.584*sip,PI*.039,.0)
	grip(a,0,cup.transform*Vector3(.095,.061,.0))
	var hand:=Vector3(.29,.949,-.271).lerp(Vector3(.401,1.569,-.191),.49+.461*sin(_clock*4.09))
	grip(a,1,a.transform*hand,1.,false)


func concert(r:Round,dt:float,tips:Array[Vector3],spoons:Array[Node3D],accordion:Node3D)->void:
	var pulsing:=r.clock/r.beat*TAU
	var sway:=.6 if r.reduced else 1.
	var pulse:=sin(pulsing)*sway
	var blow:=sin(pulsing*.5)*sway
	var bow:=.0
	if r.state=="won":
		bow=sin(smoothstep(.112,1.43,r.age)*PI)
	_body(1,Plaza.path(-.652,-.021),PI,dt,.859-.019*pulse,-.111-.29*bow,.037*blow)
	_stance(1)
	var aim:=r.recent if r.recent_age<.319 else (int(r.melody[r.due]) if r.due<r.melody.size() else 1)
	hero._head.rotation.y=-.146*(aim-1)
	hero._head.rotation.x=-.207-.135*bow
	for hand in 2:
		var wand:=spoons[hand]
		var side:=1. if hand==0 else -1.
		var strike:float=(1.-smoothstep(.046,.297,r.recent_age)) if aim==r.recent and hand==int(aim==0 or aim==1 and r.due%2==0) else .0
		var raised:=hero.position+Vector3(side*.283,1.258+.031*side*pulse,.291)
		var target:=tips[aim]+UP*.022
		var pitch:=lerpf(-.567-side*.18*blow,.0,strike)
		var pivot:=lerpf(-side*.16,side*-.307 if aim==1 else .0,strike)
		wand.rotation=Vector3(pitch,pivot,.0)
		var end:=raised+wand.basis*Z*.223
		var root:=end.lerp(target,strike)-wand.basis*Z*.223
		wand.position=grip(hero,hand,root)
	_body(0,Plaza.path(.598,.046),PI+.149,dt,.856+.019*pulse,-.081-.236*bow,-.069*blow)
	_stance(0)
	var a:=active_guest
	a._head.rotation.y=.269+.119*blow
	a._head.rotation.x+=.087*pulse
	var widen:=.035*blow+.037*(1.-smoothstep(.0,.423,r.partner_age))
	accordion.position=a.transform*Vector3(.0,1.164*_height[0]-.022*pulse-.107*bow,-.341)
	accordion.rotation=Vector3(-.044-.039*blow,.149,-.082*blow)
	var s:=.902
	accordion.scale=Vector3.ONE*s
	accordion.get_node("Bellows").scale.x=1.+widen/.151
	for i in 2:
		var key:=accordion.get_node("Left" if i==0 else "Right") as Node3D
		var side:=2.*i-1.
		key.position.x=side*(.231+widen)
		grip(a,1-i,accordion.transform*(key.position+Vector3(side*.119,.0,-.082)))
	for i in 3:
		var key:=accordion.get_node("Key"+str(i)) as Node3D
		key.position=Vector3((i-1)*.093,.0,.118)
		if r.partner==i:
			key.position.z-=.023*(1.-smoothstep(.04,.326,r.partner_age))


func pillows(r:Round,dt:float,balls:Array[Node3D])->void:
	for i in 2:
		var actor:=riders[1-i]
		var held:=float(r.charged[i])
		var thrust:=r.thrust(i)
		var recoil:=float(r.impact[i])
		var sign_x:=1. if i==0 else -1.
		var at:=Vector3(r.x[i],Plaza.MAT,.0)
		var yaw:=-sign_x*PI*.5
		var phase:float=(at.x-(-.69 if i==0 else .69))/.584
		var active_feet:=smoothstep(.0,.49,absf(float(r.v[i]))+float(r.rest>.0))
		var stance:=.828-.041*held-.063*recoil+.018*thrust
		_body(1-i,at,yaw,dt,stance,-.137-.212*thrust+.178*held+.396*recoil,.073*sin(_clock*4.9+i))
		_stance(1-i,phase,.584*active_feet,.053*active_feet,Plaza.MAT)
		var pillow:=balls[i]
		var overlap:=maxf(.0,r.reach(0)+r.reach(1)-(float(r.x[1])-float(r.x[0])))
		var width:=clampf(1.-overlap/.253,.507,1.)
		pillow.scale=Vector3(width,1.053+(1.-width)*.39,1.084+(1.-width)*.31)
		pillow.rotation.z=sign_x*(.087-.163*thrust+.087*held+.044*recoil)
		pillow.position=at+Vector3(sign_x*(r.reach(i)-.1265*width-overlap*.5),1.083+.057*held+.037*thrust,.0)
		for hand in 2:
			var p:=Vector3(-sign_x*.112,.0,sign_x*(hand*2.-1.)*.124)
			grip(actor,hand,pillow.transform*p)
		actor._head.rotation.x=.092*recoil-.086*held
		if r.state in ["won","lost"] or r.rest>.923:
			if i==r.winner:
				actor._head.rotation.x=.161
			else:
				actor._head.rotation.x=-.24
