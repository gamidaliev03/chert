extends Node3D

const Builder := preload("res://world/brod/block_mesh.gd")
const Fittings := preload("res://world/malls/fittings.gd")
const HORSE := preload("res://world/textures/brewery-horse.webp")
const UPPER := 4.10
const WIDTH := 34.0
const DEPTH := 27.0
const WALL_TOP := 8.15
const RAMP_START := Vector3(6.85, 0, 9.7)
const RAMP_END := Vector3(6.85, UPPER, -4.2)
const CREAM := Color("#eadbc5")
const FRAME := Color("#374349")
const STONE := Color("#9e9b94")
const TERRAZZO := Color("#c9bfac")
const PLASTER := Color("#bcb4a6")

var _glass := StandardMaterial3D.new()
var _panes: Array[Transform3D] = []


func configure(regions, plot: Dictionary, paint: ShaderMaterial) -> void:
	position = plot.origin
	basis = plot.basis
	_glass.albedo_color = Color(.36, .57, .63, .43)
	_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass.roughness = .37
	_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var b := Builder.new()
	var design: Dictionary = plot.design
	var size := Vector3(WIDTH, position.y - float(plot.low) + .75, DEPTH)
	b.box(Vector3(0, -size.y * .5, 0), size, 11, TERRAZZO, 2.6, true)
	_shell(b, design)
	_install_glass()
	_mezzanine(b)
	_approach(regions, b, plot)
	_roof(b, design)
	_signage(b, design)
	var fittings := Fittings.new()
	fittings.build(b, self, design)
	b.finish(self, paint)


func _shell(b: Builder, design: Dictionary) -> void:
	var wall: Color = design.walls
	var accent: Color = design.accent
	# The rear loading door and the main double portal are real cuts through the collision.
	b.box(Vector3(-2.63, 2.0, -13.41), Vector3(28.75, 4.0, .22), 1, wall, 2.2, true)
	b.box(Vector3(16.05, 2.0, -13.41), Vector3(1.9, 4.0, .22), 1, wall, 2.2, true)
	b.box(Vector3(0, 6.2, -13.41), Vector3(34, 4.2, .22), 1, wall, 2.6, true)
	for side: int in [-1, 1]:
		var edge := float(side) * 16.89
		b.box(Vector3(edge, 2.1, 0), Vector3(.22, 4.2, 26.9), 1, wall, 2.2, true)
		for bay: int in 5:
			var z := -10.8 + float(bay) * 5.4
			var glass_width := 3.8 if design.skin == "glass" else 2.6
			b.box(Vector3(edge, 6.16, z - 2.34), Vector3(.22, 3.93, .73), 4, accent, 2.2, true)
			_glaze(Vector3(edge, 6.24, z), Vector2(glass_width, 2.14), PI * side * .5)
			var margin := (5.4 - glass_width) * .5
			b.box(Vector3(edge, 6.24, z + 2.7 - margin * .5), Vector3(.21, 2.18, margin), 1, wall, 2.2)
			b.box(Vector3(edge, 6.24, z - 2.7 + margin * .5), Vector3(.21, 2.18, margin), 1, wall, 2.2)
			b.collider(Vector3(edge, 6.15, z), Vector3(.20, 3.95, 5.42))
		b.box(Vector3(edge, 4.66, 0), Vector3(.24, .96, 27), 1, wall, 2.2)
		b.box(Vector3(edge, 7.76, 0), Vector3(.24, .86, 27), 1, wall, 2.2)
		for bay: int in 3:
			var x := (4.76 + float(bay) * 4.65) * side
			b.box(Vector3(x, .41, 13.4), Vector3(4.62, .82, .24), 2, wall.darkened(.15), 2.3, true)
			_glaze(Vector3(x, 2.05, 13.4), Vector2(4.62, 2.49), 0.0)
			_glaze(Vector3(x, 6.15, 13.4), Vector2(4.62, 2.18), 0.0)
			b.collider(Vector3(x, 3.96, 13.4), Vector3(4.62, 7.93, .22))
			for height: float in [.80, 3.31, 5.06, 7.24]:
				b.box(Vector3(x, height, 13.46), Vector3(4.64, .085, .12), 4, FRAME)
			b.box(Vector3(x + 2.37 * side, 4.05, 13.45), Vector3(.16, 8.10, .24), 4, accent)
		b.box(Vector3(16.63 * side, 4.08, 13.4), Vector3(.72, 8.16, .33), 1, wall, 1.8, true)
	b.box(Vector3(0, 3.88, 13.4), Vector3(34, 1.19, .33), 4, accent, 2.2, true)
	b.box(Vector3(0, 7.77, 13.4), Vector3(34, 1.0, .33), 1, wall, 2.2, true)
	_glaze(Vector3(0, 6.03, 13.4), Vector2(4.84, 2.35), 0.0)
	b.collider(Vector3(0, 6.04, 13.4), Vector3(4.83, 2.37, .24))
	for edge: int in [-1, 1]:
		var x := float(edge) * 2.43
		b.box(Vector3(x, 1.61, 13.36), Vector3(.16, 3.22, .43), 4, FRAME, 1.2, true)
		b.box(Vector3(x, 1.62, 12.35), Vector3(.12, 3.12, 1.63), 4, accent)
		b.box(Vector3(x, 1.03, 11.58), Vector3(.14, .22, .09), 4, CREAM)
		b.box(Vector3(12.88 + edge * 2.06, 1.88, -13.54), Vector3(.24, 3.82, .26), 4, FRAME)
	b.box(Vector3(12.88, 3.60, -13.65), Vector3(4.26, .22, .32), 4, FRAME)
	b.box(Vector3(12.88, 3.28, -14.27), Vector3(5.10, .19, 1.89), 4, design.roof)


