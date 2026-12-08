extends AnimatableBody3D

const RoadVehicle := preload("res://vehicles/traffic/road_vehicle.gd")
const LENGTH := 6.30
const WIDTH := 2.14
const WHEEL := .49
var tyres: Array[MeshInstance3D] = []
var paint := {}
var brake: MeshInstance3D


func build(driver: String, woman: bool) -> void:
	sync_to_physics = false
	collision_layer = 4
	collision_mask = 7
	var hull := BoxShape3D.new()
	hull.size = Vector3(WIDTH, 2.53, LENGTH)
	var solid := CollisionShape3D.new()
	solid.shape = hull
	solid.position.y = 1.53
	add_child(solid)
	var navy := Color("#385058")
	var yellow := Color("#deb774")
	var chalk := Color("#f0dabe")
	_box(Vector3.ZERO + Vector3.UP * .73, Vector3(1.94,.22,6.15), navy)
	_box(Vector3(0, 1.06, -2.03), Vector3(2.1, .72, 1.98), yellow)
	_box(Vector3(0, 2.29, -2.03), Vector3(2.18, .21, 1.95), chalk)
	_box(Vector3(0, 1.78, -1.08), Vector3(2.08, .95, .16), yellow)
	_box(Vector3(0, 1.81, -2.995), Vector3(2.04, .71, .045), Color("#849ca2"), .35)
	for x in [-1.0, 1.0]:
		for z in [-2.96, -1.1]:
			_box(Vector3(x, 1.82, z), Vector3(.13, .91, .12), yellow)
		_box(Vector3(x, 1.13, -2.98), Vector3(.44, .22, .12), Color("#ffdb8c"))
		_box(Vector3(x, 1.41, -2.03), Vector3(.05, .37, 1.70), yellow)
	_box(Vector3(0, .68, -3.08), Vector3(2.13, .16, .12), navy)
	_box(Vector3(0, 1.86, .96), Vector3(2.14, 2.13, 3.90), yellow)
	_box(Vector3(0, 2.96, .96), Vector3(2.2, .11, 3.98), chalk)
	_box(Vector3(0, .68, 2.93), Vector3(2.11, .18, .15), navy)
	for x in [-1.078, 1.078]:
		_box(Vector3(x, 1.08, .95), Vector3(.037,.15,3.83), navy)
		_sign(Vector3(x * 1.016, 1.92, .96), signf(x) * PI * .5)
	for x in [-.52, .52]:
		_box(Vector3(x, 1.87, 2.928), Vector3(1.015, 1.95, .050), chalk)
		_box(Vector3(x * 1.78, 1.86, 2.971), Vector3(.095, 1.78, .067), navy)
		_box(Vector3(x * .23, 1.39, 2.970), Vector3(.18, .073, .058), navy)
		_box(Vector3(x * 1.75, .78, 3.021), Vector3(.18, .12, .074), Color("#a94f2e"))
	_sign(Vector3(0, 2.38, 2.957), 0.0)
	_box(Vector3(0, .73, 3.027), Vector3(.44, .12, .038), Color("#ddd3ba"))
	brake = _box(Vector3(0, 2.78, 2.973), Vector3(.61, .075, .064), Color("#e54b36"))
	brake.hide()
	var tyre := CylinderMesh.new()
	tyre.height = .29
	tyre.top_radius = WHEEL
	tyre.bottom_radius = WHEEL
	tyre.radial_segments = 14
	for x in [-.94, .94]:
		for z in [-2.06, 1.75]:
			var wheel := MeshInstance3D.new()
			wheel.mesh = tyre
			wheel.material_override = _material(Color("#303234"), 1.0)
			wheel.position = Vector3(x, WHEEL, z)
			wheel.rotation.z = PI / 2.0
			add_child(wheel)
			tyres.append(wheel)
	var chair := Node3D.new()
	chair.position = Vector3(0, .72, .25)
	add_child(chair)
	RoadVehicle.seat_driver(chair, driver, woman, true)
	set_meta("driver_id", driver)


func animate(distance: float, stopping: bool) -> void:
	brake.visible = stopping
	for tyre in tyres:
		tyre.rotate_object_local(Vector3.UP, distance / WHEEL)


func _sign(at: Vector3, yaw: float) -> void:
	var label := Label3D.new()
	label.text = "ПУЗЫРЧАТЫЙ КОНЬ"
	label.position = at
	label.rotation.y = yaw
	label.font_size = 27
	label.pixel_size = .008
	label.modulate = Color("#3b463f")
	label.outline_size = 0
	add_child(label)


func _box(at: Vector3, size: Vector3, color: Color, alpha := 1.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = at
	node.material_override = _material(color, alpha)
	add_child(node)
	return node


func _material(color: Color, alpha: float) -> StandardMaterial3D:
	var key := Color(color, alpha)
	if not paint.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = key
		mat.roughness = .86
		if alpha < 1.0:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint[key] = mat
	return paint[key]
