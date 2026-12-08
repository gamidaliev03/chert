extends CanvasLayer

const PAPER := Color("#f4e8cf")
const INK := Color("#191f1b")
const AMBER := Color("#f4ba79")
const DIM := Color("#ccc1aa")
const GLAZE := Color(0.07, 0.095, 0.08, 0.97)
const TYPEFACE := preload("res://ui/fonts/GolosText.ttf")

var root: Control
const Radar := preload("res://ui/street_radar.gd")
var radar: Radar
var hud: Control
var overlay: Control
var marker: VBoxContainer
var marker_label: Label
var location_label: Label
var objective_label: Label
var time_label: Label
var transfer_label: Label
var transfer_timer: Timer
var controls: Label
var hint: Label
var notice: Label
var call_label: Label
var money_label: Label
var vitals_label: Label
var food_label: Label
var food_bar: ProgressBar
var notice_timer: Timer
var choices := []
var current_group: VBoxContainer


func _ready() -> void:
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _theme()
	add_child(root)
	_build_hud()


func _input(event: InputEvent) -> void:
	if overlay == null or not event is InputEventKey or not event.pressed or event.echo:
		return
	var index: int = event.keycode - KEY_1
	if event.keycode <= KEY_9 and index >= 0 and index < choices.size() and is_instance_valid(choices[index]):
		get_viewport().set_input_as_handled()
		choices[index].pressed.emit()


func title(resume: bool, actions: Dictionary, warning: String, quiet := true) -> void:
	_create_overlay(true)
	hud.hide()
	var content := VBoxContainer.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	content.offset_left = 70
	content.offset_top = -256
	content.offset_right = 480
	content.offset_bottom = 256
	content.add_theme_constant_override("separation", 8)
	overlay.add_child(content)
	_label(content, "СОЛНЕЧНЫЙ БРОД", 17, AMBER)
	var logo := _label(content, "ЧЁРТ", 105)
	var display := FontVariation.new()
	display.base_font = TYPEFACE
	display.variation_opentype = {"wght": 850}
	logo.add_theme_font_override("font", display)
	logo.add_theme_color_override("font_shadow_color", Color("#17160f"))
	logo.add_theme_constant_override("shadow_offset_x", 4)
	logo.add_theme_constant_override("shadow_offset_y", 5)
	_label(content, "От подстанции до мэрии", 30)
	_label(content, "Пятница. Твоя смена на скорой уже началась.", 18, DIM)
	_space(content, 28)
	if resume:
		_button(content, "Продолжить", actions["resume"], true)
	_button(content, "Новая игра", actions["new_game"], not resume)
	if actions.has("episode"):
		_button(content, "Отдельный эпизод · ужин с кентами", actions["episode"])
	_button(content, "Управление и настройки", actions["help"])
	if not warning.is_empty():
		_label(content, warning, 15, AMBER)
	var build := _label(overlay, "ВЕРСИЯ %s   ·   %s" % [ProjectSettings.get_setting("application/config/version"), "ТИХИЙ РЕЖИМ" if quiet else "60 КАДРОВ/С"], 14, DIM)
	build.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	build.offset_left = -325
	build.offset_top = -48
	build.offset_right = -24
	build.offset_bottom = -18
	build.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func panel(kicker: String, title_text: String, body: String, rows: Array) -> void:
	_create_overlay(false)
	hud.hide()
	var frame := CenterContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	frame.offset_left = 36
	frame.offset_right = 548
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(frame)
	var box := PanelContainer.new()
	box.custom_minimum_size.x = 504
	frame.add_child(box)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	box.add_child(scroll)
	var group := VBoxContainer.new()
	group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	group.add_theme_constant_override("separation", 8)
	scroll.add_child(group)
	var scroll_ref: WeakRef = weakref(scroll)
	var group_ref: WeakRef = weakref(group)
	var fit := func() -> void:
		var live_scroll := scroll_ref.get_ref() as ScrollContainer
		var live_group := group_ref.get_ref() as VBoxContainer
		if live_scroll != null and live_group != null and not live_scroll.is_queued_for_deletion():
			live_scroll.custom_minimum_size.y = minf(live_group.get_combined_minimum_size().y, maxf(180, root.size.y - 108))
	group.minimum_size_changed.connect(fit)
	root.resized.connect(fit)
	box.tree_exiting.connect(func() -> void: root.resized.disconnect(fit), CONNECT_ONE_SHOT)
	fit.call_deferred()
	current_group = group
	_label(group, kicker, 15, AMBER)
	_label(group, title_text, 32)
	_label(group, body, 19, DIM)
	_space(group, 5)
	for row in rows:
		_button(group, str(row[0]), row[1], choices.is_empty(), row[2] if row.size() > 2 else Color.TRANSPARENT)


