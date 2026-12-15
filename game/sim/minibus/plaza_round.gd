extends RefCounted

## Three activities share the same ticket and controller. World coordinates
## in the ring are metres. The bottle tracks are in seconds, independent of
## the render rate and the audio decoder's latency.
const Ticket:=preload("postcard.gd")
const STEP:=1./120.
const DIST:=7.36
const BOUND:=1.512
const LANES:=["left","act","right"]
const MELODIES:=[
	[1,0,1,2,2,1,0,1,0,1,2,1,0,2,1,0],
	[0,1,2,2,0,2,1,0,2,1,0,0,1,0,1,2],
	[2,1,0,2,2,1,0,1,2,2,1,0,1,2,1,0],
]
const BEATS:=[.0,1.,2.,3.,4.5,5.5,6.5,7.5,9.,10.,11.,12.,13.5,14.5,15.5,16.5]
var card:Dictionary
var kind:String
var assist:=false
var reduced:=false
var state:="ready"
var paused:=false
var choice:=0
var age:=.0
var time:=.0
var elapsed:=.0
var elapsed_intro:=.0
var score:=0
var stars:=0
var tries:=0
var tender:=0
var finished:=false
var events:Array[Dictionary]=[]
var _left:=.0
var _seed:=0
# A loaded serving tray, driven by walking speed and side-to-side inertia.
var distance:=.0
var speed:=.0
var progress:=.0
var tilt:=.0
var tilt_v:=.0
var rock:=.0
var rock_v:=.0
var spills:=0
var spill_age:=100.
var support:=.0
var alarm:=.0
var lowering:=.0
var unsteady:=.0
var strain:=.0
var hazards:=[.183,.475,.749]
var _step:=0
# A call-and-response melody played on three tuned bottles.
var melody:Array=[]
var beat:=.827
var due:=0
var clock:=.0
var hits:=0
var perfect:=0
var combo:=0
var best_combo:=0
var misses:=0
var quality:=.0
var recent:=-1
var recent_ok:=false
var recent_age:=99.
var next_partner:=0
var partner:=-1
var partner_age:=99.
var _lock:=.0
# A soft ring. The body masses are separate from the spring in each pillow.
var x:=[-.69,.69]
var v:=[.0,.0]
var forces:=[.0,.0]
var charged:=[.0,.0]
var strikes:=[.0,.0]
var cool:=[.0,.0]
var impact:=[.0,.0]
var shots:=[0,0]
var opponent:=.0
var contact:=.0
var recoil:=.0
var touch_at:=.0
var controls:=.0
var points:=[0,0]
var rest:=.0
var edge:=[.0,.0]
var leg:=.0
var winner:=-1
var _states:=[false,false]
var _holding:=false
var _timer:=.0


func _init(info:Dictionary,easy:bool,calm:bool)->void:
	card=info.duplicate()
	kind=str(info.kind)
	assist=easy
	reduced=calm
	_seed=absi((str(card.id)+"/"+str(card.serial)).hash())
	melody=MELODIES[_seed%MELODIES.size()]
	tries=int(info.get("attempts",0))
	_begin()


func _emit(code:String)->void:
	events.append({"code":code})


func _begin()->void:
	state="ready"
	age=.0
	time=.0
	_left=.0
	score=0
	stars=0
	tender=0
	_holding=false
	distance=.0
	progress=.0
	speed=.0
	tilt=.0
	tilt_v=.0
	rock=.0
	rock_v=.0
	strain=.0
	support=.0
	spills=0
	spill_age=99.
	lowering=.0
	unsteady=.0
	alarm=.0
	_step=0
	var offset:=.034*sin(_seed%17)
	hazards=[.189+offset,.466-offset,.735+offset]
	clock=.0
	due=0
	next_partner=0
	hits=0
	perfect=0
	combo=0
	best_combo=0
	misses=0
	quality=.0
	recent=-1
	recent_age=99.
	partner=-1
	partner_age=99.
	_lock=.0
	x=[-.69,.69]
	v=[.0,.0]
	forces=[.0,.0]
	charged=[.0,.0]
	strikes=[.0,.0]
	cool=[.0,.0]
	impact=[.0,.0]
	shots=[0,0]
	_states=[false,false]
	points=[0,0]
	rest=.0
	leg=.0
	winner=-1
	contact=.0
	recoil=.0
	controls=.0
	touch_at=.0
	opponent=.0
	_timer=.0
	_emit("reset")