func _mezzanine(b: Builder) -> void:
	_slab(b, -16.9, -5.60, -13.3, 13.32)
	_slab(b, 8.24, 16.9, -13.3, 13.32)
	_slab(b, -5.60, 8.24, -13.3, -4.20)
	_slab(b, -5.60, 8.24, 11.33, 13.32)
	_railing(b, Vector3(-5.59, UPPER, -4.18), Vector3(-5.59, UPPER, 11.31))
	_railing(b, Vector3(-5.59, UPPER, -4.17), Vector3(5.35, UPPER, -4.17))
	_railing(b, Vector3(-5.59, UPPER, 11.32), Vector3(8.23, UPPER, 11.32))
	_railing(b, Vector3(8.23, UPPER, -4.16), Vector3(8.23, UPPER, 11.32))
	_ribbon(b, RAMP_START, RAMP_END, 2.66, 11, TERRAZZO)
	var side := Vector3.RIGHT * 1.36
	_railing(b, RAMP_START - side, RAMP_END - side)
	_railing(b, RAMP_START + side, RAMP_END + side)
	for z: float in [-11.6, -5.15, 4.5, 10.7]:
		b.box(Vector3(-6.02, 1.92, z), Vector3(.34, 3.83, .34), 4, FRAME, 1.3, true)
		b.box(Vector3(9.03, 1.92, z), Vector3(.34, 3.83, .34), 4, FRAME, 1.3, true)
	# Parallel tubes light separate sides of the atrium.
	for z: float in [-9.5, -1.8, 6.8]:
		for x: float in [-12.0, 12.1]:
			_tube(b, Vector3(x, 3.76, z), 4.15)
			_tube(b, Vector3(x, 7.86, z), 3.90)
	for z: float in [-6.4, 1.5, 9.4]:
		_tube(b, Vector3(0, 7.86, z), 4.58)


func _slab(b: Builder, left: float, right: float, back: float, front: float) -> void:
	b.box(Vector3((left + right) * .5, UPPER - .14, (back + front) * .5),
		Vector3(right - left, .28, front - back), 11, TERRAZZO, 2.2, true)
	_ceiling(b, left, right, back, front, UPPER - .28)


func _ceiling(b: Builder, left: float, right: float, back: float, front: float, height: float) -> void:
	b.quad(Vector3(left, height, back), Vector3(right, height, back), Vector3(right, height, front),
		Vector3(left, height, front), Vector3.DOWN, 15, Vector2((right - left) * .38, (front - back) * .38), PLASTER)


func _tube(b: Builder, at: Vector3, width: float) -> void:
	b.box(at, Vector3(width, .07, .15), 4, FRAME, 1.0)
	var left := at + Vector3(-width * .48, -.04, 0)
	var right := at + Vector3(width * .48, -.04, 0)
	var depth := Vector3.BACK * .057
	b.quad(left - depth, right - depth, right + depth, left + depth, Vector3.DOWN,
		0, Vector2(width, 1.0), CREAM, 1.52)


func _railing(b: Builder, a: Vector3, z: Vector3) -> void:
	var travel := z - a
	var steps := maxi(2, roundi(travel.length() / 1.38))
	for i in range(steps + 1):
		var point := a.lerp(z, float(i) / steps)
		b.box(point + Vector3.UP * .57, Vector3(.065, 1.15, .065), 4, FRAME, 1.0)
	for height: float in [.44, 1.11]:
		_beam(b, a + Vector3.UP * height, z + Vector3.UP * height, .078, FRAME)
	# A continuous rail plane keeps a full-speed walker on the landing and on the ramp.
	var lengthwise := travel.normalized()
	var normal := lengthwise.cross(Vector3.UP).normalized()
	b.rotation = Basis(lengthwise, normal.cross(lengthwise), normal)
	b.origin = a.lerp(z, .5) + Vector3.UP * .52
	b.collider(Vector3.ZERO, Vector3(travel.length() + .06, 1.15, .045))
	b.frame(Vector3.ZERO)


