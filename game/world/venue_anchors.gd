extends Node3D
## Placement and accessible storefronts for the authored leisure catalogue.
## The main interaction controller owns menus, hours, pricing and quests.

signal venue_activated(id: String)

const Atlas := preload("res://world/region_atlas.gd")
const KunisNight := preload("res://world/kunis_night.gd")
const ArcadeCabinet := preload("res://art/kunis_slot/slot.tscn")
const Finishes := preload("res://world/brod/finishes.gd")
const Reach := preload("res://core/interaction_reach.gd")
const CATALOG_PATH := "res://world/data/author_leisure_places.json"
const LOTS_PER_STREET := 6
const TOWNS_WITH_SECOND_ROW := ["brod", "yar", "plyos", "tumannyi_log", "bereg"]
const EXISTING_CLUB_ID := "leisure_brod_polnoch"
const APPROACH := 2.05
const LOAD_RADIUS := 148.0
const KEEP_RADIUS := 178.0
const STREET_LOTS := [-70.2, -56.0, -41.8, 41.8, 56.0, 70.2]
const BROD_EAST := [29.3, 82.4, 103.3, 174.83, 159.1, 200.8]
const BROD_WEST := [38.6, 67.19, 101.4, 127.5, 154.91, 183.0]
const Kit := preload("res://world/brod/urban_mesh.gd")
const Shop := preload("res://world/brod/shopfront.gd")
const FACADES := Shop.EXTERIORS
const ACCENTS := Shop.ACCENTS
const SURFACES := {
	"stone":Kit.PLASTER, "putty":Kit.PLASTER, "wood":Kit.TIMBER, "floor":Kit.TIMBER,
	"tin":Kit.METAL, "steel":Kit.METAL, "brick":Kit.BRICK, "amber":Kit.BULB,
}
const DRESS := {
	"stone": "#b2a48f", "shadow": "#574e48", "tin": "#505652", "steel": "#77827a",
	"wood": "#775b46", "brick": "#846e60", "amber": "#ddb67c", "paper": "#e7d9b9", "pine": "#4d6c59",
	"putty": "#a39685", "glass": "#5d6f6c", "floor": "#9b846e", "glass_light": "#a89d7c",
}

var last_error := ""
var _venues := {}
var _active := {}
var _locker_weighted := false
var _opened := {}
var _banned := false
var _status_text := {}
var _palette := {}
var _batch: Kit
var _paint := Finishes.frontage()
var _shape := BoxMesh.new()
var _follow_at := Vector3.INF
var _neon_paints := {}


func _ready() -> void:
	add_to_group("brod_interiors")


func daylight(hour: float) -> void:
	_paint.set_shader_parameter("night",1.-smoothstep(.12,.7,Finishes.daylight(hour)))


func weather(wet: float) -> void:
	_paint.set_shader_parameter("wet",wet)


