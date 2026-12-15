extends CanvasLayer

signal ui_cue(sound: String, db: float)

const Faces := preload("res://ui/faces.gd")
const Marque := preload("res://ui/marque.gd")
const POSTER := preload("res://art/brod/poster.png")
const PIER := preload("res://art/brod/pier.png")
const PAPER := Color("#fff4da")
const INK := Color("#0c232b")
const AMBER := Color("#ffc358")
const DIM := Color("#c6dcdb")
const MINT := Color("#77ead1")
const CORAL := Color("#ff795f")
const GLAZE := Color("#0c252bf2")
const TYPEFACE := preload("res://ui/fonts/GolosText.ttf")

var root: Control
const Radar := preload("res://ui/street_radar.gd")
var radar: Radar
const Live:=preload("res://ui/live_hud.gd")
var live:Live
var momentum: Control
var touch := false
var needs: PanelContainer
var receipt: PanelContainer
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
var section := ""
var speaker := ""
var reduced := false
var side_content: PanelContainer
var story_label: Label
var story_bar: ProgressBar
var status_label: Label
var portrait: TextureRect
var primary_font: FontVariation
var hero_worried := false
var last_task := ""
var objective_frame: PanelContainer
var prompt_frame: PanelContainer
var task_timer := 0.0
var hide_tips := false
var menu_only := false
var chosen_index := 0
var pending_notice := ""
var story_face := -1
var outcome := ""
var race_art := ""
var auto_hint: Label
var details: Label


func _ready() -> void:
	var font: Font = TYPEFACE
	font.fallbacks = [preload("res://ui/fonts/BrodSymbols.ttf")]
	primary_font = FontVariation.new()
	primary_font.base_font = TYPEFACE
	primary_font.variation_opentype = {0x77676874: 760.0}
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _theme()
	add_child(root)
	_build_hud()
	live=Live.new()
	hud.add_child(live)


func _input(event: InputEvent) -> void:
	if overlay == null or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.physical_keycode == KEY_TAB and section == "phone" and not choices.is_empty():
		get_viewport().set_input_as_handled()
		choices[0].pressed.emit()
		return
	var index: int = event.keycode - KEY_1
	if index < 0 or index > 8:
		index = event.physical_keycode - KEY_1
	if index >= 0 and index <= 8 and index < choices.size() and is_instance_valid(choices[index]):
		get_viewport().set_input_as_handled()
		choices[index].pressed.emit()
	elif event.physical_keycode in [KEY_W, KEY_S] and not choices.is_empty():
		var focus := get_viewport().gui_get_focus_owner()
		var change := 1 if event.physical_keycode == KEY_S else -1
		choices[posmod(choices.find(focus) + change, choices.size())].grab_focus()
		get_viewport().set_input_as_handled()


func _darken(parent: Control, left: Color, right: Color, end := 1.0) -> void:
	var tint := TextureRect.new()
	var colors := Gradient.new()
	colors.colors = PackedColorArray([left, right])
	var shade := GradientTexture2D.new()
	shade.gradient = colors
	shade.width = 256
	shade.height = 1
	shade.fill_to = Vector2(end, 0)
	tint.texture = shade
	tint.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(tint)


func _picture(parent: Control, art: Texture2D) -> void:
	var image := TextureRect.new()
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image.texture = art
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(image)


