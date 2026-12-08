extends RefCounted

const Terrain := preload("res://world/region_terrain.gd")
const GARDEN := "res://art/lipki_garden/garden.tscn"
const GARDEN_OFFSET := Terrain.LIPKI_GARDEN_OFFSET
const GARDEN_APPROACH := Vector2(-56, 57)
const PATH := [Vector2(4.6, 4.9), Vector2(-19, 16), Vector2(-44, 32), GARDEN_APPROACH, GARDEN_OFFSET,
	Vector2(-102, 86), Vector2(-135, 111), Vector2(-167, 147)]

var gate := Vector3.INF
var yard: Node3D


func install(regions: Node3D, village: Vector2) -> void:
	var trail := PackedVector2Array()
	for point: Vector2 in PATH:
		trail.append(village + point)
	regions._link("", "", trail, 3.1, "trail")
	gate = regions._surface_point(village + GARDEN_OFFSET)
	regions._stamp("garden_lot", village + GARDEN_OFFSET, {})
	regions._sites["lipki_garden"] = gate
	regions._sites["lipki_forest_lane"] = regions._surface_point(trail[-1])
	regions._markers["lipki"].append({"kind": "garden", "name": "Огороды за баней", "at": gate})


func build_cell(where: Vector2i, tile: Node3D) -> void:
	if not gate.is_finite() or where != Terrain.cell(Vector2(gate.x, gate.z)) or not ResourceLoader.exists(GARDEN):
		return
	var garden: Node3D = load(GARDEN).instantiate()
	tile.add_child(garden)
	var approach := GARDEN_APPROACH - GARDEN_OFFSET
	garden.rotation.y = atan2(approach.x, approach.y)
	var entrance := garden.find_child("Entrance", true, false) as Node3D
	garden.global_position = gate
	if is_instance_valid(entrance):
		garden.global_position += gate - entrance.global_position
	yard = garden


func spot(name: StringName) -> Vector3:
	if not is_instance_valid(yard):
		return Vector3.INF
	var marker := yard.find_child(String(name), true, false) as Node3D
	return marker.global_position if is_instance_valid(marker) else Vector3.INF
