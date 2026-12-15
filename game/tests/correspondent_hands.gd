extends "res://tests/serial_play_test.gd"

## Long form regression of the physical paper route. Includes the option to
## take the same decisions via the original dialogue shortcuts.
## godot --headless --path game --fixed-fps 60 --script res://tests/correspondent_hands.gd
const Exchange := preload("res://core/correspondent/exchange.gd")
const Issue := preload("res://core/correspondent/issue.gd")
const Carry := preload("res://core/correspondent/carry.gd")
const Report := preload("res://core/correspondent/report.gd")
const Parcel := preload("res://core/correspondent/parcel.gd")
var _gestures := 0
var _highest := 0.
var _places := 0
var _town := ""
var _frames := 0
var _scales := []
var _lens: Camera3D
var _street := Transform3D.IDENTITY
var _hero := Transform3D.IDENTITY
var _near := .0
var _fov := .0
var _stamp := ""
var _revision := 0
var _touch := false


func _run_episode() -> void:
	await super._run_episode()
	if failures:
		return
	_lens = game.camera
	var towns := OS.get_cmdline_user_args()
	for id: String in serial.tour.NEWS:
		if not towns.is_empty() and id not in towns:
			continue
		_town = id
		_touch = bool(_places & 2)
		var crooked := bool(_places & 1)
		serial.select_town(id)
		var job: Dictionary = serial.tour.data.jobs[id]
		var before := int(serial.rules.cash())
		var desk := await _visit_exchange("desk")
		if not desk:
			return
		if _places<2:
			# A cancelled gesture must leave no trace in the mission or the save.
			_tap(desk,"take")
			_advance(desk,7)
			_key(desk,KEY_ESCAPE)
			_check(game.mode=="play" and serial.rules.stamp()==_stamp and int(game.slot.revision)==_revision, "Можно передумать "+id)
			_restored()
			await process_frame
			desk = await _visit_exchange("desk")
		_verify(desk, 320 if _places<2 else 74)
		_finish(desk,false)
		_check(job.phase=="show" and serial.rules.cash()==before, "За вещь не заплатили "+id)
		_restored()
		await process_frame
		_carried(true)
		var show := await _visit_exchange("show")
		if not show:
			return
		_advance(show,35)
		_check(game.mode=="correspondent" and game.panel=="serial_field", "Автоматический вход без меню "+id)
		if failures:
			return
		var report := serial.assignment_view as Report
		_key(report,KEY_ESCAPE)
		_check(game.mode=="correspondent" and game.panel=="serial_talk", "Вышли на место вручения")
		show = _active()
		if not show:
			return
		_verify(show,50)
		_check(game.panel=="serial_talk","Повторный старт только по команде "+id)
		if crooked:
			_key(show,KEY_2)
		else:
			_key(show,KEY_TAB)
			_check(game.mode=="modal" and game.panel=="serial_talk", "Реплики доступны "+id)
			_press(2)
			if not _submit():
				return
		_check(job.phase=="return" and serial.rules.cash()==before, "Нет надбавки за короткую сцену "+id)
		await process_frame
		_carried(true)
		var neighbour := await _visit_exchange("return")
		if not neighbour:
			return
		_verify(neighbour,128)
		_finish(neighbour,crooked)
		_restored()
		_carried(false)
		if crooked:
			_check(job.phase=="credit" and job.kept and not job.debt.is_empty(), "Предмет остался у героя "+id)
			await process_frame
			var editor := await _visit_exchange("credit")
			if not editor:
				return
			_verify(editor,72)
			_finish(editor,false)
			_check(not job.refusal.is_empty() and game.panel=="serial_refusal", "Отклик редакции "+id)
			_check(serial.rules.cash()==before, "За присвоение не заплатили "+id)
		else:
			_check(job.phase=="desk" and job.paid and game.panel=="serial_published", "Выпуск готов "+id)
			_check(serial.rules.cash()==before+serial.tour.REWARD, "Гонорар начислен один раз "+id)
		var issue := game.hud.overlay.get_node_or_null("NewspaperFrontPage") as Issue
		_check(issue!=null and issue._town==id,"Первая полоса "+id)
		if issue and _places<4:
			issue._process(.10)
			issue._process(.10)
			issue._process(.10)
			var destination := issue._next
			_key(issue,KEY_E)
			_check(game.mode=="play" and serial.tour.town()==destination, "Прямой маршрут из номера "+id)
		else:
			game._close()
		await process_frame
		_check(not game.find_child("NewspaperExchange",true,false), "Предмет убран со сцены "+id)
		if failures:
			return
		_places+=1
		print("✓ ",id,"  ·  ",("коснуться" if _touch else "нажать"),"  ·  ",("в карман" if crooked else "вернуть"))
	print("Руки · %d населённых мест · %d кадров · %d жестов · погрешность масштаба %.8f" % [_places,_frames,_gestures,_highest])


