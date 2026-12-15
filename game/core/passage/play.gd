extends "res://core/passage/guide.gd"

## Bind the playable counter to the very same rows, proximity checks, stamps
## and callbacks as the accessible conversation. Epoch changes invalidate a
## pending gesture so a delayed input can never charge the next chapter.
const Plan := preload("res://core/passage/plan.gd")
const Book := preload("res://core/passage/receipts.gd")
const REVEAL_TIME := .87
var _serial
var _game
var _rows := []
var _panel := ""
var _chapter := ""
var _who := ""
var _body := ""
var _key := ""
var _closing := false
var _drag := ""
var _point := Vector2.INF
var _stick := .0
var _joy_choice := 0
var _tries := 0
var _normal := {}
var _saved_pick := 0


func begin(serial, site: Dictionary, menu: Dictionary, panel: String, chapter: String, who: String, body: String, rows: Array) -> bool:
	if serial.game.driving or serial.world.in_transit() or not serial.story.room.is_empty():
		return false
	if not is_instance_valid(serial.game.player.visual) or not is_instance_valid(serial.game.camera):
		return false
	review = panel=="serial_practice"
	can_shop = panel=="serial_talk" and Plan.Supplies.open(serial.rules)
	plan = Plan.rehearsal(serial.rules,str(menu.verb)) if review else Plan.get_plan(serial,menu,panel=="serial_routes")
	if plan.is_empty() or plan.choices.size()>rows.size():
		return false
	_serial = serial
	_game = serial.game
	_rows = rows
	_panel = panel
	_chapter = chapter
	_who = who
	_body = body
	_key = str(serial.rules.stamp())
	reduced = bool(_game.hud.reduced)
	touch = bool(_game.hud.touch)
	name = "Passage"
	var quick := []
	for i in rows.size():
		quick.append([str(rows[i][0]),_quick.bind(i)])
	var original: Transform3D = _game.player.visual.global_transform
	_game._open(_panel,_chapter,_who,_body,quick)
	_game.mode="passage"
	for sibling in _game.hud.overlay.get_children():
		if sibling is CanvasItem:
			sibling.hide()
	_game.hud.overlay.add_child(self)
	setup_guide()
	table = Table.new()
	table.install(_serial,site,plan,original)
	if plan.routes:
		for i in plan.choices.size():
			if plan.choices[i].verb==_serial.rules.data.selected:
				pick = i
				break
	_prepare(pick)
	_game.sound.cue("latch",-23.)
	return true


func _prepare(index: int) -> void:
	if rig:
		rig.release()
	pick = posmod(index,plan.choices.size())
	state = "choose"
	finish = .0
	rig = Rig.new()
	rig.make(table.counter,plan,plan.choices[pick],reduced)
	record = _serial.rules.data.get("hands",{}).get(plan.choices[pick].verb,{})
	task = Motion.new()
	task.setup(plan.choices[pick],reduced or plan.choices[pick].get("ease",false))
	_visual(.0)
	queue_redraw()


func _choose(to: int) -> void:
	if state!="choose" or plan.choices.size()<2 or pick==posmod(to,plan.choices.size()):
		return
	last_input = clock
	_prepare(to)
	_game.sound.cue("flip",-19.)
	table.react(plan.choices[pick].tone>=0,false)


func _start(source := "") -> void:
	if _closing or not _valid():
		return
	if plan.choices[pick].get("locked",false):
		_game.sound.cue("bonk",-19.)
		return
	last_input = clock
	state = "run"
	finish = .0
	_cancel_pressed()
	task.setup(plan.choices[pick],reduced or plan.choices[pick].get("ease",false))
	if not source.is_empty() and (task.kind in Motion.HOLD or task.kind in ["slide","fish","catch"]):
		_hold(source,"action")
	_game.sound.cue("choose",-17.)
	_visual(.0)


func _market() -> void:
	if not can_shop or state!="choose" or _closing or not _valid():
		return
	last_input=clock
	shopping=not shopping
	var index:=0
	if shopping:
		_normal=plan
		_saved_pick=pick
		plan=Plan.orders(_serial.rules)
		for i in plan.choices.size():
			if not plan.choices[i].locked:
				index=i
				break
	else:
		plan=_normal
		index=_saved_pick
	layout()
	_prepare(index)
	_game.sound.cue("flip",-17.)


func _train() -> void:
	if shopping or plan.routes or state not in ["choose","score"]:
		return
	drill=true
	_start()


func _retry() -> void:
	if state=="run":
		_tries+=1
		_start()


func _valid() -> bool:
	return _serial!=null and is_instance_valid(_game) and _game.mode=="passage" and _game.panel==_panel and _key==_serial.rules.stamp()


