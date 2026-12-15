extends RefCounted
## Trail, elevated pursuit and bonnet views share a damped heading.
## The chase camera follows velocity through a slide but never swings
## through a building. X is a held rear glance in any driving view.
const Race:=preload("race.gd")
const Road:=Race.Road
const Rig:=preload("rig.gd")
var camera:=Camera3D.new()
var index:=0
var rear:=false
var reduced:=false
var intro:=.0
var blend:=.0
var kick:=.0
var clock:=.0
var _yaw:=.0
var _seen:=-1
var _look_back:=false
var _fov:=58.
var _snap:=true
var _result:=.0
var _previous:="ready"


func create(parent:Node3D,env:Environment,quiet:bool) -> void:
	camera.name="PursuitLens"
	camera.environment=env
	camera.near=.09
	camera.far=415.
	camera.fov=55.
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	parent.add_child(camera)
	camera.make_current()
	reduced=quiet


func cycle() -> void:
	index=(index+1)%3
	_snap=true


func reset() -> void:
	intro=.0
	blend=.0
	kick=.0
	rear=false
	_yaw=.0
	_seen=-1
	_look_back=false
	_fov=55.
	_snap=true
	_result=.0
	_previous="ready"


func distance_to_target(p:Vector3) -> float:
	return camera.position.distance_to(p)


func _stamp(eye:Vector3,target:Vector3,fov:float,roll:float=.0) -> void:
	camera.transform=Transform3D(Basis.looking_at(target-eye,Vector3.UP)*Basis(Vector3.FORWARD,roll),eye)
	camera.fov=fov


func update(race:Race,rig:Rig,state:String,dt:float) -> void:
	var car:=race.hero
	var road:=race.road
	clock+=dt
	var start:=rig.position
	if state=="ready":
		intro+=dt
		blend=1.
		_yaw=car.yaw
		_intro(rig,start)
		_previous=state
		return
	if state=="won" or state=="lost" or state=="result":
		_result+=dt
		_ending(race,rig,dt)
		_previous=state
		return
	if _previous=="ready":
		blend=1.
		_snap=true
	if state=="running":
		blend=.0
	_previous=state
	var speed:=smoothstep(.0,car.vmax,car.speed)
	var velocity_yaw:=atan2(car.v.x,car.v.y)
	var yaw:=lerp_angle(car.yaw,velocity_yaw,.226*speed) if car.speed>3. else car.yaw
	yaw=lerp_angle(yaw,road.heading(car.s+6.),.115 if index<2 else .012)
	var fast_look:=10. if index==0 else 8.7
	if _snap or _seen!=index or _look_back!=rear:
		_yaw=yaw
		_look_back=rear
		_seen=index
		_snap=false
	else:
		_yaw=lerp_angle(_yaw,yaw,1.-exp(-fast_look*dt))
	var back:=rear
	var f:=Road.to3(Road.forward(_yaw))
	var side:=Road.to3(Road.right(_yaw))
	var speedup:=smoothstep(.0,.33,car.burn)
	var eye:Vector3
	var target:Vector3
	var fov:=57.+speed*6.+speedup*5.6
	var angle:=-car.roll*.123
	if back:
		eye=start+f*4.77+Vector3.UP*2.42
		target=start-f*4.3+Vector3.UP*1.06
		fov=62.
	elif index==2:
		eye=rig.position+rig.basis*Vector3(-.269,1.214,-.663)
		target=eye-rig.basis.z*14.+Vector3.DOWN*.71
		fov=69.+3.*speedup
		angle=-car.roll*.347
	else:
		var high:=index==1
		var distance:=7.73+1.11*speed if high else 6.07+.884*speed+.296*speedup
		var h:=4.92 if high else 2.938+.415*speed
		if car.key=="delivery" or car.key=="mint":
			h+=.359
		var deviate:=clampf(car.lateral*.071,-.52,.52)
		eye=start-f*distance+Vector3.UP*h+side*deviate
		var look:=6.6 if high else 5.38
		var follow:=road.height(car.s+look,car.x)-road.height(car.s,car.x)
		var height:=1.027 if high else 1.245
		target=start+f*look+Vector3.UP*(height+follow*.95)
		var trail:=road.height(car.s-distance,car.x)-road.height(car.s,car.x)
		eye.y+=trail*.775
		# Preserve sight over a crest without an abrupt vertical motion.
		var aft:=road.project(Vector2(eye.x,-eye.z),car.s-distance)
		var width:=road.width(aft)-.35
		var r:=Road.to3(Road.right(road.heading(aft)))
		var offset:float=(eye-road.pos(aft)).dot(r)
		if absf(offset)>width:
			eye+=r*(clampf(offset,-width,width)-offset)
		if high:
			fov-=3.
	if blend>.0:
		blend=maxf(.0,blend-dt/(.48 if reduced else 1.04))
		var intro_eye:=_intro_eye(rig,start)
		var aim:=start+Vector3.UP*1.04
		# Orbit around the luggage, rather than flying through it.
		var a:=atan2(intro_eye.x-start.x,-intro_eye.z+start.z)
		var z:=atan2(eye.x-start.x,-eye.z+start.z)
		var w:=smoothstep(.0,1.,blend)
		var distance:=lerpf(Vector2(eye.x-start.x,eye.z-start.z).length(),Vector2(intro_eye.x-start.x,intro_eye.z-start.z).length(),w)
		var heading:=lerp_angle(z,a,w)
		eye=Vector3(start.x+sin(heading)*distance,lerpf(eye.y,intro_eye.y,w)+sin(w*PI)*1.379,start.z-cos(heading)*distance)
		target=target.lerp(aim,w)
		fov=lerpf(fov,48.,w)
		angle=.0
	if not reduced:
		var impact:=kick*kick
		eye+=Vector3(sin(clock*74.1),cos(clock*46.3),sin(clock*53.9))*.109*impact
		angle+=sin(clock*55.33)*.043*impact
	else:
		angle=.0
	kick=maxf(.0,kick-2.66*dt)
	_fov=lerpf(_fov,fov,1.-exp(-6.88*dt))
	_stamp(eye,target,_fov,angle)


