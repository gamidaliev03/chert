extends Node

## Long choice lists in WebGL receive an emulated mouse click followed by
## the same finger. Own only those contacts: a swipe over a fare button
## must never buy the ticket under the finger at release.
const DEAD_ZONE := 13.
var _view: ScrollContainer
var _group: Control
var _choices: Array
var _normal_count := 0
var _finger := -1
var _press := Vector2.ZERO
var _start := .0
var _dragging := false
var _button: Button
var _original := Color.WHITE
var _inertia := .0
var _moving_at := 0


func bind(view: ScrollContainer, group: Control, choices: Array) -> void:
	_view = view
	_group = group
	_choices = choices
	_normal_count = group.get_child_count()
	view.add_child(self)
	set_process(false)


func _row(at: Vector2) -> Button:
	for button: Button in _choices:
		if not button.disabled and button.is_visible_in_tree() and button.get_global_rect().has_point(at):
			return button
	return null


func _inside(at: Vector2) -> bool:
	if not _view.get_global_rect().has_point(at):
		return false
	var bar := _view.get_v_scroll_bar()
	if bar.max_value <= bar.page + 1.:
		# A short checkout menu still needs touch slop: a finger sliding
		# off a row and back onto it must not accidentally authorize a fare.
		return _row(at) != null
	# An optional map or journal may have its own gestures. Keep the
	# route diagram interactive while still allowing drags over its rows.
	return _group.get_child_count() == _normal_count or _row(at) != null


func _unhighlight() -> void:
	if is_instance_valid(_button):
		_button.self_modulate = _original
	_button = null


func _cancel() -> void:
	_unhighlight()
	_finger = -1
	_inertia = .0
	set_process(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_cancel()


func _input(event: InputEvent) -> void:
	if not _view.is_visible_in_tree():
		return
	if event is InputEventMouse and event.device == -1:
		if _finger >= 0 or _inside(event.position):
			get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			if not _inside(event.position):
				return
			get_viewport().set_input_as_handled()
			if _finger >= 0:
				return
			_cancel()
			_finger = event.index
			_press = event.position
			_start = _view.scroll_vertical
			_dragging = false
			_button = _row(_press)
			if _button:
				_original = _button.self_modulate
				_button.self_modulate = _original * Color(.81,.89,.94)
		elif event.index == _finger:
			get_viewport().set_input_as_handled()
			var tap := _button
			_finger = -1
			_unhighlight()
			if event.canceled:
				_cancel()
			elif _dragging:
				set_process(absf(_inertia) > 80. and Time.get_ticks_msec() - _moving_at < 95)
			elif tap and event.position.distance_to(_press) < DEAD_ZONE and _row(event.position) == tap:
				tap.pressed.emit()
	elif event is InputEventScreenDrag and event.index == _finger:
		get_viewport().set_input_as_handled()
		var travel: Vector2 = event.position - _press
		if not _dragging and travel.length() < DEAD_ZONE:
			return
		_dragging = true
		_unhighlight()
		_view.scroll_vertical = roundi(_start - travel.y)
		_inertia = clampf(-event.velocity.y,-1480.,1480.)
		_moving_at = Time.get_ticks_msec()


func _process(dt: float) -> void:
	var prior := _view.scroll_vertical
	_view.scroll_vertical = roundi(prior + _inertia * minf(.06,dt))
	_inertia *= exp(-dt * 10.5)
	if absf(_inertia) < 32. or prior == _view.scroll_vertical:
		set_process(false)
