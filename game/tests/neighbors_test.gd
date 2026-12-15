extends SceneTree

## Exercise the same routes, fixed steps and button timing as the player.
## Only household composition is fixed for the paired left/right checks.
## No global game, save files, real wallet or screenshot flags are needed.
const Family := preload("res://core/neighbors/household.gd")
const Run := preload("res://core/neighbors/run.gd")
const Plan := preload("res://core/neighbors/plan.gd")
const Hours := preload("res://core/neighbors/hours.gd")
const Infamy := preload("res://sim/infamy.gd")
const Address := {"id":"garden_00","floors":4,"sector":"garden",
	"address":"Садовая, 12","settlement":"brod","pick":true}

var _errors: Array[String] = []
var _run: Run
var _frames := 0


func _initialize() -> void:
	_stairs()
	_money()
	for kind: String in Family.TYPES:
		for side in 2:
			_play(kind,side)
	_television()
	_upstairs_tv()
	_homecoming()
	_night()
	print("neighbors • ",_frames," frames • ",_errors.size()," failures")
	quit(0 if _errors.is_empty() else 1)


func _expect(condition:bool,message:String) -> void:
	if condition or message in _errors:
		return
	_errors.append(message)
	push_error("neighbors • "+message)


func _stairs() -> void:
	for level in range(9):
		var previous := Plan.stair(.0,level)
		for i in 1001:
			var q := Plan.stair(i*.001,level)
			_expect(q.y>=previous.y-.00001 and q.distance_to(previous)<.024,"discontinuous flight")
			previous = q
		_expect(absf(previous.y-(level+1)*Plan.STORY)<.0001,"wrong height")


func _money() -> void:
	var economy := Infamy.new({"minute":630})
	var f := Family.new(Address,economy,null,null,630)
	f.balance = 0
	_expect(f.take(0,true,[])==0,"untrusted creditor")
	for i in 200:
		f.knock(0,true,[])
	_expect(f.claims.size()==1 and f.settle(0)==0,"claim deduplication or empty wallet")
	_expect(f.resolve(0)>0 and f.resolve(0)==0,"duplicate tip")
	_expect(f.take(0,true,[])==Family.CREDIT and f.take(0,true,[])==0,"borrowed twice")
	_expect(f.repay(0)==Family.CREDIT and f.repay(0)==0,"refunded twice")
	_expect(f.available()>=0 and f.paid+f.spent<=f.balance+f.earned,"negative funds")
	f.result({},[])
	var reloaded := Family.new(Address,economy,null,null,631)
	_expect(reloaded.visits(0)==200 and reloaded.resolve(0)==0,"lost memory on re-entry")
	_expect(Infamy.valid(economy.book),"invalid history")
	var morning := Family.new(Address,economy,null,null,2071)
	_expect(morning.resolve(0)>0,"no next-day reward")


func _advance(seconds:float,assist:=false) -> void:
	for frame in ceili(seconds*60.):
		if _run.done:
			break
		var steer := Vector2.ZERO
		if assist and _run.favor:
			var task := _run.favor
			if task.kind=="leak":
				var aim := (task.lane-1)*task.SPACING
				steer.x = clampf((aim-task.basin)*4.,-1.,1.)
			elif task.playable():
				_run.press()
		_run.tick(1./60.,steer)
		_frames += 1
		if not _run.valid():
			_expect(false,"outside floor %s %d %s"%[_run.state,_run.flat,_run.carrying()])
		_run.drain()


func _go(which:String,flat:int,seconds:=3.) -> void:
	for item: Dictionary in _run.spots():
		if item.kind==which and item.flat==flat:
			_run.route_to(item)
			_advance(seconds)
			return
	_expect(false,"missing %s %d in %s at %s with %s"%[which,flat,_run.state,_run.feet,_run.carrying()])


