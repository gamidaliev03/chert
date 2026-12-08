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