func title(resume: bool, actions: Dictionary, warning: String, quiet := true) -> void:
	section = "title"
	_create_overlay(true)
	notice.get_parent().hide()
	hud.hide()
	_picture(overlay, POSTER)
	_darken(overlay,Color("#041b22bf"),Color("#041b2200"),.56)
	var frame := CenterContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	frame.offset_left = 65
	frame.offset_right = 453
	overlay.add_child(frame)
	var content := VBoxContainer.new()
	content.custom_minimum_size.x = 386
	content.add_theme_constant_override("separation", 9)
	frame.add_child(content)
	var place := _bold(_label(content, "С О Л Н Е Ч Н Ы Й    Б Р О Д", 15, MINT))
	place.add_theme_constant_override("outline_size",3)
	var logo := Marque.new()
	logo.custom_minimum_size.y = 174.0
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(logo)
	var catchline := _bold(_label(content, "За мой счёт", 32))
	catchline.add_theme_color_override("font_shadow_color",INK)
	catchline.add_theme_constant_override("shadow_offset_y",2)
	_label(content, "Обещал двору катер. Купил один билет.", 18, DIM)
	_space(content, 14)
	if resume:
		_button(content, "Продолжить", actions["resume"], true)
	_button(content, "Новая игра", actions["new_game"], not resume)
	if actions.has("episode"):
		_button(content, "Ужин с кентами   ·   Эпизод", actions["episode"])
	_button(content, "Управление и настройки", actions["help"])
	if actions.has("portable"):
		_button(content, "Перенос сохранений",actions.portable)
	if not warning.is_empty():
		_label(content, warning, 15, AMBER)
	if actions.has("cart"):
		var ticket:=preload("res://ui/hill_ticket.gd").new()
		overlay.add_child(ticket)
		ticket.pressed.connect(actions.cart)
	var build := _plate(overlay,Rect2())
	build.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	build.offset_left = -284
	build.offset_top = -56
	build.offset_right = -24
	build.offset_bottom = -20
	var text := _label(build, "БРОД   /   %s     •     %s" % [ProjectSettings.get_setting("application/config/version"), "30 КАДР/С" if quiet else "60 КАДР/С"], 14, PAPER)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reveal(frame)


func _reveal(frame: Control) -> void:
	if not reduced:
		frame.modulate.a = .22
		frame.create_tween().tween_property(frame,"modulate:a",1.0,.16).set_trans(Tween.TRANS_SINE)


func panel(kicker: String, title_text: String, body: String, rows: Array) -> void:
	_create_overlay(false)
	hud.hide()
	notice.get_parent().hide()
	var ending := section.begins_with("serial_alt_") or section in ["serial_final","reputation_final"] or (section=="intro_result" and title_text=="За мой счёт")
	var wide := section in ["phone", "help", "help_title", "campaign_journal","pockets","settings"]
	var racing:=section in ["race_card","race_result","race_dir","race_in","cart_menu","cart_offer","cart_party","cart_result"]
	if racing and not race_art.is_empty():
		var splash:Texture2D=load("res://art/brod/"+race_art+".png")
		if splash:
			_picture(overlay,splash)
			_darken(overlay,Color("#072531b8"),Color("#091e2100"),.54)
	elif ending:
		var ending_art: Texture2D = PIER
		var finale_id := "saturday" if section=="intro_result" else ("refusal" if section=="reputation_final" else outcome)
		if section.begins_with("serial_alt_"):
			finale_id = section.trim_prefix("serial_alt_")
		if finale_id in ["saturday","refusal","together","surprise","picnic","alone","skim"]:
			var path := "res://art/brod/%s.png" % finale_id
			if ResourceLoader.exists(path):
				ending_art = load(path)
		_picture(overlay, ending_art)
		_darken(overlay,Color("#051f28bf"),Color("#031f2800"),.64)
	elif menu_only:
		_picture(overlay,POSTER)
		_darken(overlay,Color("#0d2029cc"),Color("#07151b88"))
	var extent := 838 if wide else (585 if ending else (554 if racing else 526))
	var frame := CenterContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT if wide else Control.PRESET_LEFT_WIDE)
	if wide:
		frame.anchor_top = 0
		frame.anchor_bottom = 1
	frame.offset_left = 0 if wide else 34
	frame.offset_right = 0 if wide else extent+34
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(frame)
	var box := PanelContainer.new()
	box.custom_minimum_size.x = extent
	box.add_theme_stylebox_override("panel", _style(GLAZE, Color("#518385"), 16, 20))
	frame.add_child(box)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	box.add_child(scroll)
	var group := VBoxContainer.new()
	group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	group.add_theme_constant_override("separation", 5 if section in ["race_dir","city_link"] else 9)
	scroll.add_child(group)
	var scroll_ref: WeakRef = weakref(scroll)
	var group_ref: WeakRef = weakref(group)
	var fit := func() -> void:
		var live_scroll := scroll_ref.get_ref() as ScrollContainer
		var live_group := group_ref.get_ref() as VBoxContainer
		if live_scroll != null and live_group != null and not live_scroll.is_queued_for_deletion():
			live_scroll.custom_minimum_size.y = minf(live_group.get_combined_minimum_size().y, maxf(180, root.size.y - (74 if section in ["race_dir","city_link"] else 106)))
	group.minimum_size_changed.connect(fit)
	root.resized.connect(fit)
	box.tree_exiting.connect(func() -> void:
		if root.resized.is_connected(fit):
			root.resized.disconnect(fit), CONNECT_ONE_SHOT)
	fit.call_deferred()
	current_group = group
	var face_id := Faces.select(section,title_text,kicker,speaker)
	if face_id >= 0 and not ending:
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 16)
		group.add_child(head)
		Faces.insert(head,face_id,90.0)
		var message_head := VBoxContainer.new()
		message_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		message_head.alignment = BoxContainer.ALIGNMENT_CENTER
		head.add_child(message_head)
		_bold(_label(message_head, kicker, 14, MINT))
		_bold(_label(message_head,title_text,29))
	else:
		_bold(_label(group, kicker, 15, MINT))
		_bold(_label(group, title_text, 35 if ending else 30))
	if not body.is_empty():
		var story := _label(group, body, 18, PAPER if face_id>=0 else DIM)
		story.add_theme_constant_override("line_spacing", 4)
	_space(group, 3)
	var actions: Control = group
	if section == "phone":
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation",10)
		grid.add_theme_constant_override("v_separation",7)
		group.add_child(grid)
		actions=grid
	for row in rows:
		_button(actions, str(row[0]), row[1], choices.is_empty(), row[2] if row.size() > 2 else Color.TRANSPARENT)
	if touch:
		preload("res://core/unpaid/menu_swipe.gd").new().bind(scroll, group, choices)
	_reveal(frame)
	# The focus request must not move a long speech above the visible area.
	_reveal_beginning(scroll)