func _play(kind:String,side:int) -> void:
	var f := Family.new(Address,Infamy.new({"minute":630}),null,null,630)
	for index in 2:
		f.data(index).away = false
		f.data(index).special = "fixture"
	f.data(side).task = kind
	_run = Run.new(f)
	_go("knock",side)
	_go("enter",side)
	_go(kind,side,2.04)
	match kind:
		"jar":
			_go("leave",side)
			_go("deliver",1-side)
		"cat":
			_go("leave",side)
			_go("feed",side,2.85)
			_go("enter",side,1.91)
			_go("feed",side,5.)
		"post":
			_go("leave",side)
			_go("mail",side,1.24)
			_advance(13.,true)
		_:
			_advance(15.,true)
	var result := _run.result()
	_expect(result.completed==1 and result.earned==Family.VALUE[kind],"unfinished %s side %d • %s %s %s"%[kind,side,_run.state,_run.carrying(),_run.feet])
	_expect(result.favors.size()==1 and result.favors[0].owner==f.data(side).id,"favor credit missing "+kind)
	_expect(_run.result()==result,"callback data changed")


func _television() -> void:
	var eco := Infamy.new({"minute":630})
	var home := Family.new(Address,eco,null,null,630)
	_run = Run.new(home)
	_go("knock",0)
	_go("up",-1,4.)
	_expect(_run.level==1,"failed ascent")
	_go("down",-1,4.)
	_expect(_run.level==0,"failed descent")
	_go("pick",1,1.36)
	_advance(7.,true)
	_go("enter",1)
	_go("tv",1,3.3)
	_expect(_run.heavy(),"TV was not lifted")
	_go("leave",1,5.)
	_go("exit",-1,3.)
	var result := _run.result()
	_expect(result.loot.get("owner")==home.data(1).id and result.caught,"TV or witness missing")
	_expect(result.tv_event.get("seen",[]).has(home.data(0).id),"wrong witness")
	var reloaded := Family.new(Address,eco,null,null,630)
	_expect(reloaded.receiver(1).is_empty(),"duplicated television")
	var busy := Address.duplicate()
	busy.busy_hands = true
	_run = Run.new(Family.new(busy,Infamy.new({"minute":630}),null,null,630))
	_expect(_run.spots()[1].kind=="empty","hands full")


func _upstairs_tv() -> void:
	var base := Infamy.new({"minute":630})
	var house := Family.new(Address,base,null,null,630)
	for face: Dictionary in house.door_set:
		face.away = true
		face.return_in = 149
		face.special = "fixture"
	_run = Run.new(house)
	_go("up",-1,4.)
	_go("pick",2,1.47)
	_advance(6.,true)
	_go("enter",2)
	_go("tv",2,3.4)
	_go("leave",2,5.)
	_go("down",-1,9.)
	_expect(_run.level==0 and _run.heavy(),"carrying TV downstairs")
	_go("exit",-1,4.)
	var result := _run.result()
	_expect(result.loot.get("owner")==house.data(2).id and not result.caught,"empty house generated a witness")
	_expect(result.loot.get("condition",0)>0,"condition missing")


func _homecoming() -> void:
	var base := Infamy.new({"minute":630})
	var time := 0
	while time<1440 and Hours.status(0,1,time).return_in!=4:
		time += 1
	var house := Family.new(Address,base,null,null,time)
	_expect(house.data(1).away and house.data(1).return_in==4,"no scheduled return")
	_run = Run.new(house)
	_go("pick",1,1.42)
	_advance(6.,true)
	_go("enter",1)
	_go("tv",1,3.4)
	_expect(_run.heavy() and not _run.caught,"owner came home too soon")
	_advance(3.4)
	_expect(_run.caught and _run.saw.has(house.data(1).id),"owner ignored visitor")
	var result := _run.result()
	_expect(result.loot.is_empty() and not result.tv_event.is_empty(),"television escaped via pause")
	var reloaded := Family.new(Address,base,null,null,630)
	_expect(not reloaded.receiver(1).is_empty(),"item lost after interrupted exit")


func _night() -> void:
	_expect(Hours.night(74)>.9 and Hours.night(693)<.1,"time of day")
	var active := Address.duplicate()
	active.reserved = ["porch.garden_00.01"]
	var house := Family.new(active,Infamy.new({"minute":630}),null,null,630)
	_expect(house.data(0).away,"reserved speaker duplicated")
	_run = Run.new(house)
	_advance(8.62)
	_expect(_run.shared_minutes==2 and _run.home.data(0).away,"clock / reserved speaker")