func _roof(b: Builder, design: Dictionary) -> void:
	var roof: Color = design.roof
	var accent: Color = design.accent
	b.box(Vector3(0, 8.16, 0), Vector3(34.42, .33, 27.54), 4, roof, 2.1, true)
	_ceiling(b, -17.15, 17.15, -13.68, 13.68, 7.99)
	match str(design.skin):
		"brick":
			for x: float in [-14.7, 14.7]:
				b.box(Vector3(x, 9.07, 10.4), Vector3(4.66, 1.59, 6.35), 1, design.walls, 2.4)
				b.box(Vector3(x, 9.92, 10.4), Vector3(4.82, .25, 6.5), 4, roof)
			for x: float in [-10.7, 0, 10.7]:
				b.box(Vector3(x, 8.76, 3.35), Vector3(7.35, 1.07, 10.2), 4, roof)
				b.panel(x, 8.47, 8.50, 6.7, .65, 6, Color("#8ca8ad"), 1)
		"market":
			for x: float in [-11.58, 0.0, 11.58]:
				_gable(b, Vector3(x, 8.27, 0), 11.6, 27.5, 1.74, roof)
		"pass":
			_gable(b, Vector3(0, 8.27, 0), 35.05, 28.0, 3.4, roof)
			for x: float in [-12.3, -6.15, 0.0, 6.15, 12.3]:
				_beam(b, Vector3(x - 2.35, 8.24, 14.02), Vector3(x + 2.05, 9.14, 14.02), .15, Color("#91795d"))
			b.box(Vector3(-11.1, 5.56, 13.73), Vector3(10.5, .18, .46), 4, CREAM)
			b.box(Vector3(11.1, 5.56, 13.73), Vector3(10.5, .18, .46), 4, CREAM)
		"glass":
			for z: float in [-10.5, -5.0, .5, 6.0, 11.5]:
				b.box(Vector3(0, 8.72, z), Vector3(35.20, .28, .23), 4, CREAM)
			for x: float in [-17.05, -9.7, 0, 9.7, 17.05]:
				b.box(Vector3(x, 8.72, 1), Vector3(.16, .28, 28.0), 4, accent)
			for band: int in 6:
				b.box(Vector3(0, 5.30 + float(band) * .29, 13.8), Vector3(33.85, .08, .42), 4, CREAM)
	var canopy_width := 11.5 if design.skin != "glass" else 20.0
	b.box(Vector3(0, 3.22, 14.73), Vector3(canopy_width, .225, 2.9), 4, roof)
	for x: float in [-1.0, 1.0]:
		b.box(Vector3(x * canopy_width * .48, 1.57, 15.89), Vector3(.22, 3.14, .22), 4, accent, 1.4, true)
	b.box(Vector3(0, 3.10, 15.42), Vector3(canopy_width * .88, .08, .16), 18, CREAM)


func _gable(b: Builder, mid: Vector3, wide: float, deep: float, rise: float, shade: Color) -> void:
	var fore := Vector3.BACK * deep * .5
	var aft := -fore
	var top := Vector3.UP * rise
	for i: int in [-1, 1]:
		var edge := Vector3.RIGHT * wide * .5 * i
		var normal := Vector3(rise * i, wide * .5, 0).normalized()
		b.quad(mid + edge + aft, mid + aft + top, mid + fore + top, mid + edge + fore,
			normal, 4, Vector2(wide * .45, deep * .38), shade)
	b.box(mid + top, Vector3(.14, .13, deep + .12), 4, FRAME)
	for end: Vector3 in [fore, aft]:
		b.quad(mid + end - Vector3.RIGHT * wide * .5, mid + end + Vector3.RIGHT * wide * .5,
			mid + end + top, mid + end + top, end.normalized(), 1, Vector2(2.5, 1.5), shade.lightened(.12))


