extends RefCounted
## The festival minibus lands at marked stops on the pavement. An ordinary
## route across town never overwrites a mission, a vehicle or its passengers.
const Edges:=preload("res://sim/blocks.gd")
const Board:=preload("res://ui/routes.gd")
const LOCAL:={
	"center":["Центр   ·   рынок и знакомые",Vector3(19.2,.04,63.9),-1.33],
	"wheel":["Ярмарка   ·   колесо обозрения",Vector3(65.20,.36,226.40),2.96],
	"park":["Парк   ·   самокат с трамплина",Vector3(52.,.04,204.53),0.],
	"dash":["Садовая   ·   забег с Лёхой",Vector3(2.42,.04,208.6),0.],
	"office":["Подстанция   ·   начальник",Vector3(-9.,.04,144.82),0.],
	"club":["«Полночь»   ·   Оля",Vector3(-11.,.04,80.80),0.],
	"station":["Автостанция   ·   набережная",Vector3(2.42,.04,32.44),.10],
	"home":["Садовая, 12   ·   домой",Vector3(-8.1,.04,208.39),0.],
	"quay":["Заречье   ·   Часовая площадь",Vector3(-92.,32.34,-96.5),-.51],
}
const NEIGHBORHOOD:={
	"lemon":["Лимонадная   ·   киоск",Vector3(-134.,27.59,-106.54),.0],
	"lookout":["Смотровая   ·   река",Vector3(-100.,32.14,-93.1),-2.42],
	"bridge":["Солнечный мост   ·   спуск",Vector3(-45.,20.24,-98.65),PI],
	"courts":["Старые дворы   ·   у лавок",Vector3(-80.,1.12,71.),-.67],
	"cooperative":["Артельный двор",Vector3(-156.5,12.31,151.65),.08],
	"workshop":["Литейные мастерские",Vector3(-310.,15.5,276.),0.],
	"rail":["Электричка   ·   платформа",Vector3(38.4,-.09,126.),-1.5],
	"pasture":["Павильоны   ·   пастух",Vector3(53.2,.42,256.23),PI],
	"stores":["Конный двор   ·   торговый центр",Vector3(43.9,1.5,131.),-1.57],
}
const PAGE_NAMES:=["Город","Районы","По краю"]
const PAGES:=["Куда подбросить?","Ещё по городу","Прямой рейс"]
const INTRO:=[
	"Санёк едет порожняком. В Броде подвозит бесплатно.",
	"Выбирай улицу. Личные машины остаются на своих местах.",
	"За посылки едет Санёк, ты едешь за компанию. Все города доступны сразу."
]
var game
var cabin:=false
var last_stop:=""
var blocks:=Edges.new()
var page:=0
var offer:Dictionary={}
var ids:Array=[]
var featured:=""
var board:Control
var _past_border:=false
var _inside:=false
var _border_warn:=.0
var _road_seconds:=.0
var _outside_time:=.0
var _arrival_guard:=.0
var _reenter:=Vector3.ZERO
var _halted:=false


func _init(host) -> void:
	game=host


func reason() -> String:
	var life=game.friday
	if not life.active:
		return "Эта остановка работает в режиме истории."
	if game.driving or game.visit_was_inside or not life.room in ["","home","office","club"]:
		return "Сначала выйди на улицу."
	if game.get("nights")!=null and game.nights.walk.active():
		return "С подносом только пешком."
	if game.player.seated or not game.player.visible:
		return "Сначала встань со своего места."
	if game.street_games.gates():
		return "Во время заезда маршрут закрыт. Через меню заезда можно снять разметку."
	if life.conflict.active() or life.conflict.serving_sentence() or life.conflict.hero_dead() or life.conflict.hero_collapse_pending():
		return "Сначала закончи текущее дело."
	if life.region!=null:
		var r=life.region
		if r.in_transit() or r.rotor.riding() or r.freight.riding() or r.lost.inspecting_yard:
			return "Сначала закончи поездку или вернись во двор."
		if not r.state.get("task",{}).is_empty():
			return "Сначала закончи доставку или отмени её в журнале."
		if r.pursuit!=null and not r.pursuit.tracks.is_empty():
			return "Водитель не остановится, пока за тобой едут."
	return ""


func reset() -> void:
	cabin=false
	blocks=Edges.new()
	page=0
	last_stop=""
	_past_border=false
	_inside=false
	_border_warn=.0
	_road_seconds=.0
	_outside_time=.0
	_arrival_guard=.0
	_halted=false
	offer.clear()
	ids.clear()
	board=null


