extends "res://tests/street_reactions_test.gd"

const Court:=preload("res://sim/court.gd")
const Vice:=preload("res://sim/infamy.gd")


func _run() -> void:
	game=Main.instantiate()
	game.slot=MemorySlot.new()
	root.add_child(game)
	game.get_window().focus_exited.disconnect(game._focus_lost)
	game._begin(true)
	game.set_process(false)
	game.set_physics_process(false)
	story=game.friday
	street=story.street_people
	reactions=street.reactions
	await story._change_room("home",false)
	if game.mode=="modal":
		game._close()
	story.absolute_minute=680.
	story.intro_shown=true
	game.minutes=680.
	game.visit_was_inside=false
	game.traffic.set_physics_process(false)
	floor_body=_block(STAGE+Vector3.DOWN*.1,Vector3(50.,.20,71.))
	await _reset()
	game.player.heading=.0
	game.camera.global_position=STAGE+Vector3(2.,2.,4.)
	game.camera.look_at(STAGE+Vector3.UP)
	await _collision()
	await _assistance()
	await _check_stop()
	await _intercept()
	await _after_sentence()
	_unit_cases()
	game.sound.ambience(false)
	for audio:AudioStreamPlayer in game.sound.groups.values():
		audio.stop()
	game.queue_free()
	await process_frame
	await process_frame
	if failures==0:
		print("ДТП · удар, свидетель, анимация, помощь, погоня, штраф, приговор, память.")
	quit(int(failures>0))


func _tick_road() -> void:
	game.road.prepare()
	game.car.drive(DT)
	game.player.position=game.car.position
	game.road.step(DT)
	_frames(1)


func _collision() -> void:
	var pedestrian:=_walker(OWNER,Vector3(.08,.0,-3.42))
	var witness:=_walker(LISTENER,Vector3(-1.63,.0,-5.1),PI)
	game.driving=true
	game.player.hide()
	game.car.position=STAGE
	game.car.rotation=Vector3.ZERO
	game.car.reset_motion()
	game.car.speed=9.6
	await physics_frame
	var initial:int=game.infamy.liability()
	for tick in 44:
		_tick_road()
		await physics_frame
		if game.road.approach():
			break
	_check(game.road.approach(),"Vehicle sweep records a contact "+str(game.road.report()))
	if not game.road.approach():
		return
	var event:Dictionary=game.road.state.active()
	_check(event.victims==[OWNER] and event.severity==2,"Actual speed determines severity")
	_check(event.seen.has(LISTENER),"Witness at incident "+str(event.seen))
	_check(game.infamy.liability()>initial and game.infamy.standing()<0,"Claim and standing")
	_check(absf(game.car.speed)<1.,"Car yields, never passes through")
	var first:=pedestrian.position
	for step in 50:
		_tick_road()
		await physics_frame
	_check(pedestrian.position.distance_to(first)>.47,"Street response outside the course")
	_check(pedestrian._hips.position.y<.62 and pedestrian.get_meta("reacting","")=="car_bump","Lands on pavement")
	_check(witness.position.is_finite(),"Witness on ground")
	_check(game.slot.snapshot.dinner.infamy.story.court.current.victims[0]==OWNER,"Saved incident")
	print("Видел ",event.seen," · контакт ",game.road.last.speed," м/с · отскок ",pedestrian.position.distance_to(first))


func _assistance() -> void:
	if game.road.approach():
		Input.action_press("act")
		for i in 102:
			_tick_road()
		Input.action_release("act")
		_check(game.road.state.active().assisted,"Hold E calls for help")
		_check(is_instance_valid(game.road._visitor),"City medic arrives")
		for i in 530:
			_tick_road()
		var record:Dictionary=game.road.state.data
		_check(record.current.is_empty() and record.log.size()==1 and record.log[0].fine>0 and record.log[0].assisted,"Consequences, even after helping")
	_check(game.road.state.data.record==0,"First minor injury no custody after assistance")
	await physics_frame


func _check_stop() -> void:
	var law=game.road.state
	var before:int=game.infamy.ledger.balance("hero")
	_check(law.stop_drunk("sedan",game.car.position),"Inspector stops driver")
	for i in 24:
		_tick_road()
	Input.action_press("provoke")
	for i in 80:
		_tick_road()
	Input.action_release("provoke")
	_check(law.active().is_empty() and int(law.data.bribes)==1,"Envelope once")
	_check(game.infamy.ledger.balance("hero")==before-9700,"Envelope exact value")
	_check(not law.stop_drunk("sedan",game.car.position),"Inspection cooldown")
	await physics_frame


func _intercept() -> void:
	var law=game.road.state
	law.hit(HIDDEN,12.,[OWNER],"cherry",STAGE,.0)
	game.road._pursue()
	_check(game.episodes.active() and game.mode=="pursuit","Enters 3D pursuit")
	if game.mode!="pursuit":
		return
	game.episodes.step(.016)
	game.episodes.host._complete("lost")
	_check(law.phase()=="court" and int(law.active().sentence)>0 and law.data.record==1,"Capturing driver leads to verdict")
	_check(game.mode=="play" and game.get_viewport().get_camera_3d()==game.camera,"Control restored")
	await process_frame


func _after_sentence() -> void:
	var law=game.road.state
	var original:int=game.infamy.ledger.balance("hero")
	var before:=int(story.absolute_minute)
	var sentence:=int(law.active().get("sentence",0))
	var check:Dictionary=JSON.parse_string(JSON.stringify(game.dinner.state))
	_check(Court.new(Vice.new(check)).phase()=="court","Restore ruling across a reload")
	for _n in 246:
		game.road.step(DT)
		if not game.road.live() or game.episodes.active():
			break
	if game.episodes.active():
		_check(game.episodes.key=="zone","3D yard starts")
		game.episodes.stop()
		game.road._back({"outcome":"won","credit":0})
	_check(int(story.absolute_minute)==before+sentence and law.phase()=="","No frozen verdict")
	_check(not game.car.service_brake and int(law.data.record)==1,"Driver controls restored")
	_check(story.campaign.progress.intro=="passed","Court misses the shift, no campaign reset")
	game.road._back({"outcome":"won","credit":0})
	_check(before+sentence==int(story.absolute_minute) and game.infamy.ledger.balance("hero")==original,"Verdict cannot charge twice")
	await process_frame


func _unit_cases() -> void:
	var rep:=Vice.new({"minute":733})
	var law:=Court.new(rep)
	_check(law.hit(OWNER,1.,[],"taxi",STAGE,.0).is_empty(),"Resting bump")
	law.hit(OWNER,14.,[LISTENER],"taxi",STAGE,.0)
	_check(law.hit(OWNER,12.,[],"taxi",STAGE,.0).is_empty(),"One claim per person")
	law.warrant()
	law.escaped()
	var copy:=Court.new(Vice.new(JSON.parse_string(JSON.stringify(rep.state))))
	_check(copy.phase()=="wanted" and int(copy.data.record)==0,"Not acquitted after a chase")
	copy.warrant()
	copy.sentence(false)
	_check(copy.custody() and copy.phase()=="zone","Persistent sentence")
	var end:=copy.release({"credit":1440,"snitch":true,"respect":-16})
	_check(int(end.served)==1440 and end.snitch and copy.data.log[0].status=="Досрочно","Shorter sentence, longer memory")

