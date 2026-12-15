extends RefCounted

# The playable street in Brod is the local origin of a north-up rendition
# of the illustrated regional atlas. Coordinates are fractions of the map.
const SIZE := Vector2(8000.0, 6500.0)
const BROD_UV := Vector2(0.293, 0.667)
const BROD_WORLD := Vector2(8.0, 35.0)
const MINIMUM := BROD_WORLD - BROD_UV * SIZE
const MAXIMUM := MINIMUM + SIZE

const MAIN_COAST := [
	Vector2(0.012, 0.041), Vector2(0.109, 0.017), Vector2(0.217, 0.009),
	Vector2(0.388, 0.005), Vector2(0.593, 0.003), Vector2(0.775, 0.013),
	Vector2(0.869, 0.045), Vector2(0.926, 0.100), Vector2(0.954, 0.177),
	Vector2(0.988, 0.255), Vector2(0.992, 0.335), Vector2(0.963, 0.396),
	Vector2(0.924, 0.449), Vector2(0.906, 0.513), Vector2(0.936, 0.568),
	Vector2(0.928, 0.625), Vector2(0.879, 0.683), Vector2(0.799, 0.737),
	Vector2(0.685, 0.771), Vector2(0.585, 0.815), Vector2(0.503, 0.853),
	Vector2(0.449, 0.829), Vector2(0.405, 0.854), Vector2(0.345, 0.909),
	Vector2(0.251, 0.916), Vector2(0.179, 0.877), Vector2(0.123, 0.828),
	Vector2(0.076, 0.784), Vector2(0.051, 0.737), Vector2(0.035, 0.664),
	Vector2(0.017, 0.584), Vector2(0.021, 0.524), Vector2(0.047, 0.474),
	Vector2(0.015, 0.400), Vector2(0.008, 0.330), Vector2(0.007, 0.252),
	Vector2(0.019, 0.165), Vector2(0.009, 0.090),
]

const ISLAND_UV := Vector2(0.829, 0.860)
const ISLAND_WORLD := BROD_WORLD + (ISLAND_UV - BROD_UV) * SIZE
const ISLAND_COAST := [
	Vector2(0.768, 0.874), Vector2(0.786, 0.837), Vector2(0.814, 0.808),
	Vector2(0.852, 0.816), Vector2(0.879, 0.839), Vector2(0.892, 0.877),
	Vector2(0.878, 0.909), Vector2(0.832, 0.924), Vector2(0.795, 0.910),
]

const CENTRAL_RIVER := [
	Vector2(0.373, 0.200), Vector2(0.360, 0.257), Vector2(0.351, 0.302),
	Vector2(0.384, 0.343), Vector2(0.413, 0.373), Vector2(0.407, 0.414),
	Vector2(0.415, 0.456), Vector2(0.438, 0.489), Vector2(0.466, 0.536),
	Vector2(0.468, 0.584), Vector2(0.451, 0.620), Vector2(0.426, 0.663),
	Vector2(0.415, 0.703), Vector2(0.410, 0.744), Vector2(0.417, 0.780),
	Vector2(0.407, 0.828), Vector2(0.389, 0.875), Vector2(0.389, 0.910),
]

# Keep the river west of Yar's quay, workers' cottages and cold store.
# The same controls project the water on the atlas and carve its terrain.
const WEST_GORGE := [
	Vector2(0.196, 0.102), Vector2(0.169, 0.144), Vector2(0.155, 0.204),
	Vector2(0.144, 0.267), Vector2(0.145, 0.320), Vector2(0.128, 0.366),
	Vector2(0.111, 0.395), Vector2(0.102, 0.445), Vector2(0.095, 0.484),
	Vector2(0.101, 0.525), Vector2(0.074, 0.560), Vector2(0.040, 0.596),
]

const SETTLEMENTS := {
	"brod": BROD_UV,
	"lipki": Vector2(0.236, 0.745), "klyuchi": Vector2(0.514, 0.487), "zavodskoe": Vector2(0.178, 0.524),
	"yar": Vector2(0.124, 0.488),
	"berezovka": Vector2(0.116, 0.254), "krutoy_log": Vector2(0.246, 0.198), "plotina": Vector2(0.169, 0.360),
	"plyos": Vector2(0.478, 0.184),
	"vyselki": Vector2(0.407, 0.104), "gorki": Vector2(0.619, 0.112), "podnozhye": Vector2(0.559, 0.292),
	"tumannyi_log": Vector2(0.755, 0.257),
	"kamyshi": Vector2(0.791, 0.125), "torfyanoe": Vector2(0.867, 0.218), "olkhovka": Vector2(0.689, 0.321),
	"bereg": Vector2(0.818, 0.483),
	"sad": Vector2(0.635, 0.618), "bukhta": Vector2(0.909, 0.376), "kosa": Vector2(0.651, 0.751),
}

