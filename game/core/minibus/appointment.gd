extends RefCounted
## Continuation of the passenger's saved invitation. The board can stay
## when the neighbour is working, involved in another story, or unavailable.
const Ticket:=preload("res://sim/minibus/postcard.gd")
const Reach:=preload("res://core/interaction_reach.gd")
const Actors:=preload("plaza_people.gd")
const Play:=preload("plaza_play.gd")
const Yard:=preload("plaza_props.gd")
const KEY:="bus_clock"
const ADDRESS:="brod_zarechye"
const DIST:=2.361
var game
var stand:Node3D
var pair:Actors
var delegated:Node3D
var notice:=""
var person:={}
var _token:=0
var _sign:=""
var _cancel:=.0
var _rest:=.0
var _actor_tag:=""
var _cache_id:=""
var _stamp:=-1
var _duty:=""
var _heading:=Yard.HEAD


func _init(host)->void:
	game=host


func _data()->Dictionary:
	if game.infamy==null:
		return {}
	return game.infamy.book.story.get("seats",{})


func card()->Dictionary:
	return Ticket.live(_data())


func title()->String:
	return str(Ticket.TITLE.get(card().get("kind",""),""))


func pin()->Vector3:
	return Yard.CALL if not card().is_empty() else Vector3.INF


func at_stop()->bool:
	return is_instance_valid(stand) and is_instance_valid(pair)


func report()->Dictionary:
	var raw:=_data()
	var seat:=Ticket.live(raw)
	var result:={"last":raw.get("square",{}),"active":false}
	if seat.is_empty():
		return result
	result.active=true
	result.name=seat.name
	result.id=seat.id
	result.kind=seat.kind
	result.until=int(seat.get("until",0))
	result.renew=game.infamy.now()>=result.until
	result.present=at_stop()
	result.board=is_instance_valid(stand)
	result.at=[Yard.CALL.x,Yard.CALL.y,Yard.CALL.z]
	result.spot=spot()
	result.blocked=notice
	return result


func hangup()->void:
	_token+=1
	_cancel=.0
	_rest=.0
	_stamp=-1
	_cache_id=""
	_duty=""
	_remove()


func _release()->void:
	if is_instance_valid(delegated) and not delegated.is_queued_for_deletion():
		var world=game.friday.region
		if world==null or world.serial==null or not world.serial.cast.borrowed.has(_actor_tag):
			delegated.show()
	delegated=null
	_actor_tag=""


func _remove(keep_actor:=false)->void:
	if is_instance_valid(stand):
		stand.hide()
		if stand.get_parent():
			stand.get_parent().remove_child(stand)
		stand.queue_free()
	stand=null
	pair=null
	person={}
	_sign=""
	notice=""
	if not keep_actor:
		_release()


# People promised to a specific scene should not board in the first
# place. Recheck these reservations on foot in case the script advanced.
func reserve(busy:Dictionary)->void:
	if at_stop():
		busy[str(person.id)]=true
	for participant:Dictionary in game.council.actors.values():
		busy[str(participant.get("who",""))]=true
	var life=game.friday
	if is_instance_valid(life.street_people):
		busy.merge(life.street_people._reserved)
	if life.region==null:
		return
	var world=life.region
	var task:Dictionary=world.serial._target
	for who in task.get("people",[]):
		busy[str(who)]=true
	busy[str(task.get("speaker",""))]=true
	busy[str(world.state.task.get("person",""))]=true
	if world.home_resident!=null and world.home_resident.host_id!="":
		busy[str(world.home_resident.host_id)]=true
	if is_instance_valid(world.crew.partner) and world.crew.partner.is_visible_in_tree():
		busy["lekha"]=true
	busy.erase("")


