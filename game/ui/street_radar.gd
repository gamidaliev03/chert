extends Control

# The radar uses world X/Z in metres. North is up in both the radar and the printed atlas.
const INK := Color("#10232e")
const Friends:=preload("res://vehicles/friends/catalog.gd")
var people:=PackedVector2Array()
var parked:=[]
var hunters:=PackedVector2Array()
const PAPER := Color("#fff0ce")
const TARGET := Color("#ffc365")
const PLAYER := Color("#86e1d5")
var red_sites := {}
var geometry: Array = []
var nearby: Array = []
var center := Vector2.ZERO
var direction := Vector2.UP
var target := Vector2.INF
var radius_metres := 85.0
var cache_origin := Vector2.INF
var source_id := 0
var driving := false


func street(game) -> void:
	people.clear()
	parked.clear()
	hunters.clear()
	for unit:Dictionary in game.patrol.people:
		if is_instance_valid(unit.actor):
			hunters.append(Vector2(unit.actor.position.x,unit.actor.position.z))
	if not visible or not game.friday.active:
		return
	var residents=game.friday.street_people
	if is_instance_valid(residents) and not driving:
		for entry:Dictionary in residents.actors.values():
			var actor:Node3D=entry.actor
			if is_instance_valid(actor) and actor.visible and absf(actor.position.y-game.player.position.y)<6.:
				people.append(Vector2(actor.position.x,actor.position.z))
	for id:String in Friends.DRIVERS:
		var car=game.motor_pool.vehicles.get(id)
		if is_instance_valid(car) and car.visible and (not game.driving or car!=game.car):
			parked.append([Vector2(car.position.x,car.position.z),Color(Friends.PAINT[id]),car.rotation.y])


func locate(landscape, venues, at: Vector3, forward: Vector3, goal: Vector3, by_car: bool, authored: Array) -> void:
	visible = is_instance_valid(landscape)
	if not visible:
		source_id = 0
		return
	center = Vector2(at.x, at.z)
	direction = Vector2(forward.x, forward.z).normalized()
	target = Vector2(goal.x, goal.z)
	radius_metres = 124. if by_car else 62.
	if venues != null:
		red_sites = venues.reputation.data.decisions
	if source_id != landscape.get_instance_id() or center.distance_to(cache_origin) > 34.0 or driving != by_car:
		source_id = landscape.get_instance_id()
		cache_origin = center
		driving = by_car
		var extent := Vector2.ONE * (radius_metres + 75.0)
		var rect := Rect2(center - extent, extent * 2.0)
		geometry = landscape.radar_geometry(rect)
		for footprint: Dictionary in authored:
			if Rect2(footprint.start, footprint.end - footprint.start).abs().intersects(rect):
				geometry.push_front(footprint)
		nearby.clear()
		if venues != null:
			for id: String in venues.records:
				var door: Vector3 = venues.address(id)
				var point := Vector2(door.x, door.z)
				if rect.has_point(point):
					nearby.append({"at":point,"key":str(venues.records[id].settlement_id)+"/"+id})
			for city: String in venues.reputation.locations:
				for site: String in ["toilet","mall_"+city]:
					var pos: Vector3 = venues.district.refusal_point(city,site)
					var xy := Vector2(pos.x,pos.z)
					if xy.is_finite() and rect.has_point(xy):
						nearby.append({"at":xy,"key":city+"/"+site})
			var entrance: Vector3 = venues.district.refusal_point("brod","do_poluchki")
			var xy := Vector2(entrance.x,entrance.z)
			if rect.has_point(xy):
				nearby.append({"at":xy,"key":"brod/do_poluchki"})
	queue_redraw()


func _draw() -> void:
	var frame := Rect2(Vector2(2, 2), size - Vector2(4, 22))
	var origin := frame.get_center()
	var scale_factor := frame.size.y * 0.5 / radius_metres
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	draw_rect(frame, Color("#436765"))
	draw_set_transform(origin, 0.0, Vector2.ONE)
	for stroke: Dictionary in geometry:
		var a: Vector2 = (stroke.start - center) * scale_factor
		var b: Vector2 = (stroke.end - center) * scale_factor
		var width := maxf(1.3, float(stroke.get("width", 0.0)) * scale_factor)
		match stroke.kind:
			"building": draw_rect(Rect2(a, b - a).abs(), Color("#938a79"))
			"water": draw_line(a, b, Color("#4693ae"), width, true)
			"rail": draw_dashed_line(a, b, Color("#30332e"), 2, 3, true)
			_: draw_line(a, b, Color("#dfd7b6"), width, true)
	for door: Dictionary in nearby:
		var dot := (Vector2(door.at) - center) * scale_factor
		var red: bool = red_sites.get(door.key,{}).get("revealed",false)
		if red:
			draw_circle(dot,5.1,Color("#ff6258"),true,-1,true)
		draw_circle(dot, 3.4, INK, true, -1, true)
		draw_circle(dot, 2.1, Color("#ff6258") if red else Color("#e8a4bb"), true, -1, true)
	for person:Vector2 in people:
		var pt:Vector2=(person-center)*scale_factor
		if pt.length()>9.:
			draw_circle(pt,1.7,Color("#0b2b2cbd"),true,-1,true)
			draw_circle(pt,1.14,Color("#d0f5f5e6"),true,-1,true)
	for point:Vector2 in hunters:
		var pt:Vector2=(point-center)*scale_factor
		draw_circle(pt,5.8,INK,true,-1,true)
		draw_circle(pt,4.1,Color("#ff5940"),true,-1,true)
		draw_circle(pt,1.5,PAPER,true,-1,true)
	for car:Array in parked:
		var pt:Vector2=(car[0]-center)*scale_factor
		if pt.length()>8.:
			var line:=Vector2(-sin(car[2]),-cos(car[2]))*2.25
			draw_circle(pt,5.65,INK,true,-1,true)
			draw_line(pt-line,pt+line,car[1],4.8,true)
			draw_circle(pt+line,1.58,PAPER,true,-1,true)
	if target.is_finite():
		var pin := (target - center) * scale_factor
		var margin := frame.size * 0.5 - Vector2(8, 8)
		pin /= maxf(1.0, maxf(absf(pin.x) / margin.x, absf(pin.y) / margin.y))
		draw_circle(pin,6.5,INK,true,-1,true)
		draw_colored_polygon(PackedVector2Array([pin + Vector2.UP * 5, pin + Vector2.RIGHT * 5, pin + Vector2.DOWN * 5, pin + Vector2.LEFT * 5]), TARGET)
	draw_circle(Vector2.ZERO,9.55,Color("#132630d5"),true,-1,true)
	var side := direction.orthogonal()
	var arrow := PackedVector2Array([direction * 8.0, -direction * 5.5 + side * 5.5, -direction * 3.0, -direction * 5.5 - side * 5.5])
	draw_colored_polygon(arrow, PLAYER)
	arrow.append(arrow[0])
	draw_polyline(arrow, INK, 1.3, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(frame, INK, false, 3.0)
	draw_rect(Rect2(0, frame.end.y, size.x, size.y - frame.end.y), INK)
	var font := get_theme_default_font()
	draw_string_outline(font, Vector2(8, 16), "С", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, INK)
	draw_string(font, Vector2(8, 16), "С", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, PAPER)
	draw_string(font, Vector2(8, size.y - 5), "M   Карта", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, PAPER)
	draw_string(font, Vector2(0, size.y - 5), "%d м" % roundi(radius_metres * 2), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 8, 12, PAPER)
