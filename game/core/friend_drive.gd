extends RefCounted
## Owning the animation while either foot is on the sill avoids moving a
## walking capsule into the door. At both ends, re-check a real clear seat.
const Cars:=preload("res://vehicles/friends/catalog.gd")
const Driver:=preload("res://characters/street_skin.gd")
const Car:=preload("res://core/car.gd")
const Faces:=preload("res://ui/faces.gd")
const DURATION:=.808
var game
var who:Driver
var seat:Car
var door:Node3D
var leaving:=false
var progress:=.0
var source:=Vector3.ZERO
var outside:=Vector3.ZERO
var sign_x:=-1.
var pitch:=.0
var forward:=.0
var current:=""
var horn:=.0
var cooldown:=.0
var view:=0
var orbit:=.0
var orbit_lock:=.0
var focus:=.0
var notice_time:=.0
var speaker:=""
var line:=""
var unreported:=.0
var last_travel:=Vector3.INF
var pending_park:=false
var nearby:Car
var rear:=.0
var next_zoom:=.0
var dashing:=.0
var shift:=.0
var accelerated:=false


func _init(owner_game) -> void:
	game=owner_game


func reset() -> void:
	_shutdown()
	notice_time=.0
	speaker=""
	current=""
	cooldown=.0
	progress=.0
	unreported=.0
	last_travel=Vector3.INF
	pending_park=false
	view=0
	orbit=.0
	orbit_lock=.0
	dashing=.0
	rear=.0
	horn=.0
	nearby=null


func _shutdown() -> void:
	if is_instance_valid(who):
		who.hide()
		who.queue_free()
	who=null
	seat=null
	if is_instance_valid(door):
		door.rotation.y=.0
	door=null


func _create_driver(vehicle:Car) -> void:
	seat=vehicle
	who=Driver.new()
	who.collision_layer=0
	who.collision_mask=0
	who.name="Driver"
	vehicle._model.add_child(who)
	who.setup("hero")
	who._stride.sit=1.
	who._stride.up=.48
	who.scale=Vector3.ONE*.845
	who.position=Vector3(-.354,.121,.036)
	who.set_person_solid(false)
	_sit(.11)


func _sit(dt:float) -> void:
	if not is_instance_valid(who) or not is_instance_valid(seat):
		return
	who.pose(.0,true,minf(.07,dt))
	var steer:=seat._steering
	var lean:=seat._body_load
	who._hips.position.y=.55
	who._head.rotation.y=lerpf(who._head.rotation.y,-steer*.9-clampf(orbit*.47,-.86,.86),.55)
	who._chest.rotation.x=-.16-.12*lean
	who._chest.rotation.z=steer*.09
	for i:int in 2:
		var side:=1. if i else -1.
		who._arms[i].rotation=Vector3(.61-side*steer*.26,.04*side,.15*side)
		who._elbows[i].rotation=Vector3(1.15-side*steer*.13,-side*.14,.04*side)
		who._legs[i].rotation=Vector3(1.58,-.05*side,.0)
		who._knees[i].rotation=Vector3(-1.07+.12*lean,.0,.0)
	who._sync_pose()


func _say(id:String,text:String,clip:String) -> void:
	notice_time=2.96
	speaker=id
	line=text
	if not clip.is_empty():
		game.sound.dialogue(clip,null)


func entering(vehicle:Car) -> bool:
	if vehicle.friend_id.is_empty():
		return false
	var right:=vehicle.to_local(game.player.position).x>.0
	outside=vehicle.safe_exit_point(right)
	if not outside.is_finite():
		game.hud.message("К двери не подойти.")
		return true
	game.scooter.drop(game)
	_begin(vehicle,false)
	return true


func exiting(safe:Vector3) -> bool:
	if game.car.friend_id.is_empty():
		return false
	outside=safe
	_begin(game.car,true)
	return true


