extends RefCounted

const Equipment := preload("res://world/leisure_equipment.gd")
const CATALOG := "res://world/data/leisure_play.json"
const FILM := "leisure_brod_ekran"
const FRAMES := ["Пересменка у депо","Отец Санька в пиджаке","Затылок и куртка Санька"]
var _service: WeakRef
var venues:
	get:
		return _service.get_ref()
var game
var district
var plans: Dictionary
var state: Dictionary
var rig: Equipment
var rig_id := ""
var geometry := {}


func _init(service) -> void:
	_service=weakref(service)
	game=service.game
	district=service.district
	plans=JSON.parse_string(FileAccess.get_file_as_string(CATALOG))
	state=service.schedule.data.get_or_add("leisure_play",{"session":{},"records":{},"gallery":{}})


func inside(id: String) -> bool:
	if not is_instance_valid(venues.anchors):
		return false
	if not geometry.has(id):
		geometry[id] = venues.anchors.entry(id)
	var lot: Dictionary = geometry[id]
	if lot.is_empty():
		return false
	var p: Vector3 = (game.player.position-Vector3(lot.door)).rotated(Vector3.UP,-float(lot.yaw))
	return absf(p.x)<2.93 and p.z < -.53 and p.z > -5.50 and absf(p.y)<1.58


func start(id: String, ticket: String, staff: String) -> void:
	_drop_rig()
	state.session={"id":id,"ticket":ticket,"staff":staff,"step":0,"score":0,"tries":0,
		"start":_time(),"last":-100.0,"reel":"chronicle"}
	var plan: Dictionary=plans[id]
	var rows: Array=[["Выйти к площадке",game._close],["Закончить визит",leave]]
	var instructions := {
		"cinema":"Выбери катушку, пройди к отметке у свободного стула. Сядь клавишей E и сними экран вторым нажатием, когда нужный человек появится в кадре. У стола справа принимают кадр для отца Санька.",
		"aim":"Выбери левую или правую отметку. Нажми E, когда движущийся снаряд будет в светлом окне на табло. Три броска.",
		"balance":"Встань на левую или правую отметку и перенеси вес клавишей E, пока индикатор в светлом окне. Три попытки.",
		"rhythm":"Встань на одну из двух отметок и сыграй три акцента клавишей E. Светлая полоса на табло отмечает момент вступления.",
		"helm":"На табло показан нужный борт. Поменяй стойку физически, нажми E при совмещении модели с зелёным створом. Три поворота.",
		"scope":"Подойди к просмотровому месту. Когда на приборе покажется искомый сигнал, зафиксируй его клавишей E.",
		"observe":"Обойди три подписанных образца. Выбери тот, который подходит под описание, и нажми E рядом с ним.",
		"course":"Дойди до трёх отмеченных мест и отметься на каждой клавишей E. Иди в объявленном порядке.",
	}
	if id==FILM:
		rows=[["Поставить районную хронику",_reel.bind("chronicle")],["Поставить транспортный журнал",_reel.bind("transport")],["Уйти",leave]]
	var body:=str(plan.brief)+"\n"+str(instructions[plan.mechanic])
	var old: Dictionary=state.records.get(id,{})
	if not old.is_empty():
		body+="\nС прошлого раза: "+str(old.last_line)
	game._open("venue_activity",str(venues.records[id].name),str(plan.title),body,rows)
	update()
	game._save()


func _reel(reel: String) -> void:
	if state.session.get("id")!=FILM:
		return
	state.session.reel=reel
	state.session.start=_time()
	game._close()
	game._save()


func _time() -> float:
	return float(district.friday.absolute_minute)


func update() -> void:
	var session: Dictionary=state.session
	if session.is_empty():
		_drop_rig()
		return
	var id: String=session.id
	if not inside(id) or not district.friday.room.is_empty():
		leave(false)
		return
	if not is_instance_valid(rig) or rig_id!=id:
		_drop_rig()
		var lot: Dictionary=venues.anchors.entry(id)
		rig=Equipment.new()
		venues.anchors.add_child(rig)
		rig.position=lot.door
		rig.rotation.y=lot.yaw
		rig.furnish(plans[id])
		rig_id=id
	var plan: Dictionary=plans[id]
	var mode: String=plan.mechanic
	var step:=int(session.step)
	match mode:
		"cinema":
			if session.has("seat"):
				var chair: Vector3=rig.to_global(Equipment.CHAIRS[int(session.seat)])
				if game.player.position.distance_to(chair) > .42:
					session.erase("seat")
					game.camera.make_current()
				else:
					game.player.visual.call("pose",0.0,true,0.0)
					rig.watch(int(session.seat))
			var frame:=_frame(session)
			rig.show_frame(frame)
			rig.caption.text="РАЙОННАЯ ХРОНИКА" if session.reel=="chronicle" else "ТРАНСПОРТНЫЙ ЖУРНАЛ"
			if session.has("photo"):
				rig.caption.text="Кадр в Чёртофоне · стол передачи справа"
		"scope":
			var target:=_frame(session)
			rig.caption.text=str(plan.targets[target])
			rig.highlight(target)
		"observe":
			rig.caption.text="Выбери подходящий образец"
		"course":
			rig.caption.text="Контроль %d · %s" % [step+1,plan.targets[step]]
			rig.highlight(step)
		_:
			var location:=_station()
			var side:=mini(1,maxi(0,location))
			rig.set_meter(_meter(session),_target(step,side))
			var line: String=plan.targets[step]
			if mode=="helm":
				line="ЛЕВЫЙ БОРТ" if step%2==0 else "ПРАВЫЙ БОРТ"
			rig.caption.text="%d/3   %s   ·   Баллы %d" % [step+1,line,int(session.score)]


