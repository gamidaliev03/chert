extends RefCounted

# A folding kick scooter. The same capsule as walking sweeps the plaza, ramps,
# street and curbs. Speed is distance in metres per simulated second.
const PUSH_TIME := .55
const SPIN_TIME := .36
const CRUISE := 8.1
const FAST := 10.5
const MAX_SPEED := 13.0
const EDGE := .092
const BUFFER := .145
const GRAVITY := 20.0
const HOP := 5.95
const GRACE := .23
const TIP := "W — толчки. A/D — руль. S — тормоз. C — трюк в прыжке."
const TAP_TIP := "Вверх — разгон. Вниз — тормоз. В воздухе жми «Трюк»."

var active := false
var speed := .0
var weight := .0
var steer := .0
var brake := .0
var push := .0
var spin := .0
var air := .0
var in_air := .0
var coyote := .0
var jump_buffer := .0
var trick_buffer := .0
var airtime := .0
var deck := false
var yaw := .0
var slip := .0
var heading_lock := .0
var spin_count := 0
var streak := 0
var best := 0
var boost := .0
var after_jump := .0
var hit_timeout := .0
var distance := .0
var near_trail := .0
var trail := false
var previous_rise := .0
var since_push := 2.0
var label := ""
var label_time := 0.0
var turn_impulse := .0
var takeoff := .0
var just_landed := false
var foul := false


func available(game) -> bool:
	if not game.friday.active or not game.friday.room.is_empty() or game.visit_was_inside:
		return false
	if game.player.seated or game.driving or not game.player.visible or game.friday.conflict.active():
		return false
	if (game.street_games.gates() and not game.street_games.run.wheel) or game.friday.hygiene.body.hp < 30:
		return false
	if game.friday.region != null:
		var region = game.friday.region
		if region.in_transit() or region.rotor.riding() or region.freight.riding() or region.lost.inspecting_yard:
			return false
		if region.regions.malls != null and region.regions.malls.shelters(game.player.position):
			return false
	return true


func toggle(game) -> void:
	if active:
		if not game.player.is_on_floor():
			game.hud.message("Приземлись, чтобы сложить самокат.")
			return
		drop(game, true)
		return
	if not available(game):
		game.hud.message("Самокат можно достать на улице, когда вокруг спокойно.")
		return
	var rider = game.player
	if not rider.is_on_floor():
		return
	rider.set_crouched(false)
	if rider.crouched:
		game.hud.message("Над головой мало места.")
		return
	var old:Vector3 = rider.velocity
	rider.stop()
	rider.camera_lower = .0
	active = true
	speed = minf(CRUISE,Vector2(old.x,old.z).length())
	yaw = rider.heading
	slip = .0
	heading_lock = 0
	rider.visual.rotation.y = yaw
	weight = .0
	push = .0
	steer = .0
	brake = .0
	air = .0
	spin = .0
	airtime = .0
	previous_rise = .0
	trick_buffer = .0
	jump_buffer = .0
	coyote = .0
	after_jump = .0
	boost = .0
	hit_timeout = .0
	since_push = 4.
	near_trail = 0
	distance = .0
	streak = 0
	deck = false
	foul = false
	game.sound.cue("latch",-14)
	if not game.dinner.state.get("ridden", false):
		game.hud.message(TAP_TIP if game.hud.touch else TIP)
		game.dinner.state["ridden"] = true
	label_time = 0


func drop(game, audible := false) -> void:
	if not active:
		return
	active = false
	if game.hud.notice.text in [TIP,TAP_TIP]:
		game.hud.notice_timer.stop()
		game.hud.notice.get_parent().hide()
	var rider = game.player
	weight = 0
	rider.visual.rotation.z = 0.0
	if rider.visual.has_method("scoot_pose"):
		rider.visual.call("scoot_pose",.0,.0,.0,.0,.0,.0,.0)
	var old:Vector3 = rider.velocity
	rider.stop()
	if audible:
		rider.velocity = old.limit_length(5.6)
		game.sound.cue("latch",-16)
	if game.sound.has_method("wheels"):
		game.sound.wheels(0,false)
	speed = 0
	label_time = 0
	streak = 0
	boost = .0
	after_jump = 0


