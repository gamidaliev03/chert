extends "res://tests/serial_play_test.gd"

## Real map buttons, H → B → 1 → seat tasks → F → E → H → 9 → E.
## Only the slot and sound player are substituted by the shared test game.
const Meeting:=preload("res://core/minibus/appointment.gd")
const Fare:=preload("res://sim/minibus/fare.gd")
const Rider:=preload("res://core/minibus/minibus.gd")
const Motion:=preload("res://tests/minibus_motion_test.gd")
const Portable:=preload("res://core/portable.gd")
const DT:=1./30.
var ride:Rider
var door:Meeting
var guest_count:=0
var frames:=0
var gestures:=0
var _direction:=0
var _held:=false
var _refs:Array[WeakRef]=[]
var _money:=0


func _edge(code:Key,on:bool)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=on
	if on and code>=KEY_1 and code<=KEY_9 and game.mode=="modal" and game.panel=="city_link":
		game.hud._input(e)
	else:
		game._unhandled_input(e)
	gestures+=1


func _tap(code:Key)->void:
	_edge(code,true)
	_edge(code,false)


func _axis(direction:int)->void:
	if direction==_direction:
		return
	if _direction!=0:
		_edge(KEY_A if _direction<0 else KEY_D,false)
	if direction!=0:
		_edge(KEY_A if direction<0 else KEY_D,true)
	_direction=direction


func _touch(point:Vector2,down:bool,index:=0)->void:
	var e:=InputEventScreenTouch.new()
	e.position=point
	e.pressed=down
	e.index=index
	game._unhandled_input(e)
	gestures+=1


func _pad(button:JoyButton,on:bool)->void:
	var e:=InputEventJoypadButton.new()
	e.pressed=on
	e.button_index=button
	game._unhandled_input(e)
	gestures+=1


func _chase(target:String,solve:=false)->bool:
	for i in 520:
		if not ride.active():
			break
		if ride.ride.mode==target:
			_axis(0)
			if _held:
				_edge(KEY_E,false)
				_held=false
			return true
		if solve and ride.ride.mode=="play":
			var m:=ride.ride.view
			_axis(Motion.axis(m))
			if _held and not m.held:
				_edge(KEY_E,false)
				_held=false
			match Motion.key(m):
				"hold":
					_edge(KEY_E,true)
					_held=true
				"left": _tap(KEY_A)
				"right": _tap(KEY_D)
				"act": _tap(KEY_E)
		game.episodes.step(DT)
		frames+=1
	_check(false,"Недоступно "+target+" после "+str(ride.report().get("state","")))
	return false


func _bus(kind:String)->bool:
	_tap(KEY_H)
	_check(game.panel=="city_link","Остановка")
	_tap(KEY_B)
	_check(game.trips.cabin,"Клавиша салона")
	_tap(KEY_1)
	if not ride.active():
		_check(false,"Поездка "+str(game.mode))
		return false
	_tap(KEY_SPACE)
	if kind=="rematch":
		var chair:=-1
		for i in 5:
			if ride.ride.party.people[i].reaction=="fight" and ride.ride.party.people[i].id!="sanya":
				chair=i
				break
		if chair<0:
			_check(false,"Пассажир с подушкой")
			return false
		_tap(KEY_1+chair)
		if not _chase("aisle"):
			return false
		_tap(KEY_Q)
		_tap(KEY_E)
		if not _chase("caught") or not _chase("play") or not _chase("aisle",true):
			return false
	else:
		for i in (4 if kind=="concert" else 1):
			_tap(KEY_E)
			if not _chase("play") or not _chase("aisle",true):
				return false
	_tap(KEY_F)
	if not _chase("slip"):
		return false
	for j in 12:
		game.episodes.step(DT)
	var receipt:=ride.ride.receipt.duplicate(true)
	_tap(KEY_E)
	_check(not ride.active() and game.mode=="play","На конечной "+kind)
	if door.card().get("kind")!=kind:
		_check(false,"Приглашение после рейса "+str(receipt.get("invitation")))
		return false
	_check(receipt.invitation.id==door.card().id,"Тот же попутчик")
	var row:=door.card()
	_check(row.until==Meeting.Ticket.midnight(game.infamy.now()),"Срок до полуночи")
	_check(int(row.serial)==game.cabin.report().count,"Билет с номером")
	print("Из салона ",kind," ",row.id," #",row.serial," до ",row.until)
	return true


