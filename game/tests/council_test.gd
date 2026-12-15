extends SceneTree

# Simulation tests exercise exactly the same steering and press handling as
# the stage. No save slot, settings file or running world is opened.
const Session := preload("res://sim/council/session.gd")
const Journal := preload("res://sim/council/journal.gd")
const Rep := preload("res://sim/infamy.gd")
const Mayor := preload("res://sim/mayor.gd")
const Population := preload("res://sim/population.gd")
const OTHER := [
	["neighbors","porch.457","Вынес телевизор","brod_old_courts",900],
	["freight","brod.200","Не довёз груз","brewery_west",1870],
	["taxi","brod.021","Выехал за чужой счёт","taxi_stand",453],
	["jewel","lida","Оставил колечко себе","mall_brod",2500],
	["ride","timur","Машина не вернулась","brod_plaza",200],
	["lease","mall","Оставил айфон за прилавком","mall_brod",2700],
	["night","club","Паспорт на стойке","brod_night",500],
	["inform","zone_mitya","Признался вместо Мити","colony",0],
	["traffic","officer_lavrin","Не заплатил штраф","station",550],
	["collector","mfo","Унёс портфель","yard",1200],
	["family","valentina","Назвал маму поручителем","bank",450],
	["bribe","olya","Посадочный талон пропал","brod_pier",0],
	["badge","officer_lavrin","Сдал своих","station",0],
	["resist","officer_lavrin","Сбежал из отдела","station",0],
	["share","mikhailych","Недоплатил за катер","brod_pier",1400]
]
const Doors := preload("res://sim/door_accounts.gd")
const Court := preload("res://sim/court.gd")
var failures := 0
var checks := 0

static func breweries(state: Dictionary) -> bool:
	var mayor := Mayor.new(state)
	for site in Mayor.BREWERIES:
		mayor.visit_brewery(site)
	mayor.advance(Mayor.ACTIVE_SECONDS)
	if not mayor.accept_deal():
		return false
	for site in Mayor.BREWERIES:
		mayor.verify_brewery(site)
	var city := Mayor.SETTLEMENT
	var local := mayor.reputation
	local.record(city,"hotel","clerk","unpaid_tab","kunis-tab")
	local.inform_circle(city,"commerce","clerk","kunis-tab")
	local.record(city,"yard","neighbor","unpaid_tab","kunis-tab","rumor","clerk")
	local.inform_circle(city,"neighbors","neighbor","kunis-tab")
	local.record(city,"taxi_stand","driver","broken_promise","kunis-taxi")
	local.record(city,"taxi_stand","driver","unpaid_tab","kunis-tab","rumor","neighbor")
	local.inform_circle(city,"gathering","driver","kunis-tab")
	local.request_credit(city,"hotel","clerk")
	return mayor.resolve("betray")


static func district() -> Rep:
	var rep := Rep.new({"minute":1774})
	breweries(rep.state)
	rep.book.story.neighbors = {"cast":{"porch.457":{"id":"porch.457","name":"Таисия Синицына","age":56}}}
	rep.book.story.zone_history = {"told":["zone_mitya"],"allies":["zone_shayba"]}
	rep.state.serial = {"ending":"alone"}
	rep.ledger.issue("bank","hero","bank",20000,rep.now(),{"guarantor":"valentina","consent":true})
	for choice: Array in OTHER:
		rep.act("area/"+choice[0],choice[0],choice[1],choice[2],["sanya"],choice[4],choice[3])
	return rep


static func complete(through: String, own: bool, burden := false) -> Rep:
	var rep := district() if burden else Rep.new({})
	for key in Journal.STEPS:
		if key==through:
			break
		var entry := Journal.plan(rep)
		var result := exercise(entry,own)
		Journal.apply(rep,entry,result)
	return rep

