extends RefCounted

## Outdoor handoff. No modal menu is needed to knock or to return goods.
const Entry:=preload("res://sim/door_accounts.gd")
const EntryData:=preload("res://core/neighbors/neighbors.gd")
const Reach:=preload("res://core/interaction_reach.gd")
const SHOP:=Vector3(-1.74,.02,147.97)
const SECOND:=Vector3(-4.81,.02,144.93)
var game
var account:Entry
var site:Dictionary={}
var action:=""
var label:=""
var _scan_at:=Vector3.INF
var _next:=.0
var _check:=.0
var _bump:=.0
var _load:=.0
var _target:=""
var _was:=.0
var _turn:=""
var _locked:=false


func _init(owner) -> void:
	game=owner


func reset() -> void:
	account=null
	action=""
	label=""
	site={}
	_scan_at=Vector3.INF
	_next=.0
	_check=.0
	_load=.0
	_bump=.0
	_target=""
	_turn=""
	_was=.0
	_locked=false
	if is_instance_valid(game.player):
		game.player.carrying_set=false
		if is_instance_valid(game.player.visual):
			game.player.visual.set_meta("load_bump",.0)
			game.player.visual.set_meta("load_lower",.0)


func _bind() -> bool:
	if not game.friday or not game.friday.active or game.infamy==null:
		return false
	if account==null or not is_same(game.infamy,account.rep):
		reset()
		account=Entry.new(game.infamy)
	return true


func _door() -> EntryData:
	return game.episodes.scenes.neighbors


func carried() -> bool:
	return account!=null and not account.held().is_empty()


func prop() -> String:
	if not _bind() or game.driving:
		game.player.carrying_set=false
		return ""
	var item:=account.prop()
	game.player.carrying_set=not item.is_empty()
	game.player.lift_skill=game.infamy.grade("basket")
	return item


func _on_street() -> bool:
	if game.mode!="play" or not game.friday.room.is_empty() or game.driving or game.player.seated or game.visit_was_inside:
		return false
	if game.road.live() or not game.road.clear() or game.friday.conflict.serving_sentence():
		return false
	return game.player.visible and not game.episodes.active()


func step(dt:float) -> void:
	if not _bind():
		return
	if game.friday.room.is_empty() and not game.visit_was_inside:
		_door().street(dt)
	if not _on_street():
		action=""
		label=""
		site={}
		_scan_at=Vector3.INF
		return
	_handle(dt)
	if carried() and not busy():
		_check-=dt
		if _check<=.0:
			_check=.15
			if _watch():
				action=""
				label=""
				return
	_next-=dt
	var at:Vector3=game.player.global_position
	if _next<=.0 or _scan_at.distance_squared_to(at)>.048:
		refresh()


func _watch() -> bool:
	var walkers=game.friday.street_people
	if not is_instance_valid(walkers) or not game.road.state or not game.road.state.phase().is_empty():
		return false
	var at:Vector3=game.player.position
	for id:String in walkers.actors:
		var actor_info:Dictionary=walkers.actors[id]
		if actor_info.get("kind","")!="patrol" or walkers.reactions.active.has(id):
			continue
		var who:Node3D=actor_info.actor
		if not is_instance_valid(who) or not who.is_visible_in_tree() or who.position.distance_to(at)>5.5:
			continue
		if not Reach.clear(game.get_world_3d(),at,who.position):
			continue
		var coin:=account.question(id)
		if coin<0:
			continue
		who.set_meta("look_until",float(game.friday.absolute_minute)+(13. if coin==1 else 1.35))
		if coin==0:
			who.call("gesture","nod")
			game._save()
			continue
		var set_item:=account.held()
		if not game.road.state.check_set(id,set_item.owner,at,set_item.label):
			continue
		who.call("gesture","point")
		who.call("speaking",2.6,"curious")
		if not set_item.seen.has(id):
			set_item.seen.append(id)
		account.recognize()
		game.road._point=at
		game.road._clock=.0
		game.road._brace=.52
		game.road._touch=""
		game._rumble(.09,.07)
		game.sound.cue("patrol",-19.)
		game.keys._say(id,"Гражданин! Телевизор-то чей?","screen_patrol")
		game._save()
		return true
	return false