func configure(regions: Node3D, source: Variant = null) -> bool:
	last_error = ""
	if not is_instance_valid(regions) or not regions.has_method("height_at"):
		return _fail("Не передан регион с высотами улиц.")
	if source == null:
		if not FileAccess.file_exists(CATALOG_PATH):
			return _fail("Каталог заведений ещё отсутствует в ресурсах.")
		var document := JSON.new()
		if document.parse(FileAccess.get_file_as_string(CATALOG_PATH)) != OK:
			return _fail("Каталог заведений повреждён. Строка %d." % document.get_error_line())
		source = document.data
	if source is Dictionary:
		source = source.get("places", source.get("venues", []))
	if not source is Array or source.is_empty():
		return _fail("В каталоге нет списка заведений.")
	var by_town := {}
	var ids := {}
	var night_slots := {}
	var resolved := {}
	for raw in source:
		if not raw is Dictionary:
			return _fail("Одна из записей каталога имеет неверный формат.")
		var id := str(raw.get("id", "")).strip_edges()
		var town := str(raw.get("settlement", raw.get("settlement_id", ""))).strip_edges()
		var title := str(raw.get("name", raw.get("title", raw.get("name_ru", "")))).strip_edges()
		if id.is_empty() or not Atlas.SETTLEMENTS.has(town) or title.is_empty():
			return _fail("У заведения «%s» проверьте ID, поселение и название." % title)
		if ids.has(id):
			return _fail("В каталоге повторяется ID «%s»." % id)
		ids[id] = true
		var entry: Dictionary = raw.duplicate(true)
		entry["id"] = id
		entry["settlement"] = town
		entry["name"] = title
		entry["rank"] = float(raw.get("order", raw.get("slot", 1000.0)))
		if entry.has("night_slot"):
			var slot := int(entry.night_slot)
			if town != "bereg" or slot < 0 or slot >= KunisNight.LOTS or night_slots.has(slot):
				return _fail("Проверьте ночной адрес «%s»." % title)
			night_slots[slot] = true
			var front := KunisNight.frontage(slot)
			entry.merge(_frontage_plot(regions, front.door, front.facing, float(front.yaw), slot), true)
			resolved[id] = entry
			continue
		var lots: Array = by_town.get_or_add(town, [])
		lots.append(entry)
		var capacity := LOTS_PER_STREET * (2 if town in TOWNS_WITH_SECOND_ROW else 1)
		if lots.size() > capacity:
			return _fail("В поселении «%s» больше заведений, чем уличных адресов." % town)
	for town in by_town:
		var lots: Array = by_town[town]
		lots.sort_custom(_catalog_order)
		for index in lots.size():
			var entry: Dictionary = lots[index]
			var placement := _parcel(regions, town, index)
			if entry.id == EXISTING_CLUB_ID:
				placement = _club_parcel(regions, index)
				if placement.is_empty():
					return _fail("На карте не найден существующий вход в «Полночь».")
			entry.merge(placement, true)
			resolved[entry.id] = entry
	_clear_active()
	_venues = resolved
	_opened.clear()
	_status_text.clear()
	_follow_at = Vector3.INF
	return true


func count_by_settlement() -> Dictionary:
	var counts := {}
	for entry_data in _venues.values():
		var town: String = entry_data.settlement
		counts[town] = int(counts.get(town, 0)) + 1
	return counts


func is_nearby(id: String) -> bool:
	return _active.has(id)


func entry(id: String) -> Dictionary:
	return _venues.get(id, {}).duplicate(true)


func nearest(at: Vector3, radius := 2.2, require_access := false) -> String:
	var chosen := ""
	var limit := radius * radius
	for id in _active:
		var candidate: Dictionary = _venues[id]
		for point: Vector3 in [candidate.point, candidate.inside]:
			var distance := at.distance_squared_to(point)
			if distance > limit or (is_equal_approx(distance, limit) and not chosen.is_empty() and id >= chosen):
				continue
			if require_access and not Reach.clear(get_world_3d(), at, point):
				continue
			chosen = id
			limit = distance
	return chosen


func follow(at: Vector3) -> void:
	if not at.is_finite() or at.distance_squared_to(_follow_at) < 16.0:
		return
	_follow_at = at
	for id in _active.keys():
		if _planar_distance_squared(at, _venues[id].door) > KEEP_RADIUS * KEEP_RADIUS:
			_unload_front(id)
	for id in _venues:
		var candidate: Dictionary = _venues[id]
		if _active.has(id) or _planar_distance_squared(at, candidate.door) > LOAD_RADIUS * LOAD_RADIUS:
			continue
		_spawn_front(candidate)


func activate(id: String) -> bool:
	if not _active.has(id):
		return false
	venue_activated.emit(id)
	return true


func update_sign(id: String, text: String) -> bool:
	if not _venues.has(id):
		return false
	var caption := text.strip_edges()
	if _status_text.get(id, "") == caption:
		return true
	_status_text[id] = caption
	if _active.has(id):
		_write_status(_active[id].status, caption)
	return true