static func controls(game: Session, private_mode: bool, patient := false) -> Array:
	var stick := Vector2.ZERO
	var a := game.act
	var fire := true
	var brake := false
	if game.state!="live":
		return [stick,false,false]
	match game.key:
		"chair":
			var x: float = a.target.x
			if a.distance>74.:
				x = 2.75 if private_mode else -2.75
			stick.x = clampf((x-a.x-a.sideways*.19)*1.4,-1.,1.)
		"roofs":
			var point: Vector3 = a.roof(a.supply+(5 if private_mode else 0))
			var d := Vector2(point.x,point.z)-Vector2(a.rail)
			stick = (d*1.7-a.cart*.29).limit_length(1.)
			brake = d.length()<.8
			fire = a.target.distance_to(point)<.24
		"flash":
			var x: float = a.figure(1 if private_mode else 0).x
			stick.x = clampf((x-a.x)*2.52-a.velocity*.23,-1.,1.)
			brake = absf(x-a.x)<1.74
			fire = a.focused==(1 if private_mode else 0) and not a.hidden and absf(x-a.x)<.26 and a.shutter==.0
		"race":
			var x: float = a.target.x
			if a.distance>125.:
				x = 2.95 if private_mode else -2.95
			elif a.gate<8.6:
				var door: float = a.barrier_dir
				var anticipated: float = a.gate/maxf(3.,a.velocity)
				for i in a.TURNSTILES.size():
					if absf(float(a.TURNSTILES[i])-a.distance-a.gate)<.05:
						door = sin((a.clock+anticipated)*(1.27+i*.113)+float(i)*2.548)*1.923
				x = -2.72 if door>.0 else 2.72
			elif a.incoming<6.4:
				x = a.x
			stick.x = clampf((x-a.x-a.vx*.115)*1.71,-1.,1.)
			brake = true
		"shift":
			stick = a.direction(2 if private_mode else a.at)
			fire = a.focus==(2 if private_mode else a.at)
		"square":
			if a.pause>.0:
				return [stick,false,false]
			match a.wave:
				0:
					stick.x = clampf((a.side-a.body.x-a.pace.x*.105)*1.78,-1.,1.)
				1:
					stick = Vector2.UP.rotated(a.signal_angle)
				2:
					stick = (a.key_direction*2.08-a.pace*.143).limit_length(1.)
				3:
					var end := Vector2(3.55 if private_mode else -3.55,-2.31)
					stick = ((end-a.body)*2.2-a.pace*.146).limit_length(1.)
					fire = a.podium!=""
	if patient:
		return [Vector2.ZERO,true,false]
	return [stick,fire,brake]


static func exercise(entry: Dictionary, own: bool, patient := false, fps := 60) -> Dictionary:
	var controller := Session.new(entry)
	var before := false
	for i in range(fps*112):
		var values := controls(controller,own,patient)
		if values[1] and not before and entry.key=="flash":
			controller.press("main")
		before = values[1]
		controller.tick(1./fps,values[0],values[1],values[2])
		controller.take_events()
		if controller.state=="down":
			controller.leave()
		if controller.done:
			break
	return controller.result()


static func television(rep: Rep, order: String) -> Dictionary:
	var population := Population.new(rep.state)
	var doors := Doors.new(rep)
	var court := Court.new(rep)
	var official := ""
	for who: String in population.patrol_profiles:
		if court.accepts(who,order):
			official = who
			break
	var owner := "porch.003"
	var name := "Лариса Полякова"
	rep.book.story.neighbors = {"cast":{owner:{"id":owner,"name":name,"age":47}}}
	doors.begin("a1")
	var receipt := doors.finish({"id":"a1","loot":{"kind":"tv","model":2,"condition":71},
		"tv_event":{"id":"a1.76","model":2,"seen":[],"owner":owner,"owner_name":name,"address":"Садовая, 76"}})
	if not receipt.tv or not court.check_set(official,owner,Vector3.ZERO,"Эхо"):
		return {}
	var filed := court.offer(doors,order)
	if not filed.get("ok",false):
		return {}
	return {"id":official,"owner":owner,"census":population,"doors":doors}


func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(label)