func terrain_node():
	var life=game.friday
	return life.region.regions if life.region!=null else life.landscape


func _here() -> Vector3:
	return game.friday.rooms.door(game.friday.room) if not game.friday.room.is_empty() else game.player.position


func _priority() -> String:
	var life=game.friday
	if life.campaign.progress.intro=="active":
		return "office" if life.campaign.progress.employed else ("home" if life._ready_for_saturday() else "club")
	if life.region==null:
		return ""
	var r=life.region
	var wanted:Dictionary={}
	var serial=r.get("serial")
	if serial!=null and serial.rules.data.tracked:
		wanted=serial.fulldestination()
	if wanted.is_empty():
		wanted=r.marker()
	if wanted.is_empty() or not wanted.at.is_finite() or absf(wanted.at.z)>7000.:
		return ""
	var to:Vector3=wanted.at
	for id:String in ["office","home","club"]:
		if game._flat_distance(LOCAL[id][1],to)<1.6:
			return id
	offer.next=["По делу   ·   "+str(wanted.name).left(29),to,.0]
	return "next"


func menu(which:=0) -> void:
	if game.panel!="city_link":
		cabin=false
	if not game.friday.active:
		return
	if game.mode=="play" and game.get("nights")!=null and game.nights.walk.active():
		game.nights.walk.leave_prompt()
		return
	var blocker:=reason()
	if not blocker.is_empty():
		if game.mode=="modal":
			game._close()
		game.hud.message(blocker)
		return
	var life=game.friday
	var land=terrain_node()
	blocks.fit(land)
	page=clampi(which,0,2)
	offer.clear()
	var story:=""
	if page==0:
		offer=LOCAL.duplicate()
		var invitation:String=game.cabin.meeting.title()
		if invitation!="":
			offer.quay=["Заречье   ·   "+invitation,LOCAL.quay[1],LOCAL.quay[2]]
		story=_priority()
		ids=LOCAL.keys()
		if story!="":
			if story=="next":
				ids.erase("club")
			else:
				ids.erase(story)
			ids.insert(1,story)
	elif page==1:
		offer=NEIGHBORHOOD.duplicate()
		ids=offer.keys()
	else:
		ids=Edges.HUBS.duplicate()
		ids.append_array(["brod_pier","advokatura_pier","villages"])
		for id:String in ids:
			if id=="villages":
				offer[id]=["Малые поселения   ·   15 мест",Vector3.INF,0.]
				continue
			var spot:Vector3=land.stop(id if id in Edges.STATIONS else id+"_station")
			var view:=.12
			if id=="brod":
				spot=LOCAL.station[1]
			elif id in Edges.STATIONS:
				view=PI
			else:
				spot+=Vector3(.7,0.,2.6)
				view=.60
			offer[id]=[blocks.names[id],spot,view]
	featured=story
	var subtitle:=INTRO[page] as String
	if game.hud.touch:
		subtitle+=" Коснись номера на схеме."
	else:
		subtitle+=" A и D листают, 0 открывает край."
	_display(PAGES[page],subtitle,story)


func _display(title:String,info:String,story:String) -> void:
	var rows:=[]
	var points:=[]
	var here:=Edges.from3(_here())
	var land=terrain_node()
	for key:String in ids:
		var stop:Array=offer[key]
		var label:String=stop[0]
		if key==story and key!="next":
			label="По сюжету   ·   "+label.get_slice("   ·   ",0)
		var destination:=Edges.from3(stop[1])
		var minutes:=travel_minutes(stop[1]) if destination.is_finite() else 0
		if cabin and destination.is_finite() and game._flat_distance(_here(),stop[1])<10.:
			label=label.get_slice("   ·   ",0)+"   ·   ты здесь"
		elif minutes>0:
			label+="   ·   %d мин"%minutes
		rows.append([label,go.bind(key)])
		points.append({"id":key,"label":str(stop[0]).trim_prefix("По делу   ·   ").get_slice("   ·   ",0),"at":destination,"story":key==story})
	rows.append(["Остаться здесь",game._close])
	var city:=blocks.district(here)
	if cabin:
		info="Выбери остановку. В салоне можно помочь соседям или устроить переполох."
		if not game.hud.touch:
			info+=" F — сразу доехать."
	game._open("city_link",city.to_upper()+("    /    В САЛОНЕ" if cabin else "    /    САНЁК НА СВЯЗИ"),title,info,rows)
	board=Board.new()
	game.hud.add_panel_content(board)
	var geo:=[]
	if page<2:
		var field:=Rect2(-203,-167,340,466) if page==0 else Rect2(-400,-179,565,514)
		geo=land.brod_streets(field)
		geo.append_array(game.world.street_footprints)
	board.install(self,points,here,geo,game.hud.choices)


