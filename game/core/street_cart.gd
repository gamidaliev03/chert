extends "res://core/kickride.gd"

## The common wheel controller supplies jump buffering, ramps, steering and grip.
## The cart adds two swept shapes, a rolling load and a second, articulated rig.
const Rig:=preload("res://characters/trolley.gd")
const Load:=preload("res://sim/cart_load.gd")
const Goods:=preload("res://world/pushcart/goods.gd")
const Reach:=preload("res://core/interaction_reach.gd")
const Palm:=preload("res://characters/street_reach.gd")
const Ball:=preload("res://core/street_orchard.gd")
const FOOT:=Vector3(.0,.928,.571)
const NOSE:=Vector3(.0,.674,-.366)
const CENTRE:=Vector3(.0,.0,-.341)
var basket:=false
var visual:Rig
var stock:Goods
var fruits:Ball
var hulls:Array[CollisionShape3D]=[]
var shapes:Array[Shape3D]=[]
var boxes:=[NOSE,FOOT]
var streak_time:=.0
var crash_scale:=.0
var kick:=.0
var bumpers:={}
var count:=0
var chains:=0
var best_chain:=0
var drift:=.0
var drift_charge:=.0
var wheelie:=.0
var drift_side:=.0
var dash_cooldown:=.0
var gust:=.0
var _grade:=0
var _wheels:=0
var _tilt:=Vector3.UP
var _side:=.0
var _turn_rate:=.0
var _start_basket:=false
var _allowance:=.0


func _shapes() -> void:
	if not shapes.is_empty():
		return
	var front:=BoxShape3D.new()
	front.size=Vector3(.831,.911,1.239)
	var back:=CapsuleShape3D.new()
	back.height=1.827
	back.radius=.32
	shapes=[front,back]


func _free(game,angle:float,full:bool) -> bool:
	var rider:CharacterBody3D=game.player
	var test:=PhysicsShapeQueryParameters3D.new()
	test.collision_mask=rider.collision_mask if full else 1 | 4
	test.exclude=[rider.get_rid()]
	var rot:=Basis(Vector3.UP,angle)
	for i in 2:
		test.shape=shapes[i]
		test.transform=Transform3D(rot,rider.global_position+rot*boxes[i]+Vector3.UP*.055)
		if not rider.get_world_3d().direct_space_state.intersect_shape(test,1).is_empty():
			return false
	return true


func toggle(game) -> void:
	if basket:
		if game.player.is_on_floor():
			drop(game,true)
		return
	super.toggle(game)


func unfold(game) -> bool:
	if game.mode!="play" or game.street_games.active() or not available(game) or not game.player.is_on_floor():
		return false
	if basket:
		drop(game,true)
		return true
	if active:
		drop(game)
	var rider=game.player
	rider.set_crouched(false)
	if rider.crouched:
		return false
	_shapes()
	var angle:float=rider.heading
	var fit:=false
	for adjust:float in [.0,.19,-.19,.53,-.53,.96,-.96,PI*.52,-PI*.52,PI]:
		if _free(game,angle+adjust,true):
			angle+=adjust
			fit=true
			break
	if not fit:
		game.sound.cue("latch",-18.)
		game.hud.message("Тележка не развернётся. Отойди на пару шагов.")
		return false
	var opened:bool=game.dinner.state.get("ridden",false)
	game.dinner.state["ridden"]=true
	super.toggle(game)
	game.dinner.state["ridden"]=opened
	if not active:
		return false
	basket=true
	yaw=angle
	rider.heading=yaw
	rider.visual.rotation.y=yaw
	rider.visual.hide()
	_tilt=Vector3.UP
	_grade=game.infamy.grade("basket")
	_wheels=game.infamy.grade("wheels")
	_side=.0
	_turn_rate=.0
	_allowance=.0
	streak_time=.0
	crash_scale=.0
	kick=.0
	gust=.0
	drift=.0
	drift_charge=.0
	wheelie=.0
	dash_cooldown=.0
	chains=0
	count=0
	bumpers.clear()
	if not stock:
		stock=Goods.new()
	visual=Rig.new()
	visual.name="NeighbourCart"
	game.add_child(visual)
	visual.driver(game.dinner.state)
	for i in 2:
		var hit:=CollisionShape3D.new()
		hit.shape=shapes[i]
		hit.transform=Transform3D(Basis(Vector3.UP,yaw),Vector3(boxes[i]).rotated(Vector3.UP,yaw))
		hulls.append(hit)
		rider.add_child(hit)
	fruits=Ball.new(game,visual,stock)
	_feet(game,.0)
	game.sound.cue("trinket",-13.)
	_tag("Набрал на 12 порций",1.6)
	return true


