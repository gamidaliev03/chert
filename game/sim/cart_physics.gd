extends RefCounted

## Integrates the wheels in arc length / signed lateral distance, and the
## airborne chassis in world height. Angular rate and bank come from the
## same centre line and cross-sections used to build the street geometry.
const Course:=preload("res://sim/cart_course.gd")
const Basket:=preload("res://sim/cart_load.gd")
const TICK:=1./120.
const GRAVITY:=17.4
const AXLE:=.485
const SIDE:=.33
const PUSH:=.55
const RAIL:=.49
const Crossing:=preload("res://sim/crosswalk.gd")
var crossing:Crossing
var road:Course
var cargo:=Basket.new()
var s:=.0
var x:=.0
var y:=.0
var v:=.0
var u:=.0
var vertical:=.0
var steer:=.0
var turn:=.0
var pivot:=.0
var pitch:=.0
var roll:=.0
var bounce:=.0
var compression:=.0
var impact:=.0
var brake:=.0
var push:=.0
var air:=.0
var lift:=.0
var height:=.0
var floor_contact:=true
var stress:=.0
var charging:=false
var slip:=.0
var charge:=.0
var boost:=.0
var wet:=.0
var hurt:=.0
var taken:=PackedByteArray()
var events:Array[Dictionary]=[]
var coins:=0
var hits:=0
var jumps:=0
var drifts:=0
var landings:=0
var combo:=0
var peak_combo:=0
var fastest:=.0
var longest:=.0
var elapsed:=.0
var finished:=false
var medal:=0
var points:=0
var _clock:=.0
var _ground_time:=.0
var _jump_time:=.0
var _jump_input:=.0
var _jump_down:=false
var _next_prop:=0
var _boost_time:=.0
var _boost_start:=.0
var _rail_lock:=.0
var _air_start:=.0
var _pitch_rate:=.0
var _roll_rate:=.0
var _hop_cool:=.0
var _combo_time:=.0
var _power:=.0
var _start:=true


func _init(track:int=0) -> void:
	road=Course.new(track)
	crossing=preload("res://sim/crosswalk.gd").new(road)
	taken.resize(road.props.size())
	y=road.elevation(.0,.0)


func _emit(kind:String,value:=1.,index:=-1) -> void:
	events.append({"type":kind,"value":value,"index":index,"s":s,"x":x,"y":y})


func _accelerate(time:float,amount:float) -> void:
	_boost_time=maxf(_boost_time,time)
	_boost_start=_boost_time
	boost=1.
	v=maxf(v,minf(24.,v+amount))
	_emit("boost",minf(1.,amount/5.))


func _chain(time:float) -> void:
	combo+=1
	peak_combo=maxi(peak_combo,combo)
	_combo_time=maxf(_combo_time,time)


func _strike(speed:float,side:float,prop:int=-1) -> void:
	if prop<0 and _rail_lock>0.:
		return
	var level:=clampf((speed-1.3)/12.,.12,1.)
	if prop<0:
		_rail_lock=.52
	hits+=1
	combo=0
	impact=maxf(level,impact)
	_boost_time=.0
	charge=.0
	hurt=maxf(hurt,.14+.21*level)
	v=maxf(2.6,v*(1.-level*(.52 if prop>=0 else .22)))
	# Lower crates catch the front wheels. A glancing collision with the
	# side kerb instead knocks the top layer sideways over the rim.
	var up:float=level*(2.64 if prop>=0 else 2.21)
	var forward:float=level*(-2.19 if prop>=0 else -.72)
	cargo.recoil(Vector3(side*level*1.65,up,forward))
	_roll_rate-=side*level*1.7
	_pitch_rate-=level*1.6
	_emit("crash",level,prop)


