extends RefCounted
## A single transition for municipal tickets and the optional city shuttle.
const Meeting:=preload("res://core/minibus/appointment.gd")
const Fare:=preload("res://sim/minibus/fare.gd")
const Blocks:=preload("res://sim/blocks.gd")
const DRIVER:="driver_kostya"
var game
var meeting:Meeting
var _quote:Fare
var _token:=0
var _stop:=""
var _scheduled:=""
var _serial:=""


func _init(owner)->void:
	game=owner
	meeting=Meeting.new(owner)


func reset()->void:
	meeting.hangup()
	_quote=null
	_token+=1
	_stop=""
	_scheduled=""
	_serial=""


func _history()->Dictionary:
	return game.infamy.book.story.get("seats",{}) if game.infamy!=null else {}


func report()->Dictionary:
	var h:=_history()
	return {"count":int(h.get("runs",0)),"latest":h.get("latest",{}),"next":h.get("invitation",{}),
		"square":meeting.report(),"pending":h.has("court"),"aboard":_quote!=null,"to":_stop}


func blocker()->String:
	if game.infamy==null or not game.friday.active or game.friday.population==null:
		return "Рейс пока не начался."
	var life=game.friday
	if _history().has("court") or game.road.live() or life.conflict.active():
		return "Сначала разберись с патрулём."
	if life.conflict.incidents.unavailable(DRIVER) or life.conflict.covers(DRIVER):
		return "Костя не вышел на линию. Можно ехать напрямую."
	if not game.dinner.state.get("taxi_calls",{}).get("order",{}).is_empty():
		return "Костя на вызове такси."
	if game.porch.carried() or game.porch.busy() or game.player.carrying_set or (game.get("nights")!=null and game.nights.walk.active()):
		return "В салон с такой ношей не пустят."
	if life.region!=null:
		var w=life.region
		if w.serial.cast.cast.has(DRIVER) or w.pursuit.cast.has(DRIVER):
			return "Костя ждёт за пределами салона."
	return ""


func _busy()->Dictionary:
	var life=game.friday
	var busy:={}
	meeting.reserve(busy)
	if is_instance_valid(life.street_people):
		for who in life.street_people.actors:
			busy[who]=true
	if life.region!=null:
		for cast:Dictionary in [life.region.serial.cast.cast,life.region.pursuit.cast]:
			for id in cast:
				busy[id]=true
	for actor in game.council.visitors.values():
		busy[str(actor.info.id)]=true
	for id:String in Fare.CLOSE:
		if life.conflict.incidents.unavailable(id) or life.conflict.covers(id):
			busy[id]=true
	# A visible transport worker can be the driver, never a second passenger.
	busy.erase(DRIVER)
	return busy


func city(id:String,at:Vector3,minutes:int)->bool:
	var trips=game.trips
	if not trips.offer.has(id) or not trips.reason().is_empty():
		return false
	var here:Vector3=trips._here()
	if game._flat_distance(here,at)<10.:
		game.hud.message("Остановка рядом. Выбери другой адрес.")
		return false
	var from:String=trips.blocks.closest(Blocks.from3(here))
	var to:String=trips.blocks.closest(Blocks.from3(at))
	if not game.friday.population.records.has(from):
		from="brod"
	if not game.friday.population.records.has(to):
		to="brod"
	var names:=[trips.blocks.district(Blocks.from3(here)),str(trips.offer[id][0]).trim_prefix("По делу   ·   ").get_slice("   ·   ",0)]
	var line:=str(23 if from==to else 31+posmod((from+"/"+to).hash(),56))
	var time:=minutes if minutes>0 else clampi(ceili(game._flat_distance(here,at)/41.)+2,3,15)
	return _open(from,to,line,time,names,id,"")


func scheduled(id:String)->bool:
	if game.friday.region==null:
		return false
	var service=game.friday.region.transport
	if not service.riding():
		return false
	var row:Dictionary=service.tickets.state.riders.hero
	if str(row.id)!=id or row.kind!="bus" or int(row.arrive)<=service._time():
		return false
	var from:=str(row.from).split("_station")[0]
	var to:=str(row.to).split("_station")[0]
	from="brod" if from.begins_with("brod_") else from
	to="brod" if to.begins_with("brod_") else to
	return _open(from,to,str(row.route),int(row.arrive)-int(service._time()),[service._label(row.from),service._label(row.to)],"",id)


func _open(source:String,to:String,line:String,minutes:int,names:Array,local:String,ticket:String)->bool:
	var reason:=blocker()
	if reason!="" or _quote!=null:
		game.hud.message(reason)
		return false
	var fare:=Fare.new(game.infamy,game.friday.population)
	var options:=fare.plan(source,to,line,minutes,_busy())
	if options.is_empty():
		game._close()
		game.hud.message("Пассажиров сейчас мало. Можно доехать напрямую.")
		return false
	options.from_name=names[0]
	options.to_name=names[1]
	options.easy=bool(fare.history.get("easy",false))
	_token+=1
	_stop=local
	_scheduled=ticket
	_quote=fare
	if not game.episodes.open("minibus",_done.bind(_token),options):
		reset()
		game._close()
		return false
	return true


func _done(r:Dictionary,token:int)->void:
	if _quote==null or token!=_token:
		return
	var ticket:=_scheduled
	var stop:=_stop
	var receipt:=_quote.settle(r)
	reset()
	if receipt.is_empty():
		game._close()
		return
	if r.reported or r.jailed:
		_history().court={"who":r.victim,"seen":r.witnesses.duplicate(),"jail":r.jailed}
	if ticket!="":
		var transit=game.friday.region.transport
		transit._arrive(ticket)
		if transit.riding():
			transit.leave()
	else:
		game.trips.cabin=false
		game.trips.go(stop,int(r.minutes))
	if game.panel in ["city_link","regional_passenger"]:
		game._close()
	if game.mode=="play" and not r.reported and not r.jailed:
		var gain:=int(receipt.paid)+int(receipt.reward)
		var line:="Рейс №%s   ·   %s"%[receipt.route,"На месте" if gain==0 else "+%d ₽"%gain]
		if receipt.trouble:
			line+="   ·   Запомнили"
		if not r.invitation.is_empty() and not meeting.card().is_empty():
			line+="   ·   "+meeting.title()+("   ·   №9" if game.hud.touch else "   ·   H → 9")
		game.hud.message(line)
		game.sound.cue("earn" if gain>0 else "latch",-15.)
	advance()
	game._save()


func advance(delta:=.0)->void:
	meeting.update(delta)
	if not _history().has("court") or game.mode!="play" or game.road.live():
		return
	var life=game.friday
	if life.region!=null and life.region.in_transit() or not life.room.is_empty() or life.conflict.active():
		return
	game.road._bind()
	var court=game.road.state
	if not court.active().is_empty():
		return
	var pending:Dictionary=_history().court
	_history().erase("court")
	var c:Dictionary=court._new("bus","",game.player.position)
	c.seen=pending.seen
	c.victims=[pending.who]
	c.severity=3 if pending.jail else 1
	c.star=c.severity
	game.road._convict(not pending.jail)
	game.hud.message("Заявление из маршрутки   ·   Свидетелей %d"%c.seen.size())