func _begin(vehicle:Car,out:bool) -> void:
	game.player.set_crouched(false)
	game.player.stop()
	game.input_buffer=.0
	leaving=out
	source=outside if out else game.player.position
	sign_x=signf(vehicle.to_local(outside).x)
	current=vehicle.friend_id
	if seat!=vehicle or not is_instance_valid(who):
		_shutdown()
		_create_driver(vehicle)
	who.visible=out
	door=seat._model.find_child("DoorLeft" if sign_x<.0 else "DoorRight",true,false)
	seat.reset_motion()
	game.mode="seat_change"
	game.context=""
	game.panel=""
	pitch=game.player.heading
	game.hud.hud.hide()
	game.hud.marker.hide()
	game.sound.cue("latch",-5.)
	progress=.0
	game._publish_qa()


func transition(dt:float) -> void:
	progress+=minf(dt,.09)
	var t:=minf(1.,progress/DURATION)
	var fraction:=1.-t if leaving else t
	var walk:=smoothstep(.0,.32,fraction)
	var lower:=smoothstep(.33,.792,fraction)
	var angle:=smoothstep(.116,.379,fraction)*(1.-smoothstep(.700,.978,fraction))
	if door:
		door.rotation.y=sign_x*angle*1.11
	var hero=game.player
	var base:=seat.to_local(outside)
	var sill:=Vector3(sign_x*1.211,.06,.339)
	# Walk around the back or front corner, never through the hood.
	var block:=seat.to_local(source)
	var edge:=Vector3(sign_x*1.38,base.y,clampf(block.z,-2.18,2.18))
	var local:=block.lerp(edge,smoothstep(.0,.42,walk)).lerp(sill,smoothstep(.41,1.,walk))
	local=local.lerp(Vector3(sign_x*.44,.106,.02),lower)
	hero.position=seat.to_global(local)
	hero.visual.rotation.y=lerp_angle(pitch,seat.rotation.y+sign_x*1.44,smoothstep(.0,.28,fraction))
	hero.visual.rotation.y=lerp_angle(hero.visual.rotation.y,seat.rotation.y,smoothstep(.34,.71,fraction))
	hero.visual.crouch(lower>.16)
	hero.visual.pose(3.26 if fraction<.28 else .0,lower>.38,dt)
	hero.visible=lower<.68
	who.visible=not hero.visible
	if who.visible:
		var slide:=smoothstep(.64,.946,fraction)
		who.position.x=lerpf(sign_x*.55,-.354,slide)
		who.position.y=.114+(1.-slide)*.047
		_sit(dt)
	var aim:=seat.to_global(Vector3(sign_x*.39,.904,.01))
	var desired:=seat.to_global(Vector3(sign_x*3.21,1.76,2.96))
	var camera=game.camera
	var place:Vector3=game._camera_end(aim,desired)
	if place.distance_squared_to(aim)>1.66:
		var rate:=1.-exp(-dt*9.)
		var previous:Vector3=camera.position
		camera.position=game._camera_end(aim,previous.lerp(place,rate))
		if camera.position.distance_squared_to(aim)>.005:
			camera.look_at(aim,Vector3.UP)
	if t>=1.:
		_commit()