func _other_duty(id:String)->String:
	var life=game.friday
	if life.conflict.incidents.unavailable(id) or life.conflict.covers(id):
		return "Попутчик пока не может прийти."
	if life.region!=null:
		var world=life.region
		if world.pursuit.cast.has(id) or world.serial.cast.cast.has(id) or world.serial.cast.borrowed.has(id):
			return "Уже ждёт тебя по другому делу."
		var task:Dictionary=world.serial._target
		if task.get("speaker","")==id or id in task.get("people",[]) or world.state.task.get("person","")==id:
			return "Сначала закончи общее дело."
		if world.home_resident!=null and (world.home_resident.host_id==id or id=="sanya" and world.home_resident.at_home):
			return "Сейчас дома ждут гостей."
		if id=="lekha" and is_instance_valid(world.crew.partner) and world.crew.partner.is_visible_in_tree():
			return "Лёха на подработке."
	if id=="sanya" and (not game.sanya_path.is_empty() or game.sanya_at_stop):
		return "Санёк сейчас на остановке."
	if is_instance_valid(life.street_people):
		if life.street_people.actors.has(id) or life.street_people._reserved.has(id):
			return "Попутчик пока в городе по делам."
	for row:Dictionary in game.council.actors.values():
		if row.get("who")==id:
			return "Попутчик на встрече с мэром."
	for visitor:Dictionary in game.council.visitors.values():
		if visitor.get("info",{}).get("id")==id:
			return "Сейчас на приёме в горсовете."
	var now:int=game.infamy.now()
	if _stamp!=now or _cache_id!=id:
		_stamp=now
		_cache_id=id
		_duty=str(life.population.at(now,id).get("activity",""))
	if _duty not in ["home","visiting","waiting","walking",""]:
		return "Сейчас смена. Подойди позже."
	return ""


func _blocked()->String:
	var life=game.friday
	if game.mode!="play" or game.episodes.active() or game.driving or game.visit_was_inside or game.player.seated:
		return "Подойди пешком."
	if game.road.live() or life.conflict.active() or _data().has("court") or not game.patrol.chase.is_empty():
		return "Сначала разберись с погоней."
	if game.porch.busy() or game.porch.carried() or game.player.carrying_set:
		return "Сначала освободи руки."
	if game.get("nights")!=null and game.nights.walk.active():
		return "Сначала донеси торт."
	if game.street_games.active():
		return "Сначала закончи заезд."
	var world=life.region
	if world!=null:
		if world.in_transit() or world.rotor.riding() or world.leisure.fishing or world.lost.inspecting_yard:
			return "Сначала закончи поездку или рыбалку."
		if world.serial.prop() in ["parcel","crew_bag","star"] or not world.state.task.is_empty():
			return "Сначала закончи поручение."
	return ""


func _area()->bool:
	var p:Vector3=game.player.global_position
	return game.friday.active and game.friday.room=="" and not game.visit_was_inside and not game.episodes.active() \
		and p.distance_squared_to(Yard.CALL)<31.*31. and absf(p.y-Yard.CALL.y)<8.6


func update(dt:float)->void:
	if is_instance_valid(delegated) and not is_instance_valid(stand) and game.episodes.key!=Play.ID:
		_release()
	_cancel=maxf(.0,_cancel-dt)
	if game.infamy==null or not game.friday.active:
		if is_instance_valid(stand):
			_remove()
		return
	var seat:=card()
	if seat.is_empty() or not _area():
		if is_instance_valid(stand):
			_remove()
		return
	var expired:bool=game.infamy.now()>=int(seat.get("until",0))
	var why:=""
	if expired:
		why="Приглашение до полуночи. Позвони снова."
	elif not game.friday.population.people.has(seat.id):
		why="Попутчик пока не отвечает."
	else:
		why=_other_duty(str(seat.id))
	var stamp:=str(seat.get("serial",0))+"/"+str(seat.id)+"/"+str(seat.kind)+"/"+str(why!="")
	if _sign!=stamp or not is_instance_valid(stand):
		_remove()
		_sign=stamp
		var art:=Yard.new()
		stand=Node3D.new()
		stand.name="Попутчик у часов"
		game.add_child(stand)
		stand.global_position=Yard.CALL
		person=Ticket.profile(_data(),game.friday.population)
		if person.is_empty():
			why="Попутчик пока не отвечает."
		if why=="":
			_actor_tag=str(seat.id)
			if game.people.has(_actor_tag) and is_instance_valid(game.people[_actor_tag]) and game.people[_actor_tag].visible:
				delegated=game.people[_actor_tag]
				delegated.hide()
			pair=Actors.new()
			stand.add_child(pair)
			pair.present(person,art.paint,true)
			_heading=Yard.HEAD
		art.audience(stand,seat.kind,why!="")
	notice=why
	if not at_stop():
		return
	var hero:Vector3=game.player.global_position
	var diff:=Yard.CALL-hero
	var d:=diff.length()
	var near:=d<7.8
	var facing:=atan2(diff.x,diff.z) if near else Yard.HEAD
	_heading=lerp_angle(_heading,facing,1.-exp(-maxf(dt,.016)*6.4))
	_rest+=dt
	if near or _rest>=.112 or dt==.0:
		pair.wait_for_hero(_heading,_rest,d<19.,bool(game.hud.reduced))
		_rest=.0


