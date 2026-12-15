extends RefCounted

const ATLAS := preload("res://world/region_atlas.gd")
const LOTS_IN_ROW := 9
const LOTS := 17
const START := Vector2(100, 48)
const LOT_PITCH := 8.9
const LANE_HALF := 8.1


static func road() -> PackedVector2Array:
	var town := ATLAS.world(ATLAS.SETTLEMENTS.bereg)
	return PackedVector2Array([town + Vector2(31, 18), town + Vector2(66, 47), town + START,
		town + START + Vector2(LOT_PITCH * (LOTS_IN_ROW - 1) + 13.0, 0)])


static func frontage(index: int) -> Dictionary:
	var town := ATLAS.world(ATLAS.SETTLEMENTS.bereg)
	var north := index < LOTS_IN_ROW
	var facing := Vector2(0, 1.0 if north else -1.0)
	var door := town + START + Vector2(float(index % LOTS_IN_ROW) * LOT_PITCH, -facing.y * LANE_HALF)
	return {"door": door, "facing": facing, "yaw": 0.0 if north else PI}


static func walks(for_crowd:=false) -> Array[PackedVector2Array]:
	# The inner 2.05 m are ticket queues and access ramps. Leave room
	# behind the queue for someone to walk past in the other direction.
	var side := LANE_HALF - (3.02 if for_crowd else 1.80)
	var avenue := road()
	var start := avenue[2] - Vector2(2.0, 0.0)
	var finish := avenue[3] - Vector2(8.0, 0.0)
	return [PackedVector2Array([start - Vector2(0, side), finish - Vector2(0, side)]),
		PackedVector2Array([start + Vector2(0, side), finish + Vector2(0, side)])]
