extends Control

# A modal field report owns its camera, physics, touch targets and sound cues.
# Closing the newspaper overlay removes the whole set in a single frame.
const Assignment := preload("res://sim/serial_assignment.gd")
const Stage := preload("res://core/serial_field_stage.gd")
const Effects := preload("res://core/serial_field_effects.gd")
const FONT := preload("res://ui/fonts/GolosText.ttf")
const INK := Color("#092731")
const DARK := Color("#04171e")
const PLATE := Color("#193d45")
const LINE := Color("#466a6a")
const PAPER := Color("#fff2d0")
const GREY := Color("#bfd1ce")
const AMBER := Color("#ffbe53")
const COLORS := [Color("#81edcf"), Color("#ff9162")]
const GUIDE := {
	"road": "Доведи до метки и остановись. Удерживай тормоз полсекунды.",
	"river": "Обойди буйки и пришвартуйся. Чтобы погасить снос, придержи весло.",
	"magnet": "Двигай тележку. Дай магниту успокоиться и опусти его над призом.",
	"tray": "Подставляй поднос. Поймай два предмета одного вида. Следи за тенью.",
}
const PRESS := {"road": "Тормоз", "river": "Держать весло", "magnet": "Опустить", "tray": "Затормозить"}
var run: Assignment
var stage: Stage
var effects: Effects
var sound
var _town := ""
var _touch := false
var _back: Callable
var _done: Callable
var _zones := {}
var _held := {}
var _unit := 1.
var _canvas := Vector2(1280.,720.)
var _board := Rect2()
var _closing := false
var _finish := 0.
var _blocks := {}
var _bold: FontVariation
var _hover := ""


func start(challenge: Assignment, town: String, back: Callable, accept: Callable, audio, reduced: bool, touch: bool, staff := []) -> void:
	name = "FieldReport"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bold = FontVariation.new()
	_bold.base_font = FONT
	_bold.variation_embolden = .67
	run = challenge
	_town = town
	_touch = touch
	_back = back
	_done = accept
	sound = audio
	stage = Stage.new()
	stage.install(self, challenge, reduced, staff)
	effects = Effects.new(self,stage,sound,reduced)
	_layout()
	resized.connect(_layout)
	queue_redraw()


func report() -> Dictionary:
	return {"mode": run.mode, "phase": run.stage, "time": snappedf(run.elapsed, .01),
		"x": run.x, "speed": run.speed, "a": run.target(0), "b": run.target(1), "side": run.result,
		"progress": run.progress, "head": run.magnet_head(), "caught": run.score.duplicate(),
		"misses": run.attempts - run.hits if run.mode == Assignment.TRAY else run.hits}


func _layout() -> void:
	if size.x < 1. or size.y < 1.:
		return
	_unit = minf(size.x / 1160., size.y / 680.)
	_canvas = size/_unit
	var w := minf(_canvas.x - 46., (_canvas.y - 222.) * Stage.ASPECT)
	var h := w / Stage.ASPECT
	_board = Rect2((_canvas.x-w)*.5, (_canvas.y-h)*.5-26., w, h)
	var pad := _board.position.x
	var y := _board.end.y + 55.
	var cx := _canvas.x * .5
	var width := minf(302., w * .258)
	_zones = {
		"back": Rect2(pad, _board.position.y-70,158,54),
		"left": Rect2(pad, y, width, 76.),
		"right": Rect2(_board.end.x-width, y, width, 76.),
		"action": Rect2(cx-width*.66, y, width*1.32,76.),
	}
	queue_redraw()


func _point(p: Vector2) -> String:
	for key: String in _zones:
		if _zones[key].has_point(p/_unit):
			return key
	return ""


