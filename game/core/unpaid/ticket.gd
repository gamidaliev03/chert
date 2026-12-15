extends Control

## Tear-off work order over the street. Screen-space dialogue follows the
## actual speaker. The small bearing stays readable behind the camera.
const TYPE := preload("res://ui/fonts/GolosText.ttf")
const INK := Color("#102c30")
const GLASS := Color("#102c30eb")
const PAPER := Color("#fff4d9")
const AMBER := Color("#ffc34f")
const MINT := Color("#86edc5")
const RED := Color("#f96b48")
const AXES := ["move_left","move_right","move_forward","move_back","run"]
var game
var street
var price := 0
var paused := false
var _bold: FontVariation
var _touch := false
var _stick := -1
var _camera := -1
var _rear := -1
var _jump := -1
var _pad := Vector2.ZERO
var _drag := Vector2.ZERO
var _dark: StyleBoxFlat
var _lit: StyleBoxFlat
var _paper: StyleBoxFlat


func setup(owner, stage, amount: int) -> void:
	game = owner
	street = stage
	price = amount
	_touch = game.hud.touch
	_bold = FontVariation.new()
	_bold.base_font = TYPE
	_bold.variation_opentype = {0x77676874:755.}
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_dark = _style(GLASS)
	_lit = _style(AMBER)
	_paper = _style(PAPER)


func _style(paint: Color) -> StyleBoxFlat:
	var skin := StyleBoxFlat.new()
	skin.bg_color = paint
	skin.set_corner_radius_all(16)
	skin.shadow_size = 4
	skin.shadow_offset = Vector2(.0, 3.)
	skin.shadow_color = Color(0,0,0,.17)
	return skin


