extends Node3D
const Reach:=preload("res://characters/street_reach.gd")
const Actor:=preload("res://characters/street_skin.gd")
const P:=preload("props.gd")
const Kit:=P.Kit
const Chapter:=preload("chapter.gd")
const Plan:=Chapter.Plan
const ROLES:={
	"tray":["gardener",53,"#375985","#4b3d38",.992,1.123,-PI*.5],
	"pairs":["courier",22,"#4869a1","#5d3826",1.064,.945,2.935],
	"table":["foreman",48,"#273f69","#482c23",1.023,1.114,PI],
	"beat":["tenant",64,"#455185","#c8c5b6",.987,.926,.125],
	"post":["neighbour",57,"#3f586b","#a4978a",1.031,1.028,-.196],
	"gate":["inspector",39,"#2d6075","#59362d",1.031,1.012,PI-.096]
}
const DINERS:=[["tenant",39,"#414e81","#7a5131",.96,.984],["neighbour",32,"#5973a1","#44342b",1.,.95],["foreman",50,"#335f6d","#716658",.982,1.14]]
const WALKERS:=[["courier",31,"#39577a","#653719",.98,1.06],["tenant",52,"#586ba1","#c0b6a7",1.056,.89]]
const LANES:=[
	[Vector2(-6.758,-3.41),Vector2(-6.758,4.11),Vector2(-3.836,5.983),Vector2(2.61,5.257),Vector2(3.93,.023),Vector2(-3.33,.04),Vector2(-6.758,-.455)],
	[Vector2(9.683,-3.445),Vector2(9.625,2.517),Vector2(5.233,2.777),Vector2(4.341,-4.525),Vector2(5.06,-5.175),Vector2(9.511,-4.827)]
]
var hero:Actor
var roster:Dictionary={}
var diners:Array[Actor]=[]
var walkers:Array[Actor]=[]
var lift:=[.0,.0]
var _rest:=[.0,.0]
var _way:=[1,1]
var _ticks:=.0
var _quiet:=false
var _feet:Dictionary={}
var _stride_speed:=.0
var _ovation:=.0
var _phone:=false
var _mode:=""
var _operated:=""
var reactions:=0


func _person(id:String,details:Array) -> Actor:
	var a:=Actor.new()
	add_child(a)
	a.name=id
	a.collision_mask=0
	a.collision_layer=0
	a.set_person_solid(false)
	a.setup(details[0])
	if id!="hero":
		a.proportions(details[4],details[5],lerpf(1.,details[5],.8))
		a.personality("dvor12/"+id,details[1])
		a.batch_street_rig({"coat":Color(details[2]),"jeans":Color("#303f5d"),"hair":Color(details[3]),"uniform":id=="gate"})
		if a._body:
			a._body.lod_bias=.61 if id in ROLES else .382
	P.shadow(a,1.09,.745,.474)
	return a


func build(paint:Material,quiet:bool,budget:bool) -> void:
	name="InmatesAndStaff"
	_quiet=quiet
	hero=_person("hero",["hero"])
	for id:String in ROLES:
		var details:Array=ROLES[id]
		var a:=_person(id,details)
		a.position=Plan.xyz(Plan.actor(id))
		a.rotation.y=details[6]
		roster[id]=a
	for i in DINERS.size():
		var a:=_person("Diner"+str(i),DINERS[i])
		var side:=1. if i==1 else -1.
		a.position=Plan.xyz(Plan.DESKS[i]+Vector2(.10,side*.733))
		a.rotation.y=PI if side<.0 else .0
		a.set_meta("chair_heading",a.rotation.y)
		diners.append(a)
	for i in (1 if budget else 2):
		var a:=_person("Walker"+str(i),WALKERS[i])
		a.position=Plan.xyz(LANES[i][0])
		walkers.append(a)
	_accessories(paint)


