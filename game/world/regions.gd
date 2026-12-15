extends Node3D

const Atlas := preload("res://world/region_atlas.gd")
const Population := preload("res://sim/population.gd")
const Transport := preload("res://sim/transport.gd")
const Finishes := preload("res://world/brod/finishes.gd")
const Terrain := preload("res://world/region_terrain.gd")
const LocalRiver := preload("res://world/riverback.gd")
const Dress := preload("res://world/region_props.gd")
const RegionalHome := preload("res://world/region_home_instances.gd")
const Lipki := preload("res://world/lipki.gd")
const Distant := preload("res://world/distant_terrain.gd")
const KunisNight := preload("res://world/kunis_night.gd")

const START := Atlas.BROD_WORLD
const BROD_FOREST_EDGE := [
	Vector2(-21, 251), Vector2(-30, 264), Vector2(-13, 279), Vector2(-34, 289),
	Vector2(-53, 301), Vector2(-42, 311), Vector2(-22, 320), Vector2(-61, 322),
	Vector2(-34, 341), Vector2(-16, 357), Vector2(-14, 307), Vector2(-7, 375),
	Vector2(39, 318), Vector2(47, 337), Vector2(72, 319), Vector2(78, 353),
	Vector2(91, 332), Vector2(121, 315), Vector2(103, 371), Vector2(73, 395),
	# Two windbreaks between the east end of Sadovaya and the open pasture.
	Vector2(71.58, 211.71), Vector2(75.89, 215.37), Vector2(72, 218), Vector2(77, 226),
	Vector2(102, 238), Vector2(108, 233), Vector2(116, 239), Vector2(121, 243),
]
const FIRST_ROUTE := ["brod_pasture", "brod_market", "brod_night"]
const RAIL_FROM := "brod_rail_station"
const RAIL_TO := "zavodskoe_rail_station"
const HOME_APPROACH := 10.5
const HOME_RELEASE := 14.0
const REGIONAL_RING := ["brod", "yar", "plyos", "tumannyi_log", "bereg", "brod"]
const FOREST_SITES := {
	"galya": ["yar", Vector2(-103, 80)],
	"egor": ["vyselki", Vector2(125, -74)],
	"mara": ["berezovka", Vector2(118, 161)],
	"lesnik": ["krutoy_log", Vector2(83, -118)],
	"innokentiy": ["plotina", Vector2(-146, -118)],
	"varya": ["podnozhye", Vector2(-107, 169)],
	"agnat": ["torfyanoe", Vector2(-138, 155)],
	"shed": ["olkhovka", Vector2(122, -161)],
}

var estates := preload("res://world/estate/sites.gd").new()
var _population: Population
var _trade_pavilions := preload("res://world/trade_pavilions.gd").new()
var _city_employers := preload("res://world/city_employers.gd").new()
var quarters := preload("res://world/towns/quarters.gd").new()
var malls := preload("res://world/malls/catalog.gd").new()
var quay:=preload("res://world/industrial_quay.gd").new()
var _brod_blocks := preload("res://world/brod_blocks.gd").new()
var _terrain := Terrain.new()
var _road_finish := Finishes.surface(Color.WHITE,Finishes.ROAD_NETWORK)
var _fair := preload("res://world/brod/festival.gd").new()
var _park := preload("res://world/brod/scooter_park.gd").new()
var _market := preload("res://world/brod/market.gd").new()
var _harbor := preload("res://world/brod/harbor.gd").new()
var _dress := Dress.new()
var _lipki := Lipki.new()
var _distant: Distant
var _cells := {}
var _pending: Array[Vector2i] = []
var _focus := Vector2i(10000, 10000)
var _view_heading := Vector2.ZERO
var _view_from := Vector2.INF
var _detail_pending: Array[Vector2i] = []
var _detail_at := {}
var _seed := -1
var _towns := {}
var _stops := {}
var _markers := {}
var _sites := {}
var _homes := {}
var _doors_by_block := {}
var _ordinary_home_cells := {}
var _ordinary_addresses_by_cell := {}
var _ordinary_parcels_by_cell := {}
var _promoted_home := ""
var _home_checked_at := Vector3.INF
var _roads := {}
var _objects := {}
var _segments := {}
# Only immutable geometry and its matching collision shape can survive a trip.
# Terrain and game actors remain owned by their normal 5 × 5 grid.
const ROAD_LIMIT := 36
const ROAD_TRIANGLES := 23500
var _road_cache := {}
var _road_lru: Array[Vector2i] = []
var _road_triangles := 0
var _road_hits := 0
var _hour_sample := -1
var _strip_vertices := {}
var _cottage_lanes := {}
var _lengths := {}
var _main_road_spurs: Array[PackedVector2Array] = []

func _ready() -> void:
	add_to_group("regional_landscape")
	if _population == null:
		configure(Population.new({}))
	follow(Vector3(0, 0, 205), true)


func configure(population: Population) -> void:
	_population = population
	if _seed == population.seed and not _towns.is_empty():
		return
	_seed = population.seed
	_clear_maps()
	var local_parks: Array[Vector2] = [START]
	for record in population.records.values():
		var base := Atlas.world(Atlas.SETTLEMENTS[record.id])
		_towns[record.id] = base
		local_parks.append(base)
	if _terrain.get_parent() == null:
		add_child(_terrain)
	if _harbor.get_parent() == null:
		add_child(_harbor)
	_terrain.configure(local_parks, _seed)
	_build_atlas()
	for id in _homes:
		var door: Vector3 = _homes[id]
		var block := Vector2i(floori(door.x / 16.0), floori(door.z / 16.0))
		var doors: Array = _doors_by_block.get_or_add(block, [])
		doors.append(id)
	_design_routes()
	quay.install(self)
	_lipki.install(self, _towns.lipki)
	_brod_blocks.install(self)
	_city_employers.install(self)
	_trade_pavilions.install(self)
	estates.install(self)
	malls.install(self)
	quarters.install(self)
	for index in BROD_FOREST_EDGE.size():
		_stamp("brod_edge_tree", BROD_FOREST_EDGE[index], {"index": index})
	if DisplayServer.get_name() != "headless":
		if not is_instance_valid(_distant):
			_distant = Distant.new()
			add_child(_distant)
		_distant.configure(height_at, _terrain._color, _seed, _terrain.raw_height)
	_focus = Vector2i(10000, 10000)