func villages(group:=0) -> void:
	if not reason().is_empty() or game.panel!="city_link":
		return
	offer.clear()
	ids=[]
	var land=terrain_node()
	page=3+clampi(group,0,2)
	var from:=(page-3)*5
	var names:=0
	for key:String in blocks.names:
		if key in Edges.HUBS or key in Edges.STATIONS:
			continue
		names+=1
		if names<=from or names>from+5:
			continue
		var at:Vector3=land.stop(key+"_station")+Vector3(.7,0.,2.6)
		offer[key]=[blocks.names[key],at,1.34]
		ids.append(key)
	ids.append_array(["villages","hub"])
	offer.villages=["Другие посёлки   ·   %d/3"%(page-2),Vector3.INF,.0]
	offer.hub=["Города и причалы",Vector3.INF,.0]
	_display("В гости за город","Пять остановок за раз. A и D листают посёлки.","")


func toggle() -> void:
	if game.panel!="city_link" or game.mode!="modal":
		return
	if not cabin and game.cabin.blocker()!="":
		var reason:String=game.cabin.blocker()
		game._close()
		game.hud.message(reason)
		return
	cabin=not cabin
	if page>=3:
		villages(page-3)
	else:
		menu(page)
	game.sound.cue("choose",-17.)


func input(event:InputEvent) -> bool:
	if game.mode!="modal" or game.panel!="city_link" or event.is_echo():
		return false
	if event is InputEventKey and event.pressed and event.physical_keycode==KEY_N:
		game.nights.poster.open()
		return true
	if event is InputEventKey and event.pressed and event.physical_keycode==KEY_B:
		toggle()
		return true
	if event is InputEventKey and event.pressed and event.physical_keycode in [KEY_0,KEY_KP_0]:
		menu(2)
		return true
	var hop:=0
	if event.is_action_pressed("move_left"):
		hop=-1
	if event.is_action_pressed("move_right"):
		hop=1
	if hop!=0:
		if page>=3:
			villages(posmod(page-3+hop,3))
		else:
			menu(posmod(page+hop,3))
		return true
	return false


func travel_minutes(to:Vector3,with_passengers:=true) -> int:
	var dist:float=game._flat_distance(_here(),to)
	if dist<600.:
		return clampi(ceili(dist/41.)+2,3,15) if with_passengers and cabin and dist>=10. else 0
	return ceili(dist/156.)+3


func _floor(terrain,where:Vector3) -> Vector3:
	var y:float=terrain.height_at(where.x,where.z)
	if where.z< -13.:
		y=maxf(y,preload("res://world/riverback.gd").sample(where.x,where.z))
	var solid:PhysicsDirectSpaceState3D=game.get_world_3d().direct_space_state
	var cast:=PhysicsRayQueryParameters3D.create(Vector3(where.x,y+1.28,where.z),Vector3(where.x,y-1.34,where.z),1)
	var footing:=solid.intersect_ray(cast)
	if footing.is_empty() or footing.normal.y<.74:
		return Vector3.INF
	return footing.position+Vector3.UP*.055


func _landing(terrain,at:Vector3) -> Vector3:
	var body:CharacterBody3D=game.player
	var shape:=CapsuleShape3D.new()
	shape.height=1.67
	shape.radius=.311
	var probe:=PhysicsShapeQueryParameters3D.new()
	probe.shape=shape
	probe.exclude=[body.get_rid()]
	probe.collision_mask=body.collision_mask
	var world:PhysicsDirectSpaceState3D=game.get_world_3d().direct_space_state
	for gap:float in [.0,.65,1.14,1.81,2.71,3.61]:
		for i in (1 if gap==0. else 8):
			var point:=_floor(terrain,at+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8.)*gap)
			if not point.is_finite():
				continue
			probe.transform=Transform3D(Basis.IDENTITY,point+Vector3.UP*.914)
			if world.intersect_shape(probe,1).is_empty():
				return point
	return Vector3.INF


