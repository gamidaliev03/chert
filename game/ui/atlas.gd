extends Control

const SEA := Color("#243e47")
const LAND := Color("#8e9471")
const ISLAND := Color("#aab08a")
const STREAM := Color("#4e7b8a")
const ROAD := Color("#604e3d")
const RAIL := Color("#cfad80")
const GOLD := Color("#f4c078")
const INK := Color("#19241f")
const RED := Color("#fa8c79")

var data: Dictionary
var red_ids: Dictionary
var debts: Array
var choose: Callable


func _init(terrain: Dictionary, reputation: Dictionary, creditors: Array, callback: Callable) -> void:
	data = terrain
	red_ids = reputation
	debts = creditors
	choose = callback
	custom_minimum_size = Vector2(420, 282)
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_NONE


func _draw() -> void:
	var span := _span()
	draw_rect(Rect2(Vector2.ZERO, size), SEA)
	_polygon(data.get("coast", []), LAND, span)
	_polygon(data.get("island", []), ISLAND, span)
	for line in data.get("roads", []):
		_path(line, ROAD, 1.1, span)
	for line in data.get("rail", []):
		_path(line, RAIL, 1.8, span)
	for line in data.get("rivers", []):
		_path(line, STREAM, 2.7, span)
	_path(data.get("mooring", []), RAIL, 2.1, span)
	var font := get_theme_default_font()
	for place: Dictionary in data.get("settlements", []):
		var at := span.position + Vector2(place.uv) * span.size
		var color := RED if red_ids.get(place.id, false) else GOLD
		draw_circle(at, 4.8 if place.city else 3.0, INK)
		draw_circle(at, 2.7 if place.city else 1.6, color)
		if place.city and debts.is_empty():
			draw_string(font, at + Vector2(6, -3.0), str(place.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, INK)
	var serial := 0
	for debt: Dictionary in debts:
		var mark := span.position + Vector2(debt.uv) * span.size
		var pos := mark + Vector2(-10 + (serial % 3) * 10.0, -8 - floori(serial / 3.0) * 10.0)
		draw_line(mark, pos, RED, 1.5)
		draw_circle(pos, 5.7, INK)
		draw_circle(pos, 4.5, RED)
		draw_string(font, pos + Vector2(-3, 3), str(serial + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, INK)
		serial += 1


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if not debts.is_empty():
		return
	var span := _span()
	var nearest := 13.0
	var selected := ""
	for place: Dictionary in data.get("settlements", []):
		var at := span.position + Vector2(place.uv) * span.size
		var distance: float = at.distance_to(event.position)
		if distance < nearest:
			nearest = distance
			selected = str(place.id)
	if not selected.is_empty():
		choose.call(selected)
		accept_event()


func _span() -> Rect2:
	var available := size - Vector2(20, 20)
	var aspect := float(data.get("width_m", 8000.0)) / float(data.get("height_m", 6500.0))
	var height := minf(available.y, available.x / aspect)
	var used := Vector2(height * aspect, height)
	return Rect2((size - used) * 0.5, used)


func _polygon(entries: Array, color: Color, span: Rect2) -> void:
	var points := _screen(entries, span)
	if points.size() >= 3:
		draw_colored_polygon(points, color)


func _path(entries: Variant, color: Color, width: float, span: Rect2) -> void:
	var points := _screen(entries, span)
	if points.size() >= 2:
		draw_polyline(points, color, width, true)


func _screen(entries: Variant, span: Rect2) -> PackedVector2Array:
	var output := PackedVector2Array()
	for item: Vector2 in entries:
		output.append(span.position + item * span.size)
	return output
