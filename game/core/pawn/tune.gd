extends RefCounted
## The needle and signal both update on the simulation clock, so the same
## analogue input works at 30 or 60Hz. A missed channel is never a lock.
var lot:Dictionary
var elapsed:=.0
var dial:=.1
var speed:=.0
var wheel:=.0
var aiming:=-1.
var press:=false
var pause:=false
var live:=true
var state:="tune"
var channel:=0
var stations:=0
var score:=.0
var focus:=.0
var pulse:=.0
var countdown:=.0
var misses:=0
var total_miss:=0
var wage:=0
var _now:=.0
var _mid:=[.69,.28,.78]
var _shot:=false
var _signal:=0.
var result:={}


func _init(options:Dictionary) -> void:
	lot=options.duplicate()
	var n:=int(lot.get("seed",13))
	_mid[0]=.592+.021*(n%11)
	_mid[1]=.185+.029*((n+2)%8)
	_mid[2]=.645+.018*((n*11+8)%13)
	_quote()


func target() -> float:
	if channel==0:
		return _mid[channel]
	var swing:=.042 if channel==1 else .091
	var rate:=1.51 if channel==1 else 1.82
	return float(_mid[channel])+swing*sin(_now*rate+channel)*clampf(1.-.18*misses,.21,1.)


func width() -> float:
	return minf(.176,.092-.012*channel+misses*.021+float(lot.condition-60)*.00016+.007*floorf(_now/7.))


func quality() -> float:
	if state!="tune":
		return 1.
	return clampf(1.-smoothstep(.02,width()*2.67,absf(target()-dial)),.0,1.)


func hit() -> void:
	_shot=true


func _quote() -> void:
	wage=mini(int(lot.cap),roundi(int(lot.cap)*(.35+.49*stations/3.+.16*score/3.)/10.)*10)


func tick(dt:float) -> String:
	if pause or not live:
		return ""
	var note:=""
	var span:=minf(.1,dt)
	while span>.00001:
		var h:=minf(span,1./90.)
		var edge:=_step(h)
		if edge!="":
			note=edge
		span-=h
	_shot=false
	return note


func _step(dt:float) -> String:
	elapsed+=dt
	pulse=maxf(.0,pulse-dt*2.21)
	match state:
		"watch":
			countdown-=dt
			if countdown<=.0:
				if stations>=3:
					state="offer"
					return "offer"
				state="tune"
				channel+=1
				_now=.0
				focus=.0
				misses=0
				aiming=-1.
				press=false
				speed=.0
				return "next"
		"exit":
			countdown-=dt
			if countdown<=.0 and live:
				live=false
				result={"sold":true,"lot":lot.lot,"serial":lot.serial,"cash":wage,"stations":stations,"score":score,"misses":total_miss}
				return "sold"
		"offer":
			if _shot:
				_shot=false
				state="exit"
				countdown=.82
				return "cash"
		"tune":
			if elapsed<.33:
				return ""
			_now+=dt
			if aiming>=0.:
				dial=move_toward(dial,aiming,dt*1.72)
				speed=.0
			else:
				speed=move_toward(speed,wheel*.63,dt*(4.6 if absf(wheel)>.05 else 7.1))
				dial=clampf(dial+speed*dt,.0,1.)
				if dial in [.0,1.]:
					speed=.0
			var diff:=absf(dial-target())
			if diff<=width():
				focus=minf(1.,focus+dt*(2.43 if not press else 4.8))
			else:
				focus=maxf(.0,focus-dt*3.27)
			if _shot:
				_shot=false
				if diff<=width():
					focus=1.
				else:
					misses+=1
					total_miss+=1
					return "static"
			if focus>=1.:
				stations+=1
				score+=clampf(1.-.64*diff/width()-.074*misses,.18,1.)
				_quote()
				state="watch"
				pulse=1.
				countdown=1.23
				return "chime"
	return ""


func finish() -> void:
	live=false
	result={"sold":false,"lot":lot.lot,"serial":lot.serial,"cash":0,"stations":stations}


func report() -> Dictionary:
	return {"active":live,"state":state,"channel":channel,"dial":dial,"target":target(),"width":width(),"signal":quality(),"focus":focus,
		"ready":stations,"cash":wage,"misses":total_miss,"paused":pause}

