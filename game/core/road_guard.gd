extends RefCounted

## A car cannot pass through a walking resident. The rolling convex body
## produces the contact; this director coordinates the response and evidence.
const Court:=preload("res://sim/court.gd")
const Reach:=preload("res://core/interaction_reach.gd")
const People:=preload("res://characters/street_skin.gd")
const SECONDS:=9.75
var game
var state:Court
var last:={}
var alert:=.0
var breath:=.0
var aid:=.0
var bribing:=.0
var _asked:=""
var _turned_down:=""
var _answer:=""
var _feedback:=.0
var stopped:=.0
var _next:=.0
var _want:=.0
var _clock:=.0
var _visitor:People
var _clip:=""
var _reporting:=""
var _point:=Vector3.INF
var _brace:=.0
var _warden:=.0
var _touch:=""
var _pursued_once:=false
var _applause:=.0
var _boss:=""
var _ear:=.0
var _far:=.0
var _period:=.0
var _drunk_time:=.0
var _wait:=.0
var _body_id:=""
var _current_hurt:=""
var _speed_before:=.0
var _case_start:=.0
var _hold:=.0
var _glance:=.0


func _init(owner) -> void:
	game=owner


func reset() -> void:
	state=null
	_dismiss()
	last={}
	_pursued_once=false
	_clock=.0
	_wait=.0
	_touch=""
	_drunk_time=.0
	alert=.0
	_next=.0
	_speed_before=.0
	_clip=""
	_case_start=.0


func _dismiss() -> void:
	if is_instance_valid(_visitor):
		_visitor.hide()
		_visitor.queue_free()
	_visitor=null
	_touch=""
	breath=.0
	aid=.0
	bribing=.0
	_asked=""
	_turned_down=""
	_answer=""
	_feedback=.0
	if is_instance_valid(game.player) and is_instance_valid(game.player.visual):
		game.player.visual.set_meta("load_lower",.0)
	_point=Vector3.INF
	stopped=.0
	_glance=.0
	_ear=.0
	_far=.0
	_hold=.0
	_body_id=""
	_current_hurt=""
	_warden=.0
	_want=.0
	_brace=.0
	if is_instance_valid(game.car):
		game.car.service_brake=false


func _bind() -> void:
	if not state or not is_same(state.rep,game.infamy):
		reset()
		state=Court.new(game.infamy)
		var row:=state.active()
		if not row.is_empty():
			if row.has("at") and row.at.size()==3:
				_point=Vector3(row.at[0],row.at[1],row.at[2])
			if not row.get("victims",[]).is_empty():
				_current_hurt=row.victims.back()
			_clock=float(row.get("time",.0))
			_brace=1.5


func live() -> bool:
	return state!=null and state.phase() in ["scene","pursuit","court","zone"]


func approach() -> bool:
	return live() and state.phase()=="scene"


func clear() -> bool:
	if not game.friday.room.is_empty() or game.visit_was_inside or game.street_games.active():
		return false
	var w=game.friday.region
	return not game.friday.conflict.active() and not (w and (w.in_transit() or w.rotor.riding() or w.freight.riding() or w.lost.inspecting_yard))


func prepare() -> void:
	var auto=game.car
	auto.collision_mask=auto.OBSTACLES
	if not game.friday.active:
		return
	if game.driving:
		auto.collision_mask|=8
		_speed_before=absf(auto.speed)


func _drink() -> float:
	return clampf(float(game.friday.hygiene.body.intoxication)/100.,.0,1.)


