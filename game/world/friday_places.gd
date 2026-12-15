extends Node3D

const Finishes := preload("res://world/brod/finishes.gd")
const POLNOCH := preload("res://art/canon_club/polnoch.tscn")

const HospitalBuilding := preload("res://world/hospital_building.gd")
const PLACES := {
	"hospital": HospitalBuilding.PLACE,
	"home": {
		"origin": Vector3(-130, 0, -14880),
		"door": Vector3(-8.15, 0, 207.45),
		"spawn": Vector3(0, 0.02, 2.20),
		"exit": Vector3(0, 0, 3.60),
		"points": {
			"table": Vector3(1.35, 0, -0.70),
			"phone": Vector3(1.35, 0, -0.70),
			"key": Vector3(1.35, 0, -0.70),
			"mother": Vector3(-2.55, 0, 0.86),
			"fridge": Vector3(-3.12, 0, -2.12),
		},
	},
	"office": {
		"origin": Vector3(-185, 0, -14879),
		"door": Vector3(-9.00, 0, 143.70),
		"spawn": Vector3(0, 0.02, 3.12),
		"exit": Vector3(0, 0, 4.55),
		"points": {
			"boss": Vector3(2.18, 0, -2.18),
			"desk": Vector3(2.77, 0, -0.45),
			"cooler": Vector3(-4.15, 0, 2.66),
			"concierge": Vector3(-2.74, 0, 1.1),
		},
	},
	"club": {
		"origin": Vector3(-245, 0, -14881),
		"door": Vector3(-11.00, 0, 79.70),
		"spawn": Vector3(0, 0.02, 4.65),
		"exit": Vector3(0, 0, 6.15),
		"points": {
			"cashier": Vector3(-4.00, 0, 1.56),
			"dance": Vector3(2.36, 0, -2.30),
			"wardrobe": Vector3(3.19, 0, 4.13),
			"booth": Vector3(0.14, 0, -4.91),
		},
	},
	"custody": {
		"origin": Vector3(-307, 0, -14881),
		"door": Vector3(25.0, 0, 106.0),
		"spawn": Vector3(0.0, 0.03, -2.20),
		"exit": Vector3(0, 0, 3.05),
		"points": {"gate": Vector3(0, 0, -0.95)},
	},
}

const COLORS := {
	"tile_white": "#cdd7c9", "tile_green":"#85a99c", "hospital_blue":"#3c6a77", "night_glass":"#384c57", "medical_seat":"#698e84",
	"home_wall": "#ecdbac", "home_base": "#77a594", "cupboard":"#619a81", "paper": "#e9d9bd",
	"linen": "#b54732", "birch": "#b79168", "wood": "#805940", "walnut": "#684c40",
	"enamel": "#b7b9ae", "steel": "#646963", "chrome": "#a8a9a1", "black": "#383b3b",
	"sage": "#43796d", "tomato": "#a1604a", "oil": "#a0895e",
	"office_wall": "#dad1bb", "office_base": "#b5aaa0", "office_green": "#596f68",
	"carpet": "#6e706f", "desk": "#987a5e", "tinted_glass": "#687988", "screen": "#333e40",
	"club_wall": "#453739", "club_base": "#583f42", "club_floor": "#534647",
	"oxblood": "#824d50", "dance_red": "#775351", "dance_charcoal": "#5d5558",
	"rubber": "#302c2e", "purple": "#775d7d", "lime": "#bccb9d",
	"concrete": "#9c9387", "clay": "#979088", "brick": "#876c64", "red_metal": "#774541",
	"blue_steel": "#667577", "amber": "#e0ba81", "window": "#baa088", "mint_glow": "#a8c6ac",
	"club_glow": "#e27c75", "club_entry": "#cf9b8d",
}

var _detail := preload("res://world/brod/room_detail.gd").new(self)
var _materials := {}
var _doors := {}
var _door_tweens := {}
var _cube := BoxMesh.new()
var _cylinder := CylinderMesh.new()
var _shapes := {}
var _body: StaticBody3D
var _key_at_home: Node3D
var _key_at_office: Node3D
var _club_dance_lamps: Array[OmniLight3D] = []
var lobby := preload("res://world/brod/club_lobby.gd").new()
var _club_marker: Label3D
var _custody_gate: AnimatableBody3D


func _ready() -> void:
	add_to_group("brod_interiors")
	_body = StaticBody3D.new()
	_body.name = "FridayVenueCollision"
	add_child(_body)
	_cylinder.radial_segments = 10
	_cylinder.rings = 0
	_cylinder.height = 1.0
	_build_exteriors()
	_flush()
	_build_home()
	_flush()
	_build_office()
	_flush()
	_build_club()
	_flush()
	_build_custody()
	_flush()
	HospitalBuilding.build(self)
	_detail.set_hour(8.)


func daylight(hour: float) -> void:
	_detail.set_hour(hour)
	lobby.paint.set_shader_parameter("night",1.-Finishes.daylight(hour))


func weather(wet: float) -> void:
	_detail.set_weather(wet)


func door(place: String) -> Vector3:
	return PLACES[place]["door"]


