extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
    var stage := Node3D.new()
    var viewport:=SubViewport.new()
    viewport.size=Vector2i(320,320)
    viewport.transparent_bg=true
    viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
    viewport.msaa_3d=Viewport.MSAA_2X
    viewport.own_world_3d=true
    root.add_child(viewport)
    viewport.add_child(stage)
    var env:=Environment.new()
    env.background_mode=Environment.BG_CLEAR_COLOR
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color(0.93,0.95,0.94)
    env.ambient_light_energy=0.80
    var world:=WorldEnvironment.new()
    world.environment=env
    stage.add_child(world)
    var sun:=DirectionalLight3D.new()
    sun.rotation_degrees=Vector3(-65,-26,0)
    sun.light_energy=0.35
    stage.add_child(sun)
    var cam:=Camera3D.new()
    cam.projection=Camera3D.PROJECTION_ORTHOGONAL
    stage.add_child(cam)
    cam.current=true
    for species in ["birch","pine"]:
        var tree:= (load("res://art/canon_grove/"+species+".tscn") as PackedScene).instantiate()
        stage.add_child(tree)
        var size_m:float = 15.6 if species=="birch" else 16.8
        var center:=Vector3.UP*size_m*0.5
        cam.size=size_m
        var combined:=Image.create(1280,320,false,Image.FORMAT_RGBA8)
        for i in 4:
            var angle:=TAU*i/4.
            cam.position=center+Vector3(sin(angle),0,cos(angle))*24
            cam.look_at(center,Vector3.UP)
            for frame in range(3):
                await RenderingServer.frame_post_draw
            var shot:=viewport.get_texture().get_image()
            shot.convert(Image.FORMAT_RGBA8)
            combined.blit_rect(shot,Rect2i(0,0,320,320),Vector2i(i*320,0))
        combined.save_png(ProjectSettings.globalize_path("res://art/canon_grove/"+species+"_far.png"))
        stage.remove_child(tree)
        tree.free()
    quit()