func _reveal_beginning(scroll:ScrollContainer) -> void:
	await get_tree().process_frame
	if is_instance_valid(scroll) and scroll.is_visible_in_tree():
		scroll.scroll_vertical = 0


func add_panel_content(content: Control) -> void:
	if not is_instance_valid(current_group):
		return
	if content.get_script() in [preload("res://ui/atlas.gd"),preload("res://ui/brod_map.gd"),preload("res://ui/routes.gd")]:
		side_content = PanelContainer.new()
		side_content.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		side_content.anchor_left = 0
		side_content.offset_left = 580
		side_content.offset_right = -34
		side_content.offset_top = 34
		side_content.offset_bottom = -34
		side_content.add_theme_stylebox_override("panel",_style(GLAZE, Color("#518385"),16,8))
		overlay.add_child(side_content)
		side_content.add_child(content)
		_reveal(side_content)
	else:
		current_group.add_child(content)
		current_group.move_child(content, mini(3,current_group.get_child_count()-1))


func _bold(label: Label) -> Label:
	label.add_theme_font_override("font",primary_font)
	return label


func clear_overlay() -> void:
	if overlay != null:
		overlay.hide()
		overlay.queue_free()
		overlay = null
	choices = []
	current_group = null
	side_content = null
	hud.show()


func touch_layout() -> void:
	touch=true
	controls.get_parent().hide()
	needs.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	needs.offset_left=22
	needs.offset_top=142
	needs.offset_right=394
	needs.offset_bottom=226
	needs.scale=Vector2(.91,.91)
	receipt.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	receipt.offset_left=22
	receipt.offset_top=228
	receipt.offset_right=394
	receipt.offset_bottom=268
	radar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	radar.offset_left=-216
	radar.offset_top=113
	radar.offset_right=-22
	radar.offset_bottom=271
	prompt_frame.offset_left=-305
	prompt_frame.offset_right=136
	prompt_frame.offset_top=-97
	prompt_frame.offset_bottom=-23
	var message_box:Control=notice.get_parent()
	message_box.offset_top=109
	message_box.offset_bottom=162
	call_label.get_parent().offset_top=287
	call_label.get_parent().offset_bottom=351
	call_label.get_parent().offset_left=-357
	call_label.get_parent().offset_right=-22


