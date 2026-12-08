extends Control

const LEGEND := "Бирюзовый круг — ты. Янтарное кольцо — отдельные отказы. Красный круг — тебя знает поселение. Нажми на место для подробностей."
const PAINTING := preload("res://art/atlas/regional_atlas.webp")
const SEA := Color("#202b28")
const TRACK := Color(0.95, 0.77, 0.46, 0.76)
const GOLD := Color("#ffe1a0")
const INK := Color("#212322")
const RED := Color("#ff7059")
const WARNING := Color("#ffba56")
const HERE := Color("#85e7f5")

var data: Dictionary
var standings: Dictionary
var pin_color := RED
var debts: Array
var choose: Callable
var hero_uv: Vector2
var show_routes: bool


func _init(terrain: Dictionary, reputation: Dictionary, creditors: Array, callback: Callable, here := Vector2.INF, roads_visible := false, marker_color := RED) -> void:
	pin_color = marker_color
	data = terrain
	standings = reputation
	debts = creditors
	choose = callback
	hero_uv = here
	show_routes = roads_visible
	custom_minimum_size = Vector2(420, 282)
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_NONE


func _draw() -> void:
	var span := _span()
	draw_rect(Rect2(Vector2.ZERO, size), SEA)
	draw_texture_rect(PAINTING, span, false)
	if show_routes:
		for road in data.get("roads", []):
			_path(road, Color(1, 0.92, 0.64, 0.7), 1.2, span)
		for line in data.get("rail", []):
			_path(line, INK, 2.4, span)
			_path(line, TRACK, 1.1, span)
		_path(data.get("mooring", []), Color("#faefce"), 1.6, span)
	var font := get_theme_default_font()
	for place: Dictionary in data.get("settlements", []):
		var at := span.position + Vector2(place.uv) * span.size
		var status := str(standings.get(place.id, "neutral"))
		var marked := status == "red"
		var partial := status == "warning"
		var radius := 4.4 if place.city else 3.0
		if marked:
			draw_circle(at, radius + 4.0, Color(0.6, 0.06, 0.03, 0.62), true, -1, true)
		draw_circle(at, radius + 0.9, INK, true, -1, true)
		draw_circle(at, radius - 0.8, RED if marked else GOLD, true, -1, true)
		if partial:
			draw_arc(at, radius + 2.4, -PI * .5, PI * 1.5, 16, WARNING, 1.8, true)
		if place.city and debts.is_empty():
			var title := str(place.name)
			var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			var origin := at + Vector2(6, -5)
			origin.x = minf(origin.x, span.end.x - width - 3)
			draw_string_outline(font, origin, title, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, INK)
			draw_string(font, origin, title, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#fff2d8"))
	if hero_uv.is_finite() and Rect2(Vector2.ZERO, Vector2.ONE).has_point(hero_uv):
		var here := span.position + hero_uv * span.size
		draw_arc(here, 7, 0, TAU, 20, INK, 4.2, true)
		draw_arc(here, 7, 0, TAU, 20, HERE, 2.0, true)
	var serial := 0
	for debt: Dictionary in debts:
		var mark := span.position + Vector2(debt.uv) * span.size
		var pos := mark + Vector2(-10 + (serial % 3) * 10.0, -8 - floori(serial / 3.0) * 10.0)
		draw_line(mark, pos, pin_color, 1.5)
		draw_circle(pos, 5.7, INK)
		draw_circle(pos, 4.5, pin_color)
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
	var aspect := float(PAINTING.get_width()) / PAINTING.get_height()
	var height := minf(available.y, available.x / aspect)
	var used := Vector2(height * aspect, height)
	return Rect2((size - used) * 0.5, used)


func _path(entries: Variant, color: Color, width: float, span: Rect2) -> void:
	var points := _screen(entries, span)
	if points.size() >= 2:
		draw_polyline(points, color, width, true)


func _screen(entries: Variant, span: Rect2) -> PackedVector2Array:
	var output := PackedVector2Array()
	for item: Vector2 in entries:
		output.append(span.position + item * span.size)
	return output