func add_panel_content(content: Control) -> void:
	if is_instance_valid(current_group):
		current_group.add_child(content)
		current_group.move_child(content, 3)


func clear_overlay() -> void:
	if overlay != null:
		overlay.hide()
		overlay.queue_free()
		overlay = null
	choices = []
	hud.show()


func update_status(place: String, objective: String, date: String, prompt: String) -> void:
	location_label.text = place
	objective_label.text = objective
	time_label.text = date
	hint.text = prompt
	hint.get_parent().visible = not prompt.is_empty()


func show_transfer(body: String) -> void:
	transfer_label.text = body
	transfer_label.show()
	transfer_timer.start()


func update_needs(cash: int, card: int, fullness: float, water := -1, hp := 100, scent := 0, bearing := "") -> void:
	money_label.text = "Наличные %s ₽  ·  Карта %s ₽" % [_rubles(cash), _rubles(card)]
	vitals_label.visible = water >= 0
	if water >= 0:
		vitals_label.text = "Здоровье %d  ·  Вода %d%%  ·  Запах %d%%" % [hp,water,scent]
		vitals_label.modulate = AMBER if water <= 20 or hp <= 35 else PAPER
	food_bar.visible = fullness >= 0.0
	food_label.visible = fullness >= 0.0
	if not bearing.is_empty():
		vitals_label.tooltip_text = bearing
	if fullness >= 0.0:
		var percent := clampi(roundi(fullness * 100.0), 0, 100)
		food_bar.value = percent
		food_label.text = "Пустой желудок" if percent == 0 else "Сытость %d%%" % percent
		if not bearing.is_empty():
			food_label.text += "   ·   " + bearing
		food_label.modulate = AMBER if percent <= 20 else PAPER


func _rubles(amount: int) -> String:
	var digits := str(amount)
	for position in range(digits.length() - 3, 0, -3):
		digits = digits.insert(position, " ")
	return digits


func update_marker(point: Vector2, body: String, shown: bool) -> void:
	marker.visible = shown
	if shown:
		marker_label.text = body
		marker.position = point - marker.size * Vector2(0.5, 1.0)


func message(body: String) -> void:
	notice.text = body
	notice.get_parent().show()
	notice_timer.start()


func update_call(caller: String, vibrating := false) -> void:
	var plate := call_label.get_parent() as Control
	plate.visible = not caller.is_empty()
	if not caller.is_empty():
		call_label.text = "Входящий  ·  %s   [Tab]" % caller
		plate.offset_top = 88.0 if vibrating else 91.0
		plate.offset_bottom = plate.offset_top + 43.0


func _build_hud() -> void:
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	radar = Radar.new()
	hud.add_child(radar)
	radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radar.clip_contents = true
	radar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	radar.offset_left = -206
	radar.offset_top = -177
	radar.offset_right = -28
	radar.offset_bottom = -24
	radar.hide()
	var objective_box := _plate(hud, Rect2(28, 24, 350, 76))
	var labels := VBoxContainer.new()
	objective_box.add_child(labels)
	location_label = _label(labels, "", 15, AMBER)
	objective_label = _label(labels, "", 20)
	var status_box := _plate(hud, Rect2())
	status_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	status_box.offset_left = -280
	status_box.offset_right = -28
	status_box.offset_top = 24
	status_box.offset_bottom = 75
	time_label = _label(status_box, "", 18)
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var call_box := _plate(hud, Rect2())
	call_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	call_box.offset_left = -394
	call_box.offset_right = -28
	call_label = _label(call_box, "", 17, AMBER)
	call_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	call_box.hide()
	var hint_box := _plate(hud, Rect2())
	hint_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint_box.offset_left = -209
	hint_box.offset_right = 209
	hint_box.offset_top = -76
	hint_box.offset_bottom = -22
	hint = _label(hint_box, "", 21)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var key_box := _plate(hud, Rect2())
	key_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	key_box.offset_left = 28
	key_box.offset_right = 327
	key_box.offset_top = -212
	key_box.offset_bottom = -127
	controls = _label(key_box, "", 15)
	var needs := _plate(hud, Rect2())
	needs.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	needs.offset_left = 28
	needs.offset_right = 327
	needs.offset_top = -121
	needs.offset_bottom = -24
	var values := VBoxContainer.new()
	values.add_theme_constant_override("separation", 3)
	needs.add_child(values)
	money_label = _label(values, "", 15, PAPER)
	transfer_label = _label(values, "", 14, AMBER)
	transfer_label.hide()
	transfer_timer = Timer.new()
	transfer_timer.one_shot = true
	transfer_timer.wait_time = 2.6
	add_child(transfer_timer)
	transfer_timer.timeout.connect(transfer_label.hide)
	vitals_label = _label(values, "", 14, PAPER)
	food_label = _label(values, "", 15, PAPER)
	food_bar = ProgressBar.new()
	food_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	food_bar.show_percentage = false
	food_bar.custom_minimum_size.y = 5.0
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#3e4637")
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#caa278")
	food_bar.add_theme_stylebox_override("background", track)
	food_bar.add_theme_stylebox_override("fill", fill)
	values.add_child(food_bar)
	var notice_box := _plate(root, Rect2())
	notice_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	notice_box.offset_left = -245
	notice_box.offset_right = 245
	notice_box.offset_top = 28
	notice_box.offset_bottom = 80
	notice = _label(notice_box, "", 17)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice_box.hide()
	notice_timer = Timer.new()
	notice_timer.one_shot = true
	notice_timer.wait_time = 4.5
	notice_timer.timeout.connect(notice_box.hide)
	add_child(notice_timer)
	marker = VBoxContainer.new()
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(marker)
	var marker_box := _plate(marker, Rect2())
	marker_label = _label(marker_box, "", 15, AMBER)
	marker_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	marker_label.custom_minimum_size.x = 142
	marker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var diamond := _label(marker, "•", 17, AMBER)
	diamond.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _plate(parent: Control, rect: Rect2) -> PanelContainer:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", _style(GLAZE, Color(0.88, 0.69, 0.45, 0.24), 8, 9))
	parent.add_child(box)
	box.position = rect.position
	box.size = rect.size
	return box