func spawn(place: String) -> Vector3:
	return _point_in(place, PLACES[place]["spawn"])


func exit(place: String) -> Vector3:
	return _point_in(place, PLACES[place]["exit"])


func point(place: String, marker: String) -> Vector3:
	return _point_in(place, PLACES[place]["points"][marker])


func custody_released(released: bool) -> void:
	_custody_gate.position.x = 1.7 if released else 0.0


func place_at(at: Vector3) -> String:
	for place in PLACES:
		if at.distance_squared_to(PLACES[place]["origin"]) < 160.0:
			return place
	return ""


func open(place: String, inside: bool) -> void:
	var key := _door_id(place, inside)
	var leaf: Node3D = _doors.get(key)
	if not is_instance_valid(leaf):
		return
	if _door_tweens.has(key):
		_door_tweens[key].kill()
	var motion := create_tween()
	_door_tweens[key] = motion
	motion.tween_property(leaf, "rotation:y", -PI * 0.52 if inside else PI * 0.52, 0.23).set_trans(Tween.TRANS_CUBIC)
	motion.tween_interval(1.22)
	motion.tween_property(leaf, "rotation:y", 0.0, 0.43).set_trans(Tween.TRANS_CUBIC)


func set_office_key(taken: bool, returned: bool) -> void:
	_key_at_home.visible = not taken
	_key_at_office.visible = returned


func set_club_booked(booked: bool) -> void:
	_club_marker.text = "СЕГОДНЯ ВСЕ СВОИ" if booked else "ЗАЛ СВОБОДЕН"
	_club_marker.modulate = Color("#ffe1ac") if booked else Color("#b89791")
	for lamp in _club_dance_lamps:
		lamp.light_energy = 1.6 if booked else 0.33


func _point_in(place: String, offset: Vector3) -> Vector3:
	var origin: Vector3 = PLACES[place]["origin"]
	return origin + offset


func _door_id(place: String, inside: bool) -> String:
	return place + ("_inside" if inside else "_outside")


func _build_exteriors() -> void:
	var home := door("home") - Vector3(0, 0, 0.65)
	_door_frame(home + Vector3(0,0,.192),"home",false,"sage")
	_box("sage", home + Vector3(-0.98, 1.33, 0.03), Vector3(0.51,2.65,.536), true)
	_box("sage", home + Vector3(0.98, 1.33, 0.03), Vector3(0.51,2.65,.536), true)
	_box("steel", home + Vector3(0, 2.72, 0.18), Vector3(2.84, 0.16, 1.35))
	_box("amber", home + Vector3(0, 2.47, 0.45), Vector3(0.40, 0.19, 0.053))
	_path(Vector3(-5.99, 0, 208.338), Vector2(12.08, 2.874))

	var office := door("office") - Vector3(0, 0, 0.71)
	_shell_exterior(office, 8.20, 8.0, 4.22, "office_base", "blue_steel")
	_door_frame(office, "office", false, "office_green")
	_box("office_green", office + Vector3(0, 2.72, 0.63), Vector3(3.48, 0.13, 1.65))
	_box("office_green", office + Vector3(0, 3.4, 0.335), Vector3(6.11, 0.59, 0.17))
	_text("СКОРАЯ ПОМОЩЬ", office + Vector3(0, 3.405, 0.431), 0.011, 44, "#f1e4c6")
	_text("ПОДСТАНЦИЯ   •   ВХОД", office + Vector3(0, 2.92, 0.407), 0.009, 23, "#3b4742")
	_window(office + Vector3(-2.24, 1.76, 0.25), 1.72, 1.36, "tinted_glass")
	_window(office + Vector3(2.24, 1.76, 0.25), 1.72, 1.36, "tinted_glass")
	_planter(office + Vector3(-1.45, 0, 0.86), "concrete")
	_path(Vector3(-4.85,.0,144.619),Vector2(10.17,2.712))
	_path(Vector3(-9.0,.0,148.62),Vector2(1.84,5.289))
	_lamp(office + Vector3(1.05, 2.54, 0.71), "#ffe0a9", 2.60, 0.36)

	var frontage := POLNOCH.instantiate() as Node3D
	add_child(frontage)
	var approach := frontage.get_node("Entrance") as Marker3D
	frontage.position = door("club") - approach.position
	var socket := frontage.get_node("InteriorSocket") as Marker3D
	frontage.set_meta("club_exit_world", socket.global_position)
	lobby.build(frontage)
	_sign_post(Vector3(-2.34, 0, 85.6), "ПОЛНОЧЬ", "red_metal")
	_path(Vector3(-5.76,.0,80.577),Vector2(12.42,2.554))


