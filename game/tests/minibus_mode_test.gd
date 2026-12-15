extends SceneTree

## Events enter through the game's real dispatch point. The host receives a
## receipt but never writes it to the street ledger during this test.
const Main:=preload("res://core/main.tscn")
const Entry:=preload("res://core/minibus/minibus.gd")
const Pose:=preload("res://tests/minibus_pose_test.gd")
const Motion:=preload("res://tests/minibus_motion_test.gd")
const DT:=1./30.
class MemorySlot extends "res://core/slot.gd":
	var checkpoint:={}
	func load_latest()->Dictionary:
		return checkpoint.duplicate(true)
	func write(snapshot:Dictionary)->bool:
		checkpoint=snapshot.duplicate(true)
		revision+=1
		return true
var game
var host:Entry
var callbacks:Array[Dictionary]=[]
var errors:=0
var steps:=0
var kinds:={}
var frames:=0
var original:={}
var _direction:=0
var _held:=false
var _report:={}


func _initialize()->void:
	_run.call_deferred()


func _check(valid:bool,title:String)->void:
	if valid:
		return
	errors+=1
	if errors<=15:
		push_error(title)


func _open(seed_number:int,visit:=0)->bool:
	original={"camera":game.get_viewport().get_camera_3d(),"mouse":Input.mouse_mode,
			"light":game.world._sun.visible,"hud":game.hud.visible,
			"slot":game.slot.revision,"minutes":game.minutes}
	var options:={"from":"brod","to":"sad","route":"23","passengers":Pose.CREW,"seed":seed_number,"visit":visit}
	var before:=JSON.stringify(options)
	var opened:bool=game.episodes.open("minibus",_done,options)
	_check(opened and host.active(),"Не удалось сесть")
	if not opened:
		return false
	_check(before==JSON.stringify(options),"Затронут список пассажиров")
	_check(not game.episodes.open("minibus",_done,options),"Повторная посадка при занятой камере")
	_check(game.mode=="minibus" and game.panel=="minibus","Идентификатор эпизода")
	_check(host.arena.camera.current and not game.hud.visible,"Камера салона и свободный HUD")
	_check(host.report().actors==7,"Пятеро пассажиров, водитель и Артём")
	_check(host.score.last==("minibus_return" if visit else "minibus_intro"),"Приветствие при посадке")
	_held=false
	_direction=0
	return true


func _check_back()->void:
	_check(not game.episodes.active() and not host.active(),"Окно остановлено")
	_check(not game.get_node_or_null("Minibus") and not game.get_node_or_null("MinibusTicket"),"Временные узлы сняты")
	_check(original.mouse==Input.mouse_mode,"Положение указателя")
	_check(original.camera==game.get_viewport().get_camera_3d(),"Возврат прежней камеры")
	_check(original.hud==game.hud.visible and original.light==game.world._sun.visible,"Возврат света и HUD")
	_check(original.slot==game.slot.revision and original.minutes==game.minutes,"Данные до расчёта хозяином игры")


func _done(receipt:Dictionary)->void:
	callbacks.append(receipt.duplicate(true))
	_check_back()
	_check(game.episodes.last==receipt and host.report()==receipt,"Совпадение отчётов")
	receipt.adjusted_by_owner=true
	_check(not game.episodes.last.has("adjusted_by_owner") and not host.report().has("adjusted_by_owner"),"Изоляция опубликованного результата")
	game._close()


func _send(event:InputEvent)->void:
	var id:=event.get_class()
	kinds[id]=int(kinds.get(id,0))+1
	game._unhandled_input(event)
	steps+=1


func _edge(code:Key,on:bool,repeat:=false)->void:
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=on
	e.echo=repeat
	_send(e)


func _key(code:Key)->void:
	_edge(code,true)
	_edge(code,false)


func _pad(code:JoyButton)->void:
	for on in [true,false]:
		var e:=InputEventJoypadButton.new()
		e.button_index=code
		e.pressed=on
		_send(e)


func _stick(axis:JoyAxis,value:float)->void:
	var e:=InputEventJoypadMotion.new()
	e.axis=axis
	e.axis_value=value
	_send(e)


func _touch(point:Vector2,on:bool,index:=1)->void:
	var e:=InputEventScreenTouch.new()
	e.index=index
	e.pressed=on
	e.position=point
	_send(e)


