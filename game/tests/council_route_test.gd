extends "res://tests/serial_walk.gd"

# Run against Main with an in-memory slot. The chamber receives real input
# events, keeps its own HUD, and settles back onto the street that invited us.
# Include --fixed-fps 60 when doing the optional longer test with -- walk.
const Route := preload("res://core/council_route.gd")
const Chamber := preload("res://core/council/council.gd")
const Journal := Route.Journal
const Guide := preload("res://tests/council_test.gd")
const Devices := preload("res://tests/council_play_test.gd")
var route: Route
var bound := false
var checks := 0
var held := {}
var on_foot := "walk" in OS.get_cmdline_user_args()


func _check(ok: bool, where: String) -> void:
	checks += 1
	super._check(ok,where)


func _bind() -> void:
	# The test advances Main itself. A desktop window may briefly lose
	# focus to other local apps. Focus-loss behaviour is exercised in the
	# dedicated episode test, here it must not pause a scripted walk.
	var window: Window = game.get_window()
	if window.focus_exited.is_connected(game._focus_lost):
		window.focus_exited.disconnect(game._focus_lost)
	bound = game.get("council")!=null
	route = game.get("council") if bound else Route.new(game)
	if not game.episodes.scenes.has("council"):
		game.episodes.scenes.council = Chamber.new(game)


func _arrive(key: String) -> bool:
	var address := route._point(key)
	var yaw := float(Route.MEET[key].yaw)
	var at := address+Vector3.FORWARD.rotated(Vector3.UP,yaw)*1.577
	if on_foot:
		if not route._tracked() or route._selected()!=key:
			route.track(true,key)
		if not await _appointment(key):
			return false
		at = game.player.global_position
		address = route._point(key)
	else:
		game.player.global_position = at
		game.player.stop()
		world.regions.follow(at,true)
	await physics_frame
	await physics_frame
	for i in 32:
		world.mayor_street.update(.082)
		serial.update(.082)
		route.update(.082)
		if i>=8 and route.actors.has(key) and (route._speaker(key)!="olya" or float(route.actors[key].film)>.81):
			break
		if i%4==3 and i>=8:
			await process_frame
		await physics_frame
	var tag := Route.PREFIX+key
	var available := route.spot()
	if available!=tag:
		_check(false,"Missing "+tag+" instead "+available+" / "+game.panel+" / "+route._block()+" "+str(route.report()))
		return false
	var row: Dictionary = route.actors[key]
	var actor: Route.Citizen = row.actor
	var p := actor.global_position
	_check(row.who==Route.MEET[key].who or on_foot and row.who=="runner","Expected named speaker "+tag)
	_check(p.distance_to(address)<.41 and p.distance_to(at)<Route.RANGE,"No jitter "+tag)
	_check(Reach.clear(game.get_world_3d(),at,p),"Line of sight "+tag)
	_check(actor.collision_layer==8 and actor.is_visible_in_tree(),"A real person "+tag)
	_check(is_instance_valid(row.post),"Signpost grounded near "+tag)
	_check(route.prompt(tag).contains(route._name(key)),"Visible action "+tag)
	if row.who=="olya":
		_check(row.prop=="phone" and actor._prop.get_child_count()==1 and float(row.film)>.81,"Olya films at "+tag)
	if row.who=="valentina":
		_check(actor._umbrella.visible,"Umbrella in the yard")
	if row.who=="clerk":
		_check(is_instance_valid(row.file) and row.file.visible and actor.palm().distance_to(row.file.global_position)<.004,
			"City applications remain in the clerk's hand")
	if key=="race" and world.mayor.state.office_holder=="mayor_kunis":
		var old_mayor: Node3D = world.mayor_street.mayor_actor
		_check(is_instance_valid(old_mayor) and old_mayor.global_position.distance_to(p)>3.1,"Separate doors for two offices")
	if bound:
		game._refresh_context()
		_check(game.context==tag,"Street interaction "+tag+" / "+game.context)
		_check(story.prompt(game.context).contains(route._name(key)),"Main prompt "+tag)
	_sites[key] = p
	return true


