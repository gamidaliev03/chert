extends Node3D
## These are coordinates on the real quay. No second world, background
## plate or copy of the clock, the pedestrians or the fountain is loaded.
const Round:=preload("res://sim/minibus/plaza_round.gd")
const Actors:=preload("plaza_people.gd")
const Yard:=preload("plaza_props.gd")
const B:=Yard.B
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
var folks:=Actors.new()
var art:=Yard.new()
var camera:=Camera3D.new()
var shade:=OmniLight3D.new()
var tray:Node3D
var cup:Node3D
var accordion:Node3D
var table_point:=Vector3.ZERO
var cups:=Vector3.ZERO
var tips:Array[Vector3]=[]
var spoons:Array[Node3D]=[]
var bottles:Array[Node3D]=[]
var soft:Array[Node3D]=[]
var bits:Array[Node3D]=[]
var ribbons:Array[Node3D]=[]
var flecks:Array[Dictionary]=[]
var _at:Vector3
var _eye:Vector3
var _first:=true
var _night:=false
var _clock:=.0
var _quiet:=false
var _kind:=""
var _note:=-1
var _tap:=.0
var max_gap:=.0
var max_step:=.0
var _gap_label:=""


func build(r:Round,hour:float)->void:
	name="Встреча у часов"
	position=Yard.CENTER
	_quiet=r.reduced
	_night=hour<7.18 or hour>=18.86
	_kind=r.kind
	add_child(camera)
	camera.near=.094
	camera.far=378.
	camera.name="Площадь"
	camera.make_current()
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	add_child(shade)
	shade.light_color=Color("#ffdfae")
	shade.light_energy=1.262 if _night else .451
	shade.omni_range=6.01
	shade.shadow_enabled=false
	add_child(folks)
	folks.present(r.card,art.paint,false)
	match _kind:
		"tea": _tea(r)
		"concert": _music(bool(r.card.get("picture",false)))
		"rematch": _circle()
	for i in (8 if _quiet else 18):
		var piece:=art.kit.make(self,"feather" if _kind=="rematch" else ("star" if i%2 else "candy"))
		piece.hide()
		bits.append(piece)
	pose(r,.0)


func _tea(r:Round)->void:
	table_point=Yard.path(Yard.START-.31,-.357)
	var service:=art.table(self,table_point,1.697,.689,B.SEA)
	var kettle:=art.samovar(service,Vector3(-.438,Yard.DESK,.023))
	for i in 3:
		var smoke:=B.node(kettle,"Пар")
		var b:=B.new()
		b.rim(Vector3.ZERO,Z,.023,.0037,B.CREAM,B.BULB,10)
		b.bake(smoke,art.paint,"Завиток")
		ribbons.append(smoke)
	tray=art.table_tray(self)
	var end_table:=Yard.path(Yard.END,-.357)
	art.table(self,end_table,1.494,.689,B.RED)
	cup=art.cup(self,B.SEA)
	cups=end_table+Vector3(.32,Yard.DESK,-.209)
	var other:=art.cup(self,B.RED)
	other.position=end_table+Vector3(-.324,Yard.DESK,-.211)
	var saucer:=B.new()
	for i in 2:
		var p:=end_table+Vector3((2.*i-1.)*.324,Yard.DESK,-.211)
		saucer.rod(p+U*.0004,p+U*.006,.097,B.CREAM,B.METAL,16)
		saucer.rim(p+U*.007,U,.086,.005,B.GOLD)
	other.position.y+=.006
	cups.y+=.006
	saucer.bake(self,art.paint,"Блюдца")
	var emblems:=B.new()
	for k in r.hazards.size():
		var x:=Yard.START+float(r.hazards[k])*Round.DIST
		var z:=Yard.walking_z(float(r.hazards[k]))
		for sign_z:float in [-1.,1.]:
			var at:=Yard.path(x,z+sign_z*.64)
			emblems.rim(at+U*.014,U,.133,.018,B.GOLD,B.METAL,16)
			emblems.rod(at-U*.012,at+U*.011,.154,B.SEA,B.SOLID,16)
			var ray:=X.rotated(U,-.52)
			for side in [-1.,1.]:
				emblems.line(at+ray*.09+U*.022,at-ray*.061+Z*.078*side+U*.022,.015,B.CREAM)
	emblems.bake(self,art.paint,"Метки на плитке")
	art.lights(self,Yard.START-1.23,Yard.END+1.143,-1.383,2.578)