func _shell_exterior(face: Vector3, width: float, depth: float, height: float, paint: String, coping: String) -> void:
	var wing := (width - 1.44) * 0.50
	for side in [-1.0, 1.0]:
		var x: float = side * (wing * 0.5 + 0.72)
		_box(paint, face + Vector3(x, height * 0.5, 0), Vector3(wing, height, 0.45), true)
		_box("clay", face + Vector3(x, 0.31, 0.239), Vector3(wing, 0.62, 0.048))
		_box(paint, face + Vector3(side * (width / 2.0 - 0.125), height * 0.5, -depth * 0.49), Vector3(0.25, height, depth), true)
	_box(paint, face + Vector3(0, height * 0.5, -depth + 0.30), Vector3(width, height, 0.27), true)
	_box(paint, face + Vector3(0, (height + 2.4) / 2, 0), Vector3(1.5, height - 2.39, 0.45), true)
	_box(coping, face + Vector3(0, height + 0.095, -depth * 0.49), Vector3(width + 0.39, 0.19, depth + 0.56))
	# Behind the first doorway is a shallow vestibule that hides the portal.
	_box("office_base", face + Vector3(0, 1.57, -1.46), Vector3(4.33, 3.14, 0.20), true)
	_box("concrete", face + Vector3(0, -0.027, -0.76), Vector3(width, 0.048, 1.83))


func _build_home() -> void:
	var origin: Vector3 = PLACES.home.origin
	_room("home", 9.40, 8.22, 3.25, "home_wall", "home_base", "birch")
	# Enamel kitchen splashback.
	var back := origin + Vector3(0, 0, -3.79)
	for column in 11:
		for row in 3:
			var shade := "enamel" if (column + row * 2) % 5 < 3 else "paper"
			_box(shade, back + Vector3(-3.71 + column * 0.30, 1.01 + row * 0.24, 0.004), Vector3(0.28, 0.222, 0.05))
	_box("sage", back + Vector3(-0.95, 0.46, 0.32), Vector3(3.35, 0.92, 0.66), true)
	_box("walnut", back + Vector3(-0.95, 0.935, 0.32), Vector3(3.45, 0.068, 0.73))
	for index in 5:
		var x := -2.24 + index * 0.64
		_box("cupboard", back + Vector3(x, 0.45, 0.681), Vector3(0.596, 0.778, 0.043))
		_box("steel", back + Vector3(x, 0.73, 0.709), Vector3(0.19, 0.027, 0.023))
	_box("sage", back + Vector3(-1.89, 2.19, 0.19), Vector3(1.63, 0.61, 0.40))
	for x in [-2.30, -1.49]:
		_box("cupboard", back + Vector3(x, 2.19, 0.407), Vector3(0.76, 0.54, 0.042))
	_box("chrome", back + Vector3(-2.06, 0.977, 0.30), Vector3(0.64, 0.022, 0.46))
	_box("steel", back + Vector3(-2.06, 0.99, 0.30), Vector3(0.46, 0.025, 0.32))
	_cyl("chrome", back + Vector3(-2.06, 1.17, 0.11), Vector3(0.051, 0.40, 0.051))
	_box("chrome", back + Vector3(-2.06, 1.34, 0.188), Vector3(0.061, 0.054, 0.19))
	_box("black", back + Vector3(0.28, 0.976, 0.31), Vector3(0.49, 0.052, 0.50))
	for x in [0.16, 0.41]:
		for z in [0.18, 0.39]:
			_cyl("steel", back + Vector3(x, 1.005, z), Vector3(0.174, 0.015, 0.169))


	var fridge := origin + Vector3(-3.82, 0, -2.74)
	_box("enamel", fridge + Vector3(0, 0.92, 0), Vector3(1.02, 1.84, 0.84), true)
	_box("steel", fridge + Vector3(0, 1.30, 0.432), Vector3(1.01, 0.029, 0.024))
	_box("chrome", fridge + Vector3(0.35, 1.08, 0.449), Vector3(0.051, 0.22, 0.050))
	_box("tomato", fridge + Vector3(-0.07, 1.503, 0.435), Vector3(0.55, 0.18, 0.023))
	_text("ДО ПОЛУЧКИ\nНЕ ОТКРЫВАТЬ", fridge + Vector3(-0.07, 1.502, 0.45), 0.0048, 15, "#eee1bd")

	var kitchen_table := origin + Vector3(2.45, 0, -0.54)
	_table(kitchen_table, Vector2(1.62, 1.04), 0.81, "linen")
	_chair(kitchen_table + Vector3(0, 0, 0.94), PI, "sage")
	_chair(kitchen_table + Vector3(0, 0, -0.97), 0.0, "sage")
	_olivier(kitchen_table+Vector3.UP*.811)
	_object(preload("res://props/parcel.glb"), kitchen_table + Vector3(.506,.812,-.076),.16)
	_object(preload("res://props/chertophone.glb"), kitchen_table + Vector3(-.522,.813,.146),-.22,1.28)
	_key_at_home = _key_mesh(kitchen_table + Vector3(-.431,.814,-.185))
	_window(back + Vector3(2.66, 2.06, 0.056), 2.22, 1.48, "window")
	var rug := ShaderMaterial.new()
	rug.shader = preload("res://world/brod/kilim.gdshader")
	_materials["rug"] = rug
	_label_calendar(origin + Vector3(0.84, 1.89, -3.883), "ПЯТНИЦА")
	_box("rug", origin + Vector3(-.328,.017,.96), Vector3(2.61,.022,3.824))
	_lamp(origin + Vector3(.90,2.49,-.77), "#ffd696", 8.2,.89)
	_lamp(origin + Vector3(2.61,2.061,-3.13), "#fff0cc", 6.5,.53)
	_lamp(origin + Vector3(-.53,1.891,2.39), "#ffd58e", 6.71,.49)
	_lamp(origin + Vector3(-2.18,1.815,-3.262), "#ffd9a6", 2.33,.26)
	_detail.kitchen(origin)