func _meter(session: Dictionary) -> float:
	var elapsed:=maxf(0.0,_time()-float(session.start))
	return .5+.5*sin(elapsed*1.38)


func _target(step: int, side: int) -> float:
	var targets: Array=[.27,.55,.73]
	return float(targets[step]) if side==0 else 1.0-float(targets[step])


func _frame(session: Dictionary) -> int:
	var frame:=posmod(floori((_time()-float(session.start))/3.8),3)
	if session.get("id")==FILM and session.get("reel")=="transport" and frame==1:
		return 0
	return frame


func _station() -> int:
	if not is_instance_valid(rig):
		return -1
	var local: Vector3=rig.to_local(game.player.position)
	var best:=1.03*1.03
	var chosen:=-1
	for n in Equipment.PLACES.size():
		var point:Vector3=Equipment.PLACES[n]
		var dist:=local.distance_squared_to(point)
		if dist<best:
			best=dist
			chosen=n
	return chosen


func near() -> String:
	if not state.session.is_empty() and _station()>=0 and inside(state.session.id):
		return str(state.session.id)
	return ""


func prompt() -> String:
	var session:Dictionary=state.session
	if session.is_empty() or _station()<0:
		return ""
	var mode:String=plans[session.id].mechanic
	var spot:=_station()
	if mode=="cinema":
		if spot==2 and (session.has("photo") or not state.gallery.is_empty()):
			return "E   ·   Передать снимок для отца"
		if spot==2:
			return "E   ·   Узнать, куда передать кадр"
		return "E   ·   Снять экран с этого места" if session.get("seat",-1)==spot else "E   ·   Сесть в выбранный ряд"
	if mode=="course" or mode=="observe":
		return "E   ·   "+str(plans[session.id].targets[spot])
	if mode=="scope":
		return "E   ·   Зафиксировать наблюдение"
	return "E   ·   Участвовать с "+("левой отметки" if spot==0 else "правой отметки") if spot!=2 else "E   ·   Условия и результат"


func act() -> bool:
	var session:Dictionary=state.session
	var slot:=_station()
	if session.is_empty() or slot<0 or not inside(session.id):
		return false
	var id:String=session.id
	var plan:Dictionary=plans[id]
	var mode:String=plan.mechanic
	var step:=int(session.step)
	if mode=="cinema":
		if slot==2:
			if state.gallery.is_empty():
				game.hud.message("Сначала сними экран со стула в первом или заднем ряду.")
			else:
				_delivery()
		elif int(session.get("seat",-1))!=slot:
			game.player.position=rig.to_global(Equipment.CHAIRS[slot])
			game.player.visual.rotation.y=rig.rotation.y
			game.player.stop()
			session.seat=slot
			game.hud.message("Ты сел. E — снять экран, шаг в сторону — встать.")
			game._save()
		else:
			_take_photo(session,slot)
		return true
	if mode in ["aim","rhythm","helm","balance"] and slot==2:
		game._open("venue_rules",str(venues.records[id].name),plan.title,plan.brief+"\nЛевая и правая метки — попытка клавишей E, светлая полоса даёт очко.",[["Продолжить",game._close],["Закончить визит",leave]])
		return true
	if _time()-float(session.last)<.7:
		return true
	session.last=_time()
	session.tries=int(session.tries)+1
	game.player.visual.call("gesture","give")
	match mode:
		"course":
			if slot!=step:
				session.step=0
				game.hud.message("Другая отметка. Возвращайся к первой.")
			else:
				session.step=step+1
				game.hud.message("Отмечено: "+str(plan.targets[slot]))
			if int(session.step)==3:
				_finish(maxi(1,6-int(session.tries)),3,plan.memento+" · маршрут пройден, отметок: "+str(session.tries))
				return true
		"observe","scope":
			var answer:=slot if mode=="observe" else _frame(session)
			var won:=answer==int(plan.get("answer",0))
			_finish(int(won),1,plan.memento+" · "+("опознано: " if won else "ошибочная запись: ")+str(plan.targets[answer]))
			return true
		_:
			var accurate:=absf(_meter(session)-_target(step,slot))<=.105
			if mode=="rhythm":
				rig.play_signal(step)
			if mode=="helm":
				accurate=accurate and slot==step%2
			session.score=int(session.score)+int(accurate)
			session.step=step+1
			if int(session.step)==3:
				_finish(int(session.score),3,plan.memento+" · %d удачных из 3." % int(session.score))
				return true
			game.hud.message("Есть! Следующая попытка." if accurate else "Мимо. Осталась следующая попытка.")
	update()
	game._save()
	return true


