extends RefCounted

const Builder := preload("res://world/brod/block_mesh.gd")
const OFFSET := Vector2(15, 8)
const WINDOW := Vector3(-.72, .06, 1.88)
const CRATES := Vector3(2.52, .06, -.67)
const GRILL := Vector3(-2.51, .06, -.17)
const CASHBOX := Vector3(2.63, .06, .74)
const NEIGHBOR := Vector3(-2.60, .06, 2.80)
const COOK := Vector3(-.84, .08, .32)
const HANDOFF := Vector3(.35, .06, 2.00)
const PATH := Vector3(1.85, .06, 5.65)
const WINE := Color("#832e35")
const CREAM := Color("#ead8ab")
const SAGE := Color("#507777")
const DARK := Color("#273b39")


static func build(parent: Node3D, origin: Vector3, paint: Material, label: Callable) -> void:
	var root := Node3D.new()
	root.name = "KioskLipki"
	parent.add_child(root)
	root.position = origin
	var b := Builder.new()
	b.box(Vector3(0, -.12, 0), Vector3(4.1, .27, 2.74), 11, CREAM, 1.4, true)
	b.box(Vector3(0, 1.22, -1.31), Vector3(4.02, 2.44, .12), 6, SAGE, 1.8, true)
	for side in [-1, 1]:
		b.box(Vector3(side * 1.96, 1.22, 0), Vector3(.12, 2.44, 2.65), 6, SAGE, 1.8, true)
	b.box(Vector3(0, .48, 1.25), Vector3(4.03, .96, .14), 3, WINE, 1.1, true)
	b.box(Vector3(0, .98, 1.35), Vector3(4.1, .12, .48), 4, CREAM, 1.6)
	b.box(Vector3(0, 2.51, 0), Vector3(4.26, .19, 2.91), 4, SAGE)
	b.box(Vector3(0, 2.27, 1.27), Vector3(4.05, .56, .13), 4, WINE)
	label.call(root, "ШАУРМА   У ПОВОРОТА", Vector3(0, 2.31, 1.35), .0056)
	for i in 11:
		var x: float = -1.94 + .39 * i
		var stripe := CREAM if i % 2 == 0 else WINE
		b.box(Vector3(x, 2.06, 1.59), Vector3(.39, .08, .64), 4, stripe)
		b.box(Vector3(x, 1.98, 1.88), Vector3(.39, .16, .07), 4, stripe)
	b.box(Vector3(1.30, 1.36, 1.20), Vector3(.77, .62, .10), 4, DARK)
	label.call(root, "ЛАВАШ\n210 ₽", Vector3(1.30, 1.36, 1.262), .0038)
	b.box(Vector3(.55, .52, .16), Vector3(.87, 1.04, .69), 4, SAGE, 1.2)
	b.box(Vector3(.55, 1.51, -.14), Vector3(.77, .94, .08), 4, DARK)
	for i in 6:
		b.box(Vector3(.55, 1.17 + i * .119, -.09), Vector3(.55, .034, .035), 4, Color("#e78356"))
	b.box(Vector3(.55, 1.50, .27), Vector3(.034, .91, .034), 4, CREAM)
	for i in 3:
		b.box(
			Vector3(2.13, .18 + .36 * i, -.67),
			Vector3(.48, .34, .73),
			3,
			[WINE, CREAM, SAGE][i],
			1.0,
			true
		)
		b.box(Vector3(2.38, .18 + .36 * i, -.67), Vector3(.02, .077, .35), 4, DARK)
	b.box(Vector3(-2.03, 1.08, -.17), Vector3(.31, .18, .82), 4, DARK)
	b.box(Vector3(-2.18, 1.15, -.17), Vector3(.055, .15, .64), 4, CREAM)
	b.box(Vector3(2.04, 1.06, .75), Vector3(.20, .38, .49), 4, DARK)
	b.box(Vector3(2.16, 1.14, .75), Vector3(.016, .03, .25), 4, CREAM)
	b.finish(root, paint)
	_spit(root)
	var tray := preload("res://props/kiosk_wrap.glb").instantiate() as Node3D
	tray.name = "PreparedWrap"
	root.add_child(tray)
	tray.position = Vector3(-.80, 1.09, 1.47)
	tray.rotation.z = PI * .5
	tray.add_to_group("kiosk_prepared_wrap")
	tray.visible = false


static func _spit(root: Node3D) -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var colors := [Color("#80482b"), Color("#bb8053"), Color("#c58c60"), Color("#985234")]
	var rings := [.12, .16, .15, .17, .195, .189, .20, .185, .215, .204, .209, .19, .12]
	for tier in range(rings.size() - 1):
		for segment in 12:
			var vertices := []
			for y in [tier, tier + 1]:
				for x in [segment, segment + 1]:
					var angle := TAU * float(x) / 12.0
					var radius: float = rings[y] * (1. + .045 * sin(5. * angle + .71 * y))
					vertices.append(
						Vector3(cos(angle) * radius, (float(y) / 12.0) * .67, sin(angle) * radius)
					)
			s.set_color(colors[(tier + int(segment / 4)) % colors.size()])
			for j in [0, 1, 2, 2, 1, 3]:
				s.add_vertex(vertices[j])
	s.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = s.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = .89
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override = m
	mesh.position = Vector3(.55, 1.12, .27)
	root.add_child(mesh)