func trick() -> void:
	trick_buffer = BUFFER


func _tag(text:String, duration := 1.24) -> void:
	label = text
	label_time = duration


func _bump(game, impact:float, normal:Vector3) -> void:
	if hit_timeout>0 or impact<2.9:
		return
	hit_timeout = .37
	streak = 0
	boost = 0
	if in_air>.05:
		foul = true
	var force := smoothstep(2.4,10.8,impact)
	game.sound.cue("clatter",lerpf(-19.,-11.,force))
	var point:Vector3 = game.player.position+Vector3.UP*.19-normal*.31
	game.fx.impact(point,lerpf(.41,1.95,force),false,normal)
	game._rumble(lerpf(.14,.44,force),lerpf(.08,.19,force))
	if impact > 6:
		_tag("Зацепил край",.87)


func _contact(game, vertical:float) -> void:
	if in_air<.12:
		airtime = .0
		in_air = .0
		return
	var rider = game.player
	just_landed = true
	airtime = in_air
	rider.landing = clampf(-vertical/8.,.2,1.)
	if deck:
		if spin>=.99 and not foul:
			spin_count+=1
			streak+=1
			best=maxi(streak,best)
			boost = minf(1.7,.77+streak*.21)
			speed = minf(MAX_SPEED,speed + 2.45)
			game.fx.celebrate(rider.position,false)
			game.sound.cue("skatewin",-15)
			game._rumble(.24,.103)
			_tag("Оборот ×%d    +разгон"%streak)
			var stats:Dictionary=game.dinner.state.get_or_add("scooter",{})
			stats.spins=int(stats.get("spins",0))+1
			stats.chain=maxi(streak,int(stats.get("chain",0)))
		else:
			game.sound.cue("clatter",-16)
			game._rumble(.28,.21)
			speed*=.57
			boost=.0
			streak=0
			_tag("Не поймал деку")
	elif in_air>.26:
		game.sound.cue("latch",-19)
		game._rumble(.11,.074)
	deck=false
	spin=0
	in_air=.0
	after_jump=.21


func _pedal(game,dt:float,ground:bool,forward:float,power:bool,stopping:bool) -> void:
	since_push+=dt
	if stopping or not ground:
		push=0
		return
	var limit := (FAST if power else CRUISE) * (1.0 if not trail else .87)
	if forward>.04 and push<=.0 and since_push>=PUSH_TIME and speed<limit+.07:
		push = .001
		since_push=.0
	if push>0:
		# One 550 ms cycle. Force arrives when the shoe is planted behind the rider.
		var old := push
		push = minf(push+dt/PUSH_TIME,1)
		if old<.28 and push>=.28:
			game.sound.cue("push",-20 if speed<3. else -18)
		if forward>0 and speed < limit:
			var phase := smoothstep(.0,.21,push)*(1.-smoothstep(.36,.66,push))
			speed = minf(limit,speed + (4.1+phase*10.)*dt*forward)
		if push>=1:
			push=.0


