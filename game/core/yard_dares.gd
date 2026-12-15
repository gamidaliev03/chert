extends RefCounted

## A dare observes physical contacts; opening a menu never simulates them.
const Day:=preload("res://sim/yard_day.gd")
const Wire:=preload("res://sim/street_wire.gd")
const Cars:=preload("res://vehicles/friends/catalog.gd")
var game
var route:Day
var _memo:={}
var _check:=0


func _init(owner) -> void:
	game=owner


func setup(rep) -> void:
	route=Day.new(rep) if rep!=null else null
	_memo={}
	_check=0


func active() -> bool:
	return route!=null and not route.logbook.active.is_empty()


func guiding() -> bool:
	return (active() and game.friday.active and game.friday.room.is_empty() and not game.visit_was_inside
		and not game.road.live() and not game.street_games.active() and not game.porch.carried()
		and not game.friday.conflict.active())


func start(key:String) -> bool:
	if route==null or not route.choose(key):
		return false
	if active():
		game.switch_pin("yard")
	_memo={}
	_check=0
	game._save()
	if active():
		game.hud.message(str(Day.DEF[key][0])+"  ·  "+hint())
		if game.sound.line_id.is_empty():
			game.sound.dialogue("dare_"+key+"_start",null)
	else:
		game.hud.message("Снял метку. Дело ждёт в книге.")
	game.sound.cue("choose",-17.)
	return true


func from_gate() -> void:
	game._close()
	if route!=null and not route.done("air") and route.logbook.active!="air":
		start("air")


func contact(event:String,who:String,point:Vector3,seen:Array=[],details:Dictionary={}) -> void:
	if not active() or not game.friday.active or game.street_games.active() or game.road.live():
		return
	var street=game.friday.street_people
	var area:=Wire.neighbourhood(street._district(point),point) if is_instance_valid(street) and is_instance_valid(street.world) else ""
	if area.is_empty() and is_instance_valid(street):
		area=street.area
	if area.is_empty():
		return
	var r:=route.contact(event,who,point,area,seen,details)
	if r.is_empty():
		return
	_memo={}
	_check=0
	if r.complete:
		var entry:Dictionary=r.entry
		if entry.bad:
			var debt:="  ·  долг %d ₽"%int(entry.due) if int(entry.due)>0 else ""
			game.hud.message("%s   ·   +%d очк.%s"%[Day.DEF[r.key][0],entry.points,debt])
			game.sound.cue("loss",-15.)
		else:
			game.hud.message("%s   ·   +%d ₽"%[Day.DEF[r.key][0],entry.paid])
			game.sound.cue("earn",-14.)
		var day:=posmod(route.rep.now(),1440)
		var speaks:bool=not entry.bad or not ((r.key=="wake" and (day<540 or day>1080)) or (r.key=="horn" and entry.owner!="sanya"))
		if speaks and game.sound.line_id.is_empty():
			game.sound.dialogue("dare_"+str(r.key)+("_bad" if entry.bad else "_peace"),null)
		game.fx.celebrate(point+Vector3.UP*.64,not entry.bad)
		game._rumble(.2,.16)
	else:
		game.hud.message(r.line)
		game.sound.cue("trinket",-15.)
	game._save()


func _near_car(focus:String="") -> String:
	var id:=""
	var best:=INF
	for key:String in Cars.DRIVERS:
		var car:Node3D=game.motor_pool.vehicles.get(key)
		if not is_instance_valid(car) or not car.visible:
			continue
		if focus==key:
			return key
		var distance:float=game.player.position.distance_squared_to(car.position)
		if distance<best:
			id=key
			best=distance
	return id


func _car() -> String:
	return str(game.car.friend_id) if game.driving else ""