func _quick(index: int) -> void:
	if _closing:
		return
	if shopping:
		if state=="choose" and index>=0 and index<plan.choices.size():
			_choose(index)
		return
	if review or drill or state=="finish" or index<0 or index>=_rows.size():
		return
	var action := _rows[index][1] as Callable
	var valid := _valid()
	_release()
	if valid and action.is_valid():
		action.call()
	elif is_instance_valid(_game) and _game.mode=="modal":
		_game._close()


func _commit() -> void:
	if _closing or state!="finish" or not task.result:
		return
	if not _valid():
		_leave()
		return
	var host = _serial
	var report := task.report()
	report.restarts=_tries
	report.control="touch" if touch else "keys"
	var verb := str(plan.choices[pick].verb)
	if drill or review:
		var old:=int(record.get("runs",0))
		new_best=Book.record(host.rules.data,verb,report)
		record=host.rules.data.get("hands",{}).get(verb,{})
		if int(record.get("runs",0))>old:
			_game._save()
		state="score"
		finish=1.
		_cancel_pressed()
		_visual(.0)
		queue_redraw()
		return
	_release()
	if shopping:
		host._order(_key,verb,_saved_pick)
	elif plan.routes:
		host._choose_route(verb)
	else:
		host._commit(_key,verb,null,report)


func _details() -> void:
	if _closing or not _valid():
		return
	_release()
	_game._open(_panel,_chapter,_who,_body,_rows)


func _back() -> void:
	if paused:
		_pause(false)
	elif state in ["run","finish","score"]:
		_cancel_pressed()
		if state!="score":
			_tries+=1
		drill=false
		_prepare(pick)
		_game.sound.cue("flip",-20.)
	elif shopping:
		_market()
	elif review:
		_release()
		var book := _rows[0][1] as Callable
		if book.is_valid():
			book.call()
	else:
		_leave()


func _leave() -> void:
	if _closing:
		return
	_release()
	if is_instance_valid(_game) and _game.mode=="modal" and _game.panel==_panel:
		_game._close()


func _release() -> void:
	if _closing:
		return
	_closing=true
	hide()
	set_process(false)
	set_process_input(false)
	if table:
		table.release()
	if is_instance_valid(_game) and _game.mode=="passage":
		_game.mode="modal"


func _exit_tree() -> void:
	_release()
	_serial=null
	_game=null


func report() -> Dictionary:
	var result := task.report()
	result.view = state
	result.index = pick
	result.paused = paused
	result.id = plan.id
	result.actor = _who
	result.verb = plan.choices[pick].verb
	result.object = plan.choices[pick].prop
	result.options = plan.choices.map(func(row: Dictionary) -> String: return str(row.verb))
	result.restarts = _tries
	result.training = drill or review
	result.shopping = shopping
	result.record = record
	result.locked = plan.choices[pick].get("locked",false)
	return result


func _process(delta: float) -> void:
	if _closing or paused:
		return
	if not _valid():
		_leave()
		return
	if state=="score":
		return
	var dt := minf(.125,delta)
	clock+=dt
	axis = _direction()
	if state=="run":
		var before := task.event
		task.tick(dt,axis,_point)
		if before!=task.event:
			_impact()
		if task.result:
			state="finish"
			_cancel_pressed()
			var good: bool = int(plan.choices[pick].tone)>=0
			table.react(good,true)
			_game.sound.cue("horn" if task.verb=="horn" else ("task" if good else "trinket"),-17.)
	elif state=="finish":
		finish+=dt/(.37 if reduced else REVEAL_TIME)
		if finish>=1.:
			_commit()
			return
	_visual(dt)
	queue_redraw()


func _visual(dt: float) -> void:
	if state=="choose":
		rig.preview(dt)
	else:
		rig.play(task,dt,finish)
	table.update(dt,rig.left,rig.right,rig.focus,state!="choose",finish)


func _impact() -> void:
	var id := "latch"
	if not task.success:
		id = "bonk"
	else:
		match task.kind:
			"fish","scoop": id="wet0"
			"music": id="trinket"
			"seats","slide","fold","unroll","tear","zip","listen": id="flip"
			"cart","drive","press","sweep","crane": id="clatter"
			"throw","catch": id="land"
			"pay","split": id="pay"
			"horn": id="whip"
	_game.sound.cue(id,-19.)
	table.react(task.success,false)


func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_inside_tree() and not _closing and task:
		_pause(true)


func _pause(on: bool) -> void:
	paused=on
	_cancel_pressed()
	queue_redraw()


func _cancel_pressed() -> void:
	held.clear()
	_stick=.0
	_joy_choice=0
	_drag=""
	_point=Vector2.INF
	if task:
		task.release_all()


func _direction() -> float:
	var dx := float(held.values().has("right"))-float(held.values().has("left"))
	if absf(dx)>.05:
		return dx
	return _stick


func _hold(id: String, code: String) -> void:
	var was := str(held.get(id,""))
	if was==code:
		return
	last_input=clock
	held.erase(id)
	if not code.is_empty():
		held[id]=code
	if (was=="action" or code=="action") and task:
		task.button(held.values().has("action"))


