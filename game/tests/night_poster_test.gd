extends "res://tests/night_round_test.gd"

var walked:=0
var scenarios:={}


func _run_episode() -> void:
	venue=game.episodes.scenes.nightlife
	var poster=game.nights.poster
	var v=world.venues
	story.absolute_minute=2000.
	story._step_clock()
	game._close()
	await physics_frame
	game.trips.menu()
	_key(KEY_N)
	_check(game.panel=="afisha" and game.hud.choices.size()==7,"Афиша после пролога")
	if game.panel!="afisha":
		return
	_press(5)
	var listings:Array=poster._entries.duplicate(true)
	_check(listings.size()==37,"Все площадки на афише")
	var footpaths:=preload("res://world/kunis_night.gd").walks(true)
	for id:String in v.night_ids:
		var lot:Dictionary=v.anchors.entry(id)
		for lane:PackedVector2Array in footpaths:
			var entry:=Vector2(lot.point.x,lot.point.z)
			var nearest:=Geometry2D.get_closest_point_to_segment(entry,lane[0],lane[1])
			_check(entry.distance_to(nearest)>.86,"Свободный проход к двери "+id)
	var closed:=0
	for option:Dictionary in listings:
		if option.wait:
			closed+=1
			_check(v.schedule.is_open(option.id,option.when),"Начало смены "+str(option.id))
	_check(closed>0,"Афиша не показывает закрытый зал как открытый")
	_press(6)
	_check(poster._page==1,"Страницы")
	_press(7)
	_press(0)
	_check(story.target(game.player.position)=="door_club","Клуб Оли")
	for data:Dictionary in listings:
		if data.id==Account.CLUB:
			continue
		await _visit_hall(data.id)
	_check(walked==36 and scenarios.size()>=10,"Пешие входы %d, виды площадок %s"%[walked,scenarios])
	print("Афиша · ",checks," проверок, ",walked," через дверь, ",scenarios," · ошибок ",failures)


func _visit_hall(id:String) -> void:
	var v=world.venues
	var poster=game.nights.poster
	# Each location gets its own open shift. Travel, payment, access and
	# the final passage through the actual collision shapes are never mocked.
	game._close()
	var at:Vector3=v.address(id)
	var duration:=int(game.trips.travel_minutes(at))
	var open:int=1440+int(v.records[id].schedule.opens_minute)
	for day in 42:
		if v.schedule.is_open(id,open):
			break
		open+=1440
	story.absolute_minute=float(open+7-duration)
	story.read_minute=int(story.absolute_minute)
	game.minutes=fposmod(story.absolute_minute,1440.)
	game.trips.menu()
	_key(KEY_N)
	poster._select(id)
	if game.panel!="afisha":
		_check(false,"Не видно места "+id+" "+game.panel+" "+game.trips.reason())
		return
	_press(0)
	await physics_frame
	await physics_frame
	v.update()
	var actor=game.player
	var lot:Dictionary=v.anchors.entry(id)
	var target:String=story.target(actor.position)
	if target!=id or game.mode!="play":
		_check(false,"Остановка "+id+" "+target+" "+str(actor.position)+" "+str(at)+" "+game.mode+" "+game.panel)
		return
	_check(v.schedule.is_open(id,int(story.absolute_minute)),"Смена "+id)
	var old:int=game.infamy.ledger.balance("hero")
	var quote:int=v.schedule.quote(id,"entry",int(story.absolute_minute)).price
	story.interact(target)
	if game.panel!="venue_catalog" or not game.hud.choices.front().text.contains("Войти"):
		_check(false,"Нет входа "+id+" "+game.panel+" "+str(game.hud.choices.map(func(b):return b.text)))
		return
	_press(0)
	if game.mode!="play" or v._without_ticket(id):
		_check(false,"Не выдан билет "+id+" "+game.mode+" "+game.panel)
		return
	_check(old-game.infamy.ledger.balance("hero")==quote,"Цена "+id)
	Input.action_press("move_forward")
	var step:=0
	for j:int in 105:
		await physics_frame
		actor.walk(1./60.)
		v.update()
		step+=1
		if v.sessions.inside(id):
			break
	Input.action_release("move_forward")
	actor.stop()
	await physics_frame
	target=story.target(actor.position)
	if target!=id or not v.sessions.inside(id):
		_check(false,"Проход "+id+" "+target+" "+str(actor.position)+" дверь "+str(lot.door)+" угол "+str(lot.yaw))
		return
	story.interact(target)
	var ix:=-1
	var key:String=game.nights.KINDS[v.records[id].kind][0]
	if id.ends_with("sad_vinil"):
		key="У вертушки"
	var names:Array=game.hud.choices.map(func(b):return b.text)
	for index:int in names.size():
		if str(names[index]).contains(key):
			ix=index
			break
	if game.panel!="venue_activity" or ix<0:
		_check(false,"Нет игры "+id+" "+game.panel+" "+str(names))
		return
	_check(not world.state.has("map_venue"),"Снята метка у входа")
	_press(ix)
	if not venue.active():
		_check(false,"Сцена "+id+" "+game.mode)
		return
	_tick(3)
	var kind:String=venue.turn.id
	print(id," · ",step," · ",kind)
	scenarios[kind]=int(scenarios.get(kind,0))+1
	walked+=1
	_sites[id]=true
	_check(venue.book.venue==id,"Адрес внутри "+id)
	_release()
	_check(old-game.infamy.ledger.balance("hero")==quote,"Нет второго списания "+id)
	await process_frame

