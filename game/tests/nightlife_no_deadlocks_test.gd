extends "nightlife_visit_test.gd"
## End-to-end through the same public inputs and Ledger used in the city.
## Standalone in-memory account. The campaign and saved state stay untouched.
const Ledger:=preload("res://sim/ledger.gd")
const MAX_FRAMES:=2080
var account:=Ledger.new({"cash":29,"card":5121,"minute":1305})
var checks_out:=0
var starts:=0
var timed:=0
var replays:=0
var freezes:=0
var traversed:=0
var denied:=0
var block_charge:=false
var chosen:=0
var title:=""
var prior:=0
var total:=0
var receipts:=0
var debits:=0
var credits:=0
var live:={}
var turns:={}


func _settle(delta:int,activity:String) -> bool:
	_check(activity in Book.Listings.TABLES and delta!=0,title+" unnecessary transfer")
	if block_charge and delta<0:
		denied+=1
		return false
	var owner:="hero" if delta<0 else "club"
	var other:="club" if delta<0 else "hero"
	var accepted:=account.transfer(owner,other,absi(delta),"night/"+activity)
	if accepted:
		money=account.balance("hero")
		debits+=maxi(0,-delta)
		credits+=maxi(0,delta)
		movements.append([delta,activity])
	return accepted


func _enter(activity:String,variant:int,bank_cap:=999999) -> void:
	title=activity+" / "+str(variant)
	chosen=variant
	prior=callback_reached
	money=account.balance("hero")
	debits=0
	credits=0
	receipts=account.receipt()
	total=money+account.balance("club")
	var settings:={"kind":activity,"balance":money,"bank":mini(bank_cap,account.balance("club")),
		"on_money":_settle,"seed":176+starts*17,"witnesses":["vala","nik"],
		"companion":"Ника","companion_id":"nik","rapport":2,"host":"Валя",
		"intoxication":.784,"highest":74,"visits":2}
	game.hud.reduced=variant==1
	game.screen_quality=variant%2
	game.hud.touch=variant==2
	_check(scene.start(_return_to_street,settings),title+" rejected open")
	_check(scene.active() and scene.turn.phase=="ready",title+" no initial controls")
	starts+=1


func _press(button:int) -> void:
	_pad(button,true)
	_pad(button,false)


func _freeze() -> void:
	var t:=scene.turn.time
	var bank:=account.balance("club")
	_key(KEY_D,true)
	scene.focus_lost()
	scene.focus_lost()
	_key(KEY_D,false)
	scene.step(420.)
	_check(scene.paused and scene.inputs.held.is_empty() and scene.inputs.joy==Vector2.ZERO,title+" input leaked after blur")
	_check(scene.turn.time==t and account.balance("club")==bank,title+" time or bank moved on pause")
	_press(JOY_BUTTON_START)
	_check(not scene.paused and scene.inputs.held.is_empty(),title+" could not resume")
	freezes+=1


func _closed() -> void:
	_check(not scene.active() and callback_reached==prior+1,title+" exit didn't settle once")
	if scene.active():
		scene.stop()
	if results.size()<=prior:return
	var receipt:Dictionary=results.back()
	_check(account.balance("hero")==receipt.balance,title+" wallet mismatch")
	_check(account.balance("club")+receipt.balance==total,title+" money lost")
	_check(receipt.money==credits-debits and receipt.payout==credits and receipt.spent==debits,title+" receipt disagrees with ledger")
	var after:=account.receipt()
	if receipt.activity not in Book.Listings.TABLES and not receipt.disturbance.started:
		_check(after==receipts,title+" non-casino game took money")
	_tap(KEY_BACKSPACE)
	_press(JOY_BUTTON_BACK)
	scene.stop()
	scene.step(2.)
	_check(callback_reached==prior+1 and after==account.receipt(),title+" duplicate settlement after returning")
	_check(game.get_child_count()==base_count and game.view.current,title+" camera or scene leaked")
	checks_out+=1


func _play(frame:int) -> void:
	var r=scene.turn
	if r.id=="billiards":
		if r.placement:
			_tap(KEY_E)
		elif not r.rival and not r.table.moving and r.striking<=.0:
			_tap(KEY_F)
			_tap(KEY_E)
	elif r.id=="poker" and r.waiting:
		_tap(KEY_X if chosen==1 and not r.cards.wager else KEY_E)
	elif r.id=="vinyl" and r.mode=="seek":
		_tap(KEY_E if r.cursor==r.target else KEY_RIGHT)
	elif r.id=="vinyl" and r.mode=="mix":
		if frame%7==0:_tap(KEY_E)
	elif r.id=="wine":
		if r.mode=="serve":_tap(KEY_E if r.selected==r.order else KEY_LEFT)
		elif r.mode=="pour" and r.height>=r.goal-.058:_tap(KEY_E)
	elif r.id=="dinner" and r.mode=="turn" and frame%3==0:
		_tap(KEY_E)
	elif r.id=="sleepover":
		if r.mode=="peek":_tap(KEY_E)
		elif r.mode=="search":_tap(KEY_E if r.selected==r.hoped else KEY_RIGHT)
	elif r.id=="lounge" and r.mode=="aim" and frame%4==0:
		_tap(KEY_E)
	elif r.id=="sauna" and frame%7==0:
		_tap(KEY_E if r.warmth<.51 else KEY_X)
	elif r.id=="bar" and r.mode=="target" and frame%6==0:
		_tap(KEY_E)
	elif r.id in Book.Listings.SHOWS and chosen!=1:
		for note:Dictionary in r.chart:
			if not note.friend and note.t<=r.playing and note.result==0:
				_tap(KEY_E)
				break
	elif r.id=="canteen" and frame%3==0:
		_tap(KEY_E)