func _olivier(at: Vector3) -> void:
	var breakfast := _object(preload("res://world/models/olivier.glb"),at,.0)
	breakfast.name = "OlivierForTwelve"
	for piece: MeshInstance3D in breakfast.find_children("*","MeshInstance3D",true,false):
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.lod_bias = 2.4
		var dish := ShaderMaterial.new()
		dish.shader = preload("res://world/brod/serving.gdshader")
		var finishes := {"Porcelain":0,"Silverplate":1,"BlackTea":2,"Olivier":3}
		dish.set_shader_parameter("finish",finishes.get(str(piece.name),4))
		piece.material_override = dish


func _build_office() -> void:
	var origin: Vector3 = PLACES.office.origin
	_room("office", 12.24, 10.3, 3.52, "office_wall", "office_base", "carpet")
	var desk := origin + Vector3(2.77, 0, -1.30)
	_table(desk, Vector2(2.6, 1.05), 0.81, "desk")
	_box("desk", desk + Vector3(0.84, 0.351, 0), Vector3(0.61, 0.70, 0.91))
	_chair(desk + Vector3(0, 0, -0.88), 0.0, "office_green")
	_chair(desk + Vector3(-0.52, 0, 1.17), PI, "carpet")
	_desk_monitor(desk + Vector3(0.61, 0.80, 0.0), 0.12)
	_box("paper", desk + Vector3(-0.31, 0.816, 0.20), Vector3(0.22, 0.012, 0.32), false, 0.16)
	_box("paper", desk + Vector3(-0.35, 0.819, 0.13), Vector3(0.21, 0.014, 0.31), false, -0.22)
	_key_at_office = _key_mesh(desk + Vector3(-0.64, 0.82, 0.37))
	_key_at_office.hide()

	var reception := origin + Vector3(-3.50, 0, 1.85)
	_box("desk", reception + Vector3(0, 0.49, 0.0), Vector3(2.33, 0.98, 0.71), true)
	_box("walnut", reception + Vector3(0, 1.00, 0), Vector3(2.41, 0.077, 0.82))
	_box("paper", reception + Vector3(-0.64, 1.050, 0.18), Vector3(0.28, 0.023, 0.22))
	_desk_monitor(reception + Vector3(0.61, 1.038, 0.0), 0.45)
	_text("КОНСЬЕРЖ", reception + Vector3(0, 1.66, 0.335), 0.008, 33, "#424c49")
	_chair(reception + Vector3(0, 0, -0.82), 0.0, "carpet")

	var cooler := origin + Vector3(-4.92, 0, 2.81)
	_box("enamel", cooler + Vector3(0, 0.48, 0), Vector3(0.48, 0.96, 0.45), true)
	_box("black", cooler + Vector3(0, 0.65, 0.231), Vector3(0.32, 0.20, 0.031))
	_box("tomato", cooler + Vector3(-0.08, 0.72, 0.256), Vector3(0.056, 0.04, 0.036))
	_box("office_green", cooler + Vector3(0.08, 0.72, 0.256), Vector3(0.056, 0.04, 0.036))
	_cyl("tinted_glass", cooler + Vector3(0, 1.21, 0), Vector3(0.36, 0.51, 0.36))
	_cyl("blue_steel", cooler + Vector3(0, 1.43, 0), Vector3(0.28, 0.035, 0.28))
	_window(origin + Vector3(-3.91, 2.17, -5.02), 2.45, 1.49, "window")
	_window(origin + Vector3(-0.89, 2.17, -5.02), 2.45, 1.49, "window")
	_box("desk", origin + Vector3(4.34, 0.92, -4.65), Vector3(1.84, 1.84, 0.68), true)
	for x in [3.94, 4.73]:
		for y in [0.27, 0.83, 1.38]:
			_box("office_base", origin + Vector3(x, y, -4.296), Vector3(0.73, 0.48, 0.041))
			_box("steel", origin + Vector3(x, y + 0.05, -4.268), Vector3(0.12, 0.035, 0.035))
	_label_calendar(origin + Vector3(2.90, 2.59, -5.011), "ГРАФИК СМЕН")
	_planter(origin + Vector3(5.64, 0, 3.87), "office_green")
	_lamp(origin + Vector3(1.94, 2.98, -1.25), "#ffe9d0", 9.2, .93)
	_lamp(origin + Vector3(.46,1.864,1.45), "#ffdaa3", 7.44,.44)
	_lamp(origin + Vector3(-3.28, 2.97, 1.71), "#ffe9d0", 7.46, .59)
	_detail.office(origin)
	for z in [-2.52, 1.71, 3.90]:
		_box("enamel", origin + Vector3(0, 3.31, z), Vector3(2.46, 0.13, 0.28))
		_box("amber", origin + Vector3(0, 3.239, z), Vector3(2.34, 0.022, 0.24))