func _accessories(paint:Material) -> void:
	var b:=Kit.new()
	var cook:Actor=roster.tray
	b.box(Vector3(.0,.037,-.157),Vector3(.367,.611,.051),Kit.CLOTH,P.PALE)
	b.box(Vector3(.0,.015,-.186),Vector3(.207,.136,.024),Kit.CLOTH,P.GREEN)
	for side:int in [-1,1]:
		b.beam(Vector3(side*.118,.261,-.173),Vector3(side*.121,.478,-.061),.041,P.PALE)
	b.flush_draw(cook._chest,paint,"Apron")
	b.oval(Vector3(.0,.219,.027),Vector3(.139,.084,.132),P.PALE,Kit.CLOTH,10)
	b.oval(Vector3(.0,.157,.141),Vector3(.071,.058,.065),P.PALE,Kit.CLOTH,8)
	b.flush_draw(cook._head,paint,"Scarf")
	var post:Actor=roster.post
	b.beam(Vector3(-.13,.419,-.096),Vector3(.23,-.078,-.172),.071,P.PLANK,.036,Kit.TIMBER)
	b.box(Vector3(.173,-.092,-.188),Vector3(.233,.204,.121),Kit.TIMBER,P.PLANK)
	b.box(Vector3(.173,-.062,-.242),Vector3(.221,.096,.042),Kit.TIMBER,P.BRASS)
	b.box(Vector3(.173,-.111,-.275),Vector3(.044,.042,.021),Kit.METAL,P.SUN)
	b.flush_draw(post._chest,paint,"Postbag")
	var officer:Actor=roster.gate
	b.oval(Vector3(.0,.224,.015),Vector3(.136,.053,.141),Color("#244966"),Kit.SOLID,14)
	b.rod(Vector3(.0,.191,.015),Vector3(.0,.214,.015),.137,P.RED,Kit.SOLID,16,.138)
	b.oval(Vector3(.0,.194,-.091),Vector3(.127,.012,.077),Color("#223541"),Kit.METAL,12)
	b.oval(Vector3(.0,.218,-.125),Vector3(.023,.021,.009),P.SUN,Kit.METAL,8)
	b.oval(Vector3(.0,.121,.113),Vector3(.07,.068,.068),Color("#4f3024"),Kit.SOLID,8)
	b.flush_draw(officer._head,paint,"DutyCap")
	var band:Actor=roster.beat
	b.box(Vector3(.0,.028,-.164),Vector3(.348,.511,.046),Kit.CLOTH,Color("#c49754"))
	b.box(Vector3(.0,.012,-.192),Vector3(.191,.088,.015),Kit.CLOTH,P.NAVY)
	for side:int in [-1,1]:
		b.beam(Vector3(side*.128,.216,-.156),Vector3(side*.104,.46,-.066),.036,P.BRASS)
	b.flush_draw(band._chest,paint,"Patchwork")
	var lines:Actor=roster.pairs
	for i in 3:
		b.rod(Vector3(.0,.391+.021*i,.0),Vector3(.0,.414+.021*i,.0),.115,P.PALE if i%2 else P.RED,Kit.SOLID,12)
	b.beam(Vector3(-.103,.42,-.043),Vector3(-.10,.215,-.143),.045,P.RED)
	b.flush_draw(lines._chest,paint,"StripedScarf")
	b.finish(self,paint)


func palm(a:Actor,i:int) -> Vector3:
	var joint:=a._elbows[i]
	var grip:=Vector3(.011 if i==1 else -.011,-.293,-.024)
	return to_local(joint.to_global(grip))


func speaking(ch:Chapter,line:String) -> Actor:
	if line in ["zone_home","zone_visit"]:
		return hero
	if line in ["zone_done","zone_free","zone_gate"]:
		return roster.gate
	return roster.get(ch.spot,hero)


func react(ch:Chapter,id:String) -> void:
	match id:
		"dish":
			var placed:=clampi(ch.action.bowls-1,0,2)
			diners[placed].gesture("receive")
			diners[placed].silent_reaction(1.21,"kind")
		"spill":
			roster.tray.gesture("shrug")
			for a:Actor in diners:
				a.gesture("flinch")
		"point":
			_ovation=.879 if not _quiet else .0
		"pair":
			diners[1].gesture("nod")
		"drop":
			roster.table.gesture("shrug")
		"letter":
			hero.gesture("receive")
			hero.silent_reaction(2.28,"curious" if ch.spot in Plan.JETS and ch.book.card.boats.size()<3 else "kind")
		"gate":
			roster.gate.gesture("point")
		_:
			return
	reactions+=1


func _grasp(a:Actor,hand:int,point:Vector3) -> void:
	var side:=2.*hand-1.
	var socket:=Vector3(.011*side,-.293,-.024)
	Reach._aim(a._arms[hand],a._elbows[hand],socket,to_global(point),a.global_basis*Vector3(side*.95,-.8,.18),1.)


func _carry(a:Actor,pose:Chapter) -> void:
	var sway:=pose.action.slosh.rotated(a.rotation.y)
	a._hips.rotation.y*=.21
	a._chest.rotation=Vector3(-.093,.0,.023*sway.x)
	a._head.rotation.x-=.152
	var bob:=(a._hips.position.y-.834)*.431
	for i in 2:
		var side:=i*2.-1.
		var local:=Vector3(.296*side,1.054+bob-.046*side*sway.x,-.384)
		_grasp(a,i,a.position+a.basis*local)
	a._sync_pose()