func _collect_contacts() -> void:
	var street=game.friday.street_people
	var auto=game.car
	if not is_instance_valid(street) or not street.reactions or auto.street_hits.is_empty():
		return
	var heard:=false
	for id:String in auto.street_hits:
		var hit:Dictionary=auto.street_hits[id]
		if not street.reactions.car_contact(id,auto,hit):
			continue
		var where:Vector3=hit.person.global_position
		var witnesses:Array=street.react("crash",where,{"owner":id,"velocity":hit.velocity,"loudness":1.19})
		var contact:=state.hit(id,hit.speed,witnesses,game.motor_pool.active_id(game),where,_drink())
		if contact.is_empty():
			continue
		heard=true
		if int(state.active().strikes)==1:
			_clock=.0
			_case_start=.0
		_ear=1.79
		_current_hurt=id
		_point=where
		_glance=1.78
		_brace=.31
		aid=.0
		_hold=.0
		_warden=.0
		var jolt:=smoothstep(1.6,11.,float(hit.speed))
		game.fx.impact(where+Vector3.UP*.64,.48+1.47*jolt,false,hit.velocity)
		game._rumble(.16+.24*jolt,.09+.11*jolt)
		game.sound.cue("bonk",-20.+7.*jolt)
		alert=.43
		game.sound.dialogue("file_repeat" if int(state.active().strikes)>1 else "file_brake",hit.person,"alarm")
		if float(hit.speed)>=5.5:
			game.motor_pool.impact(game,minf(4.1,.22*float(hit.speed)))
		last={"victim":id,"speed":float(hit.speed),"seen":witnesses,"claim":contact.claim}
	auto.street_hits.clear()
	if heard:
		game._save()


func _intercept(dt:float) -> void:
	if not game.driving or not clear() or _drink()<.22:
		_drunk_time=maxf(.0,_drunk_time-dt*3.)
		return
	if absf(game.car.speed)>3.5:
		_drunk_time+=dt
	if _drunk_time<5.95:
		return
	if state.stop_drunk(game.motor_pool.active_id(game),game.car.global_position):
		_clock=.0
		_point=game.car.global_position
		_drunk_time=.0
		game._rumble(.124,.14)
		game.sound.cue("patrol",-19.)
		game.keys._say("officer_lavrin","К обочине!","file_inspect")
		game._save()


func _attend() -> void:
	if is_instance_valid(_visitor) or _wait>.0:
		return
	var center:Vector3=game.player.position
	var is_check:bool=state.active().reason in ["inspect","receiver"]
	if not is_check and not state.active().get("assisted",false):
		return
	var direction:Vector3=game.car.global_basis.x if game.driving else game.player.global_basis.x
	if state.active().reason=="receiver":
		direction=-game.player.visual.global_basis.z.rotated(Vector3.UP,.54)
	var loc:=Vector3.INF
	var space:PhysicsDirectSpaceState3D=game.player.get_world_3d().direct_space_state
	var shape:=CapsuleShape3D.new()
	shape.height=1.77
	shape.radius=.36
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=shape
	query.collision_mask=1|2|4|8
	var dest:Vector3=_point if not is_check else center
	for i:int in 10:
		var candidate:=dest+direction.rotated(Vector3.UP,float(i)*1.74)*(1.82 if is_check else 1.03)
		var floor_hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(candidate+Vector3.UP*.71,candidate-Vector3.UP*.94,1))
		if floor_hit.is_empty() or floor_hit.normal.y<.82:
			continue
		candidate=floor_hit.position+Vector3.UP*.03
		query.transform=Transform3D(Basis.IDENTITY,candidate+Vector3.UP*.95)
		if space.intersect_shape(query,1).is_empty() and Reach.clear(game.player.get_world_3d(),candidate,dest):
			loc=candidate
			break
	if not loc.is_finite():
		_wait=.63
		return
	_visitor=People.new()
	game.add_child(_visitor)
	_visitor.setup("officer" if is_check else "zhenya")
	_visitor.personality("lavrin" if is_check else "brod/medic",41)
	_visitor.batch_street_rig({"coat":Color("#285276") if is_check else Color("#eff5e9"),"hair":Color("#704b2d"),"jeans":Color("#254159"),"uniform":true})
	_visitor.global_position=loc
	_visitor.set_person_solid(false)
	_visitor.hold("receipt" if is_check else "phone")
	_visitor.gesture("wave" if is_check else "nod")
	_visitor.rotation.y=atan2(loc.x-dest.x,loc.z-dest.z)
	_visitor.pose(.0,false,.016)