func _finish_round(id:String,variation:int) -> void:
	_enter(id,variation)
	for selection in variation:
		_tap(KEY_D)
	_tap(KEY_E)
	_check(scene.turn.phase=="play",title+" no start")
	if scene.turn.phase!="play":
		_tap(KEY_BACKSPACE)
		_closed()
		return
	_freeze()
	var seconds:=.0
	for f in MAX_FRAMES:
		if not scene.active() or scene.turn.phase!="play":break
		var tag:=scene.turn.id+" / "+str(scene.turn.report().get("mode",""))
		live[tag]=true
		_play(f)
		if not scene.active():break
		if f==8:_freeze()
		var dt:float=[.119,.168,.076,.164][f%4]
		scene.step(dt)
		seconds+=dt
		traversed+=1
	_check(scene.active() and scene.turn.phase=="result",title+" no bounded ending after "+str(seconds))
	if not scene.active():
		_closed()
		return
	turns[id]=true
	if scene.turn.phase=="result":
		timed+=1
		_check(scene.book.rounds==1,title+" wrong round count")
		_check(scene.turn.status!="" and not scene.turn.actions().is_empty(),title+" empty result screen")
		_freeze()
		if variation==1 and id!="sleepover":
			_tap(KEY_E)
			_check(scene.turn.phase=="play",title+" no replay")
			scene.step(.12)
			replays+=1
	if variation==0:
		_press(JOY_BUTTON_BACK)
	elif variation==1:
		_tap(KEY_ESCAPE)
		_tap(KEY_DOWN)
		_tap(KEY_ENTER)
	else:
		_tap(KEY_E if id=="sleepover" else KEY_BACKSPACE)
	_closed()


func _limits(id:String) -> void:
	_enter(id,0)
	block_charge=true
	_tap(KEY_E)
	_check(scene.turn.phase=="ready" and account.receipt()==receipts,title+" accepted refused wager")
	_freeze()
	block_charge=false
	_tap(KEY_E)
	_check(scene.turn.phase=="play",title+" no retry after refusal")
	scene.step(.172)
	_tap(KEY_G)
	_check(scene.turn is Episode.Rally and scene.book.rounds==1,title+" switch skipped pending wager")
	_check(scene.book.history.size()==2 and scene.book.history[0].event==id and scene.book.history[1].event=="confetti",title+" out-of-order hand and paper")
	_check(scene.book.history[0].details.stake==debits and scene.book.history[0].details.payout==credits,title+" unsettled stale payout")
	_freeze()
	_tap(KEY_F)
	_closed()
	var statement:Dictionary=results.back()
	_check(statement.rounds==2 and statement.events.size()==3 and statement.events[-1].event=="disturbance",title+" missing joint receipt")
	_enter(id,0,0)
	_tap(KEY_E)
	_check(scene.turn.phase=="ready",title+" no payout reserve")
	for i in 5:
		if scene.turn.bet==0:break
		_tap(KEY_LEFT)
	_check(scene.turn.bet==0,title+" cannot choose trial")
	_press(JOY_BUTTON_A)
	_check(scene.turn.phase=="play",title+" cannot play a free trial")
	_tap(KEY_BACKSPACE)
	_closed()
	_check(account.receipt()==receipts,title+" charged practice")


func _run() -> void:
	root.add_child(game)
	base_count=game.get_child_count()
	for variation in 3:
		for id:String in Book.Listings.POSTERS:
			_finish_round(id,variation)
			await process_frame
	for id:String in Book.Listings.TABLES:
		_limits(id)
		await process_frame
	_check(denied==3 and account.receipt()==movements.size(),"lost external refusal or duplicated movement")
	_check(turns.size()==16 and timed==48 and starts==checks_out and checks_out==callback_reached,"not all journeys returned")
	_check(int(account.state.card)<5121 and int(account.state.cash)>=0,"cash/card routing")
	_check(not scene.active() and game.hud.clears==starts and game.sound.hushes==starts*2,"lifecycle")
	game.free()
	await process_frame
	print("Nightlife no deadlocks: %d visits, %d results, %d replays, %d pauses, %d steps, %d states, %d payments, %d checks, %d errors"%[checks_out,timed,replays,freezes,traversed,live.size(),movements.size(),checks,errors])
	quit(int(errors>0))

