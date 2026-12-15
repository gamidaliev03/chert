extends RefCounted

const UPPER := 4.1
const CREAM := Color("#f0e1c6")
const DARK := Color("#3b4649")
const WOOD := Color("#a07e60")
const METAL := Color("#a5ada6")
const TINS := [Color("#aa674b"), Color("#7e8956"), Color("#c2a165"), Color("#58798d"), Color("#515664")]


func build(b, building: Node3D, design: Dictionary) -> void:
	var accent: Color = design.accent
	var wood: Color = WOOD.lerp(accent, .16)
	_food(b, building, accent, wood)
	_upper_stores(b, building, accent, wood)
	_ground_desks(b, building, accent, wood)
	for rim: float in [-2.36, 2.36]:
		_floor_strip(b, Vector3(rim, .008, -1.8), .10, 24.02, accent.lightened(.23))
	_floor_strip(b, Vector3(8.38, UPPER + .008, 3.35), .105, 15.05, accent.lightened(.34))
	_floor_strip(b, Vector3(-5.81, UPPER + .008, 3.35), .105, 15.05, accent.lightened(.34))
	for p: Vector3 in [Vector3(-10, 3.47, -1.25), Vector3(0, 7.67, 5.0),
			Vector3(-10.6, 7.41, -3.85), Vector3(12.8, 7.42, -6.25), Vector3(11.6, 3.45, -8.22)]:
		var light := OmniLight3D.new()
		light.position = p
		light.light_color = Color("#ffe5c6")
		light.light_energy = 1.25
		light.omni_range = 10.0
		light.omni_attenuation = 1.4
		building.add_child(light)


func _food(b, building: Node3D, accent: Color, wood: Color) -> void:
	for border: float in [-14.45, -8.08]:
		_floor_strip(b, Vector3(border, .009, -5.82), .12, 14.2, accent.lightened(.22))
	b.box(Vector3(-11.54, .49, 4.35), Vector3(5.32, .98, 1.02), 3, wood, 1.7, true)
	b.box(Vector3(-11.54, 1.015, 4.35), Vector3(5.42, .09, 1.09), 4, METAL)
	b.box(Vector3(-9.42, .5, 4.31), Vector3(.94, 1.0, 1.31), 4, accent, 1.6, true)
	b.box(Vector3(-11.80, 1.49, 4.13), Vector3(3.48, .083, .11), 4, DARK)
	b.box(Vector3(-11.80, 1.04, 3.93), Vector3(3.48, .052, .075), 4, DARK)
	for i in range(8):
		var x := -13.19 + float(i) * .405
		b.box(Vector3(x, 1.13, 4.11), Vector3(.28, .15, .39), 0, TINS[i % TINS.size()])
		b.box(Vector3(x, 1.21, 4.11), Vector3(.30, .032, .41), 4, CREAM)
	_register(b, Vector3(-9.65, 1.10, 4.4))
	_board(b, building, "ФУДКОРТ", Vector3(-11.8, 2.94, 3.78), 0.0, 4.45, accent)
	_board(b, building, "ПИРОГИ  •  ОБЕДЫ  •  КВАС", Vector3(-11.8, 2.13, 3.78), 0.0, 4.45, DARK, .0064)
	for x: float in [-13.5, -9.2]:
		for z: float in [-10.3, -6.27, -2.26]:
			_table(b, Vector3(x, 0, z), wood, accent)
	for i in range(3):
		b.box(Vector3(-16.32, 1.07, -1.0 + float(i) * 1.5), Vector3(.47, 2.14, 1.33), 4, DARK, 1.6, true)
		for z: float in [-.36, .0, .36]:
			for y: float in [.67, 1.05, 1.46, 1.82]:
				b.box(Vector3(-16.045, y, -1.0 + float(i) * 1.5 + z), Vector3(.05, .27, .22), 0, TINS[(i + roundi(y * 7)) % TINS.size()])