func follow(position: Vector3, immediate := false) -> void:
	if _population == null:
		return
	var at := Vector2(position.x, position.z)
	if at.x < Terrain.LEFT - 750.0 or at.x > Terrain.RIGHT + 750.0 or at.y < Terrain.TOP - 750.0 or at.y > Terrain.BOTTOM + 750.0:
		return
	var tile := Terrain.cell(at)
	var switched := _focus != tile
	if is_instance_valid(_distant):
		_distant.follow(position)
	if _focus != tile:
		_focus = tile
		_pending.clear()
		for loaded in _cells.keys():
			if maxi(absi(loaded.x - tile.x), absi(loaded.y - tile.y)) > 2:
				_cells[loaded].queue_free()
				_cells.erase(loaded)
				_detail_at.erase(loaded)
		for ring in range(3):
			for row in range(-ring, ring + 1):
				for col in range(-ring, ring + 1):
					if maxi(absi(row), absi(col)) != ring:
						continue
					var next := tile + Vector2i(col, row)
					if not _cells.has(next):
						_pending.append(next)
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var heading := Vector2.ZERO
	if camera != null:
		var forward := -camera.global_basis.z
		heading = Vector2(forward.x, forward.z)
		if heading.length() > .35:
			heading = heading.normalized()
		else:
			heading = Vector2.ZERO
	if immediate or switched or _view_from.distance_squared_to(at) >= 256.0 or _view_heading.distance_squared_to(heading) >= .022:
		_view_from = at
		_view_heading = heading
		_detail_pending.clear()
		for loaded: Vector2i in _cells:
			if not _detail_at.has(loaded) and _needs_detail(loaded):
				_detail_pending.append(loaded)
			# Once built, retain static detail until its ground cell leaves
			# the five-by-five grid. A glance behind shouldn't rebuild the
			# same buildings, trees, window lights and collision shapes.
	if immediate:
		var center_ring: Array[Vector2i] = []
		for next in _pending:
			if maxi(absi(next.x - tile.x), absi(next.y - tile.y)) <= 1:
				center_ring.append(next)
		for next in center_ring:
			_pending.erase(next)
			_build_cell(next)
	_update_ordinary_home(position, tile, immediate)
	set_process(not _pending.is_empty() or not _detail_pending.is_empty())


func _process(_delta: float) -> void:
	if not _detail_pending.is_empty():
		var next := _detail_pending.pop_front() as Vector2i
		if _cells.has(next) and not _detail_at.has(next) and _needs_detail(next):
			_build_detail(next, _cells[next])
	elif not _pending.is_empty():
		_build_cell(_pending.pop_front())
	else:
		set_process(false)


func _needs_detail(tile: Vector2i) -> bool:
	# Ground stays on all sides. The near nine cells also keep every solid on fast turns.
	if maxi(absi(tile.x - _focus.x), absi(tile.y - _focus.y)) <= 1 or _view_heading == Vector2.ZERO:
		return true
	var relative := Terrain.world_center(tile) - _view_from
	var extent := Terrain.CELL_SIZE * .7072
	# Include any cell intersecting a wide view cone.
	var side := absf(relative.cross(_view_heading))
	var depth := relative.dot(_view_heading)
	return depth > -extent and side < maxf(0.0, depth) * 1.75 + extent


func warming() -> bool:
	return not _pending.is_empty() or not _detail_pending.is_empty()


func set_weather(season: int, wetness: Variant) -> void:
	var wet := float(wetness)
	_terrain.set_weather(season, wet)
	_road_finish.set_shader_parameter("rain",wet)
	_road_finish.set_shader_parameter("snow",float(season==2))
	_harbor.set_weather(season,wet)
	_market.set_weather(season,wet)
	_park.set_weather(season,wet)
	_fair.set_weather(season,wet)
	quay.set_weather(season,wet)
	if _brod_blocks.has_method("set_weather"):
		_brod_blocks.call("set_weather", season, wet)
	if is_instance_valid(_distant):
		_distant.set_season(season)
	_dress.set_weather(season, wet)
	malls.set_weather(season, wet)
	quarters.set_weather(season, wet)


func water_air(air:Vector3) -> void:
	_terrain._water.set_shader_parameter("air_mass",air)


func set_hour(hour: float) -> void:
	_terrain.set_hour(hour)
	var sample:=floori(hour*480.)
	if _hour_sample==sample:
		return
	_hour_sample=sample
	_dress.set_hour(hour)
	_road_finish.set_shader_parameter("night",1.-Finishes.daylight(hour))
	_harbor.set_hour(hour)
	_market.set_hour(hour)
	_park.set_hour(hour)
	_fair.set_hour(hour)
	_brod_blocks.set_hour(hour)
	quay.set_hour(hour)
	malls.set_hour(hour)
	quarters.set_hour(hour)
	if is_instance_valid(_distant):
		_distant.set_hour(hour)


func banquet_point(id: String) -> Vector3:
	return _harbor.point(id)


func banquet_stage(setup: bool, ending := "") -> void:
	_harbor.stage(setup,ending)


func stop(id: String) -> Vector3:
	return _stops.get(id, Vector3.INF)


func nearest_stop(at: Vector3, radius: float = 5.0) -> String:
	var near := ""
	var best := radius * radius
	for id in _stops:
		var distance := at.distance_squared_to(_stops[id])
		if distance <= best:
			best = distance
			near = id
	return near


func point(settlement: String, marker := "landmark") -> Vector3:
	if not _markers.has(settlement):
		return Vector3.INF
	for entry in _markers[settlement]:
		if entry.kind == marker:
			return entry.at
	return Vector3.INF


func site(id: String) -> Vector3:
	return _sites.get(id, Vector3.INF)


func settlement_at(at: Vector3) -> String:
	var nearest := ""
	var limit := 285.0 * 285.0
	var p := Vector2(at.x, at.z)
	for id: String in _towns:
		var distance := p.distance_squared_to(Vector2(_towns[id]))
		if distance < limit:
			nearest = id
			limit = distance
	return nearest


func lipki_garden_spot(name: StringName) -> Vector3:
	return _lipki.spot(name)


func meeting_sites(settlement: String) -> Array:
	return _markers.get(settlement, []).duplicate(true)


func home(id: String) -> Vector3:
	return _homes.get(id, Vector3.INF)


func home_at(at: Vector3, radius: float = 1.9) -> String:
	var reach := absf(radius)
	var candidates: Array = []
	if reach > 16.0:
		candidates = _homes.keys()
	else:
		for z in range(floori((at.z - reach) / 16.0), floori((at.z + reach) / 16.0) + 1):
			for x in range(floori((at.x - reach) / 16.0), floori((at.x + reach) / 16.0) + 1):
				var key := Vector2i(x, z)
				if _doors_by_block.has(key):
					candidates.append_array(_doors_by_block[key])
	var found := ""
	var best := radius * radius
	for id in candidates:
		var distance := at.distance_squared_to(_homes[id])
		if distance <= best:
			best = distance
			found = id
	return found


func route(from: String, to: String) -> PackedVector3Array:
	var id := from + "/" + to
	if _roads.has(id):
		return _roads[id]
	var opposite := to + "/" + from
	if _roads.has(opposite):
		var backwards: PackedVector3Array = _roads[opposite].duplicate()
		backwards.reverse()
		return backwards
	return PackedVector3Array()


func rail_route(from: String, to: String) -> PackedVector3Array:
	if (from == RAIL_FROM and to == RAIL_TO) or (from == RAIL_TO and to == RAIL_FROM):
		return route(from, to)
	return PackedVector3Array()