func rope(id: String, locked: bool) -> void:
	if id!=EXISTING_CLUB_ID:
		return
	if _banned==locked and (not locked or _active.get(id,{}).has("rope")):
		return
	_banned=locked
	if not is_nearby(id):
		return
	var front: Dictionary = _active[id]
	if not front.has("rope") and locked:
		var barrier:=StaticBody3D.new()
		barrier.name="БархатнаяЛента"
		front.scene.add_child(barrier)
		barrier.position=Vector3(0,0,-.485)
		var tape:=Kit.new()
		var brass:=Color("#eeae45")
		for side in [-1.,1.]:
			var foot:=Vector3(.973*side,.0,0.)
			tape.rod(foot,foot+Vector3.UP*.068,.177,brass,Kit.METAL,16,.104)
			tape.rod(foot+Vector3.UP*.043,foot+Vector3.UP*1.071,.035,brass,Kit.METAL,10)
			tape.rod(foot+Vector3.UP*.837,foot+Vector3.UP*.983,.058,Color("#503350"),Kit.METAL,10)
			tape.oval(foot+Vector3.UP*1.069,Vector3(.081,.09,.081),brass,Kit.METAL,12)
		var a:=Vector3(-.973,.942,0)
		for i in range(1,17):
			var x:=i/8.-1.
			var b:=Vector3(.973*x,.733+.209*x*x,0.)
			tape.rod(a,b,.043,Color("#d73950"),Kit.CLOTH,10)
			a=b
		tape.box(Vector3(.0,.658,.024),Vector3(.58,.25,.065),Kit.METAL,brass)
		tape.box(Vector3(.0,.658,.067),Vector3(.548,.217,.036),Kit.SOLID,Color("#99273b"))
		tape.box(Vector3(.0,.658,.087),Vector3(.427,.074,.012),Kit.SOLID,Color("#fff2d2"))
		tape.finish(barrier,_paint)
		_collider(barrier,Vector3(.0,1.48,0),Vector3(2.58,2.96,.148))
		front.rope=barrier
	if front.has("rope"):
		front.rope.visible=locked
		front.rope.collision_layer=1 if locked else 0


func set_open(id: String, opened: bool) -> bool:
	if not _venues.has(id):
		return false
	if _venues[id].existing:
		# Both leaves of the authored frontage are already physically open.
		return opened
	if _opened.has(id) and _opened[id] == opened:
		return true
	_opened[id] = opened
	if not _active.has(id):
		return true
	var active: Dictionary = _active[id]
	if active.has("neon"):
		active.neon.visible = opened
	if not active.has("hinge"):
		return false
	var hinge: Node3D = active.hinge
	if active.has("motion"):
		active.motion.kill()
	var motion := create_tween()
	active["motion"] = motion
	motion.tween_property(hinge, "rotation:y", PI * 0.48 if opened else 0.0, 0.23).set_trans(Tween.TRANS_CUBIC)
	return true


func _catalog_order(a: Dictionary, b: Dictionary) -> bool:
	return a.id < b.id if is_equal_approx(a.rank, b.rank) else a.rank < b.rank


func _parcel(regions: Node3D, town: String, index: int) -> Dictionary:
	var local: Vector2 = Atlas.world(Atlas.SETTLEMENTS[town])
	var column := index % LOTS_PER_STREET
	var other_side := index >= LOTS_PER_STREET
	var xz := local + Vector2(STREET_LOTS[column], 21.2 if other_side else -27.1)
	var face := Vector2(0, -1.0 if other_side else 1.0)
	var yaw := PI if other_side else 0.0
	if town == "yar" and index == LOTS_PER_STREET:
		# The western lot on this street lies in the gorge channel.
		xz.x = local.x + 84.4
	if town == "brod":
		xz = Vector2(-3.04, BROD_WEST[column]) if other_side else Vector2(19.73, BROD_EAST[column])
		face = Vector2(1.0 if other_side else -1.0, 0)
		yaw = PI * 0.5 if other_side else -PI * 0.5
	return _frontage_plot(regions, xz, face, yaw, index)


