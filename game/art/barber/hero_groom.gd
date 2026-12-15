extends RefCounted

const STYLES := {
	"buzz": preload("res://art/barber/buzz.glb"), "polka": preload("res://art/barber/polka.glb")
}
const Wardrobe := preload("res://sim/hero_wardrobe.gd")
const PRINTS := {
	"shirt": preload("res://characters/patterns/check.svg"),
	"jacket": preload("res://characters/patterns/track.svg"),
	"coat": preload("res://characters/patterns/brew.svg"),
}
const HAT := preload("res://characters/meshes/mall_cap.glb")
const SCARF := preload("res://characters/meshes/mall_scarf.glb")
const SOCK := preload("res://characters/meshes/mall_sock.glb")
static var _cloth := {}


static func apply(actor: Node3D, look: Dictionary) -> void:
	var cut := str(look.get("cut", "original"))
	var cap := bool(look.get("cap", true))
	var key := "%s:%s" % [cut, cap]
	if actor.get_meta("salon_look", "") == key:
		return
	var hair := actor.find_child("Hair_hero", true, false) as Node3D
	var hat := actor.find_child("Cap_hero", true, false) as Node3D
	if hair == null or hat == null:
		return
	actor.set_meta("salon_look", key)
	hat.visible = cap
	hair.visible = cap or not STYLES.has(cut)
	var preview := hair.get_parent().get_node_or_null("SalonHair") as Node3D
	if preview != null and preview.get_meta("cut", "") != cut:
		preview.get_parent().remove_child(preview)
		preview.queue_free()
		preview = null
	if STYLES.has(cut):
		if preview == null:
			preview = STYLES[cut].instantiate()
			preview.name = "SalonHair"
			preview.set_meta("cut", cut)
			hair.get_parent().add_child(preview)
			preview.transform = hair.transform
		preview.visible = not cap


static func outfit(actor: Node3D, book: Dictionary) -> void:
	var worn := Wardrobe.worn(book)
	if actor.get_meta("mall_outfit", {}) == worn:
		return
	var body := actor.find_child("ArtyomBody", true, false) as MeshInstance3D
	if body == null:
		return
	# Only the windbreaker uses this surface. Hands, face, stripes and
	# trousers retain their own atlas and their original motion.
	if not body.has_meta("mall_original"):
		body.set_meta("mall_original", body.get_active_material(1))
	var original: Material = body.get_meta("mall_original")
	var top := str(worn.get("top", ""))
	if PRINTS.has(top) and not _cloth.has(top):
		var material := original.duplicate() as Material
		if material is ShaderMaterial:
			material.set_shader_parameter("tailored", true)
			material.set_shader_parameter("fabric_print", PRINTS[top])
		elif material is StandardMaterial3D:
			material.albedo_texture = PRINTS[top]
		_cloth[top] = material
	body.set_surface_override_material(1, _cloth.get(top, original))
	var cap := actor.find_child("Mesh_Cap_hero", true, false) as MeshInstance3D
	cap.visible = not worn.has("cap")
	_attach(actor, "Cap_hero", HAT, worn.has("cap"))
	_attach(actor, "Chest_hero", SCARF, worn.has("neck"))
	for side in ["L", "R"]:
		_attach(actor, "Shin%s_hero" % side, SOCK, worn.has("feet"), -.006 if side == "L" else .006)
	actor.set_meta("mall_outfit", worn)


static func _attach(actor: Node3D, joint: String, scene: PackedScene, wear: bool, x := .0) -> void:
	var anchor := actor.find_child(joint, true, false) as Node3D
	var garment := anchor.get_node_or_null("Garment") as Node3D
	if garment == null and wear:
		garment = scene.instantiate() as Node3D
		garment.name = "Garment"
		garment.position.x = x
		anchor.add_child(garment)
	if garment:
		garment.visible = wear