func _input(event: InputEvent) -> void:
	if _closing or not is_visible_in_tree() or run == null:
		return
	if event is InputEventMouseMotion:
		_hover = _point(event.position)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != -1:
		_push("mouse", _point(event.position) if event.pressed else "")
	elif event is InputEventScreenTouch:
		_touch = true
		_push(str(event.index), _point(event.position) if event.pressed and not event.canceled else "")
	elif event is InputEventScreenDrag:
		var held := str(_held.get(str(event.index),""))
		if held in ["left", "right"]:
			var to := _point(event.position)
			_push(str(event.index), to if to in ["left","right"] else "")
	elif event is InputEventKey or event is InputEventAction or event is InputEventJoypadButton:
		if not event.is_echo():
			if event.is_action_pressed("pause") or event.is_action_pressed("journal") or (event is InputEventJoypadButton and event.is_action_pressed("ui_cancel")):
				_leave(false)
			elif event.is_action("move_left") or event.is_action("ui_left"):
				_push("key_l", "left" if event.is_pressed() else "")
			elif event.is_action("move_right") or event.is_action("ui_right"):
				_push("key_r", "right" if event.is_pressed() else "")
			elif event.is_action("jump") or event.is_action("act") or event.is_action("ui_accept"):
				_push("key", "action" if event.is_pressed() else "")
			elif event is InputEventKey and event.pressed and (event.keycode == KEY_R or event.physical_keycode == KEY_R):
				_again()
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and run != null:
		_held.clear()
		run.action(false)


func _push(finger: String, button: String) -> void:
	if _closing:
		return
	var old := str(_held.get(finger, ""))
	if old == button:
		return
	_held.erase(finger)
	if old == "action" and not _held.values().has("action"):
		run.action(false)
	if button.is_empty():
		return
	if button == "back":
		_leave(false)
		return
	if run.result >= 0:
		if _finish > .28:
			if button == "left":
				_again()
			elif button == "right":
				_leave(false)
			else:
				_leave(true)
		return
	_held[finger] = button
	if button == "action":
		run.action(true)
		effects.press()


func _again() -> void:
	run.reset()
	_held.clear()
	_finish = 0.
	effects.reset()
	sound.effect("brod_tick")
	stage.update(0.)
	queue_redraw()


func _leave(commit: bool) -> void:
	if _closing or (commit and run.result < 0):
		return
	_closing = true
	effects.reset()
	set_process(false)
	set_process_input(false)
	_held.clear()
	var next := _done if commit else _back
	if next.is_valid():
		next.call()


func _process(delta: float) -> void:
	if _closing or run == null or not is_visible_in_tree():
		return
	var motion := float(_held.values().has("right")) - float(_held.values().has("left"))
	if absf(motion) < .01:
		motion = Input.get_axis("move_left","move_right")
	run.tick(delta, motion)
	if run.result >= 0:
		_finish += delta
	stage.update(delta)
	effects.update(delta)
	queue_redraw()


func _plate(rect: Rect2, fill: Color, radius := 12, edge := Color.TRANSPARENT) -> void:
	var key := str(fill)+str(radius)+str(edge)
	if not _blocks.has(key):
		var style := StyleBoxFlat.new()
		style.bg_color = fill
		style.set_corner_radius_all(radius)
		if edge.a > 0.:
			style.set_border_width_all(2)
			style.border_color = edge
		_blocks[key] = style
	draw_style_box(_blocks[key], rect)