func _frontage_plot(regions: Node3D, xz: Vector2, face: Vector2, yaw: float, index: int) -> Dictionary:
	var sidewalk := xz + face * APPROACH
	var center := xz - face * 2.7
	var back := xz - face * 5.55
	var height := maxf(_ground(regions, xz), maxf(_ground(regions, center), _ground(regions, back)))
	var across := face.orthogonal() * 3.0
	for shoulder in [-across, across]:
		for cross_section in [xz, center, back]:
			height = maxf(height, _ground(regions, cross_section + shoulder))
	var door := Vector3(xz.x, height, xz.y)
	var view := Vector3(sidewalk.x, _ground(regions, sidewalk), sidewalk.y)
	var inside := door - Vector3(face.x, 0.0, face.y) * 0.97
	return {"point": view, "door": door, "inside": inside, "yaw": yaw, "lot": index, "existing": false}


func _club_parcel(regions: Node3D, index: int) -> Dictionary:
	if not regions.has_method("site"):
		return {}
	var at := Vector3(regions.call("site", "brod_night"))
	if not at.is_finite():
		return {}
	return {"point": at, "door": at - Vector3(0, 0, 1.12), "inside": at - Vector3(0, 0, 3.36),
		"yaw": 0.0, "lot": index, "existing": true}