func suspend(on:bool)->void:
	if paused==on or finished:
		return
	choice=0
	paused=on
	_holding=false
	charged[0]=.0
	_emit("paused")


func _close()->void:
	if finished:
		return
	finished=true
	_emit("finish")


func command(code:String,on:bool=true)->void:
	if finished:
		return
	if not on:
		if code=="act":
			if not paused and kind=="rematch" and state=="play" and _holding:
				_fire(0)
			_holding=false
		return
	if code in ["pause","back"]:
		suspend(not paused)
		return
	if code=="easy" or code=="risk":
		assist=not assist
		_emit("ding" if assist else "click")
		return
	if paused:
		if code in ["exit","leave"] or choice==1 and code=="act":
			_close()
		elif code in ["resume","act"]:
			suspend(false)
		elif code in ["left","right","up","down"]:
			choice=1-choice
			_emit("click")
		return
	if code=="exit":
		if state=="play":
			suspend(true)
			choice=1
		else:
			_close()
		return
	if state in ["won","lost"]:
		if age>.363 and code=="act":
			if state=="won":
				_close()
			else:
				_begin()
		return
	if code not in ["act","right","left","up","down"]:
		return
	if state=="ready":
		state="play"
		age=.0
		tries+=1
		_emit("clip")
		if kind=="concert":
			return
	if code=="act" or code=="up" and kind=="tea":
		_holding=code=="act"
		if kind=="rematch":
			charged[0]=.155
	if kind=="concert" and code in LANES:
		_note(LANES.find(code))


func _end(result:int)->void:
	if state!="play":
		return
	score=clampi(result,0,1000)
	stars=Ticket.grade(score)
	tender=Ticket.amount(kind,stars)
	if tender>int(card.get("funds",1000000)):
		tender=0
	state="won" if stars>0 else "lost"
	age=.0
	_holding=false
	_emit("solve" if stars>0 else "miss")
	_emit("won" if stars>0 else "lost")


func tick(delta:float,axis:=.0,forward:=false)->void:
	if paused or finished or not is_finite(delta) or delta<=.0:
		return
	_left+=minf(delta,.2)
	while _left+.00000001>=STEP:
		_left-=STEP
		age+=STEP
		elapsed+=STEP
		partner_age+=STEP
		recent_age+=STEP
		spill_age+=STEP
		recoil=maxf(.0,recoil-STEP*3.9)
		if state!="play":
			elapsed_intro+=STEP
			continue
		time+=STEP
		match kind:
			"tea": _tray(clampf(axis,-1.,1.),_holding or forward)
			"concert": _tune()
			"rematch": _ring(clampf(axis,-1.,1.))


