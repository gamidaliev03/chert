extends RefCounted

## All scene changes use the shipped keyboard and pointer handlers. MemorySlot
## is isolated from both the saved game and editor settings.
const Driver := preload("res://tests/passage_motion_test.gd")
const View := preload("res://core/passage/play.gd")
const DT := 1./37.
var moves := 0
var events := 0
var frames := 0
var touch_rounds := 0
var palm_gap := .0
var physical := {}
var _down := {}


var suite
var game
var serial


func _init(parent) -> void:
	suite=parent


func _check(ok: bool, why: String) -> void:
	suite._check(ok,why)


func summary() -> String:
	return "Катер в руках · %d решений · %d жестами · %d событий ввода · %d кадров · %d разных действий" % [
			moves,touch_rounds,events,frames,physical.size()]+" · захват %.2f мм" % (palm_gap*1000.)


func play(id: String, route: bool) -> bool:
	game=suite.game
	serial=suite.serial
	var view := serial.action_view as View
	if game.mode!="passage" or not is_instance_valid(view) or view._closing or not view.table.active or view.state!="choose":
		_check(false,"Не открыть "+id+" · "+str(game.mode)+" · "+str(game.panel)+" · "+str(serial.rules.menu()))
		return false
	view.set_process(false)
	var from: String = serial.rules.stamp()
	var revision := int(game.slot.revision)
	var purse: int = serial.rules.cash()
	var target := -1
	for i in view.plan.choices.size():
		var opt := str(view.plan.choices[i].verb)
		if opt==id:
			target=i
		if view.shopping:
			_check(view.Plan.Supplies.PRODUCTS.has(opt),"Состав заказа")
		elif route:
			_check(serial.rules.route_ids()[i]==opt,"Порядок маршрутных клавиш")
		else:
			_check(serial.rules.menu().rows[i][0]==opt,"Порядок клавиш "+id)
	if target<0:
		_check(false,"Нет варианта "+id+" · "+str(view.plan.choices))
		return false
	var touch := moves%2!=0
	if touch:
		touch_rounds+=1
	moves+=1
	_down.clear()
	physical[id]=true
	var point := Vector2(view.zones.start.get_center())*view.unit
	if view.pick!=target and touch:
		var card := Vector2(view.cards[target].get_center())*view.unit
		_finger(view,0,card,true)
		_finger(view,0,card,false)
	else:
		for _try in view.plan.choices.size():
			if view.pick==target:
				break
			_tap(view,KEY_D)
	_check(view.pick==target,"Выбор "+id)
	if view.pick!=target:
		return false
	view._process(DT)
	if touch:
		_finger(view,1,point,true)
		_finger(view,1,point,false)
	else:
		_tap(view,KEY_E)
	if view.state!="run":
		_check(false,"Нет захвата "+id)
		return false
	var had_drag := false
	for frame in 730:
		var input := Driver.drive(view.task,touch)
		for key in [KEY_A,KEY_D,KEY_E]:
			var down: bool = {KEY_A:input.x<-.1,KEY_D:input.x>.1,KEY_E:input.y>.5}[key]
			if down!=_down.get(key,false):
				_down[key]=down
				if touch:
					var zone: String = {KEY_A:"left",KEY_D:"right",KEY_E:"action"}[key]
					var centre := Vector2(view.zones[zone].get_center())*view.unit
					_finger(view,2+int(key),centre,down)
				else:
					_key(view,key,down)
		if touch:
			var drag := Driver.drag(view.task,frame)
			if drag.is_finite():
				var p := (view.gauge.get_center()+Vector2(drag.x*view.gauge.size.x*.442,.0))*view.unit
				if had_drag:
					_swipe(view,0,p)
				else:
					_finger(view,0,p,true)
			elif had_drag:
				_finger(view,0,Vector2.ZERO,false)
			had_drag=drag.is_finite()
		frames+=1
		view._process(DT)
		if view.task.kind in ["crane","turn","drive"]:
			var lever:=view.rig._lever as Node3D
			var grip:=lever.to_global(Vector3.UP*.148)
			var hero:=view.table.hero as Node3D
			var shoulders:=hero.get("_arms") as Array
			var arms:=hero.get("_elbows") as Array
			var near:=view.table.root.global_basis.z
			var i:=0 if near.dot(shoulders[0].global_position-shoulders[1].global_position)>.0 else 1
			var palm:Vector3=arms[i].to_global(Vector3(.011*(1. if i else -1.),-.284,-.035))
			palm_gap=maxf(palm_gap,palm.distance_to(grip))
		if view.state=="finish":
			break
	if view.state!="finish":
		_check(false,"Прерван "+id+" · "+str(touch)+" · "+str(view.report()))
		return false
	_check(serial.rules.cash()==purse and revision==int(game.slot.revision) and serial.rules.stamp()==from,
			"Нет преждевременной оплаты "+id)
	var previous: Transform3D = view.table._walk
	for _n in 42:
		frames+=1
		view._process(DT)
		if view._closing:
			break
	_check(view._closing and not view.table.active,"Освобождение "+id)
	if game.mode=="play":
		_check(game.player.visual.global_transform.is_equal_approx(previous),"Возврат к исходному положению "+id)
	if not route:
		_check(serial.rules.stamp()!=from,"Выбор не записан "+id+" · "+serial.rules.last_line)
	return true


func _key(view: View, code: int, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=down
	events+=1
	view._input(event)


func _tap(view: View, code: int) -> void:
	_key(view,code,true)
	_key(view,code,false)


func _finger(view: View, idx: int, p: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index=idx
	event.pressed=down
	event.position=p
	events+=1
	view._input(event)


func _swipe(view: View, idx: int, p: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index=idx
	event.position=p
	events+=1
	view._input(event)