func _transactions() -> void:
	for private_route: bool in [false,true]:
		var source := Rep.new({})
		var before := source.state.duplicate(true)
		var status := Journal.status(source)
		_check(status.index==1 and status.key=="chair","The fair starts the campaign")
		_check(Journal.plan(source,{"key":"square"}).is_empty(),"No direct jump to office")
		_check(Journal.plan(source,{"key":"invented","practice":true}).is_empty(),"Unknown chapter")
		var trial := Journal.plan(source,{"key":"square","practice":true})
		var demo := Journal.apply(source,trial,exercise(trial,true))
		_check(demo.practice and not demo.changed and demo.won and demo.minutes==0,"Practice is isolated")
		_check(before==source.state,"Menu, briefing and practice are read-only")
		for key: String in Journal.STEPS:
			var old := source.state.duplicate(true)
			var entry := Journal.plan(source)
			_check(entry.key==key,"Progression to "+key)
			var quit_early := Journal.apply(source,entry,{"outcome":"left"})
			_check(not quit_early.changed and source.state==old,"Untouched by exit "+key)
			var before_cash := source.ledger.balance("hero")
			var result := exercise(entry,private_route,false,48)
			_check(result.outcome=="won" and result.stars>0,key+" can be won")
			var settled := Journal.apply(source,entry,result)
			_check(settled.changed and settled.won and settled.minutes==entry.minutes,"Single receipt "+key)
			_check(settled.cash==source.ledger.balance("hero")-before_cash and settled.cash>=0,"Wallet "+key)
			var after := source.state.duplicate(true)
			var twice := Journal.apply(source,entry,result)
			_check(not twice.changed and source.state==after,"No duplicate transfer "+key)
			_check(Rep.valid(source.book),"Serializable Infamy chapter "+key)
			source = Rep.new(JSON.parse_string(JSON.stringify(source.state)))
			if key=="flash":
				_check(int(source.book.story.council.proof)==(0 if private_route else 3),"Shots determine rival handicap")
		status = Journal.status(source)
		_check(status.completed and status.passed==6 and status.key=="shift" and "square" in status.alternatives,"Repeatable town")
		_check(not status.eligible and not source.crowned(),"Crown needs the rest of the city")
		_check(status.ending==("parade" if private_route else "returned"),"First independent epilogue")
		var replay := Journal.plan(source,{"key":"square"})
		var end := Journal.apply(source,replay,exercise(replay,not private_route))
		_check(end.ending==("home" if private_route else "mayor"),"Other ruling at the key")
		var first := source.ledger.balance("hero")
		var reserve := source.ledger.balance(Journal.ACCOUNT)
		for i in 4:
			var again := Journal.plan(source,{"key":"shift"})
			var repeated := Journal.apply(source,again,exercise(again,private_route))
			_check(repeated.cash==0 and repeated.won,"Duplicate dispatch has no duplicate wage")
		_check(first==source.ledger.balance("hero") and reserve==source.ledger.balance(Journal.ACCOUNT),"Bounded treasury")


func _last_page() -> void:
	var before := complete("shift",true).state.duplicate(true)
	for size: int in [0,383,384]:
		var rep := Rep.new(before.duplicate(true))
		var claims: Dictionary = rep.book.acts
		for i in range(claims.size(),size):
			claims["old/"+str(i)] = claims["council/invite"].duplicate(true)
		var first := Journal.plan(rep)
		var cash := rep.ledger.balance("hero")
		var liability := rep.liability()
		var expected := 9960 if size==0 else (384-size)*3320
		var earned := Journal.apply(rep,first,exercise(first,true))
		_check(earned.won and earned.cash==expected,"Redirects stop at the last blank claim "+str(size))
		_check(rep.liability()-liability==expected,"Every private transfer has a real debt "+str(size))
		_check(rep.book.story.council.redirects.size()==3,"Three independent limits "+str(size))
		_check(rep.book.story.council.last_duty.denied=={"bus":2,"cross":2,"home":2},"Three waiting services "+str(size))
		_check(Rep.valid(rep.book),"Book stays loadable "+str(size))
		var reserve := rep.ledger.balance(Journal.ACCOUNT)
		if size==0:
			rep.book.story.council.erase("redirects") # Previous versions only wrote the claims.
		for i in 2:
			rep = Rep.new(JSON.parse_string(JSON.stringify(rep.state)))
			var next := Journal.plan(rep,{"key":"shift"})
			var repeat := Journal.apply(rep,next,exercise(next,true))
			_check(repeat.won and repeat.cash==0,"No second fee after reload "+str(size))
			_check(rep.ledger.balance("hero")==cash+expected and rep.ledger.balance(Journal.ACCOUNT)==reserve,
				"Old or full books cannot drain the fund "+str(size))
		var road := Journal.plan(rep,{"key":"shift"})
		Journal.apply(rep,road,exercise(road,false))
		var update: Dictionary = rep.book.story.council.last_duty
		_check(update.service=={"bus":2,"cross":2,"home":2} and update.denied=={"bus":0,"cross":0,"home":0},
			"A later public shift changes reception "+str(size))
		_check(rep.book.story.council.parade==6,"A clean shift preserves the earlier parade record "+str(size))


