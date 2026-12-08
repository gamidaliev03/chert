extends Node3D

const Catalog := preload("res://world/estate/catalog.gd")
const Shell := preload("res://world/brod/block_mesh.gd")
const HOME := preload("res://art/canon_home/home.tscn")
const WHITE := Color.WHITE
const WOOD := Color("#ddc6a4")
const LINEN := Color("#eee7d3")
const IRON := Color("#a1aaa6")

var property_id := ""
var floor_y := .14
var half := Vector2(2.72, 2.92)
var _front: Node3D
var _door_collision: CollisionShape3D
var _sign: Label3D
var _estate_home: Node3D
var _paper := Vector3.ZERO
var _document := Vector3.ZERO
var _bed := Vector3.ZERO
var _porch := Vector3.ZERO
var _ramp_end := 0.0
var _ramp_level := 0.0


func furnish(id: String, ground_at: Callable, material: Material) -> void:
	property_id = id
	var b := Shell.new()
	var info: Dictionary = Catalog.DATA[id]
	if id == "cottage":
		half = Vector2(3.18, 3.65)
		_estate_home = HOME.instantiate()
		add_child(_estate_home)
		_estate_home.configure_home("estate.cottage", {"street": "Крайняя", "number": "7А"}, [])
		_paper = to_local(_estate_home.activity_anchor("eat"))
		_document = Vector3(-1.82, .919, -1.23)
		_bed = to_local(_estate_home.activity_anchor("sleep"))
	else:
		if id == "loft":
			half = Vector2(4.65, 3.48)
			floor_y = 3.18
		_make_room(b, id == "loft")
	var edge := half.y + .72
	var front_height := floor_y
	if id == "cottage":
		edge = 4.16
		front_height = .105
	_ramp_end = edge + (8.30 if id == "loft" else 3.35)
	var foot := to_global(Vector3(0, 0, _ramp_end))
	_ramp_level = float(ground_at.call(foot.x, foot.z)) - global_position.y + .045
	var width := 1.75 if id == "loft" else 1.56
	_ramp(b, edge, front_height, width, id == "loft")
	_porch = Vector3(0, _ramp_level, _ramp_end + .58)
	var post_global := to_global(Vector3(1.50, 0, _ramp_end + .29))
	var post_y := float(ground_at.call(post_global.x, post_global.z)) - global_position.y
	b.box(Vector3(1.50, post_y + .80, _ramp_end + .29), Vector3(.10, 1.62, .10), 12, WOOD, 1., true)
	b.box(
		Vector3(1.50, post_y + 1.43, _ramp_end + .31), Vector3(1.60, .73, .075), 11, IRON, 1., true
	)
	_sign = _label(Vector3(1.50, post_y + 1.44, _ramp_end + .36), "", .0038, 37)
	_label(
		Vector3(1.50, post_y + 1.21, _ramp_end + .36), str(info.address).split(", ")[-1], .0027, 30
	)
	b.box(_document, Vector3(.32, .025, .23), 15, LINEN)
	b.finish(self, material)
	set_owned(false)