func _tray(axis:float,moving:bool)->void:
	if progress>=1.:
		lowering=minf(1.,lowering+STEP*1.32)
		speed=move_toward(speed,.0,STEP*5.1)
		if lowering>=1.:
			_end(1000-spills*115-roundi(minf(296.,maxf(.0,unsteady-.186)*147.))-mini(112,roundi(maxf(.0,time-13.)*9.)))
		return
	var go:=.0
	if moving and time>.65:
		go=(.827 if assist else 1.035)*clampf((DIST-distance)*3.8,.242,1.)
	speed=move_toward(speed,go,STEP*(1.66 if moving else 3.187))
	distance=minf(DIST,distance+speed*STEP)
	progress=distance/DIST
	var n:=floori(distance/.467)
	if n>_step:
		_step=n
		_emit("step")
	var f:=progress
	var wake:=.0
	for i in hazards.size():
		var d:float=(f-float(hazards[i]))/.097
		wake+=(1. if i!=1 else -1.)*exp(-d*d)
	var pull:=(-.137*sin(f*TAU*2.02+.37)+.281*wake-.033*sin(f*TAU*6.9))*speed
	if assist:
		pull*=.499
	var target:=pull+axis*(.197 if assist else .296)
	tilt_v+=(target-tilt)*53.*STEP-tilt_v*STEP*8.52
	tilt=clampf(tilt+tilt_v*STEP,-.462,.462)
	rock_v+=((tilt*.245+tilt_v*.023)-rock)*84.*STEP-rock_v*STEP*6.75
	rock=clampf(rock+rock_v*STEP,-.079,.079)
	support=clampf((tilt+rock)/.334,-1.36,1.36)
	unsteady+=absf(support)*speed*STEP*.58
	if spill_age>.92:
		alarm=move_toward(alarm,1. if absf(support)>.945 else .0,STEP*(2.75 if absf(support)>.945 else 3.24))
	strain=move_toward(strain,absf(support),STEP*4.4)
	if alarm>=1.:
		spills+=1
		spill_age=.0
		alarm=.0
		speed*=.42
		tilt_v=-tilt*5.
		_emit("spill")
		if spills>=3:
			_end(0)


func scheduled(i:int)->float:
	return 1.21+float(BEATS[clampi(i,0,BEATS.size()-1)])*beat


func _note(lane:int)->void:
	if _lock>.0 or due>=melody.size():
		return
	var delta:=absf(clock-scheduled(due))
	recent=lane
	recent_age=.0
	recent_ok=false
	_lock=.097
	_emit("note"+str(lane+1))
	if delta>(.49 if assist else .322):
		return
	if lane!=melody[due]:
		combo=0
		_emit("miss")
		return
	hits+=1
	combo+=1
	best_combo=maxi(best_combo,combo)
	recent_ok=true
	quality+=clampf(1.-delta*.91,.49,1.)
	perfect+=int(delta<.14)
	due+=1
	if combo%4==0:
		_emit("coin")


func _tune()->void:
	_lock=maxf(.0,_lock-STEP)
	var change:=STEP*(.84 if assist else 1.)
	if assist and due<melody.size() and clock+change>=scheduled(due):
		clock=minf(clock+change,maxf(clock,scheduled(due)))
	else:
		clock+=change
	if next_partner<melody.size() and clock>=scheduled(next_partner)-beat*.551:
		partner=melody[next_partner]
		partner_age=.0
		next_partner+=1
		_emit("hint"+str(partner+1))
	if not assist and due<melody.size() and clock>scheduled(due)+.337:
		due+=1
		misses+=1
		combo=0
		_emit("miss")
	if due>=melody.size() and clock>scheduled(melody.size()-1)+.538:
		_end(roundi((quality*.71+hits*.29)*1000./melody.size()))


func _fire(i:int)->void:
	if rest>.0 or cool[i]>.0 or strikes[i]>.0 or state!="play":
		return
	forces[i]=clampf(charged[i],.251,1.)
	charged[i]=.0
	strikes[i]=1.
	cool[i]=.68
	shots[i]+=1
	_states[i]=false
	_emit("swish")


func reach(i:int)->float:
	return .498-.089*charged[i]+.14*thrust(i)-.058*impact[i]


func thrust(i:int)->float:
	return sin(PI*pow(1.-clampf(strikes[i],.0,1.),.79))