func _commit() -> void:
	if not is_instance_valid(seat):
		return
	if door:
		door.rotation.y=.0
	game.mode="play"
	game.hud.hud.show()
	game.player.visual.crouch(false)
	game.player.visual.position=Vector3.ZERO
	game.player.stop()
	game.sound.effect("door")
	game.impact_latched=false
	unreported=.0
	pending_park=false
	last_travel=seat.position
	orbit=.0
	rear=.0
	next_zoom=.0
	orbit_lock=.0
	view=0
	game.car=seat
	if leaving:
		var spot:=seat.safe_exit_point(sign_x>.0)
		if not spot.is_finite():
			leaving=false
			game.hud.message("Дверь перегородили.")
		else:
			outside=spot
	if leaving:
		game.driving=false
		game.player.heading=seat.rotation.y
		game.player.position=outside
		game.player.visual.rotation.y=seat.rotation.y
		game.player.pitch=-.195
		game.player.show()
		game.safe_feet=outside
		var holder:Array=Cars.DRIVERS[current]
		var before:bool=game.infamy.car(current).missing
		_parked()
		if before:
			game.dares.contact("park",holder[0],seat.position,[],{"home":seat.position.distance_to(holder[3])<4.08,"car":current})
		_shutdown()
		current=""
	else:
		game.driving=true
		game.player.hide()
		game.player.position=seat.position
		who.position=Vector3(-.354,.121,.036)
		who.show()
		_sit(.016)
		var spec:Array=Cars.DRIVERS[current]
		var stolen:Dictionary=game.infamy.car(current)
		if not stolen.missing:
			stolen.condition=seat.wear
		seat.merging=seat.position.distance_to(spec[3])<.66 and absf(angle_difference(seat.rotation.y,spec[4]))<.22
		_say(current,"«%s»    ·    %s"%[spec[2],Cars.PLATES[current]],"")
	game.reset_camera=false
	if game.friday.region!=null:
		game.friday.region.crew.update(.0)
	game._refresh_context()
	game._follow_camera(.016)
	game._refresh_readout(.19)
	game._save()


func _react(kind:String,at:Vector3,owner_id:String,loud:=1.) -> Array:
	if is_instance_valid(game.friday.street_people) and game.friday.street_people.has_method("react"):
		return game.friday.street_people.react(kind,at,{"owner":owner_id,"loudness":loud,"item":current,"velocity":game.car.velocity})
	return []


func _away() -> void:
	var parked:Dictionary=game.infamy.car(current)
	if parked.missing:
		return
	var list:Array=Cars.DRIVERS[current]
	parked.times+=1
	parked.missing=true
	parked.returned=false
	parked.reported=false
	parked.at=game.infamy.now()
	var seen:=_react("car_theft",seat.position,list[0],1.35)
	var story_key:="car/"+current
	var line_1:="Угнал «%s» у своих. Владелец — %s."%[list[2],list[1]]
	if game.infamy.act(story_key,"ride",list[0],line_1,seen,0,"market" if current in ["delivery","taxi"] else "garage"):
		game.fx.celebrate(seat.position+Vector3.UP,false)
	elif game.infamy.has(story_key):
		var broken: Dictionary = game.infamy.book.acts[story_key]
		broken.back=false
		broken.when=game.infamy.now()
		broken.seen=seen.filter(func(who:String): return who!=list[0] and who!="hero")
	game.sound.cue("loss",-10.)
	game._rumble(.32,.13)
	_say(current,{"cherry":"Я тебе её помыть дал!","plum":"Это рабочая машина!","mint":"Ты куда без меня?","touring":"Там торт на заднем сиденье!","delivery":"Я ещё не разгрузился!","taxi":"А счётчик-то тикает!"}[current],"road_"+current)
	game._save()


func _parked() -> void:
	var parked:Dictionary=game.infamy.car(current)
	var list:Array=Cars.DRIVERS[current]
	if not parked.missing:
		return
	var at_home:bool=seat.position.distance_to(list[3])<4.08
	var damage:=maxi(0,seat.wear-int(parked.condition))
	if damage>0:
		# Migration for a car already wrecked in a pre-invoice build.
		var bill:int=game.infamy.crash(current,list[0],int(parked.condition),seat.wear)
		if bill>0:
			_say(current,"Кузов    ·    долг %d ₽"%bill,"road_dent")
	var debt:int=game.infamy.garage_bill(current)
	if at_home:
		parked.missing=false
		parked.returned=true
		_react("return",seat.position,list[0])
		game.infamy.repair("car/"+current)
		if debt<=0 and seat.wear==0:
			_say(current,"Вернул машину    ·    целая","road_back")
			game.sound.cue("task",-9.)
	if debt>0:
		_say(current,"Кузов    ·    верни %d ₽"%debt,"road_dent" if notice_time<.25 else "")
	elif not at_home and damage==0:
		_say(current,"Машина брошена    ·    %s"%list[1],"")