func _create_overlay(title_mode: bool) -> void:
	clear_overlay()
	var tint := TextureRect.new()
	var colors := Gradient.new()
	colors.colors = PackedColorArray([Color("#161c18"), Color(0.09, 0.12, 0.1, 0.15)])
	colors.offsets = PackedFloat32Array([0.05, 1.0])
	var gradient := GradientTexture2D.new()
	gradient.gradient = colors
	gradient.width = 256
	gradient.height = 1
	gradient.fill_to = Vector2(0.83, 0)
	tint.texture = gradient
	tint.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not title_mode:
		tint.texture.gradient.colors = PackedColorArray([Color(0.05, 0.08, 0.06, 0.40), Color(0.08, 0.10, 0.08, 0.06)])
		marker.hide()
	root.add_child(tint)
	overlay = tint
	root.move_child(notice.get_parent(), -1)


func _button(parent: Control, caption: String, callback: Callable, primary := false, accent := Color.TRANSPARENT) -> void:
	var button := Button.new()
	button.text = caption
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.y = 44
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if accent.a > 0.0:
		button.add_theme_stylebox_override("normal", _style(INK, accent, 6, 7))
		button.add_theme_color_override("font_color", accent)
		button.add_theme_color_override("font_focus_color", accent)
	elif primary:
		button.add_theme_stylebox_override("normal", _style(AMBER, AMBER, 6, 7))
		button.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, PAPER, 6, 7))
		button.add_theme_color_override("font_color", INK)
		button.add_theme_color_override("font_focus_color", INK)
	button.pressed.connect(callback)
	parent.add_child(button)
	choices.append(button)
	if primary:
		button.grab_focus.call_deferred()


func _label(parent: Control, caption: String, px: int, ink := PAPER) -> Label:
	var label := Label.new()
	label.text = caption
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", ink)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _space(parent: Control, px: int) -> void:
	var spacer := Control.new()
	spacer.custom_minimum_size.y = px
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(spacer)


func _theme() -> Theme:
	var theme := Theme.new()
	theme.default_font = TYPEFACE
	theme.default_font_size = 18
	theme.set_stylebox("panel", "PanelContainer", _style(GLAZE, Color("#7b644a"), 9, 19))
	theme.set_stylebox("normal", "Button", _style(Color("#29322a"), Color("#465044"), 6, 7))
	theme.set_stylebox("hover", "Button", _style(Color("#a6734c"), AMBER, 6, 7))
	theme.set_stylebox("pressed", "Button", _style(Color("#795537"), AMBER, 6, 7))
	theme.set_stylebox("focus", "Button", _style(Color.TRANSPARENT, AMBER, 6, 7))
	theme.set_color("font_color", "Button", PAPER)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_focus_color", "Button", PAPER)
	return theme


func _style(background: Color, border: Color, radius: int, padding: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.content_margin_left = padding + 8
	box.content_margin_right = padding + 8
	box.content_margin_top = padding
	box.content_margin_bottom = padding
	return box
