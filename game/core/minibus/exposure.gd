extends RefCounted

## One shutter release, one tiny render of the actual street through the lens.
## The picture stays on the GPU for the life of the ride. No screen capture,
## files, readback, or objects embedded in the receipt or the save.
var pane:SubViewport
var lens:Camera3D
var fired:=false
var negative:Transform3D
var card:Node3D
var image:Texture2D


func _init(root:Node3D,paper:Node3D)->void:
	card=paper
	if DisplayServer.get_name()=="headless":
		return
	pane=SubViewport.new()
	pane.name="OneExposure"
	pane.size=Vector2i(378,288)
	pane.render_target_update_mode=SubViewport.UPDATE_DISABLED
	pane.handle_input_locally=false
	pane.gui_disable_input=true
	pane.use_hdr_2d=false
	root.add_child(pane)
	lens=Camera3D.new()
	pane.add_child(lens)
	lens.current=true


func expose(view:Camera3D)->void:
	if fired:
		return
	fired=true
	negative=view.global_transform
	if not is_instance_valid(pane):
		return
	lens.transform=negative
	lens.environment=view.environment
	lens.fov=17.45
	lens.near=view.near
	lens.far=view.far
	pane.render_target_update_mode=SubViewport.UPDATE_ONCE
	image=pane.get_texture()
	if not image:
		return
	var sheet:=QuadMesh.new()
	sheet.size=Vector2(.217,.166)
	var ink:=StandardMaterial3D.new()
	ink.albedo_texture=image
	ink.albedo_color=Color(.983,.966,.941)
	ink.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
	ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var print_face:=MeshInstance3D.new()
	print_face.name="OurTown"
	print_face.mesh=sheet
	print_face.material_override=ink
	print_face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	print_face.position=Vector3(.0,.018,.007)
	card.get_node("Illustration").hide()
	card.add_child(print_face)