func _build_custody() -> void:
	var origin: Vector3 = PLACES.custody.origin
	_room("custody", 7.40, 8.24, 2.80, "office_wall", "office_base", "concrete")
	for side in [-1, 1]:
		var x := float(side) * 2.18
		_box("office_green", origin + Vector3(x, 1.36, -.50), Vector3(2.98, 2.72, .18), true)
	_table(origin + Vector3(-2.19, 0, 1.70), Vector2(1.52, .65), .78, "desk")
	_box("wood", origin + Vector3(2.47, .36, -2.39), Vector3(1.55, .19, 1.75), true)
	_text("ДЕЖУРНАЯ ЧАСТЬ", origin + Vector3(0, 2.44, 3.987), .007, 31, "#b7b9ae")
	_text("ОЖИДАНИЕ", origin + Vector3(0, 2.46, -3.989), .008, 31, "#596f68")
	_lamp(origin + Vector3(-1.60, 2.57, -1.83), "#e7ecdb", 5.4, 1.36)
	_lamp(origin + Vector3(1.51, 2.56, 1.99), "#ffdfb8", 5.6, 1.12)
	_custody_gate = AnimatableBody3D.new()
	_custody_gate.name = "CustodyGate"
	_custody_gate.sync_to_physics = false
	add_child(_custody_gate)
	for i in 9:
		var x := -.64 + float(i) * .16
		_custody_bar(origin + Vector3(x, 1.30, -.50), Vector3(.038, 2.57, .036))
	for y in [.24, 1.20, 2.35]:
		_custody_bar(origin + Vector3(0, y, -.50), Vector3(1.32, .053, .074))
	var shield := BoxShape3D.new()
	shield.size = Vector3(1.39, 2.6, .105)
	var shape := CollisionShape3D.new()
	shape.shape = shield
	shape.position = origin + Vector3(0, 1.30, -.50)
	_custody_gate.add_child(shape)


func _custody_bar(at: Vector3, size: Vector3) -> void:
	var bar := MeshInstance3D.new()
	bar.mesh = _cube
	bar.material_override = _material("blue_steel")
	bar.position = at
	bar.scale = size
	_custody_gate.add_child(bar)


func _build_club() -> void:
	var origin: Vector3 = PLACES.club.origin
	_room("club", 15.70, 13.35, 4.05, "club_wall", "club_base", "club_floor")
	var till := origin + Vector3(-4.52, 0, 0.78)
	_box("oxblood", till + Vector3(-0.51, 0.56, -0.22), Vector3(2.27, 1.12, 0.93), true)
	_box("walnut", till + Vector3(-0.51, 1.13, -0.22), Vector3(2.36, 0.08, 1.02))
	_box("red_metal", till + Vector3(-0.51, 0.38, 0.26), Vector3(2.04, 0.50, 0.034))
	_desk_monitor(till + Vector3(-0.81, 1.18, 0.0), -0.11)
	_cyl("paper", till + Vector3(0.35, 1.23, -0.18), Vector3(0.12, 0.17, 0.13))
	_text("КАССА", till + Vector3(-0.62, 2.17, 0.079), 0.010, 31, "#f2c49f")
	_box("club_entry", till + Vector3(-0.55, 1.15, 0.304), Vector3(2.26, 0.046, 0.033))

	var wardrobe := origin + Vector3(4.72, 0, 4.03)
	_box("rubber", wardrobe + Vector3(0.39, 0.56, 0), Vector3(2.94, 1.11, 0.63), true)
	_box("walnut", wardrobe + Vector3(0.39, 1.12, 0), Vector3(3.0, 0.1, 0.72))
	_box("rubber", wardrobe + Vector3(0.4, 1.64, -1.31), Vector3(3.19, 3.1, 0.16))
	_box("chrome", wardrobe + Vector3(0.4, 2.10, -0.96), Vector3(2.95, 0.071, 0.071))
	for index in 8:
		var coat := ["walnut", "office_green", "oxblood", "rubber"][index % 4] as String
		_box(coat, wardrobe + Vector3(-0.84 + index * 0.35, 1.54, -0.87), Vector3(0.31, 0.79 - (index % 3) * 0.04, 0.20), false, (index % 3) * 0.09)
	_text("ГАРДЕРОБ", wardrobe + Vector3(0.38, 2.75, 0.06), 0.011, 26, "#d8beb0")

	for row in 9:
		for column in 10:
			var pigment := "dance_red" if (column + row) % 2 else "dance_charcoal"
			_box(pigment, origin + Vector3(-0.78 + column * 0.52, 0.006, -4.42 + row * 0.52), Vector3(0.49, 0.008, 0.49))
	var stage := origin + Vector3(0.14, 0, -5.79)
	_box("rubber", stage + Vector3(0, 0.50, 0), Vector3(3.60, 1.0, 0.90), true)
	_box("red_metal", stage + Vector3(0, 0.55, 0.472), Vector3(3.55, 0.17, 0.05))
	_box("club_glow", stage + Vector3(0, 1.03, 0.50), Vector3(3.52, 0.044, 0.056))
	_box("black", stage + Vector3(0, 1.14, 0), Vector3(1.56, 0.15, 0.40))
	for x in [-0.46, 0.46]:
		_cyl("rubber", stage + Vector3(x, 1.232, 0.02), Vector3(0.30, 0.029, 0.30))
	for x in [-2.35, 2.35]:
		_box("rubber", stage + Vector3(x, 0.80, -0.11), Vector3(0.70, 1.60, 0.52))
		_cyl("steel", stage + Vector3(x, 1.13, 0.162), Vector3(0.34, 0.04, 0.34), true)
		_cyl("black", stage + Vector3(x, 0.62, 0.164), Vector3(0.43, 0.046, 0.43), true)
	_box("red_metal", stage + Vector3(0, 2.85, -0.69), Vector3(6.41, 0.077, 0.081))
	_club_marker = _text("ЗАЛ СВОБОДЕН", stage + Vector3(0, 2.37, -0.645), 0.011, 36, "#b89791")

	for z in [-3.65, -1.38, 1.04]:
		var booth := origin + Vector3(6.53, 0.0, z)
		_box("oxblood", booth + Vector3(0, 0.36, 0), Vector3(1.35, 0.72, 1.63), true)
		_box("oxblood", booth + Vector3(0.58, 0.95, 0), Vector3(0.29, 0.70, 1.64))
		_box("walnut", booth + Vector3(-1.10, 0.61, 0), Vector3(0.71, 0.095, 0.78), true)
		_box("rubber", booth + Vector3(-1.10, 0.28, 0), Vector3(0.11, 0.56, 0.11))
	_lamp(origin + Vector3(-4.58, 3.05, 0.81), "#ffcaac", 7.78, 1.45)
	_lamp(origin + Vector3(3.36, 3.62, 3.56), "#e7a595", 7.77, 0.91)
	_club_dance_lamps.append(_lamp(origin + Vector3(2.74, 3.28, -2.78), "#f3878d", 6.25, 0.33))
	_club_dance_lamps.append(_lamp(origin + Vector3(0.04, 3.36, -4.72), "#b194cb", 6.17, 0.33))


