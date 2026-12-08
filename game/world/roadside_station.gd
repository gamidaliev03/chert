extends Node3D

const Parcel := preload("res://props/parcel.glb")
var fixture: StaticBody3D


func build(kind: String) -> void:
	if kind == "gauge":
		_box(Vector3(0, .76, 0), Vector3(.13, 1.52, .14), "#74543b")
		_box(Vector3(0, 1.17, .09), Vector3(.48, .69, .10), "#ced7c4")
		for i in 7:
			_box(
				Vector3(-.09 + (i % 2) * .035, .94 + i * .061, .149),
				Vector3(.15 - (i % 2) * .06, .017, .006),
				"#384c50"
			)
		_box(Vector3(.095, 1.14, .15), Vector3(.06, .32, .014), "#846457")
		_sign("ОСАДКИ · ММ", Vector3(0, 1.61, .07), .0032)
	else:
		_box(Vector3(0, .37, 0), Vector3(.93, .12, .42), "#7e6954")
		for x: float in [-.32, .32]:
			_box(Vector3(x, .18, 0), Vector3(.09, .36, .32), "#4e514d")
		var parcel := Parcel.instantiate() as Node3D
		parcel.name = "Lunch"
		parcel.position = Vector3(0, .48, 0)
		add_child(parcel)
		_sign("ПУТЕЙЦЫ", Vector3(0, .31, .23), .0027)
	fixture = StaticBody3D.new()
	var hit := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(.37, 1.5, .25) if kind == "gauge" else Vector3(.93, .43, .42)
	hit.position.y = box.size.y * .5
	hit.shape = box
	fixture.add_child(hit)
	add_child(fixture)


func _box(at: Vector3, size: Vector3, color: String) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mat.roughness = .93
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = mat
	view.position = at
	add_child(view)


func _sign(title: String, at: Vector3, scale_factor: float) -> void:
	var sign := Label3D.new()
	sign.text = title
	sign.pixel_size = scale_factor
	sign.font_size = 18
	sign.outline_size = 0
	sign.position = at
	sign.modulate = Color("#dcd3a7")
	add_child(sign)


func reachable_from(at: Vector3) -> bool:
	if not is_instance_valid(fixture) or at.distance_squared_to(global_position) > 2.45 * 2.45:
		return false
	var eye := Vector3.UP * 1.12
	var ray := PhysicsRayQueryParameters3D.create(
		at + eye, global_position + eye, 1, [fixture.get_rid()]
	)
	ray.hit_from_inside = true
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