func update_status(place: String, objective: String, date: String, prompt: String) -> void:
	location_label.text = place
	objective_label.text = objective
	time_label.text = date
	if touch and prompt.contains("·") and prompt.split("·")[0].strip_edges() in ["E","F","F / E","E / F"]:
		prompt=prompt.substr(prompt.find("·")+1).strip_edges()
	if hint.text != prompt:
		hint.text = prompt
		if not prompt.is_empty():
			_reveal(prompt_frame)
	prompt_frame.visible = not prompt.is_empty()
	controls.get_parent().visible = not controls.text.is_empty() and not hide_tips and not touch


func progress(line: String, ratio: float, status: String, task_key: String = "") -> void:
	story_label.text = line
	story_label.visible = not line.is_empty()
	story_bar.visible = ratio >= 0
	story_bar.value = clampf(ratio,0,1)*100
	status_label.text = status
	status_label.visible = not status.is_empty()
	var id:=task_key if not task_key.is_empty() else line
	if last_task != id:
		if not last_task.is_empty() and not id.is_empty():
			_reveal(objective_frame)
		last_task=id


func show_transfer(body: String) -> void:
	transfer_label.text = body
	transfer_label.add_theme_color_override("font_color", CORAL if body.begins_with("−") else MINT)
	transfer_label.get_parent().show()
	_reveal(transfer_label.get_parent())
	transfer_timer.start()


func update_needs(cash: int, card: int, fullness: float, water := -1, hp := 100, scent := 0, bearing := "") -> void:
	money_label.text = "%s ₽    /    %s ₽ на карте" % [_rubles(cash),_rubles(card)]
	vitals_label.visible = water >= 0
	var danger: bool = hp < 36 or (water>=0 and water<21) or (fullness>=0 and fullness<.21)
	if hero_worried != danger:
		hero_worried = danger
		portrait.texture = Faces.portrait(15 if danger else 0)
	if water >= 0:
		vitals_label.text = "Здоровье %d    Вода %d%%    Запах %d%%" % [hp,water,scent]
		vitals_label.modulate = CORAL if water<=20 or hp<=35 else PAPER
	food_bar.visible = fullness>=0.0
	food_label.visible = fullness>=0.0
	if fullness >= 0.0:
		var percent := clampi(roundi(fullness*100.0),0,100)
		food_bar.value = percent
		food_label.text = "Пустой желудок" if percent == 0 else "Сытость %d%%" % percent
		if not bearing.is_empty():
			food_label.text += "   ·   "+bearing
		food_label.modulate = CORAL if percent<=20 else PAPER


func _rubles(amount: int) -> String:
	var digits := str(amount)
	for position in range(digits.length() - 3, 0, -3):
		digits = digits.insert(position, " ")
	return digits


func update_marker(point: Vector2, body: String, shown: bool) -> void:
	marker.visible = shown
	if shown:
		marker_label.text = body
		marker.reset_size()
		var limits := root.size
		var margin := marker.size.x*.5 + 16
		point.x = clampf(point.x,margin,limits.x-margin)
		point.y = clampf(point.y,marker.size.y+32,limits.y-106)
		if point.x < 442 + margin and point.y < objective_frame.get_rect().end.y+marker.size.y+10:
			point.y = objective_frame.get_rect().end.y+marker.size.y+10
		if point.x > limits.x-260-margin and point.y<180:
			point.y = 180
		if point.x > limits.x-205-margin and point.y>limits.y-225:
			point.y = limits.y-225
		if point.x < 424+margin and point.y>limits.y-186:
			point.y = limits.y-186
		marker.position = point - marker.size * Vector2(.5,1.0)


func message(body: String) -> void:
	notice.text = body
	_reveal(notice.get_parent())
	notice.get_parent().show()
	notice_timer.start()