func drop(game,audible:=false) -> void:
	if basket:
		basket=false
		for part in hulls:
			if is_instance_valid(part):
				part.disabled=true
				part.queue_free()
		hulls.clear()
		if fruits:
			fruits.close()
		fruits=null
		if is_instance_valid(visual):
			visual.hide()
			visual.queue_free()
		visual=null
		game.player.visual.show()
		if audible:
			game.sound.cue("trinket",-16.)
	super.drop(game,audible)


func trick() -> void:
	if not basket:
		super.trick()


func burst(game) -> bool:
	if not basket or dash_cooldown>.0 or speed<1.6 or not game.player.is_on_floor():
		return false
	var grade:int=game.downhill.grade()
	if grade<1 and count==0 and game.infamy.licensed()==0:
		return false
	grade=maxi(1,grade)
	boost=.63+.17*grade
	dash_cooldown=6.8-.87*grade-.31*_wheels
	game.sound.cue("rush",-12.)
	game._rumble(.17,.17)
	crash_scale=.33
	wheelie=.4
	return true


func throw_item(game) -> bool:
	if not basket or not fruits:
		return false
	if not fruits.throw_first(speed,yaw):
		return false
	_tag("Лови!",.65)
	return true


func _pedal(game,dt:float,ground:bool,forward:float,power:bool,stopping:bool) -> void:
	if not basket:
		super._pedal(game,dt,ground,forward,power,stopping)
		return
	var side:=Input.get_axis("move_left","move_right")
	var carve:=ground and Input.is_action_pressed("crouch") and absf(side)>.11 and speed>2.3
	var old:=drift
	drift=move_toward(drift,float(carve),dt*(6.1 if carve else 5.7))
	if carve:
		drift_side=signf(side)
		# Braking is applied by the shared wheel controller. Catch part of
		# the loss as a tangential push when both front casters turn together.
		speed+=dt*(10.75+.4*_wheels)
		drift_charge=minf(.83,drift_charge+dt*(.44+.11*_wheels))
	elif old>.5 and drift<=.5:
		if drift_charge>.22 and speed>2.4:
			boost=maxf(boost,.35+drift_charge)
			game.sound.cue("rush",-16.)
			_tag("Из заноса",.82)
		drift_charge=.0
	if boost>.0 and not stopping:
		speed=minf(MAX_SPEED,speed+dt*(12.+_wheels))
	var limit:=8.65+(1.73 if power else .0)+.54*_wheels
	since_push+=dt
	if not ground or stopping:
		push=.0
		return
	if forward>.04 and speed<limit and push<=0. and since_push>=PUSH_TIME:
		push=.001
		since_push=.0
	if push>0:
		var before:=push
		push=minf(1.,push+dt/PUSH_TIME)
		if before<.21 and push>=.21:
			game.sound.cue("push",-19.-smoothstep(.0,9.,speed)*4.)
		if forward>.0 and speed<limit:
			var x:=smoothstep(.0,.10,push)*(1.-smoothstep(.25,.52,push))
			speed=minf(limit,speed+dt*forward*(4.25+10.18*x+1.15*_wheels))
		if push>=1.:
			push=.0