func _input(event: InputEvent) -> void:
	if _closing or not is_visible_in_tree():
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.is_echo():
		return
	var key := -1
	if event is InputEventKey:
		key = event.physical_keycode if event.physical_keycode else event.keycode
	if event is InputEventMouseMotion:
		if event.device!=-1:
			hover=zone(event.position)
			if event.button_mask&MOUSE_BUTTON_MASK_LEFT:
				_slide("mouse",event.position)
		return
	if event is InputEventScreenTouch:
		touch=true
		_pointer("f"+str(event.index),event.position,event.pressed and not event.canceled)
		return
	if event is InputEventScreenDrag:
		_slide("f"+str(event.index),event.position)
		return
	if event is InputEventMouseButton and event.device!=-1 and event.button_index==MOUSE_BUTTON_LEFT:
		_pointer("mouse",event.position,event.pressed)
		return
	if paused:
		if event.is_pressed() and (event is InputEventKey or event is InputEventJoypadButton):
			_pause(false)
		return
	if event is InputEventJoypadMotion:
		if event.axis==JOY_AXIS_LEFT_X:
			_stick = event.axis_value if absf(event.axis_value)>.19 else .0
			if state=="choose":
				var tilt := int(signf(_stick)) if absf(_stick)>.57 else 0
				if tilt!=0 and tilt!=_joy_choice:
					_choose(pick+tilt)
				_joy_choice = tilt
		return
	if event.is_pressed() and key==KEY_G:
		_market()
	elif event.is_pressed() and key==KEY_T:
		_train()
	elif event.is_pressed() and key>=KEY_1 and key<=KEY_9:
		_quick(key-KEY_1)
	elif event.is_pressed() and key in [KEY_TAB,KEY_I]:
		_details()
	elif event.is_pressed() and key==KEY_P:
		_pause(true)
	elif event.is_pressed() and key==KEY_R:
		_retry()
	elif event.is_action_pressed("pause") or event.is_action_pressed("journal") or event.is_action_pressed("ui_cancel"):
		_back()
	elif event.is_action("act") or event.is_action("jump") or event.is_action("ui_accept"):
		if not event.is_pressed():
			_hold("confirm","")
		elif state=="score":
			_train()
		elif state=="choose":
			_start("confirm")
		elif state=="run":
			_hold("confirm","action")
		elif finish>.26:
			_commit()
	elif event.is_action("move_left") or event.is_action("ui_left") or event.is_action("ui_up"):
		_nudge("left",-1,event.is_pressed())
	elif event.is_action("move_right") or event.is_action("ui_right") or event.is_action("ui_down"):
		_nudge("right",1,event.is_pressed())


func _nudge(key: String, direction: int, down: bool) -> void:
	if state=="choose" and down:
		_choose(pick+direction)
	elif state=="run":
		_hold(key,key if down else "")


func _pointer(id: String, p: Vector2, down: bool) -> void:
	if not down:
		_hold(id,"")
		if _drag==id:
			_drag=""
			_point=Vector2.INF
		return
	var hit := zone(p)
	last_input=clock
	if hit=="back":
		_back()
	elif hit=="page":
		_details()
	elif hit=="retry":
		_retry()
	elif hit=="pause" or paused:
		_pause(not paused)
	elif state=="score":
		if hit=="start":
			_train()
		elif hit=="again":
			_back()
	elif state=="choose":
		if hit=="shop":
			_market()
		elif hit=="try":
			_train()
		elif hit=="prev":
			_choose(pick-1)
		elif hit=="next":
			_choose(pick+1)
		elif hit=="start" or hit==str(pick):
			_start(id)
		elif hit.is_valid_int():
			_choose(int(hit))
	elif state=="run":
		if hit=="drag" and _drag.is_empty():
			_drag=id
			_slide(id,p)
		else:
			_hold(id,hit)


func _slide(id: String, pos: Vector2) -> void:
	if state!="run" or paused:
		return
	if _drag==id:
		var p := pos/unit
		var first := _at(Vector3(-Rig.X,.21,.116))
		var last := _at(Vector3(Rig.X,.21,.116))
		var travel := maxf(1.,(last.x-first.x)*.5)
		var dx := (p.x-(last.x+first.x)*.5)/travel
		if p.y>=gauge.position.y-18.:
			dx=(p.x-gauge.get_center().x)/maxf(1.,gauge.size.x*.442)
		var dy := (p.y-screen.y*.47)/maxf(1.,screen.y*.225)
		_point=Vector2(clampf(dx,-1.,1.),clampf(dy,-1.,1.))
		last_input=clock
	elif held.get(id,"") in ["left","right"]:
		var hit := zone(pos)
		_hold(id,hit if hit in ["left","right"] else "")