func _horn() -> void:
	if horn>.35:
		return
	horn=.82
	game.sound.cue("horn",-10.)
	var heard:=_react("horn",game.car.position,"",1.48)
	var driver:=str(game.car.friend_id)
	var owner:=str(Cars.DRIVERS[driver][0]) if Cars.DRIVERS.has(driver) else ""
	game.dares.contact("horn",owner,game.car.position,heard,{"car":driver})


func _power() -> void:
	var steering:int=game.infamy.grade("wheels")
	var tier:int=maxi(game.downhill.grade(),mini(steering,1))
	if tier<1 or cooldown>.0 or game.car.speed<2.:
		return
	cooldown=8.6-1.28*tier-.56*steering
	dashing=.53+tier*.17
	game.car.rush_time=dashing
	game.car.rush_power=3.25+1.52*tier+.67*steering
	game.sound.cue("rush",-7.)
	game._rumble(.21,.18)


func input(event:InputEvent) -> bool:
	if not game.driving or game.mode!="play" or not game.friday.active:
		return false
	if event is InputEventMouseMotion and (Input.mouse_mode==Input.MOUSE_MODE_CAPTURED or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
		orbit=wrapf(orbit-event.relative.x*.0056,-PI,PI)
		orbit_lock=1.18
		return true
	if event.is_echo() or not event.is_pressed():
		return false
	if event.is_action_pressed("stage_pop"):
		_horn()
		return true
	if event.is_action_pressed("run"):
		_power()
		return true
	if event.is_action_pressed("crouch"):
		view=posmod(view+1,3)
		return true
	return false


func update(dt:float) -> void:
	notice_time=maxf(.0,notice_time-dt)
	cooldown=maxf(.0,cooldown-dt)
	horn=maxf(.0,horn-dt)
	dashing=maxf(.0,dashing-dt)
	if not game.driving:
		if is_instance_valid(who):
			_shutdown()
		current=""
		return
	current=game.car.friend_id
	if not current.is_empty():
		if seat!=game.car or not is_instance_valid(who):
			_shutdown()
			_create_driver(game.car)
		_sit(dt)
		var spec:Array=Cars.DRIVERS[current]
		if not game.infamy.car(current).missing and seat.position.distance_to(spec[3])>4.18:
			_away()
		# Keep the last completed stop, even if it occurs before the next
		# timer save. Don't write every frame in bumper-to-bumper traffic.
		if not last_travel.is_finite():
			last_travel=seat.position
		if seat.position.distance_squared_to(last_travel)>1.:
			pending_park=true
		if pending_park and absf(seat.speed)<.16 and seat.grounded_wheels>=3:
			pending_park=false
			last_travel=seat.position
			game._save()
	var swing:=Input.get_axis("cam_left","cam_right")
	if absf(swing)>.05:
		orbit=wrapf(orbit-swing*2.46*dt,-PI,PI)
		orbit_lock=1.21
	orbit_lock=maxf(.0,orbit_lock-dt)
	if orbit_lock<=.0:
		orbit=lerp_angle(orbit,.0,1.-exp(-dt*4.32))
	var backing:=Input.is_action_pressed("look_goal")
	rear=move_toward(rear,float(backing),dt*6.3)
	var target:float=[1.,1.35,.81][view]
	next_zoom=lerpf(next_zoom,target,1.-exp(-dt*6.8)) if next_zoom>0 else target


func report() -> Dictionary:
	return {"car":current,"transition":progress,"leaving":leaving,"seat":is_instance_valid(who),"view":view,"orbit":orbit,"boost":cooldown,"horn":horn,"voice":speaker}
