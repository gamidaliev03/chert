extends RefCounted

## One tray in the open world. No spawn points. We only meet pedestrians
## who are physically present on this street and in sight of the tray.
const Reach:=preload("res://core/interaction_reach.gd")
const Account:=preload("res://sim/night_account.gd")
var game
var bills:Account
var trip:={}
var _prev:=Vector3.INF
var _velocity:=Vector3.ZERO
var _tilt:=.0
var _lateral:=.0
var _cool:=.0
var _scan:=.0
var _room:=""
var _warned:=false
var _calm:=.0


func _init(owner) -> void:
	game=owner


func active() -> bool:
	return not trip.is_empty() and bills!=null and is_same(bills.rep,game.infamy)


func _world(at:Vector3) -> Vector3:
	var f=game.friday
	return f.rooms.door(f.room) if f.room!="" else at


func route(account:Account,entry:Dictionary) -> bool:
	bills=account
	var at:=_world(game.player.position)
	var goal:Vector3=game.friday.rooms.door("home")
	var name:="Дом · Садовая, 12"
	var home:bool=game._in_brod()
	if not home:
		var land=game.friday.region.regions
		var code:=str(entry.town)+"_station"
		if not land.stop(code).is_finite():
			code=land.nearest_stop(at,500.)
		goal=land.stop(code)
		name="Остановка · передай Костику"
	if not goal.is_finite() or game.porch.carried() or game.street_games.active():
		return false
	var length:float=game._flat_distance(at,goal)
	var plan:={"id":entry.id,"from":entry.venue,"name":name,"home":home,
		"town":entry.town,"x":goal.x,"z":goal.z,"y":goal.y,"start":_now(),"owner":entry.owner,
		"max":maxi(98,ceili(45.+.55*length)),"total":length,"walked":0.,"fruit":3,"bumps":0,"cops":[],"bystanders":[]}
	account.book.way=plan
	bind(account)
	return true


func bind(account:Account) -> void:
	bills=account
	trip=account.book.way
	_prev=Vector3.INF
	_velocity=Vector3.ZERO
	_cool=1.
	_tilt=.0
	_lateral=.0
	_calm=.0
	_warned=false
	_room=game.friday.room
	if active():
		_paint()


func clear() -> void:
	if is_instance_valid(game.player) and is_instance_valid(game.player.visual):
		game.player.visual.set_meta("cake_tilt",.0)
		game.player.visual.set_meta("cake_fruit",3)
	bills=null
	trip={}


func _now() -> int:
	return int(game.friday.absolute_minute)


func _remaining() -> int:
	return int(trip.start)+int(trip.max)-_now()


func _point() -> Vector3:
	return Vector3(trip.x,trip.y,trip.z)


func guide() -> Dictionary:
	if not active():
		return {}
	var f=game.friday
	if f.room!="":
		return {"name":"Выход","at":f.rooms.exit(f.room)}
	return {"name":trip.name,"at":_point()}


func text() -> String:
	return "До двери · %d/3 · %d мин"%[int(trip.fruit),maxi(0,_remaining())] if active() else ""


func _paint() -> void:
	game.player.visual.set_meta("cake_tilt",_tilt)
	game.player.visual.set_meta("cake_fruit",int(trip.fruit))


func step(dt:float) -> void:
	if not active() or game.mode!="play":
		return
	var f=game.friday
	var player=game.player
	var at:Vector3=player.position
	if game.driving or game.scooter.active or f.conflict.active() or game.street_games.active() or game.porch.carried() or (f.region!=null and f.region.in_transit()):
		_finish("Сошёл с пешеходного маршрута")
		return
	if _remaining()<=0:
		_finish("Мама уже убрала чай" if trip.home else "Автобус ушёл")
		return
	if _room!=f.room:
		_prev=Vector3.INF
		_room=f.room
	if _prev.is_finite():
		var step_length:float=game._flat_distance(at,_prev)
		if step_length>4.:
			_finish("Подвезли · спор проигран")
			return
		if f.room=="":
			trip.walked=float(trip.walked)+step_length
	_prev=at
	var arrived:bool=f.room=="home" if trip.home else (game._flat_distance(_point(),at)<3.45 and absf(at.y-float(trip.y))<2.)
	if arrived:
		if float(trip.walked)+4.<float(trip.total)*.70:
			_finish("Срезал путь · спор проигран")
		else:
			_finish("")
		return
	_cool=maxf(.0,_cool-dt)
	_scan-=dt
	var horizontal:=Vector3(player.velocity.x,.0,player.velocity.z)
	# The tray is a damped pendulum driven by lateral acceleration, not the
	# frame rate or the player's camera position. Standing still settles it.
	var side:Vector3=player.visual.global_basis.x.normalized()
	var speed:=horizontal.length()
	var delta_v:=horizontal-_velocity
	var strength:=clampf(float(f.hygiene.body.intoxication)*.01,.0,1.)
	var drift:=sin(float(player.stride_phase)*.62)*strength*minf(1.,speed*.39)
	_lateral+=-delta_v.dot(side)*.82+(drift*22.-39.*_tilt-5.4*_lateral)*dt
	_tilt=clampf(_tilt+_lateral*dt,-1.08,1.08)
	_calm=move_toward(_calm,1. if player.crouched or speed<2.0 else .0,dt*3.)
	var stop:=_velocity.length()-speed
	_velocity=horizontal
	if _cool<=0. and (absf(_tilt)>.97 or player.jumping or (stop>2.8 and player.is_on_wall()) or player.slide_remaining>.2):
		_bump("","Торт поехал · мягче на поворотах")
	if not active():
		return
	if _scan<=0. and f.room.is_empty() and not game.visit_was_inside and _cool<=0. and speed>1.24:
		_scan=.074
		_neighbors(at)
	if active():
		_paint()


