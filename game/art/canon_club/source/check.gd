extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var club: Node3D = load("res://art/canon_club/polnoch.tscn").instantiate()
	stage.add_child(club)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#293447")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a5b4ce")
	env.ambient_light_energy = 0.43
	var sky := WorldEnvironment.new()
	sky.environment = env
	stage.add_child(sky)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#bfc9df")
	sun.light_energy = 0.32
	sun.rotation_degrees = Vector3(-22,-147,0)
	sun.shadow_enabled = true
	stage.add_child(sun)
	var ground := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = Vector3(110,0.06,80)
	ground.mesh = cube
	ground.position.y = -0.12
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color("#68625f")
	ground.material_override = floor_mat
	stage.add_child(ground)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.position = Vector3(8.7,4.4,17.7)
	camera.look_at(Vector3(0,2.1,0.3))
	camera.fov = 39.5
	camera.current = true
	await physics_frame
	await physics_frame
	var space := stage.get_world_3d().direct_space_state
	var ray := func(a: Vector3,b: Vector3) -> bool:
		return not space.intersect_ray(PhysicsRayQueryParameters3D.create(a,b)).is_empty()
	if ray.call(Vector3(2.59,1,4),Vector3(2.59,1,-3.5)) or ray.call(Vector3(7,1,-.36),Vector3(5.4,1,-.36)) or not ray.call(Vector3(0,1,4),Vector3(0,1,1.8)):
		push_error("Collision check failed")
		quit(1)
		return
	var capsule := CapsuleShape3D.new()
	capsule.radius = .32
	capsule.height = 1.76
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	for i in 63:
		query.transform = Transform3D(Basis.IDENTITY, Vector3(2.59, .94, 3.2 - i*.1))
		if not space.intersect_shape(query, 1).is_empty():
			push_error("Capsule blocked in main passage")
			quit(1)
			return
	for i in 25:
		query.transform = Transform3D(Basis.IDENTITY, Vector3(7.1 - i*.1, .94, -.36))
		if not space.intersect_shape(query, 1).is_empty():
			push_error("Capsule blocked in side passage")
			quit(1)
			return
	print("PASS: front and rear passage, side entry, solid wall, 88 capsule checks")
	if DisplayServer.get_name() != "headless":
		for frame in 5:
			await RenderingServer.frame_post_draw
		var result := root.get_texture().get_image()
		var result_name := ProjectSettings.globalize_path("res://preview.png")
		if result.save_png(result_name) != OK:
			quit(1)
			return
		print("Saved ",result_name)
	quit(0)