func refresh() -> void:
	label=""
	action=""
	site={}
	if not _bind() or not _on_street():
		return
	_next=.17
	_scan_at=game.player.global_position
	site=_door().nearest(_scan_at)
	var item:Dictionary=account.file.items.get("tv",{})
	if not item.is_empty():
		if carried() and _counter_at(_scan_at):
			action="pawn"
			label="Ломбард  ·  проверить «%s»"%item.label
			return
		if not site.is_empty() and carried() and (site.id==item.building or site.id=="hill_gate" and str(item.building).begins_with("hill")):
			label="Вернуть «%s»  ·  %s"%[item.label,item.name]
			action="return"
			return
		var auto=game.motor_pool.nearest(game)
		if auto:
			var id:=str(game.motor_pool.vehicles.find_key(auto))
			if item.place==id or carried():
				action="load"
				_target=id
				label=("Убрать «%s» в машину" if carried() else "Забрать «%s» из машины")%item.label
				return
	if not site.is_empty():
		label="Подъезд  ·  "+str(site.address) if site.id!="hill_gate" else "Пройти на улицы у рынка"
		action="visit"


func rain_start() -> bool:
	# A separate, playable checkpoint mid-errand. Use the actual household
	# record so the flat, model, owner and return route match on re-entry.
	if not _bind() or not _door().book.ensure(_door()._land()):
		return false
	var place:Dictionary=_door().book.houses.get("garden_00",{})
	if place.is_empty():
		return false
	var start:=Vector3(-1.78,.06,171.46)
	var space:PhysicsDirectSpaceState3D=game.get_world_3d().direct_space_state
	var free:=false
	for shift:float in [.0,-.74,.73,-1.43,1.56]:
		var top:=start+Vector3(shift,1.1,.0)
		var surface:=space.intersect_ray(PhysicsRayQueryParameters3D.create(top,top-Vector3.UP*2.,1))
		if surface.is_empty() or surface.normal.y<.81 or absf(surface.position.y)>.33:
			continue
		var p:Vector3=surface.position+Vector3.UP*.051
		if game.player.test_move(Transform3D(Basis.IDENTITY,p),Vector3.UP*.19):
			continue
		start=p
		free=true
		break
	if not free:
		start=game.motor_pool.YARD
	var f=game.friday
	f.absolute_minute=1238.
	f.started=true
	game.minutes=1238.
	f._step_clock()
	var home:=EntryData.Household.new(place,game.infamy,f.population,f.street_people,1238)
	var n:=mini(3,home.door_set.size()-1)
	if n<0:
		return false
	var item:=home.receiver(n)
	var face:=home.data(n)
	var seen:=[]
	var event:={"owner":face.id,"owner_name":face.name,"address":place.address,"seen":seen,
		"id":home.location(n),"model":item.model,"condition":item.condition,"caught":false}
	home.record_tv(n)
	home.result(event)
	account.begin(place.id)
	account.finish({"id":place.id,"address":place.address,"tv_event":event,"loot":item})
	game.player.position=start
	game.player.heading=atan2(start.x-SHOP.x,start.z-SHOP.z)
	game.player.visual.rotation.y=game.player.heading
	game.coat_wetness=.45
	game.dinner.state.wet_coat=.45
	game.player.visual.set_wetness(.45)
	game._update_props()
	return carried()


func _counter_at(at:Vector3) -> bool:
	for loc:Vector3 in [SHOP,SECOND]:
		if loc.distance_squared_to(at)<5.60 and Reach.clear(game.get_world_3d(),at,loc):
			return true
	return false


func _pawn_back(row:Dictionary) -> void:
	game._close()
	if not _bind():
		return
	if row.get("sold",false):
		var receipt:=account.sell(row)
		if not receipt.is_empty():
			game.money_gesture_left=.0
			game._update_props()
			game.sound.cue("earn",-16.)
			game.hud.message("«%s»   ·   +%d ₽"%[receipt.label,receipt.cash])
			game.friday.absolute_minute+=3.
		else:
			game.hud.message("Вещь осталась у тебя")
	else:
		game.sound.dialogue("tv_return",null)
	refresh()
	game._refresh_context()
	game._save()


func primary() -> String:
	if not action.is_empty() and _on_street():
		return "porch"
	return ""


func use() -> bool:
	if _load>.0:
		return true
	refresh()
	match action:
		"pawn":
			var terms:=account.counter_terms()
			if int(terms.get("cap",0))<=0:
				game.sound.dialogue("tv_full",null)
				game.hud.message("В кассе пусто. Заходи завтра")
			else:
				game.episodes.open("pawn",_pawn_back,terms)
			return true
		"return":
			var tv:=account.held()
			if not tv.is_empty() and account.back(tv.building):
				game.sound.cue("latch",-10.)
				game.hud.message("Вернул «%s»   ·   %s"%[tv.label,tv.name])
				game._update_props()
				game._save()
				refresh()
				return true
		"load":
			if _target.is_empty() or not game.motor_pool.vehicles.has(_target):
				return false
			game.player.stop()
			_load=.68
			_turn=_target
			_locked=true
			game.sound.cue("latch",-11.)
			return true
		"visit":
			var opt:=site.duplicate()
			opt.pick=bool(account.file.get("pick",false))
			opt.busy_hands=not account.file.items.get("tv",{}).is_empty() or str(game.player.visual._prop_kind) in ["parcel","jacket","crew_bag"]
			game.player.stop()
			game.player.set_crouched(false)
			account.begin(opt.id)
			if game.episodes.open("neighbors",_back,opt):
				label=""
				action=""
				return true
	return false