func delivery_route(brewery: String) -> PackedVector3Array:
	var stops := PackedStringArray()
	match brewery:
		"brewery_west":
			stops = PackedStringArray(["brewery_west", "plotina_station", "yar_station",
				"plyos_station", "tumannyi_log_station", "bereg_station", "liquor_shop"])
		"brewery_east":
			stops = PackedStringArray(["brewery_east", "torfyanoe_station", "olkhovka_station",
				"tumannyi_log_station", "bereg_station", "liquor_shop"])
		"brewery_brod":
			stops = PackedStringArray([brewery, "zavodskoe_station", "brod_station", "bereg_station", "liquor_shop"])
		"brewery_plyos":
			stops = PackedStringArray([brewery, "plyos_station", "tumannyi_log_station", "bereg_station", "liquor_shop"])
		"brewery_yar":
			stops = PackedStringArray([brewery, "yar_station", "plyos_station", "tumannyi_log_station", "bereg_station", "liquor_shop"])
	var complete := PackedVector3Array()
	for leg in range(maxi(0, stops.size() - 1)):
		complete.append_array(route(stops[leg], stops[leg + 1]))
	return complete


func map_data() -> Dictionary:
	var layout := Atlas.portrait()
	var places := []
	for id in _towns:
		var record: Dictionary = _population.records[id]
		places.append({"id": id, "name": record.name, "uv": Atlas.SETTLEMENTS[id], "city": record.city})
	var stations := []
	for id in _stops:
		stations.append({"id": id, "uv": Atlas.normalized(_xz(_stops[id])), "pier": id.ends_with("_pier")})
	var road_lines := _main_road_spurs.duplicate()
	var rail_lines := []
	for id in _roads:
		if id.contains("advokatura") or id.contains("brewery") or id.contains("liquor_shop"):
			continue
		var route_points: PackedVector3Array = _roads[id]
		var simplified := PackedVector2Array()
		for i in range(0, route_points.size(), 4):
			simplified.append(Atlas.normalized(_xz(route_points[i])))
		simplified.append(Atlas.normalized(_xz(route_points[-1])))
		if id.contains("_rail_station"):
			rail_lines.append(simplified)
		else:
			road_lines.append(simplified)
	layout["rail"] = rail_lines
	layout["settlements"] = places
	layout["stops"] = stations
	layout["roads"] = road_lines
	return layout


# The pause map and the rotating street radar use the very same world geometry.
const MAP_HALVES := {
	"trade_lot":Vector2(4.12,3.32), "industrial_lot":Vector2(7.5,4.71),
	"brewery":Vector2(8.8,5.6), "venue":Vector2(4.625,3.84),
	"platform":Vector2(1.23,7.78), "lavatory":Vector2(1.91,1.37),
	"home":Vector2(3.7,4.5), "ordinary_home_lot":Vector2(3.7,4.5)
}
const SADOVAYA_PATHS := [
	[Vector2(9.2,-12.5),Vector2(9.2,230.5),10.1],
	[Vector2(15.4,63.8),Vector2(36.2,63.8),3.7],
	[Vector2(16.,192.85),Vector2(45.36,192.85),3.22],
	[Vector2(50.75,208),Vector2(50.75,239),3.8],
	[Vector2(45.,165.),Vector2(75.,165.),1.2],
	[Vector2(75.,165.),Vector2(75.,210.),1.2],
	[Vector2(75.,210.),Vector2(45.,210.),1.2],
	[Vector2(45.,210.),Vector2(45.,165.),1.2],
]


func brod_streets(area: Rect2) -> Array:
	return radar_geometry(area.grow(12.))


func radar_geometry(area: Rect2) -> Array:
	var paths: Array = _brod_blocks.map_geometry(area)
	var first := Terrain.cell(area.position)
	var last := Terrain.cell(area.end)
	for z in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var tile := Vector2i(x, z)
			for record: Array in _segments.get(tile, []):
				if not Rect2(record[0],record[1]-record[0]).abs().grow(5.).intersects(area):
					continue
				paths.append({"kind":record[5],"start":record[0],"end":record[1],"width":record[4]})
			for lane: PackedVector2Array in _cottage_lanes.get(tile, []):
				var a := lane[0].lerp(lane[3],.5)
				var b := lane[1].lerp(lane[2],.5)
				if area.has_point(a) or area.has_point(b):
					paths.append({"kind":"trail","start":a,"end":b,"width":lane[0].distance_to(lane[3])})
			for item: Dictionary in _objects.get(tile, []):
				var half: Vector2 = MAP_HALVES.get(item.kind,Vector2.ZERO)
				if item.kind == "mall_lot":
					half = Vector2(item.data.size)*.5
				if half == Vector2.ZERO:
					continue
				var at := _xz(item.at)
				if Rect2(at-half,half*2.).intersects(area):
					paths.append({"kind":"building","start":at-half,"end":at+half})
	for track: Array in SADOVAYA_PATHS:
		if Rect2(track[0],track[1]-track[0]).abs().grow(track[2]*.5).intersects(area):
			paths.append({"kind":"road","start":track[0],"end":track[1],"width":track[2]})
	if area.intersects(Rect2(-381,-95,762,90)):
		for x in range(-380,380,8):
			var a := Vector2(x,(LocalRiver.near_bank(x)+LocalRiver.far_bank(x))*.5)
			var b := Vector2(x+8,(LocalRiver.near_bank(x+8)+LocalRiver.far_bank(x+8))*.5)
			var width := LocalRiver.near_bank(x+4)-LocalRiver.far_bank(x+4)
			if Rect2(a,b-a).abs().grow(width*.5).intersects(area):
				paths.append({"kind":"water","start":a,"end":b,"width":width})
	for line in [Atlas.CENTRAL_RIVER,Atlas.WEST_GORGE]:
		var widths := Vector2(48.,164.) if line == Atlas.CENTRAL_RIVER else Vector2(36.,88.)
		for i in range(line.size()-1):
			var a := Atlas.world(line[i])
			var b := Atlas.world(line[i+1])
			if Rect2(a,b-a).abs().grow(85).intersects(area):
				var span := lerpf(widths.x,widths.y,(i+.5)/(line.size()-1))
				paths.append({"kind":"water","start":a,"end":b,"width":span})
	paths.append_array(quay.map_geometry(area))
	paths.append_array(quarters.map_geometry(area))
	return paths


func areas() -> Dictionary:
	return _terrain.areas()


func lengths() -> Dictionary:
	return _lengths.duplicate()


func height_at(x: float, z: float) -> float:
	return _terrain.footing(x, z)


func _clear_maps() -> void:
	for node in _cells.values():
		remove_child(node)
		node.queue_free()
	_cells.clear()
	_detail_at.clear()
	_detail_pending.clear()
	_view_from = Vector2.INF
	_towns.clear()
	_stops.clear()
	_markers.clear()
	_sites.clear()
	_homes.clear()
	_doors_by_block.clear()
	_ordinary_home_cells.clear()
	_ordinary_addresses_by_cell.clear()
	_ordinary_parcels_by_cell.clear()
	_promoted_home = ""
	_home_checked_at = Vector3.INF
	_roads.clear()
	_objects.clear()
	_segments.clear()
	_road_cache.clear()
	_road_lru.clear()
	_road_triangles = 0
	_road_hits = 0
	_hour_sample = -1
	_strip_vertices.clear()
	_cottage_lanes.clear()
	_lengths.clear()
	_main_road_spurs.clear()


