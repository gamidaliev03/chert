extends Control

const INK := Color("#192821")
const ROAD := Color("#b6a68a")
const RAIL := Color("#807465")
const WATER := Color("#7ca2a4")
const BG := Color("#e8dec4")
const MARK := Color("#a55e42")

var bounds: Rect2
var strokes: Array
var places: Array
var player: Vector2
var destination: String
var select: Callable


func _init(section: Rect2, lines: Array, markers: Array, here: Vector2, target: String, callback: Callable) -> void:
	bounds = section
	strokes = lines
	places = markers
	player = here
	destination = target
	select = callback
	clip_contents = true
	custom_minimum_size = Vector2(450, 330)
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_NONE


func _draw() -> void:
	var frame := _frame()
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	draw_rect(frame, Color("#dcd0b0"))
	var font := get_theme_default_font()
	for line: Dictionary in strokes:
		var a := _screen(line.start, frame)
		var b := _screen(line.end, frame)
		if not frame.grow(6).has_point(a) and not frame.grow(6).has_point(b):
			continue
		match str(line.kind):
			"building": draw_rect(Rect2(a, b - a), Color("#c2b294"))
			"water": draw_line(a, b, WATER, maxf(7.0, float(line.width) * frame.size.x / bounds.size.x), true)
			"rail": draw_dashed_line(a, b, RAIL, 2.0, 3.0, true)
			_: draw_line(a, b, ROAD, maxf(1.0, float(line.width) * frame.size.x / bounds.size.x), true)
	for place: Dictionary in places:
		var at := _screen(place.at, frame)
		var selected: bool = place.id == destination
		var weight: int = int(place.get("weight", 1))
		draw_circle(at, 5.0 if selected else 3.7, INK)
		draw_circle(at, 3.5 if selected else 2.2, MARK if selected or weight == 2 else BG)
		if weight == 2 or selected:
			_label(font, at, str(place.label), frame)
	if bounds.has_point(player):
		var marker := _screen(player, frame)
		draw_circle(marker, 8.0, Color(0.2, 0.49, 0.39, 0.3))
		draw_circle(marker, 4.4, Color("#276c61"))
		draw_circle(marker, 2.0, BG)
	var arrow := Vector2(size.x - 26.0, 23.0)
	draw_string(font, arrow - Vector2(4, 6), "С", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
	draw_colored_polygon(PackedVector2Array([arrow, arrow + Vector2(-4, 9), arrow + Vector2(4, 9)]), INK)
	var metres := 100 if bounds.size.x < 1500.0 else 500
	var scale := float(metres) * frame.size.x / bounds.size.x
	var ruler := Vector2(18, size.y - 18)
	draw_line(ruler, ruler + Vector2(scale, 0), INK, 2)
	draw_string(font, ruler + Vector2(0, -5), "%d м" % metres, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK)


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	var frame := _frame()
	var radius := 16.0
	var chosen := ""
	for place: Dictionary in places:
		var distance: float = _screen(place.at, frame).distance_to(event.position)
		if distance < radius:
			radius = distance
			chosen = str(place.id)
	if not chosen.is_empty():
		select.call(chosen)
		accept_event()


func _label(font: Font, position: Vector2, title: String, frame: Rect2) -> void:
	var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var at := position + Vector2(7, -6)
	if at.x + width > frame.end.x:
		at.x = position.x - width - 7.0
	if at.y < frame.position.y + 14.0:
		at.y = position.y + 15.0
	draw_string_outline(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, BG)
	draw_string(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK)


func _frame() -> Rect2:
	var available := size - Vector2(26, 26)
	var scale := minf(available.x / bounds.size.x, available.y / bounds.size.y)
	var extent := bounds.size * scale
	return Rect2((size - extent) * 0.5, extent)


func _screen(at: Vector2, frame: Rect2) -> Vector2:
	return frame.position + (at - bounds.position) / bounds.size * frame.size
