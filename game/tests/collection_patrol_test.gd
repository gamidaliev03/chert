extends "res://tests/serial_play_test.gd"

const Office:=preload("res://sim/enforcement.gd")
const DT:=1./60.


func _run_episode() -> void:
	game._close()
	game.player.position=Vector3(9.84,.014,183.75)
	game.player.heading=.0
	game.player.stop()
	world.regions.follow(game.player.position,true)
	await physics_frame
	await physics_frame
	var patrol=game.patrol
	var rep=game.infamy
	var at:int=rep.now()
	# Clear earlier *test* prologue bills using the actual bank.
	for c:Dictionary in rep.state.contracts.values():
		if c.borrower=="hero":
			rep.ledger.repay(c.id,"hero",rep.ledger.amount_due(c.id,at),at)
	var money:int=rep.ledger.balance("hero")
	var cost:int=rep.crash("cherry","sanya",0,31)
	var paper:String=rep.car("cherry").bill
	patrol.step(DT)
	_check(patrol.amount.id==paper and patrol.amount.remaining==115,"One invoice warns")
	_jump(at+114)
	for i in 162:
		patrol.step(DT)
	_check(patrol.people.is_empty(),"Not due yet")
	_jump(at+116)
	for i in 56:
		patrol.step(DT)
	_check(patrol.chase==paper and not patrol.people.is_empty(),"Real agents arrive on Sadovaya "+str(patrol.report()))
	Input.action_press("pay_now")
	for i in 70:
		patrol.step(DT)
	Input.action_release("pay_now")
	_check(rep.ledger.balance("hero")==money-cost and rep.ledger.amount_due(paper,rep.now())==0,"Hold O pays exactly once")
	_check(patrol.people.is_empty() and game.mode=="play","Called off at once")
	_check(rep.garage_bill("cherry")==0,"No charge for an old dent")
	var next:int=rep.crash("plum","olya",0,24)
	var unpaid:String=rep.car("plum").bill
	_jump(at+240)
	for i in 965:
		if game.episodes.active():
			break
		patrol.step(DT)
		if i%4==0:
			await physics_frame
	_check(game.mode=="collectors" and game.episodes.active(),"Collectors catch a stationary debtor "+str(patrol.report()))
	if game.mode=="collectors":
		game._focus_lost()
		_check(game.episodes.host.paused,"Losing focus freezes encounter")
		game.episodes.host.hold(false)
		for tick in 110:
			game.episodes.step(DT)
		game.episodes.host._finish("left")
		_check(game.mode=="play" and not game.episodes.active() and rep.ledger.amount_due(unpaid,rep.now())==next,"Withdrawal leaves bill")
		_check(game.get_viewport().get_camera_3d()==game.camera,"Main camera restored")
		_check(game.slot.checkpoint.dinner.contracts[unpaid].truce>rep.now(),"Grace saved")
	var sim:=Office.new(rep)
	_jump(at+271)
	_check(not sim.open(unpaid).is_empty(),"Valid second service")
	var verdict:=sim.finish({"won":true,"outcome":"won","briefcase":true,"stars":2,"receipts":2})
	_check(verdict.get("won",false) and int(verdict.tab)==next and int(verdict.again)==475,"Receipts buy time, not money")
	_check(sim.finish({"won":true}).is_empty(),"No double rewards")
	_jump(at+771)
	sim.open(unpaid)
	var balance:int=rep.ledger.balance("hero")
	var loss:=sim.finish({"won":false,"outcome":"lost"})
	_check(int(loss.get("paid",0))>0 and int(loss.get("tab",0))+int(loss.get("paid",0))==next,"Part payment")
	_check(balance==rep.ledger.balance("hero")+int(loss.get("paid",0)),"No invented cash")
	print("Взыскание · уплачено %d ₽, повторный вызов, портфель, две квитанции, остаток %s"%[cost,str(loss.get("tab"))])


func _jump(t:int) -> void:
	story.absolute_minute=t
	game.minutes=t%1440
	story.campaign.advance(t)

