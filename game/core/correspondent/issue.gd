extends Control

## A souvenir from the live edition. The picture is an in-memory crop of
## the actual playfield or exchange. It never enters a save or the album.
const FONT := preload("res://ui/fonts/GolosText.ttf")
const Assignment := preload("res://sim/serial_assignment.gd")
const Board := preload("res://core/correspondent/board.gd")
const PHOTO := &"correspondent_frame"
const INK := Color("#102d32")
const RED := Color("#b9402e")
const TEAL := Color("#00695c")
const SHEET := Color("#f4e6bf")
const HANDLE := Rect2(24.,487.,414.,76.)
const SIZE := Vector2(462.,587.)
var _serial
var _game
var _panel := ""
var _town := ""
var _heading := ""
var _edition := ""
var _caption := ""
var _reason := ""
var _print := ""
var _stamp := ""
var _bad := false
var _next := ""
var _destination := ""
var _government := false
var _photo: Texture2D
var _clock := 0.
var _lit := false
var _ready_to_go := false
var _sealed := false
var _static := false
var _center := Vector2.ZERO
var _scale := .0
var _pose := Transform2D.IDENTITY
var _icon := Board.new()
var _bold: FontVariation
var _operator := ""


static func _film(subject: Control, focus: Vector2) -> Texture2D:
	if DisplayServer.get_name()=="headless" or not subject.is_visible_in_tree():
		return null
	var viewport := subject.get_viewport()
	if viewport==null or viewport.get_visible_rect().size.x<100.:
		return null
	var texture := viewport.get_texture()
	if texture==null:
		return null
	var frame := texture.get_image()
	if frame==null or frame.is_empty():
		return null
	var pixel := Vector2(frame.get_size())
	var width := minf(pixel.x*.79,pixel.y*.934)
	if width<100.:
		return null
	var crop := Vector2(width,width*.5)
	var start := (focus*pixel-.5*crop).clamp(Vector2.ZERO,pixel-crop)
	var photo := frame.get_region(Rect2i(Vector2i(start),Vector2i(crop)))
	photo.convert(Image.FORMAT_RGB8)
	photo.resize(768,384,Image.INTERPOLATE_BILINEAR)
	return ImageTexture.create_from_image(photo)


static func expose(serial, subject: Control, task: Assignment, focus: Vector2) -> void:
	if serial.has_meta(PHOTO):
		serial.remove_meta(PHOTO)
	var photo := _film(subject,focus)
	if photo:
		serial.set_meta(PHOTO,{"town":task.id,"issue":task.issue,"picture":photo,"caption":task.targets[task.result]})


static func collect(serial, subject: Control, town: String, handover: bool) -> Dictionary:
	var job: Dictionary = serial.tour.data.jobs[town]
	var captured: Dictionary = serial.get_meta(PHOTO,{})
	if captured.get("town","")==town and captured.get("issue",-1)==int(job.issued):
		return captured
	if not handover:
		return {}
	return {"picture":_film(subject,Vector2(.5,.435))}


func show_issue(serial, town: String, verb: String, before: int, capture: Dictionary) -> void:
	_serial = serial
	_game = serial.game
	_town = town
	_panel = str(_game.panel)
	_static = bool(_game.hud.reduced)
	var refusal := _panel=="serial_refusal"
	var job: Dictionary = serial.tour.data.jobs[town]
	var payment := int(serial.rules.cash()) - before
	var place := str(serial.tour.place(town))
	_edition = "%s   /   № %d" % [place.to_upper(),int(job.issued)]
	_heading = str(serial.tour.title(town))
	_photo = capture.get("picture")
	_operator = str(Assignment.EDITIONS[town][0])
	_caption = str(capture.get("caption",""))
	if _caption.is_empty():
		_caption = "Кредит не открыли" if refusal else str(serial.tour.NEWS[town][2])
	if _caption.length()>0:
		_caption = _caption.left(1).to_upper()+_caption.substr(1)
	_bad = refusal or verb=="keep" or job.latest=="trick"
	if refusal:
		_reason = "Репутация"
		_print = "%d / 20" % serial.tour.rep.count()
		_stamp = "ОТКАЗ"
	elif verb=="keep":
		_reason = "Долг соседу"
		_print = "%d ₽" % serial.tour.PRICE
		_stamp = "ДОЛГ"
	elif payment>0:
		_reason = "Гонорар"
		_print = "+%d ₽" % payment
		_stamp = "СДАНО"
	elif _bad:
		_reason = "Заметили подвох"
		_print = "Без гонорара"
		_stamp = "ЗАМЕТИЛИ"
	else:
		_reason = "Новый материал"
		_print = "В печати"
		_stamp = "СДАНО"
	if town=="bereg" and refusal and not serial.world.mayor.state.betrayed:
		_government = true
		_destination = "К мэру"
	else:
		_next = str(serial.tour.next_town(town))
		_destination = "К выпускам" if _next.is_empty() else str(serial.tour.place(_next))
	if serial.has_meta(PHOTO):
		serial.remove_meta(PHOTO)
	_bold = FontVariation.new()
	_bold.base_font = FONT
	_bold.variation_embolden = 1.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	name = "NewspaperFrontPage"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_game.hud.overlay.add_child(self)
	resized.connect(_layout)
	_layout()
	if _static:
		_clock = 1.
		_sealed = true
	_ready_to_go = true
	_game.sound.cue("flip",-21.)
	queue_redraw()