func _appointment(key: String) -> bool:
	for i in 4:
		var hop := route._leg(key)
		if not hop.has("from"):
			return await _follow(key)
		if not await _follow("stop") or not await _ride(hop):
			return false
	_check(false,"Route never reached the destination")
	return false


func _follow(key: String) -> bool:
	game._refresh_context()
	var reached := false
	var still := 0
	var last: Vector3 = game.player.position
	for motion: String in MOTION:
		Input.action_press(motion)
	for i in 4600:
		await physics_frame
		frames += 1
		if frames%3==1:
			story.advance(STEP*3.)
		game._update_marker()
		game._physics_process(STEP)
		if key=="stop":
			var hop := route._leg(route._selected())
			reached = game.context=="stop" and world.location==hop.get("from","")
		else:
			reached = game.context==Route.PREFIX+key
		if reached or game.mode!="play":
			break
		if i%60==59:
			var pos: Vector3 = game.player.position
			still = still+1 if last.distance_squared_to(pos)<.45 else 0
			if still>=4:
				break
			last = pos
	for motion: String in MOTION:
		Input.action_release(motion)
	if not reached:
		for i in game.player.get_slide_collision_count():
			var hit: KinematicCollision3D = game.player.get_slide_collision(i)
			print(hit.get_collider().get_path()," at ",hit.get_position()," normal ",hit.get_normal())
		_check(false,"%s · %s · %s · %s · %s · %s"%[key,game.player.position,game.focus_guide,
			game.context,game.panel,route._block()])
	else:
		print("Arrival ",key," ",game.player.position," frame ",frames)
	return reached


func _press_key(scene: Chamber, key: Key, on: bool) -> void:
	if held.get(key,false)!=on:
		Devices.send_key(scene,key,on)
		held[key] = on


func _drive(scene: Chamber, private: bool, outcome: String) -> void:
	if scene.run.state=="opening" and scene.run.phase>.51:
		Devices.send_key(scene,KEY_ENTER)
		Devices.send_key(scene,KEY_ENTER,false)
	if scene.run.state=="down":
		scene._option(1)
		return
	if scene.run.state!="live":
		return
	if outcome=="lost":
		_press_key(scene,KEY_A,true)
		return
	var action := Guide.controls(scene.run,private)
	if scene.run.key=="race" and scene.run.act.age<.273:
		action[1] = false
	var v: Vector2 = action[0]
	_press_key(scene,KEY_A,v.x<-.213)
	_press_key(scene,KEY_D,v.x>.213)
	_press_key(scene,KEY_W,v.y<-.213)
	_press_key(scene,KEY_S,v.y>.213)
	_press_key(scene,KEY_SPACE,action[1])
	_press_key(scene,KEY_SHIFT,action[2])


func _start(key: String) -> bool:
	if bound:
		game._refresh_context()
		if game.context!=Route.PREFIX+key:
			return false
		var activate := InputEventAction.new()
		activate.action = "act"
		activate.pressed = true
		game._unhandled_input(activate)
	else:
		route.interact(Route.PREFIX+key)
	return game.mode=="council" and game.episodes.key=="council"


