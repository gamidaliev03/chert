extends RefCounted
## Fixed-step run shared by native, web and synchronous QA. No scene nodes,
## wall clock or save slots are touched by a race.
const Road:=preload("road.gd")
const Body:=preload("chassis.gd")
const STEP:=1./90.
const FRIEND_NAMES:=["Оля","Санёк","Лёха"]
const HAZARDS:=[
	# station, lane from centre in standard road, cruise speed, model
	[66., -4.82, 7.2, "taxi"],
	[137., 4.85, 7.2, "plum"],
	[241.,-4.55, 6.65,"touring"],
	[354., 5.05, 8.9, "mint"],
	[477.,-5.27, 5.7, "delivery"],
	[546., 4.65, 8.4, "plum"],
	[663.,-4.62, 7.14,"taxi"],
	[791., 4.92, 8.3, "delivery"],
	[858.,-2.25, 9.1, "mint"],
	[953., 3.25, 6.8, "plum"],
	[1027.,-4.4, 7.5, "taxi"],
	[1083., 4.1, 5.8, "touring"]
]
# Clusters of loose street furniture sit outside the fastest racing line.
const BOXES:=[
	[96.,-6.02,0],[224.,5.48,1],[265.,-6.04,1],[360.,6.53,0],
	[501.,-5.47,1],[578.,-12.4,1],[618.,6.06,0],[710.,-6.41,0],
	[759.,6.05,0],[817.,-5.2,1],[892.,6.3,1],[972.,-4.54,1],
	[1055.,4.28,0],[1091.,-5.05,1],[1117.,5.52,1]
]
var road:=Road.new()
var hero:Body
var fleet:Array[Body]=[]
var police:Array[Body]=[]
var traffic:Array[Body]=[]
var events:Array[Dictionary]=[]
var state:="running"
var reason:="practice"
var hard:=false
var boost:=0
var charges:=0
var time:=.0
var split:=.0
var target:=70.
var limit:=102.
var chapter:=0
var best_s:=.0
var route:=""
var rival:Body
var gap:=18.
var pressure:=.0
var grace:=.0
var caught_by:=""
var mask:=0
var passed:=0
var hits:=0
var combo:=.0
var drifts:=.0
var record:=.0
var style:=0
var scraps:=0
var attempt:=1
var retries:=0
var assist:=false
var pin:=.0
var heat_delta:=.0
var current_horn:=.0
var _stored:Dictionary={}
var _rest:=.0
var _boost_cool:=.0
var _quiet:=.0
var _interrupted:=false
var _next_call:=0
var _voice_wait:=.0
var _tactics:=.0
var _calls:=[
	[40.,"patrol"],[119.,"signal"],[321.,"quay"],[647.,"bag"],[955.,"clock"]
]


func _init(options:Dictionary={}) -> void:
	reason=str(options.get("reason","practice"))
	hard=bool(options.get("hard",false))
	if reason=="traffic":
		_calls.pop_front()
	boost=clampi(int(options.get("boost",0)),0,3)
	charges=boost
	hero=Body.new(str(options.get("car","cherry")))
	# The van is a heavy vehicle. A fair time is relative to its actual pace.
	target=ceilf(Road.FINISH/hero.vmax+(8. if hard else 12.))
	limit=target+(17. if hard else 36.)
	fleet.append(hero)
	for i in 3:
		var cruiser:=Body.new("cherry","patrol",i)
		fleet.append(cruiser)
		police.append(cruiser)
	for i in HAZARDS.size():
		var spec:Array=HAZARDS[i]
		var mover:=Body.new(spec[3],"traffic",i)
		mover.lane=spec[1]
		mover.pace=spec[2]
		fleet.append(mover)
		traffic.append(mover)
	_save()
	_place()


func _place() -> void:
	var start:float=Road.CHECKS[chapter]
	var vx:=.0 if chapter==0 else hero.vmax*.39
	hero.place(road,start,.0,vx)
	rival=police[0]
	for i in police.size():
		var car:=police[i]
		car.side=-1. if i%2==0 else 1.
		car.asleep=i>chapter
		car.lights=true
		car.launch=Road.CHECKS[i]-3. if i>0 else -25.
		if not car.asleep:
			car.place(road,start-16.-i*5.,car.side*(2.3+i*.65),vx)
		else:
			car.place(road,car.launch+16.,car.side*(road.width(car.launch)-1.67))
	for i in traffic.size():
		var car:=traffic[i]
		var spec:Array=HAZARDS[i]
		car.asleep=true
		car.lights=false
		car.place(road,spec[0],_track(spec[0],car.lane))
		car.launch=car.s-103.
		car.indicator=.0
	state="running"
	gap=16.
	best_s=start
	grace=3.25 if assist else 2.
	pin=.0
	heat_delta=.0
	pressure=.0
	caught_by=""
	combo=.0
	current_horn=.0
	_rest=.0
	_boost_cool=.0
	_quiet=.0
	_voice_wait=.0
	_tactics=.0
	_next_call=0
	_interrupted=false
	while _next_call<_calls.size() and _calls[_next_call][0]<=start:
		_next_call+=1
	events.clear()