func _upper_stores(b, building: Node3D, accent: Color, wood: Color) -> void:
	var wear := Color("#77616c")
	var home := Color("#786d4c")
	var tech := Color("#395c6b")
	_board(b, building, "ОДЕЖДА", Vector3(-10.98, 7.22, 8.84), 0.0, 4.62, wear)
	_board(b, building, "ТОВАРЫ ДЛЯ ДОМА", Vector3(-10.97, 7.22, -1.31), 0.0, 4.8, home)
	_board(b, building, "ЭЛЕКТРОНИКА", Vector3(11.52, 7.22, -4.74), 0.0, 4.8, tech)
	_shelf(b, Vector3(-15.0, UPPER, 6.0), metal_for(wear), wear, 0)
	_shelf(b, Vector3(-14.9, UPPER, 1.02), metal_for(wear), wear, 0)
	_shelf(b, Vector3(-13.5, UPPER, -8.3), metal_for(home), home, 1)
	_shelf(b, Vector3(-14.6, UPPER, -4.6), metal_for(home), home, 1)
	_shelf(b, Vector3(12.9, UPPER, -11.65), metal_for(tech), tech, 2)
	_shelf(b, Vector3(13.35, UPPER, -7.35), metal_for(tech), tech, 2)
	_shelf(b, Vector3(13.85, UPPER, -3.18), metal_for(tech), tech, 2)
	_clothes(b, Vector3(-12.95, UPPER, 3.67), wear)
	_clothes(b, Vector3(-14.40, UPPER, 10.51), wear.lightened(.17))
	for z: float in [-10.0, -5.6]:
		_display(b, Vector3(-8.1, UPPER, z), wood, home)
	for z: float in [-9.8, -6.0, -1.66]:
		_display(b, Vector3(15.15, UPPER, z), wood, tech)
		b.box(Vector3(15.15, UPPER + 1.16, z), Vector3(.8, .39, .09), 4, DARK)
		b.box(Vector3(15.15, UPPER + 1.17, z + .05), Vector3(.7, .30, .022), 6, tech.lightened(.24))
	_board(b, building, "2 ЭТАЖ   /   ТОРГОВАЯ ГАЛЕРЕЯ", Vector3(2.1, 6.70, -9.75), 0.0, 6.80, accent)


func _ground_desks(b, building: Node3D, accent: Color, wood: Color) -> void:
	_desk(b, Vector3(-5.84, 0, 10.8), wood, accent, 2.18)
	_register(b, Vector3(-5.83, 1.01, 10.8))
	_board(b, building, "КАССА", Vector3(-5.84, 2.56, 10.62), 0.0, 2.2, accent)
	_desk(b, Vector3(-.84, 0, -11.49), wood, accent, 3.15)
	_register(b, Vector3(-.84, 1.01, -11.49))
	_board(b, building, "АДМИНИСТРАЦИЯ", Vector3(-.84, 2.62, -11.35), 0, 3.8, accent)
	_desk(b, Vector3(15.4, 0, -10.29), wood, accent, 1.63)
	_register(b, Vector3(15.44, 1.0, -10.29))
	_board(b, building, "ПРИЁМКА", Vector3(14.98, 2.62, -10.65), -PI * .5, 2.46, DARK)
	_board(b, building, "ФУДКОРТ   ←     1 ЭТАЖ      ГАЛЕРЕЯ   →", Vector3(0, 2.89, 8.35), 0, 8.1, accent)
	for i in range(4):
		var p := Vector3(11.79 + float(i % 2) * .87, .11, -6.92 + floori(i / 2.0) * 1.35)
		b.box(p, Vector3(.82, .22, 1.17), 3, wood, 1.4, true)
		b.box(p + Vector3.UP * .40, Vector3(.73, .61, .96), 0, TINS[i], 1.2, true)
		b.box(p + Vector3(.05, .51, .492), Vector3(.32, .14, .014), 4, CREAM)
	for pile: int in range(3):
		b.box(Vector3(15.52, .25 + pile * .42, -7.4), Vector3(1.0, .42, .75), 0, WOOD, 1.0, true)


func _desk(b, at: Vector3, wood: Color, accent: Color, width: float) -> void:
	b.box(at + Vector3.UP * .49, Vector3(width, .98, .80), 3, wood, 1.4, true)
	b.box(at + Vector3.UP * 1.00, Vector3(width + .095, .08, .84), 4, METAL)
	b.box(at + Vector3(0, .64, .407), Vector3(width * .85, .35, .044), 4, accent)


func _register(b, at: Vector3) -> void:
	b.box(at + Vector3.UP * .13, Vector3(.40, .25, .42), 4, DARK)
	b.box(at + Vector3(-.09, .285, .03), Vector3(.25, .13, .08), 6, Color("#84988f"))
	b.box(at + Vector3(.30, .19, -.065), Vector3(.14, .085, .13), 4, METAL)