func _receipt(key: String, private: bool, outcome := "won") -> bool:
	var old_time: float = story.absolute_minute
	var pos: Vector3 = game.player.position
	var wallet: int = game.infamy.ledger.balance("hero")
	var stamp: int = game.slot.revision
	var prior := route.bulletin()
	var old: Dictionary = route._record().duplicate(true)
	if not _start(key):
		_check(false,"Entry failed "+key+" active "+game.mode+" · "+route._block())
		return false
	var scene: Chamber = game.episodes.host
	_check(scene.run.key==key,"Intended episode "+key)
	_check(route.spot().is_empty(),"No second start "+key)
	var token := route._token
	held.clear()
	if outcome=="left":
		game.episodes.focus_lost()
		scene._option(2)
	else:
		for i in 3260:
			if not scene.active():
				break
			_drive(scene,private,outcome)
			game.episodes.step(1./27.)
			if i%161==0:
				await process_frame
	if scene.active():
		_check(false,"Didn't finish "+key)
		game.episodes.stop()
		return false
	var receipt: Dictionary = game.episodes.last
	var succeeded: bool = receipt.key==key and receipt.outcome==outcome
	_check(succeeded,"Expected "+outcome+", got "+str(receipt.outcome)+" in "+key)
	_check(game.mode=="play" and game.panel=="" and not game.episodes.active(),"Street resumed "+key)
	_check(game.player.position.distance_to(pos)<.01,"No teleport "+key)
	_check(story.absolute_minute==old_time+receipt.minutes,"Only actual time "+key)
	_check(is_equal_approx(game.minutes,fposmod(story.absolute_minute,1440.)),"World clock "+key)
	_check(game.infamy.now()==int(story.absolute_minute),"Ledger clock "+key)
	_check(game.infamy.ledger.balance("hero")==wallet+receipt.cash,"Single credit "+key)
	_check(game.slot.revision>stamp,"A save was written after "+outcome+" "+key)
	var checkpoint: Dictionary = game.slot.load_latest()
	var loaded := Journal.Rep.new(checkpoint.dinner)
	_check(Journal.Rep.valid(loaded.book) and loaded.ledger.balance("hero")==wallet+receipt.cash,"Round trip "+key)
	_check(loaded.book.story.council==JSON.parse_string(JSON.stringify(route._record())),"Same receipt on disk "+key)
	if outcome=="left":
		_check(old==route._record() and prior==route.bulletin(),"Walking away leaves the books untouched")
	else:
		var item := route.bulletin()
		_check(item.chapter==key and item.reporter=="olya" and "hero" in item.subjects,"Local news "+key)
		_check(item.place==Journal.BRIEF[key][1] and item.minute==game.infamy.now(),"Time and address "+key)
		_check(not item.text.is_empty() and not item.shot.is_empty(),"Report and photo description "+key)
		if outcome=="won" and key=="flash":
			_check(item.subjects.has("smetanin")!=private,"Photo matches eyes on scene")
			for id: String in receipt.exposed:
				_check(id in item.subjects,"Person in the paper "+id)
		if outcome=="won" and key=="square":
			_check(receipt.rounds==3 and route.marker().is_empty(),"Three waves then free play")
	var revision: int = game.slot.revision
	route._settle(receipt,token)
	_check(game.slot.revision==revision and story.absolute_minute==old_time+receipt.minutes,"No stale callback "+key)
	print("Council street ",key," · ",outcome," · ",receipt.minutes," min · ",receipt.cash," ₽ · ",receipt.ending)
	await process_frame
	return succeeded


func _guards() -> void:
	var id := route.spot()
	_check(id==Route.PREFIX+"chair","First appointment")
	_check(not route.interact("building") and not route.interact(Route.PREFIX+"square"),"No shortcut")
	game.porch._bind()
	var items: Dictionary = game.porch.account.file.items
	var set_at := {"place":"hands","model":1,"condition":64}
	items.tv = set_at.duplicate()
	_check(route.spot()=="" and not route.interact(id) and items.tv==set_at,"Cannot shed a television")
	items.erase("tv")
	game.patrol.chase = "fixture"
	_check(route.spot()=="" and not route.interact(id) and game.patrol.chase=="fixture","Cannot dismiss collectors")
	game.patrol.chase = ""
	game.road._bind()
	var old: Dictionary = game.road.state.active()
	game.road.state.data.current = {"phase":"pursuit"}
	_check(route.spot()=="" and not route.interact(id) and game.road.live(),"Cannot evade a patrol by opening a stage")
	game.road.state.data.current = old
	world.pursuit.cast["fixture"] = game.player
	world.pursuit.tracks["fixture"] = {"mode":"pursue"}
	_check(route.spot()=="" and not route.interact(id) and world.pursuit.tracks.fixture.mode=="pursue",
		"Visible pursuit by a personally wronged neighbour continues")
	world.pursuit.cast.erase("fixture")
	world.pursuit.tracks.erase("fixture")
	game.driving = true
	_check(route.spot()=="" and not route.interact(id),"Not while driving")
	game.driving = false
	var old_phase: String = serial.rules.data.phase
	serial.rules.data.phase = "deliver"
	_check(route.spot()=="" and not route.interact(id) and serial.prop()=="parcel","Protect an existing parcel")
	serial.rules.data.phase = old_phase
	var anchor: Vector3 = game.player.global_position
	game.player.global_position += Vector3.RIGHT*5.
	_check(route.spot()=="" and not route.interact(id),"Old prompt cannot launch by distance")
	game.player.global_position = anchor
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var barrier := BoxShape3D.new()
	barrier.size = Vector3(.12,3.,.12)
	shape.shape = barrier
	wall.add_child(shape)
	world.add_child(wall)
	wall.global_position = anchor.lerp(route._point("chair"),.5)+Vector3.UP*1.21
	await physics_frame
	_check(route.spot()=="" and not route.interact(id),"Cannot accept an invitation through a wall")
	wall.queue_free()
	await physics_frame
	await physics_frame
	_check(route.spot()==id,"Meeting restored after an obstruction")