func input(event:InputEvent) -> bool:
	if not live() or game.mode!="play":
		return false
	if event.is_action_pressed("pause"):
		return false
	if event.is_action_pressed("transport") or event.is_action_pressed("book"):
		return true
	if event.is_action_pressed("act"):
		_hold=maxf(.18,_hold)
		return true
	if state.active().get("reason","")=="receiver" and (event.is_action_pressed("porch") or event.is_action_pressed("pay_now")):
		return true
	if state.active().reason=="inspect" and event.is_action_pressed("provoke"):
		return true
	if event is InputEventMouseMotion or event is InputEventJoypadMotion or event is InputEventScreenDrag:
		return false
	for blocked:String in ["city_link","races","journal","phone","world_map","pockets","album","photo","provoke","stage_pop","stage_bar","scooter"]:
		if event.is_action_pressed(blocked):
			return true
	if event is InputEventKey and event.physical_keycode in [KEY_L,KEY_U]:
		return true
	return false


func _collector(id:String) -> Node3D:
	var walkers=game.friday.street_people
	if is_instance_valid(walkers) and walkers.actors.has(id):
		var who=walkers.actors[id].actor
		if is_instance_valid(who) and who.is_visible_in_tree() and who.global_position.distance_to(game.player.global_position)<7.:
			if is_instance_valid(_visitor):
				_visitor.hide()
				_visitor.queue_free()
				_visitor=null
			return who
	# The street roster may still be streaming when this stop was loaded.
	# Reconstruct an inspector on clear ground only for that active stop.
	if state!=null and state.active().get("reason","")=="receiver" and state.phase()=="scene":
		_attend()
	if is_instance_valid(_visitor):
		return _visitor
	return null


func _present(id:String,kind:String) -> void:
	var officer:=_collector(id)
	if not is_instance_valid(officer):
		return
	var until:=float(game.friday.absolute_minute)+1.35
	officer.set_meta("look_until",until)
	officer.call("speaking",2.32,"easy")
	officer.call("gesture","receive")
	if kind!="":
		officer.call("hold",kind)
		officer.set_meta("evidence",kind)


func _offer(c:Dictionary,kind:String) -> void:
	var door=game.porch.account
	var label:String=c.officer
	var prop:String=door.prop()
	var result:=state.offer(door,kind)
	bribing=.0
	_touch=""
	_asked=""
	game.player.visual.set_meta("load_lower",.0)
	if result.is_empty():
		return
	if not result.ok:
		_turned_down=kind
		_feedback=2.25
		_answer={"empty":"Не хватает денег","proud":"Деньги не берёт","nodish":"Телевизор не нужен"}[result.reason]
		if result.get("first",false):
			_clock=maxf(.0,_clock-1.56)
			c.time=_clock
		var officer:=_collector(label)
		if is_instance_valid(officer):
			officer.call("gesture","point")
			officer.call("speaking",1.97,"angry")
		game.sound.cue("latch",-19.)
		game.keys._say(label,_answer,"ward_"+str(result.reason))
		game._save()
		return
	last=state.data.log[0].duplicate(true)
	var accepted:=kind=="tv"
	if accepted:
		game.money_gesture_left=.0
		game._update_props()
		game.sound.cue("latch",-13.)
	_present(label,prop if accepted else "cash")
	game._rumble(.11,.07)
	game.keys._say(label,"Сегодня финал. Давай сюда!" if accepted else "Ни тебя, ни телевизора не видел.","ward_"+str(result.reason))
	game.hud.message("В дежурке теперь есть телевизор" if accepted else "Конверт  ·  −%d ₽"%result.amount)
	_dismiss()
	game._save()