func _intro_eye(rig:Rig,start:Vector3) -> Vector3:
	var move:=.0 if reduced else sin(intro*.29)
	var local:=Vector3(-3.38+move*.626,1.71+.106*move,-4.9-.422*move)
	return start+rig.basis*local


func _intro(rig:Rig,start:Vector3) -> void:
	var eye:=_intro_eye(rig,start)
	var target:=start+rig.basis*Vector3(.0,.929,.0)
	_fov=48.
	_stamp(eye,target,_fov)


func _ending(race:Race,rig:Rig,dt:float) -> void:
	var won:=race.state=="won"
	var pose:=rig.position
	var held:=camera.position
	var turn:=smoothstep(.0,2.4,_result)
	if reduced:
		turn=.338
	var eye:=pose+rig.basis*Vector3(4.61+sin(turn*PI)*1.318,2.025+.427*turn,3.1-7.37*turn)
	if not won:
		eye=pose+rig.basis*Vector3(-4.74,2.31,-3.7)
	var focus:=pose+Vector3.UP*1.032
	if not won and race.hero.x<.0:
		eye=pose+rig.basis*Vector3(4.74,2.31,-3.7)
	var right:=(focus-eye).normalized().cross(Vector3.UP)
	focus+=right*.886*smoothstep(.651,2.1,_result)
	var blend_in:=1.-exp(-dt*5.24)
	var smoothed:=held.lerp(eye,blend_in)
	if smoothed.distance_squared_to(focus)<11.:
		smoothed=focus+(smoothed-focus).normalized()*3.32
	var look:=(-camera.basis.z).slerp((focus-smoothed).normalized(),blend_in)
	_fov=lerpf(_fov,49. if won else 58.,blend_in)
	_stamp(smoothed,smoothed+look,_fov)