func _build_atlas() -> void:
	for id in _towns:
		var record: Dictionary = _population.records[id]
		var base: Vector2 = _towns[id]
		var stop_at := Vector2(1.33, 35.0) if id == "brod" else base + Vector2(4.6, 4.9)
		_stops[id + "_station"] = _surface_point(stop_at)
		var wc := Vector2(-1.8,27.4) if id == "brod" else base + Vector2(-8.7,13.5)
		_sites["wc_"+str(id)] = _surface_point(wc + Vector2(.72,1.93))
		_stamp("lavatory",wc,{"town":id})
		if id != "brod":
			_stamp("stop", stop_at, {"name": record.name})
		var first := base + Vector2(-14.8, -13.8)
		var second := base + Vector2(15.1, -12.3)
		if id == "brod":
			first = Vector2(-0.9, 62.3)
			second = Vector2(1.84, 34.8)
		_markers[id] = [
			{"kind": "landmark", "name": record.landmark, "at": _surface_point(first)},
			{"kind": "neighbors", "name": "Лавочка у магазина", "at": _surface_point(second)},
		]
		if id != "brod":
			_stamp("landmark", first, {"name": record.landmark, "id": id, "city": record.city})
			_stamp("yard", second, {"name": "Лавочка у магазина", "id": id})
		_residential_parcels(id, record, base)
	_stops["brod_sadovaya"] = Vector3(15.22, 0.0, 164.16)
	_stops["brod_market"] = Vector3(15.91, 0.0, 61.04)
	var coast_pier := Atlas.world(Atlas.BROD_PIER)
	var island_pier := Atlas.world(Atlas.ISLAND_PIER)
	_stops["brod_pier"] = _surface_point(coast_pier)
	_stops["advokatura_pier"] = _surface_point(island_pier)
	_stamp("terminal", coast_pier, {"name": "Южная набережная"})
	_stamp("terminal", island_pier, {"name": "Остров адвокатуры"})
	var island_office := Terrain.ISLAND + Vector2(-39.0, 18.0)
	_stage_site("island_office", island_office, "АДВОКАТУРА")
	_link("", "", PackedVector2Array([island_pier, island_pier + Vector2(32, -4), island_office + Vector2(-33, -2), island_office]), 2.4, "trail")
	_atlas_landmarks()
	# A built-in kiosk occupies the corner. Its interaction stays on the walk,
	# with no solid roadside notice obstructing the ambulance entrance.
	_sites["pawnshop"] = _surface_point(Vector2(-1.7,145.2))
	_stage_site("greenhouse", _towns["sad"] + Vector2(-25.0, 13.0), "ТЕПЛИЦЫ ЖЕНИ")
	for id in Terrain.BREWERIES:
		var industry: Array = Terrain.BREWERIES[id]
		_brewery(id, _towns[industry[0]] + industry[1], industry[2])
	_stage_site("hotel", _towns["bereg"] + Vector2(22.0, -23.0), "ГОСТИНИЦА У МОРЯ")
	_stage_site("garage", _towns["olkhovka"] + Vector2(-15.2, 19.3), "ГАРАЖ ПЕТРОВИЧА")
	_stage_site("record_store", _towns["bereg"] + Vector2(17.8, 23.9), "ЗВУК И СВЕТ")
	_stage_site("club_bereg", _towns["bereg"] + Vector2(-21.5, 21.1), "КЛУБ У НАБЕРЕЖНОЙ")
	_stage_site("kunis_hall", _towns["bereg"] + Vector2(-34.0, -26.0), "МЭРИЯ КУНИСА")
	_stage_site("liquor_shop", _towns["bereg"] + Vector2(35.0, 23.0), "АЛКОМАРКЕТ")
	_sites["apartment"] = Vector3(-8.15, 0, 207.45)
	_sites["brod_market"] = _surface_point(Vector2(25.25, 63.7))
	_sites["brod_night"] = Vector3(-11.0, 0, 79.70)
	_sites["brod_pasture"] = _surface_point(Vector2(53.20, 256.8))
	_stamp("pasture", Vector2(53.9, 269.3), {"name": "ПАСТБИЩЕ"})
	_stamp("stop", Vector2(38.2, 253.6), {"name": "Пастбище"})
	_stamp("market_yard", Vector2(25.8, 59.8), {"name": "РЫНОК"})
	_sites["taxi_stand"] = _surface_point(Vector2(16.07, 63.54))
	_sites["food_court"] = _surface_point(Vector2(30.11, 63.38))
	_sites["fairground"] = _surface_point(Vector2(44.50, 242.32))
	_sites["store"] = _surface_point(Vector2(-9.26, 59.68))
	_sites["brod_shop_crossing"] = _surface_point(Vector2(-4.9, 60.20))
	_sites["brod_shop_crossing_east"] = _surface_point(Vector2(16.3, 60.20))
	_sites["brod_mall_exit"] = _surface_point(Vector2(19.4, 64.65))
	var local_bank := LocalRiver.near_bank(25.0)
	_sites["river_camp"] = Vector3(25.84, -0.09, local_bank + 0.23)
	_stage_site("precinct", Vector2(25.4, 96.2), "ПОЛИЦЕЙСКИЙ УЧАСТОК")
	_stage_site("casino", Vector2(25.4, 117.5), "ЗОЛОТАЯ РЫБКА")
	for key in FOREST_SITES:
		var one: Array = FOREST_SITES[key]
		var base: Vector2 = _towns[one[0]]
		var location: Vector2 = base + one[1]
		var label := "Сарай за гаражами"
		if _population.people.has(key):
			label = _population.people[key].address
			_homes[_population.people[key].home_id] = _surface_point(location + Vector2(0.0, 3.05))
		_sites["forest_" + key] = _surface_point(location + Vector2(0.0, 3.05))
		_stamp("shelter", location, {"name": label, "id": key})
		_link("", "", PackedVector2Array([base + Vector2(3.1, 3.7), base.lerp(location, 0.53) + Vector2(-7, 8), location + Vector2(0, 3.4)]), 1.18, "trail")


func _atlas_landmarks() -> void:
	for id in Atlas.LANDMARKS:
		var feature: Dictionary = Atlas.LANDMARKS[id]
		var at := Atlas.world(feature.uv)
		_sites[id] = _surface_point(at)
		match str(feature.kind):
			"plaza":
				_sites[id] = _surface_point(at + Vector2(0.0, 5.0))
				_stamp("plaza", at, {"name": feature.name})
			"bridge":
				var bank := Vector2(147.0, 0.0)
				_sites[id] = _road_point(at, "road")
				_stamp("bridge", at, {"name": feature.name, "span": 135.0})
				_link("", "", PackedVector2Array([at - bank, at, at + bank]), 7.8, "road")
			"ridge":
				_stamp("pass", at, {"name": feature.name})
				var plyos: Vector2 = _towns["plyos"]
				var gorki: Vector2 = _towns["gorki"]
				_link("", "", PackedVector2Array([plyos, plyos.lerp(at, 0.52) + Vector2(-69, 43), at, at.lerp(gorki, 0.49) + Vector2(18, 41), gorki]), 5.4, "road")
			"orchard":
				_stamp("orchard", at + Vector2(32, 31), {"name": feature.name})
			"pier":
				_stamp("promenade", at, {"name": feature.name})
			"yard":
				_stamp("yard", at, {"id": "tumannyi_log", "name": feature.name})
			"gorge":
				_stamp("notice", at + Vector2(38, 0), {"name": feature.name})