func _witnesses() -> void:
	var rep := Rep.new({"minute":786})
	_check(breweries(rep.state),"Actual stolen factory payroll")
	var pay: Dictionary = rep.state.mayor.payroll.workers
	var population := Population.new(rep.state)
	var workers := Journal.plan(rep,{},population)
	_check(pay.size()==5,"All five production sites signed")
	for id: String in pay:
		var row: Dictionary = workers.crew[id]
		var data := population.current_profile(id)
		_check(row.kind=="wages" and row.amount==int(pay[id].due) and row.name==data.name,"Brewery contact "+id)
		_check(row.voice in ["wages","wages_f"] and id in workers.protesters,"A worker can actually object")
		var bill := str(pay[id].contract)
		rep.ledger.repay(bill,"hero",int(pay[id].due)-78,rep.now())
		var updated := Journal.plan(rep,{},population)
		_check(int(updated.crew[id].amount)==78,"Salary reflects partial payment")
		rep.ledger.repay(bill,"hero",78,rep.now())
	var clear := Journal.plan(rep,{},population)
	_check(clear.protesters.is_empty(),"Old payroll is not a perpetual claim")
	for order: String in ["cash","tv"]:
		var trial := Rep.new({"minute":1055})
		var files := television(trial,order)
		_check(not files.is_empty(),"Actual receiver case "+order)
		if files.is_empty():
			continue
		var all := Journal.plan(trial,{},files.census)
		var police: Dictionary = all.crew[files.id]
		var household: Dictionary = all.crew[files.owner]
		_check(all.protesters.has(files.id) and all.protesters.has(files.owner),"Both households are heard")
		_check(household.kind=="tv" and household.name=="Лариса Полякова" and household.voice=="tv","Address and recognisable owner")
		_check(police.kind=="envelope" and police.patrol,"Personal patrol officer")
		if order=="tv":
			_check(police.prop=="tv/2/71" and police.voice=="guardtv","Same receiver, model, condition, officer")
		else:
			_check(police.prop=="cash" and police.voice=="patrol","Money instead of receiver")
			_check(files.doors.back("a1"),"Can return a known set")
			_check(not Journal.plan(trial).protesters.has(files.owner),"Returned set no longer a grievance")


func _office() -> void:
	var rep := complete("square",true,true)
	var census := Population.new(rep.state)
	var status := Journal.status(rep)
	var initial := rep.state.duplicate(true)
	_check(status.eligible and not rep.crowned() and rep.tier()<Rep.LAST,"The last step requires a live hearing")
	var entry := Journal.plan(rep,{},census)
	_check(entry.ready and entry.protesters.size()>=8,"Actual attendance")
	_check(entry.crew["brod.200"].kind=="cargo","Freight driver appears")
	_check(entry.crew.has("zone_mitya") and entry.crew.zone_mitya.kind=="zone","Allegations from the old yard")
	_check(entry.crew.valentina.voice=="mom","Parent recognises a guaranteed loan")
	_check(entry.crew["porch.457"].name=="Таисия Синицына","Doorstep cast details")
	_check(rep.state==initial,"Full-scope preview untouched")
	var data := exercise(entry,true)
	_check(data.rounds==3 and data.verdict=="crown" and data.voted.size()>=8,"Three waves with distinct real people")
	var branch := Rep.new(initial.duplicate(true))
	var pay: Array = branch.state.contracts.keys()
	for id: String in pay:
		branch.ledger.repay(id,"hero",100000,branch.now())
	var result := Journal.apply(branch,entry,data)
	_check(not branch.crowned() and result.ending!="crown","Latest circumstances prevail at settlement")
	var another := Rep.new(initial.duplicate(true))
	var partial := data.duplicate(true)
	partial.rounds = 2
	var lost := Journal.apply(another,entry,partial)
	_check(not lost.won and not lost.crowned and lost.ending=="recall","A missing wave cannot confer rank")
	_check(Journal.status(another).key=="square","No lockout after recall")
	var failed := Rep.new(initial.duplicate(true))
	var stop := {"outcome":"lost","rounds":1}
	var surrendered := Journal.apply(failed,entry,stop)
	_check(surrendered.cash==0 and not surrendered.won and not failed.crowned(),"Concession has no money reward or title")
	var back := Rep.new(initial.duplicate(true))
	var waiver := Journal.apply(back,entry,exercise(entry,false))
	_check(waiver.ending=="home" and not back.crowned(),"Returning a key forfeits the title")
	_check(waiver.next.key=="square","Honest exit leaves the hearing available")
	result = Journal.apply(rep,entry,data)
	_check(result.crowned and rep.tier()==Rep.LAST and result.ending=="crown","Verified verdict")
	_check(rep.book.story.crown.people==entry.protesters,"Only actual people present count")
	rep = Rep.new(JSON.parse_string(JSON.stringify(rep.state)))
	_check(rep.crowned() and Rep.valid(rep.book),"Rank survives reloading")
	print("Council rank ",rep.verdict().score," points, ",rep.book.story.crown.protest," people, ",rep.book.story.crown.friends.size()," friends")


