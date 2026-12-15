extends "res://tests/street_reactions_test.gd"

## Test a real cart, the normal input handler and real residents on a small
## piece of pavement without car traffic. Test actors still have sight lines.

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
	floor_body=_block(STAGE+Vector3.DOWN*.1,Vector3(38.,.20,62.))
	await _reset()
	game.player.heading=.0
	game.player.velocity=Vector3.DOWN*.37
	game.player.move_and_slide()
	game.camera.global_position=STAGE+Vector3(2.,2.,4.)
	game.camera.look_at(STAGE+Vector3.UP)
	_button("stage_bar")
	var ride=game.scooter
	_check(ride.basket and ride.active,"V unfolds")
	if ride.basket:
		_check(game.dares.start("pass"),"Dare selected")
		await _check_goods(ride)
		_check(int(game.dares.route.running().get("phase",0))==1,"Pass is only counted after a return")
		await _check_hit(ride)
		_check(not game.dares.active() and game.dares.route.done("pass"),"The same contract ends during a real collision")
		_button("stage_bar")
		_check(not ride.active and game.player.visual.visible,"V folds")
		await physics_frame
		_button("scooter")
		_check(ride.active and not ride.basket,"R still opens classic scooter")
		_button("scooter")
		_check(not ride.active,"R put away")
	game.sound.ambience(false)
	for audio:AudioStreamPlayer in game.sound.groups.values():
		audio.stop()
	game.queue_free()
	await process_frame
	await process_frame
	if failures==0:
		print("Двор · V, разгон, столкновение, память, прыжок, бросок, перехват и возврат, R.")
	quit(int(failures>0))


func _button(key:String) -> void:
	var action:=InputEventAction.new()
	action.action=key
	action.pressed=true
	game._unhandled_input(action)


func _advance(n:int) -> void:
	for i:int in n:
		game.scooter.step(game,DT)
		_frames(1)


func _check_goods(ride) -> void:
	_check(ride.fruits.load.remaining==12 and ride.hulls.size()==2,"Twelve fruit and wheels")
	var resident:=_walker(CATCHER,Vector3(-.21,.0,-4.87),PI)
	await physics_frame
	_advance(10)
	_button("stage_pop")
	_advance(26)
	_check(ride.fruits.tossed==1 and ride.fruits.load.remaining==11,"G real release")
	_check(ride.fruits.target==CATCHER,"Pass aim")
	_advance(178)
	_check(ride.fruits.caught==1 and ride.fruits.load.remaining==12,"Return to basket "+str(ride.report()))
	_check(reactions.memory.passes(CATCHER)==1,"Remembered return")
	for mesh in ride.fruits.rack:
		_check(mesh.global_position.is_finite(),"No missing mesh")
	_check(resident.global_position.is_finite(),"Resident stands on pavement")
	street.clear_people()
	await physics_frame


func _check_hit(ride) -> void:
	var walker:=_walker(OWNER,Vector3(.08,.0,-6.4))
	await physics_frame
	var start:int=game.infamy.standing()
	Input.action_press("move_forward")
	var bumped:=false
	for frame in 120:
		ride.step(game,DT)
		await physics_frame
		if ride.count==1 and not bumped:
			bumped=true
			_check(reactions.active.get(OWNER,{}).get("action","")=="cart_bump","Reaction begins immediately")
			_check(ride.burst(game),"Earned dash works")
			_check(not ride.burst(game),"Cooldown")
		_frames(1)
	Input.action_release("move_forward")
	_check(bumped and ride.count==1 and game.infamy.standing()<start,"One visible collision changes standing "+str(ride.report()))
	_check(absf(walker.position.x-STAGE.x)>.7,"Recover outside the wheel track")
	ride.jump_buffer=.1
	_advance(19)
	_check(game.player.position.y-STAGE.y>.46,"Speed jump")
	Input.action_press("move_back")
	_advance(92)
	Input.action_release("move_back")
	_check(ride.speed<.2 and game.player.is_on_floor(),"Cart brakes")