func _make_room(b: Shell, loft: bool) -> void:
	var w := half.x
	var d := half.y
	var f := floor_y
	var high := 2.68 if not loft else 2.92
	var paint := Color("#e5d6b6") if not loft else Color("#e7dbbd")
	var tile := 6 if not loft else 0
	var plinth := f + 2.0
	b.box(
		Vector3(0, f - plinth * .5 - .10, 0),
		Vector3(w * 2., plinth, d * 2.),
		6 if loft else 30,
		Color("#d9d0b3"),
		1.8,
		true
	)
	if loft:
		_boathouse(b, w, d, f)
	b.box(Vector3(0, f - .07, .24), Vector3(w * 2 + .12, .14, d * 2 + .55), 1, WOOD, 1.7, true)
	b.box(Vector3(0, f + high * .5, -d), Vector3(w * 2, high, .16), tile, paint, 1.8, true)
	b.box(Vector3(w, f + high * .5, 0), Vector3(.16, high, d * 2.), tile, paint, 1.8, true)
	var flank := w - .73
	for hand: int in [-1, 1]:
		var x := hand * (.73 + flank * .5)
		if loft:
			b.box(Vector3(x, f + .48, d), Vector3(flank, .96, .17), tile, paint, 1.8, true)
			b.box(
				Vector3(x, f + (high + 2.10) * .5, d),
				Vector3(flank, high - 2.10, .17),
				tile,
				paint,
				1.8,
				true
			)
			for side: int in [-1, 1]:
				b.box(
					Vector3(x + side * (flank * .25 + .35), f + 1.53, d),
					Vector3(flank * .5 - .70, 1.14, .17),
					tile,
					paint,
					1.8,
					true
				)
			_window(b, x, d, f)
		else:
			b.box(Vector3(x, f + high * .5, d), Vector3(flank, high, .17), tile, paint, 1.8, true)
	b.box(Vector3(0, f + 2.54, d), Vector3(1.47, .68, .17), tile, paint, 1.7, true)
	b.box(
		Vector3(0, f + high + .13, 0),
		Vector3(w * 2 + .64, .25, d * 2 + .74),
		2,
		Color("#a7aaa4"),
		2.
	)
	b.quad(
		Vector3(-w, f + high, -d),
		Vector3(w, f + high, -d),
		Vector3(w, f + high, d),
		Vector3(-w, f + high, d),
		Vector3.DOWN,
		9,
		Vector2(3, 2),
		LINEN
	)
	# True west-facing openings. A tall sill protects the room; the loft opens onto a balcony.
	if loft:
		for z: float in [-d, 0., d]:
			b.box(Vector3(-w, f + high * .5, z), Vector3(.22, high, .20), 12, WOOD, 1., true)
		b.box(Vector3(-w, f + .48, -d * .5), Vector3(.14, .96, d), 0, paint, 1.4, true)
		b.box(Vector3(-w, f + high - .19, 0), Vector3(.19, .38, d * 2), 12, WOOD)
		b.box(Vector3(-w - .90, f - .075, 0), Vector3(1.82, .15, d * 2 + .2), 1, WOOD, 1.7, true)
		for hand: int in [-1, 1]:
			b.box(Vector3(-w - .90, f + .52, hand * d), Vector3(1.83, 1.04, .10), 0, IRON, 1., true)
		b.box(Vector3(-w - 1.79, f + .23, 0), Vector3(.12, .46, d * 2), 0, IRON, 2., true)
		b.box(Vector3(-w - 1.79, f + 1.01, 0), Vector3(.12, .10, d * 2 + .18), 12, WOOD, 1., true)
		for i in 10:
			b.box(
				Vector3(-w - 1.79, f + .67, -d + (i + .5) * d * .2),
				Vector3(.055, .55, .055),
				11,
				IRON
			)
	else:
		b.box(Vector3(-w, f + .51, 0), Vector3(.18, 1.02, d * 2), tile, paint, 1.4, true)
		b.box(Vector3(-w, f + 2.36, 0), Vector3(.18, .67, d * 2), tile, paint, 1.4, true)
		for z: float in [-d * .72, d * .72]:
			b.box(Vector3(-w, f + 1.53, z), Vector3(.18, 1.04, d * .58), tile, paint, 1.4, true)
		# Glass panes are represented by two fine glazing bars and a daylight opening.
		b.collider(Vector3(-w, f + 1.54, 0), Vector3(.06, 1.05, d * .87))
		b.box(Vector3(-w, f + 1.55, 0), Vector3(.11, 1.08, .075), 12, WOOD)
		b.box(Vector3(-w, f + 1.04, 0), Vector3(.35, .10, d * .95), 15, LINEN)
	# Interior wall finish follows the solid walls, leaving real windows and doors clear.
	b.quad(
		Vector3(-w, f, -d + .082),
		Vector3(w, f, -d + .082),
		Vector3(w, f + high, -d + .082),
		Vector3(-w, f + high, -d + .082),
		Vector3.BACK,
		3,
		Vector2(4, 2),
		LINEN
	)
	b.quad(
		Vector3(w - .082, f, d),
		Vector3(w - .082, f, -d),
		Vector3(w - .082, f + high, -d),
		Vector3(w - .082, f + high, d),
		Vector3.LEFT,
		3,
		Vector2(4, 2),
		LINEN
	)
	b.box(Vector3(0, f + .09, -d + .1), Vector3(w * 2, .17, .05), 12, WOOD)
	_furniture(b, loft)
	_front = StaticBody3D.new()
	_front.name = "Door"
	_front.position = Vector3(-.72, f, d)
	add_child(_front)
	var leaf := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.42, 2.15, .10)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#6b7772") if loft else Color("#886e4e")
	mesh.material = mat
	leaf.mesh = mesh
	leaf.position = Vector3(.71, 1.075, 0)
	_front.add_child(leaf)
	_door_collision = CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = mesh.size
	_door_collision.shape = slab
	_door_collision.position = leaf.position
	_front.add_child(_door_collision)
	_label(Vector3(-1.24, f + 1.72, d + .10), "КВ. 2" if loft else "КОМН. 4А", .0029, 32)