func _residential_parcels(town: String, record: Dictionary, base: Vector2) -> void:
	var addresses: Array = record.addresses
	var frontages := {}
	for index in addresses.size():
		var id: String = addresses[index]
		var lane := floori(float(index) / 14.0)
		var bay := floori(float(index % 14) / 2.0)
		var left := -1.0 if index % 2 == 0 else 1.0
		var x := left * (15.0 + 12.2 * bay)
		var z := 35.0 + lane * 16.0 if lane % 2 == 0 else -32.0 - lane * 14.1
		var center := base + Vector2(x, z)
		if town == "brod":
			center += Vector2(234.0, 154.0)
			var frontage := center.y + 6.38
			var span: Vector2 = frontages.get(frontage, Vector2(INF, -INF))
			frontages[frontage] = Vector2(minf(span.x, center.x), maxf(span.y, center.x))
		var height := _terrain.footing(center.x, center.y)
		var entry := center + Vector2(0, 4.38)
		_homes[id] = Vector3(entry.x, _terrain.footing(entry.x, entry.y), entry.y)
		var address: Dictionary = _population.homes[id]
		var parcel := {"id": id, "height": height, "address": address, "index": index}
		if RegionalHome.includes_household(id, address.get("residents", [])):
			_stamp("home", center, parcel)
		else:
			var home_cell := Terrain.cell(center)
			_ordinary_home_cells[id] = home_cell
			var near: Array = _ordinary_addresses_by_cell.get_or_add(Terrain.cell(entry), [])
			near.append(id)
			var ordinary: Array = _ordinary_parcels_by_cell.get_or_add(home_cell, [])
			ordinary.append({"at": Vector3(center.x, height, center.y), "data": parcel})
			# Retain the parcels in the scenery exclusion table for trees and field rows.
			_stamp("ordinary_home_lot", center, parcel)
	if frontages.size() > 1:
		_place_cottage_lanes(frontages, base.x + 233.0)


func _place_cottage_lanes(rows: Dictionary, axis_x: float) -> void:
	var streets: Array = rows.keys()
	streets.sort()
	for z: float in streets:
		var span: Vector2 = rows[z]
		var west := minf(axis_x, span.x - 10.0)
		var east := maxf(axis_x, span.y + 4.0)
		_cottage_run(Vector2(west, z), Vector2(east, z + .34), 2.6)
	_cottage_run(Vector2(axis_x, float(streets.front()) - 1.5), Vector2(axis_x + .5, float(streets.back()) + 2.0), 3.05)


func _cottage_run(start: Vector2, finish: Vector2, width: float) -> void:
	var divisions := maxi(1, ceili(start.distance_to(finish) / 8.0))
	var edge := start.direction_to(finish).orthogonal() * width * .5
	for index in divisions:
		var a := start.lerp(finish, float(index) / float(divisions))
		var b := start.lerp(finish, float(index + 1) / float(divisions))
		var tile := Terrain.cell(a.lerp(b, .5))
		var strips: Array = _cottage_lanes.get_or_add(tile, [])
		strips.append(PackedVector2Array([a + edge, b + edge, b - edge, a - edge]))


func _stage_site(id: String, at: Vector2, label: String) -> void:
	_sites[id] = _surface_point(at)
	_stamp("venue", at-Vector2(0,4.4), {"name": label, "id": id})


func _brewery(id: String, at: Vector2, subtitle: String) -> void:
	_sites[id] = _surface_point(at)
	_stamp("brewery", at - Vector2(0, 7.9), {"name": subtitle, "id": id})


func _surface_point(at: Vector2) -> Vector3:
	return Vector3(at.x, _terrain.footing(at.x, at.y), at.y)


func _stamp(kind: String, position: Vector2, data: Dictionary) -> void:
	var cell: Vector2i = Terrain.cell(position)
	var objects: Array = _objects.get_or_add(cell, [])
	objects.append({"kind": kind, "at": _surface_point(position), "data": data})


func _design_routes() -> void:
	for index in range(REGIONAL_RING.size() - 1):
		var from: String = REGIONAL_RING[index]
		var to: String = REGIONAL_RING[index + 1]
		_make_regional_route(from, to, 8.6, "road")
	for city in Transport.VILLAGE_LOOPS:
		var villages: Array = [city]
		villages.append_array(Transport.VILLAGE_LOOPS[city])
		villages.append(city)
		for i in range(villages.size() - 1):
			_make_regional_route(villages[i], villages[i + 1], 5.5, "road")
		_town_side_roads(city)
	for id in _towns:
		if not id in REGIONAL_RING:
			_town_side_roads(id)
		if not _population.records[id].city:
			_rural_residential_access(id)
	_link("brod_station", "brod_sadovaya", PackedVector2Array([Vector2(1.33, 35), Vector2(9.1, 34.1), Vector2(9.2, 164.0), Vector2(15.22, 164.16)]), 0.01, "routing")
	_link("brod_sadovaya", "brod_market", PackedVector2Array([Vector2(15.22, 164.16), Vector2(9.12, 162.5), Vector2(9.2, 61.4), Vector2(15.91, 61.04)]), 0.01, "routing")
	var pier := _xz(_stops["brod_pier"])
	var plaza := Atlas.world(Atlas.LANDMARKS.brod_plaza.uv)
	var harbor_road := PackedVector2Array([Vector2(9.2, 230.5), Vector2(13.2, 279.0),
		Vector2(-13.0, 328.0), Vector2(-21.0, 382.0), Vector2(22.0, 444.0),
		pier - Vector2(76.1, 422.0), pier - Vector2(6.0, 190.0), pier])
	var plaza_route := PackedVector2Array([Vector2(15.91, 61.04), Vector2(9.2, 61.32)])
	plaza_route.append_array(harbor_road)
	var return_route := harbor_road.duplicate()
	return_route.reverse()
	return_route.push_back(Vector2(9.2, 34.0))
	return_route.push_back(Vector2(1.33, 35.0))
	_link("brod_market", "brod_pier", plaza_route, 0.01, "routing")
	_link("brod_pier", "brod_station", return_route, 0.01, "routing")
	_link("", "", harbor_road, 6.4, "road")
	_link("", "", PackedVector2Array([Vector2(-8.0, 119.0), plaza + Vector2(17.8, 0), plaza]), 3.7, "trail")
	for station in ["bridge_north", "bridge_south"]:
		var at := Atlas.world(Atlas.LANDMARKS[station].uv)
		var link_start := plaza + Vector2(0.0, -11.0) if station == "bridge_north" else pier - Vector2(38, 210.0)
		var west_bank := at - Vector2(146.0, 0)
		var east_bank := at + Vector2(146.0, 0)
		_link("", "", PackedVector2Array([link_start, link_start.lerp(west_bank, 0.62) + Vector2(30.0, 43.0), west_bank]), 6.1, "road")
		var orchard: Vector2 = _towns["klyuchi" if station == "bridge_north" else "sad"]
		_link("", "", PackedVector2Array([east_bank, east_bank.lerp(orchard, 0.65) + Vector2(24.0, 110.0), orchard]), 6.1, "road")
	_ferry()
	_set_rail()
	for connector in [["brewery_west", "plotina_station"], ["brewery_east", "torfyanoe_station"], ["brewery_brod","zavodskoe_station"], ["brewery_plyos","plyos_station"], ["brewery_yar","yar_station"], ["liquor_shop", "bereg_station"]]:
		var a := _xz(_sites[connector[0]])
		var b := _xz(_stops[connector[1]])
		var approach := PackedVector2Array([a])
		# Drive around the side wall when a town lies behind a factory.
		if b.y<a.y and connector[0] in Terrain.BREWERIES:
			var side := -17. if b.x<a.x else 28.
			approach.append(a+Vector2(side*.695,1.94))
			approach.append(a+Vector2(side,.417))
		approach.append(a.lerp(b,.52)+Vector2(-5.,7.5))
		approach.append(b)
		_link(connector[0],connector[1],approach,5.4,"road")
	var first := PackedVector2Array([Vector2(9.2, 229.0), Vector2(9.7, 247.5), Vector2(19.0, 249.6), Vector2(40.0, 248.9), Vector2(50.1, 250.4)])
	_link("", "", first, 5.6, "road")
	_link("", "", PackedVector2Array([Vector2(40.0, 248.9), Vector2(49.7, 252.2), Vector2(53.6, 257.7), Vector2(53.7, 264.3)]), 1.83, "trail")
	_link("", "", PackedVector2Array([Vector2(50.75,209.75),Vector2(50.75,227.48)]),3.27,"pavement")
	_link("", "", PackedVector2Array([Vector2(50.75,236.34),Vector2(50.75,239.83)]),3.27,"pavement")
	var night_road := KunisNight.road()
	_link("", "", night_road, 9.0, "road")
	for walk in KunisNight.walks():
		_link("", "", walk, 3.5, "pavement")
	for offset: Vector2 in [Vector2(-8, -22), Vector2(4, -20), Vector2(24, -23), Vector2(36, 23),
			Vector2(49, -23), Vector2(60, 27), Vector2(74, -21), Vector2(87, 15), Vector2(95, -10)]:
		_stamp("brod_edge_tree", night_road[2] + offset, {"index": int(offset.x)})
	var waypoint := Vector2(night_road[2])
	_stamp("notice", waypoint + Vector2(-3.25, 4.7), {"name": "ВЕЧЕРНИЙ КВАРТАЛ"})
	_sites["kunis_night"] = _surface_point(waypoint)