func _table(b, at: Vector3, wood: Color, accent: Color) -> void:
	b.box(at + Vector3.UP * .40, Vector3(.19, .79, .19), 4, DARK)
	b.box(at + Vector3.UP * .78, Vector3(1.56, .075, .86), 3, wood, 1.4, true)
	b.box(at + Vector3(.19, .835, .11), Vector3(.44, .035, .31), 4, accent)
	for side: float in [-1.0, 1.0]:
		var seat := at + Vector3(0, .43, side * .79)
		b.box(seat, Vector3(.62, .13, .54), 4, accent, 1.0, true)
		b.box(seat + Vector3(0, .17, side * .23), Vector3(.63, .48, .095), 3, wood, 1.2, true)
		for x: float in [-.23, .23]:
			b.box(seat + Vector3(x, -.22, 0), Vector3(.08, .39, .44), 4, DARK)


func _shelf(b, at: Vector3, frame: Color, tone: Color, section: int) -> void:
	b.collider(at + Vector3.UP * .95, Vector3(2.31, 1.9, .69))
	for x: float in [-1.11, 1.11]:
		b.box(at + Vector3(x, .98, 0), Vector3(.082, 1.95, .72), 4, frame)
	b.box(at + Vector3(0, .99, -.36), Vector3(2.16, 1.92, .075), 3, tone)
	for level in range(4):
		var y := .24 + float(level) * .43
		b.box(at + Vector3(0, y, 0), Vector3(2.2, .054, .71), 4, frame)
		for slot in range(5):
			var p := at + Vector3(-.82 + float(slot) * .397, y + .12, .03)
			var flavor: Color = TINS[(level + slot) % TINS.size()]
			if section == 0:
				b.box(p, Vector3(.32, .13, .48), 3, flavor, 1.3)
				b.box(p + Vector3(0, .074, .042), Vector3(.29, .045, .41), 3, flavor.lightened(.22))
			elif section == 1:
				b.box(p, Vector3(.31, .19, .37), 2, flavor.lightened(.26), 1.0)
				b.box(p + Vector3(0, .10, .0), Vector3(.24, .049, .26), 4, CREAM)
			else:
				b.box(p, Vector3(.30, .22, .315), 0, flavor.lightened(.22), 1.2)
				b.box(p + Vector3(0, 0, .164), Vector3(.19, .10, .012), 6, DARK, 1.0)


func _clothes(b, at: Vector3, tone: Color) -> void:
	b.collider(at + Vector3.UP * .61, Vector3(2.08, 1.22, .73))
	for x: float in [-.98, .98]:
		b.box(at + Vector3(x, .8, 0), Vector3(.072, 1.59, .072), 4, METAL)
	b.box(at + Vector3.UP * 1.56, Vector3(2.04, .063, .062), 4, METAL)
	for i in range(8):
		var p := at + Vector3(-.81 + float(i) * .231, 1.14, 0)
		b.box(p, Vector3(.14, .59 + (i % 2) * .16, .53), 3, tone.lerp(TINS[i % TINS.size()], .65), 1.2)
		b.box(p + Vector3(0, .36, 0), Vector3(.057, .13, .057), 4, WOOD)


func _display(b, at: Vector3, wood: Color, tone: Color) -> void:
	b.box(at + Vector3.UP * .43, Vector3(.96, .86, .73), 3, wood, 1.4, true)
	b.box(at + Vector3.UP * .89, Vector3(1.02, .075, .80), 4, tone, 1.1)
	b.box(at + Vector3(.26, .97, .17), Vector3(.15, .08, .05), 4, CREAM)


func _board(b, root: Node3D, title: String, at: Vector3, yaw: float, width: float, tone: Color, size := .010) -> void:
	b.frame(at, yaw)
	b.box(Vector3(0, 0, -.04), Vector3(width, .42, .075), 4, tone, 1.3)
	b.frame(Vector3.ZERO)
	label(root, title, at + Vector3.BACK.rotated(Vector3.UP, yaw) * .014, size, 42, yaw)


func _floor_strip(b, point: Vector3, width: float, length: float, shade: Color) -> void:
	var half := Vector3(width * .5, 0, length * .5)
	var a := point - half
	var z := point + half
	b.quad(a, Vector3(z.x, a.y, a.z), z, Vector3(a.x, z.y, z.z), Vector3.UP, 11, Vector2(1, length), shade)


static func label(root: Node3D, title: String, at: Vector3, size: float, font: int, yaw := 0.0) -> void:
	var sign := Label3D.new()
	sign.text = title
	sign.position = at
	sign.rotation.y = yaw
	sign.modulate = CREAM
	sign.outline_modulate = Color("#303435")
	sign.outline_size = 4
	sign.pixel_size = size
	sign.font_size = font
	sign.visibility_range_end = maxf(31.,size*font*126.)
	sign.double_sided = false
	root.add_child(sign)


func metal_for(tone: Color) -> Color:
	return METAL.lerp(tone, .22)