func _advance_props() -> void:
	while _next_prop<road.props.size() and road.props[_next_prop].s<s-3.:
		_next_prop+=1
	for i:int in range(_next_prop,road.props.size()):
		var p:Dictionary=road.props[i]
		var d:float=p.s-s
		if d>3.:
			break
		if taken[i]!=0:
			continue
		var h:float=y-road.elevation(s,x)
		var off:float=p.x-x
		var dist:=absf(off)
		match p.kind:
			"coin":
				if absf(d)<.86 and dist<p.w*.5 and absf(h+.93-p.y)<1.29:
					taken[i]=1
					coins+=1
					_chain(1.36)
					_emit("coin",minf(1.,.29+combo*.10),i)
			"crate":
				if d<1.05 and d>-.94 and dist<p.w*.5+.383 and h<.725:
					taken[i]=1
					var glance:float=clampf(p.w*.5+.42-dist,.1,1.)
					var side:float=signf(off) if dist>.06 else -signf(u)
					_strike(v*(.76+.24*glance),side,i)
					u=lerpf(u,-side*3.1,.62)
			"boost":
				if absf(d)<1.40 and dist<=p.w*.5+.25 and h<.32:
					taken[i]=1
					_chain(1.38)
					_accelerate(.69,4.9)
			"water":
				if absf(d)<2.36 and dist<=p.w*.5+.21 and h<.16:
					taken[i]=1
					wet=.93
					v*=.91
					_emit("splash",clampf(v/16.,.23,1.),i)


func transform() -> Transform3D:
	var base:=road.frame(s)
	var point:=road.pos(s,x)
	point.y=y
	# The lower wheel pair stays above the lane when the suspension rolls.
	var load_roll:=clampf(cargo.centroid.x*.12,-.04,.04)
	var lean:=roll-load_roll
	var axes:=base*Basis(Vector3.UP,-pivot)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,lean)
	point.y+=maxf(-.026,.008+bounce+SIDE*absf(sin(lean))+.22*absf(sin(pitch))*(1.-air))
	return Transform3D(axes,point)