func _room(place: String, width: float, depth: float, height: float, wall: String, trim: String, floor_paint: String) -> void:
	var origin: Vector3 = PLACES[place]["origin"]
	_box(floor_paint, origin + Vector3(0, -0.083, 0), Vector3(width, 0.166, depth), true)
	_box(wall, origin + Vector3(0, height * 0.5, -depth * 0.5), Vector3(width, height, 0.22), true)
	_box(trim, origin + Vector3(0, 0.58, -depth * 0.5 + 0.116), Vector3(width, 1.17, 0.043))
	_box("enamel" if place == "home" or place == "office" else trim, origin + Vector3(0, height + 0.06, 0), Vector3(width, 0.12, depth), true)
	for side in [-1.0, 1.0]:
		var x: float = side * width * 0.50
		_box(wall, origin + Vector3(x, height * 0.5, 0), Vector3(0.22, height, depth), true)
		_box(trim, origin + Vector3(x - side * 0.11, 0.59, 0), Vector3(0.043, 1.18, depth))
		_box("wood", origin + Vector3(x - side * 0.12, 1.18, 0), Vector3(0.046, 0.045, depth))
		var wing := (width - 1.45) * 0.5
		_box(wall, origin + Vector3(side * (wing * 0.50 + 0.725), height * 0.5, depth * 0.5), Vector3(wing, height, 0.22), true)
	_box(wall, origin + Vector3(0, (height + 2.35) * 0.5, depth * 0.5), Vector3(1.45, height - 2.34, 0.22), true)
	_door_frame(origin + Vector3(0, 0, depth * 0.5 - 0.04), place, true, trim)
	_text("ВЫХОД", origin + Vector3(0, 2.47, depth * 0.5 - 0.165), 0.009, 24, "#d6bea0", PI)


func _door_frame(center: Vector3, place: String, inside: bool, paint: String) -> void:
	for x in [-0.725, 0.725]:
		_box("walnut", center + Vector3(x, 1.18, 0), Vector3(0.16, 2.36, 0.26), true)
	_box("walnut", center + Vector3(0, 2.32, 0), Vector3(1.57, 0.12, 0.28))
	var hinge := Node3D.new()
	hinge.name = _door_id(place, inside)
	hinge.position = center + Vector3(-0.63, 0, 0)
	add_child(hinge)
	_draw_leaf(hinge, paint)
	_doors[_door_id(place, inside)] = hinge