func _read_letter(a:Actor,ch:Chapter) -> void:
	var raise:=smoothstep(.0,.469,ch.step_time)
	var lift:=.048*raise+.009*sin(2.14*_ticks)
	var at:=a.position+a.basis*Vector3(.138,1.127+lift,-.386)
	var reading:=raise*(1.-smoothstep(.847,1.789,ch.step_time))
	a._head.rotation.x+=.064-.239*reading
	a._head.rotation.y-=.115*reading
	a._chest.rotation.x-=.038
	_grasp(a,1,at)
	_grasp(a,0,at-a.basis.x*.247+a.basis.y*.022)
	a._sync_pose()


func _footwork(a:Actor,dt:float) -> void:
	# Anchor the supporting shoe in court space. The other one lifts and
	# lands ahead of the hips. Reversing the paddle never swaps both feet.
	var center:=a.position.x*a.basis.x.x
	var state:Dictionary=_feet.get_or_add(a.name,{"last":center,"step":-1,"speed":.0,
		"x":[center,center],"from":center,"age":.0,"duration":.116})
	var v:=clampf((center-float(state.last))/maxf(dt,.001),-2.4,2.4)
	state.last=center
	state.speed=lerpf(float(state.speed),v,1.-exp(-dt*27.))
	var stepping:int=state.step
	if stepping<0:
		var left:=absf(float(state.x[0])-center)
		var right:=absf(float(state.x[1])-center)
		if maxf(left,right)>.024 or absf(v)>.35:
			stepping=int(v>.0) if absf(left-right)<.004 else int(right>left)
			state.step=stepping
			state.from=state.x[stepping]
			state.age=.0
			state.duration=.136-.016*absf(v)
	var lift_y:=.0
	var phase:=.0
	if stepping>=0:
		state.age+=dt
		phase=clampf(float(state.age)/float(state.duration),.0,1.)
		var ahead:=center+.051*float(state.speed)
		state.x[stepping]=lerpf(float(state.from),ahead,smoothstep(.0,1.,phase))
		lift_y=sin(PI*phase)*(.035+.016*absf(state.speed))
		if phase>=1.:
			state.step=-1
	var power:=smoothstep(.018,.923,absf(state.speed))
	var height:=.843-.024*power-.012*cos(TAU*phase)*power
	a._hips.position=Vector3(.0,height,.0)
	a._hips.rotation=Vector3(.0,.0,-.018*float(state.speed))
	for i in 2:
		var side:=float(2*i-1)
		var x:=side*.213+clampf(float(state.x[i])-center,-.186,.186)
		var up:=lift_y if stepping==i else .0
		var base:=a._model.global_basis.y.length()
		var ankle:=a.position+a.basis*Vector3(x,(.0805+up)*base,.037*side)
		Reach._aim(a._legs[i],a._knees[i],a._feet[i].position,to_global(ankle),a.global_basis*Vector3(.11*side,.0,-1.),1.)
		var bend:=a._legs[i].quaternion*a._knees[i].quaternion
		a._feet[i].quaternion=bend.inverse()*Quaternion(Vector3.RIGHT,-up*.94)*Quaternion(Vector3.UP,-side*.106)


func _racket(a:Actor,ch:Chapter,dt:float,opponent:bool) -> void:
	var side:=-1. if opponent else 1.
	var g:=ch.action.game
	var slide:=g.rival if opponent else g.player
	var twist:=g.rival_swing if opponent else g.player_swing
	var toward:bool=g.direction==(-1 if opponent else 1)
	var pull:=1.-smoothstep(.096,.27,g.duration-g.phase) if toward and not g.serve else .0
	var cut:=sin(PI*clampf(twist/.29,.0,1.))
	var at:=Plan.xyz(Plan.TABLE)
	a.position=at+Vector3(slide-.216*side,.0,1.899*side)
	a.rotation.y=PI if opponent else .0
	_footwork(a,dt)
	a._chest.rotation=Vector3(-.226-.038*cut,.086+.127*pull-.261*cut,.032)
	a._arms[0].rotation=Vector3(.403,-.08,-.39-.21*cut)
	a._elbows[0].rotation=Vector3(.68+.21*pull,.0,.0)
	var wrist:=at+Vector3(slide+side*(.04+.026*pull-.05*cut),1.002+.13*cut,(1.49+.039*pull-.099*cut)*side)
	_grasp(a,1,wrist)
	a._head.rotation.x-=.072
	a._sync_pose()