func _spawn_front(data: Dictionary) -> void:
	if data.existing:
		var overlay := Node3D.new()
		overlay.name = "PolnochVenueStatus"
		overlay.position = data.point
		add_child(overlay)
		for x in [1.71,3.22]:
			_single(overlay,"shadow",Vector3(x,.973,-.555),Vector3(.07,.26,.193))
		var existing_status := _make_status(overlay, Vector3(2.466, .973, -.428), _status_text.get(data.id, ""))
		_active[data.id] = {"scene": overlay, "status": existing_status}
		rope(data.id,_banned)
		return
	var group := Node3D.new()
	group.name = "Venue_" + str(data.id).validate_node_name()
	group.position = data.door
	group.rotation.y = data.yaw
	add_child(group)
	_batch = Kit.new()
	var frontage := StaticBody3D.new()
	frontage.name = "StorefrontCollision"
	group.add_child(frontage)
	var variant := posmod(str(data.id).hash(), FACADES.size())
	if data.settlement == "brod":
		variant = Shop.COLOURS.get(data.get("kind",""),variant)
	var facade_key := str(FACADES[variant])
	var accent_key := str(ACCENTS[variant])
	_box("stone", Vector3(0, -0.093, -2.80), Vector3(6.53, 0.203, 5.71))
	_collider(frontage, Vector3(0, -0.093, -2.80), Vector3(6.53, 0.203, 5.71))
	_steps(frontage, data)
	_box("floor", Vector3(0, 0.014, -2.80), Vector3(6.14, 0.035, 5.71))
	for side in [-1.0, 1.0]:
		var x: float = side * 1.88
		_wall(frontage, facade_key, Vector3(x, 1.32, -0.10), Vector3(2.46, 2.64, 0.275))
		_wall(frontage, facade_key, Vector3(side * 3.06, 1.32, -2.90), Vector3(0.265, 2.64, 5.64))
		_box("brick", Vector3(x, 0.19, 0.061), Vector3(2.46, 0.39, 0.067))
		_window(x, accent_key)
	_wall(frontage, facade_key, Vector3(0, 1.32, -5.58), Vector3(6.27, 2.64, 0.25))
	_wall(frontage, facade_key, Vector3(0, 2.43, -0.10), Vector3(1.31, 0.44, 0.28))
	_box("tin", Vector3(0, 2.84, -2.92), Vector3(6.63, 0.24, 6.04))
	_box("tin", Vector3(0, 2.57, 0.24), Vector3(2.28, 0.075, 0.86))
	_box(accent_key, Vector3(0, 2.49, 0.643), Vector3(2.28, 0.13, 0.061))
	_box("amber", Vector3(-0.88, 2.19, 0.228), Vector3(0.27, 0.115, 0.19))
	_box("amber", Vector3(0.88, 2.19, 0.228), Vector3(0.27, 0.115, 0.19))
	_box(accent_key, Vector3(0, 2.93, 0.169), Vector3(5.81, 0.638, 0.081))
	_box("tin", Vector3(0, 2.585, 0.12), Vector3(5.86, 0.065, 0.10))
	_make_sign(group, data.name)
	for x in [-0.68, 0.68]:
		_box("wood", Vector3(x, 1.04, 0.019), Vector3(0.12, 2.09, 0.15))
	_box("wood", Vector3(0, 2.08, 0.035), Vector3(1.32, 0.115, 0.16))
	_box("wood", Vector3(-1.73, 0.51, -3.04), Vector3(1.56, 1.01, 0.71))
	_box("stone", Vector3(-1.73, 1.01, -3.04), Vector3(1.62, 0.073, 0.76))
	_box("floor", Vector3(0, 0.041, -0.20), Vector3(1.06, 0.025, 0.58))
	if data.has("night_slot"):
		_night_room(frontage, str(data.kind), accent_key)
		_night_frontage(frontage, data, facade_key, accent_key)
	if data.get("kind") in ["gym", "fitness", "outdoor_gym"]:
		_gym(group)
	if data.id == "leisure_brod_podval" and ResourceLoader.exists("res://art/gym_key/locker_key.tscn"):
		var locker_prop: Node3D = load("res://art/gym_key/locker_key.tscn").instantiate()
		locker_prop.name = "LockerKey"
		locker_prop.position = Vector3(-1.39, 1.052, -2.85)
		group.add_child(locker_prop)
		locker_prop.call("set_weighted", _locker_weighted)
	Shop.facade(_batch,str(data.get("kind","")),Color(accent_key),data.has("night_slot"))
	_batch.finish(group,_paint)
	_batch = null
	var status := _make_status(group, Vector3(1.86, 0.56, 0.12), _status_text.get(data.id, ""))
	_active[data.id] = {"scene": group, "status": status,
		"hinge": _door(group, accent_key, bool(_opened.get(data.id, false)))}
	if data.has("night_slot"):
		var neon := _neon(group, int(data.night_slot), str(data.kind))
		neon.visible = bool(_opened.get(data.id, false))
		_active[data.id].neon = neon


func _night_room(body: StaticBody3D, kind: String, trim: String) -> void:
	match kind:
		"casino":
			_wall(body, "wood", Vector3(-1.13, .44, -4.26), Vector3(1.52, .88, .92))
			_box("pine", Vector3(-1.13, .905, -4.26), Vector3(1.65, .065, 1.01))
			for x in [1.17, 1.97]:
				var cabinet := ArcadeCabinet.instantiate() as Node3D
				body.add_child(cabinet)
				cabinet.position = Vector3(x, .03, -4.8)
		"karaoke", "adult_cabaret":
			_wall(body, trim, Vector3(0, .10, -4.73), Vector3(3.32, .20, 1.36))
			_box("wood", Vector3(0, .20, -4.71), Vector3(3.36, .042, 1.39))
			for side in [-1, 1]:
				var x := float(side) * 1.45
				_box("tin", Vector3(x, .71, -4.24), Vector3(.051, .98, .051))
				_box("amber", Vector3(x, 1.22, -4.24), Vector3(.095, .095, .18))
		"wine_stand", "pour_house":
			for i in 5:
				var x := -2.25 + float(i) * .24
				_box("pine", Vector3(x, 1.15, -3.23), Vector3(.116, .23, .11))
				_box("amber", Vector3(x, 1.30, -3.23), Vector3(.065, .078, .062))
			_box(trim, Vector3(-1.73, .81, -2.67), Vector3(1.49, .16, .04))


