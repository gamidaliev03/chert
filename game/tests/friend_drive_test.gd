extends "res://tests/serial_play_test.gd"
## Real suspension, door clearance in populated Brod, negative standing
## and a full JSON round trip for the borrowed cars.
const Catalog:=preload("res://vehicles/friends/catalog.gd")
const Infamy:=preload("res://sim/infamy.gd")

func _finish_seat(taking:bool,id:String) -> void:
	_check(game.mode=="seat_change", "Door opens "+id)
	for frame in 50:
		if game.mode!="seat_change":
			break
		game.keys.transition(1./60.)
		if frame==23:
			_check(game.keys.door!=null and absf(game.keys.door.rotation.y)>.93, "Door angle "+id)
	_check(game.driving==taking and game.player.visible!=taking and game.mode=="play", "Transition "+id)
	_check(is_instance_valid(game.keys.who)==taking,"Exactly one driver "+id)

func _run_episode() -> void:
	var record:Dictionary={}
	var initial:int=game.infamy.standing()
	var pool=game.motor_pool
	game._close()
	for id:String in Catalog.DRIVERS:
		var spec:Array=Catalog.DRIVERS[id]
		var auto=pool.vehicles[id]
		var start:Vector3=auto.position
		_check(start.is_equal_approx(spec[3]),id+" has its own space")
		world.regions.follow(start,true)
		await physics_frame
		var foot:Vector3=auto.safe_exit_point()
		_check(foot.is_finite(),"Door passable "+id)
		if not foot.is_finite():
			continue
		game.player.position=foot
		game.player.heading=auto.rotation.y
		game._refresh_context()
		_check(pool.nearest(game)==auto and pool.enterable(game,auto),"F seat "+id+" "+game.context)
		game._enter_car()
		_finish_seat(true,id)
		if game.car!=auto or not game.driving:
			break
		_check(not game.infamy.car(id).missing,"Sitting is not driving away")
		_check(game.keys.who.visible and game.keys.who.position.y<.16,"Seat height "+id)
		var button:=InputEventAction.new()
		button.action="stage_pop"
		button.pressed=true
		_check(game.keys.input(button) and game.keys.horn>.0,"Horn sounds")
		Input.action_press("move_forward")
		for step in 215:
			auto.drive(1./60.)
			game.player.position=auto.position
			game.keys.update(1./60.)
			game._track_impact()
			if auto.position.distance_to(start)>23.6:
				break
		Input.action_release("move_forward")
		var travelled:float=auto.position.distance_to(start)
		print("route ",id," pos ",auto.position," yaw ",auto.rotation.y," contact ",auto.impact_point)
		_check(travelled>22.0 and game.infamy.car(id).missing,"Pull away "+id+" "+str(travelled))
		_check(game.infamy.standing()<initial and game.infamy.claims().has(spec[0]),"Claim "+id)
		initial=game.infamy.standing()
		game._save()
		if id=="cherry":
			game.saved=game.slot.load_latest()
			game._resume()
			game.keys.update(.018)
			world=story.region
			_check(game.driving and game.car==auto and game.keys.who.visible and game.keys.current==id,"Driver restored")
			_check(is_equal_approx(auto.position.distance_to(start),travelled),"Position restored")
			await physics_frame
		Input.action_press("jump")
		for step in 110:
			auto.drive(1./60.)
			game.player.position=auto.position
			game.keys.update(1./60.)
		Input.action_release("jump")
		_check(absf(auto.speed)<.78,"Stopped "+id)
		game._leave_car()
		_finish_seat(false,id)
		record[id]=auto.position
		print("%s %.1f m, owner %s, witnesses %d, standing %d"%[id,travelled,spec[0],game.infamy.book.acts.get("car/"+id,{}).get("seen",[]).size(),initial])
		await physics_frame
		if game.driving:
			break
	var book:Dictionary=game.infamy.book
	_check(Infamy.valid(book),"Valid record")
	_check(not Infamy.valid({"vehicles":{"cherry":{"missing":1.5}}}),"Ill-typed car")
	game._save()
	game.saved=game.slot.load_latest()
	game._resume()
	await physics_frame
	_check(not game.driving and game.player.visible,"Restored on foot")
	_check(game.infamy.standing()==initial,"Restored standing")
	for id:String in record:
		_check(pool.vehicles[id].position.distance_to(record[id])<.004,"Remember parked "+id)
	_check(record.size()==6,"Every friend drove")

