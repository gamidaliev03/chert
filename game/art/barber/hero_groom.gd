extends RefCounted

const STYLES := {
	"buzz": preload("res://art/barber/buzz.glb"), "polka": preload("res://art/barber/polka.glb")
}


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


static func outfit(actor: Node3D, sku: String) -> void:
	if actor.get_meta("mall_outfit", "") == sku:
		return
	var patterns := {"cap":"Mesh_Cap*", "socks":"Mesh_Ankle*", "scarf":"Mesh_Chest*"}
	var colors := {"cap":Color("#e4ca74"),"jacket":Color("#a9dfea"),"shirt":Color("#b5c694"),
		"coat":Color("#c09f73"),"scarf":Color("#eed0a6"),"socks":Color("#aac7ed")}
	for part in actor.find_children("Mesh_*","MeshInstance3D",true,false):
		if part.has_meta("mall_original"):
			part.set_surface_override_material(0,part.get_meta("mall_original"))
			part.remove_meta("mall_original")
	if colors.has(sku):
		var selection := [patterns[sku]] if patterns.has(sku) else ["Mesh_Chest*", "Mesh_Shoulder*", "Mesh_Elbow*"]
		for pattern: String in selection:
			for piece in actor.find_children(pattern,"MeshInstance3D",true,false):
				var mat := piece.get_active_material(0) as StandardMaterial3D
				if mat != null:
					piece.set_meta("mall_original",mat)
					var dyed := mat.duplicate() as StandardMaterial3D
					dyed.albedo_color *= Color(colors[sku])
					piece.set_surface_override_material(0,dyed)
	actor.set_meta("mall_outfit",sku)