func _window(b: Shell, x: float, d: float, f: float) -> void:
	for side: int in [-1, 1]:
		b.box(Vector3(x + side * .73, f + 1.54, d + .015), Vector3(.10, 1.27, .22), 15, LINEN)
	for y: float in [.97, 1.80, 2.10]:
		b.box(Vector3(x, f + y, d + .035), Vector3(1.52, .067, .19), 15, LINEN)
	b.box(Vector3(x - .12, f + 1.53, d + .015), Vector3(.065, 1.13, .15), 15, WHITE)
	b.box(Vector3(x, f + .94, d + .11), Vector3(1.68, .09, .29), 12, WOOD)
	b.collider(Vector3(x, f + 1.53, d), Vector3(1.4, 1.14, .045))


func _boathouse(b: Shell, w: float, d: float, f: float) -> void:
	# The old slipway workshop below the flat retains its brick shell and shutter.
	b.box(Vector3(0, f - .18, d + .025), Vector3(w * 2 + .18, .20, .29), 15, LINEN)
	b.box(Vector3(0, 1.15, d + .035), Vector3(2.95, 2.25, .15), 26, Color("#a6b7af"))
	for row in 11:
		b.box(Vector3(0, .15 + row * .19, d + .126), Vector3(2.89, .025, .038), 24, IRON)
	for hand: int in [-1, 1]:
		var x := hand * 2.93
		b.box(Vector3(x, 1.54, d + .09), Vector3(1.35, .80, .12), 10, Color("#a3b0b2"))
		for side: int in [-1, 1]:
			b.box(Vector3(x + side * .69, 1.54, d + .14), Vector3(.08, .88, .13), 15, LINEN)
		for yy: float in [1.11, 1.96]:
			b.box(Vector3(x, yy, d + .14), Vector3(1.47, .09, .13), 15, LINEN)
		b.box(Vector3(x, 1.54, d + .14), Vector3(.07, .8, .13), 15, LINEN)
	# Galvanized gutter, downpipe and a red workshop sign below the apartment.
	b.box(Vector3(w - .30, 1.35, d + .17), Vector3(.10, 3.4, .12), 24, IRON)
	b.box(Vector3(-2.97, 2.40, d + .12), Vector3(2.43, .43, .11), 14, WHITE)
	_label(Vector3(-2.97, 2.40, d + .20), "ЛОДОЧНАЯ", .0030, 30)


func _furniture(b: Shell, loft: bool) -> void:
	var f := floor_y
	var w := half.x
	var d := half.y
	# A sleeping place with mattress, patterned blanket and pillow leaves a full-size walking aisle.
	var bed := Vector3(w - 1.05, f, -d + 1.47)
	b.box(bed + Vector3.UP * .28, Vector3(1.55, .53, 2.29), 12, WOOD, 1., true)
	b.box(bed + Vector3.UP * .58, Vector3(1.52, .17, 2.24), 17, LINEN)
	b.box(bed + Vector3(0, .70, .32), Vector3(1.56, .12, 1.58), 5, Color("#bdb7a3"))
	b.box(bed + Vector3(0, .725, -.77), Vector3(1.16, .15, .37), 17, WHITE)
	_bed = bed + Vector3(-1.20, 0, .56)
	var desk := Vector3(-w + 1.52, f, -d + .76)
	b.box(desk + Vector3.UP * .79, Vector3(1.92, .12, .79), 12, WOOD, 1.4, true)
	for hand: int in [-1, 1]:
		b.box(desk + Vector3(hand * .77, .37, 0), Vector3(.12, .73, .55), 12, WOOD)
	_paper = desk + Vector3(0, 0, .97)
	_document = desk + Vector3(-.42, .859, .13)
	b.box(desk + Vector3(-.43, .88, .05), Vector3(.36, .08, .26), 14, Color("#b78166"))
	b.box(desk + Vector3(.60, 1.05, -.10), Vector3(.041, .45, .04), 11, IRON)
	b.box(desk + Vector3(.60, 1.29, -.10), Vector3(.32, .16, .22), 13, Color("#edd28a"))
	b.box(Vector3(0, f + .01, -.38), Vector3(2.11, .02, 1.40), 5, WHITE)
	var side := Vector3(w - .39, f, d - 1.05)
	b.box(side + Vector3(.32, .85, 0), Vector3(.08, 1.68, 1.56), 12, WOOD)
	for end: int in [-1, 1]:
		b.box(side + Vector3(0, .85, end * .76), Vector3(.72, 1.68, .08), 12, WOOD)
	for row in 4:
		b.box(side + Vector3(0, .215 + row * .405, 0), Vector3(.72, .06, 1.55), 12, WOOD)
	b.collider(side + Vector3.UP * .85, Vector3(.72, 1.68, 1.56))
	for i in 12:
		b.box(
			side + Vector3(-.20, .41 + (i % 3) * .405, -.54 + floori(i / 3.) * .32),
			Vector3(.25, .30, .21),
			[14, 22, 26, 9][i % 4],
			WHITE
		)
	if loft:
		var couch := Vector3(-w + 1.48, f, 1.78)
		b.box(couch + Vector3.UP * .36, Vector3(2.25, .64, .87), 8, Color("#b6b19d"), 1.8, true)
		b.box(couch + Vector3(0, .74, .39), Vector3(2.30, .69, .19), 8, WHITE)
		b.box(Vector3(w - .65, f + .48, .12), Vector3(1.08, .95, 1.46), 16, LINEN, 1.3, true)
		b.box(Vector3(w - .65, f + .99, .12), Vector3(1.14, .09, 1.54), 11, IRON)
	else:
		b.box(desk + Vector3(.14, .89, -.22), Vector3(.61, .11, .24), 12, WOOD)
		for n in 12:
			b.box(
				desk + Vector3(-.09 + n % 6 * .09, .96, -.29 + floori(n / 6.) * .11),
				Vector3(.065, .06, .079),
				11,
				IRON
			)
	b.panel(.1, f + 1.45, -d + .092, 1.17, .75, 18, WHITE, 1)
	var light := OmniLight3D.new()
	light.position = desk + Vector3(.6, 1.33, .02)
	light.light_color = Color("#ffd79b")
	light.omni_range = 4.4
	light.light_energy = .50
	light.distance_fade_enabled = true
	light.distance_fade_begin = 15.
	light.distance_fade_length = 5.
	add_child(light)


