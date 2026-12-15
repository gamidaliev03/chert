extends CanvasLayer

## Velocity shutter is composed before the HUD. The projector is never
## translated through a wall. A hit changes its angle about the optical
## centre; suspension, running, stops and steering have distinct springs.
const GLASS:=preload("res://ui/shutter.gdshader")
const SHAKE:=[.0,.52,1.,1.28]
const PALETTES:=["Натуральная","Летняя плёнка","Bleach bypass","Неон"]
const BLUR:=[.0,.50,1.,1.35]
var game
var shader:=ShaderMaterial.new()
var frame:ColorRect
var shake:=2
var blur:=2
var stock:=0
var _applied:=-1
var _clear_glass:=false
var power:=.0
var streak:=Vector2.ZERO
var point:=Vector2(.5,.45)
var shock:=.0
var turn:=.0
var pitch:=.0
var bank:=.0
var kick:=Vector3.ZERO
var wave:=Vector3.ZERO
var last_look:=Vector3.ZERO
var last_speed:=.0
var last_hit:=0
var last_cam:=0
var last_press:=.0
var source:=""
var events:=0
var _elapsed:=.0
var _stable:=.0
var _slip:=.0
var _cool:=.0
var _dash:=.0
var _steer:=.0
var _amp:=.0
var _turn:=Vector2.ZERO
var _phase:=.0


func setup(host) -> void:
	game=host
	layer=0
	process_priority=80
	shader.shader=GLASS
	frame=ColorRect.new()
	frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.material=shader
	add_child(frame)
	frame.hide()


func clear() -> void:
	source=""
	power=.0
	streak=Vector2.ZERO
	turn=.0
	pitch=.0
	bank=.0
	shock=.0
	kick=Vector3.ZERO
	wave=Vector3.ZERO
	last_speed=.0
	_stable=.0
	_cool=.0
	_turn=Vector2.ZERO
	_steer=.0
	_slip=.0
	_dash=.0
	last_cam=0
	if frame:
		frame.hide()


func _still(on:bool=true)->void:
	if not on or stock==0:
		frame.hide()
		return
	if not _clear_glass:
		shader.set_shader_parameter("sweep",Vector2.ZERO)
		shader.set_shader_parameter("run",.0)
		shader.set_shader_parameter("flash",.0)
		_clear_glass=true
	frame.show()


func intensity() -> float:
	return .0 if game.hud.reduced else float(SHAKE[shake])


func _impulse(direction:Vector3) -> void:
	if intensity()<=0.:
		return
	events+=1
	kick=(kick+direction).limit_length(2.6)


func _stabilize(dt:float) -> void:
	# Exact solution to a damped angular spring. Rates are stable at both
	# 30 and 60 Hz even when frame times vary during an impact.
	var t:=dt*21.3
	var c:=cos(t)
	var s:=sin(t)
	var fading:=exp(-dt*12.8)
	var z:=(kick+wave*12.8)/21.3
	var displacement:=wave*c+z*s
	kick=((z*c-wave*s)*21.3-displacement*12.8)*fading
	wave=displacement*fading


func _process(delta:float) -> void:
	if game==null or frame==null:
		return
	var dt:=clampf(delta,.001,.09)
	var next:=str(game.mode)
	if _applied!=stock:
		stock=clampi(stock,0,PALETTES.size()-1)
		_applied=stock
		shader.set_shader_parameter("stock",stock)
	if next=="cart" and (game.downhill.step!="run" or not is_instance_valid(game.downhill.camera)):
		next=""
	if next=="pursuit" and (game.episodes.host==null or game.episodes.host.mode!="running" or game.episodes.host.paused):
		next=""
	if next in ["play","cart","pursuit"] and not game.hud.reduced and (shake>0 or blur>0):
		if source!=next:
			clear()
			source=next
	else:
		if source!="":
			clear()
		_still(next in ["play","cart","pursuit","modal","photo","ferris","building","minibus","zone"])
		return
	_elapsed+=dt
	_stable+=dt
	if source=="play":
		_street(dt)
	elif source=="cart":
		var cart=game.downhill
		var cruise:float=smoothstep(5.,19.,cart.sim.v)
		var shove:float=smoothstep(.0,.52,cart.pulse)
		_shutter(dt,cart.camera,cruise*.86+shove*.54,cart.sim.u*.053,clampf(cart._shake*3.5,0.,1.),.425)
	else:
		var car=game.episodes.host.race.hero
		var lens=game.episodes.host.arena.lens
		_shutter(dt,lens.camera,smoothstep(6.,car.vmax,car.speed)*.88+smoothstep(.0,.5,car.burn)*.51,car.lateral*.06,lens.kick,.456)