func update_call(caller: String, vibrating := false) -> void:
	var plate := call_label.get_parent() as Control
	plate.visible = not caller.is_empty()
	if not caller.is_empty():
		call_label.text = ("Входящий  ·  %s   [Тел.]" if touch else "Входящий  ·  %s   [Tab]") % caller
		plate.offset_top = (287. if touch else 119.)-(3. if vibrating and not reduced else .0)
		plate.offset_bottom = plate.offset_top + 43.0


func _bar(parent: Control, paint: Color, weight: int) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.show_percentage = false
	bar.custom_minimum_size.y = weight
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#345359")
	var fill := StyleBoxFlat.new()
	fill.bg_color = paint
	for material in [track,fill]:
		material.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("background",track)
	bar.add_theme_stylebox_override("fill",fill)
	parent.add_child(bar)
	return bar


func _anchored(parent: Control, preset: int, rect: Rect2) -> PanelContainer:
	var box := _plate(parent,Rect2())
	box.set_anchors_and_offsets_preset(preset)
	box.offset_left = rect.position.x
	box.offset_top = rect.position.y
	box.offset_right = rect.end.x
	box.offset_bottom = rect.end.y
	return box


func _build_hud() -> void:
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	momentum = preload("res://ui/momentum.gd").new()
	hud.add_child(momentum)
	radar = Radar.new()
	hud.add_child(radar)
	radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radar.clip_contents = true
	radar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	radar.offset_left = -218
	radar.offset_top = -192
	radar.offset_right = -22
	radar.offset_bottom = -22
	radar.hide()

	objective_frame = _plate(hud,Rect2(22,20,379,72))
	var labels := VBoxContainer.new()
	labels.add_theme_constant_override("separation", 4)
	objective_frame.add_child(labels)
	location_label = _bold(_label(labels,"",14,MINT))
	objective_label = _bold(_label(labels,"",20))
	story_label = _label(labels,"",14,AMBER)
	story_bar = _bar(labels,AMBER,4)

	var status_box := _anchored(hud,Control.PRESET_TOP_RIGHT,Rect2(-258,20,236,46))
	var status := VBoxContainer.new()
	status_box.add_child(status)
	time_label = _bold(_label(status,"",22))
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label = _label(status,"",14,MINT)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var call_box := _anchored(hud,Control.PRESET_TOP_RIGHT,Rect2(-387,119,365,44))
	call_label = _bold(_label(call_box,"",17,AMBER))
	call_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	call_box.hide()

	prompt_frame = _anchored(hud,Control.PRESET_CENTER_BOTTOM,Rect2(-222,-82,444,55))
	prompt_frame.grow_vertical = Control.GROW_DIRECTION_BEGIN
	prompt_frame.add_theme_stylebox_override("panel",_style(AMBER,Color("#ffedbd"),13,10))
	hint = _bold(_label(prompt_frame,"",20,INK))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	var key_box := _anchored(hud,Control.PRESET_BOTTOM_LEFT,Rect2(22,-151,372,39))
	key_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	controls = _label(key_box,"",14,DIM)
	needs = _anchored(hud,Control.PRESET_BOTTOM_LEFT,Rect2(22,-106,372,84))
	needs.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation",12)
	needs.add_child(line)
	portrait = Faces.insert(line,0,63)
	var values := VBoxContainer.new()
	values.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	values.alignment = BoxContainer.ALIGNMENT_CENTER
	values.add_theme_constant_override("separation", 2)
	line.add_child(values)
	money_label = _bold(_label(values,"",16,AMBER))
	vitals_label = _label(values,"",13,PAPER)
	food_label = _label(values,"",13,PAPER)
	food_bar = _bar(values,MINT,4)

	receipt = _anchored(hud,Control.PRESET_BOTTOM_LEFT,Rect2(22,-246,372,36))
	receipt.grow_vertical = Control.GROW_DIRECTION_BEGIN
	transfer_label = _bold(_label(receipt,"",16,AMBER))
	receipt.hide()
	transfer_timer = Timer.new()
	transfer_timer.one_shot = true
	transfer_timer.wait_time = 3.1
	add_child(transfer_timer)
	transfer_timer.timeout.connect(receipt.hide)

	var notice_box := _anchored(root,Control.PRESET_CENTER_TOP,Rect2(-217,22,461,46))
	notice = _label(notice_box,"",17)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice_box.hide()
	notice_timer = Timer.new()
	notice_timer.one_shot = true
	notice_timer.wait_time = 5.2
	notice_timer.timeout.connect(notice_box.hide)
	add_child(notice_timer)
	marker = VBoxContainer.new()
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(marker)
	var marker_box := _plate(marker,Rect2())
	marker_box.add_theme_stylebox_override("panel",_style(Color("#0d252be6"),AMBER,12,5))
	marker_label = _bold(_label(marker_box,"",15,AMBER))
	marker_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	marker_label.custom_minimum_size.x = 78
	marker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var diamond := _label(marker,"◆",18,AMBER)
	diamond.add_theme_color_override("font_outline_color",INK)
	diamond.add_theme_constant_override("outline_size",4)
	diamond.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _plate(parent: Control, rect: Rect2) -> PanelContainer:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", _style(GLAZE, Color("#5ba3a683"), 12, 8))
	parent.add_child(box)
	box.position = rect.position
	box.size = rect.size
	return box