func go(id:String,ride_time:=-1) -> void:
	if not offer.has(id) or not reason().is_empty() or game.panel!="city_link":
		return
	if id=="villages":
		villages(0 if page==2 else posmod(page-2,3))
		return
	if id=="hub":
		menu(2)
		return
	var life=game.friday
	var actor=game.player
	var terrain=terrain_node()
	var stop:Array=offer[id]
	var at:Vector3=stop[1]
	var from:Vector3=actor.position
	var minutes:=travel_minutes(at) if ride_time<0 else ride_time
	if cabin and ride_time<0:
		game.cabin.city(id,at,minutes)
		return
	var heading:float=stop[2]
	terrain.follow(at,true)
	var hall:bool=life.region!=null and life.region.venues.records.has(id)
	if hall:
		life.region.venues.anchors.follow(at)
	var place:=Vector3.INF
	if id=="next":
		# Stop outside the interaction cylinder and face the requested person.
		# The player always chooses how to answer, even on a direct trip.
		for k:int in [0,1,-1,2,-2,3,-3,4]:
			var dir:=Vector3.BACK.rotated(Vector3.UP,PI*.25*k)
			var candidate:=_floor(terrain,at+dir*3.55)
			if candidate.is_finite():
				var test:=_landing(terrain,candidate)
				if test.is_finite() and game._flat_distance(test,at)>1.25 and game._flat_distance(test,at)<6.0:
					var cast:=PhysicsRayQueryParameters3D.create(test+Vector3.UP*1.34,at+Vector3.UP*1.28,1)
					if game.get_world_3d().direct_space_state.intersect_ray(cast).is_empty():
						place=test
						break
	if not place.is_finite():
		place=_landing(terrain,at)
	if not place.is_finite():
		terrain.follow(from if life.room=="" else _here(),true)
		if hall:
			life.region.venues.anchors.follow(_here())
		game._close()
		game.hud.message("Здесь нет места для высадки. Выбери соседнюю улицу.")
		return
	if id=="next":
		heading=atan2(place.x-at.x,place.z-at.z)
	game.scooter.drop(game)
	game.street_games.clear()
	game.dialogue.stop(game)
	game.fx.reset()
	actor.stop()
	actor.position=place
	actor.set_crouched(false)
	actor.heading=heading
	actor.visual.rotation.y=heading
	actor.pitch=.12 if id=="quay" else (-.1 if id=="lookout" else (-.04 if id in ["yar","plyos","tumannyi_log","bereg"] else -.217))
	actor.velocity=Vector3.ZERO
	game.turn_help=0.
	game.footpath.reset()
	game.safe_feet=place
	game.reset_camera=true
	game.dinner.state.erase("chosen_street")
	if life.region!=null:
		life.region.state.erase("brod_destination")
		if hall:
			life.region.state.map_venue=id
	if not life.room.is_empty():
		life.rooms.open(life.room,true)
	life.room=""
	life.started=true
	_inside=true
	_halted=false
	_past_border=false
	_outside_time=.0
	_arrival_guard=1.3
	_border_warn=.0
	game._close()
	if minutes>0:
		life.absolute_minute+=float(minutes)
		game.minutes=fposmod(life.absolute_minute,1440.)
		life._step_clock()
		if game.mode!="play" or life._resolve_critical_health():
			game._save()
			return
	game._follow_camera(.016)
	game._update_marker()
	game.sound.cue("latch",-13.)
	game._save()
	last_stop=id
	if id in ["dash","park"]:
		game.street_games.stage(0 if id=="dash" else 6)
		game.hud.notice.get_parent().hide()
	else:
		game.hud.message({
			"center":"Рынок. У ларька тележка. E — везти товар.",
			"office":"Подстанция. Начальник ждёт в кабинете.",
			"wheel":"Дядя Сева продаёт билеты на один круг.",
			"club":"У Оли всегда есть пять минут и пятьсот рублей.",
			"quay":game.cabin.meeting.arrival() if id=="quay" and not game.cabin.meeting.card().is_empty() else "Часовая площадь. Сзади смотровая. Направо спуск к мосту.",
			"next":"На месте. "+str(stop[0]).trim_prefix("По делу   ·   "),
			"station":"За рестораном начинается набережная.",
			"home":"Мама дома. Салат тоже."
		}.get(id,str(stop[0])+("   ·   В пути %d мин"%minutes if minutes>0 else "")))
	game._publish_qa()


func _road_permission() -> void:
	_past_border=true
	_halted=false
	_road_seconds=.0
	_outside_time=.0
	game._close()
	game.hud.message("Загородная дорога. В следующем районе снова будут остановки.")


func back_inside() -> void:
	if _halted and _reenter.is_finite() and _reenter.length_squared()>.01 and not game.driving:
		game.player.heading=atan2(-_reenter.x,-_reenter.z)
		game.player.visual.rotation.y=game.player.heading
		game.reset_camera=true
	_halted=false
	_arrival_guard=1.
	_outside_time=.0
	game._close()