func _ramp(b: Shell, edge: float, top: float, width: float, stairs: bool) -> void:
	var end := _ramp_end
	var low := _ramp_level
	var half_width := width * .5
	b.quad(
		Vector3(-half_width, top, edge),
		Vector3(half_width, top, edge),
		Vector3(half_width, low, end),
		Vector3(-half_width, low, end),
		Vector3.UP,
		1,
		Vector2(1, 7),
		WOOD,
		0.,
		true
	)
	if stairs:
		var n := ceili((top - low) / .16)
		for i in n:
			var t := float(i) / n
			var z := lerpf(edge, end, t)
			var covered := (end - edge) / n
			# Treads and handrails sit on a continuous walking ramp for wheels and feet.
			var y := lerpf(top, low, t) - .032
			b.box(
				Vector3(0, y - .047, z + covered * .5), Vector3(width, .09, covered + .01), 1, WOOD
			)
			if i % 3 == 0:
				for h: int in [-1, 1]:
					b.box(Vector3(h * half_width, y + .49, z), Vector3(.07, 1., .07), 11, IRON)
		for h: int in [-1, 1]:
			var z1 := Vector3(h * half_width, top + .94, edge)
			var z2 := Vector3(h * half_width, low + .94, end)
			var mid := (z1 + z2) * .5
			var angle := atan2(top - low, end - edge)
			b.rotation = Basis(Vector3.RIGHT, angle)
			b.origin = mid
			b.box(Vector3.ZERO, Vector3(.089, .09, z1.distance_to(z2)), 12, WOOD, 1., true)
			b.frame(Vector3.ZERO)
	b.box(Vector3(0, top - .075, edge - .35), Vector3(width, .15, .80), 1, WOOD, 1.2, true)


func _label(at: Vector3, caption: String, pixels: float, font_size: int) -> Label3D:
	var l := Label3D.new()
	l.position = at
	l.text = caption
	l.pixel_size = pixels
	l.font_size = font_size
	l.modulate = Color("#ffedbc")
	l.outline_size = 3
	l.visibility_range_end = 45.
	add_child(l)
	return l


func set_owned(owned: bool) -> void:
	_sign.text = (
		"СОБСТВЕННОСТЬ" if owned else ("ПРОДАЁТСЯ\n%d ₽" % int(Catalog.DATA[property_id].price))
	)


func lock_door(open: bool) -> void:
	if _estate_home != null:
		_estate_home.set_door_open(open)
	else:
		_front.rotation.y = deg_to_rad(98.) if open else 0.


func minute(now: int, owned: bool) -> void:
	if _estate_home != null:
		_estate_home.set_world_minute(now, owned, true)


func anchor(what: String) -> Vector3:
	match what:
		"paper":
			return to_global(_paper)
		"bed":
			return to_global(_bed)
	return to_global(_porch)


func inside(feet: Vector3) -> bool:
	var point := to_local(feet)
	return (
		absf(point.x) < half.x - .08
		and absf(point.z) < half.y - .08
		and absf(point.y - floor_y) < 1.25
	)