func _take_photo(session: Dictionary, place: int) -> void:
	var frame:=2 if place==1 else _frame(session)
	var stamp:=str(frame)
	var previous:Dictionary=state.gallery.get(stamp,{})
	state.gallery[stamp]={"frame":frame,"minute":int(_time()),"sent":previous.get("sent",false)}
	session.photo=frame
	game.player.visual.call("hold","phone")
	game.player.visual.call("gesture","give")
	game._save()
	_photo(frame,false)


func gallery() -> void:
	var rows: Array=[]
	for id: String in state.gallery:
		var frame:=int(id)
		rows.append([FRAMES[frame],_photo.bind(frame,true)])
	rows.append(["Назад",game._phone])
	game._open("venue_gallery","ЧЁРТОФОН","Кадры из кино", "Снимки хранятся после выхода из зала.", rows)


func _photo(frame: int, in_phone: bool) -> void:
	var photo: Dictionary=state.gallery[str(frame)]
	var line: String= [
		"Автобус у ворот. Слева кто-то машет, но лица не разобрать.",
		"У двери молодой отец Санька. Рукава пиджака закрывают пальцы.",
		"Кадр заняла чужая куртка. Санёк узнает затылок даже со спины.",
	][frame]
	var rows: Array=[["В галерею",gallery]] if in_phone else [["Убрать Чёртофон",game._close]]
	game._open("venue_photo","ЧЁРТОФОН · ГАЛЕРЕЯ",FRAMES[frame],line+("\nПередан семье." if photo.sent else ""),rows)
	var image:=TextureRect.new()
	image.texture=Equipment.PICTURES[frame]
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.custom_minimum_size=Vector2(260,125)
	game.hud.add_panel_content(image)


func _delivery() -> void:
	var rows: Array=[]
	for key: String in state.gallery:
		var frame:=int(key)
		if not bool(state.gallery[key].sent) or int(state.session.get("photo",-1))==frame:
			rows.append([FRAMES[frame],_send.bind(frame)])
	rows.append(["Вернуться в зал",game._close])
	game._open("venue_print","ЭКРАН НАД ГАРАЖАМИ","Стол киномеханика","Какой кадр передать отцу Санька? Киномеханик пошлёт выбранный кадр с твоим именем.",rows)


func _send(frame: int) -> void:
	if state.session.get("id")!=FILM or _station()!=2 or (state.gallery[str(frame)].sent and int(state.session.get("photo",-1))!=frame):
		return
	state.gallery[str(frame)].sent=true
	game.sound.speak("cinema_reply_"+str(frame))
	var lines:=["«Автобус мой, а где я?»","«Да это ж я. Пиджак у брата взял. Вернуть-то я его вернул».","«Я-то на сцене был. Ты мне собственного сына с затылка прислал!»"]
	_finish(int(frame==1),1,"Ответ отца Санька: "+str(lines[frame]))


func _finish(score: int, max_score: int, message: String) -> void:
	var session:Dictionary=state.session
	var id:String=session.id
	var entry:Dictionary=state.records.get_or_add(id,{"plays":0,"best":0})
	entry.plays=int(entry.plays)+1
	entry.best=maxi(int(entry.best),score)
	entry.last_line=message
	entry.last_score=score
	entry.ticket=session.ticket
	district.friday.population.observe("leisure_result",id,int(_time()),[str(session.staff)],{"score":score,"ticket":session.ticket,"result":message})
	state.session={}
	_drop_rig()
	game._open("venue_result",str(venues.records[id].name),str(plans[id].title),message+"\nПосещений с результатом: %d. Лучший результат: %d/%d."%[entry.plays,entry.best,max_score],[["Закончить визит",game._close]])
	game._save()


func leave(close_panel := true) -> void:
	state.session={}
	_drop_rig()
	if close_panel:
		game._close()
	game._save()


func _drop_rig() -> void:
	if is_instance_valid(rig):
		if is_instance_valid(rig.audio):
			rig.audio.stop()
		if is_instance_valid(rig.seat_camera) and rig.seat_camera.current:
			game.camera.make_current()
		rig.hide()
		rig.queue_free()
	rig=null
	rig_id=""
