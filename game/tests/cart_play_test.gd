extends "res://tests/serial_play_test.gd"
## Turn the real controls, and leave the steering to the simulated caster.
## Only the campaign wallet is used. This test cannot write preferences.
const Scores:=preload("res://sim/cart_records.gd")
const Road:=preload("res://sim/cart_course.gd")


func _run_episode() -> void:
	var hill=game.downhill
	game.trips.menu()
	game.trips.go("center")
	await physics_frame
	var original:int=serial.rules.data.revision
	var bank:int=story.campaign.ledger.balance("hero")
	var start:Vector3=game.player.position
	var active:String=story.target(start)
	_check(active=="market_cart" or active.begins_with("serial/"),"Trolley or critical story cast "+active)
	if active=="market_cart":
		story.interact(active)
	else:
		hill.directory(false)
	_check(game.panel=="cart_menu","Enter from the street")
	hill.details(0)
	hill.launch(0)
	_check(game.mode=="cart" and hill.active() and hill.step=="ready" and hill.camera.current,"Arena active")
	hill.count()
	for n in 95:
		hill.advance(1./60.)
	var timer:float=hill.countdown
	game._focus_lost()
	hill.advance(.12)
	_check(hill.paused and timer==hill.countdown,"Focus pauses the count")
	hill.pause_option(1)
	_check(not hill.paused and hill.countdown>2.,"Retry")
	hill.switch_camera()
	hill.hold(true)
	hill.pause_option(2)
	_check(not hill.active() and game.panel=="cart_menu" and game.camera.current,"Release arena")
	await process_frame
	var prize:=0
	for stage:int in [0,1,2,2]:
		hill.details(stage)
		hill.launch(stage)
		hill.count()
		while hill.step=="count":
			hill.advance(1./60.)
		var sim=hill.sim
		Input.action_press("move_forward")
		# Sample steering on the racing clock, which briefly slows during
		# the exaggerated shopping-bag recoil animation.
		var sample:=.0
		for i in 5000:
			if sim.elapsed+.00001>=sample:
				sample+=.05
				var aim:float=sim.road.route(sim.s+sim.v*.31)
				var side:float=clampf((aim-sim.x)*.58-sim.u*.128+.027*sim.road.curvature(sim.s)*sim.v*sim.v,-1.,1.)
				Input.action_release("move_left")
				Input.action_release("move_right")
				if absf(side)>(.20 if stage==2 else .23):
					Input.action_press("move_left" if side<0. else "move_right")
			if i==80:
				var hold:float=sim.s
				hill.hold(true)
				hill.advance(.1)
				_check(sim.s==hold,"Can pause while driving")
				hill.hold(false)
			if i%300==0:
				hill.switch_camera()
			hill.advance(1./60.)
			if i%180==0:
				await physics_frame
			if not hill.active():
				break
		for action in ["move_forward","move_left","move_right"]:
			Input.action_release(action)
		_check(game.panel=="cart_result" and game.camera.current,"Back from race")
		_check(sim.finished and sim.medal==3 and sim.cargo.remaining==12,"Perfect route")
		if int(hill._rows().get(str(stage),{}).get("runs",0))==1:
			prize+=int(Road.PURSE[stage])
		_check(story.campaign.ledger.balance("hero")==bank+prize,"Only podium difference is paid")
		_check(start.distance_to(game.player.position)<.08 and int(serial.rules.data.revision)==original,"Player and story untouched")
		_check(Scores.valid(hill._rows()),"Record can be reloaded")
		hill.directory()
		await process_frame
		print("Market %d   %.2f s   %d fruit   %d coins    %d ₽ received"%[stage,sim.elapsed,sim.cargo.remaining,sim.coins,prize])
	_check(prize==4500 and Scores.cup(hill._rows())==3,"Cup and purse")
	hill.party()
	_check(game.panel=="cart_party","Gold epilogue")
	hill.leave()
	_check(game.mode=="play" and game.hud.hud.visible,"Leave on foot")
	_check(Scores.valid({}) and not Scores.valid(3) and not Scores.valid({"2":{"bad":false}}),"Malformed save")
	game._save()
	var stamp:=JSON.stringify(game.slot.checkpoint)
	var podium:=JSON.stringify(hill._rows())
	hill.directory(true)
	hill.launch(2)
	hill.hold(true)
	hill.pause_option(2)
	hill.leave()
	_check(game.mode=="title" and stamp==JSON.stringify(game.slot.checkpoint),"Cancelling practice keeps save")
	game.saved=game.slot.load_latest()
	game._resume()
	await physics_frame
	_check(game.mode=="play" and Scores.cup(game.dinner.state.get("cart_scores",{}))==3,"Cup reload "+podium)