func _night_frontage(body: StaticBody3D, data: Dictionary, face: String, trim: String) -> void:
	match str(data.kind):
		"casino":
			_wall(body, face, Vector3(0, 3.79, -2.86), Vector3(6.22, 1.86, 5.71))
			_box("tin", Vector3(0, 4.78, -2.84), Vector3(6.52, .24, 5.91))
			_box(trim, Vector3(0, 4.56, .075), Vector3(6.22, .17, .14))
			for i in 5:
				var x := (float(i) - 2.0) * 1.06
				_box("shadow", Vector3(x, 3.89, .026), Vector3(.72, .98, .091))
				_box("glass_light" if i in [1, 3] else "glass", Vector3(x, 3.89, .091), Vector3(.54, .83, .036))
				_box("steel", Vector3(x, 3.89, .122), Vector3(.035, .86, .044))
			for x in [-2.88, 2.88]:
				_box(trim, Vector3(x, 2.46, .265), Vector3(.28, 4.46, .31))
		"adult_cabaret":
			_box("shadow", Vector3(0, 2.43, .71), Vector3(3.94, .22, 1.76))
			_box("brick", Vector3(0, 2.46, 1.60), Vector3(4.02, .27, .11))
			for i in 7:
				_box("amber", Vector3(-1.63 + float(i) * .54, 2.325, 1.18), Vector3(.20, .038, .24))
		"karaoke":
			if int(data.night_slot) % 3 == 0:
				_box(trim, Vector3(0, 2.33, .55), Vector3(4.58, .092, 1.24))
				for i in 8:
					_box("putty", Vector3(-1.98 + float(i) * .57, 2.313, .56), Vector3(.035, .04, 1.18))


func _neon(group: Node3D, slot: int, kind: String) -> Node3D:
	var tint := [Color("#dc9248"), Color("#c76292"), Color("#52a997"), Color("#c56f64")]
	var palette := slot % tint.size()
	if not _neon_paints.has(palette):
		var bulb := StandardMaterial3D.new()
		bulb.albedo_color = tint[palette]
		bulb.emission_enabled = true
		bulb.emission = tint[palette]
		bulb.emission_energy_multiplier = 1.2
		_neon_paints[palette] = bulb
	var sign := Node3D.new()
	group.add_child(sign)
	for height in [2.674, 3.23]:
		_neon_tube(sign, palette, Vector3(0, height, 0.267), Vector3(5.57, .068, .044))
	for side in [-1, 1]:
		_neon_tube(sign, palette, Vector3(float(side) * 2.76, 2.95, .267), Vector3(.063, .56, .044))
	if kind in ["casino", "adult_cabaret"]:
		var glow := OmniLight3D.new()
		glow.position = Vector3(0, 2.22, 1.28)
		glow.light_color = tint[palette]
		glow.light_energy = 1.28
		glow.omni_range = 5.0
		sign.add_child(glow)
	return sign


func _neon_tube(parent: Node3D, palette: int, at: Vector3, size: Vector3) -> void:
	var strip := MeshInstance3D.new()
	strip.mesh = _shape
	strip.scale = size
	strip.position = at
	strip.material_override = _neon_paints[palette]
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(strip)


func set_locker_weighted(weighted: bool) -> void:
	_locker_weighted = weighted
	if _active.has("leisure_brod_podval"):
		var group: Node3D = _active["leisure_brod_podval"].scene
		var prop := group.get_node_or_null("LockerKey")
		if prop:
			prop.call("set_weighted", weighted)