func _approach_officer(c:Dictionary,dt:float) -> void:
	var who:=_collector(c.officer)
	if who==null:
		return
	var pos:Vector3=game.player.global_position
	var from:Vector3=who.global_position
	var vector:=pos-from
	var distance:=vector.length()
	if who==_visitor:
		who.rotation.y=rotate_toward(who.rotation.y,atan2(-vector.x,-vector.z),dt*3.35)
		who.call("pose",1.84 if distance>1.53 else .0,false,dt)
	who.set_meta("look_until",float(game.friday.absolute_minute)+1.2)
	if distance<1.53 or distance>5.75 or absf(from.y-pos.y)>.5:
		return
	var next:=from.move_toward(pos,dt*1.97)
	var check:=PhysicsRayQueryParameters3D.create(next+Vector3.UP*.32,next-Vector3.UP*.36,1)
	var ground:Dictionary=game.get_world_3d().direct_space_state.intersect_ray(check)
	if ground.is_empty() or ground.normal.y<.74 or absf(ground.position.y-from.y)>.17:
		return
	next.y=float(ground.position.y)+.012
	who.call("step_on_foot",next,dt*2.16)
	var moved:=from.distance_to(who.global_position)
	if moved>.001:
		who.set_meta("check_speed",moved/maxf(.001,dt))


func _property(c:Dictionary,dt:float) -> void:
	_clock+=dt
	c.time=_clock
	_feedback=maxf(.0,_feedback-dt)
	_hold=maxf(.0,_hold-dt)
	_approach_officer(c,dt)
	if _brace>.0:
		return
	var tv=game.porch
	var pos:Vector3=game.player.position
	var dist:=pos.distance_to(_point)
	stopped=stopped+dt if dist<=6.3 else .0
	var give:=Input.is_action_pressed("act") or _hold>.0 or _touch=="help"
	var envelope:=Input.is_action_pressed("provoke") or _touch=="deal"
	var item_offer:=Input.is_action_pressed("stage_pop") or _touch=="item" or (not Input.get_connected_joypads().is_empty() and Input.is_action_pressed("phone"))
	var request:="tv" if item_offer else ("cash" if envelope else "")
	if not _turned_down.is_empty() and request!=_turned_down:
		_turned_down=""
	if give or dist>6.3 or request==_turned_down:
		request=""
	if _asked!=request:
		bribing=.0
		_asked=request
	if request!="" and tv._bind() and tv.carried():
		aid=.0
		bribing=minf(1.,bribing+dt/1.12)
		if bribing>=1.:
			_offer(c,request)
			return
	elif dist<=6.3 and give:
		aid=minf(1.,aid+dt/.94)
	else:
		aid=maxf(.0,aid-dt*1.42)
	var lean:float=maxf(aid,bribing*(.76 if request=="tv" else .22))
	game.player.visual.set_meta("load_lower",smoothstep(.18,.94,lean))
	if aid<1. and _clock<SECONDS and dist<9.:
		return
	var surrender:=aid>=1.
	if tv._bind() and tv.carried():
		var item:Dictionary=tv.account.held()
		if item.owner==c.owner:
			var prop:String=tv.account.prop()
			tv.account.back(item.building)
			game._update_props()
			game.sound.cue("latch",-12.)
			if not surrender:
				game.infamy.act("screen/patrol/"+str(c.owner),"resist",c.officer,"Ушёл от патруля с чужим телевизором.",[],0,"yard")
			else:
				_present(c.officer,prop)
	game.player.visual.set_meta("load_lower",.0)
	game._rumble(.12,.11)
	_convict(surrender)