func _drum(a:Actor,i:int,swing:float) -> void:
	var side:=float(2*i-1)
	lift[i]=.91*swing
	var x:=.578 if i==1 else -.64
	a.position=Plan.xyz(Plan.BAR+Vector2(x-.207*side,.751*side))
	a.rotation.y=.0 if i==1 else PI
	a._hips.rotation.y=.0
	a._chest.rotation=Vector3(-.187+.11*swing,.04,.0)
	var grip:=Plan.xyz(Plan.BAR,1.318+.094*swing)+Vector3(x,.0,side*(.269+.091*swing))
	_grasp(a,1,grip)
	a._arms[0].rotation.x=.39
	a._elbows[0].rotation.x=.615+.27*(1.-swing)
	a._head.rotation.x=.151*swing-.126
	a._sync_pose()


func _move_walker(ch:Chapter,a:Actor,i:int,dt:float) -> void:
	var p:=Plan.xz(a.position)
	var g:Vector2=LANES[i][_way[i]]
	if p.distance_squared_to(g)<.033:
		_way[i]=(int(_way[i])+1)%LANES[i].size()
		_rest[i]=.448 if _way[i]%3 else 3.12
		g=LANES[i][_way[i]]
	var v:=p.direction_to(g)
	var hero_at:=Plan.xz(hero.position)
	if hero_at.distance_to(p)<1.822:
		var away:=hero_at.direction_to(p)
		v=(v*.318+away*.919).normalized()
		if _rest[i]<=.0:
			a.gesture("nod" if not ch.book.snitch() else "shake")
			_rest[i]=.71
	var pace:=1.16+i*.213
	if _rest[i]>.0:
		_rest[i]=maxf(.0,_rest[i]-dt)
		if hero_at.distance_to(p)>1.366:
			pace=.0
	var next:=ch.plan.move(p,v*pace*dt)
	if next.distance_to(p)<dt*.05 and _rest[i]<=.0:
		_way[i]=(int(_way[i])+1)%LANES[i].size()
	a.position=Plan.xyz(next)
	var face:=v if pace>.0 else next.direction_to(hero_at)
	a.rotation.y=lerp_angle(a.rotation.y,atan2(-face.x,-face.y),1.-exp(-dt*7.5))
	a.pose(next.distance_to(p)/maxf(dt,.001),false,dt)


func _ending(ch:Chapter,dt:float) -> void:
	hero.show()
	var blend:=1. if ch.mode=="result" else smoothstep(.422,4.892,ch.closing)
	hero.rotation.y=-.434 if ch.mode=="result" else .0
	if ch.mode=="result":
		if not _phone:
			hero.hold("phone")
			_phone=true
		hero.set_meta("street_response",{"move":"call","weight":smoothstep(.0,.266,ch.step_time),"time":ch.step_time})
	hero.position=Vector3(4.019,.0,-4.936-7.57*blend)
	# Derivative of the easing curve keeps the stride in time with the
	# body, including the walker's first and last steps through the gate.
	var u:=clampf((ch.closing-.422)/4.47,.0,1.)
	hero.pose(7.57*6.*u*(1.-u)/4.47 if ch.mode=="closing" else .0,false,dt)
	var count:=0
	for id:String in roster:
		var a:Actor=roster[id]
		a.visible=not ch.book.snitch() or id=="gate"
		if not a.visible:
			continue
		a.position=Vector3(4.019+float(2*(count%2)-1)*(1.519+.162*floorf(count/2.)),.0,-7.885+1.287*floorf(count/2.))
		var v:=a.position.direction_to(hero.position)
		a.rotation.y=lerp_angle(a.rotation.y,atan2(-v.x,-v.z),1.-exp(-dt*6.))
		if a._gesture_left<=.0 and sin(_ticks*2.11+count*1.937)>.956:
			a.gesture("wave" if Chapter.Record.HOST[id] in ch.book.card.allies else "nod")
		a.pose(.0,false,dt)
		count+=1
	for a:Actor in diners+walkers:
		a.hide()


func _look(at:Actor,point:Vector3) -> void:
	at.set_meta("look_at_point",to_global(point))