func _draw_leaf(hinge: Node3D, paint: String) -> void:
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	hinge.add_child(body)
	var collision := CollisionShape3D.new()
	var volume := BoxShape3D.new()
	volume.size = Vector3(1.26, 2.21, 0.105)
	collision.shape = volume
	collision.position = Vector3(0.63, 1.106, 0)
	body.add_child(collision)
	# Batch both sides without detaching the trim from its animated hinge.
	var room := _shapes
	_shapes = {}
	_leaf_part(paint, Vector3(0.63, 1.105, 0), Vector3(1.26, 2.21, 0.105))
	for side in [-1.0, 1.0]:
		_leaf_part("walnut", Vector3(0.63, 0.69, side * 0.058), Vector3(1.02, 1.03, 0.032))
		_leaf_part("tinted_glass", Vector3(0.64, 1.68, side * 0.058), Vector3(0.90, 0.65, 0.032))
		_leaf_part("chrome", Vector3(1.12, 1.05, side*.109), Vector3(.16,.054,.084))
		_leaf_part("steel",Vector3(1.135,.948,side*.079),Vector3(.095,.294,.039))
		for x in [.245,.637,1.028]:
			_leaf_part("wood",Vector3(x,1.686,side*.091),Vector3(.038,.72,.041))
		for y in [1.326,2.027]:
			_leaf_part("walnut",Vector3(.634,y,side*.091),Vector3(.831,.053,.045))
		_leaf_part("wood",Vector3(.612,.733,side*.081),Vector3(.877,.818,.019))
		_leaf_part("walnut",Vector3(.612,.733,side*.093),Vector3(.791,.721,.016))
		_leaf_part("chrome",Vector3(.623,1.117,side*.126),Vector3(.358,.061,.046))

	_flush(hinge,false)
	_shapes = room


func _window(center: Vector3, width: float, height: float, paint: String) -> void:
	_box("steel", center, Vector3(width + 0.12, height + 0.11, 0.17))
	if paint == "window":
		var view_center := .546
		if center.x < -171.:
			view_center = .26 if center.x < -186.1 else .74
		_detail.outlook(center+Vector3.BACK*.116,width,height,view_center)
		_box("paper",center+Vector3(.0,-height*.51,.196),Vector3(width+.25,.079,.329))
	else:
		_box(paint, center + Vector3(0, 0, 0.099), Vector3(width, height, 0.049))
	_box("chrome", center + Vector3(0, -height * 0.51, 0.143), Vector3(width + 0.25, 0.092, 0.21))
	_box("steel", center + Vector3(-width * 0.12, 0, 0.137), Vector3(0.062, height, 0.048))
	_box("steel", center + Vector3(0, 0.12 * height, 0.137), Vector3(width, 0.052, 0.048))


func _table(center: Vector3, size: Vector2, height: float, top: String) -> void:
	_box(top, center + Vector3(0, height - 0.04, 0), Vector3(size.x, 0.08, size.y), true)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_box("wood", center + Vector3(x * (size.x * 0.5 - 0.092), height * 0.46, z * (size.y * 0.5 - 0.088)), Vector3(0.08, height * 0.92, 0.078))


func _chair(center: Vector3, yaw: float, upholstery: String) -> void:
	var basis := Basis(Vector3.UP, yaw)
	_box(upholstery, center + Vector3(0, 0.45, 0), Vector3(0.48, 0.075, 0.47), true, yaw)
	_box("wood", center + basis * Vector3(0, 0.73, -0.219), Vector3(0.48, 0.24, 0.051), false, yaw)
	for x in [-0.196, 0.196]:
		_box("steel", center + basis * Vector3(x, 0.41, -0.201), Vector3(0.041, 0.82, 0.052), false, yaw)
		_box("steel", center + basis * Vector3(x, 0.22, 0.201), Vector3(0.043, 0.44, 0.052), false, yaw)


func _desk_monitor(point: Vector3, yaw: float) -> void:
	var spin := Basis(Vector3.UP, yaw)
	_box("rubber", point + Vector3(0, 0.032, 0), Vector3(0.31, 0.062, 0.21), false, yaw)
	_box("black", point + Vector3(0, 0.161, 0), Vector3(0.085, 0.269, 0.085), false, yaw)
	_box("black", point + Vector3(0, 0.385, 0), Vector3(0.47, 0.29, 0.075), false, yaw)
	_box("screen", point + spin * Vector3(0, 0.384, 0.045), Vector3(0.42, 0.235, 0.023), false, yaw)


func _label_calendar(center: Vector3, label: String) -> void:
	_box("paper", center, Vector3(0.51, 0.66, 0.063))
	_box("tomato", center + Vector3(0, 0.214, 0.041), Vector3(0.452, 0.144, 0.031))
	_text(label, center + Vector3(0, 0.215, 0.060), 0.0043, 13, "#f7e6c5")
	for row in 5:
		for column in 7:
			_box("wood", center + Vector3(-0.162 + column * 0.053, -0.253 + row * 0.075, 0.039), Vector3(0.022, 0.018, 0.008))


func _planter(at: Vector3, container: String) -> void:
	_cyl(container, at + Vector3(0, 0.27, 0), Vector3(0.48, 0.53, 0.48))
	for index in 6:
		var yaw := index * 2.399
		var direction := Vector3(cos(yaw), 0, sin(yaw))
		var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.FORWARD, 0.38)
		_stamp("box", "sage" if index % 2 else "office_green", at + direction * 0.115 + Vector3(0, 0.69 + index * 0.033, 0), Vector3(0.16, 0.42, 0.105), basis)