func _call_bus(which:int) -> void:
	_halted=false
	menu(which)


func _transfer(was:Vector3,now:Vector3) -> void:
	# Stop at the last actual point on the street. An explicit "out of
	# town" choice keeps the full country backroads open for this trip.
	var district:=blocks.district(Edges.from3(was))
	var marker:=game.friday.marker() as Dictionary
	var next:=_priority()
	var actor=game.player
	_reenter=was-now
	_reenter.y=.0
	if _reenter.length_squared()<.000005:
		var aim:Vector2=blocks.towns[blocks.closest(Edges.from3(was))]
		_reenter=Vector3(aim.x-was.x,.0,aim.y-was.z)
	_reenter=_reenter.normalized()
	_halted=true
	if game.driving:
		game.car.position=was
		game.car.reset_motion()
		game.sound.transport_speed(.0,true)
		actor.position=was
		game._open("city_gate","ВЫЕЗД    /    "+district.to_upper(),"Конец квартала",
			"Дальше трасса. Можно проехать до следующего города на машине. Для прямого рейса выйди из машины и вызови Санька.",
			[["Продолжить на машине",_road_permission],["Остаться в городе",back_inside]])
		return
	game.scooter.drop(game)
	actor.position=was
	actor.stop()
	var rows:=[]
	if next!="" and not marker.is_empty():
		rows.append(["К заданию   ·   "+str(marker.name).left(24),_to_next])
	rows.append(["По Солнечному Броду",_call_bus.bind(0)])
	rows.append(["Города и посёлки",_call_bus.bind(2)])
	rows.append(["Вернуться в квартал",back_inside])
	rows.append(["Пойду за город сам",_road_permission])
	game._open("city_gate","ПОСЛЕДНЯЯ ОСТАНОВКА    /    "+district.to_upper(),"Дальше за город",
		"Здесь кончаются дома. Санёк может подкинуть прямо к делу или довезти до другого города. Пешком отсюда далеко.",rows)


func _to_next() -> void:
	menu(0)
	if game.panel=="city_link" and featured!="":
		go(featured)


func border(dt:float,was:Vector3) -> void:
	var life=game.friday
	if not life.active or not life.room.is_empty() or game.visit_was_inside or game.player.seated or game.street_games.gates():
		return
	var land=terrain_node()
	if not is_instance_valid(land):
		return
	blocks.fit(land)
	var now:Vector3=game.player.position
	if now.y< -3. or absf(now.z)>7650. or absf(now.x)>9200.:
		return
	_border_warn=maxf(0.,_border_warn-dt)
	_arrival_guard=maxf(0.,_arrival_guard-dt)
	var p:=Edges.from3(now)
	var distance:=blocks.probe(p)
	if _past_border:
		_road_seconds+=dt
		if distance>8. and _road_seconds>1.3:
			_past_border=false
		else:
			return
	if life.region!=null:
		var r=life.region
		if r.in_transit() or r.rotor.riding() or r.freight.riding() or r.lost.inspecting_yard or r.leisure.fishing:
			_outside_time=.0
			_arrival_guard=1.25
			return
		if not r.state.get("task",{}).is_empty() or (r.pursuit!=null and not r.pursuit.tracks.is_empty()):
			return
	if life.conflict.active() or life.conflict.serving_sentence() or life.conflict.hero_dead() or life.conflict.hero_collapse_pending():
		return
	if distance>=.0:
		_inside=true
		_outside_time=.0
		if distance>9. or _arrival_guard>.0 or _border_warn>0. or was.distance_squared_to(now)<.00002:
			return
		# Only announce a real exit, never a join within two overlapping blocks.
		var ray:=Edges.from3(was).direction_to(p)
		if blocks.probe(p+ray*11.)<.0 and distance<7.5:
			game.hud.message("Конечная через %d м. Дальше загородная дорога."%ceili(distance))
			_border_warn=8.
		return
	if _arrival_guard>.0:
		return
	_outside_time+=dt
	if _inside and blocks.probe(Edges.from3(was))>=.0 and game._flat_distance(was,now)<1.5:
		_inside=false
		_transfer(was,now)
		return
	# Old saves can already be on an empty stretch. Offer a lift once,
	# without rewriting their coordinates or consuming a ticket.
	if _outside_time>3. and not game.driving and game.player.is_on_floor() and reason().is_empty():
		_past_border=true
		_road_seconds=.0
		_transfer(now,now)
