extends RefCounted

const Garage := preload("res://vehicles/friends/catalog.gd")
const Paint := preload("res://core/unpaid/taxi_livery.gdshader")
const PASSENGER := Vector3(.362,.093,.039)
const DRIVER := Vector3(-.354,.121,.036)
static var _paint := {}


static func dress(model: Node3D) -> void:
	# Reuse the number plate holders, windows, contact patch and fuzzy dice.
	Garage.dress({"_model":model, "friend_id":"taxi", "charm":null})
	for child in model.get_children():
		if child is Label3D:
			child.text = "Т 320 КТ"
	for section: String in ["Body","DoorLeft","DoorRight"]:
		var parent := model.find_child(section, true, false)
		var panel := parent.get_child(0) as MeshInstance3D
		var y := snappedf(parent.position.y + panel.position.y, .001)
		if not _paint.has(y):
			var coat := ShaderMaterial.new()
			coat.shader = Paint
			coat.set_shader_parameter("panel_origin", y)
			_paint[y] = coat
		panel.set_surface_override_material(0, _paint[y])