func _set_rail() -> void:
	var central := Vector2(43.0, 126.0)
	var industrial: Vector2 = _towns["zavodskoe"] + Vector2(32.0, 20.0)
	_stops[RAIL_FROM] = _surface_point(central - Vector2(4.6, 0.0))
	_stops[RAIL_TO] = _surface_point(industrial - Vector2(4.6, 0.0))
	_stamp("platform", central - Vector2(3.26, 0.0), {"name": "СОЛНЕЧНЫЙ БРОД"})
	_stamp("platform", industrial - Vector2(3.26, 0.0), {"name": "ЗАВОДСКОЕ"})
	var controls := PackedVector2Array(LocalRiver.RAIL_CONTROLS)
	controls.append_array(PackedVector2Array([industrial + Vector2(110.0, 169.0),
		industrial + Vector2(7.0, 81.0), industrial + Vector2(0.0, 35.0), industrial]))
	_link(RAIL_FROM, RAIL_TO, controls, 3.1, "rail")
	_link("", "", PackedVector2Array([Vector2(17.2, 123.0), Vector2(30.3, 126.0), central - Vector2(4.6, 0)]), 1.96, "trail")


func _make_regional_route(a: String, b: String, width: float, pigment: String) -> void:
	var from := a + "_station"
	var to := b + "_station"
	var start := _xz(_stops[from])
	var finish := _xz(_stops[to])
	var ends := PackedVector2Array([start])
	var branch: Vector2
	if a == "brod" or b == "brod":
		var ward := Vector2(9.2, 230.0)
		var approach := _xz(_stops["brod_station"])
		branch = Vector2(113.0, 256.3)
		if (b != "brod" and finish.x < -100) or (a != "brod" and start.x < -100):
			branch = Vector2(-99.0, 290.0)
		if a == "brod":
			ends.append(Vector2(9.1, approach.y + 3.2))
			ends.append(ward)
			ends.append(Vector2(branch.x * 0.56, 232.0 if branch.x > 0.0 else 255.0))
			ends.append(branch)
			start = branch
		else:
			finish = branch
	var axis := finish - start
	var side := axis.orthogonal().normalized()
	var curve := clampf(axis.length() * 0.11, 26.0, 112.0)
	var diagonal := 1.0 if start.x > finish.x else -1.0
	ends.append(start.lerp(finish, 0.30) + side * curve * diagonal)
	ends.append(start.lerp(finish, 0.65) - side * curve * diagonal * 0.72)
	ends.append(finish)
	if b == "brod":
		ends.append(Vector2(branch.x * 0.56, 232.0 if branch.x > 0.0 else 255.0))
		ends.append(Vector2(9.2, 230.0))
		ends.append(Vector2(9.1, _stops["brod_station"].z + 3.2))
		ends.append(_xz(_stops["brod_station"]))
	_link(from, to, ends, width, pigment)


func _town_side_roads(id: String) -> void:
	if id == "brod":
		var brod := _towns[id] as Vector2
		_link("", "", PackedVector2Array([brod + Vector2(8, 207.0), brod + Vector2(108.0, 197.0), brod + Vector2(199.4, 189.0)]), 3.0, "trail")
		return
	var base := _towns[id] as Vector2
	var far_x := 110.0 if _population.records[id].city else 94.0
	_link("", "", PackedVector2Array([base + Vector2(-far_x, 18.0), base + Vector2(-29, 17), base + Vector2(3.8, 3.7), base + Vector2(38, 17), base + Vector2(far_x, 18.0)]), 4.24, "trail")
	_link("", "", PackedVector2Array([base + Vector2(-far_x, -23.0), base + Vector2(-18, -21.0), base + Vector2(3.8, 3.7), base + Vector2(30.0, -19.0), base + Vector2(far_x, -20.0)]), 3.05, "trail")


func _rural_residential_access(id: String) -> void:
	var town: Vector2 = _towns[id]
	var rows := {}
	for home_id: String in _population.records[id].addresses:
		var entry := _xz(_homes[home_id]) - town
		var frontage := roundi((entry.y + 4.0) * 10.0) / 10.0
		var bounds: Vector2 = rows.get(frontage, Vector2(INF, -INF))
		rows[frontage] = Vector2(minf(bounds.x, entry.x), maxf(bounds.y, entry.x))
	var north := -20.0
	var south := 18.0
	for line: float in rows:
		var bounds: Vector2 = rows[line]
		north = minf(north, line)
		south = maxf(south, line)
		var left := minf(-6.0, bounds.x - 4.0)
		_link("", "", PackedVector2Array([town + Vector2(left, line), town + Vector2(0, line),
			town + Vector2(maxf(6.0, bounds.y + 4.0), line)]), 3.4, "trail")
	for connection: Vector2 in [Vector2(north, -21.0), Vector2(18.0, south)]:
		if absf(connection.y - connection.x) > .3:
			_link("", "", PackedVector2Array([town + Vector2(0, connection.x),
				town + Vector2(0, connection.y)]), 3.6, "trail")


