extends "res://core/serial_field.gd"

## The reporter's camera occupies the story address. The newspaper still owns
## jobs, payouts and witnesses. This controller owns one play attempt only.
const Issue := preload("res://core/correspondent/issue.gd")
const Location := preload("res://core/correspondent/location.gd")
const Board := preload("res://core/correspondent/board.gd")
const Hands := preload("res://core/correspondent/hands.gd")
const SetDress := preload("res://core/correspondent/set_dress.gd")
var location: Location
var board := Board.new()
var hands: Hands
var detail: SetDress
var _serial
var _result_time := 0.
var _idle := 0.
var _paused := false
var _enabled := false
var _reduced := false
var _clock := 0.
var _last_input := 0.
var _axis := .0
var _stick := .0
var _fingers := {}
var _pointer := ""
var _pointer_x := .0
var _delivered := false


func bind_world(serial) -> void:
	_serial = serial


func start(challenge: Assignment, town: String, back: Callable, accept: Callable, audio, reduced: bool, touch: bool, staff := []) -> void:
	_reduced = reduced
	if _serial and staff.size() < 3:
		var scene: Dictionary = _serial._scene()
		for actor_id: String in scene.people.slice(staff.size()):
			staff.append(_serial.story.population.current_profile(actor_id))
	super.start(challenge, town, back, accept, audio, reduced, touch, staff)
	name = "Correspondent"
	if _serial == null:
		return
	var game = _serial.game
	var site: Dictionary = _serial._scene()
	var place: Vector3 = _serial.nav.waypoint(str(site.site))
	if not place.is_finite() or not is_instance_valid(game.camera):
		return
	_enabled = true
	for sibling in get_parent().get_children():
		if sibling != self and sibling is CanvasItem:
			sibling.hide()
	game.mode = "correspondent"
	game.player.stop()
	var people := []
	for id: String in site.people:
		people.append(_serial.story.population.current_profile(id))
	detail = SetDress.new()
	detail.build(stage, people)
	hands = Hands.new()
	hands.build(stage, people)
	location = Location.new()
	location.install(game, stage, place, _reduced)
	_layout()
	_step_visual(0.)


func report() -> Dictionary:
	var info := super.report()
	if not _enabled:
		return info
	info.town = run.id
	info.paused = _paused
	info.assisted = not _pointer.is_empty()
	info.input = snappedf(_axis, .01)
	info.x0 = snappedf(location.focus.x, .01)
	info.near = detail.near
	info.contacts = detail.contacts
	info.point = [snappedf(stage.root.global_position.x, .01), snappedf(stage.root.global_position.z, .01)]
	return info


func _layout() -> void:
	if not _enabled:
		super._layout()
		return
	if size.x < 1. or size.y < 1.:
		return
	_unit = maxf(.1, minf(size.x / 1000., size.y / 665.))
	_canvas = size / _unit
	_board = Rect2(Vector2.ZERO, _canvas)
	_zones = board.layout(_canvas)
	if location:
		location.resize(size)
	queue_redraw()


func _draw() -> void:
	if not _enabled:
		super._draw()
		return
	if _closing or not location or not location.active or not run:
		return
	draw_set_transform(Vector2.ZERO, 0., Vector2.ONE * _unit)
	board.paint(self, _clock, _axis, _paused, _touch, _reduced)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _enabled and not _closing:
		if run and run.stage != "done":
			_pause(true)