func _at_clock()->bool:
	_tap(KEY_H)
	if game.panel!="city_link":
		_check(false,"Подъезд к часам "+str(game.trips.reason()))
		return false
	_check(game.trips.ids[8]=="quay" and str(game.trips.offer.quay[0]).contains(door.title()),"Кнопка девять")
	_tap(KEY_9)
	for i in 5:
		await physics_frame
		story.advance(1./60.)
		game._refresh_context()
	_check(game.trips.last_stop=="quay","Остановка Часовая площадь")
	if not door.at_stop():
		_check(false,"Попутчик не пришёл "+str(door.report()))
		return false
	_check(game.context==door.KEY,"Живой контекст "+str(game.context))
	_check(game.player.global_position.distance_to(door.pin())<door.DIST,"До гостя рукой подать")
	_check(door.pair.active_guest.visible and door.pair.active_guest.get_meta("clock_id")==door.card().id,"Личность гостя")
	_check(story._street_point(door.ADDRESS).is_equal_approx(door.pin()),"Адрес на карте М")
	_check(not story.street_people.actors.has(door.card().id),"Нет второго прохожего")
	_check(not game.people.has(door.card().id) or not game.people[door.card().id].is_visible_in_tree(),"Нет двойника в ресторане")
	guest_count+=1
	return true


func _reserve()->void:
	var id:String=door.card().id
	var raw:=door.card().duplicate()
	var cash:int=game.infamy.ledger.balance("hero")
	game.council.visitors["test"]={"info":{"id":id}}
	door.update(DT)
	_check(not door.at_stop() and door.notice.contains("горсовете"),"Не перебиваем приём в совете")
	game.council.visitors.erase("test")
	door.update(DT)
	_check(door.at_stop(),"Гость вернулся")
	story.street_people._reserved[id]=true
	door.update(DT)
	_check(not door.at_stop(),"Уже занят в главе")
	story.street_people._reserved.erase(id)
	door.update(DT)
	_check(door.at_stop(),"Место после главы")
	door.card().until=game.infamy.now()
	door.update(DT)
	_check(not door.at_stop() and door.report().renew,"Приглашение истекло")
	game._refresh_context()
	_tap(KEY_E)
	_check(door.at_stop() and int(door.card().until)==int(raw.until),"Перенос на текущий день")
	_check(game.infamy.ledger.balance("hero")==cash,"Перенос бесплатный")


func _reload(expect:String)->bool:
	game._save()
	var packed:=Portable.archive(game.slot.checkpoint)
	var original:=door.card().duplicate(true)
	var imported:=Portable.unpack(packed)
	if imported.is_empty():
		_check(false,"Перенос сохранения "+expect+" "+str(game.slot.checkpoint.dinner.infamy.story.get("seats",{}).get("square")))
		return false
	game.saved=imported
	game._resume()
	story=game.friday
	world=story.region
	serial=world.serial if world!=null else null
	door=game.cabin.meeting
	ride=game.episodes.scenes.minibus
	await process_frame
	await physics_frame
	for i in 4:
		if game.mode=="play":
			story.advance(1./60.)
	game._refresh_context()
	_check(door.card().get("kind","")==expect and door.card().get("id","")==original.get("id",""),"Старый билет после переноса")
	return true