func _gym(group: Node3D) -> void:
	var gear_at := Vector3(1.54, 0, -3.25)
	_box("shadow", gear_at + Vector3(0, 0.036, 0.02), Vector3(2.48, 0.04, 2.14))
	for side in [-1.0, 1.0]:
		_box("steel", gear_at + Vector3(side * 0.66, 0.58, -0.38), Vector3(0.07, 1.14, 0.08))
		_box("steel", gear_at + Vector3(0, 0.25, side * 0.43), Vector3(0.63, 0.09, 0.12))
		var plate := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 0.235
		disc.bottom_radius = 0.235
		disc.height = 0.075
		disc.radial_segments = 16
		plate.mesh = disc
		plate.material_override = _material("shadow")
		plate.rotation.z = PI * 0.5
		plate.position = gear_at + Vector3(side * 0.80, 1.03, -0.38)
		group.add_child(plate)
	_box("shadow", gear_at + Vector3(0, 0.44, 0.01), Vector3(0.56, 0.12, 1.63))
	_box("steel", gear_at + Vector3(0, 1.03, -0.38), Vector3(1.89, 0.035, 0.036))
	_box("steel", Vector3(0.53, 2.54, -2.30), Vector3(2.02, 0.13, 0.40))
	_box("paper", Vector3(0.53, 2.465, -2.30), Vector3(1.87, 0.035, 0.27))
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.53, 2.31, -2.30)
	lamp.light_energy = 0.58
	lamp.light_color = Color("#fff0dc")
	lamp.omni_range = 5.0
	group.add_child(lamp)


func _make_sign(group: Node3D, title: String) -> void:
	var label := Label3D.new()
	label.name = "Nameplate"
	label.position = Vector3(0, 2.94, 0.218)
	label.text = title.to_upper()
	label.font = preload("res://ui/fonts/GolosText.ttf")
	label.visibility_range_end = 49.
	label.double_sided = false
	label.font_size = 52
	label.pixel_size = minf(0.009, 5.41 / (34.84 * maxf(1.0, float(title.length()))))
	label.modulate = Color("#f5e4c5")
	label.outline_size = 2
	label.outline_modulate = Color("#3b3129")
	group.add_child(label)


func _make_status(group: Node3D, at: Vector3, text: String) -> Label3D:
	var plaque := Node3D.new()
	plaque.name = "PriceBoard"
	plaque.position = at
	group.add_child(plaque)
	_single(plaque, "shadow", Vector3.ZERO, Vector3(2.08, .461, .068))
	var label := Label3D.new()
	label.position.z = 0.039
	label.visibility_range_end = 23.
	label.double_sided = false
	label.font_size = 36
	label.font=preload("res://ui/fonts/GolosText.ttf")
	label.modulate = Color("#f3dfbd")
	label.outline_size = 0
	plaque.add_child(label)
	_write_status(label, text)
	return label


func _write_status(label: Label3D, text: String) -> void:
	var width := 1
	for line in text.split("\n"):
		width = maxi(width, line.length())
	label.text = text
	label.pixel_size = minf(.00453, 1.91 / (22.4 * width))
	(label.get_parent() as Node3D).visible = not text.is_empty()


func _steps(body: StaticBody3D, data: Dictionary) -> void:
	var point: Vector3 = data.point
	var door: Vector3 = data.door
	var rise := clampf(door.y - point.y, -0.75, 0.90)
	var magnitude := atan2(rise, APPROACH)
	var ramp := Vector3(0, -rise * 0.49 - 0.052, APPROACH * 0.49)
	var basis := Basis(Vector3.RIGHT, magnitude)
	_record("putty", ramp, Vector3(1.51, 0.11, APPROACH / cos(magnitude)), basis)
	_collider(body, ramp, Vector3(1.51, 0.11, APPROACH / cos(magnitude)), basis)