func _layout() -> void:
	var room := Rect2(591.,39.,size.x-629.,size.y-78.)
	_scale = minf(1.24,minf(room.size.x/(SIZE.x+32.),room.size.y/(SIZE.y+27.)))
	_center = room.get_center()
	_position()
	queue_redraw()


func _position() -> void:
	var intro := 1.-smoothstep(.0,.34,_clock)
	var tilt := .0 if _static else .037-.18*intro
	var center := _center+Vector2(35.*intro,247.*intro)
	_pose = Transform2D(tilt, Vector2.ONE*_scale,.0,center).translated_local(-SIZE*.5)


func _process(dt: float) -> void:
	if not _ready_to_go or not is_visible_in_tree() or _clock>=1.:
		return
	_clock += minf(.1,dt)
	if _clock>.37 and not _sealed:
		_sealed = true
		_game.sound.cue("latch",-20.)
	_position()
	queue_redraw()


func _go() -> void:
	if not _ready_to_go or _game.mode!="modal" or _game.panel!=_panel:
		return
	_ready_to_go = false
	_game.sound.cue("choose",-21.)
	if _government:
		_serial._track(true)
	elif not _next.is_empty():
		_serial.select_town(_next)
	else:
		_serial.town_journal()


func _input(event: InputEvent) -> void:
	if not _ready_to_go or not is_visible_in_tree() or _scale<.58 or _clock<.28:
		return
	var accept := event.is_action_pressed("act")
	if event is InputEventMouseMotion:
		var over: bool = HANDLE.has_point(_pose.affine_inverse()*event.position)
		if _lit!=over:
			_lit=over
			queue_redraw()
		return
	if event is InputEventScreenTouch and event.pressed and not event.canceled:
		accept = HANDLE.has_point(_pose.affine_inverse()*event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and event.device!=-1:
		accept = HANDLE.has_point(_pose.affine_inverse()*event.position)
	if accept:
		get_viewport().set_input_as_handled()
		_go()


func _draw() -> void:
	if _scale<.58 or not _ready_to_go:
		return
	draw_set_transform_matrix(_pose)
	var sheet := Rect2(Vector2.ZERO,SIZE)
	draw_rect(Rect2(Vector2(9.,17.),SIZE),Color("#091b2375"))
	draw_set_transform_matrix(_pose.rotated_local(-.045))
	draw_rect(sheet,Color("#c8b985"))
	draw_set_transform_matrix(_pose)
	draw_rect(sheet,SHEET)
	draw_rect(sheet,Color("#fff8dc"),false,2.)
	draw_rect(Rect2(16.,15.,430.,83.),INK)
	_line("КРАЙ",Vector2(28.,18.),196.,74.,62,SHEET)
	_line("МЕСТНАЯ ГАЗЕТА",Vector2(227.,26.),191.,30.,16,SHEET,HORIZONTAL_ALIGNMENT_RIGHT)
	_line(_edition,Vector2(225.,55.),193.,32.,17,Board.COOL,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(16.,104.,430.,6.),RED)
	_line(_heading,Vector2(24.,113.),414.,53.,31,INK,HORIZONTAL_ALIGNMENT_CENTER)
	var foto := Rect2(24.,170.,414.,207.)
	draw_rect(foto.grow(4.),INK)
	if _photo:
		draw_texture_rect(_photo,foto,false,Color("#fff3db"))
		for y in range(3,206,4):
			draw_line(Vector2(24.,170.+y),Vector2(438.,170.+y),Color("#1d292b18"),1.)
	else:
		draw_rect(foto,Color("#42646a"))
		_icon._icon(self,str(Board.ICON[_operator]),foto.get_center(),54.,SHEET)
	_line(_caption,Vector2(24.,385.),411.,30.,19,INK)
	draw_line(Vector2(24.,418.),Vector2(438.,418.),INK,2.)
	_line(_reason,Vector2(24.,427.),186.,43.,20,INK)
	_line(_print,Vector2(205.,425.),233.,45.,28,RED if _bad else TEAL,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(HANDLE,TEAL if not _lit else Color("#08836b"))
	var offset := 0. if _static else 3.*sin(minf(_clock,.85)*PI/.85)
	_icon._icon(self,"right",HANDLE.end-Vector2(44.-offset,38.),22.,SHEET)
	if _game.hud.touch:
		_line(_destination,Vector2(47.,494.),293.,60.,28,SHEET)
	else:
		_line("E   /   МАРШРУТ",Vector2(47.,493.),239.,25.,15,Board.COOL)
		_line(_destination,Vector2(47.,515.),302.,39.,25,SHEET)
	var stamp := minf(1.,maxf(.0,(_clock-.24)/.18))
	if stamp>0.:
		var paint := RED if _bad else TEAL
		var local := _pose.translated_local(Vector2(354.,351.)).rotated_local(-.113)
		draw_set_transform_matrix(local.scaled_local(Vector2.ONE*(1.+.4*(1.-stamp))))
		var seal := Rect2(-72.,-23.,144.,46.)
		draw_rect(seal.grow(4.),SHEET)
		draw_rect(seal,paint,false,3.)
		_line(_stamp,Vector2(-68.,-22.),136.,44.,22,paint,HORIZONTAL_ALIGNMENT_CENTER)


func _line(s: String, origin: Vector2, w: float, h: float, px: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	while px>11 and _bold.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1.,px).x>w:
		px -= 1
	var baseline := origin.y+(h-_bold.get_height(px))*.5+_bold.get_ascent(px)
	draw_string(_bold,Vector2(origin.x,baseline),s,align,w,px,color)


func _exit_tree() -> void:
	_serial = null
	_game = null
	_photo = null