func _reload() -> void:
	var old := route._record().duplicate(true)
	var cash: int = game.infamy.ledger.balance("hero")
	var time: float = story.absolute_minute
	var spot: Vector3 = game.player.global_position
	route.stop()
	game.saved = game.slot.load_latest()
	game._resume()
	story = game.friday
	world = story.region
	serial = world.serial
	_bind()
	await physics_frame
	await physics_frame
	route.update(.1)
	_check(game.mode=="play" and game.infamy.ledger.balance("hero")==cash,"Wallet survived resume")
	_check(absf(story.absolute_minute-time)<.01 and game.player.global_position.distance_to(spot)<.01,
		"Time and original position survived resume")
	_check(route._record()==JSON.parse_string(JSON.stringify(old)),"Complete town memory after resume")


func _reception() -> void:
	route.update(.44)
	await physics_frame
	var colony := route.visitors
	if not colony.has_all(["shift","square"]):
		_check(false,"Both waiting residents are present "+str(route.report().visitors))
		return
	var civic: Dictionary = colony.shift.info
	var public: Dictionary = colony.square.info
	var promised: Array = serial._scene().get("people",[])
	_check(not civic.id in promised and not public.id in promised,"Nobody is due at two addresses")
	_check(civic.id in ["valentina","driver_kostya","ambulance_chief"] and civic.claim,
		"One of the three actual denied services came")
	_check(civic.id!=public.id and int(public.amount)>0,"An independent petitioner is owed money")
	var voters := Journal.Voters.new(Journal._snapshot(game.infamy),story.population)
	var day: int = game.infamy.state.day
	var tomorrow := route._podium(voters,day+1,civic.id)
	_check(voters.charges.has(public.id) and voters.charges.has(tomorrow.id) and tomorrow.id!=public.id,
		"Real neighbours rotate at the microphone")
	for visitor: Dictionary in colony.values():
		var board: Node3D = visitor.board
		var owner: Route.Citizen = visitor.actor
		_check(is_instance_valid(board) and board.is_visible_in_tree(),"An identifiable demand")
		for frame in 12:
			route.update(.029)
			var grasp := board.to_global(Vector3.FORWARD*.05)
			_check(grasp.distance_to(owner.palm())<.007,"Live contact with the placard")
	if on_foot:
		return
	var original: Vector3 = game.player.global_position
	var place: Vector3 = colony.square.actor.global_position
	var here := place+Vector3.RIGHT*1.34
	game.player.global_position = here
	route.update(.12)
	var contact := Route.VISIT+"square"
	_check(route.spot()==contact and route.prompt(contact).contains(public.name),"Personal invitation")
	var due := 0
	for tab: Dictionary in story.phone.registry():
		if tab.creditor==public.id and int(tab.amount)>0 and tab.kind=="contract":
			due = int(tab.amount)
			break
	var cash: int = game.infamy.ledger.balance("hero")
	_check(route.interact(contact) and game.panel=="debt","Ready to pay through the regular phone")
	if game.panel=="debt":
		_check(game.infamy.ledger.balance("hero")==cash,"A conversation cannot move money")
		_press(0)
		_check(due>0 and game.infamy.ledger.balance("hero")==cash-due,"Single repayment")
		game._close()
		game.player.global_position = original
		route.update(.42)
		await physics_frame
		route.update(.42)
		var next: Dictionary = route.report().visitors.get("square",{})
		_check(not next.is_empty() and (str(next.id)!=str(public.id) or int(next.amount)<int(public.amount)),
			"Latest payment changes the line")
	else:
		game.player.global_position = original