func _back(row:Dictionary) -> void:
	var receipt:=account.finish(row)
	_scan_at=Vector3.INF
	_next=.0
	site={}
	game._close()
	game.reset_camera=true
	var life=game.friday
	var minutes:=clampi(int(row.get("minutes",0)),0,600)
	if minutes>0:
		life.absolute_minute+=minutes
		game.minutes=fposmod(life.absolute_minute,1440.)
		life._step_clock()
	if not receipt.is_empty():
		var people:Dictionary=row.get("callers",{})
		if not people.is_empty() or receipt.tasks>0:
			var person:="" if people.is_empty() else str(people.keys().back())
			game.dares.contact("knocks",person,game.player.position,[],{"house":receipt.id,"knocks":people.size(),"tasks":receipt.tasks,"people":people})
		var cash:=int(receipt.change)
		var news:=str(receipt.news)
		if cash!=0:
			game.sound.cue("pay",-15.)
			news+=("  ·  " if news!="" else "")+"%+d ₽"%cash
		if news!="":
			game.hud.message(news)
		if receipt.tv:
			_bump=.45
			game.player.set_crouched(false)
			var info=_door().book.houses.get(receipt.id,{})
			if not info.is_empty():
				var v:Vector3=info.normal
				game.player.visual.rotation.y=atan2(-v.x,-v.z)
				game.player.heading=game.player.visual.rotation.y
	game._update_props()
	game._save()
	game._publish_qa()


func _handle(dt:float) -> void:
	var hero=game.player
	if _load>.0:
		hero.stop()
		var vehicle=game.motor_pool.vehicles.get(_turn)
		if not is_instance_valid(vehicle) or not vehicle.visible or hero.position.distance_to(vehicle.position)>3.08:
			_load=.0
			_locked=false
			hero.visual.set_meta("load_lower",.0)
			return
		var v:Vector3=vehicle.position-hero.position
		hero.visual.rotation.y=lerp_angle(hero.visual.rotation.y,atan2(-v.x,-v.z),1.-exp(-dt*15.))
		_load=maxf(.0,_load-dt)
		hero.visual.set_meta("load_lower",sin(PI*_load/.68))
		if _locked and _load<=.29:
			_locked=false
			if account.shift(_turn):
				game.sound.cue("belt",-9.)
				game._rumble(.09,.05)
				game._update_props()
				game._save()
				refresh()
	if carried():
		var velocity:Vector3=hero.velocity
		var speed:=Vector2(velocity.x,velocity.z).length()
		if _bump<=.0 and hero.is_on_wall() and _was-speed>2.5:
			var loss:=account.harm(_was-speed)
			_bump=.52
			game._rumble(.19,.08)
			game.sound.cue("latch",-9.)
			if loss>0:
				game._update_props()
				game.hud.message("Корпус  −%d%%"%loss)
		_was=speed
	else:
		_was=.0
	if _bump>.0:
		_bump=maxf(.0,_bump-dt)
		hero.visual.set_meta("load_bump",_bump*1.8)


func busy() -> bool:
	return _load>.0


func input(event:InputEvent) -> bool:
	if game.mode!="play" or not game.friday.active or game.road.live():
		return false
	if busy():
		return event.is_pressed() and not event.is_action_pressed("pause")
	if event.is_echo() or not event.is_pressed():
		return false
	if event.is_action_pressed("porch") or (event is InputEventJoypadButton and event.button_index==JOY_BUTTON_RIGHT_STICK and not action.is_empty()):
		if not use():
			game.hud.message("Подойди к двери жилого дома")
		return true
	if not carried():
		return false
	if (event.is_action_pressed("transport") or event.is_action_pressed("act") and game.context=="car") and action=="load":
		return use()
	for blocked:String in ["stage_bar","stage_pop","provoke","scooter","races","jump","crouch","transport"]:
		if event.is_action_pressed(blocked):
			game.hud.message("Руки заняты  ·  N у машины или двери")
			return true
	return false


func report() -> Dictionary:
	if account==null:
		return {}
	var tv:Dictionary=account.file.items.get("tv",{})
	return {"id":site.get("id",""),"label":label,"action":action,"pick":account.file.get("pick",false),
		"tv":tv,"visits":account.file.count,"result":account.file.last,"favor":account.file.favor.keys(),"load":_load}

