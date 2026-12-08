extends SceneTree
var stage := Node3D.new()
var cam := Camera3D.new()
func _initialize(): call_deferred("run")
func block(pos:Vector3,size:Vector3,color:Color):
	var item:=MeshInstance3D.new()
	var box:=BoxMesh.new()
	box.size=size
	item.mesh=box
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color
	item.material_override=mat
	item.position=pos
	stage.add_child(item)
func snap(file:String,eye:Vector3,focus:Vector3):
	cam.position=eye
	cam.look_at(focus)
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	img.resize(512,288,Image.INTERPOLATE_LANCZOS)
	for y in img.get_height():
		for x in img.get_width():
			var grey:float=img.get_pixel(x,y).get_luminance()
			img.set_pixel(x,y,Color(grey*.93+.06,grey*.92+.055,grey*.84+.06))
	img.save_jpg(ProjectSettings.globalize_path("res://art/cinema/"+file+".jpg"),.84)
func run():
	root.add_child(stage)
	var envnode:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#a7adb0")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.78
	envnode.environment=env
	stage.add_child(envnode)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-52,-40,0)
	sun.light_energy=1.35
	sun.shadow_enabled=true
	stage.add_child(sun)
	block(Vector3(0,-.06,0),Vector3(45,.12,38),Color("#888577"))
	block(Vector3(0,2.0,-4.3),Vector3(21,4.1,.42),Color("#bcad98"))
	for i in 7:
		block(Vector3(i*2.7-8,2.4,-4.05),Vector3(2.4,1.2,.13),Color("#576269"))
		block(Vector3(i*2.7-8,2.4,-3.95),Vector3(.12,1.2,.07),Color("#a2a8a0"))
	var bus:=preload("res://vehicles/minibus.glb").instantiate()
	bus.position=Vector3(-2,0,-1.3)
	bus.rotation.y=-.89
	stage.add_child(bus)
	var father:=preload("res://characters/actor.gd").new()
	stage.add_child(father)
	father.setup("boss")
	father.position=Vector3(1.35,0,.25)
	father.rotation.y=PI+.20
	father.pose(0,false,0)
	var kid:=preload("res://characters/actor.gd").new()
	stage.add_child(kid)
	kid.setup("sanya")
	kid.position=Vector3(2.55,0,-.1)
	kid.rotation.y=PI-.09
	stage.add_child(cam)
	cam.fov=42
	await snap("depot",Vector3(5.2,2.0,7.7),Vector3(-.7,1.35,-.8))
	await snap("father",Vector3(2.02,1.56,2.20),Vector3(1.45,1.35,.25))
	kid.rotation.y=.24
	await snap("jacket",Vector3(2.6,1.73,1.03),Vector3(2.5,1.40,-.1))
	quit()