func hint() -> String:
	var q:=route.running()
	if q.is_empty():
		return ""
	var phase:=int(q.phase)
	var basket:bool=game.scooter.basket
	match str(q.key):
		"pass":
			if not basket:
				return "V  ·  Разверни тележку у прохожего"
			if game.scooter.fruits and game.scooter.fruits.load.remaining==0:
				return "V дважды  ·  Обнови фрукты"
			if phase==0:
				return "G  ·  Дай пас с 3–7 м и поймай ответ"
			return "Пас ещё раз или зацепи игрока"
		"horn":
			if _car().is_empty() or (phase>0 and _car()!=q.vehicle):
				return "F  ·  Сядь в «%s»"%Cars.DRIVERS[q.vehicle][2] if phase>0 else "F  ·  Возьми машину знакомого"
			if phase<2:
				return "G  ·  Сигналь у метки"
			return "F  ·  Брось у 2-й точки или верни"
		"air":
			if not game.scooter.active or basket:
				return "R  ·  Раскрой самокат, езжай к клубу" if phase==0 else "R  ·  Возьми самокат для второго трюка"
			if phase==0:
				return "У клуба прыгни и крути деку на C"
			return "Ещё трюк у рынка или на Садовой"
		"wake":
			if phase==0:
				return "N  ·  Стучи в двери    %d/3"%int(q.bells)
			return "Помоги в доме или гуди у окон"
	return ""


func _receiver() -> Dictionary:
	var street=game.friday.street_people
	var chosen:=""
	var best:=INF
	var yaw:float=game.scooter.yaw if game.scooter.active else game.player.heading
	var ahead:=Vector3.FORWARD.rotated(Vector3.UP,yaw)
	for id:String in street.actors:
		var actor:Node3D=street.actors[id].actor
		if not is_instance_valid(actor) or actor.is_queued_for_deletion() or not actor.is_visible_in_tree() or actor.get("_sheltered") or actor.get("_prop_kind")=="parcel" or game.friday.conflict.covers(id):
			continue
		var gap:Vector3=actor.position-game.player.position
		if absf(gap.y)>2. or gap.length_squared()>625.:
			continue
		var metric:=gap.length()+5.8*(1.-ahead.dot(gap.normalized()))+maxf(.0,2.2-gap.length())*2.
		if metric<best and preload("res://core/interaction_reach.gd").clear(actor.get_world_3d(),game.player.position,actor.position):
			chosen=id
			best=metric
	if chosen.is_empty():
		return {"at":Vector3(-.34,.03,161.),"name":"Прохожие на Садовой"}
	var target:Node3D=street.actors[chosen].actor
	return {"at":target.position,"name":"Пас   ·   "+str(street.friday.population.current_profile(chosen).name).get_slice(" ",0),"id":chosen}


func marker() -> Dictionary:
	if not guiding():
		return {}
	var q:=route.running()
	var phase:=int(q.phase)
	match str(q.key):
		"pass":
			var now:=Time.get_ticks_msec()
			if _memo.is_empty() or _check<now:
				_memo=_receiver()
				_check=now+320
			return _memo
		"air":
			var target:=1 if phase==0 else 2
			return {"at":Day.STOPS[target],"name":Day.CALLS[target]}
		"horn":
			if _car().is_empty() or (phase>0 and _car()!=q.vehicle):
				var pick:=_near_car(str(q.vehicle) if phase>0 else "")
				if pick.is_empty():
					return {}
				return {"at":game.motor_pool.vehicles[pick].position,"name":"«%s»"%Cars.DRIVERS[pick][2]}
			if phase==2 and Cars.DRIVERS.has(q.vehicle):
				var home:Vector3=Cars.DRIVERS[q.vehicle][3]
				return {"at":home,"name":"Вернуть   ·   "+str(Cars.DRIVERS[q.vehicle][1])}
			var where:=int(q.first if phase==0 else q.other)
			return {"at":Day.STOPS[where],"name":Day.CALLS[where]}
		"wake":
			var point:=Vector3(-8.15,.04,207.45) if phase==0 else Vector3(q.place[0],q.place[1],q.place[2])
			return {"at":point,"name":"Подъезд" if phase==0 else "Тот самый двор"}
	return {}


func report() -> Dictionary:
	if not route:
		return {}
	var q:=route.running()
	var events:Array=route.logbook.items
	var p:=marker()
	var target:Vector3=p.get("at",Vector3.ZERO)
	return {"key":q.get("key",""),"stage":int(q.get("phase",0)),"count":route.logbook.count,
		"tasks":Day.KINDS,"done":route.logbook.marks.keys(),"aim":[target.x,target.z],"to":p.get("id",""),
		"name":p.get("name",""),"latest":{} if events.is_empty() else events.back()}