func _text(at: Vector2, content: String, px: int, color: Color, center := false, bold := false) -> void:
	var font: Font = _bold if bold else TYPE
	if center:
		at.x -= font.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * .5
	draw_string(font, at, content, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func _home() -> Vector2:
	return Vector2(154.,size.y - 148.)


func _tap() -> Rect2:
	return Rect2(size.x - 249.,19.,154.,63.)


func _button() -> Rect2:
	return Rect2(size.x - 83.,19.,63.,63.)


func _jump_button() -> Vector2:
	return size - Vector2(116.,113.)


func _rear_button() -> Vector2:
	return size - Vector2(242.,195.)


func _duck_button() -> Vector2:
	return size - Vector2(272.,72.)


func _resume() -> Rect2:
	return Rect2(size*.5 + Vector2(-186.,-8.),Vector2(372.,65.))


func _stop() -> Rect2:
	return Rect2(size*.5 + Vector2(-186.,70.),Vector2(372.,60.))


func _money() -> String:
	var balance: int = game.infamy.ledger.balance("hero")
	return "Вернуть %d ₽" % price if balance >= price else ("Внести %d ₽" % balance if balance > 0 else "Сдаться")


func _point(p: Vector2) -> String:
	if paused:
		if _resume().has_point(p):
			return "pause"
		return "pay" if _stop().has_point(p) and street.ready_to_run else ""
	if _button().has_point(p):
		return "pause"
	if _tap().has_point(p) and street.ready_to_run:
		return "pay"
	return ""


func _move(p: Vector2) -> void:
	_drag = (p - _pad).limit_length(94.)
	var v := _drag / 94.
	if absf(v.x) < .17:
		v.x = .0
	if absf(v.y) < .14:
		v.y = .0
	var levels := [-v.x,v.x,-v.y,v.y,1. if v.length() > .74 else .0]
	for i in AXES.size():
		if levels[i] > .01:
			Input.action_press(AXES[i], minf(1., levels[i] * 1.32))
		else:
			Input.action_release(AXES[i])


func _release(n: int) -> void:
	if n == _stick:
		for axis in AXES:
			Input.action_release(axis)
		_stick = -1
		_drag = Vector2.ZERO
	if n == _rear:
		street.behind = false
		_rear = -1
	if n == _jump:
		Input.action_release("jump")
		_jump = -1
	if n == _camera:
		_camera = -1


func release() -> void:
	for finger: int in [_stick,_camera,_jump,_rear]:
		if finger >= 0:
			_release(finger)


func read(e: InputEvent) -> String:
	if e.is_action_pressed("pause"):
		return "pause"
	if e.is_action_pressed("act") or e.is_action_pressed("pay_now"):
		return "pay" if street.ready_to_run else ""
	if e.is_action_pressed("crouch"):
		return "crouch"
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and e.device != -1:
		return _point(e.position)
	if e is InputEventMouseMotion and not paused and e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		game.player.aim(e.relative)
	if e is InputEventScreenTouch:
		_touch = true
		if not e.pressed or e.canceled:
			_release(e.index)
			return ""
		var at: Vector2 = e.position
		var key := _point(at)
		if paused or not key.is_empty():
			return key
		if at.distance_to(_jump_button()) < 79. and _jump < 0:
			_jump = e.index
			Input.action_press("jump")
		elif at.distance_to(_rear_button()) < 64. and _rear < 0:
			_rear = e.index
			street.behind = true
		elif at.distance_to(_duck_button()) < 57.:
			return "crouch"
		elif at.x < size.x * .46 and at.y > size.y * .32 and _stick < 0:
			_stick = e.index
			_pad = _home() if at.distance_to(_home()) < 145. else at
			_move(at)
		elif _camera < 0:
			_camera = e.index
	elif e is InputEventScreenDrag and not paused:
		if e.index == _stick:
			_move(e.position)
		elif e.index == _camera:
			game.player.aim(e.relative * 1.68)
	return ""


func _receipt() -> void:
	var at := Vector2(20.,19.)
	draw_style_box(_paper,Rect2(at,Vector2(393.,108.)))
	var center := at + Vector2(55.,54.)
	var fraction := clampf(1. - street.elapsed / street.DURATION, .0, 1.)
	var tenths := ceili((street.DURATION - street.elapsed) * 10. - .000001)
	var timer := "%0.1f" % (maxi(0,tenths) * .1)
	draw_circle(center, 40., INK, true, -1., true)
	draw_arc(center,34.,-PI*.5,TAU*fraction-PI*.5,56,AMBER if fraction > .3 else RED,4.5,true)
	_text(center + Vector2(0.,8.),timer.replace(".",","),23,PAPER,true,true)
	for i in 9:
		draw_line(at + Vector2(110.,10.+10.*i),at + Vector2(110.,14.+10.*i),Color("#bfb39b"),1.5)
	_text(at+Vector2(127.,27.),"МНЕ ТОЛЬКО СПРОСИТЬ",15,INK,false,true)
	var object := "от такси" if street.taxi else "от кассы"
	var away := clampf(street.away / street.MINIMUM, .0, 1.)
	var label := "%d м %s" % [floori(street.away), object] if away >= 1. else "Отбеги на %d м" % int(street.MINIMUM)
	_text(at+Vector2(126.,59.),label,24,INK,false,true)
	draw_line(at+Vector2(130.,77.),at+Vector2(371.,77.),Color("#e3d6bb"),8.)
	if away > .0:
		draw_line(at+Vector2(130.,77.),at+Vector2(130.+241.*away,77.),Color("#219c77") if away >= 1. else RED,8.)
	_text(at+Vector2(126.,99.),"Продержись до конца отсчёта",15,INK)


func _voice() -> void:
	if not street.ready_to_run and street.words.is_empty():
		return
	var source: Vector3 = street.actor.global_position + Vector3.UP * 1.93
	var listener: Vector3 = game.player.global_position
	var camera: Camera3D = game.camera
	var local: Vector3 = camera.global_basis.inverse() * (source - listener)
	var bearing := Vector2(local.x, local.z).normalized()
	var close: bool = street.gap < 1.92 and street.running
	var tint := RED if close else AMBER
	var line: String = street.words
	var meters := ("%.1f" % street.gap).replace(".",",")
	var body := "%s   ·   %s м" % [street.title, meters] if street.ready_to_run else str(street.title)
	if not line.is_empty():
		body = "%s   ·   %s" % [street.title, line]
	var width := _bold.get_string_size(body,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x + 65.
	var center := Vector2(size.x*.5, 155.)
	var onscreen: bool = camera.is_position_in_frustum(source) and street.gap < 15.
	if onscreen:
		center = camera.unproject_position(source) - Vector2(.0,35.)
		center.x = clampf(center.x, width*.5 + 22., size.x - width*.5 - 22.)
		center.y = clampf(center.y,157.,size.y*.56)
	elif line.is_empty():
		center = Vector2(size.x*.5, 50.)
	elif width < size.x - 885.:
		center.y = 50.
	var rect := Rect2(center - Vector2(width*.5,23.),Vector2(width,46.))
	draw_style_box(_dark,rect)
	var point := rect.position + Vector2(25.,23.)
	draw_circle(point,14.,tint,true,-1.,true)
	draw_colored_polygon(PackedVector2Array([point+bearing*9.,point-bearing*5.+bearing.orthogonal()*6.,point-bearing*5.-bearing.orthogonal()*6.]),INK)
	_text(rect.position + Vector2(48.,30.),body,19,PAPER,false,true)


func _disc(at: Vector2, radius: float, label: String, main := false) -> void:
	draw_circle(at,radius,AMBER if main else GLASS,true,-1.,true)
	draw_circle(at,radius,PAPER,false,2.,true)
	_text(at+Vector2(0.,7.),label,20,INK if main else PAPER,true,true)


func _stick_draw() -> void:
	var center := _pad if _stick >= 0 else _home()
	draw_circle(center,94.,Color("#102c3088"))
	draw_circle(center,94.,Color("#fff4d9b4"),false,2.,true)
	draw_arc(center,100., PI*1.20, PI*1.80,20,MINT if _drag.length() > 69. else AMBER,5.,true)
	draw_circle(center+_drag,39.,MINT if _drag.length() > 69. else PAPER,true,-1.,true)
	_disc(_jump_button(),68.,"Прыжок",true)
	_disc(_rear_button(),54.,"Назад",_rear >= 0)
	_disc(_duck_button(),49.,"Подкат")


func _draw() -> void:
	if not is_instance_valid(street) or not is_instance_valid(street.actor):
		return
	_receipt()
	_voice()
	if not street.result.is_empty():
		return
	var menu := _button()
	draw_style_box(_dark,menu)
	for offset: int in [-5,5]:
		draw_line(menu.get_center()+Vector2(offset,-11.),menu.get_center()+Vector2(offset,11.),PAPER,5.)
	if street.ready_to_run:
		draw_style_box(_dark,_tap())
		_text(_tap().get_center()+Vector2(.0,6.),_money(),17,PAPER,true,true)
	var message := "Левый стик до края — бег" if _touch else "Shift + WASD   Бег     ·     X   Оглянуться     ·     E   Стоп и расчёт"
	var pad := not _touch and not Input.get_connected_joypads().is_empty()
	if pad:
		message = "RB + стик   Бег     ·     B   Прыжок     ·     A   Стоп и расчёт"
	if _touch:
		_stick_draw()
	var w := _bold.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x + 46.
	var where := Vector2((size.x - w) * .5,size.y-74.)
	draw_style_box(_dark,Rect2(where,Vector2(w,52.)))
	_text(where+Vector2(23.,33.),message,18,PAPER,false,true)
	if street.ready_to_run and not street.running:
		var start := Vector2(size.x*.5,size.y - 125.)
		draw_style_box(_lit,Rect2(start-Vector2(164.,26.),Vector2(328.,52.)))
		_text(start+Vector2(0.,7.),"С первого шага — 8 секунд",20,INK,true,true)
	if paused:
		draw_rect(Rect2(Vector2.ZERO,size),Color("#0d272ccb"))
		var mid := size*.5
		draw_style_box(_paper,Rect2(mid-Vector2(211.,151.),Vector2(422.,302.)))
		_text(mid-Vector2(.0,90.),"Перевести дух",32,INK,true,true)
		_text(mid-Vector2(.0,47.),"На кону %d ₽. Счёт останется." % price,20,INK,true)
		draw_style_box(_lit,_resume())
		_text(_resume().get_center()+Vector2(0.,7.),"Дальше",23,INK,true,true)
		if street.ready_to_run:
			draw_style_box(_dark,_stop())
			_text(_stop().get_center()+Vector2(0.,7.),_money(),22,PAPER,true,true)