func _finish(kind:String)->bool:
	var before:Vector3=game.player.global_position
	var now:float=story.absolute_minute
	var wallet:int=game.infamy.ledger.balance("hero")
	var jobs:int=game.infamy.ledger.balance("jobs")
	var current:=door.card().duplicate()
	var pos:int=game.episodes.serial
	_tap(KEY_E)
	if game.mode!=Meeting.Play.ID:
		_check(false,"Действие на площади "+kind+" "+str(game.mode)+" "+str(game.context)+" "+str(door.report()))
		return false
	var show:Meeting.Play=game.episodes.host
	var run:=show.run
	for item:Variant in [show.scene,show.scene.folks,show.scene.folks.active_guest,run,show.board,show.band,show.keys]:
		_refs.append(weakref(item))
	_check(show.scene.folks.active_guest.get_meta("clock_id")==current.id and not door.at_stop(),"Один попутчик")
	_check(not game.player.visible and show.scene.camera.current,"Только один Артём")
	_check(show.report().voice.begins_with("minibus_"),"Живая реплика")
	game.episodes.focus_lost()
	for i in 5:
		game.episodes.step(.1)
	_check(run.paused and run.time==.0,"Остановка при потере фокуса")
	_tap(KEY_P)
	if kind=="tea":
		_tap(KEY_F)
		_check(not game.episodes.active() and door.card()==current or int(door.card().get("attempts",-2))==0,"Выход без оплаты")
		_check(game.infamy.ledger.balance("hero")==wallet and is_equal_approx(story.absolute_minute,now),"Отказ без трат")
		door.update(.4)
		game._refresh_context()
		_tap(KEY_E)
		show=game.episodes.host
		if not show:
			_check(false,"Не получилось вернуться к самовару")
			return false
		run=show.run
		_tap(KEY_H)
		_touch(Vector2(615,419),true)
	elif kind=="rematch":
		_pad(JOY_BUTTON_DPAD_RIGHT,true)
		_pad(JOY_BUTTON_A,true)
	else:
		_tap(KEY_E)
	var count:=0
	while run.state=="play" and count<1281:
		if kind=="concert" and run.due<run.melody.size() and run.scheduled(run.due)-run.clock<.015:
			var lane:int=run.melody[run.due]
			_tap([KEY_A,KEY_E,KEY_D][lane])
		game.episodes.step(DT)
		frames+=1
		count+=1
	if kind=="tea":
		_touch(Vector2(615,419),false)
	elif kind=="rematch":
		_pad(JOY_BUTTON_DPAD_RIGHT,false)
		_pad(JOY_BUTTON_A,false)
	if run.state!="won":
		_check(false,"Итог "+kind+" "+str(show.report()))
		return false
	for j in 27:
		game.episodes.step(DT)
	var r:=show.report()
	_check(r.contacts.max_feet<.008 and r.contacts.max_palms<.012,"Зазоры "+str(r.contacts))
	var pay:=run.tender
	var claim:=run.result()
	var identity:=str(door.card().id)
	_tap(KEY_E)
	_check(not game.episodes.active() and game.mode=="play" and game.player.visible,"Управление после "+kind)
	_check(game.player.global_position.is_equal_approx(before),"Нет сдвига на площади")
	_check(door.card().is_empty(),"Погашенное приглашение")
	var purse:int=game.infamy.ledger.balance("hero")
	var after:int=game.infamy.ledger.balance("jobs")
	_check(purse-wallet==pay and jobs-after==pay,"Один перевод от ярмарки "+kind)
	var duration:int=Meeting.Ticket.DURATION[kind]
	_check(is_equal_approx(story.absolute_minute-now,duration),"Минуты "+kind)
	var fare:=Fare.new(game.infamy,story.population)
	_check(fare.memory(identity)==Meeting.Ticket.RETURN[kind],"Память в следующей поездке")
	_check(fare.history.papers.back().kind=="clock_"+kind,"Рассказ водителю")
	game.episodes._finished(claim,pos+1)
	_check(Meeting.Ticket.settle(fare.history,game.infamy,claim).is_empty() and game.infamy.ledger.balance("hero")==purse,"Повторная квитанция")
	_money+=pay
	print("Площадь ",kind," ",identity," ",run.score,"/1000, ",pay," ₽, ",duration," мин. Контакт ",r.contacts)
	return true


func _run_episode()->void:
	ride=game.episodes.scenes.minibus
	door=game.cabin.meeting
	await physics_frame
	await physics_frame
	game.player.global_position=story.rooms.door("home")+Vector3(.0,.07,1.33)
	for kind:String in ["tea","concert","rematch"]:
		if not _bus(kind) or not await _at_clock():
			return
		if kind=="tea":
			_reserve()
			if not await _reload(kind):
				return
		if not await _finish(kind):
			return
		await process_frame
		await physics_frame
	if not await _reload(""):
		return
	for ref:WeakRef in _refs:
		_check(ref.get_ref()==null,"Сцена не отпущена")
	var h:=door._data()
	_check(int(h.square.visits)==3 and h.square.best.size()==3,"Три записи, нет повтора")
	print("У часов · ",guest_count," гостей, ",gestures," нажатий, ",frames," кадров, ",_money," ₽, ошибок ",failures)