func _create_overlay(title_mode: bool) -> void:
	clear_overlay()
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(overlay)
	if not title_mode:
		_darken(overlay,Color("#05181c90"),Color("#05181c19"),.9)
		marker.hide()
	root.move_child(notice.get_parent(), -1)


func _button(parent: Control, caption: String, callback: Callable, primary := false, accent := Color.TRANSPARENT) -> void:
	var button := Button.new()
	var order := choices.size()+1
	button.text = caption
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 17 if section in ["phone","race_dir","city_link"] else 18)
	if section == "title":
		button.add_theme_font_override("font", primary_font)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.y = 50 if section=="title" else (41 if section in ["race_dir","city_link"] else 44)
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
	button.mouse_entered.connect(func() -> void:
		if button.is_visible_in_tree():
			ui_cue.emit("tick",-32.0))
	button.pressed.connect(func() -> void:
		if not button.is_queued_for_deletion() and choices.has(button):
			ui_cue.emit("choose",-22.0)
			callback.call())
	parent.add_child(button)
	if order<=9:
		for state:String in ["normal","hover","pressed","hover_pressed","disabled"]:
			var skin := button.get_theme_stylebox(state).duplicate() as StyleBox
			skin.content_margin_left = 46
			button.add_theme_stylebox_override(state,skin)
		var key := _bold(_label(button,str(order),14,MINT if not primary or accent.a>0 else INK))
		key.autowrap_mode = TextServer.AUTOWRAP_OFF
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		key.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
		key.offset_left = 12
		key.offset_top = -12
		key.offset_right = 36
		key.offset_bottom = 12
		var tile := _style(Color("#04222692") if not primary or accent.a>0 else Color("#ffde8eb0"), Color.TRANSPARENT, 5, 0)
		tile.content_margin_left=0
		tile.content_margin_right=0
		tile.shadow_size=0
		key.add_theme_stylebox_override("normal",tile)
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
	theme.set_stylebox("normal", "Button", _style(Color("#173b40f8"), Color("#396065"), 9, 8))
	theme.set_stylebox("hover", "Button", _style(Color("#2f6664"), AMBER, 9, 8))
	theme.set_stylebox("pressed", "Button", _style(Color("#b34a32"), AMBER, 9, 8))
	theme.set_stylebox("focus", "Button", _style(Color.TRANSPARENT, AMBER, 6, 7))
	theme.set_color("font_color", "Button", PAPER)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_focus_color", "Button", PAPER)
	return theme


func _style(background: Color, border: Color, radius: int, padding: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.border_color = border
	box.shadow_size = 4
	box.shadow_color = Color(0, .03, .05, .25)
	box.shadow_offset = Vector2(0,2)
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.content_margin_left = padding + 8
	box.content_margin_right = padding + 8
	box.content_margin_top = padding
	box.content_margin_bottom = padding
	return box
