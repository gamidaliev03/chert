extends RefCounted
## A bicycle chassis with separate longitudinal, lateral and angular momentum.
## Coordinates in metres, seconds and radians, heading positive clockwise.
const Road:=preload("road.gd")
const Fleet:=preload("res://vehicles/friends/catalog.gd")
const BASE:=2.28
const HALF:=Vector2(.856,1.828)
const LIMIT:=1.29

var kind:="hero"
var key:="cherry"
var number:=0
var side:=.0
var pace:=.0
var mass:=1.
var vmax:=23.
var accel:=8.65
var brake:=16.5
var lock:=.55
var p:=Vector2.ZERO
var v:=Vector2.ZERO
var yaw:=.0
var omega:=.0
var steer:=.0
var speed:=.0
var lateral:=.0
var tilt:=.0
var roll:=.0
var bounce:=.0
var bump:=.0
var s:=.0
var x:=.0
var angle:=.0
var distance:=.0
var lane:=.0
var turning:=.0
var braking:=false
var sliding:=false
var wet:=false
var skid:=.0
var burn:=.0
var silence:=.0
var strike:=.0
var normal:=Vector2.ZERO
var wet_time:=.0
var indicator:=.0
var lights:=true
var asleep:=false
var launch:=.0


func _init(model:String="cherry",role:String="hero",index:int=0) -> void:
	kind=role
	number=index
	key=model if Fleet.DRIVERS.has(model) else "cherry"
	var spec:Array=Fleet.DRIVERS[key]
	vmax=11.5+.584*float(spec[6])
	accel=4.55+.651*float(spec[7])
	brake=7.8+.754*float(spec[8])
	lock=.09+.77*float(spec[9])
	mass=1.26 if key=="delivery" else 1.08 if key=="touring" else 1.
	if kind=="patrol":
		vmax=27.9
		accel=10.4
		brake=17.7
		lock=.566
		mass=1.05
	elif kind=="traffic":
		mass*=.81


func place(road:Road,station:float,offset:float,speed_mps:float=.0) -> void:
	s=station
	x=offset
	yaw=road.heading(s)
	angle=.0
	p=road.map(s,x)
	speed=speed_mps
	v=Road.forward(yaw)*speed
	steer=.0
	omega=.0
	lateral=.0
	tilt=.0
	roll=.0
	bounce=.0
	bump=.0
	burn=.0
	braking=false
	sliding=false
	wet=false
	wet_time=.0
	skid=.0
	strike=.0
	silence=.0
	indicator=.0
	normal=Vector2.ZERO


func tick(road:Road,gas:float,turn:float,drift:bool,dt:float) -> void:
	strike=.0
	silence=maxf(.0,silence-dt)
	indicator=maxf(.0,indicator-dt)
	burn=maxf(.0,burn-dt)
	var f:=Road.forward(yaw)
	var r:=Road.right(yaw)
	speed=v.dot(f)
	lateral=v.dot(r)
	var fast:=absf(speed)
	var sign_speed:=signf(speed)
	var wheel_lock:=lock/(1.+fast*fast*.0064)
	if drift:
		wheel_lock*=1.3
	steer=move_toward(steer,clampf(turn,-1.,1.)*wheel_lock,dt*maxf(.92,wheel_lock*(6.5 if absf(turn)>.08 else 9.1)))
	var a:=.0
	braking=gas*sign_speed<-.04 and fast>.4 or drift
	if braking and gas*sign_speed<-.04:
		a=gas*brake
	elif absf(gas)>.02:
		var cap:=vmax if gas>.0 else 6.
		var effort:=accel if gas>.0 else 6.
		a=gas*effort*clampf(1.-pow(fast/cap,4.),-.62,1.)
	else:
		a=-sign_speed*minf(fast/dt,2.3+fast*.068)
	if burn>.0 and gas>=.0:
		a+=13.85*minf(1.,burn*5.)
	elif speed>vmax+.15:
		a-=minf((speed-vmax)*1.4,7.)
	var wet_before:=wet
	wet=road.in_puddle(s,x)
	wet_time=minf(wet_time+dt,.55) if wet else .0
	if wet and not wet_before:
		bump+=clampf(fast/80.,.0,.33)
	a-=9.8*road.pitch(s,x)*clampf(fast*.55,.0,1.)
	if drift:
		a-=sign_speed*minf(4.45,fast/dt)
	var grip:=(3.7 if drift else 11.9)
	if wet:
		grip*=.74
	sliding=drift and fast>5.1 and (absf(turn)>.17 or absf(lateral)>2.5)
	var target:=clampf(speed*tan(steer)/BASE,-1.72,1.72)
	# Self-aligning torque tapers out as the steering wheel turns.
	var free:=1.-smoothstep(.04,.62,absf(turn))
	if kind=="hero" and not drift:
		target-=angle*free*smoothstep(.8,5.,fast)*1.5
	if kind=="hero" and absf(angle)>.92:
		target-=signf(angle)*4.8*smoothstep(.92,LIMIT,absf(angle))
	omega=lerpf(omega,target,1.-exp(-dt*(5.6 if drift else 9.7)))
	speed=clampf(speed+a*dt,-6.35,vmax+(7.65 if burn>.0 else 7.6))
	lateral*=exp(-grip*dt)
	v=f*speed+r*lateral
	yaw+=omega*dt
	p+=v*dt
	distance+=speed*dt
	tilt=lerpf(tilt,clampf(a*.0046,-.076,.064),1.-exp(-dt*6.8))
	roll=lerpf(roll,clampf(omega*speed*.0054,-.13,.13),1.-exp(-dt*7.2))
	bump-=bounce*126.*dt
	bump*=exp(-dt*7.1)
	bounce=clampf(bounce+bump*dt,-.045,.081)
	skid=lerpf(skid,maxf(smoothstep(1.9,4.8,absf(lateral)),.68 if drift and fast>5. else .0),1.-exp(-dt*12.))
	measure(road)