func _label(words: String, rect: Rect2, px: int, color: Color, bold := false, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var font: Font = _bold if bold else FONT
	var points := px
	while points > 12 and font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x > rect.size.x:
		points -= 1
	var line := rect.position + Vector2(0., (rect.size.y - font.get_height(points))*.5 + font.get_ascent(points))
	draw_string(font,line,words,align,rect.size.x,points,color)


func _key(name_id: String, text: String, key: String, hot := false) -> void:
	var box: Rect2 = _zones[name_id]
	var press := _held.values().has(name_id)
	var shade := AMBER if hot else PLATE
	if press:
		shade = COLORS[0]
	elif name_id == _hover:
		shade = shade.lightened(.12)
	_plate(box,shade,14,AMBER if hot else LINE)
	var ink := DARK if hot or press else PAPER
	if _touch:
		_label(text,box.grow(-7.),24,ink,true)
		return
	var chip := Rect2(box.position+Vector2(12.,9.),Vector2(51. if key.length() < 4 else 86.,box.size.y-18.))
	_plate(chip, Color("#d5912a") if hot else INK,9)
	_label(key, chip.grow(-3.), 17, PAPER, true)
	var desc := Rect2(chip.end.x+7.,box.position.y,box.end.x-chip.end.x-16.,box.size.y)
	_label(text, desc, 23 if name_id != "back" else 18, ink,true)


func _draw() -> void:
	if run == null or _board.size.x <= 1.:
		return
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*_unit)
	draw_rect(Rect2(Vector2.ZERO,_canvas),INK)
	var pad := _board.position.x
	var top := _board.position.y
	_plate(_board.grow(3), LINE, 2)
	if DisplayServer.get_name() != "headless":
		draw_texture_rect(stage.view.get_texture(), _board, false)
	_key("back", "Назад", "Esc")
	var title_left := pad + 184
	var span := _board.size.x - 430.
	_label("С МЕСТА СОБЫТИЙ   /   " + _town.to_upper(),Rect2(title_left,top-77.,span,26),16,COLORS[0],true,HORIZONTAL_ALIGNMENT_LEFT)
	_label(run.title, Rect2(title_left,top-51.,span,42),30,PAPER,true,HORIZONTAL_ALIGNMENT_LEFT)
	var clock := int(run.elapsed*10.)
	_label("%02d:%02d.%d" % [floori(clock/600.),int(clock*.1)%60,clock%10],
		Rect2(_board.end.x-255.,top-69.,205.,53.),27,PAPER,true)
	draw_circle(Vector2(_board.end.x-40.,top-42.), 8., COLORS[1])
	if run.result >= 0:
		_summary()
	else:
		for i in 2:
			_marker(i)
		if run.mode == Assignment.MAGNET:
			var guide := _board.position + stage.aim() * _board.size
			var chosen := run.zone(run.magnet_head(), run.reach())
			var tint: Color = COLORS[chosen] if chosen >= 0 else PAPER
			draw_arc(guide,11.,0.,TAU,28,DARK,4.,true)
			draw_arc(guide,11.,0.,TAU,28,tint,2.,true)
			draw_circle(guide,3.,tint)
		if run.timer > 0. and run.mode in [Assignment.ROAD, Assignment.RIVER]:
			var pct := run.timer / (.46 if run.mode == Assignment.ROAD else .32)
			var left := _board.get_center().x-92.
			draw_rect(Rect2(left, _board.end.y-18, 184., 8.),INK)
			draw_rect(Rect2(left, _board.end.y-18, 184.*clampf(pct,0.,1.), 8.),AMBER)
	var info := str(GUIDE[run.mode]) if run.note_left <= .0 else run.note
	if run.result >= 0:
		info = "Только после отправки очевидцы запомнят эту историю."
	_label(info, Rect2(pad, _board.end.y+2.,_board.size.x,51),22,AMBER if run.note_left > 0 else PAPER,true)
	_key("left","Сначала" if run.result >= 0 else "Влево","A")
	_key("right","К разговору" if run.result >= 0 else "Вправо","D")
	_key("action","В номер" if run.result >= 0 else str(PRESS[run.mode]),"Пробел",true)


func _marker(i: int) -> void:
	var pt := _board.position + stage.label(i) * _board.size
	var x := clampf(pt.x, _board.position.x+141.,_board.end.x-141.)
	var y := clampf(pt.y, _board.position.y+10.,_board.end.y-79.)
	var box := Rect2(x-135., y, 270., 61.)
	_plate(box,Color("#0b2633ef"),9,COLORS[i])
	var label := "ПО СОВЕСТИ" if i == 0 else "ПО-ЧЁРТОВСКИ"
	if run.mode == Assignment.TRAY:
		label += "   ·   %d / 2" % run.score[i]
	_label(label,Rect2(x-127.,y+4.,254.,20.),14,COLORS[i],true)
	_label(run.targets[i],Rect2(x-127.,y+22.,254.,34.),21,PAPER,true)


func _summary() -> void:
	var side := run.result
	var tint: Color = COLORS[side]
	var width := minf(840., _board.size.x*.90)
	var box := Rect2(_board.get_center().x-width*.5,_board.position.y+16.,width,148.)
	if run.mode == Assignment.RIVER:
		box.position.y = _board.end.y-box.size.y-16.
	_plate(box,Color("#081f2af8"),12,tint)
	_label(("РЕПОРТАЖ   /   " if side == 0 else "ПРОДЕЛКА   /   ") + str(run.targets[side]).to_upper(),
		Rect2(box.position+Vector2(18.,9.),Vector2(width-36.,42.)),23,tint,true)
	draw_multiline_string(FONT, box.position+Vector2(22.,74.),run.quote(),HORIZONTAL_ALIGNMENT_CENTER,
		width-44.,21,3,PAPER)