func _save() -> void:
	split=time
	_stored={"time":time,"chapter":chapter,"route":route,"mask":mask,"hits":hits,
			"style":style,"drifts":drifts,"record":record,"charges":charges,
			"scraps":scraps,"passed":passed}


func retry(all:bool=false) -> void:
	attempt+=1
	if state=="lost":
		retries+=1
	assist=retries>=2 and not hard
	if all or chapter==0:
		time=.0
		chapter=0
		route=""
		mask=0
		hits=0
		style=0
		drifts=.0
		record=.0
		charges=boost
		scraps=0
		passed=0
		_save()
	else:
		for key in _stored:
			set(key,_stored[key])
	_place()


func signals() -> int:
	return (mask&1)+((mask>>1)&1)+((mask>>2)&1)


func stars() -> int:
	if state!="won":
		return 0
	return 1+int(clean_time()<=target)+int(signals()==3)


func clean_time() -> float:
	return time+2.*hits


func score() -> int:
	var bonus:=900+roundi(maxf(.0,target+10.-time)*19.) if state=="won" else 0
	return maxi(0,int(best_s*2.)+signals()*295+bonus+style-hits*68)


func signal_target() -> int:
	var i:=road.friend_in_range(hero.s)
	return i if i>=0 and not mask&(1<<i) else -1


func boost_ready() -> bool:
	return charges>0 and _boost_cool<=.0 and hero.burn<=.0


func advance(dt:float,gas:float,turn:float,drift:bool,horn:bool=false,power:bool=false) -> void:
	events.clear()
	if state!="running" or not is_finite(dt) or dt<.0:
		return
	if horn and current_horn<=.07:
		current_horn=.61
		events.append({"event":"horn"})
	if power and boost_ready():
		hero.burn=.89+.075*boost
		charges-=1
		_boost_cool=1.70
		events.append({"event":"boost"})
	_rest+=minf(dt,.18)
	while _rest+.0000001>=STEP and state=="running":
		_rest-=STEP
		_tick(clampf(gas,-1.,1.),clampf(turn,-1.,1.),drift)


func _tick(gas:float,turn:float,drift:bool) -> void:
	time+=STEP
	_quiet=maxf(.0,_quiet-STEP)
	grace=maxf(.0,grace-STEP)
	current_horn=maxf(.0,current_horn-STEP)
	_boost_cool=maxf(.0,_boost_cool-STEP)
	_voice_wait=maxf(.0,_voice_wait-STEP)
	_tactics+=STEP
	if current_horn>.0:
		var friend:=signal_target()
		if friend>=0:
			mask|=1<<friend
			pressure=maxf(.0,pressure-.13)
			events.append({"event":"signal","index":friend})
			if friend==0:
				_say("reply")
	var was_wet:=hero.wet
	if assist and absf(turn)<.05 and hero.speed>3. and absf(hero.angle)>.05:
		turn=clampf(-hero.angle*.45,-.24,.24)
	hero.tick(road,gas,turn,drift,STEP)
	if hero.wet and not was_wet and hero.speed>5.:
		events.append({"event":"spray"})
	for cruiser in police:
		if cruiser.asleep:
			if best_s<cruiser.launch:
				continue
			cruiser.asleep=false
			cruiser.lights=true
			events.append({"event":"siren","index":cruiser.number})
		_pursue(cruiser)
	for car in traffic:
		if car.asleep and (best_s<car.launch or car.s<hero.s-59.):
			continue
		if car.asleep:
			car.asleep=false
			car.v=Road.forward(car.yaw)*car.pace
		if car.s<hero.s-64. or car.s>Road.END-11.:
			car.asleep=true
			continue
		_commute(car)
	_contacts()
	hero.contain(road,maxf(-24.,float(Road.CHECKS[chapter])-30.))
	for car in police:
		if not car.asleep:
			car.contain(road,Road.START+2.)
	for car in traffic:
		if not car.asleep:
			car.contain(road,Road.START+2.)
	_hazards()
	if hero.strike>2.55 and _quiet<=.0:
		hits+=1
		if gap<15. and grace<=.0:
			var shock:=.107+minf(.17,hero.strike*.012)
			pressure+=shock*(1.15 if hard else .74 if assist else 1.)
		_quiet=.62
		combo=.0
		events.append({"event":"hit","force":hero.strike,"normal":hero.normal})
	_style()
	_heat()
	_progress()