func _music(present:bool)->void:
	var center:=Yard.path(-.652,.487)
	art.table(self,center,1.221,.496,B.SEA)
	for i in 3:
		var bottle:=art.tumbler(self,i)
		bottle.position=center+Vector3((i-1)*.277,Yard.DESK+.001,-.046)
		bottle.scale=Vector3(1.134,1.148-i*.126,1.134)
		bottles.append(bottle)
		tips.append(bottle.position+U*Yard.BOTTLE_H*bottle.scale.y)
	for j in 2:
		spoons.append(art.straw(self,j))
	accordion=art.kit.make(self,"song")
	art.lights(self,-1.786,1.772,-.861,2.708)
	var case_top:=B.node(self,"Мелочь",Yard.path(.878,.683))
	case_top.rotation.y=-.224
	var case_body:=B.new()
	case_body.bevel(U*.047,Vector3(.561,.091,.371),.044,B.RUSSET,B.TIMBER)
	case_body.bevel(U*.088,Vector3(.532,.029,.343),.014,B.MULBERRY,B.CLOTH)
	case_body.bevel(Vector3(.0,.192,-.16),Vector3(.54,.343,.07),.033,B.BRASS,B.TIMBER)
	case_body.bevel(Vector3(.0,.202,-.133),Vector3(.509,.296,.03),.013,B.RED,B.CLOTH)
	if present:
		var printout:=art.kit.make(case_top,"print")
		printout.position=Vector3(.0,.23,-.109)
		printout.rotation.z=.054
	else:
		case_body.daisy(Vector3(.0,.227,-.112),.078,B.LEMON)
	case_body.bake(case_top,art.paint,"Футляр")
	for i in 16:
		var disc:=art.kit.make(case_top,"coin")
		disc.scale=Vector3.ONE*.54
		disc.rotation.x=-PI*.5
		disc.position=Vector3((i%5-2)*.084,.118+.028*floori(i/10.),-.026+.096*(floori(i/5.) as int%2))
		disc.hide()
		ribbons.append(disc)


func _circle()->void:
	art.ring(self)
	art.lights(self,-2.014,2.014,-1.239,2.676)
	for item in ["left","right"]:
		soft.append(art.kit.make(self,item))


func react(code:String,r:Round)->void:
	if code=="reset":
		flecks.clear()
		for part in bits:
			part.hide()
		_first=true
	elif code=="won":
		folks.hero.silent_reaction(1.32,"kind")
		folks.active_guest.silent_reaction(1.26,"kind")
		if _kind=="concert":
			burst(Vector3(.091,1.33,.441),.712)
	elif code=="spill":
		burst(tray.position+U*.361,.516)
	elif code in ["puff","bonk"]:
		burst(Vector3(r.touch_at,1.161,.0),1.078)
	elif code.begins_with("note") and r.recent_ok:
		_note=r.recent
		_tap=.283


func burst(at:Vector3,power:float)->void:
	flecks.clear()
	for j in bits.size():
		var node:=bits[j]
		var a:=2.399*j
		var h:=.361+.82*absf(sin(a*2.217))
		var v:=Vector3(cos(a)*h,1.319+h*.994,sin(a)*h)*power
		var spread:=Vector3(sin(a)*.041,.053*cos(a),.063*sin(a*2.461))
		flecks.append({"p":at+spread,"v":v,"rate":Vector3(cos(a),sin(a),cos(2.*a))*4.1,"t":.0,"h":h})
		node.position=at+spread
		node.show()


func _float(dt:float)->void:
	for j in flecks.size():
		var body:=flecks[j]
		var n:=bits[j]
		if not n.visible:
			continue
		body.t+=dt
		body.v.y-=dt*(3.72 if _kind=="rematch" else 7.68)
		body.p+=body.v*dt
		if body.p.y<.1 or body.t>1.16:
			n.hide()
			continue
		n.position=body.p
		n.rotation+=body.rate*dt
		n.scale=Vector3.ONE*body.h*(1.-smoothstep(.359,1.16,float(body.t)))