func _pressure() -> void:
	# These are runs, not direct edits to the wave or title counters.
	var ent := Journal.plan(null,{"key":"square"})
	var session := Session.new(ent)
	for i in 2700:
		var step := controls(session,false)
		if session.act.wave==1:
			step = [Vector2.ZERO,false,false]
		session.tick(1./30.,step[0],step[1],step[2])
		session.take_events()
		if session.state=="down":
			break
	_check(session.state=="down" and session.act.rounds==1,"An unanswered microphone round is lost")
	session.retry()
	_check(session.state=="live" and session.act.wave==1 and not session.act.easy,"Checkpoint without immediate assistance")
	for i in 1200:
		session.tick(1./30.,Vector2.LEFT,false,false)
		session.take_events()
		if session.state=="down":
			break
	session.retry()
	_check(session.act.easy and session.act.rounds==1,"Second retry remains at the failed wave")
	for i in 1800:
		session.tick(1./30.,Vector2.ZERO,true,false)
		session.take_events()
		if session.act.wave==3:
			break
	_check(session.act.wave==3 and session.act.rounds==3,"Assisted controls still need the live finale")
	for i in 150:
		session.tick(1./30.,Vector2.ZERO,true,false)
	_check(not session.done and not session.act.complete,"Holding in neutral cannot choose for the player")
	for i in 300:
		var values := controls(session,true)
		session.tick(1./30.,values[0],values[1],values[2])
		if session.done:
			break
	_check(session.done and session.outcome=="won" and session.act.keep,"Returned to vote from checkpoint")
	for key: String in Journal.STEPS:
		var simple := Journal.plan(null,{"key":key,"easy":true})
		if key!="square":
			var calm := exercise(simple,false,true,36)
			_check(calm.outcome=="won","Accessible held input "+key)
			_check(not calm.keep and calm.private==0,"Holding one button cannot sell out a friend or keep a grant in "+key)
		for hz in [24,60,117]:
			var standard := Journal.plan(null,{"key":key,"hard":false})
			var outcome := exercise(standard,false,false,hz)
			_check(outcome.outcome=="won" and outcome.stars>0,"Won at %d Hz in %s"%[hz,key])


func _intersections() -> void:
	for source in [0,1,2,3]:
		var trial := Session.new(Journal.plan(null,{"key":"race"}))
		var clearance := INF
		var side := .0
		for i in 1770:
			if trial.done or trial.state=="down":
				break
			var a = trial.act
			var motion := Vector2(sin(i*.038+source*.782),.0)
			if source==0:
				motion = Vector2(signf(a.opp_x-a.x),.0)
			trial.tick(1./42.,motion,true,i%181<125)
			trial.take_events()
			if trial.state=="live":
				var span := Vector2(a.x-a.opp_x,a.distance-a.opp_dist)
				clearance = minf(clearance,span.length())
				side = maxf(side,maxf(absf(a.opp_x),absf(a.x)))
		_check(clearance>=1.11 and side<=3.641,"Caster frames clear in pattern "+str(source))


func _initialize() -> void:
	_intersections()
	_transactions()
	_last_page()
	_witnesses()
	_office()
	_pressure()
	print("Council session: ",checks," checks, ",failures," failures")
	quit(failures)

