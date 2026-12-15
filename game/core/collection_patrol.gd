extends RefCounted

## The overdue crew exist on the same ground as the player. They can lose
## sight, follow the player's last turn, be outrun, or accept payment. A
## close approach only opens the scene if the driver has actually stopped.
const Office:=preload("res://sim/enforcement.gd")
const Person:=preload("res://core/collectors/performer.gd")
const Paint:=preload("res://world/brod/finishes.gd")
const Reach:=preload("res://core/interaction_reach.gd")
const Street:=preload("res://core/street_motion.gd")
const SPEECH:={"bank":"Банк","repair":"Ремонт","mfo":"Микрозайм","tab":"Счёт","neighbor":"Сосед","business":"Дело"}
var game
var notes:Office
var amount:={}
var people:=[]
var feet:Array[Vector3]=[]
var query:=.0
var elapsed:=.0
var safe:=.0
var range_m:=INF
var grace:=.0
var last:={}
var reminder:=""
var chase:=""
var progress:=.0
var touch:=false
var far:=.0
var warned:=.0
var _ready_wait:=.0
var _angle:=.0
var _phase:=""
var _reveal:=.0
var _taunt:=.0
var _paint:ShaderMaterial


func _init(host) -> void:
	game=host


func reset() -> void:
	_clear()
	notes=null
	amount={}
	last={}
	reminder=""
	grace=2.35
	_ready_wait=.0
	query=.0
	progress=.0
	warned=.0
	_phase=""
	touch=false


func _clear() -> void:
	for data:Dictionary in people:
		if is_instance_valid(data.actor):
			data.actor.set_person_solid(false)
			data.actor.hide()
			data.actor.queue_free()
	people.clear()
	feet.clear()
	elapsed=.0
	safe=.0
	far=.0
	chase=""
	range_m=INF
	_reveal=.0


func _quiet() -> bool:
	if game.mode!="play" or not game.friday.active or not game.friday.started:
		return false
	if game.visit_was_inside or not game.friday.room.is_empty() or game.player.seated:
		return false
	if game.street_games.active() or game.friday.conflict.active() or game.friday.hygiene.body.hp<30:
		return false
	var district=game.friday.region
	if district and (district.in_transit() or district.rotor.riding() or district.freight.riding() or district.lost.inspecting_yard):
		return false
	return true


func _bind() -> void:
	if not notes or not is_same(notes.rep,game.infamy):
		reset()
		notes=Office.new(game.infamy)


func _refresh() -> void:
	query=.32
	amount=notes.next(notes.rep.now())
	if not chase.is_empty() and (notes.paid(chase) or amount.get("id","")!=chase):
		_clear()
	if amount.is_empty():
		reminder=""
		return
	if not amount.id==reminder and int(amount.remaining)<=22 and int(amount.remaining)>0:
		reminder=amount.id
		game.sound.cue("task",-20.)
		game.keys._say(amount.get("owner","bank"),"До выезда отдела — %d мин."%int(amount.remaining),"road_warn")


func _place(center:Vector3,slot:int) -> Vector3:
	var world:World3D=game.player.get_world_3d()
	var space:=world.direct_space_state
	var body:=CapsuleShape3D.new()
	body.radius=.38
	body.height=1.96
	var test:=PhysicsShapeQueryParameters3D.new()
	test.shape=body
	test.collision_mask=1 | 2 | 4 | 8
	var angle:float=game.car.rotation.y if game.driving else game.player.heading
	var first:=.62 if slot==0 else -.66
	for i:int in 16:
		var toward:=angle+first+.424*float(i)*(1. if slot==0 else -1.)
		var at:=center+Vector3.FORWARD.rotated(Vector3.UP,toward)*(10.6+float(i%4)*1.33)
		var ray:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*1.31,at-Vector3.UP*2.1,1)
		var surface:=space.intersect_ray(ray)
		if surface.is_empty() or surface.normal.y<.83:
			continue
		var pos:Vector3=surface.position+Vector3.UP*.02
		if not Reach.clear(world,pos,center):
			continue
		if slot>0 and pos.distance_to(people[0].actor.position)<4.8:
			continue
		test.transform=Transform3D(Basis.IDENTITY,pos+Vector3.UP*1.13)
		if space.intersect_shape(test,1).is_empty():
			return pos
	return Vector3.INF


