extends RefCounted

const Builder := preload("res://world/brod/urban_mesh.gd")
const Finishes := preload("res://world/brod/finishes.gd")
const SerialToss := preload("res://sim/serial_toss.gd")
const CREAM := Color("#ffedbd")
const TEAL := Color("#12766e")
const IRON := Color("#234658")
const ORANGE := Color("#f34f22")
const YELLOW := Color("#ffbd3c")
const PAINT := [TEAL, ORANGE, YELLOW]
const WHITE := Color("#fff9dc")
const DARK := Color("#173438")
const COIL := Color("#daa768")
const STOOL := Color("#a6532c")
const ORIGIN := Vector3(385.50, .10, 1544.80)


static func rack(root: Node3D, material: Material, buoy_ring: Mesh) -> void:
	var build := Builder.new()
	for x in [-3.42, -1.72, -.84, .84, 1.72, 3.42]:
		var h := .73 if absf(x) < 1.0 else 1.08
		build.rod(Vector3(x, 0, .58), Vector3(x, h, .58), .05, CREAM, Builder.METAL)
		build.rod(Vector3(x, h - .14, .58), Vector3(x, h, .58), .069, ORANGE, Builder.METAL)
		build.rod(Vector3(x, 0, .58), Vector3(x, .13, .58), .093, IRON)
	# Lower throwing rail set back enough for an underarm cast.
	build.rod(Vector3(-3.42, .70, .58), Vector3(3.42, .70, .58), .04, TEAL, Builder.METAL)
	build.box(Vector3(0,.32,.58), Vector3(6.92,.63,.13), Builder.CLOTH, TEAL, 1., true)
	for side in [-1, 1]:
		build.rod(Vector3(side*.84, 1.01, .58), Vector3(side*3.42, 1.01, .58), .048, IRON, Builder.METAL)
		build.beam(Vector3(side*.84,.72,.58), Vector3(side*1.04,1.01,.58), .045, TEAL)
		build.box(Vector3(side*3.42,.43,-.82), Vector3(.08,.87,2.83), Builder.METAL, TEAL, 1., true)
	for i in range(9):
		var z := -.15 - .18 * i
		build.box(Vector3(0,.009,z),Vector3(1.51,.018,.167),Builder.TIMBER, CREAM)
	for x in [-.73,.73]:
		build.box(Vector3(x,.024,-.87), Vector3(.057,.021,1.63), Builder.METAL, ORANGE)
	build.sign_text(root, Vector3(0,.034,-.88), "БРОД", .20, IRON, PI).rotation.x = PI*.5
	# Salvaged hut with its own till, sidelight and roof scallops.
	build.box(Vector3(2.5,.49,-.13),Vector3(1.58,.98,1.05),Builder.TIMBER,TEAL,1.,true)
	for i in range(9):
		build.box(Vector3(1.806 + .174*i,.50,-.665), Vector3(.15,.92,.028), Builder.TIMBER, CREAM if i%2 else Color("#f6cf8b"))
	build.box(Vector3(2.5,1.0,-.16),Vector3(1.72,.103,1.17),Builder.TIMBER,IRON)
	for side in [-1.,1.]:
		var x: float = 2.5 + side * .73
		build.rod(Vector3(x,1.,-.14),Vector3(x,2.6,-.14),.042,IRON,Builder.METAL)
	build.box(Vector3(2.5,2.20,-.14),Vector3(1.79,.62,.085),Builder.METAL,IRON)
	build.sign_text(root,Vector3(2.5,2.22,-.185),"КРУГОВАЯ\nПОРУКА",.175,WHITE,PI)
	build.canopy(Vector3(2.5,2.64,-.19),1.92,.73,ORANGE,.18)
	build.box(Vector3(2.5,.49,-.70),Vector3(1.28,.342,.06),Builder.CLOTH,ORANGE)
	build.sign_text(root,Vector3(2.5,.50,-.735),"3 БРОСКА",.15,WHITE,PI)
	build.box(Vector3(2.97,1.18,-.16), Vector3(.39,.27,.25), Builder.METAL,IRON)
	build.box(Vector3(2.97,1.213,-.29), Vector3(.31,.108,.021), Builder.SOLID,TEAL)
	build.sign_text(root, Vector3(2.97,1.219,-.303), "750 ₽", .068, CREAM, PI)
	for j in 3:
		build.oval(Vector3(2.26,1.093+.062*j,-.17),Vector3(.23,.043,.13), YELLOW if j==1 else ORANGE, Builder.CLOTH, 16)
	for x in [-3.01,-1.83]:
		build.rod(Vector3(x,0,-.17),Vector3(x,1.91,-.17),.058,COIL,Builder.TIMBER)
		build.rod(Vector3(x,1.61,-.17),Vector3(x,1.90,-.17),.071,TEAL)
	for h in [.16,.78,1.66]:
		build.beam(Vector3(-3.08,h,-.17),Vector3(-1.76,h,-.17),.075,COIL,.113,Builder.TIMBER)
	build.box(Vector3(-2.42,.16,-.17),Vector3(1.38,.30,.73),Builder.TIMBER,STOOL,1.,true)
	var hoop := MeshInstance3D.new()
	hoop.mesh = buoy_ring
	hoop.position = Vector3(-2.42,1.04,-.36)
	hoop.rotation.x = PI * .50
	root.add_child(hoop)
	for h in [.022,.176]:
		var spare := MeshInstance3D.new()
		spare.mesh = buoy_ring
		spare.position = Vector3(-2.51,h+.095,-1.37)
		spare.rotation.y = h
		root.add_child(spare)
	build.finish(root, material)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("#ffd899")
	lamp.light_energy = .85
	lamp.omni_range = 4.1
	lamp.position = Vector3(2.31,1.78,-.44)
	root.add_child(lamp)