func spot()->String:
	if _cancel>.0 or not is_instance_valid(stand) or game.mode!="play" or game.episodes.active():
		return ""
	var p:Vector3=game.player.global_position
	var at:=Yard.CALL
	if not at_stop():
		at+=Vector3(.796,.0,-.141)
	if p.distance_squared_to(at)>=DIST*DIST or absf(p.y-at.y)>1.05 or not Reach.clear(game.get_world_3d(),p,at):
		return ""
	return KEY


func marker()->Dictionary:
	var seat:=card()
	if seat.is_empty() or not is_instance_valid(stand) or not _blocked().is_empty():
		return {}
	var h:Vector3=game.player.position
	if h.distance_squared_to(Yard.CALL)>13.3*13.3 or h.distance_squared_to(Yard.CALL)<2.21*2.21:
		return {}
	return {"name":str(seat.name) if at_stop() else "Открытка у часов","at":Yard.CALL}


func prompt()->String:
	var seat:=card()
	if seat.is_empty():
		return ""
	if game.infamy.now()>=int(seat.get("until",0)):
		return "E   ·   Позвать снова   /   "+str(seat.name)
	if notice!="":
		return "E   ·   Открытка   /   "+str(seat.name)
	return "E   ·   %s   /   %s"%[str(seat.name),str(Ticket.TITLE[seat.kind])]


func arrival()->String:
	if card().is_empty():
		return ""
	update(.0)
	if not at_stop():
		return prompt()
	return "У часов   ·   "+prompt()


func meet()->bool:
	if spot()!=KEY:
		return false
	var busy:=_blocked()
	if busy!="":
		game.hud.message(busy)
		return true
	var raw:=_data()
	var seat:=Ticket.live(raw)
	if seat.is_empty():
		return false
	if Ticket.renew(raw,game.infamy.now()):
		update(.0)
		game._save()
		game.sound.cue("latch",-14.)
		game._refresh_context()
		game.hud.message("Встреча перенесена до полуночи. "+(prompt() if at_stop() else notice))
		return true
	update(.0)
	if not at_stop() or not notice.is_empty():
		game.hud.message(notice+" Открытка останется у часов.")
		return true
	var options:={"card":person.duplicate(),"easy":bool(raw.get("square_easy",raw.get("easy",false)))}
	options.card.funds=game.infamy.ledger.balance("jobs")
	_token+=1
	_remove(true)
	if not game.episodes.scenes.has(Play.ID):
		game.episodes.scenes[Play.ID]=Play.new(game)
	if not game.episodes.open(Play.ID,_done.bind(_token),options):
		game._close()
		update(.0)
		game.hud.message("Приглашение у тебя. Подойди ещё раз.")
		return false
	return true


func _done(result:Dictionary,token:int)->void:
	if token!=_token:
		return
	_release()
	_token+=1
	var raw:=_data()
	var seat:=Ticket.live(raw)
	var receipt:=Ticket.settle(raw,game.infamy,result)
	var life=game.friday
	if not seat.is_empty() and seat.get("id")==result.get("id"):
		if receipt.is_empty():
			seat.attempts=clampi(int(result.get("attempts",0)),0,10000000)
		raw.square_easy=bool(result.get("assist",false))
	game._close()
	_cancel=.367
	if receipt.is_empty():
		update(.0)
		game.hud.message("Открытка у тебя. Можно вернуться.")
		game._save()
		return
	var paid:=int(receipt.paid)
	var amount:="   ·   +%d ₽"%paid if paid>0 else ""
	if game.dinner.state.get("chosen_street")==ADDRESS:
		game.dinner.state.erase("chosen_street")
	life.absolute_minute+=float(Ticket.DURATION[receipt.kind])
	game.minutes=fposmod(life.absolute_minute,1440.)
	life._step_clock()
	if game.mode=="play" and not life._resolve_critical_health():
		game._update_marker()
		game.hud.message(str(receipt.name)+"   ·   "+str(Ticket.TITLE[receipt.kind])+amount)
		game.sound.cue("earn" if paid>0 else "latch",-15.)
	game._save()
