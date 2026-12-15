extends SceneTree

## Deliver ordinary screen contacts, including the emulated mouse pair.
## Buttons record real activations without instantiating any saved game.
const Hud := preload("res://ui/hud.gd")
var hud := Hud.new()
var chosen: Array[int] = []
var errors := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		push_error(text)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _screen(p: Vector2) -> Vector2:
	return root.get_screen_transform() * p


func _touch(p: Vector2, down: bool, cancel := false) -> void:
	var e := InputEventScreenTouch.new()
	e.position = _screen(p)
	e.index = 0
	e.pressed = down
	e.canceled = cancel
	Input.parse_input_event(e)


func _drag(from: Vector2, to: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.position = _screen(to)
	e.relative = _screen(to) - _screen(from)
	e.index = 0
	Input.parse_input_event(e)


func _tap(p: Vector2, cancel := false) -> void:
	_touch(p,true)
	await _frames(2)
	_touch(p + Vector2(1.,2.),false,cancel)
	await _frames(3)


func _at(index: int) -> Vector2:
	return hud.choices[index].get_global_rect().get_center()


func _mark(index: int) -> void:
	chosen.append(index)


func _list(section: String, count: int) -> void:
	var rows := []
	for i in count:
		rows.append(["Такси Костика · 320 ₽",_mark.bind(i)])
	chosen.clear()
	hud.section = section
	hud.panel("РАСПИСАНИЕ","Автостанция","Выбери направление.",rows)
	await _frames(12)
	var menu := hud.current_group.get_parent() as ScrollContainer
	var p := _at(1)
	_touch(p,true)
	await _frames(2)
	_drag(p,p - Vector2(.0,43.))
	await _frames(2)
	_drag(p - Vector2(.0,43.),p)
	await _frames(2)
	_touch(p,false)
	await _frames(2)
	_check(chosen.is_empty(),"Returning a drag to its starting row must not tap it")
	await _tap(p, true)
	_check(chosen.is_empty(),"Cancelled press remains cancelled")
	await _tap(p)
	_check(chosen == [1],"Exactly one normal touch activation")
	if count > 4:
		var start := _at(5)
		var offset := Vector2(.0, -410.)
		_touch(start,true)
		await _frames(2)
		for i in 10:
			_drag(start+offset*.1*i,start+offset*.1*(i+1))
			await _frames(1)
		_touch(start+offset,false)
		await _frames(3)
		_check(chosen == [1] and menu.scroll_vertical > 50,"Swipe scrolls instead of buying anything")
		var cab := _at(count - 2)
		_check(menu.get_global_rect().has_point(cab), "Taxi row can be reached")
		await _tap(cab)
		_check(chosen == [1,count-2], "The intended line activates after scrolling")
	print("Touch ", section, " ", count, " rows, scroll ", menu.scroll_vertical, ", taps ", chosen)
	hud.clear_overlay()
	await _frames(2)


func _run() -> void:
	root.size = Vector2i(932,430)
	root.add_child(hud)
	hud.touch_layout()
	await _frames(4)
	await _list("regional_travel",13)
	await _list("phone",30)
	await _list("taxi_checkout",4)
	print("UNPAID_TOUCH ", errors)
	hud.queue_free()
	await _frames(2)
	quit(errors)