func _sign_post(at: Vector3, title: String, paint: String) -> void:
	_box("steel", at + Vector3(0, 1.163, 0), Vector3(0.062, 2.31, 0.062))
	_box(paint, at + Vector3(0, 2.15, 0.049), Vector3(1.93, 0.35, 0.061))
	_text(title, at + Vector3(0, 2.153, 0.083), 0.0042, 37, "#fff1cb")


func _path(center: Vector3, size: Vector2) -> void:
	_box("concrete", center + Vector3(0, 0.009, 0), Vector3(size.x, 0.013, size.y))
	var row_count := floori(maxf(size.x, size.y) / 0.93)
	for index in row_count:
		var distance := (index - (row_count - 1) * 0.5) * 0.92
		if size.x > size.y:
			_box("clay", center + Vector3(distance, 0.017, 0), Vector3(0.026, 0.006, size.y))
		else:
			_box("clay", center + Vector3(0, 0.017, distance), Vector3(size.x, 0.006, 0.026))


func _key_mesh(at: Vector3) -> Node3D:
	return _object(preload("res://props/sanya_keys.glb"),at,.81,1.51)


func _object(scene: PackedScene, at: Vector3, yaw: float, ratio := 1.) -> Node3D:
	var prop := scene.instantiate() as Node3D
	prop.position = at
	prop.rotation.y = yaw
	prop.scale = Vector3.ONE*ratio
	add_child(prop)
	return prop


func _lamp(point: Vector3, tint: String, reach: float, energy: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = point
	light.light_color = Color(tint)
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.40
	add_child(light)
	return light


func _text(title: String, at: Vector3, scale_factor: float, size: int, tint: String, yaw := 0.0) -> Label3D:
	var label := Label3D.new()
	label.font = preload("res://ui/fonts/GolosText.ttf")
	label.text = title
	label.position = at
	label.pixel_size = scale_factor
	label.font_size = size
	label.outline_size = 0
	label.modulate = Color(tint)
	label.visibility_range_end = maxf(21.,scale_factor*size*136.)
	label.rotation.y = yaw
	add_child(label)
	return label


func _box(paint: String, at: Vector3, size: Vector3, collide := false, yaw := 0.0) -> void:
	var basis := Basis(Vector3.UP, yaw)
	_stamp("cube", paint, at, size, basis)
	if collide:
		var shape := CollisionShape3D.new()
		var volume := BoxShape3D.new()
		volume.size = size
		shape.shape = volume
		shape.transform = Transform3D(basis, at)
		_body.add_child(shape)


func _cyl(paint: String, at: Vector3, size: Vector3, horizontal := false) -> void:
	_stamp("cylinder", paint, at, size, Basis(Vector3.RIGHT, PI * 0.5) if horizontal else Basis.IDENTITY)


func _stamp(kind: String, paint: String, at: Vector3, size: Vector3, basis: Basis) -> void:
	var key := kind + "|" + paint
	if not _shapes.has(key):
		_shapes[key] = {"kind": kind, "pigment": paint, "poses": []}
	_shapes[key].poses.append(Transform3D(Basis(basis.x * size.x, basis.y * size.y, basis.z * size.z), at))


func _leaf_part(paint: String,at: Vector3,size: Vector3) -> void:
	_stamp("cube",paint,at,size,Basis.IDENTITY)


func _flush(host: Node3D = self,cast := true) -> void:
	for group in _shapes.values():
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = _cube if group.kind == "cube" else _cylinder
		instances.instance_count = group.poses.size()
		for index in group.poses.size():
			instances.set_instance_transform(index, group.poses[index])
		var renderer := MultiMeshInstance3D.new()
		renderer.multimesh = instances
		renderer.material_override = _material(group.pigment)
		if not cast or group.pigment in ["window","amber","club_glow","club_entry"]:
			renderer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		host.add_child(renderer)
	_shapes.clear()


func _material(paint: String) -> Material:
	if _materials.has(paint):
		return _materials[paint]
	if paint in ["birch","office_wall","home_wall","office_base","club_wall","brick","concrete","linen","wood","walnut","desk","carpet","club_floor","home_base"]:
		var kinds := {
			"birch": Finishes.PLANKS, "brick": Finishes.BRICK, "concrete": Finishes.PAVING,
			"linen": Finishes.CLOTH, "wood": Finishes.TIMBER, "walnut": Finishes.TIMBER,
			"desk": Finishes.TIMBER, "carpet": Finishes.CARPET, "club_floor": Finishes.PLANKS
		}
		var kind: int = kinds.get(paint, Finishes.PLASTER)
		var worn := Finishes.surface(Color(COLORS[paint]), kind, .56)
		_materials[paint] = worn
	else:
		var surface := StandardMaterial3D.new()
		surface.albedo_color = Color(COLORS[paint])
		surface.roughness = 0.87
		if paint in ["club_glow", "club_entry", "amber"]:
			surface.emission_enabled = true
			surface.emission = surface.albedo_color
			surface.emission_energy_multiplier = 0.38
		_materials[paint] = surface
	return _materials[paint]