func _neighbors(at:Vector3) -> void:
	var people=game.friday.street_people
	var forward:Vector3=-game.player.visual.global_basis.z.normalized()
	var plate:=at+forward*.438
	if not is_instance_valid(people):
		return
	for id:String in people.actors:
		var item:Dictionary=people.actors[id]
		var actor:Node3D=item.actor
		if not is_instance_valid(actor) or not actor.is_visible_in_tree():
			continue
		var p:=actor.global_position
		var patrol:bool=item.kind=="patrol"
		var area:=at.distance_squared_to(p)
		if area>(16. if patrol else 1.36) or absf(p.y-at.y)>.5:
			continue
		if (patrol and trip.cops.has(id)) or trip.bystanders.has(id) or not Reach.clear(actor.get_world_3d(),at,p):
			continue
		# Passing shoulder to shoulder or being overtaken from behind is safe.
		# Compare the actual disk the hero is carrying to the other body.
		var radius:=.591 if not patrol else .77
		var contact:=Vector2(plate.x-p.x,plate.z-p.z)
		if not patrol and (_calm>.58 or contact.length_squared()>radius*radius or forward.dot(p-at)<.12):
			continue
		if patrol and (contact.length_squared()>radius*radius or forward.dot(p-at)<.12):
			if not _warned:
				game.hud.message("Патруль рядом. Торт держи обеими руками.")
				_warned=true
			continue
		if patrol:
			trip.cops.append(id)
			var label:="Патруль · вишня на кителе"
			game.sound.cue("patrol",-20.)
			bills.rep.act("icing/"+str(trip.id)+"/"+id,"shame",id,"Замазал форму кремом на глазах у соседей",people.react("prank",at),0,"street",trip.town)
			_bump(id,label)
		else:
			trip.bystanders.append(id)
			_bump(id,"Чужое плечо · минус вишня")
		break


func _bump(who:String,line:String) -> void:
	trip.fruit=int(trip.fruit)-1
	trip.bumps=int(trip.bumps)+1
	_cool=2.25
	_lateral=-_lateral*.26
	_tilt*=.4
	game._rumble(.15,.12)
	game.fx.impact(game.player.position+Vector3.UP*1.1,.72)
	game.sound.cue("latch",-17.)
	if not who.is_empty():
		game.friday.street_people.react("spill",game.player.position,{"height":1.13})
	if int(trip.fruit)<=0:
		_finish("Вместо торта сметана")
	else:
		game.hud.message(line)


func _finish(failure:String) -> void:
	if not active():
		return
	var row:=trip
	var account:=bills
	account.book.way={}
	row.time=_now()-int(row.start)
	row.won=failure==""
	row.reason=failure
	account.book.finish=row
	clear()
	game._update_props()
	if not row.won:
		game.hud.message("До двери · "+failure)
		game._save()
		return
	game.fx.celebrate(game.player.position,false)
	_offer(row)
	game._save()


func resume_receipt() -> void:
	if game.infamy==null:
		return
	var row:Dictionary=game.infamy.book.story.get("nightlife",{}).get("finish",{})
	if row.get("won",false) and not row.has("choice"):
		_offer(row)


func _offer(row:Dictionary) -> void:
	var place:="Маме к чаю" if row.home else "Отдать Костику"
	var who:="Мама" if row.home else "Костя"
	var body:="«А где ещё две вишни?»" if int(row.fruit)==1 else ("«Тём, а почему их две?»" if int(row.fruit)==2 else "«Все три на месте! Ты как донёс?»")
	game._open("cake_delivery","ДО ДВЕРИ  /  %d МИН"%row.time,who,body,[
		[place,_choose.bind(false,row.id)],["Сказать, что за торт должен получатель",_choose.bind(true,row.id)]])


func _choose(shift:bool,id:int) -> void:
	if game.infamy==null:
		return
	var account:=Account.new(game.infamy)
	var rec:Dictionary=account.book.get("finish",{})
	if int(rec.get("id",-1))!=id or rec.has("choice"):
		game._close()
		return
	rec.choice="shift" if shift else "gift"
	var who:="valentina" if rec.home else "driver_kostya"
	if shift:
		var fee:int=350+100*int(rec.fruit)
		var key:="cake/claim/"+str(id)
		# Nobody pays money they don't own. The lie itself is remembered.
		rec.payout=fee if account.rep.ledger.transfer(who,"hero",fee,"cake/"+str(id)) else 0
		account.rep.act(key,"dine",who,"Выдал бесплатный торт за заказ со счётом",[],0,"home" if rec.home else "stop",rec.town)
		account.rep.ledger.credit.remember(rec.from,rec.owner,"cheat",_now())
	else:
		game.friday.hygiene.hydrate()
		rec.payout=0
	game._close()
	var text:="Поделились чаем. Запас воды пополнен."
	if shift:
		text="Торт за чужой счёт · +%d ₽"%int(rec.payout) if rec.payout>0 else "Обман раскрыли. Этого тебе не забудут."
	game.hud.message(text)
	game._save()


func accept() -> void:
	if game.infamy!=null:
		var result:Dictionary=game.infamy.book.story.get("nightlife",{}).get("finish",{})
		_choose(false,int(result.get("id",-1)))


func leave_prompt() -> void:
	if not active():
		return
	game._open("cake_ride","ДО ДВЕРИ","Подвезти?","Вы договаривались идти пешком. В машине торт помнётся и спор будет проигран.",[
		["Донести пешком",game._close],["Закончить спор и уехать",_drive_away]])


func _drive_away() -> void:
	game._close()
	_finish("Подвезли · спор проигран")
	game.trips.menu()