func _run_episode() -> void:
	_bind()
	game._close()
	if on_foot:
		if not bound:
			_check(false,"The walking test requires street integration")
			return
		var home: Vector3 = story.rooms.door("home")+Vector3(2.7,.04,1.55)
		game.player.global_position = home
		game.player.stop()
		world.regions.follow(home,true)
		await physics_frame
		await physics_frame
	var pos: Vector3 = game.player.global_position
	_check(not route.phone_rows().is_empty() and route.bulletin().is_empty(),"Phone without fake news")
	_check(route.marker().is_empty() and route.objective()=="","Opening mission has priority")
	_check(route.chapter_label().is_empty() and route.chapter_fraction()<.0,"No HUD takeover without a route")
	route.journal()
	_check(game.mode=="modal" and game.panel=="council_book","Phone page")
	_press(0)
	_check(route.report().key=="chair" and route.report().tracked,"Manual map route")
	_check(route.chapter_label().contains("1/6") and route.chapter_fraction()>.0 and not route.chapter_status().is_empty(),
		"Chapter and status follow the city appointment")
	_check(game.player.position==pos and not game.episodes.active(),"Journal does not teleport or start a stage")
	route.track(true,"square")
	_check(route.report().key=="chair","No later waypoint")
	if not await _arrive("chair"):
		return
	await _guards()
	if not await _receipt("chair",false,"left"):
		return
	for key: String in Journal.STEPS:
		if not await _arrive(key):
			return
		if key=="square":
			if not await _receipt(key,true,"lost"):
				return
			_check(route.report().ending=="recall" and route.report().key=="square","Re-entry after recall")
			if not await _arrive(key):
				return
		if not await _receipt(key,true):
			return
		if key=="flash":
			_check(route.travel_goal("brod_station")=="bereg_station","Real destination in Kunis")
			_check(route.marker().get("from","")=="brod_station","Bus terminal hint")
			await _reload()
		if key=="race":
			_check(route.travel_goal("bereg_station")=="brod_station","Return service")
	_check(route.report().completed and not route.report().tracked,"Free play begins after the hearing")
	_check(route.chapter_label().is_empty(),"Old HUD resumes after the last chapter")
	_check(route._record().news.size()==7,"Separate editorial reports for dismissal and election")
	route.journal()
	route._dispatch(6)
	_check(game.panel=="council_news","Paper opens")
	route._verdict()
	_check(game.panel=="council_verdict","Verdict explains remaining conditions")
	game._close()
	await _reload()
	if not await _arrive("shift"):
		return
	_check(route.actors.has_all(["shift","square"]),"Both booths open in free play")
	await _reception()
	var balance: int = game.infamy.ledger.balance("hero")
	var city: int = game.infamy.ledger.balance(Journal.ACCOUNT)
	if not await _receipt("shift",true):
		return
	_check(game.infamy.ledger.balance("hero")==balance and game.infamy.ledger.balance(Journal.ACCOUNT)==city,"A repeat cannot mint cash")
	_check(route._record().news.size()==7,"The same parade does not flood the feed")
	if not await _arrive("square") or not await _receipt("square",false):
		return
	_check(route.report().ending=="home" and not route.report().official,"Another real vote")
	_check(route._record().news.size()==8,"Latest eight reports only")
	if not await _arrive("shift") or not await _receipt("shift",false):
		return
	_check(route._record().last_duty.denied=={"bus":0,"cross":0,"home":0},"A final honest shift changes the waiting services")
	_check(route._record().news.size()==8 and route.bulletin().negative==false,"A ninth issue replaces the oldest")
	route.track(false)
	_check(route.marker().is_empty() and route.travel_goal("bereg_station")=="","Untracked")
	route.stop()
	await physics_frame
	_check(route.actors.is_empty(),"No stand left in an old world")
	if on_foot:
		_check(rides==2 and frames>5000,"Both actual journeys without teleporting")
		print("Council streets ",frames," frames and ",rides," journeys")
	print("Council appointments ",checks," checks, ",failures," failures")

