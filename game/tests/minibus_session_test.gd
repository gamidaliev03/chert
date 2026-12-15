extends SceneTree

## Repeat entries in a single instance. Reference checks are independent of
## the editor's shader and resource caches, which legitimately stay warm.
const Mode:=preload("res://tests/minibus_mode_test.gd")
const Entry:=Mode.Entry
const DT:=1./19.
var game
var host:Entry
var results:={}
var errors:=0
var refs:Array[WeakRef]=[]
var released:=0
var frames:=0
var biggest:=0
var last:={}


func _initialize()->void:
	_run.call_deferred()


func _check(ok:bool,reason:String)->void:
	if ok:
		return
	errors+=1
	if errors<=13:
		push_error(reason)


func _finish(report:Dictionary)->void:
	results[report.outcome]=int(results.get(report.outcome,0))+1
	var json:=JSON.stringify(report)
	var raw:Variant=JSON.parse_string(json)
	if raw is Dictionary:
		biggest=maxi(biggest,json.to_utf8_buffer().size())
		_check(raw.passengers.size()==5 and raw.outcome==report.outcome,"Итог переносится между сохранениями")
		_check(json.find("Object#")==-1 and json.find("Texture")==-1,"Снимок не попал в сохранение")
		last=raw
	else:
		_check(false,"Итог должен быть словарём")
	game._close()


func _press(code:Key)->void:
	for down in [true,false]:
		var ev:=InputEventKey.new()
		ev.keycode=code
		ev.physical_keycode=code
		ev.pressed=down
		game._unhandled_input(ev)


func _until(mode:String)->bool:
	for i in 392:
		if not host.active():
			break
		if host.ride.mode==mode:
			return true
		game.episodes.step(DT)
		frames+=1
	_check(false,"Задержка на переходе "+mode)
	return false


func _next(journey:int)->void:
	var passengers:=Mode.Pose.CREW.duplicate(true)
	if journey%2==0:
		passengers[4]={"id":"sanya","role":"neighbor","cash":journey}
	var memory:="Встречались в рейсе "+str(journey)
	passengers[4].remember=memory
	var direct:bool=(journey%2)==0
	var kind:=journey%6
	var config:={"from":"brod" if direct else "bereg","to":"bereg" if direct else "brod",
		"passengers":passengers,"visit":journey,"seed":40+(journey%2)+int(kind==4),"route":str(40+journey)}
	last.clear()
	if not game.episodes.open("minibus",_finish,config):
		_check(false,"Повторный вход "+str(journey))
		return
	for object:Variant in [host.ride,host.ride.party,host.keys,host.hud,host.score,host.layer,host.arena,
			host.arena.camera,host.arena.picture,host.arena.tools,host.arena.cabin,host.arena.road,
			host.arena.cast,host.arena.road.stops]:
		refs.append(weakref(object))
	var names:={}
	for actor in host.arena.cast.riders:
		refs.append(weakref(actor))
		_check(not names.has(actor.name),"Дубль персонажа")
		names[actor.name]=true
	_check(names.size()==7,"За рулём и на стульях ровно семь человек")
	_check(host.report().deeds.is_empty() and host.report().loot==0,"Касса нового рейса пуста")
	_press(KEY_SPACE)
	_press(KEY_5)
	if not _until("aisle"):
		return
	_check(host.report().remember==memory,"Чужие воспоминания между рейсами")
	var id:="sanya" if direct else "rita"
	_check(host.report().person==id,"Прежний фотограф не остался в салоне")
	match kind:
		0:
			_press(KEY_F)
		1:
			_press(KEY_Q)
			_press(KEY_E)
			game.episodes.focus_lost()
			_check(host.ride.paused and host.ride.committed(),"Фокус при риске")
			game.episodes.stop()
			_check(last.is_empty(),"Сброс не вызвал расчёт")
			game._close()
			return
		2:
			_press(KEY_Q)
			_press(KEY_E)
		3:
			_press(KEY_E)
			if not _until("play") or not _until("aisle"):
				return
			_press(KEY_E)
			_press(KEY_TAB)
			_press(KEY_F)
		4:
			_press(KEY_Q)
			_press(KEY_E)
		5:
			_press(KEY_ESCAPE)
			_press(KEY_UP)
			_press(KEY_E)
			_check(last.get("left",false),"Возврат с начальной остановки")
			return
	if not _until("slip"):
		return
	for tick in 6:
		game.episodes.step(DT)
	_press(KEY_E)
	var expected:String=["arrived","","reported","arrived","jailed",""][kind]
	_check(last.get("outcome","")==expected,"Другая развязка в рейсе "+str(journey))
	_check(last.get("bonus",-1)==(60 if kind==3 else 0),"Сумма не переносится между поездками")
	_check(last.get("to","")==config.to and int(last.get("visit",-1))==journey,"Текущая остановка в результате")
	if kind==3:
		_check(last.stories.size()==1 and last.invitation.id=="galya","Знакомая с прошлого рейса")


func _run()->void:
	var rounds:=18
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and args[0].is_valid_int():
		rounds=clampi(int(args[0]),6,120)
	game=Mode.Main.instantiate()
	game.slot=Mode.MemorySlot.new()
	root.add_child(game)
	game._begin(true)
	game.set_process(false)
	game.set_physics_process(false)
	if not game.episodes.scenes.has("minibus"):
		game.episodes.scenes["minibus"]=Entry.new(game)
	host=game.episodes.scenes["minibus"]
	await process_frame
	await process_frame
	var baseline:=get_node_count()
	var before:=int(game.slot.revision)
	var warm:=0
	for i in rounds:
		_next(i)
		if host.active():
			_check(false,"Рейс остался активным после выхода")
			game.episodes.stop()
			game._close()
		await process_frame
		await process_frame
		var alive:=0
		for ref:WeakRef in refs:
			if ref.get_ref()!=null:
				alive+=1
			else:
				released+=1
		refs.clear()
		_check(alive==0,"После выхода удержано объектов "+str(alive))
		_check(game.get_viewport().get_camera_3d()==game.camera and game.hud.visible,"Фокус на прежней камере и HUD")
		_check(game.slot.revision==before,"Случайное сохранение")
		var nodes:=get_node_count()
		if i==5:
			warm=nodes
		elif i>5:
			_check(nodes<=warm,"Растёт дерево сцены "+str(nodes-warm))
	print("Сессия · ",rounds," рейсов, ",released," освобождённых объектов, ",frames," кадров, ",
		baseline," → ",warm," → ",get_node_count()," узлов, отчёт до ",biggest," байт, ",results)
	game.queue_free()
	await process_frame
	await process_frame
	quit(errors)
