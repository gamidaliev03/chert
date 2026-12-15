extends RefCounted

const CAST := preload("res://art/brod/cast.png")
const IDS := ["hero","rita","sanya","valentina","lekha","driver_kostya","mikhailych","olya","timur","zhenya","petrovich","lida","officer_lavrin","ambulance_chief","mayor","worry"]
const NAMES := [
	["артём зуев","артём"],["рита","риту","ритой"],["санёк","санька","саньку","саньком"],["валентина","мама","мамой"],["лёха","лёху","лёхи","лёхой"],["костя","костик","костю","костей"],["михалыч","илья михайлович"],["оля","олей","оли"],["тимур"],["женя","жени"],["петрович"],["лида","лиде","лидой"],["лаврин","участковый"],["начальник","начальника","бригадир скорой"],["мэр","мэра"],[]
]
const ROLES := {"mother":3,"boss":13,"chief":13,"officer":12,"mikhail":6,"kostya":5,"driver":5,"phone":0,"pockets":0,"jacket":2,"kitchen_table":13,"intro_result":2}

static func select(id: String, title: String, kicker: String, speaker: String) -> int:
	if IDS.has(speaker):
		return IDS.find(speaker)
	if ROLES.has(speaker):
		return ROLES[speaker]
	if ROLES.has(id):
		return ROLES[id]
	for line in [title,kicker]:
		var t := " "+str(line).to_lower().replace("·"," ").replace("«"," ").replace("»"," ").replace(","," ").replace("."," ").replace("!"," ").replace("?"," ")+" "
		for ix in NAMES.size():
			for word: String in NAMES[ix]:
				if t.contains(" "+word+" "):
					return ix
	return -1

static func portrait(ix: int) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = CAST
	var slot := Vector2(CAST.get_size())/4.0
	atlas.region = Rect2(Vector2(ix%4,floori(float(ix)/4.0))*slot+Vector2.ONE*3.0,slot-Vector2.ONE*6.0)
	atlas.filter_clip = true
	return atlas

static func insert(parent: Control, ix: int, extent: float) -> TextureRect:
	var face := TextureRect.new()
	face.texture = portrait(ix)
	face.custom_minimum_size = Vector2.ONE*extent
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://ui/portrait.gdshader")
	face.material = shader
	parent.add_child(face)
	return face