func update(ch:Chapter,dt:float) -> void:
	_ticks+=dt
	_ovation=maxf(.0,_ovation-dt)
	if ch.mode in ["closing","result"]:
		_ending(ch,dt)
		return
	var ping:=ch.mode in ["table","crown"]
	if ch.mode!=_mode:
		_feet.clear()
		_mode=ch.mode
	hero.position=Plan.xyz(ch.view_position())
	hero.rotation.y=ch.yaw
	hero.visible=ch.mode not in ["pairs","stamp"]
	if ping:
		_look(hero,Plan.xyz(Plan.TABLE)+ch.action.game.ball)
	elif ch.mode=="talk" and ch.spot in ROLES:
		_look(hero,Plan.xyz(Plan.actor(ch.spot),1.55))
	elif hero.has_meta("look_at_point"):
		hero.remove_meta("look_at_point")
	# Let an interrupted run settle through the planted leg. Do not
	# transfer its cadence into a seated or fixed mini-game stance.
	if ch.mode in ["walk","tray"]:
		_stride_speed=move_toward(_stride_speed,ch.speed.length(),21.5*dt)
	else:
		_stride_speed=.0
	hero.pose(_stride_speed,false,dt)
	if ch.mode=="tray":
		_carry(hero,ch)
	elif ch.mode=="talk" and ch.spot in Plan.JETS:
		_read_letter(hero,ch)
	if ping:
		_racket(hero,ch,dt,false)
	elif ch.mode=="beat":
		_drum(hero,0,1.-smoothstep(.0,.103,ch.action.pulse) if ch.action.pulse>0 else .824)
	for id:String in roster:
		var a:Actor=roster[id]
		a.position=Plan.xyz(Plan.actor(id))
		a.visible=not (id=="gate" and ch.mode=="stamp")
		var dist:=hero.position.distance_to(a.position)
		var facing:float=ROLES[id][6]
		var dialogue:=ch.mode=="talk" and ch.spot==id
		if dialogue or dist<3.172:
			var view:=a.position.direction_to(hero.position)
			facing=atan2(-view.x,-view.z)
			_look(a,hero.position+Vector3.UP*1.503)
			if dialogue and _operated!=ch.page:
				a.gesture("shake" if ch.book.snitch() else "shrug" if id=="table" else "nod")
		elif a.has_meta("look_at_point"):
			a.remove_meta("look_at_point")
		if id=="table" and ping:
			_look(a,Plan.xyz(Plan.TABLE)+ch.action.game.ball)
		a.rotation.y=lerp_angle(a.rotation.y,facing,1.-exp(-dt*7.09))
		a.pose(.0,false,dt)
		if id=="table" and ping:
			_racket(a,ch,dt,true)
		elif id=="beat" and ch.mode=="beat":
			_drum(a,1,.5-.5*cos(ch.action.beat*TAU))
		elif not dialogue and id=="tray":
			a._arms[1].rotation.x=.54
			a._elbows[1].rotation.x=.494+.159*sin(_ticks*3.05)
			a._arms[0].rotation.x=.466
			a._elbows[0].rotation.x=.714
			a._sync_pose()
		elif not dialogue and id=="beat":
			lift[1]=.16+.15*cos(_ticks*2.849)
			a._elbows[1].rotation.x=.54+lift[1]
			a._arms[1].rotation.x=.688
			a._sync_pose()
		elif not dialogue and id=="gate":
			a._arms[1].rotation.x=.452
			a._elbows[1].rotation.x=.79+.034*sin(_ticks*5.15)
			a._sync_pose()
		elif not dialogue and id=="pairs" and a._gesture_left<=.0 and sin(_ticks*1.02)>.986:
			a.gesture("wave")
	for i:int in diners.size():
		var a:=diners[i]
		var served:=ch.book.done("tray") or ch.mode=="tray" and i<ch.action.bowls
		var face:=Plan.xyz(Plan.DESKS[i],.955) if served else hero.position+Vector3.UP*1.49
		var celebrate:=_ovation>.066*i and ping
		if celebrate:
			var time:=.879-_ovation+.047*i
			a.set_meta("street_response",{"move":"applaud","time":time,"weight":smoothstep(.0,.157,time)*smoothstep(.0,.167,_ovation-.066*i)})
		elif a.has_meta("street_response"):
			a.remove_meta("street_response")
		_look(a,hero.position+Vector3.UP*1.388 if celebrate else face)
		a.pose(.0,true,dt)
		if served and not celebrate:
			var meal:=.5+.5*sin(_ticks*2.09+i)
			a._arms[1].rotation.x=.855-.54*meal
			a._elbows[1].rotation.x=.693+1.77*meal
			a._sync_pose()
	for i:int in walkers.size():
		var a:=walkers[i]
		if ch.mode in ["walk","tray","intro","map"]:
			_move_walker(ch,a,i,dt)
		else:
			a.pose(.0,false,dt)
	_operated=ch.page