const LANDMARKS := {
	"brod_plaza": {"uv": Vector2(0.282, 0.679), "kind": "plaza", "name": "Круглая площадь"},
	"bridge_north": {"uv": Vector2(0.456, 0.518), "kind": "bridge", "name": "Верхний мост"},
	"bridge_south": {"uv": Vector2(0.411, 0.748), "kind": "bridge", "name": "Южный мост"},
	"snow_pass": {"uv": Vector2(0.533, 0.105), "kind": "ridge", "name": "Снежный перевал"},
	"west_gorge": {"uv": Vector2(0.159, 0.273), "kind": "gorge", "name": "Западное ущелье"},
	"marsh_yard": {"uv": Vector2(0.755, 0.228), "kind": "yard", "name": "Двор у болот"},
	"orchards": {"uv": Vector2(0.635, 0.618), "kind": "orchard", "name": "Южные сады"},
	"south_promenade": {"uv": Vector2(0.328, 0.876), "kind": "pier", "name": "Южная набережная"},
	"law_island": {"uv": ISLAND_UV, "kind": "island", "name": "Остров адвокатуры"},
}
const BROD_PIER := Vector2(0.337, 0.898)
const ISLAND_PIER := Vector2(0.779, 0.878)
const MOORING := [
	Vector2(0.339, 0.912), Vector2(0.376, 0.940), Vector2(0.470, 0.955),
	Vector2(0.576, 0.953), Vector2(0.673, 0.925), Vector2(0.740, 0.899), Vector2(0.779, 0.884),
]


static func world(uv: Vector2) -> Vector2:
	return BROD_WORLD + (uv - BROD_UV) * SIZE


static func normalized(at: Vector2) -> Vector2:
	return (at - MINIMUM) / SIZE


static func coastline(at: Vector2) -> float:
	return maxf(_polygon_margin(at, MAIN_COAST), _polygon_margin(at, ISLAND_COAST))


static func island_margin(at: Vector2) -> float:
	return _polygon_margin(at, ISLAND_COAST)


static func _polygon_margin(at: Vector2, outline: Array) -> float:
	var inside := false
	var nearest := INF
	for i in outline.size():
		var vertex: Vector2 = world(outline[i])
		var next: Vector2 = world(outline[(i + 1) % outline.size()])
		var side := next - vertex
		var toward := at - vertex
		var distance := toward - side * clampf(toward.dot(side) / side.length_squared(), 0.0, 1.0)
		nearest = minf(nearest, distance.length_squared())
		if (vertex.y > at.y) != (next.y > at.y):
			var boundary := vertex.x + (at.y - vertex.y) * side.x / side.y
			if at.x < boundary:
				inside = not inside
	return sqrt(nearest) if inside else -sqrt(nearest)


static func river_margin(at: Vector2) -> float:
	return minf(_channel(at, CENTRAL_RIVER, 24.0, 82.0), _channel(at, WEST_GORGE, 18.0, 44.0))


static func _channel(at: Vector2, controls: Array, source_width: float, mouth_width: float) -> float:
	var closest := INF
	for index in range(controls.size() - 1):
		var a := world(controls[index])
		var b := world(controls[index + 1])
		var advance := b - a
		var leg := clampf((at - a).dot(advance) / advance.length_squared(), 0.0, 1.0)
		var width := lerpf(source_width, mouth_width, (index + leg) / float(controls.size() - 1))
		closest = minf(closest, at.distance_to(a + advance * leg) - width)
	return closest


static func marsh_mask(uv: Vector2) -> float:
	return 1.0 - smoothstep(0.48, 1.0, ((uv - Vector2(0.794, 0.182)) * Vector2(7.4, 7.3)).length())


static func portrait() -> Dictionary:
	var landmarks := []
	for id in LANDMARKS:
		var entry: Dictionary = LANDMARKS[id].duplicate()
		entry["id"] = id
		landmarks.append(entry)
	return {
		"width_m": SIZE.x, "height_m": SIZE.y, "north_up": true,
		"coast": MAIN_COAST.duplicate(), "island": ISLAND_COAST.duplicate(),
		"rivers": [CENTRAL_RIVER.duplicate(), WEST_GORGE.duplicate()], "mooring": MOORING.duplicate(),
		"landmarks": landmarks,
	}