func pose(r:Round,dt:float)->void:
	_clock+=dt
	_tap=maxf(.0,_tap-dt)
	for i in art.festival.size():
		art.festival[i].rotation.x=.134+sin(_clock*2.053+i*.44)*(.068 if _quiet else .231)
	folks.setup_pose(r,dt)
	match _kind:
		"tea":
			folks.tea(r,dt,tray,cup,cups,table_point.y)
			for j in ribbons.size():
				var f:=fposmod(_clock*.746+j*.333,1.)
				ribbons[j].position=Vector3(.165+.058*f+.037*sin(f*5.),.751+f*.227,.019)
				ribbons[j].scale=Vector3.ONE*(.437+f*1.214)*sin(f*PI)
		"concert":
			folks.concert(r,dt,tips,spoons,accordion)
			for i in 3:
				var beat:float=sin((.283-_tap)*TAU*5.781)*(_tap/.283) if i==_note else .0
				bottles[i].rotation.z=.052*beat
				bottles[i].position.y=Yard.path(.0,.487).y+Yard.DESK+.001+.004*absf(beat)
			for i in ribbons.size():
				ribbons[i].visible=i<r.hits
		"rematch":
			folks.pillows(r,dt,soft)
	folks.finish()
	if folks.pin_gap>max_gap:
		max_gap=folks.pin_gap
		for key:String in folks._last_hands:
			if folks._last_hands[key]>=max_gap:
				_gap_label=key
	max_step=maxf(max_step,folks.foot_gap)
	_float(dt)
	_frame(r,dt)


func _frame(r:Round,dt:float)->void:
	var aim:=Vector3(.0,1.105,.0)
	var eye:=Vector3(.31,1.731,3.425)
	var field:=44.
	var won:=smoothstep(.0,.813,r.age) if r.state=="won" else .0
	match _kind:
		"tea":
			var h:=folks.hero.position
			var towards:=smoothstep(.73,1.,r.progress)
			var turn:=smoothstep(.0,.918,r.time)
			aim=h+Vector3(.061+.319*turn*(1.-towards),1.057,-.277-.249*towards)
			eye=h+Vector3(2.262+.414*towards,1.86+.21*sin(r.progress*PI),2.074+.483*turn-.683*towards)
			field=44.97
			aim.y+=.143*won
			eye.z-=.274*won
			# Before lifting the tray, show the entire route and the person
			# waiting at its far end. The close shot takes over as we turn.
			if not _quiet:
				var closeup:=smoothstep(.0,1.106,r.time)
				aim=Vector3(-1.6,1.014,-.214).lerp(aim,closeup)
				eye=Vector3(-1.825,2.934,6.242).lerp(eye,closeup)
				field=lerpf(50.,field,closeup)
		"concert":
			aim=Vector3(-.028,1.094,.119)
			eye=Vector3(-.237,1.716,3.512)
			field=43.749
		"rematch":
			var x:float=(float(r.x[0])+float(r.x[1]))*.5
			var space:float=float(r.x[1])-float(r.x[0])
			aim=Vector3(x*.318,.995,.0)
			eye=Vector3(.052+x*.114,1.972,3.764+maxf(.0,space-1.)*.131)
			field=43.85
	if not _quiet:
		eye.x+=.066*sin(_clock*.784)
		eye.y+=.029*sin(_clock*1.21)
		if _kind=="rematch":
			eye.z-=.079*r.recoil
	var rate:=1. if _first or _kind=="tea" and r.time<1.106 else 1.-exp(-dt*14.981)
	_at=_at.lerp(aim,rate)
	_eye=_eye.lerp(eye,rate)
	_first=false
	var viewport:=get_viewport().get_visible_rect().size
	var ratio:=viewport.x/maxf(1.,viewport.y)
	# In a narrow window keep the actors close enough to read the hands.
	# The opening shot still needs both tables in view at once.
	var narrow:=1.-smoothstep(.53,1.271,ratio)
	if _kind=="tea" and not _quiet:
		narrow*=smoothstep(.176,1.106,r.time)
	var grow:=lerpf(1.31,1.09,narrow)/ratio
	camera.fov=clampf(field*maxf(1.,grow),39.,lerpf(81.,67.,narrow))
	camera.position=_at+(_eye-_at)*maxf(1.,lerpf(.835,.691,narrow)/ratio)
	camera.look_at(to_global(_at),U)
	shade.position=_at+Vector3(.34,1.169,1.368)
	shade.light_energy=(1.361 if _night else .461)+.138*won


func screen_point(at:Vector3)->Vector2:
	return camera.unproject_position(to_global(at))


func contacts()->Dictionary:
	return {"palms":folks.pin_gap,"feet":folks.foot_gap,"max_palms":max_gap,"max_feet":max_step,
		"limit":_gap_label,"hands":folks.pinned,"who":str(folks.active_guest.get_meta("clock_id")),
		"actors":folks.riders.size(),"kind":_kind}