func _start_chase() -> void:
	if not _paint:
		_paint=Paint.frontage()
	var center:Vector3=game.player.global_position
	for index:int in 2:
		var loc:=_place(center,index)
		if not loc.is_finite():
			break
		var actor:=Person.new()
		actor.name="Взыскатель%d"%index
		game.add_child(actor)
		actor.cast(index+1,_paint)
		actor.global_position=loc
		actor.set_person_solid(true)
		actor.hold("receipt" if index==0 else "phone")
		var dir:=center-loc
		actor.rotation.y=atan2(-dir.x,-dir.z)
		actor.gesture("call" if index==1 else "wave")
		people.append({"actor":actor,"speed":.0,"goal":center,"timer":.0,
			"see":true,"stuck":.0,"slip":.0,"side":1. if index==0 else -1.})
	if people.is_empty():
		_ready_wait=1.85
		return
	chase=str(amount.id)
	_elapsed_cue()
	var street=game.friday.street_people
	if is_instance_valid(street):
		street.react("clatter",people[0].actor.position,{"owner":"office","loudness":8.})
	feet.append(center)
	game.infamy.book.story["warned"]=true


func _elapsed_cue() -> void:
	_taunt=4.27
	game.sound.cue("task",-16.)
	game.keys._say("inspector","Выездной отдел. Ждём расчёта!","road_debt")
	game._rumble(.16,.18)


func _avoid(data:Dictionary,pos:Vector3,goal:Vector3,dt:float) -> void:
	var actor:Person=data.actor
	var dir:=goal-pos
	dir.y=.0
	var length:=dir.length()
	var want:float=0.
	var old:float=data.speed
	var pace:=4.66 if float(data.side)>0 else 5.12
	if length>.16 and elapsed>.64:
		want=minf(pace,length*6.2)
	data.speed=move_toward(old,want,dt*13.)
	var step:float=data.speed*dt
	var turn:=.0
	if length>.035 and step>.0:
		dir/=length
		data.slip=move_toward(data.slip,.0,dt*3.1)
		var desired:=dir.rotated(Vector3.UP,data.slip*data.side)
		var before:=actor.rotation.y
		actor.rotation.y=rotate_toward(before,atan2(-desired.x,-desired.z),dt*7.5)
		turn=angle_difference(before,actor.rotation.y)/maxf(.001,dt*5.)
		var next:=pos+desired*minf(length,step)
		var floor_hit:=Street.floor_at(actor,next)
		if floor_hit.is_finite():
			if floor_hit.y>pos.y+.014:
				var rise:=Vector3.UP*(floor_hit.y-pos.y+.018)
				if not actor.test_move(actor.global_transform,rise):
					actor.move_and_collide(rise)
			actor.step_on_foot(floor_hit,step)
			var grounded:=Street.floor_at(actor,actor.global_position)
			actor.global_position=grounded if grounded.is_finite() else pos
		var covered:=actor.global_position.distance_to(pos)
		if covered<step*.32:
			data.stuck+=dt
			if data.stuck>.18 and data.slip<=.1:
				data.slip=1.59
				data.stuck=.0
		else:
			data.stuck=.0
	var actual:=actor.global_position.distance_to(pos)/maxf(.001,dt)
	actor.locomotion(.0,true,turn,(actual-old)*.14)
	actor.walk_at(minf(actual,pace),.0,dt)


func _sight(data:Dictionary,now:Vector3) -> bool:
	var actor:Person=data.actor
	var pos:=actor.global_position
	var world:=actor.get_world_3d()
	data.see=Reach.clear(world,pos,now)
	if data.see:
		var dir:=now-pos
		dir.y=.0
		var lane:Vector3=dir.normalized().cross(Vector3.UP)*data.side
		var follow:Vector3=now+lane*.89*smoothstep(1.5,7.,dir.length())
		var lead:Vector3=game.player.velocity
		lead.y=.0
		if not game.driving:
			follow+=lead.limit_length(5.)*minf(.41,dir.length()*.078)
		data.goal=follow
	else:
		for i:int in range(feet.size()-1,-1,-1):
			if Reach.clear(world,pos,feet[i]):
				data.goal=feet[i]
				break
	return data.see