func _drive(dt:float,side:float,power:float,stop:float,drift:bool,hop:bool) -> void:
	var speed_start:=v
	var lateral_start:=u
	var old_s:=s
	var old_x:=x
	var old_y:=y
	var r:=road.rise(s,x)
	var slope:=road.slope(s)
	var curve:=road.curvature(s)
	var bank:=road.bank(s)
	var available:=1.-clampf(hurt*2.4,.0,.64)
	steer=lerpf(steer,side,1.-exp(-18.4*dt))
	brake=lerpf(brake,stop,1.-exp(-19.2*dt))
	_power=move_toward(_power,power,dt*12.5)
	var on:=floor_contact
	var skate:=on and drift and v>5.7 and brake<.81
	if skate:
		charging=true
		charge=minf(1.,charge+dt*(.95*absf(steer)+minf(.32,absf(curve)*9.)))
	elif not drift and charging:
		if charge>=.34:
			drifts+=1
			_chain(1.54)
			_emit("drift",charge)
			_accelerate(.24+charge*.67,1.5+charge*4.3)
		charge=.0
		charging=false
	elif brake>.8 or v<4.1:
		charging=false
		charge=.0
	slip=move_toward(slip,float(skate),dt*6.9)
	# A visible kick coincides with a short pulse of acceleration, the foot
	# goes back on the axle between pushes. Gravity keeps the cart moving.
	var kick:=.0
	if push>0. or (_power>.06 and on and stop<.3 and v<17.6):
		push+=dt/PUSH
		if push>=1.:
			push=.0
		if on:
			kick=smoothstep(.078,.242,push)*(1.-smoothstep(.295,.505,push))
	var effort:=kick*_power*(23.8-8.*smoothstep(5.,16.,v))*available
	if _start and power>.1 and stop<.25:
		v=maxf(v,3.25)
		_start=false
	var gravity:float=-slope*13.8
	var drag:=.0162*v*v+.39+slip*.93+brake*15.8
	var thrust:float=(effort+gravity-drag+boost*9.7) if on else -v*.049
	if v>17. and on and boost<.05:
		thrust-=minf(4.,(v-17.)*1.39)
	v=clampf(v+thrust*dt,.0,24.)
	# Turning follows the bank, with the remainder of lateral inertia
	# taken up by the rider. Wet tarmac and a locked rear axle reduce grip.
	var lock:float=lerpf(3.6,7.65,smoothstep(0.,11.,v))+slip*1.34
	var rate:float=lerpf(8.6,4.3,slip)*(1.-wet*.49)
	var aim:float=steer*lock*available*minf(1.,v*.39)
	var lateral_g:=v*v*curve
	var residual:=sin(bank)*9.81-lateral_g*(.66+.34*slip)
	var traction:float=rate*(aim-u)
	if not on:
		traction=4.2*steer-u*.89
		residual=-lateral_g
	var lateral:=clampf(traction+residual,-36.,36.)
	u=clampf(u+lateral*dt,-10.,10.)
	var forward:=v/sqrt(1.+slope*slope)
	s+=forward*dt/maxf(.64,1.-curve*x)
	x+=u*dt
	if absf(x)>road.span-RAIL:
		var edge:=signf(x)
		x=edge*(road.span-RAIL)
		if u*edge>0.:
			if absf(u)>2.58:
				_strike(absf(u)*1.46+.10*v,edge)
			u=-edge*maxf(1.55,absf(u)*.46)
	# A ramp can be entered from its low end or cut at the bevel, not
	# climbed vertically through a plank on its last metre.
	var rise:=road.rise(s,x)
	if on and rise-r>.112 and rise>.19:
		x=old_x
		rise=road.rise(s,x)
		if absf(u)>3.9:
			_strike(absf(u),signf(u))
		u*=-.28
	var ground:=road.elevation(s,x)+rise
	var dy:float=(road.elevation(s,x)-road.elevation(old_s,old_x))/dt
	var lip:=r>.155 and rise<r-.109
	var takeoff:=(_jump_input>0. and _hop_cool<=.0 and (on or _ground_time<.083))
	if takeoff:
		vertical=dy+4.77+minf(2.41,r*v*.18)
		floor_contact=false
		_jump_input=.0
		_jump_time=.156
		_hop_cool=.35
		jumps+=1
		_air_start=s
		_emit("jump",.85)
	elif on and lip:
		vertical=dy+clampf(r*v*.278,1.4,7.4)
		floor_contact=false
		jumps+=1
		_air_start=s
		_emit("jump",1.)
	if not floor_contact:
		_ground_time+=dt
		vertical-=GRAVITY*dt
		if _jump_time>0. and hop:
			vertical+=dt*7.23
		y+=vertical*dt
		longest=maxf(longest,s-_air_start)
		if y<=ground and vertical<=dy+.17:
			y=ground
			var jolt:=clampf((dy-vertical)/11.,.12,1.2)
			floor_contact=true
			compression-=jolt*1.42
			_pitch_rate-=jolt*.59
			if _ground_time>.143:
				landings+=1
				_emit("land",jolt)
				if s-_air_start>8.:
					_chain(1.76)
				cargo.recoil(Vector3(-u*.083*jolt,jolt*1.17,.25*jolt))
	else:
		y=ground
	if floor_contact:
		_ground_time=.0
		vertical=(y-old_y)/dt
	air=move_toward(air,float(not floor_contact),dt*10.)
	height=maxf(.0,y-ground)
	_advance_props()
	crossing.tick(self,dt)
	fastest=maxf(fastest,v)
	# Chassis springs and the centrifugal acceleration seen by the cargo.
	var forward_g:=clampf((v-speed_start)/dt,-24.,19.)
	var side_g:=clampf((u-lateral_start)/dt+lateral_g,-27.,27.)
	turn=lerpf(turn,clampf(.72*steer+.045*lateral_g,-1.,1.),1.-exp(-12.*dt))
	var yaw_target:=atan2(u,maxf(5.,forward))*(.81-.44*slip)+steer*(.12+.38*slip)
	pivot=lerpf(pivot,clampf(yaw_target,-.64,.64),1.-exp(-10.4*dt))
	var target_roll:=clampf(side_g*.0047+turn*.029,-.17,.17)
	_roll_rate+=((target_roll-roll)*216.-_roll_rate*20.3)*dt
	roll=clampf(roll+_roll_rate*dt,-.24,.24)
	var ramp_angle:=atan((road.rise(s+AXLE,x)-road.rise(s-AXLE,x))/(2.*AXLE))
	if ramp_angle<-.018 and rise>.0:
		ramp_angle=atan(rise*.273)
	var flying:=clampf(atan2(vertical-dy,maxf(8.,v))*.55,-.24,.34)
	var target_pitch:=clampf((ramp_angle+forward_g*.002) if floor_contact else flying,-.29,.37)
	_pitch_rate+=((target_pitch-pitch)*394.-_pitch_rate*29.)*dt
	pitch=clampf(pitch+_pitch_rate*dt,-.33,.4)
	lift=clampf(smoothstep(.07,.35,pitch)+float(not floor_contact),.0,1.)
	compression+=(-532.*bounce-19.2*compression)*dt
	bounce=clampf(bounce+compression*dt,-.04,.052)
	var force:=Vector3(-side_g*.57+sin(bank)*9.81,-10.9,forward_g*.56+slope*9.8)
	if not floor_contact:
		force=Vector3(-steer*2.2,-.47,.23)
	cargo.tick(dt,force)
	for i:int in cargo.losses:
		_emit("loss",1.,i)
	cargo.losses.clear()
	stress=maxf(impact,cargo.stress)


