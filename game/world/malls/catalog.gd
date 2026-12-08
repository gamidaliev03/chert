extends RefCounted

const Terrain := preload("res://world/region_terrain.gd")
const Building := preload("res://world/malls/mall.gd")
const WIDTH := 34.0
const DEPTH := 27.0
const UPPER := 4.10
const BRAND := "ПУЗЫРЧАТЫЙ КОНЬ"

const TOWNS := {
	"brod": {"name": "Конный двор", "address": "Солнечный Брод, Садовая, 47", "center": Vector2(54, 96),
		"street": Vector2(27.5, 97.0), "yaw": -PI * 0.5, "skin": "brick", "walls": Color("#a27767"),
		"accent": Color("#672d38"), "roof": Color("#414c50")},
	"yar": {"name": "Ярмарочный ряд", "address": "Рыжий Яр, Торговая, 9", "center": Vector2(81, 0),
		"street": Vector2(81, 18.1), "yaw": 0.0, "skin": "market", "walls": Color("#ada582"),
		"accent": Color("#315d55"), "roof": Color("#557361")},
	"plyos": {"name": "Пассаж на перевале", "address": "Снежный Плёс, Верхняя, 18", "center": Vector2(-108, 0),
		"street": Vector2(-108, 18.01), "yaw": 0.0, "skin": "pass", "walls": Color("#c0b4a2"),
		"accent": Color("#38536a"), "roof": Color("#525b66")},
	"bereg": {"name": "Морская галерея", "address": "Кунис, Набережная, 26", "center": Vector2(-45, -3),
		"street": Vector2(-45, 17.74), "yaw": 0.0, "skin": "glass", "walls": Color("#92a6a7"),
		"accent": Color("#376c76"), "roof": Color("#627b7e")},
}

const POINTS := {
	"": Vector3(0, 0, 15.25),
	"_food": Vector3(-8.18, 0, 4.3),
	"_wear": Vector3(-10.85, UPPER, 6.2),
	"_homeware": Vector3(-10.85, UPPER, -4.2),
	"_electronics": Vector3(10.85, UPPER, -7.45),
	"_cash": Vector3(-5.84, 0, 9.35),
	"_crew": Vector3(-0.84, 0, -10.10),
	"_dispatch": Vector3(12.8, 0, -10.30),
}

var _plots := {}
var _by_cell := {}
var _paint := ShaderMaterial.new()


func _init() -> void:
	_paint.shader = preload("res://world/brod/frontage.gdshader")
	_paint.set_shader_parameter("paint", preload("res://world/brod/facades.webp"))


func install(regions) -> void:
	_plots.clear()
	_by_cell.clear()
	for town: String in TOWNS:
		var design: Dictionary = TOWNS[town]
		var base: Vector2 = regions._towns[town]
		var center: Vector2 = base + design.center
		var street: Vector2 = base + design.street
		var yaw: float = design.yaw
		var basis := Basis(Vector3.UP, yaw)
		var high := -INF
		var low := INF
		for x in [-WIDTH * .5, -WIDTH * .25, 0.0, WIDTH * .25, WIDTH * .5]:
			for z in [-DEPTH * .5, -DEPTH * .25, 0.0, DEPTH * .25, DEPTH * .5]:
				var p := center + Vector2(x, z).rotated(-yaw)
				var floor_height: float = regions.height_at(p.x, p.y)
				high = maxf(high, floor_height)
				low = minf(low, floor_height)
		var origin := Vector3(center.x, high + .17, center.y)
		var approach := Vector3(street.x, regions.height_at(street.x, street.y) + .085, street.y)
		var plot := {"town":town, "origin":origin, "basis":basis, "low":low, "approach":approach, "design":design}
		_plots[town] = plot
		_by_cell.get_or_add(Terrain.cell(center), []).append(town)
		var key := "mall_" + town
		for suffix: String in POINTS:
			regions._sites[key + suffix] = origin + basis * Vector3(POINTS[suffix])
		regions._markers[town].append({"kind": key, "name": "ТРЦ «%s»" % design.name, "at": regions._sites[key]})
		var size := Vector2(DEPTH, WIDTH) if absf(sin(yaw)) > .5 else Vector2(WIDTH, DEPTH)
		regions._stamp("mall_lot", center, {"size": size})
		# Reserve only trees and random undergrowth around the new structure. Building plots keep their addresses.
		for dx: float in [-.42, 0., .42]:
			for dz: float in [-.42, 0., .42]:
				if dx != 0.0 or dz != 0.0:
					regions._stamp("mall_margin", center + Vector2(size.x * dx, size.y * dz), {})
		if town == "brod":
			regions._link("", "", PackedVector2Array([Vector2(14.15, 130.85), Vector2(21.35, 131.2), street]), 2.5, "pavement")


func build_cell(regions, where: Vector2i, cell: Node3D) -> void:
	for town: String in _by_cell.get(where, []):
		var mall := Building.new()
		mall.name = "Mall_" + town
		cell.add_child(mall)
		mall.configure(regions, _plots[town], _paint)


func plot(town: String) -> Dictionary:
	return _plots.get(town, {})


func shelters(at: Vector3) -> bool:
	for place: Dictionary in _plots.values():
		var offset := at - Vector3(place.origin)
		if absf(offset.x) > WIDTH * .5 or absf(offset.z) > WIDTH * .5:
			continue
		var local := Basis(place.basis).inverse() * offset
		if absf(local.x) <= WIDTH * .5 and absf(local.z) <= DEPTH * .5 and local.y >= -.12 and local.y < 7.99:
			return true
	return false


func set_weather(season: int, wetness: float) -> void:
	_paint.set_shader_parameter("season", season)
	_paint.set_shader_parameter("wet", wetness)


func set_hour(hour: float) -> void:
	var sun := sin((hour - 6.0) * TAU / 24.0)
	_paint.set_shader_parameter("night", 1.0 - smoothstep(-.12, .25, sun))