func _ferry() -> void:
	var path := PackedVector2Array()
	for control in Atlas.MOORING:
		path.append(Atlas.world(control))
	_link("brod_pier", "advokatura_pier", path, 0.01, "ferry")

func _link(from: String, to: String, controls: PackedVector2Array, width: float, pigment: String) -> void:
	if pigment=="road":
		controls=preload("res://world/towns/approaches.gd").align(from,to,controls)
	var curve := Curve2D.new()
	curve.bake_interval = 8.5 if pigment != "trail" else 6.1
	for index in controls.size():
		var at := controls[index]
		var before := controls[maxi(index - 1, 0)]
		var next := controls[mini(index + 1, controls.size() - 1)]
		var tangent := (next - before).normalized() * minf(at.distance_to(before), at.distance_to(next)) * 0.33
		curve.add_point(at, -tangent, tangent)
	var samples := curve.get_baked_points()
	if pigment=="rail":
		# The railway crosses the irregular, high-resolution shore. Densify
		# both the train spline and visible bed here, using identical stations.
		var fine := PackedVector2Array([samples[0]])
		for i in range(1,samples.size()):
			var a := samples[i-1]
			var b := samples[i]
			var pieces := 1
			if minf(a.y,b.y)<-11. and maxf(a.y,b.y)>-413.:
				pieces = maxi(1,roundi(a.distance_to(b)/.855))
			for j in range(1,pieces+1):
				fine.append(a.lerp(b,float(j)/pieces))
		samples = fine
	var path := PackedVector3Array()
	var distance := 0.0
	for i in samples.size():
		var center := _road_point(samples[i], pigment)
		if i > 0:
			distance += Vector2(path[-1].x, path[-1].z).distance_to(samples[i])
		path.append(center)
		if i >= samples.size() - 1 or pigment in ["routing", "ferry"]:
			continue
		var next := samples[i + 1]
		var previous := samples[maxi(0, i - 1)]
		var farther := samples[mini(samples.size() - 1, i + 2)]
		var pivot := (next - previous).normalized().orthogonal()
		var outgoing := (farther - samples[i]).normalized().orthogonal()
		var inside_initial := absf(center.x) < 16.2 and center.z > -10.0 and center.z < 230.8
		if inside_initial and pigment == "road":
			continue
		var tile := Terrain.cell((samples[i] + next) * 0.5)
		var records: Array = _segments.get_or_add(tile, [])
		records.append([samples[i], next, pivot, outgoing, width, pigment, i % 3 == 0])
	if from != "":
		var id := from + "/" + to
		_roads[id] = path
		_lengths[id] = snappedf(distance, 0.1)
	elif pigment == "road":
		var outline := PackedVector2Array()
		for index in range(0, path.size(), 4):
			outline.append(Atlas.normalized(_xz(path[index])))
		outline.append(Atlas.normalized(_xz(path[-1])))
		_main_road_spurs.append(outline)


func _road_point(at: Vector2, pigment: String) -> Vector3:
	if pigment == "ferry":
		return Vector3(at.x, Terrain.SEA + 0.20, at.y)
	var height := _terrain.footing(at.x, at.y) + 0.069
	if pigment=="rail" and at.y< -10.:
		height = maxf(height,LocalRiver.sample(at.x,at.y)+.069)
	# Ensure consistent depth at a crossroads, including in long shots.
	if pigment=="trail":
		height -= .012
	elif pigment=="pavement":
		height -= .006
	if height < Terrain.SEA + 1.0 and pigment in ["road", "rail"]:
		var waterline := Atlas.river_margin(at)
		if pigment == "rail" and absf(at.x) < 145.0:
			var local_margin := maxf(at.y - LocalRiver.near_bank(at.x), LocalRiver.far_bank(at.x) - at.y)
			waterline = minf(waterline, local_margin)
		if waterline < 17.0:
			height = maxf(height, Terrain.SEA + 1.0 * (1.0 - smoothstep(-2.0, 17.0, waterline)))
	return Vector3(at.x, height, at.y)