func _at_scene(dt:float) -> void:
	var c:=state.active()
	if c.reason=="receiver":
		_property(c,dt)
		return
	var inspection:bool=c.reason=="inspect"
	_clock+=dt
	c.time=_clock
	_hold=maxf(.0,_hold-dt)
	_ear-=dt
	_glance=maxf(.0,_glance-dt)
	var speed:=absf(game.car.speed) if game.driving else .0
	var pos:Vector3=game.player.global_position
	var distance:float=pos.distance_to(_point)
	if not inspection and not c.assisted and _ear<=.0 and _ear+dt>.0:
		var clip:="file_licence" if not c.seen.is_empty() else "file_suspect"
		game.sound.dialogue(clip,null)
	var still:bool=speed<1.55 and (distance<9.3 or inspection)
	if still:
		stopped+=dt
	else:
		stopped=.0
	if still and stopped>.15:
		_attend()
	if is_instance_valid(_visitor):
		var aim:Vector3=_visitor.global_position-(pos if inspection else _point)
		_visitor.rotation.y=lerp_angle(_visitor.rotation.y,atan2(aim.x,aim.z),1.-exp(-7.*dt))
		_visitor.pose(.0,false,dt)
		if speed>1.85:
			_visitor.hide()
			_visitor.queue_free()
			_visitor=null
	if _brace>.0:
		return
	var responding:=Input.is_action_pressed("act") or _hold>.0 or _touch=="help"
	var bribed:=Input.is_action_pressed("provoke") or _touch=="deal"
	if inspection and still and bribed:
		bribing=minf(1.,bribing+dt/1.23)
		if bribing>=1.:
			var sum:=state.tamper()
			bribing=.0
			if sum>0:
				game._rumble(.17,.08)
				game.sound.cue("pay",-13.)
				game.keys._say("officer_lavrin","Без чека    −%d ₽"%sum,"file_wink")
				game._save()
				_dismiss()
				return
			else:
				game.hud.message("В конверте не хватает денег")
				_touch=""
	else:
		bribing=maxf(.0,bribing-dt*1.77)
	if still and responding and not c.assisted:
		aid=minf(1.,aid+dt/1.06)
		if aid>=1.:
			aid=.0
			if inspection:
				_convict(true)
				return
			if state.help():
				game.sound.cue("belt",-18.)
				game.sound.dialogue("file_help",null)
				_clock=maxf(_clock,SECONDS-3.63)
				game._save()
	else:
		aid=maxf(.0,aid-dt*1.4)
	if c.assisted and still:
		_attend()
	if still and _clock>SECONDS:
		_convict(true)
		return
	if not still and _clock>3.5 and (distance>16. or _clock>=SECONDS):
		if game.driving:
			_pursue()
		else:
			_convict(false)


# Frame the response from the same side of the street as the driver.
# Only the aim moves. The eye still goes through the normal volume sweep.
func glance(aim:Vector3) -> Vector3:
	if not approach() or _glance<=0. or not _point.is_finite() or game.hud.reduced or not game.driving or absf(game.car.speed)>3.3:
		return aim
	var focus:Vector3=_point
	var life=game.friday.street_people
	if is_instance_valid(life) and life.actors.has(_current_hurt):
		var person=life.actors[_current_hurt].actor
		if is_instance_valid(person):
			focus=person.global_position
	if not focus.is_finite() or focus.distance_squared_to(aim)>49.:
		return aim
	var amount:=smoothstep(.0,.30,1.78-_glance)*smoothstep(.0,.64,_glance)
	return aim+(focus+Vector3.UP*.62-aim).limit_length(2.76)*amount*.52


func _pursue() -> void:
	if state.phase()!="pursuit" and not state.warrant():
		return
	var row:=state.active()
	_dismiss()
	game.car.speed=.0
	game.car.velocity=Vector3.ZERO
	game._save()
	var machine:String=game.motor_pool.active_id(game)
	var worked:bool=game.episodes.open("pursuit",_after_pursuit,{"car":machine,"reason":"traffic","hard":false,"boost":game.downhill.grade()})
	if not worked:
		_convict(false)
	else:
		_pursued_once=true