func _approach(regions, b: Builder, plot: Dictionary) -> void:
	var front := Vector3(0, 0, DEPTH * .5)
	b.box(Vector3(0, -.14, 14.58), Vector3(11.16, .28, 2.18), 11, TERRAZZO, 2.3, true)
	var street: Vector3 = to_local(plot.approach)
	var apron := Vector3(0, 0, 15.60)
	var count := maxi(2, ceili(apron.distance_to(street) / 1.0))
	var previous := apron
	for step in range(1, count + 1):
		var fraction := float(step) / count
		var follow := apron.lerp(street, fraction)
		var at := to_global(follow)
		follow.y = maxf(follow.y, regions.height_at(at.x, at.z) + .095 - global_position.y)
		_ribbon(b, previous, follow, 3.7, 11, STONE)
		previous = follow
	var rear := Vector3(12.88, 0, -DEPTH * .5)
	var exit := rear + Vector3.FORWARD * 2.9
	var end := to_global(exit)
	exit.y = minf(0.0, regions.height_at(end.x, end.z) + .095 - global_position.y)
	_ribbon(b, exit, rear, 4.15, 11, STONE)
	b.box(front + Vector3(0, .012, .24), Vector3(4.5, .019, .5), 4, FRAME)
	for side: float in [-1.0, 1.0]:
		var side_walk := Vector3(5.5 * side, 0, 14.48)
		for i in range(1, 11):
			var next := Vector3((5.5 + float(i)) * side, 0, 14.48)
			var ground := to_global(next)
			next.y = regions.height_at(ground.x, ground.z) + .082 - global_position.y
			_ribbon(b, side_walk, next, 1.60, 11, STONE)
			side_walk = next
		var planter := Vector3(8.2 * side, 0, 15.37)
		var ground := to_global(planter)
		planter.y = regions.height_at(ground.x, ground.z) - global_position.y
		b.box(planter + Vector3.UP * .17, Vector3(3.6, .48, 1.23), 2, STONE, 1.8, true)
		b.box(planter + Vector3.UP * .416, Vector3(3.32, .03, .98), 3, Color("#5d4d42"))
		for i in range(6):
			var at := planter + Vector3(-1.29 + float(i) * .52, .53 + float(i % 2) * .048, .19)
			b.box(at, Vector3(.36, .29, .38), 7, Color("#6c7b53").lightened(.04 * (i % 3)), 1.0)


func _ribbon(b: Builder, start: Vector3, finish: Vector3, width: float, tile: int, tint: Color) -> void:
	var line := finish - start
	var half := line.cross(Vector3.UP).normalized() * width * .5
	var normal := half.cross(line).normalized()
	b.quad(start - half, start + half, finish + half, finish - half, normal, tile,
		Vector2(width * .44, line.length() * .38), tint, 0, true)


func _signage(b: Builder, design: Dictionary) -> void:
	Fittings.label(self, design.name.to_upper(), Vector3(0, 7.80, 13.61), .023, 51)
	Fittings.label(self, design.address, Vector3(0, 2.93, 15.38), .008, 42)
	var sign := QuadMesh.new()
	sign.size = Vector2(5.51, 1.047)
	var poster := StandardMaterial3D.new()
	poster.albedo_texture = HORSE
	poster.roughness = .86
	poster.emission_enabled = true
	poster.emission_texture = HORSE
	poster.emission_energy_multiplier = .17
	var sticker := MeshInstance3D.new()
	sticker.mesh = sign
	sticker.material_override = poster
	sticker.position = Vector3(0, 3.92, 13.61)
	add_child(sticker)
	Fittings.label(self, "ПРИЁМКА / ПОСТАВКИ", Vector3(12.88, 3.88, -13.66), .009, 43, PI)
	Fittings.label(self, "ПРОХОД В ГАЛЕРЕЮ", Vector3(0, 3.93, 13.16), .010, 45, PI)
	for x: float in [-9.3, 9.3]:
		b.box(Vector3(x, 1.51, 13.57), Vector3(2.32, .78, .07), 4, design.accent, 2.0)
	Fittings.label(self, "ОДЕЖДА · ДОМ", Vector3(-9.3, 1.54, 13.61), .008, 34)
	Fittings.label(self, "ФУДКОРТ · ТЕХНИКА", Vector3(9.3, 1.54, 13.61), .008, 32)


func _glaze(point: Vector3, size: Vector2, yaw: float) -> void:
	var orientation := Basis(Vector3.UP,yaw)
	orientation.x *= size.x
	orientation.y *= size.y
	_panes.append(Transform3D(orientation,point))


func _install_glass() -> void:
	var panes := MultiMesh.new()
	panes.transform_format = MultiMesh.TRANSFORM_3D
	panes.mesh = QuadMesh.new()
	panes.instance_count = _panes.size()
	for i in _panes.size():
		panes.set_instance_transform(i,_panes[i])
	var glass := MultiMeshInstance3D.new()
	glass.name = "MallWindows"
	glass.multimesh = panes
	glass.material_override = _glass
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass)
	_panes.clear()


func _beam(b: Builder, a: Vector3, end: Vector3, width: float, shade: Color) -> void:
	var axis := (end - a).normalized()
	var right := axis.cross(Vector3.FORWARD).normalized()
	if right.length_squared() < .01:
		right = Vector3.RIGHT
	b.origin = a.lerp(end, .5)
	b.rotation = Basis(right, axis, right.cross(axis).normalized())
	b.box(Vector3.ZERO, Vector3(width, a.distance_to(end), width), 4, shade, 1.3)
	b.frame(Vector3.ZERO)