func _xz(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func _build_cell(where: Vector2i) -> void:
	if _cells.has(where):
		return
	var tile := Node3D.new()
	tile.name = "Region_%d_%d" % [where.x, where.y]
	add_child(tile)
	_cells[where] = tile
	_terrain.cell_mesh(where, tile)
	_roads_in(where, tile)
	_dress_cottage_lanes(where, tile)
	for child: Node in tile.get_children():
		child.set_meta("base_terrain", true)
	if _needs_detail(where):
		_build_detail(where, tile)


func _build_detail(where: Vector2i, tile: Node3D) -> void:
	_detail_at[where] = true
	_dress.build(where, tile, _objects.get(where, []), _segments.get(where, []), _terrain, _seed)
	_lipki.build_cell(where, tile)
	_brod_blocks.build_cell(self, where, tile)
	_city_employers.build_cell(self, where, tile)
	_trade_pavilions.build_cell(where, tile)
	if where == Vector2i.ZERO:
		_market.build(tile)
		_park.build(tile,_terrain)
		_fair.build(tile,_terrain)
	if where == Terrain.cell(Atlas.world(Atlas.BROD_PIER)):
		_harbor.landscape(tile,_terrain)
	estates.build_cell(self, where, tile)
	malls.build_cell(self, where, tile)
	quarters.build_cell(self, where, tile)
	preload("res://world/brod/avenue_trees.gd").group(tile)
	_refresh_ordinary_homes(where)


func _update_ordinary_home(position: Vector3, tile: Vector2i, immediate: bool) -> void:
	if not immediate and position.distance_squared_to(_home_checked_at) < 0.33:
		return
	_home_checked_at = position
	var old_distance := INF
	if not _promoted_home.is_empty():
		var at: Vector3 = _homes[_promoted_home]
		var offset := position - at
		# Hold the interior while the visitor is in the house or at its threshold.
		if absf(offset.x) < 3.57 and offset.z > -8.37 and offset.z < 0.38 and absf(offset.y) < 3.3:
			return
		old_distance = offset.length_squared()
	var chosen := _promoted_home if old_distance <= HOME_RELEASE * HOME_RELEASE else ""
	var best := minf(old_distance, HOME_APPROACH * HOME_APPROACH)
	for z in range(-1, 2):
		for x in range(-1, 2):
			for id in _ordinary_addresses_by_cell.get(tile + Vector2i(x, z), []):
				var at: Vector3 = _homes[id]
				var distance := position.distance_squared_to(at)
				if distance >= best or absf(position.y - at.y) > 3.2 or id == _promoted_home:
					continue
				if not RegionalHome.fits_ordinary_plot(_terrain, at):
					continue
				best = distance
				chosen = id
	if chosen == _promoted_home:
		return
	var previous := _promoted_home
	_promoted_home = chosen
	if not previous.is_empty():
		_refresh_ordinary_homes(_ordinary_home_cells[previous])
	if not chosen.is_empty() and (previous.is_empty() or _ordinary_home_cells[previous] != _ordinary_home_cells[chosen]):
		_refresh_ordinary_homes(_ordinary_home_cells[chosen])


func _refresh_ordinary_homes(where: Vector2i) -> void:
	if not _detail_at.has(where) or not _ordinary_parcels_by_cell.has(where):
		return
	var tile: Node3D = _cells[where]
	var old := tile.get_node_or_null("OrdinaryHomes")
	if old != null:
		tile.remove_child(old)
		old.queue_free()
	var frontages := Node3D.new()
	frontages.name = "OrdinaryHomes"
	tile.add_child(frontages)
	_dress.build_ordinary_homes(frontages, _ordinary_parcels_by_cell[where], _terrain, _promoted_home)


func _roads_in(where: Vector2i, tile: Node3D) -> void:
	if not _segments.has(where):
		return
	if _road_cache.has(where):
		_road_hits += 1
		_road_lru.erase(where)
		_road_lru.append(where)
		_attach_road(tile, _road_cache[where])
		return
	var surface := SurfaceTool.new()
	var markings := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	markings.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stripe_count := 0
	for step in _segments[where]:
		var a: Vector2 = step[0]
		var b: Vector2 = step[1]
		var side_a: Vector2 = step[2] * float(step[4]) * 0.5
		var side_b: Vector2 = step[3] * float(step[4]) * 0.5
		var pigment: String = step[5]
		var color := Color("#475366") if pigment == "road" else Color("#ae8455")
		if pigment == "pavement":
			color = Color("#b29881")
		if pigment == "rail":
			color = Color("#73716d")
			_rail_lines(markings, a, b, side_a.normalized(), side_b.normalized())
			stripe_count += 1
			_quad(surface, [_road_point(a + side_a, pigment), _road_point(b + side_b, pigment),
				_road_point(a - side_a, pigment), _road_point(b - side_b, pigment)], color)
		else:
			_road_strip(surface, PackedVector2Array([a + side_a, b + side_b, b - side_b, a - side_a]), pigment, color)
		if bool(step[6]) and float(step[4]) > 5.8:
			var thin := side_a.normalized() * 0.063
			var start := a.lerp(b, 0.18)
			var finish := a.lerp(b, 0.63)
			_road_strip(markings, PackedVector2Array([start + thin, finish + thin, finish - thin, start - thin]), pigment, Color("#dbcb91"), 0.018)
			stripe_count += 1
	_strip_vertices.clear()
	surface.generate_normals()
	surface.index()
	var mesh := surface.commit()
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	var data := {"base":mesh, "solid":shape, "stripes":null, "size":mesh.surface_get_array_index_len(0)}
	if stripe_count > 0:
		markings.generate_normals()
		markings.index()
		data.stripes = markings.commit()
		data.size += data.stripes.surface_get_array_index_len(0)
	_attach_road(tile, data)
	@warning_ignore("integer_division")
	var size := int(data.size) / 3
	if size > ROAD_TRIANGLES:
		return
	data.size = size
	while _road_lru.size() >= ROAD_LIMIT or _road_triangles + size > ROAD_TRIANGLES:
		var first: Vector2i = _road_lru.pop_front()
		_road_triangles -= int(_road_cache[first].size)
		_road_cache.erase(first)
	_road_lru.append(where)
	_road_cache[where] = data
	_road_triangles += size


func _attach_road(tile: Node3D, data: Dictionary) -> void:
	_add_road_mesh(tile, data.base, _road_finish)
	if data.stripes != null:
		_add_road_mesh(tile, data.stripes, _road_finish)
	var body := StaticBody3D.new()
	body.name = "RoadCollision"
	var collision := CollisionShape3D.new()
	collision.shape = data.solid
	body.add_child(collision)
	tile.add_child(body)


func _road_strip(surface: SurfaceTool, outline: PackedVector2Array, pigment: String, color: Color, lift := 0.0) -> void:
	var kind := Finishes.ASPHALT
	if lift > 0.:
		kind = Finishes.STRIPE
	elif pigment == "pavement":
		kind = Finishes.PAVING
	elif pigment == "trail":
		kind = Finishes.GRAVEL
	surface.set_uv2(Vector2(kind,.0))
	var points: Dictionary = _strip_vertices.get_or_add(pigment, {})
	for piece: PackedVector2Array in Terrain.ground_facets(outline):
		var indices := Geometry2D.triangulate_polygon(piece)
		for index: int in indices:
			surface.set_color(color)
			var vertex := piece[index]
			if not points.has(vertex):
				points[vertex] = _road_point(vertex, pigment)
			surface.add_vertex(points[vertex] + Vector3.UP * lift)


func _dress_cottage_lanes(where: Vector2i, tile: Node3D) -> void:
	if not _cottage_lanes.has(where):
		return
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for strip: PackedVector2Array in _cottage_lanes[where]:
		_road_strip(surface, strip, "trail", Color("#a79475"), -.030)
	surface.generate_normals()
	surface.index()
	var lane := MeshInstance3D.new()
	lane.name = "CottageLanes"
	lane.mesh = surface.commit()
	lane.material_override = _dress._rural_paint("garden")
	lane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tile.add_child(lane)


func _rail_lines(surface: SurfaceTool, a: Vector2, b: Vector2, side_a: Vector2, side_b: Vector2) -> void:
	for track in [-0.708, 0.708]:
		_quad(surface, [
			_road_point(a + side_a * (track - 0.032), "rail"), _road_point(b + side_b * (track - 0.032), "rail"),
			_road_point(a + side_a * (track + 0.032), "rail"), _road_point(b + side_b * (track + 0.032), "rail"),
		], Color("#afa497"), 0.125)
	var crossbars := maxi(1, floori(a.distance_to(b) / 0.82))
	for tie in crossbars:
		var first := (tie + 0.36) / crossbars
		var second := (tie + 0.64) / crossbars
		var left := side_a.lerp(side_b, first) * 1.13
		var right := side_a.lerp(side_b, second) * 1.13
		var beginning := a.lerp(b, first)
		var finish := a.lerp(b, second)
		_quad(surface, [
			_road_point(beginning - left, "rail"), _road_point(finish - right, "rail"),
			_road_point(beginning + left, "rail"), _road_point(finish + right, "rail"),
		], Color("#5e4e40"), 0.067)


func _quad(surface: SurfaceTool, vertices: Array, color: Color, lift := 0.0) -> void:
	var kind := Finishes.METAL if lift>.1 else (Finishes.TIMBER if lift>.05 else Finishes.GRAVEL)
	surface.set_uv2(Vector2(kind,.0))
	var first: Vector3 = vertices[0]
	var along: Vector3 = vertices[1] - first
	var across: Vector3 = vertices[2] - first
	var winding := [0, 1, 2, 2, 1, 3] if along.cross(across).y < 0.0 else [0, 2, 1, 2, 3, 1]
	for index in winding:
		surface.set_color(color)
		surface.add_vertex(vertices[index] + Vector3.UP * lift)


func _add_road_mesh(tile: Node3D, mesh: ArrayMesh, material: Material) -> void:
	var strip := MeshInstance3D.new()
	strip.mesh = mesh
	strip.material_override = material
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tile.add_child(strip)