func _street(dt:float) -> void:
	var camera:Camera3D=game.camera
	var car:bool=game.driving
	var ride:bool=game.scooter.active
	var player=game.player
	var speed:float=absf(game.car.speed) if car else game.fx.current_speed
	var turn_input:=clampf(float(game.car._steering)*2.,-1.,1.) if car else (float(game.scooter.turn_impulse) if ride else .0)
	var drift:float=game.car.velocity.dot(game.car.global_basis.x) if car else .0
	var takeoff:float=game.car.rush_time if car else (game.scooter.boost if ride else player.slide_weight)
	var impact:float=game.fx.shock
	var landed:float=.0 if car else player.landing
	var idle:bool=player.seated or game.friday.room!="" or game.visit_was_inside or (game.friday.region!=null and game.friday.region.in_transit())
	var ratio:=smoothstep(3.,14.,speed) if car else (smoothstep(3.,11.,speed) if ride else smoothstep(3.45,7.2,speed))
	var speed_delta:float=(speed-last_speed)/dt if _stable>.086 else .0
	var hit_number:int=game.fx.impacts
	if hit_number!=last_hit and _stable>.12:
		var local:Vector3=camera.to_local(game.fx.last_strike)
		var side:=clampf(local.x/maxf(.5,-local.z*.24),-1.,1.)
		var soft:float=clampf(game.fx.last_power,.24,1.)
		_impulse(Vector3(-1.15,-.99*side,.79*side)*soft)
		_cool=.2
	if landed>last_press+.15 and _stable>.09:
		_impulse(Vector3(-.77,.017,-.04)*landed)
	if takeoff>.1 and _dash<=.1:
		_impulse(Vector3(.30,.0,turn_input*.14))
	if (ride or car) and _cool<=.0 and speed_delta< -6. and ratio>.38:
		_impulse(Vector3(-.25,0.,-.1*turn_input))
		_cool=.37
	_cool-=dt
	last_press=landed
	last_hit=hit_number
	_dash=takeoff
	last_speed=speed
	_stabilize(dt)
	var steer_factor:=1.-exp(-dt*5.8)
	_steer=lerpf(_steer,turn_input*ratio,steer_factor)
	_slip=lerpf(_slip,clampf(drift*.12,-.94,.94),steer_factor)
	# Lateral inertia, not a constant sine wave. At rest it settles to zero.
	var target_bank:=(-.032*_steer-.019*_slip) if not idle else .0
	var road_pull:=clampf(speed_delta*.00083,-.015,.012)*ratio if car or ride else .0
	var target_pitch:=road_pull+smoothstep(.01,.61,takeoff)*.013
	if not car:
		target_pitch-=landed*.016
		if not ride:
			var move:float=ratio if player.is_on_floor() and not idle and player.slide_weight<.1 else .0
			# Half a stride per foot. The phase follows actual distance.
			_phase=fposmod(_phase+speed*dt/1.42*PI,TAU)
			_amp=lerpf(_amp,move,1.-exp(-dt*10.))
			target_bank+=sin(_phase)*.0029*_amp
			target_pitch+=cos(_phase*2.)*.0018*_amp
	bank=lerpf(bank,target_bank,steer_factor)
	pitch=lerpf(pitch,target_pitch,1.-exp(-dt*9.))
	var lean:float=intensity()*smoothstep(.0,.14,_stable)
	var out:Vector3=wave+Vector3(pitch,.003*_slip,bank)
	if idle:
		out*=.35
	out=out.limit_length(.054)*lean
	camera.rotate_object_local(Vector3.RIGHT,out.x)
	camera.rotate_object_local(Vector3.UP,out.y)
	camera.rotate_object_local(Vector3.BACK,out.z)
	var work:=ratio*(.80 if car else (.65 if ride else .155))
	work+=smoothstep(.0,.55,takeoff)*.53
	if idle:
		work=.0
	_shutter(dt,camera,work,_slip*.53+_steer*.22,impact,.43 if car else .47)


func _shutter(dt:float,cam:Camera3D,motion:float,slide:float,bump:float,anchor:float) -> void:
	var strength:=float(BLUR[blur])
	if strength<.01:
		_still()
		power=.0
		return
	var look:Vector3=-cam.global_basis.z
	var turn_vel:=Vector2.ZERO
	if last_cam==cam.get_instance_id() and last_look.dot(look)>.96:
		var change:Vector3=cam.global_basis.inverse()*(look-last_look)
		turn_vel=Vector2(change.x,-change.y).limit_length(2.55*dt)/dt
	last_look=look
	last_cam=cam.get_instance_id()
	var t:=1.-exp(-dt*12.6)
	var u:float=smoothstep(.03,.27,_stable)*strength
	_turn=_turn.lerp(turn_vel,t)
	power=lerpf(power,clampf(motion*u,0.,1.46),t)
	turn=lerpf(turn,slide,t)
	shock=clampf(bump*u,0.,1.)
	point=point.lerp(Vector2(.5+turn*.047,anchor),t)
	var lateral:=Vector2(slide*.012,0.)+_turn*.0045*smoothstep(.28,1.41,_turn.length())
	streak=streak.lerp(lateral.limit_length(.021)*u,t)
	if power<.065 and streak.length()<.0035 and shock<.10:
		_still()
		return
	_clear_glass=false
	frame.show()
	shader.set_shader_parameter("focus",point)
	shader.set_shader_parameter("sweep",streak)
	shader.set_shader_parameter("run",power)
	shader.set_shader_parameter("flash",shock)
	shader.set_shader_parameter("light_mode",game.screen_quality==0)


func report() -> Dictionary:
	return {"mode":source,"shake":shake,"blur":blur,"stock":stock,"power":power,"slip":streak.length(),"bank":bank,"punch":wave.length(),"impulses":events,"active":frame.visible if frame else false}

