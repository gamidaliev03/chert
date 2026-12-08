extends SceneTree

func _initialize() -> void: call_deferred("run")
func run() -> void:
    var stage:=Node3D.new()
    root.add_child(stage)
    var house=(load("res://art/canon_home/home.tscn") as PackedScene).instantiate()
    stage.add_child(house)
    house.configure_home("lipki.house.test",{"street":"Липовая","number":8},["сосед"])
    var world:=WorldEnvironment.new()
    var env:=Environment.new()
    env.background_mode=Environment.BG_COLOR
    env.background_color=Color("#51586d")
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color("#a1b1c7")
    env.ambient_light_energy=.34
    world.environment=env
    stage.add_child(world)
    var sun:=DirectionalLight3D.new()
    stage.add_child(sun)
    sun.rotation_degrees=Vector3(-18,39,0)
    sun.light_color=Color("#f0bd8f")
    sun.light_energy=.22
    sun.shadow_enabled=true
    var terrain:=MeshInstance3D.new()
    var mesh:=PlaneMesh.new()
    mesh.size=Vector2(180,180)
    var mat:=StandardMaterial3D.new()
    mat.albedo_color=Color("#606749")
    mesh.material=mat
    terrain.mesh=mesh
    terrain.position.y=-.12
    stage.add_child(terrain)
    for tree_info in [["birch", Vector3(-8,0,-6), 0.88], ["pine", Vector3(-18,0,-17), 1.15], ["birch", Vector3(7,0,-11), 0.9], ["pine", Vector3(18,0,-21), 1.18]]:
        var tree_scene=load("res://art/canon_grove/"+str(tree_info[0])+".tscn") as PackedScene
        var tree=tree_scene.instantiate() as Node3D
        tree.position=tree_info[1]
        tree.scale=Vector3.ONE*float(tree_info[2])
        stage.add_child(tree)
    var camera:=Camera3D.new()
    stage.add_child(camera)
    camera.position=Vector3(7.95,2.80,14.8)
    camera.look_at(Vector3(.0,1.67,0.0))
    camera.fov=34
    camera.current=true
    house.set_world_minute(1280,true)
    assert(house.get_node("PorchLight").visible and house.get_node("KitchenLight").visible)
    await capture("evening")
    await physics_frame
    var shape:=CapsuleShape3D.new()
    shape.radius=.29
    shape.height=1.72
    var q:=PhysicsShapeQueryParameters3D.new()
    q.shape=shape
    q.transform.origin=Vector3(0,1.05,4.49)
    q.motion=Vector3(0,0,-2.8)
    var state:=stage.get_world_3d().direct_space_state
    var shut:=state.cast_motion(q)
    assert(shut[0]<.56)
    assert(house.set_door_open(true))
    await create_timer(.5).timeout
    await physics_frame
    var through:=state.cast_motion(q)
    print("DOOR closed/open free fractions ",shut[0]," / ",through[0])
    assert(through[0]>.99)
    camera.position=Vector3(.23,1.70,3.11)
    camera.look_at(Vector3(-.18,1.11,-2.10))
    camera.fov=66
    await capture("interior")
    house.set_world_minute(600,true)
    assert(not house.get_node("PorchLight").visible and not house.get_node("KitchenLight").visible)
    house.set_world_minute(75,true)
    assert(house.get_node("PorchLight").visible and not house.get_node("KitchenLight").visible)
    house.set_world_minute(1280,true,false)
    assert(not house.get_node("KitchenLight").visible)
    print("PASS day / occupied evening / sleeping / zone power cut")
    quit()
func capture(name:String)->void:
    for i in 5: await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://"+name+".png"))