func _turn(rider,dt:float,axis:float,stopping:bool,ground:bool,grip:float) -> void:
	if not basket:
		super._turn(rider,dt,axis,stopping,ground,grip)
		return
	var prev:=yaw
	super._turn(rider,dt,axis,stopping,ground,grip)
	if absf(angle_difference(prev,yaw))>.00001 and not _free(fruits.game,yaw,false):
		yaw=prev
		rider.heading=prev
		slip*=.43
		turn_impulse*=.3
	for i in 2:
		hulls[i].transform=Transform3D(Basis(Vector3.UP,yaw),Vector3(boxes[i]).rotated(Vector3.UP,yaw))
	_turn_rate=lerpf(_turn_rate,angle_difference(prev,yaw)/maxf(dt,.001),1.-exp(-dt*14.))


func _contact(game,vertical:float) -> void:
	if not basket:
		super._contact(game,vertical)
		return
	var jump:=in_air
	super._contact(game,vertical)
	if jump>.17:
		gust=clampf(-vertical*.078,.0,.82)
		fruits.load.recoil(Vector3(.0,gust*(2.14-.17*_grade),-.17*speed/8.))
		if jump>.31:
			wheelie=.26
			game.sound.cue("trinket",lerpf(-23.,-13.,gust))
			game.fx.impact(game.player.position,.53*gust)
		if jump>.5:
			_tag("Оторвался    %.1f с"%jump)
			game.infamy.act("street/flight","stunt","brod.073","Перемахнул рыночный двор на четырёх колёсах.")


func _bump(game,impact:float,normal:Vector3) -> void:
	if not basket:
		super._bump(game,impact,normal)
		return
	if hit_timeout>.0 or impact<2.:
		return
	super._bump(game,impact,normal)
	if hit_timeout<=.0:
		return
	crash_scale=minf(1.,impact*.118)
	var amount:float=crash_scale*(1.-.106*_grade)
	fruits.load.recoil(Vector3(.64*turn_impulse,3.8,-3.2)*amount)
	game.sound.cue("trinket",lerpf(-24.,-12.,amount))


func _feet(game,dt:float) -> void:
	var body=game.player
	var up:Vector3=body.get_floor_normal() if body.is_on_floor() else Vector3.UP
	if up.length_squared()<.01 or up.y<.56:
		up=Vector3.UP
	var ease:=1.-exp(-dt*23.) if dt>.0 else 1.
	_tilt=_tilt.lerp(up,ease).normalized()
	var spin_basis:=Basis(Quaternion(Vector3.UP,_tilt))*Basis(Vector3.UP,yaw)
	var where:Vector3=body.global_position+spin_basis*CENTRE
	where.y-=body.step_rise
	wheelie=move_toward(wheelie,.0,dt*1.35)
	_side=lerpf(_side,drift*drift_side,1.-exp(-12.*dt))
	visual.global_transform=Transform3D(spin_basis*Basis(Vector3.RIGHT,.088*wheelie),where+Vector3.UP*wheelie*.044)
	visual.rig(dt,speed,turn_impulse,push,brake,air,crash_scale,wheelie,clampf(turn_impulse+_side*.32,-1.,1.))