func _close_in(dt:float) -> void:
	elapsed+=dt
	_taunt-=dt
	var at:Vector3=game.player.global_position
	if feet.is_empty() or at.distance_to(feet.back())>1.06:
		feet.append(at)
		if feet.size()>31:
			feet.pop_front()
	var visible:=false
	range_m=INF
	for data:Dictionary in people:
		var body:Person=data.actor
		data.timer-=dt
		if data.timer<=.0:
			data.timer=.127 if range_m>4.5 else .067
			_sight(data,at)
		var pos:=body.global_position
		_avoid(data,pos,data.goal,dt)
		var d:=body.global_position.distance_to(at)
		range_m=minf(range_m,d)
		visible=visible or data.see
		if elapsed>1.56 and d<(2.47 if game.driving else 1.45) and data.see and absf(pos.y-at.y)<.56 and progress<=.01:
			if game.driving and absf(game.car.speed)>1.8:
				continue
			if Reach.clear(body.get_world_3d(),body.global_position,at):
				_confront()
				return
	if range_m>21. or not visible:
		safe+=dt
	else:
		safe=maxf(.0,safe-dt*1.65)
	far=far+dt if range_m>8.6 else .0
	if range_m>47. or safe>4.45 or far>13.6 or elapsed>40.:
		notes.back_off(chase,notes.rep.now(),true)
		game.keys._say("inspector","Ушёл! Ещё 86 минут до выезда.","road_bread")
		game.sound.cue("win",-19.)
		game._rumble(.11,.083)
		_clear()
		_refresh()
		game._save()


func _confront() -> void:
	var info:=notes.open(chase)
	_clear()
	if info.is_empty():
		return
	game.scooter.drop(game)
	if game.driving:
		game.car.speed=.0
		game.car.velocity=Vector3.ZERO
		game.sound.transport_speed(.0,false)
	game._save()
	game.episodes.open("collectors",_resolve,info)


func _resolve(result:Dictionary) -> void:
	var verdict:=notes.finish(result)
	last=verdict
	grace=4.8
	_refresh()
	game._close()
	game.reset_camera=true
	game._save()
	if not verdict.is_empty():
		var again:int=verdict.get("again",0)
		if verdict.get("won",false):
			game.fx.celebrate(game.player.global_position,false)
		game.sound.cue("win" if verdict.get("won",false) else "pay",-16.)
		var caption:String=verdict.title
		if again>0 and verdict.get("tab",0)>0:
			caption+="  ·  Долг %d ₽  ·  +%d мин."%[verdict.tab,again]
		game.hud.message(caption)


func _pay(dt:float) -> void:
	var hold:=touch or Input.is_action_pressed("pay_now")
	if not hold or not displayed():
		progress=.0
		return
	if notes.rep.ledger.balance("hero")<int(amount.amount):
		if warned<=.0:
			warned=3.
			game.hud.message("Не хватает %d ₽. Частичный платёж есть в телефоне."%(int(amount.amount)-notes.rep.ledger.balance("hero")))
		progress=.0
		return
	progress+=dt/1.12
	if progress<1.:
		return
	var paid:=notes.direct(amount.id)
	progress=.0
	touch=false
	if paid>0:
		_clear()
		grace=4.1
		game.sound.cue("pay",-13.)
		game.hud.message("Долг закрыт. Перевод %d ₽"%paid)
		game._rumble(.157,.137)
		_refresh()
		game._save()


func displayed() -> bool:
	return notes!=null and not amount.is_empty() and not game.street_games.active() and game.friday.active and game.mode=="play" and (int(amount.remaining)<=36 or (amount.kind=="repair" and int(amount.remaining)<=115))


func step(delta:float) -> void:
	if not game.friday.active or game.infamy==null:
		return
	_bind()
	var dt:=clampf(delta,.0,.05)
	grace-=dt
	query-=dt
	warned-=dt
	_ready_wait-=dt
	if query<=.0:
		_refresh()
	if not _quiet():
		_clear()
		progress=.0
		touch=false
		return
	_pay(dt)
	if not chase.is_empty():
		_close_in(dt)
		return
	if amount.is_empty() or amount.remaining>0 or grace>.0 or _ready_wait>.0 or progress>.0:
		return
	if int(notes.history.get("rest",0))>notes.rep.now():
		return
	_start_chase()


func report() -> Dictionary:
	var positions:=[]
	for data:Dictionary in people:
		var pos:Vector3=data.actor.global_position
		positions.append([pos.x,pos.y,pos.z])
	return {"id":chase,"bill":amount,"closest":range_m if is_finite(range_m) else -1.,"positions":positions,"safe":safe,"paid":progress,"last":last}