func _tap(point:Vector2)->void:
	_touch(point,true)
	_touch(point,false)


func _control()->void:
	var m:=host.ride.view
	var direction:=Motion.axis(m)
	if _direction!=direction:
		_stick(JOY_AXIS_LEFT_X,float(direction))
		_direction=direction
	if _held and not m.held:
		_edge(KEY_E,false)
		_held=false
	var choice:=Motion.key(m)
	match choice:
		"hold":
			_edge(KEY_E,true)
			_held=true
		"left":_pad(JOY_BUTTON_DPAD_LEFT)
		"right":_pad(JOY_BUTTON_RIGHT_SHOULDER)
		"act":
			match m.kind:
				"punch":
					_stick(JOY_AXIS_TRIGGER_RIGHT,1.)
					_stick(JOY_AXIS_TRIGGER_RIGHT,.0)
				"photo","wallet":
					_tap(Vector2(641,351))
				"song":_pad(JOY_BUTTON_A)
				_:_key(KEY_SPACE)


func _step(count:=1,use_controls:=false)->void:
	for j in count:
		if host.active() and host.ride.mode=="play" and use_controls:
			_control()
		game.episodes.step(DT)
		frames+=1


func _wait_for(state:String,use_controls:=false)->bool:
	for i in 460:
		if not host.active():
			break
		if host.ride.mode==state:
			_direction=0
			if _held:
				_held=false
				_edge(KEY_E,false)
			return true
		_step(1,use_controls)
	_check(false,"Не дождались "+state+" · "+str(host.report().get("state","?")))
	return false


func _close(outcome:String)->Dictionary:
	if not _wait_for("slip"):
		return {}
	_step(9)
	var old_size:=callbacks.size()
	var serial:=int(game.episodes.serial)
	_key(KEY_ENTER)
	game.episodes._finished({"outcome":"duplicate"},serial)
	_check(callbacks.size()==old_size+1,"Однократный расчёт")
	if callbacks.size()==old_size:
		return {}
	var receipt:Dictionary=callbacks.back()
	_check(receipt.outcome==outcome and game.mode=="play","Ожидался итог "+outcome)
	_report[outcome]=int(_report.get(outcome,0))+1
	return receipt


func _cancel_and_ride()->void:
	if not _open(44):
		return
	_pad(JOY_BUTTON_START)
	_check(host.ride.paused,"Пауза на посадке")
	_pad(JOY_BUTTON_DPAD_DOWN)
	_pad(JOY_BUTTON_A)
	_check(host.ride.help_is_on,"Упрощение в паузе")
	_pad(JOY_BUTTON_DPAD_DOWN)
	_pad(JOY_BUTTON_A)
	_check(not host.active() and callbacks.size()==1 and callbacks[0].left,"Отмена без поездки")
	if not _open(45):
		return
	_pad(JOY_BUTTON_Y)
	var receipt:=_close("arrived")
	_check(receipt.get("honest",false) and receipt.get("deeds",[1]).is_empty(),"Обычная поездка")
	if not _open(36):
		return
	var count:=callbacks.size()
	var serial:=int(game.episodes.serial)
	game.episodes.stop()
	game.episodes._finished({},serial)
	_check(callbacks.size()==count,"Остановка без расчёта")
	_check_back()
	game._close()