func _step(dt:float,side:float,power:float,stop:float,drift:bool,hop:bool) -> void:
	_boost_time=maxf(.0,_boost_time-dt)
	boost=smoothstep(.0,minf(.4,_boost_start)+.0001,_boost_time)
	_rail_lock=maxf(.0,_rail_lock-dt)
	_jump_time=maxf(.0,_jump_time-dt)
	_jump_input=maxf(.0,_jump_input-dt)
	_hop_cool=maxf(.0,_hop_cool-dt)
	_combo_time=maxf(.0,_combo_time-dt)
	if _combo_time<=.0:
		combo=0
	hurt=maxf(.0,hurt-dt)
	impact=move_toward(impact,.0,dt*3.4)
	wet=maxf(.0,wet-dt*.75)
	var previous:=s
	_drive(dt,side,power,stop,drift,hop)
	if s>=road.length:
		elapsed+=dt*clampf((road.length-previous)/maxf(.00001,s-previous),0.,1.)
		s=road.length
		finished=true
		var intact:=cargo.remaining
		var id:=road.id
		medal=0 if intact==0 else 1
		if elapsed<=Course.TARGET[id]*1.35 and intact>=mini(6,Course.FRUIT_GOAL[id]) and coins>=int(Course.TOKEN_GOAL[id]*.66):
			medal=2
		if elapsed<=Course.TARGET[id] and intact>=Course.FRUIT_GOAL[id] and coins>=Course.TOKEN_GOAL[id]:
			medal=3
		points=225*crossing.bumps+80*crossing.passes+120*intact+coins*40+peak_combo*5+maxi(0,roundi((Course.TARGET[id]+9.-elapsed)*95.))
		_emit("finish",1.)
	else:
		elapsed+=dt


func step(dt:float,side:float,power:float,stop:float,drift:bool,hop:bool) -> void:
	if finished:
		return
	if hop and not _jump_down:
		_jump_input=.155
	_jump_down=hop
	_clock+=clampf(dt,.0,.25)
	while _clock+.0000000001>=TICK and not finished:
		_clock-=TICK
		_step(TICK,clampf(side,-1.,1.),clampf(power,.0,1.),clampf(stop,.0,1.),drift,hop)

