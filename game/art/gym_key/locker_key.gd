extends Node3D

@export var weighted := false:
	set(value):
		weighted = value
		var plate := get_node_or_null("WeightAndChain") as Node3D
		if plate:
			plate.visible = value

func _ready() -> void:
	$WeightAndChain.visible = weighted

func set_weighted(value: bool) -> void:
	weighted = value
