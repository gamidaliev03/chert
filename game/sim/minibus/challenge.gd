extends RefCounted

## Local space uses one signed span for a pair of hands. Motion is integrated
## in a bounded, fixed step so render cadence cannot change an outcome.
const H := 1./120.
const LEN := {"pies":3,"punch":3,"catch":3,"song":6,"photo":1,"wallet":2,"fight":2}
const NOTES := [[0,1,-1,0,-1,1],[-1,0,1,1,0,-1],[1,-1,0,1,0,-1]]
const LANES := [[-.62,.64,-.06],[.62,-.6,.1],[.0,.63,-.62]]
var kind:=""
var pattern:=0
var easy:=false
var signals:Array[String]=[]
var clock:=.0
var age:=.0
var timer:=.0
var x:=.0
var y:=.0
var v:=.0
var vy:=.0
var target:=.0
var desired:=.0
var tolerance:=.22
var progress:=0
var count:=0
var failures:=0
var result:=0
var rival:=0
var pulse:=.0
var spring:=.0
var charge:=.0
var opponent:=.0
var flying:=.0
var roll:=.0
var tip:=.0
var held:=false
var direction:=0
var flash:=.0
var good:=true
var _debt:=.0
var _rest:=.0
var _released:=false
var _energy:=.0
var _accuracy:=.0
var _camera:=.0
var _go:=false


func _init(action:String,variation:int,assist:=false) -> void:
	kind=action
	pattern=posmod(variation,3)
	easy=assist
	count=int(LEN.get(kind,1))
	_prepare()


func assist(on:bool)->void:
	easy=on
	match kind:
		"pies":tolerance=.79 if easy else .645
		"punch":tolerance=.26 if easy else .171
		"catch":tolerance=.41 if easy else .32
		"song":timer=.82 if easy else .63
		"photo":tolerance=.29 if easy else .184
		"wallet":tolerance=.341 if easy else .232


func _prepare() -> void:
	age=.0
	timer=.0
	held=false
	_released=false
	_go=false
	_rest=.0
	x=.0
	y=.0
	v=.0
	vy=.0
	charge=.0
	opponent=.0
	flying=.0
	spring=.0
	direction=0
	desired=.0
	assist(easy)
	match kind:
		"punch":
			target=float(LANES[pattern][progress])
			x=clampf(-target-.38,-.85,.85)
		"catch":
			target=float(LANES[pattern][progress])
			_drop()
		"song":
			target=float(NOTES[pattern][progress])
			tolerance=.27
		"photo":
			target=.0
			x=-.95
			_camera=.0
		"wallet":
			target=[.34,-.33][progress] * (-1. if pattern==1 else 1.)
			x=-.874 if target>0 else .874
			vy=1.4
		"fight":
			tolerance=.28
			roll=.0
			_energy=.0
			tip=.0
			target=.79


func ready() -> bool:
	return result==0 and _rest<=.0


func aligned() -> bool:
	if kind=="pies":
		return absf(x)<tolerance
	if kind=="fight":
		return charge>=.55
	return absf(x-target)<=tolerance


func quality() -> int:
	return maxi(15,100-failures*9-roundi(_accuracy*14.))


func _cue(key:String,success:=true) -> void:
	good=success
	flash=.29
	signals.append(key)


func _point(key:String,precision:=.0,delay:=.26) -> void:
	if not ready():
		return
	progress+=1
	_accuracy+=clampf(precision,.0,1.)
	_cue(key)
	_rest=delay
	held=false
	if progress>=count:
		result=1
		return


func _miss(key:String,delay:=.38) -> void:
	if not ready():
		return
	failures+=1
	_cue(key,false)
	_rest=delay
	held=false
	if kind=="wallet":
		result=-1
	elif kind=="fight":
		rival+=1
		if rival>=2:
			result=-1
	else:
		if failures>=2:
			easy=true


func button(code:String,on:bool) -> void:
	if not ready():
		return
	if code=="act":
		if held and not on and kind=="fight" and not _released:
			_launch()
		held=on
	if not on:
		return
	if kind=="song" and code in ["left","right","act"]:
		var note:= -1 if code=="left" else (1 if code=="right" else 0)
		x=float(note)
		if int(target)==note:
			_point("note"+str(note+2),minf(.8,absf(age-timer)),.19)
		else:
			_miss("wrong",.21)
		return
	if code!="act":
		return
	match kind:
		"pies":
			if charge<.05:
				charge=.71
				v*=.32
				signals.append("wood")
		"punch":
			if aligned():
				x=target
				_point("punch",.0,.36)
			else:
				_miss("miss",.18)
		"catch":
			if y<.34 and aligned():
				y=.0
				_point("ding",absf(target-x),.40)
			else:
				charge=.35
		"photo":
			if aligned():
				_point("photo")
			else:
				_miss("shutter",.36)
		"wallet":
			if clock<.19:
				return
			if aligned():
				_point("croak",absf(target-x),.39)
			else:
				_miss("alarm")
		"fight":
			_go=true