func _turn(rider,dt:float,axis:float,stopping:bool,ground:bool,grip:float) -> void:
	steer = move_toward(steer,axis,dt*(7.2 if absf(axis)>.05 else 9.8))
	var turn_limit := lerpf(3.12,1.57,smoothstep(.0,11.,speed))
	if absf(axis)>.05:
		heading_lock=.22
	if stopping:
		turn_limit*=1.19
	# Looking around briefly turns the bars into the view. Keyboard steering
	# turns the camera along with the handlebars, including at a standstill.
	var direct:float = -steer*turn_limit*(1. if ground else .44)*dt
	if heading_lock>0:
		heading_lock-=dt
		rider.heading=wrapf(rider.heading+direct,-PI,PI)
	var difference:=angle_difference(yaw,rider.heading)
	var adjustment:=minf(.34,dt*turn_limit*(1.2 if ground else .62))
	var change:=clampf(difference,-adjustment,adjustment)
	turn_impulse=lerpf(turn_impulse,clampf(-change/maxf(.001,dt*turn_limit),-1,1),dt*12.)
	yaw=wrapf(yaw+change,-PI,PI)
	if ground:
		var lag:=(-change)*clampf(speed/7.,.0,1.0)
		slip=clampf(slip+lag,-.79,.79)
		slip*=exp(-dt*(3.5 if stopping else 14.)*grip)
		if absf(axis)<.05 and absf(difference)<.02:
			slip=move_toward(slip,.0,dt*1.2)
	else:
		slip=clampf(slip-change*.96,-.66,.66)