func measure(road:Road) -> void:
	s=road.project(p,s)
	var heading:=road.heading(s)
	x=(p-road.center(s)).dot(Road.right(heading))
	angle=wrapf(yaw-heading,-PI,PI)


func contain(road:Road,tail:float) -> void:
	var heading:=road.heading(s)
	var right:=Road.right(heading)
	var extent:=HALF.x*absf(cos(angle))+HALF.y*absf(sin(angle))
	var span:=road.width(s)-extent-.09
	var dir:=1. if x>=.0 else -1.
	if absf(x)>span:
		var tilt_in:=(road.width(s+.5)-road.width(s-.5))
		var n:=(-dir*right+Road.forward(heading)*tilt_in).normalized()
		p+=right*dir*(span-absf(x))
		_repel(n,heading,-dir)
	elif s>Road.CHOICE-2. and s<Road.MERGE+2.:
		# Widen the nose of the splitter in the driving direction. This
		# cushions a last-second choice without warping to a lane centre.
		var nose:=smoothstep(Road.CHOICE-2.,Road.CHOICE+3.,s)-smoothstep(Road.MERGE-3.,Road.MERGE+2.,s)
		var edge:=road.median(s)+(extent+.14)*nose
		if absf(x)<edge:
			var slope:=(road.median(s+.5)-road.median(s-.5))
			var n:=(dir*right-Road.forward(heading)*slope).normalized()
			p+=dir*right*(edge-absf(x))
			_repel(n,heading,dir)
	if s<tail:
		p+=Road.forward(heading)*(tail-s)
		v-=Road.forward(heading)*minf(.0,v.dot(Road.forward(heading)))
		speed=maxf(speed,.0)
	measure(road)
	speed=v.dot(Road.forward(yaw))
	lateral=v.dot(Road.right(yaw))


func _repel(n:Vector2,heading:float,inward:float) -> void:
	var contact:=-v.dot(n)
	if contact>0.:
		v+=n*contact*1.31
		v*=1.-minf(.29,.025*contact)
		omega+=clampf(contact*.049*inward,-.64,.64)
		shock(contact,n)
	if angle*inward<-.14 and speed>.0:
		var straighten:=.018+minf(.089,maxf(.0,contact)*.007)
		yaw=rotate_toward(yaw,heading,straighten)


func shock(intensity:float,n:Vector2) -> void:
	if intensity>strike:
		strike=intensity
		normal=n
	if intensity>1.8:
		bump=clampf(bump+intensity*.098,.0,1.35)


func contact(other) -> bool:
	# SAT on oriented cars. Resolve along the axis of least separation
	# and share the impulse by mass, never by player/AI priority.
	var d:Vector2=p-other.p
	if d.length_squared()>16.44:
		return false
	var ra:=Road.right(yaw)
	var rb:=Road.right(other.yaw)
	var fa:=Road.forward(yaw)
	var fb:=Road.forward(other.yaw)
	var depth:=INF
	var n:=Vector2.ZERO
	for axis:Vector2 in [ra,rb,fa,fb]:
		var gap:=d.dot(axis)
		var overlap:=HALF.x*(absf(axis.dot(ra))+absf(axis.dot(rb)))+HALF.y*(absf(axis.dot(fa))+absf(axis.dot(fb)))-absf(gap)
		if overlap<=.0:
			return false
		if overlap<depth:
			depth=overlap
			n=axis if gap>=.0 else -axis
	var w:float=other.mass/(mass+other.mass)
	p+=n*(depth+.002)*w
	other.p-=n*(depth+.002)*(1.-w)
	var incoming:float=(other.v-v).dot(n)
	if incoming>.0:
		var j:=incoming*1.28
		v+=n*w*j
		other.v-=n*(1.-w)*j
		omega+=clampf(n.dot(ra)*incoming*.067,-.46,.46)
		other.omega-=clampf(n.dot(rb)*incoming*.067,-.46,.46)
		shock(incoming,n)
		other.shock(incoming,-n)
	return true