func _window(x: float, trim: String) -> void:
	_box(trim, Vector3(x, 1.43, 0.085), Vector3(1.87, 1.23, 0.18))
	_box("glass", Vector3(x, 1.43, 0.185), Vector3(1.70, 1.06, 0.042))
	_box("glass_light", Vector3(x + 0.42, 1.44, 0.213), Vector3(0.72, 1.0, 0.022))
	_box("steel", Vector3(x - 0.039, 1.43, 0.241), Vector3(0.047, 1.05, 0.034))
	_box("stone", Vector3(x, 0.862, 0.244), Vector3(1.94, 0.077, 0.19))


func _door(group: Node3D, trim: String, opened: bool) -> Node3D:
	var hinge := Node3D.new()
	hinge.name = "DoorHinge"
	hinge.position = Vector3(-0.62, 0, 0.008)
	hinge.rotation.y = PI * 0.48 if opened else 0.0
	group.add_child(hinge)
	var leaf := AnimatableBody3D.new()
	leaf.sync_to_physics = false
	hinge.add_child(leaf)
	_collider(leaf, Vector3(0.62, 1.02, 0), Vector3(1.24, 2.04, 0.101))
	_batch = Kit.new()
	_box(trim, Vector3(0.62, 1.02, 0.0), Vector3(1.24, 2.04, 0.101))
	_box("wood", Vector3(0.62, 0.63, 0.058), Vector3(1.05, 1.09, 0.033))
	_box("glass", Vector3(0.62, 1.61, 0.061), Vector3(0.91, 0.57, 0.035))
	for direction in [-1.0, 1.0]:
		_box("steel", Vector3(1.10, 1.03, direction * 0.09), Vector3(0.116, 0.055, 0.087))
	_box("wood", Vector3(.62,1.248,.063), Vector3(1.106,.061,.041))
	_box("amber", Vector3(.62,1.937,.064), Vector3(.91,.037,.041))
	_batch.finish(leaf,_paint)
	_batch = null
	return hinge


func _wall(body: StaticBody3D, paint: String, center: Vector3, size: Vector3) -> void:
	_box(paint, center, size)
	_collider(body, center, size)


func _box(paint: String, center: Vector3, size: Vector3) -> void:
	_record(paint, center, size, Basis.IDENTITY)


func _record(paint: String, center: Vector3, size: Vector3, basis: Basis) -> void:
	var tile: int = Kit.PLASTER if paint in FACADES else SURFACES.get(paint,Kit.SOLID)
	var tone := Color(DRESS.get(paint,paint))
	_batch.origin = center
	_batch.rotation = basis
	_batch.box(Vector3.ZERO,size,tile,tone)
	# Undersides of ceilings, lamps and awnings are visible from inside.
	if center.y > 1.8:
		var half := size*.5
		_batch.quad(-half,Vector3(half.x,-half.y,-half.z),Vector3(half.x,-half.y,half.z),
			Vector3(-half.x,-half.y,half.z),Vector3.DOWN,tile,Vector2.ONE,tone)


func _collider(body: PhysicsBody3D, center: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
	var node := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = size
	node.shape = bounds
	node.transform = Transform3D(basis, center)
	body.add_child(node)


func _single(parent: Node3D, paint: String, center: Vector3, size: Vector3) -> void:
	var box := MeshInstance3D.new()
	box.mesh = _shape
	box.position = center
	box.scale = size
	box.material_override = _material(paint)
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(box)


func _material(paint: String) -> Material:
	if not _palette.has(paint):
		var coat := StandardMaterial3D.new()
		coat.albedo_color = Color(DRESS.get(paint, paint))
		coat.roughness = .88
		_palette[paint] = coat
	return _palette[paint]


func _ground(regions: Node3D, point: Vector2) -> float:
	return float(regions.call("height_at", point.x, point.y))


func _planar_distance_squared(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length_squared()


func _fail(message: String) -> bool:
	last_error = message
	return false


func _clear_active() -> void:
	for id in _active.keys():
		_unload_front(id)


func _unload_front(id: String) -> void:
	var scene: Node3D = _active[id].scene
	if is_instance_valid(scene):
		remove_child(scene)
		scene.queue_free()
	_active.erase(id)