func step(game,delta:float) -> void:
	var rider = game.player
	var dt:=minf(.05,delta)
	var ground:bool=rider.is_on_floor()
	just_landed=false
	label_time=maxf(.0,label_time-dt)
	after_jump=maxf(.0,after_jump-dt)
	boost=maxf(.0,boost-dt)
	hit_timeout=maxf(.0,hit_timeout-dt)
	near_trail-=dt
	if near_trail<=0:
		near_trail=.28
		trail=game.fx._surface(game,rider.position) in ["sand","snow"]
	var grip:float=lerpf(1.,.69,rider.ground_wetness)*(.92 if trail else 1.)
	var input:=Input.get_vector("move_left","move_right","move_forward","move_back")
	var fwd:=maxf(.0,-input.y)
	var stopping:= input.y>.18 or (Input.is_action_pressed("crouch") and ground and after_jump<=.0)
	var force:=Input.is_action_pressed("run")
	weight=move_toward(weight,1.,dt*6.67)
	_turn(rider,dt,input.x,stopping,ground,grip)
	var forward:=Vector3.FORWARD.rotated(Vector3.UP,yaw+slip)
	_pedal(game,dt,ground,fwd,force,stopping)
	brake=move_toward(brake,1. if stopping or after_jump>.132 else .0,dt*8.4)
	if ground:
		var slope:Vector3=rider.get_floor_normal()
		var descent:=clampf(slope.dot(forward),-.6,.6)
		var drag:=.59+speed*.062+(2.28 if trail else .0)
		if stopping:
			drag+=13.6*grip
		elif boost>0:
			drag*=.23
		if speed>FAST+.4 and boost<=0:
			drag+=1.64
		speed=clampf(speed+(descent*12.1-drag)*dt,0.,MAX_SPEED)
		if fwd>.25 and Input.is_action_pressed("look_goal") and game.radar_target.is_finite() and not game.street_games.gates():
			var gap:float=game._flat_distance(rider.position,game.radar_target)
			if gap<6.0:
				speed=minf(speed,10.0*smoothstep(.83,6.44,gap))
		if speed<.8 and streak>0 and in_air<=0:
			streak=0
	if Input.is_action_just_pressed("jump"):
		jump_buffer=BUFFER
	else:
		jump_buffer=maxf(.0,jump_buffer-dt)
	var lift:=false
	if ground:
		coyote=EDGE
	else:
		coyote=maxf(.0,coyote-dt)
	if jump_buffer>0 and coyote>0 and after_jump<.17:
		jump_buffer=0
		coyote=.0
		lift=true
		rider.velocity.y=HOP+minf(2.8,maxf(.0,previous_rise)*.56)+speed*.035
		takeoff=rider.position.y
		foul=false
		in_air=.0
		push=.0
	elif ground:
		rider.velocity.y=-.12
		if rider.is_on_wall() and speed>1.:
			rider._step_up(forward*dt*speed)
	else:
		var pull:=GRAVITY
		if rider.velocity.y>1. and not Input.is_action_pressed("jump"):
			pull*=1.42
		rider.velocity.y=maxf(-30.,rider.velocity.y-pull*dt)
	if lift or not ground:
		in_air+=dt
		if trick_buffer>0 and not deck and speed>=1.8:
			spin=.0
			deck=true
			trick_buffer=0
			game.sound.cue("whip",-13)
		if deck:
			spin=minf(1.,spin+dt/SPIN_TIME)
	trick_buffer=maxf(.0,trick_buffer-dt)
	rider.velocity.x=forward.x*speed
	rider.velocity.z=forward.z*speed
	var vertical:float=rider.velocity.y
	var before:Vector3=rider.position
	# Let the wheels leave a convex ramp lip with their vertical component.
	var lip:=ground and not lift and previous_rise>1.6 and speed>4.25
	var original_snap:float=rider.floor_snap_length
	if lip:
		rider.floor_snap_length=.018
	rider.move_and_slide()
	rider.floor_snap_length=original_snap
	if ground and not rider.is_on_floor() and not lift:
		rider.velocity.y=maxf(.0,previous_rise*.93)
		in_air=maxf(dt,in_air)
		takeoff=rider.position.y
		foul=false
	if rider.is_on_floor():
		previous_rise=clampf(rider.get_real_velocity().y,-4.,6.)
		if not ground:
			_contact(game,vertical)
	if rider.is_on_wall():
		var normal:Vector3=rider.get_wall_normal()
		var approach:=maxf(.0,-normal.dot(forward))
		var impact:=speed*approach
		if impact>1.3:
			_bump(game,impact,normal)
		speed*=clampf(1.0-approach*.85,.13,1.)
		if approach>.27 and approach<.963:
			var tangent:=forward.slide(normal)
			yaw=lerp_angle(yaw,atan2(-tangent.x,-tangent.z),.51)
			rider.heading=lerp_angle(rider.heading,yaw,.44)
	var covered:=Vector2(rider.position.x-before.x,rider.position.z-before.z).length()
	distance+=covered
	air=move_toward(air,.0 if rider.is_on_floor() else 1.,dt*10.)
	rider.step_rise=move_toward(rider.step_rise,.0,dt*2.6)
	rider.landing=move_toward(rider.landing,.0,dt*3.8)
	rider.visual.position.y=-rider.step_rise
	rider.visual.rotation.y=lerp_angle(rider.visual.rotation.y,yaw,1.-exp(-dt*22.))
	rider.visual.rotation.z=.0
	rider.camera_lower=lerpf(rider.camera_lower,.18*brake+.08*air,1.-exp(-dt*12.))
	rider.previous_pace=covered/dt
	if rider.visual.has_method("scoot_pose"):
		rider.visual.call("scoot_pose",weight,speed,turn_impulse,push,brake,air,spin)
	rider.visual.call("locomotion",rider.velocity.y,rider.is_on_floor(),-turn_impulse,.0)
	rider.visual.call("pose",.0,false,dt)
	game.sound.wheels(speed if rider.is_on_floor() else .0,stopping)


func controls() -> String:
	if in_air>0.05:
		return "C · Вращение деки" if not deck else "Дождись приземления"
	if speed<1.:
		return "W · Толчок    A / D · Руль    R · Сложить"
	if speed>=4.:
		return "Пробел · Прыжок     C в воздухе · Трюк"
	return "Shift · Разгон      S · Тормоз      R · Сложить"


func status() -> String:
	if label_time>0:
		return label
	return "%d км/ч    ·    %s"%[roundi(speed*3.6),"Разгон!" if boost>0 else ("Серия ×%d"%streak if streak>0 else "Самокат")]


func report() -> Dictionary:
	return {"on":active,"speed":speed,"push":push,"steer":steer,"brake":brake,"air":air,"spin":spin,"chain":streak,"boost":boost,"tricks":spin_count,"best":best,"distance":distance,"height":takeoff}