func _concert()->void:
	if not _open(41,1):
		return
	_tap(Vector2(640,310))
	_check(host.ride.mode=="aisle","Касание вступительного кадра")
	_stick(JOY_AXIS_LEFT_X,1.)
	_stick(JOY_AXIS_LEFT_X,.0)
	if not _wait_for("aisle"):
		return
	_check(host.ride.selected==1,"Соседнее место стиком")
	_pad(JOY_BUTTON_X)
	_check(host.ride.mode=="offer" and host.ride.party.attempts.is_empty(),"Предупреждение перед квакушкой")
	_pad(JOY_BUTTON_B)
	_check(host.ride.mode=="aisle" and host.ride.party.attempts.is_empty(),"Отказ от риска")
	_key(KEY_1)
	if not _wait_for("aisle"):
		return
	_key(KEY_H)
	_key(KEY_E)
	_step(8)
	var age:=host.ride.view.clock
	game.episodes.focus_lost()
	_step(46)
	_check(host.ride.paused and is_equal_approx(host.ride.view.clock,age),"Снятие фокуса останавливает игру")
	_key(KEY_P)
	_key(KEY_TAB)
	_check(host.ride.mode=="aisle","Можно прервать помощь")
	for i in 5:
		_key(KEY_SPACE)
		if not _wait_for("play"):
			return
		var r:=host.ride
		_check(r.view.kind==Entry.Ride.Party.TASKS[i],"Нарушена последовательность")
		if i==0:
			var p:=Vector2(642,309)
			_touch(p,true)
			var event:=InputEventScreenDrag.new()
			event.index=1
			event.position=p+Vector2(89,2)
			_send(event)
			_check(is_finite(host.keys.point),"Касание подноса")
			_touch(p,false)
			_check(not is_finite(host.keys.point),"Перетаскивание отпущено")
		if not _wait_for("aisle",true):
			return
		_check(host.ride.party.helped.size()==i+1,"Сосед принял помощь")
	_key(KEY_2)
	if not _wait_for("aisle"):
		return
	_key(KEY_E)
	_check(host.ride.mode=="present","Вручение Лидии")
	if not _wait_for("aisle"):
		return
	_check(host.report().sounds>20 and host.report().road>.0,"Слышны события в поездке")
	_key(KEY_F)
	var end:=_close("arrived")
	_check(end.get("bonus",-1)==560 and end.get("stars",0)==3,"Полная награда за концерт")
	_check(end.get("souvenir","")=="lida" and end.get("invitation",{}).get("id","")=="lida","Снимок и встреча после поездки")
	_check(end.get("stories",[]).size()==6 and end.get("honest",false),"Шесть историй о концерте")


func _purse(chair:int,seed_number:int,finish:String,play_well:bool)->void:
	if not _open(seed_number):
		return
	_key(KEY_E)
	if chair:
		_key(KEY_2)
		if not _wait_for("aisle"):
			return
	_key(KEY_Q)
	_edge(KEY_E,true)
	_edge(KEY_E,true,true)
	_step(2)
	_edge(KEY_E,false)
	_check(host.ride.committed(),"Риск подтверждён")
	_key(KEY_ESCAPE)
	_key(KEY_DOWN)
	_key(KEY_DOWN)
	_check(host.ride.paused and host.ride.choices==0,"Пауза при риске без отмены последствий")
	_key(KEY_ESCAPE)
	if play_well:
		if not _wait_for("aisle",true):
			return
		_key(KEY_Q)
		_check(host.ride.mode=="aisle" and host.ride.party.attempts.size()==1,"Одна попытка за место")
		_key(KEY_F)
	else:
		if not _wait_for("caught"):
			return
		if finish=="arrived":
			if not _wait_for("play") or not _wait_for("aisle",true):
				return
			_key(KEY_F)
	var result:=_close(finish)
	_check(not result.get("honest",true) and result.get("attempts",[]).size()==1,"Попытка сохранена")
	if result.is_empty():
		return
	var kept:bool=result.attempts[0].kept
	_check(kept==(finish=="arrived"),"Удержание кошелька")
	if kept:
		_check(result.loot==(0 if chair else 960),"Нулевая и положительная сумма")
	if not play_well:
		_check(result.witnesses.size()==3 and result.stories.size()==1,"Очевидцы и пересказ")
	if finish=="arrived" and not play_well:
		_check(result.fight=="won" and result.invitation.kind=="rematch","Победа в поединке и приглашение на реванш")


func _run()->void:
	game=Main.instantiate()
	game.slot=MemorySlot.new()
	root.add_child(game)
	game._begin(true)
	game.set_process(false)
	game.set_physics_process(false)
	if not game.episodes.scenes.has("minibus"):
		game.episodes.scenes["minibus"]=Entry.new(game)
	host=game.episodes.scenes["minibus"]
	_cancel_and_ride()
	_concert()
	_purse(1,41,"arrived",true)
	_purse(0,41,"arrived",true)
	_purse(0,42,"reported",false)
	_purse(0,41,"jailed",false)
	_purse(0,41,"arrived",false)
	_check(not host.active() and callbacks.size()==8,"Восемь итогов")
	if host.active():
		game.episodes.stop()
	game.queue_free()
	await process_frame
	await process_frame
	print("Маршрутка · ",steps," действий, ",frames," кадров, ",callbacks.size()," итогов · ",_report," · ",kinds)
	quit(errors)