func _visit_exchange(phase: String) -> Exchange:
	await _visit()
	_street = _lens.global_transform
	_near = _lens.near
	_fov = _lens.fov
	_stamp = str(serial.rules.stamp())
	_revision = int(game.slot.revision)
	_hero = game.player.visual.global_transform
	_scales = []
	var voice := str(serial._scene().speaker)
	var resident: Node3D = serial.cast.cast[voice]
	for person: Node3D in [game.player.visual,resident]:
		for limb: Node3D in person.get("_arms") + person.get("_elbows"):
			_scales.append([limb,limb.scale])
	game._act()
	var view := _active()
	if not view:
		return null
	_check(view.phase==phase and view.target==_town,"Сцена "+_town+" "+phase)
	var suffix := "paper" if phase=="credit" else str(Parcel.MODES[_town])
	_check(str(view._item.name)=="Loan_"+suffix and view._item.get_child_count()>0,"Настоящий предмет "+suffix)
	_check(view._item.get_world_3d()==game.get_world_3d() and view._actor==resident, "Сосед из города "+_town)
	return view


func _active() -> Exchange:
	for element in game.hud.overlay.get_children():
		if element is Exchange and element.is_visible_in_tree() and not element._closing:
			element.set_process(false)
			return element
	_check(false,"Нужна интерактивная передача "+_town+" "+game.mode+" "+game.panel)
	return null


func _restored() -> void:
	_check(_lens.global_transform.is_equal_approx(_street) and _lens.near==_near and _lens.fov==_fov,"Камера после передачи "+_town)
	_check(game.player.visual.global_transform.is_equal_approx(_hero), "Герой вернулся "+_town)


func _advance(view: Exchange, count: int) -> void:
	for i in count:
		if not is_instance_valid(view) or view._closing:
			return
		view._process(1./30.)
		_frames+=1


func _verify(view: Exchange, count: int) -> void:
	_advance(view,count)
	_check(serial.rules.stamp()==_stamp and int(game.slot.revision)==_revision, "Ожидание не записывает решение")
	var delta := 0.
	for pair: Array in _scales:
		delta = maxf(delta,pair[0].scale.distance_to(pair[1]))
	_highest = maxf(_highest,delta)
	_check(delta<.002, "Масштаб плеча и локтя при долгом ожидании "+_town+" "+str(delta))


func _finish(view: Exchange, keep: bool) -> void:
	if _touch and view._can_keep:
		var pos: Vector2 = _lens.unproject_position(view._item.global_position)
		var dst := Vector2(.13 if keep else .89,.45)*view.size
		var tap := InputEventScreenTouch.new()
		tap.index = 1
		tap.position = pos
		tap.pressed = true
		view._input(tap)
		for i in 8:
			var drag := InputEventScreenDrag.new()
			drag.index = 1
			drag.position = pos.lerp(dst,(i+1)/8.)
			view._input(drag)
			_advance(view,1)
		tap.position = dst
		tap.pressed = false
		view._input(tap)
		_gestures+=1
	elif _touch:
		_tap(view,"take")
	else:
		if view._can_keep:
			_key(view,KEY_A)
			if not keep:
				_key(view,KEY_D)
		_key(view,KEY_E)
	_check(view.handover,"Начать передачу "+_town)
	_advance(view,5)
	var at := view._delay
	view.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	_advance(view,20)
	_check(view._delay==at and serial.rules.stamp()==_stamp, "Вкладка потеряла фокус")
	view.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	_advance(view,12)
	_check(view._impact,"Видимая реакция при передаче "+_town)
	_advance(view,17)
	_check(serial.rules.stamp()!=_stamp and int(game.slot.revision)>_revision,"Решение записано "+_town)


func _tap(view: Exchange, zone: String) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = true
	touch.position = view._buttons[zone].get_center()*view._unit
	view._input(touch)
	_gestures+=1


func _key(view: Control, code: Key) -> void:
	var press := InputEventKey.new()
	press.physical_keycode=code
	press.keycode=code
	press.pressed=true
	view._input(press)
	_gestures+=1

func _carried(expected: bool) -> void:
	var hero: Node3D = game.player.visual
	var loan := hero.find_child("ReporterLoan",true,false) as Carry
	_check(is_instance_valid(loan)==expected,"Вещь в руках по дороге "+_town+" "+str(hero.get("_prop_kind")))
	if not loan:
		return
	_check(loan.town==_town,"Текущий предмет "+_town)
	var origin := Parcel.grip(_town,-1.)
	var max_gap := .0
	for i in 42:
		hero.call("pose",2.1,false,.03)
		loan._process(.03)
		max_gap=maxf(max_gap,loan.item.to_global(origin).distance_to(loan._socket.global_position))
	_check(max_gap<.01,"Предмет в ладони "+_town+" "+str(max_gap))
	game._update_props()
	_check(loan.is_inside_tree() and loan._socket.get_child_count()==1,"Один экземпляр вещи "+_town)
