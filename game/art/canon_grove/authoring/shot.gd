extends SceneTree
func _initialize() -> void:
    call_deferred("run")
func run() -> void:
    var stage := Node3D.new()
    root.add_child(stage)
    var trees = load("res://art/canon_grove/pair.tscn").instantiate()
    stage.add_child(trees)
    trees.print_tree_pretty()
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("#a3b6ba")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("#e0e4df")
    env.ambient_light_energy = 0.50
    world.environment = env
    stage.add_child(world)
    var sun := DirectionalLight3D.new()
    stage.add_child(sun)
    sun.rotation_degrees = Vector3(-48,-32,0)
    sun.light_color = Color("#fff0d5")
    sun.light_energy=0.72
    sun.shadow_enabled = true
    var ground := MeshInstance3D.new()
    var mesh := PlaneMesh.new()
    mesh.size=Vector2(500,500)
    var mat := StandardMaterial3D.new()
    mat.albedo_color=Color("#52654d")
    mesh.material=mat
    ground.mesh=mesh
    stage.add_child(ground)
    var cam:=Camera3D.new()
    stage.add_child(cam)
    cam.position=Vector3(0,4.7,24.0)
    cam.look_at(Vector3(0,6.4,0),Vector3.UP)
    cam.fov=38
    cam.current=true
    for i in range(8):
        await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://grove-engine.png"))
    quit()