func _track(s:float,lane:float) -> float:
	# Broaden both lanes as the fork opens, hold one bank, then rejoin.
	var divider:=smoothstep(354.,465.,s)-smoothstep(629.,735.,s)
	var bank:=signf(lane)
	var distance:=lerpf(absf(lane),9.25+(absf(lane)-3.5)*1.36,divider)
	return bank*clampf(distance,road.median(s)+1.8,road.width(s)-1.64)


func _drive(car:Body,station:float,lane:float,goal:float) -> void:
	var point:=road.map(station,lane)
	var d:=point-car.p
	var delta:=wrapf(atan2(d.x,d.y)-car.yaw,-PI,PI)
	var speed:=maxf(2.,car.speed)
	var desired:=atan2(2.*Body.BASE*sin(delta),maxf(3.,d.length()))
	var lock:=car.lock/(1.+speed*speed*.0064)
	var turn:=clampf(desired/lock*1.27-car.omega*.072,-1.,1.)
	var gap_speed:=goal-car.speed
	var gas:=clampf(gap_speed*(.59 if gap_speed<.0 else .65),-1.,1.)
	if absf(delta)>.63 and speed>12.5:
		gas=minf(.04,gas)
	car.tick(road,gas,turn,false,STEP)


func _commute(car:Body) -> void:
	var ahead:=car.s+8.3
	var lane:=_track(ahead,car.lane)
	var speed:=car.pace
	var d:=hero.s-car.s
	if d>-.1 and d<11. and absf(hero.x-car.x)<2.27:
		speed=minf(speed,maxf(.0,hero.speed+(d-6.)*.6))
	elif d<.0 and d>-34. and (current_horn>.0 or car.indicator>.0):
		car.indicator=1.63 if current_horn>.0 else car.indicator
		lane=move_toward(lane,signf(lane)*(road.width(ahead)-1.34),1.92)
		speed*=.93
	for other in traffic:
		if car!=other and not other.asleep and other.s>car.s and other.s-car.s<10. and absf(other.x-car.x)<2.:
			speed=minf(speed,maxf(.0,other.speed+(other.s-car.s-6.)*.7))
	_drive(car,ahead,lane,speed)


func _pursue(car:Body) -> void:
	var d:=hero.s-car.s
	var speed:=hero.v.dot(Road.forward(road.heading(hero.s)))
	var ahead:=car.s+clampf(6.75+maxf(.0,car.speed)*.38,7.,16.2)
	var side:=car.side
	if car.number==2:
		side=1. if sin(_tactics*.63)>.0 else -1.
	var close:=smoothstep(14.,4.,d)
	var ideal:=7.4-1.38*chapter-(2.65 if hard else .0)
	var stagger:=car.number*1.5
	var target_x:=hero.x+side*lerpf(1.9,3.13,close)
	# Respect the raised bridge and the quay as independent surfaces.
	if ahead>365. and ahead<730.:
		var branch:float=signf(hero.x) if hero.s>374. else side
		if car.s>Road.CHOICE-1. and car.s<Road.MERGE+2.:
			branch=signf(car.x)
		elif car.number==1 and car.s<453.:
			branch=-branch
		var edge:=_track(ahead,branch*(4.7 if car.number==1 else 2.65))
		target_x=lerpf(target_x,edge,smoothstep(365.,413.,ahead)-smoothstep(669.,730.,ahead))
	var nudge:=(d-ideal-stagger)*.58
	var goal:=clampf(maxf(.0,speed)+nudge,2.2,car.vmax)
	if d>14.:
		goal=maxf(goal,minf(car.vmax,hero.vmax+2.2))
	if d<.0:
		# A parked unit pulls into the scene, then lets the leader take pace.
		goal=maxf(3.5,minf(goal,speed*.65))
	if d<6. and d>-5. and absf(hero.x-car.x)<2.13 and absf(speed)<8.:
		goal=minf(goal,maxf(.0,speed+.25*(d-4.23)))
	if speed<3. and d<11.:
		target_x=hero.x+side*(1.5+car.number*.76)
		goal=clampf(d-2.+absf(speed),.0,6.)
	for other in fleet:
		if other==car or other==hero or other.asleep:
			continue
		var ds:=other.s-car.s
		if ds>-.15 and ds<17. and absf(other.x-target_x)<2.34:
			var choice:=-1. if target_x<=other.x else 1.
			if absf(other.x+choice*2.74)>road.width(ahead)-1.35:
				choice=-choice
			target_x=other.x+choice*2.74
			if ds<7. and absf(car.x-other.x)<1.82:
				goal=minf(goal,maxf(.0,other.speed+(ds-3.8)*.9))
	if ahead>Road.CHOICE-4. and ahead<Road.MERGE+3. and car.s>Road.CHOICE:
		target_x=signf(car.x)*maxf(road.median(ahead)+1.53,target_x*signf(car.x))
	var span:=road.width(ahead)-1.27
	target_x=clampf(target_x,-span,span)
	_drive(car,ahead,target_x,goal)


