extends RefCounted

## The timetable, civilian buses and delivery vans all follow Regions._link.
## Surveyed bends are attached before its curve is baked, so the map, pavement,
## vehicle seats and savable path all describe the same road.
const Atlas := preload("res://world/region_atlas.gd")
const Night := preload("res://world/kunis_night.gd")
# Leave the stop marker on the platform. Coaches draw up beside it.
const BAY := Vector2(.35, 4.9)
const YAR_EAST := [
	BAY, Vector2(.35,-18), Vector2(.94,-24.5), Vector2(5.3,-29.35),
	Vector2(13,-30.65), Vector2(22,-30.25), Vector2(29,-27.5),
	Vector2(36,-22.3), Vector2(45,-21.3), Vector2(95,-21.3), Vector2(114,-21.3)
]
const PLYOS_EAST := [
	BAY, Vector2(.35,-.8), Vector2(2.25,-5), Vector2(7.65,-7.3),
	Vector2(29,-7.45), Vector2(96,-7.45), Vector2(118,-7.45)
]
const PLYOS_NORTH := [
	BAY, Vector2(.35,-.8), Vector2(2.25,-5), Vector2(6.75,-9.35),
	Vector2(7.98,-13.95), Vector2(8,-20.3), Vector2(5.4,-27.9),
	Vector2(1.35,-34.8), Vector2(.35,-42), Vector2(.35,-81)
]
const SOUTH := [BAY, Vector2(.35,31), Vector2(.35,85), Vector2(.35,110)]
const NORTH := [BAY, Vector2(.35,-18), Vector2(.35,-78), Vector2(.35,-112)]
const KUNIS_WEST := [BAY, Vector2(.35,31), Vector2(.35,85), Vector2(.35,110),
	Vector2(-4,119.6), Vector2(-16,124.2), Vector2(-87,124.2)]

# In each pair both drives start at the same kerb. Preserve the original
# regional curves outside town and the existing urban section in Brod.
static var _drives := {
	"yar": {
		"brod": SOUTH + [Vector2(3,120),Vector2(15,126),Vector2(62,132),Vector2(108,148)],
		"plyos": YAR_EAST + [Vector2(145,-27),Vector2(189,-45)],
		"berezovka": NORTH + [Vector2(-8,-152)],
		"plotina": NORTH + [Vector2(6,-152)],
	},
	"plyos": {
		"yar": SOUTH + [Vector2(-4,120),Vector2(-18,127),Vector2(-86,130),Vector2(-155,138)],
		"tumannyi_log": PLYOS_EAST + [Vector2(159,-1),Vector2(198,13)],
		"vyselki": PLYOS_NORTH + [Vector2(-3,-95),Vector2(-19,-101),Vector2(-97,-101),Vector2(-167,-91)],
		"podnozhye": PLYOS_EAST + [Vector2(138,-3),Vector2(162,14)],
	},
	"tumannyi_log": {
		"plyos": [BAY,Vector2(-7,-.55),Vector2(-22,-7.5),Vector2(-36,-10.1),
			Vector2(-95,-10.5),Vector2(-118,-12),Vector2(-158,-24)],
		"bereg": SOUTH + [Vector2(.35,162)],
		"kamyshi": [BAY,Vector2(.35,-18),Vector2(.35,-72),Vector2(3,-89),
			Vector2(18,-99),Vector2(85,-110),Vector2(123,-132)],
		"olkhovka": [BAY,Vector2(-12,5.45),Vector2(-23,8.3),Vector2(-34,13.75),
			Vector2(-94,14.35),Vector2(-112,17.4),Vector2(-143,39)],
	},
	"bereg": {
		"tumannyi_log": NORTH + [Vector2(-3,-152)],
		"brod": KUNIS_WEST + [Vector2(-175,138)],
		"sad": KUNIS_WEST + [Vector2(-135,142)],
		"kosa": KUNIS_WEST + [Vector2(-128,148)],
	},
}
const DOCKS := {
	"yar": [BAY, Vector2(.35,8.8), Vector2(3.3,12), Vector2(13,14.3), Vector2(38,18.35), Vector2(66,19.15), Vector2(77,19.24)],
	"plyos": [BAY, Vector2(-12,5.4), Vector2(-23,9.2), Vector2(-44,11.9),
		Vector2(-77,12.25), Vector2(-87,15.8), Vector2(-95,17.7)],
	"bereg": [BAY, Vector2(.35,16), Vector2(-4,22.5), Vector2(-13,25.5),
		Vector2(-24,25.5), Vector2(-31,22.6), Vector2(-36,18.1)],
}


static func align(from: String, to: String, controls: PackedVector2Array) -> PackedVector2Array:
	var a := from.trim_suffix("_station")
	var b := to.trim_suffix("_station")
	if from == "brewery_yar":
		# Truck faces south at the dispatch bay, in front of the steps.
		var loading := _local("yar", [BAY, Vector2(.35,-18),Vector2(.5,-28),
			Vector2(4.6,-35.6),Vector2(14,-37.15),Vector2(88,-37.15),Vector2(97,-39.6),
			Vector2(103,-49),Vector2(109,-80),Vector2(118,-102),Vector2(124,-110)])
		loading.reverse()
		return loading
	if from == "brewery_plyos":
		var lane := _local("plyos", DOCKS.plyos + [Vector2(-102,21),
			Vector2(-104,31),Vector2(-104,99),Vector2(-104,113.417),
			Vector2(-112.54,114.94),Vector2(-132,113)])
		lane.reverse()
		return lane
	if from == "liquor_shop":
		return _local("bereg", [Vector2(35,23),Vector2(29,26.4),Vector2(21,27.25),
			Vector2(9,27),Vector2(2.5,23.6),Vector2(.35,16),BAY])
	if a == "torfyanoe" and b == "olkhovka":
		# A village-to-village service clips the south side of the Log.
		var bypass := _local("tumannyi_log", [Vector2(147,116),Vector2(63,124),Vector2(-75,134)])
		return PackedVector2Array([controls[0],controls[1]]) + bypass + PackedVector2Array([controls[-1]])
	if from.is_empty() and to.is_empty():
		if controls[0].is_equal_approx(Atlas.world(Atlas.SETTLEMENTS.plyos)):
			return _local("plyos",PLYOS_NORTH + [Vector2(5,-97),Vector2(44,-117)]) + controls.slice(1)
		if controls[0].is_equal_approx(Night.road()[0]):
			return _local("bereg", [Vector2(.35,27),Vector2(.35,37),Vector2(3.25,44.5),
				Vector2(12,48),Vector2(66,48)]) + controls.slice(2)
		return controls
	var result := controls
	if _drives.has(a) and _drives[a].has(b):
		result = _local(a, _drives[a][b]) + result.slice(1)
	if _drives.has(b) and _drives[b].has(a):
		var arrival := _local(b, _drives[b][a])
		arrival.reverse()
		result = result.slice(0,result.size()-1) + arrival
	return result


static func _local(town: String, points: Array) -> PackedVector2Array:
	var center := Atlas.world(Atlas.SETTLEMENTS[town])
	var world := PackedVector2Array()
	for offset: Vector2 in points:
		world.append(center + offset)
	return world