func _hit(game,dt:float) -> void:
	if speed<2.53 or in_air>.14 or _allowance>.0:
		return
	var street=game.friday.street_people
	if not is_instance_valid(street) or not street.reactions:
		return
	var pos:Vector3=game.player.global_position
	var dir:=Vector3.FORWARD.rotated(Vector3.UP,yaw+slip)
	var axis:=dir.cross(Vector3.UP)
	for id:String in street.actors:
		if bumpers.has(id):
			continue
		var who:CharacterBody3D=street.actors[id].actor
		if not is_instance_valid(who) or not who.is_visible_in_tree():
			continue
		var d:Vector3=who.global_position-pos
		if d.length_squared()>4. or absf(d.y)>.9:
			continue
		var along:=d.dot(dir)
		var side:=axis.dot(d)
		if along<.08 or along>1.42+speed*dt or absf(side)>.724:
			continue
		var motion:=dir*speed
		if not street.reactions.push_cart(id,pos,motion):
			continue
		bumpers[id]=3.7
		_allowance=.11
		var seen:Array=street.react("spill",pos,{"owner":id,"velocity":motion})
		game.dares.contact("bump",id,pos,seen)
		var stats:Dictionary=game.infamy.book.story.get_or_add("street_cart",{})
		if int(stats.get("targets",0))<12 and game.infamy.act("sidewalk/"+id,"cart",id,"У меня до сих пор колесо на брюках.",seen,0,"market",street.area if not street.area.is_empty() else "brod"):
			stats.targets=int(stats.get("targets",0))+1
		count+=1
		chains=chains+1 if streak_time>.0 else 1
		streak_time=3.85
		best_chain=maxi(best_chain,chains)
		stats.chain=maxi(int(stats.get("chain",0)),best_chain)
		stats.hits=int(stats.get("hits",0))+1
		var jolt := smoothstep(2.2, 9.5, speed)
		game.sound.cue("clatter",lerpf(-22.,-14.,jolt))
		game.fx.impact(who.global_position+Vector3.UP*.63,lerpf(.55,1.82,jolt),false,(dir*.32+axis*side))
		if chains>=2:
			game.fx.celebrate(who.global_position,false)
		game._rumble(lerpf(.12,.34,jolt),.08+.09*jolt)
		var loss:=clampf(speed*.11,.35,1.)
		speed*=.69+.046*_grade
		boost*=.47
		crash_scale=.71
		wheelie=.49
		slip=clampf(slip+signf(side)*.16,-.54,.54)
		fruits.load.recoil(Vector3(-side*3.6,3.17,-1.97)*loss*(1.-.11*_grade))
		if count==1 and game.downhill.grade()==0:
			_tag("Рывок открыт!    Shift",1.64)
		else:
			_tag("Дорогу!    ×%d"%chains,1.22)
		return


func step(game,delta:float) -> void:
	if not basket:
		super.step(game,delta)
		return
	var dt:=minf(.05,delta)
	for id:String in bumpers.keys():
		bumpers[id]-=dt
		if bumpers[id]<=.0:
			bumpers.erase(id)
	_allowance-=dt
	streak_time=maxf(.0,streak_time-dt)
	dash_cooldown=maxf(.0,dash_cooldown-dt)
	crash_scale=move_toward(crash_scale,.0,dt*2.13)
	if Input.is_action_just_pressed("run"):
		burst(game)
	_hit(game,dt)
	var previous:=yaw
	super.step(game,dt)
	if not basket:
		return
	# A wall can turn the front casters after the steering input.
	if absf(angle_difference(previous,yaw))>.07 and not _free(game,yaw,false):
		yaw=previous
		game.player.heading=previous
		slip=.0
	for i in 2:
		if not is_equal_approx(hulls[i].rotation.y,yaw):
			hulls[i].transform=Transform3D(Basis(Vector3.UP,yaw),Vector3(boxes[i]).rotated(Vector3.UP,yaw))
	game.player.visual.hide()
	_feet(game,dt)
	fruits.step(dt,yaw,speed,_turn_rate,game.player.is_on_floor(),_grade)


func controls() -> String:
	if not basket:
		return super.controls()
	if speed<1.:
		return "W · Толчок    G · Бросить    V · Сложить"
	if drift>.1:
		return "Отпусти C     ·     Разгон из заноса"
	if speed>=5.:
		return "С + поворот · Занос     Пробел · Прыжок"
	return "Shift · Рывок    G · Бросить    S · Тормоз"


func status() -> String:
	if not basket:
		return super.status()
	if label_time>.0:
		return label
	var action:="Рывок" if dash_cooldown<=.0 else "Ещё %.1f с"%dash_cooldown
	if count==0 and fruits.game.downhill.grade()<1 and fruits.game.infamy.licensed()==0:
		action="Тележка"
	if boost>.0:
		action="С ветерком!"
	return "%d км/ч     %d / 12     %s"%[roundi(speed*3.6),fruits.load.remaining,action]


func report() -> Dictionary:
	var r:=super.report()
	r.basket=basket
	if basket:
		r.merge({"stock":fruits.load.remaining,"hits":count,"combo":chains,"cooldown":dash_cooldown,"thrown":fruits.tossed,"caught":fruits.caught,"target":fruits.target,"loose":fruits.loose.size(),"drift":drift})
	return r