static func target(root: Node3D, index: int, material: Material) -> Node3D:
	var node := Node3D.new()
	root.add_child(node)
	var build := Builder.new()
	var paint: Color = PAINT[index]
	build.rod(Vector3(0,-.15,0),Vector3(0,.094,0),.427,IRON,Builder.METAL,24,.421)
	build.rod(Vector3(0,.085,0),Vector3(0,.156,0),.432,WHITE,Builder.SOLID,24,.425)
	build.rod(Vector3(0,.149,0),Vector3(0,.233,0),.425,paint,Builder.METAL,24,.313)
	build.rod(Vector3(0,.225,0),Vector3(0,.315,0),.143,IRON,Builder.METAL,16,.111)
	for j in 4:
		build.rod(Vector3(0,.31+j*.153,0),Vector3(0,.313+(j+1)*.153,0),.071,
			paint if j % 2 == 0 else WHITE, Builder.SOLID,12)
	build.oval(Vector3(0,.904,0),Vector3.ONE*.091,paint,Builder.BULB,12)
	build.finish(node, material)
	return node


static func ring_mesh() -> ArrayMesh:
	# A continuous round tube with separate cloth patches and retroreflective trim.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners := [Vector2i(0,0), Vector2i(1,0), Vector2i(1,1), Vector2i(0,0), Vector2i(1,1), Vector2i(0,1)]
	for i in 72:
		var color := ORANGE
		if i%18 in [0,1,2,3]:
			color = WHITE
		elif i%18 in [4,17]:
			color = YELLOW
		for j in 12:
			for uv: Vector2i in corners:
				var theta := (i + uv.x) * TAU / 72.
				var alpha := (j + uv.y) * TAU / 12.
				var axis := Vector3(cos(theta),0.,sin(theta))
				var normal := axis * cos(alpha) + Vector3.UP * sin(alpha)
				tool.set_color(color)
				tool.set_normal(normal)
				tool.add_vertex(axis*.464 + normal*.105)
	var shape := tool.commit()
	var mat := StandardMaterial3D.new()
	mat.roughness = .64
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	shape.surface_set_material(0,mat)
	return shape


static func splash_mesh(root: Node3D) -> Array[Node3D]:
	var mesh := SphereMesh.new()
	mesh.radius = .087
	mesh.height = .21
	mesh.radial_segments = 8
	mesh.rings = 5
	var liquid := StandardMaterial3D.new()
	liquid.albedo_color = Color("#d4faf9")
	liquid.roughness = .21
	mesh.material = liquid
	var droplets: Array[Node3D] = []
	for i in 22:
		var drop := MeshInstance3D.new()
		drop.mesh = mesh
		drop.visible = false
		root.add_child(drop)
		droplets.append(drop)
	return droplets