func _ring(axis:float)->void:
	if rest>.0:
		rest=maxf(.0,rest-STEP)
		for i in 2:
			x[i]=lerpf(edge[i],.69 if i==1 else -.69,1.-smoothstep(.13,.994,rest))
			impact[i]=maxf(.0,impact[i]-STEP*3.78)
		if rest==.0:
			_timer=.0
			leg=.0
			_emit("clip")
		return
	leg+=STEP
	controls=axis
	var gap:float=x[1]-x[0]
	var attack:float=clampf((gap-.932)*4.26,.0,1.)
	opponent=attack
	for i in 2:
		cool[i]=maxf(.0,cool[i]-STEP)
		strikes[i]=maxf(.0,strikes[i]-STEP*2.38)
		impact[i]=maxf(.0,impact[i]-STEP*3.78)
	if _holding and cool[0]<=.0:
		charged[0]=minf(1.,charged[0]+STEP*1.45)
		if charged[0]>=1.:
			_fire(0)
	_timer+=STEP
	if cool[1]<=.0 and gap<1.447 and _timer>.659:
		charged[1]=minf(1.,charged[1]+STEP*(.882 if assist else 1.17))
		if charged[1]>=.771+.088*sin(.762*_seed+shots[1]):
			_fire(1)
			_timer=.0
	for i in 2:
		var aim:float=axis
		if i==0 and absf(aim)<.1 and (_holding or charged[0]>.0):
			aim=attack*(.97 if assist else .655)
		if i==1:
			aim=-attack*(.69 if assist else .858)
		var friction:float=clampf(1.-.835*impact[i],.19,1.)
		var desired:=aim*1.137
		v[i]+=clampf(desired-float(v[i]),-1.59,1.59)*STEP*5.79*friction
		x[i]+=v[i]*STEP
	var padding:=reach(0)+reach(1)
	var overlap:float=padding-(x[1]-x[0])
	contact=move_toward(contact,clampf(overlap*9.,.0,1.),STEP*13.)
	if overlap>.0:
		var hit:=[.0,.0]
		for i in 2:
			if strikes[i]>.19 and not _states[i] and thrust(i)>.356:
				_states[i]=true
				hit[i]=.916+float(forces[i])*1.76
		var difference:float=hit[0]-hit[1]*(.665 if assist else .896)
		if hit[0]+hit[1]>.0:
			touch_at=lerpf(x[0]+reach(0),x[1]-reach(1),.5)
			recoil=1.
			_emit("puff" if difference>=.0 else "bonk")
			if absf(difference)<.13:
				v[0]-=.472
				v[1]+=.472
			else:
				var knocked:=int(difference>.0)
				impact[knocked]=1.
				v[knocked]=difference
				v[1-knocked]-=difference*.149
		if overlap>.099:
			var spread:float=(overlap-.099)*.5
			x[0]-=spread
			x[1]+=spread
		var force:float=minf(19.,overlap*61.)*STEP
		v[0]-=force
		v[1]+=force
	if x[0]<=-BOUND or x[1]>=BOUND or leg>=19.:
		winner=0 if x[0]>-BOUND and (x[1]>=BOUND or x[1]+x[0]>.0) else 1
		points[winner]+=1
		if points[winner]>=2:
			_end(maxi(400,1000-roundi(maxf(.0,time-6.6)*16.)-mini(160,shots[1]*26)-points[1]*106) if winner==0 else 0)
		else:
			rest=1.533
			edge=x.duplicate()
			controls=.0
			forces=[.0,.0]
			strikes=[.0,.0]
			cool=[.0,.0]
			charged=[.0,.0]
			contact=.0
			v=[.0,.0]
			_emit("ding" if winner==0 else "wrong")


func result()->Dictionary:
	return {"state":state if state in ["won","lost"] else "left","active":false,
		"serial":int(card.serial),"id":card.id,"kind":kind,"score":score,"stars":stars,
		"attempts":tries,"assist":assist,"time":snappedf(time,.01),"hits":hits,
		"combo":best_combo,"spills":spills,"shots":shots.duplicate()}


func report()->Dictionary:
	var r:=result()
	r.active=not finished
	r.paused=paused
	r.state=state
	r.choice=choice
	r.age=snappedf(age,.01)
	r.progress=progress
	r.speed=speed
	r.tilt=support
	r.due=due
	r.note=melody[due] if due<melody.size() else -1
	r.until=scheduled(due)-clock if due<melody.size() else .0
	r.partner=partner
	r.positions=x.duplicate()
	r.charge=charged.duplicate()
	r.points=points.duplicate()
	r.winner=winner
	return r
