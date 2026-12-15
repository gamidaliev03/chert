extends "res://core/collectors/desk_keys.gd"
# Share device tracking, dead zones and release semantics with the collection
# episode. This campaign has two actions plus the left directional pad.
func layout(view: Vector2) -> void:
	super.layout(view)
	if buttons.is_empty():
		return
	if portrait:
		buttons.attack = Vector2(size.x-ui*96.,size.y-ui*131.)
		buttons.dash = Vector2(size.x-ui*211.,size.y-ui*72.)
	else:
		buttons.dash = Vector2(size.x-ui*219.,size.y-ui*78.)
	buttons.guard = buttons.dash
	buttons.main = buttons.attack
	buttons.side = buttons.dash


func primary() -> bool:
	return held("attack") or held("act")


func secondary() -> bool:
	return held("dash") or held("guard")


func report() -> Dictionary:
	var state := super.report()
	state["main"] = primary()
	state["side"] = secondary()
	return state