func _contacts() -> void:
	for i in fleet.size():
		var a:=fleet[i]
		if a.asleep:
			continue
		for j in range(i+1,fleet.size()):
			var b:=fleet[j]
			if b.asleep or absf(a.s-b.s)>6. or absf(a.x-b.x)>4.6:
				continue
			if a.contact(b):
				a.measure(road)
				b.measure(road)


func _hazards() -> void:
	for i in BOXES.size():
		if scraps&(1<<i):
			continue
		var box:Array=BOXES[i]
		if absf(hero.s-box[0])>3. or absf(hero.x-box[1])>2.6:
			continue
		var d:=road.map(box[0],box[1])-hero.p
		if absf(d.dot(Road.forward(hero.yaw)))<2.23 and absf(d.dot(Road.right(hero.yaw)))<1.43:
			scraps|=1<<i
			events.append({"event":"crate","index":i,"impulse":hero.v})
			hero.shock(2.2+absf(hero.speed)*.129,-d.normalized())
			hero.v*=.82 if box[2] else .90


func _style() -> void:
	if hero.sliding and hero.skid>.48 and hero.speed>7. and hero.strike<1.:
		var length:=absf(hero.speed)*STEP
		drifts+=length
		combo+=length
		record=maxf(record,combo)
		_interrupted=false
	elif combo>3.2 and not _interrupted:
		var points:=int(combo*(3. if combo>14. else 2.))
		if points>0:
			style+=points
			events.append({"event":"drift","score":points})
		combo=.0
		_interrupted=true
	else:
		combo=.0


func _heat() -> void:
	gap=INF
	for car in police:
		if not car.asleep:
			var h:=road.height(hero.s,hero.x)-road.height(car.s,car.x)
			var d:=sqrt(car.p.distance_squared_to(hero.p)+h*h)
			if d<gap:
				gap=d
				rival=car
	var danger:=1.-smoothstep(5.2,10.5,gap)
	var speed:=hero.v.dot(Road.forward(road.heading(hero.s)))
	var risk:=1.-smoothstep(4.,17. if hard else 14.,speed)
	var room:=road.width(hero.s)-absf(hero.x)
	if hero.s>Road.CHOICE+2. and hero.s<Road.MERGE-2.:
		room=minf(room,absf(hero.x)-road.median(hero.s))
	pin=danger*(1.-smoothstep(1.18,2.15,room))
	var gain:=maxf(danger*risk*(.37 if hard else .271),pin*.142)
	if speed<1. and gap<12.:
		gain=maxf(gain,.26)
	var relief:=(1.-maxf(pin,danger*risk))*lerpf(.023,.112,1.-danger)
	heat_delta=(gain*(1.13 if hard else .78 if assist else 1.)-relief)
	if grace>.0:
		heat_delta=-relief
	pressure=clampf(pressure+STEP*heat_delta,.0,1.)


func _progress() -> void:
	best_s=maxf(best_s,hero.s)
	if chapter<2 and best_s>=Road.CHECKS[chapter+1]:
		chapter+=1
		passed=chapter
		_save()
		events.append({"event":"check","index":chapter})
	if route=="" and best_s>=Road.CHOICE+4.:
		route="bridge" if hero.x>.0 else "quay"
		events.append({"event":"route","route":route})
	if best_s>=Road.FINISH:
		state="won"
		passed=3
	elif pressure>=1. or time>=limit:
		state="lost"
		caught_by="clock" if time>=limit else "patrol"
	if state!="running":
		events.append({"event":state})
		_say(state)
	elif _next_call<_calls.size() and _voice_wait<=.0 and best_s>=_calls[_next_call][0]:
		_say(_calls[_next_call][1])
		_next_call+=1


func _say(line:String) -> void:
	events.append({"event":"voice","line":"pursuit_"+line})
	_voice_wait=3.05


func report() -> Dictionary:
	return {"state":state,"won":state=="won","outcome":state,"car":hero.key,
		"reason":reason,"hard":hard,"hits":hits,"seconds":time,"stars":stars(),
		"score":score(),"s":hero.s,"x":hero.x,"speed":hero.speed,"yaw":hero.yaw,
		"angle":hero.angle,"lane":hero.x,"pressure":pressure,"gap":gap,"chapter":chapter+1,
		"checkpoint":passed,"attempt":attempt,"signals":signals(),"mask":mask,"drift":drifts,
		"record":record,"target":target,"limit":limit,"split":split,"best":best_s,
		"route":route,"boost":boost,"clean_time":clean_time(),"assist":assist,"charges":charges,"power":hero.burn,
		"caught_by":caught_by,"distance":Road.FINISH,"finish_in":Road.FINISH-hero.s,
		"station":hero.s,"friends":signal_target(),"police":1+chapter}