func _after_pursuit(result:Dictionary) -> void:
	game._close()
	game.reset_camera=true
	if result.get("won",false):
		state.escaped()
		game.keys._say("inspector","Дело открыто. Розыск не снят.","file_slip")
		if int(result.get("hits",0))>0:
			game.motor_pool.impact(game,minf(6.,.78*int(result.hits)))
		game._save()
		return
	_convict(false)


func _convict(surrender:bool) -> void:
	last=state.sentence(surrender)
	if last.is_empty():
		return
	_clock=.0
	_dismiss()
	game.player.stop()
	game.car.speed=.0
	game.car.velocity=Vector3.ZERO
	game.car.service_brake=true
	game.sound.cue("task",-17.)
	if last.reason=="receiver":
		game.sound.dialogue("ward_return" if surrender else "ward_away",null)
	else:
		game.sound.dialogue("file_jury",null)
	game._save()


func _judgment(dt:float) -> void:
	var c:=state.active()
	_clock+=dt
	game.car.service_brake=true
	if _clock<3.67:
		return
	if int(c.sentence)==0:
		var fine:=int(c.fine)
		state.close("Штраф")
		_dismiss()
		game.hud.message("Штраф  %d ₽"%fine+("  ·  сутки условно" if c.has("probation") else ""))
		game._save()
	else:
		if not state.custody():
			return
		game._save()
		_inside()


func _inside() -> void:
	if state.phase()!="zone" or game.episodes.active() or game.mode!="play":
		return
	var c:=state.active()
	var crew:Array=game.infamy.claims().keys()
	var options:={"reason":"bus" if c.reason=="bus" else "traffic","minutes":c.sentence,"witnesses":c.seen,"crew":crew,"hard":false,"easy":false}
	if game.episodes.open("zone",_back,options):
		return
	# A save must have an exit even in a build without the detention yard.
	_back({"outcome":"served","credit":0,"respect":0})


func _back(result:Dictionary) -> void:
	if not state or state.phase()!="zone":
		return
	if result.get("outcome","left")=="left":
		game._save()
		game._show_title()
		return
	var end:=state.release(result)
	_dismiss()
	game._close()
	if not end.is_empty():
		var story=game.friday
		# Spending one's shift in detention has concrete consequences.
		if story.campaign.progress.intro=="active" and story.campaign.progress.employed:
			story.campaign.apply("leave_job","walkout")
			story.campaign.record_distrust("ambulance_chief","Пропустил смену из-за суда.",str(end.key))
			story._promises().boss="court"
			if not story.campaign.intro_requirements().obligation:
				story._charge_shift_fuel()
		story.absolute_minute+=float(end.served)
		game.minutes=fposmod(story.absolute_minute,1440.)
		story.hygiene.body.vital_minute=int(story.absolute_minute)
		story._step_clock()
		game.reset_camera=true
		game.hud.message("На свободе  ·  условно ещё %d ч"%ceili(float(end.probation)/60.))
	game._save()


func step(dt:float) -> void:
	if not game.friday.active or game.infamy==null:
		return
	_bind()
	var delta:=minf(.05,dt)
	_wait-=delta
	_brace-=delta
	alert=maxf(.0,alert-delta)
	if game.driving:
		_collect_contacts()
	if not live() and not clear():
		return
	match state.phase():
		"scene":
			_at_scene(delta)
		"wanted":
			if state.rep.now()>=int(state.active().after):
				if game.driving:
					_pursue()
				else:
					_convict(false)
		"pursuit":
			if not game.episodes.active():
				_pursue()
		"court":
			_judgment(delta)
		"zone":
			_inside()
		_:
			_intercept(delta)


func report() -> Dictionary:
	if state==null:
		return {}
	return {"active":state.active(),"step":state.phase(),"wanted":state.data.wanted,"prior":state.data.record,
		"filed":state.data.log.size(),"last":last,"help":aid,"deal":bribing,"clock":_clock,"stopped":stopped,"agent":is_instance_valid(_visitor)}