func _pause(on: bool) -> void:
	_paused = on
	_fingers.clear()
	_held.clear()
	_pointer = ""
	_stick = .0
	if run:
		run.action(false)
	if effects and is_instance_valid(effects.loop):
		effects.loop.stream_paused = on
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not _enabled:
		super._input(event)
		return
	if _closing or not is_visible_in_tree():
		return
	if event is InputEventKey and event.is_echo():
		get_viewport().set_input_as_handled()
		return
	var key := -1
	if event is InputEventKey:
		key = event.physical_keycode if event.physical_keycode else event.keycode
	if _paused:
		if key == KEY_P and event.is_pressed():
			_pause(false)
		elif event.is_action_pressed("pause") or event.is_action_pressed("journal"):
			_leave(false)
		elif (event is InputEventScreenTouch or event is InputEventMouseButton) and event.is_pressed():
			if _point(event.position)=="back":
				_leave(false)
			else:
				_pause(false)
		elif (event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed():
			_pause(false)
	elif key == KEY_P and event.is_pressed():
		_pause(true)
	elif key in [KEY_1, KEY_2, KEY_3]:
		_push("n" + str(key), ["left","action","right"][key-KEY_1] if event.is_pressed() else "")
	elif event is InputEventScreenTouch:
		_touch = true
		_press_pointer("tap" + str(event.index), event.position, event.pressed and not event.canceled)
	elif event is InputEventScreenDrag:
		_drag("tap" + str(event.index), event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != -1:
		_press_pointer("mouse", event.position, event.pressed)
	elif event is InputEventMouseMotion:
		_hover = _point(event.position)
		if event.device != -1 and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_drag("mouse", event.position)
	elif event is InputEventJoypadMotion and event.axis == JOY_AXIS_LEFT_X:
		_stick = event.axis_value if absf(event.axis_value) > .19 else .0
	else:
		super._input(event)
	get_viewport().set_input_as_handled()


func _press_pointer(id: String, p: Vector2, down: bool) -> void:
	if not down:
		_push(id, "")
		_fingers.erase(id)
		if _pointer == id:
			_pointer = ""
		return
	var to := _point(p)
	if to == "pause":
		_pause(true)
		return
	if not to.is_empty():
		_fingers[id] = to
		_push(id, to)
	elif run.result < 0:
		_pointer = id
		_pointer_x = p.x
		_fingers[id] = "drag"
		_last_input = _clock


func _drag(id: String, p: Vector2) -> void:
	if _pointer == id:
		_pointer_x = p.x
	elif _fingers.get(id, "") in ["left", "right"]:
		var to := _point(p)
		_push(id, to if to in ["left", "right"] else "")


func _push(finger: String, button: String) -> void:
	_last_input = _clock
	if button in ["left", "right"]:
		_pointer = ""
	super._push(finger, button)


func _again() -> void:
	super._again()
	_clock = 0.
	_last_input = 0.
	_idle = 0.
	_result_time = 0.
	_pointer = ""
	_fingers.clear()
	_stick = 0.
	_axis = 0.
	if location:
		location.reset()
		detail.reset()
		hands.reset()
		_step_visual(0.)


func _read_axis() -> float:
	var direction := float(_held.values().has("right")) - float(_held.values().has("left"))
	if absf(direction) > .01:
		return direction
	if not _pointer.is_empty():
		var requested := location.world_x(_pointer_x, run)
		var offset := requested - run.x
		var viscosity := .24 if run.mode == Assignment.MAGNET else .16
		return clampf((offset - viscosity * run.speed) * 1.7, -1., 1.)
	if absf(_stick) > .01:
		return _stick
	return Input.get_axis("move_left", "move_right")


func _process(delta: float) -> void:
	if not _enabled:
		super._process(delta)
		return
	if _closing or not run or not is_visible_in_tree() or _paused or not location.active:
		return
	var dt := minf(.25, delta)
	_axis = _read_axis()
	_idle = _idle + dt if run.stage == "ready" else 0.
	var before := run.result
	detail.advance(dt, _axis)
	if run.result >= 0:
		_finish += delta
		if before < 0:
			_pointer = ""
			_held.clear()
			_fingers.clear()
		_result_time += delta
	_clock += dt
	stage.update(delta)
	effects.update(delta)
	_step_visual(dt)
	queue_redraw()


func _step_visual(dt: float) -> void:
	detail.update(dt, _clock, _result_time, _reduced)
	hands.update(dt, _clock, _axis, _result_time, _reduced)
	location.frame(dt, _clock, _idle, _axis, _result_time)


func _leave(commit: bool) -> void:
	if _closing or (commit and run.result < 0):
		return
	if _enabled:
		if commit and _serial and location and size.x>.0 and size.y>.0:
			var aim := Vector2(.5,.435)
			if run.mode in [Assignment.ROAD, Assignment.RIVER]:
				aim.x = clampf(location.project(stage.rig.position).x/size.x,.31,.69)
			Issue.expose(_serial,self,run,aim)
		elif _serial:
			_serial.game.set_meta("newspaper_return",_serial.rules.stamp())
		_restore()
	if _done.is_valid() or _back.is_valid():
		super._leave(commit)


func _restore() -> void:
	if _delivered:
		return
	_delivered = true
	if location:
		location.release()
	if _serial and is_instance_valid(_serial.game) and _serial.game.mode == "correspondent":
		_serial.game.mode = "modal"


func _exit_tree() -> void:
	if _enabled:
		_restore()
	_serial = null