func tick(dt:float,axis:float,point:float=INF) -> void:
	if not is_finite(dt) or dt<=.0 or not is_finite(axis) or result!=0:
		return
	_debt+=minf(.16,dt)
	while _debt+1.e-9>=H and result==0:
		_debt-=H
		clock+=H
		flash=maxf(.0,flash-H)
		if _rest>.0:
			_rest-=H
			if _rest<=.0:
				_prepare()
			continue
		age+=H
		var input:=clampf(axis,-1.,1.)
		if is_finite(point):
			input=clampf((point-x)*6.-.24*v,-1.,1.)
		match kind:
			"pies": _tray(input)
			"punch": _punch(input)
			"catch": _catch(input)
			"song": _music()
			"photo": _photo(input)
			"wallet": _wallet()
			"fight": _duel()


func _tray(axis:float) -> void:
	# The tray rolls with the turn. The pastry is round and has momentum.
	var sign_dir:=1. if (pattern+progress)%2==0 else -1.
	var ramp:=smoothstep(.0,.23,age)
	roll=sign_dir*(.31+.11*sin(age*5.6))*ramp
	if easy:
		roll*=.61
	spring=move_toward(spring,axis,H*3.55)
	charge=maxf(.0,charge-H)
	var force:=(roll+.64*spring)*6.82
	v+=(force-(.95+charge*5.8)*v-x*(1.33 if easy else .57))*H
	x+=H*v
	if absf(x)>.93:
		_miss("spill",.44)
	elif age>=1.49:
		if aligned() or easy:
			_point("ding",absf(x)*.6,.12)
		else:
			_miss("spill",.44)


func _slide(axis:float, speed:float,acceleration:float) -> void:
	v=move_toward(v,axis*speed,acceleration*H)
	x=clampf(x+v*H,-.87,.87)
	if absf(x)>=.868 and signf(x)==signf(v):
		v*=-.19


func _punch(axis:float) -> void:
	if absf(axis)>.04:
		_go=true
	if not _go and age>.78:
		axis=clampf((target-x)*3.,-.82,.82)
	if easy and aligned() and absf(axis)<.1:
		axis=clampf((target-x)*7.,-1.,1.)
	_slide(axis,1.38,7.25)


func _drop() -> void:
	y=1.
	vy=.0
	direction=1 if target>.0 else -1
	desired=target-float(direction)*.27


func _catch(axis:float) -> void:
	charge=maxf(.0,charge-H)
	if age>.34:
		vy-=H*(.58 if easy else 1.05)
		y=maxf(.0,y+vy*H)
		desired=target-float(direction)*.27*y
	if easy and failures>=3 and absf(axis)<.1:
		axis=clampf((target-x)*2.3,-1.,1.)
	_slide(axis,1.57,8.6)
	if y<=.0:
		if absf(x-target)<=tolerance+charge*.43:
			_point("ding",absf(target-x),.38)
		else:
			_miss("spill",.39)


func _music() -> void:
	spring=sin(age*PI/timer)
	y=1.-clampf(age/timer,.0,1.)
	if age>timer and not _go:
		_go=true
		signals.append("hint"+str(2+int(target)))


func _photo(axis:float) -> void:
	# Photographs are taken through the opposite window. Waiting, or panning
	# back to the tower, is always allowed. There is no missed-stop dead end.
	_camera=clampf(_camera-axis*H*.52,-.51,.51)
	desired=-cos(age*(.685 if easy else .872))
	x=desired*.94-_camera
	if easy and failures>=3 and aligned():
		_point("photo")


func _wallet() -> void:
	if age<.29:
		return
	var rate:=.82 if easy else (1.04+.13*progress)
	var elapsed:=(age-.29)*rate
	var side:=signf(target)
	x=side*(-.874+elapsed)
	y=.07+.92*absf(sin(elapsed*4.026))
	roll=cos(elapsed*6.)*.16
	if elapsed>=1.84:
		_miss("alarm")


func _launch() -> void:
	_released=true
	_energy=charge
	vy=3.37+charge*4.1
	signals.append("swish")


func _duel() -> void:
	# A knitted bolster on each lap. Springs meet over the aisle. Only the
	# soft toy is controlled. Low charge bounces harmlessly off its rival.
	var delay:=1.88 if easy else 1.51-.081*rival+.064*progress
	timer=delay
	opponent=clampf((age-.19)/(delay-.19),.0,1.)
	if held and not _released:
		charge=minf(1.,charge+H*1.56)
		if charge>=1. and _go:
			_launch()
	if _released:
		x=minf(1.32,x+vy*H)
		charge=maxf(.0,charge-H*2.62)
		vy-=.8*H
	if age>=delay:
		flying=minf(1.46,flying+(5.2+1.14*rival)*H)
	if x+flying>=1.:
		pulse=.5
		var mass:=_energy*1.4-flying*1.18
		if mass>.66:
			tip=-1.
			_point("puff",.0,.74)
		else:
			tip=1.
			_miss("bonk",.74)


func report() -> Dictionary:
	return {"kind":kind,"x":x,"y":y,"vx":v,"target":target,"tolerance":tolerance,
		"ready":ready(),"aligned":aligned(),"hits":progress,"total":count,"misses":failures,
		"charge":charge,"clock":clock,"age":age,"timer":timer,"easy":easy,"held":held,
		"rival":rival,"opponent":opponent,"result":result,"quality":quality(),"aim":desired}
