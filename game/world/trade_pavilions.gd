extends RefCounted

const BarberStation := preload("res://art/barber/station.gd")
const LipkiGrill := preload("res://world/lipki_grill.gd")
const Business := preload("res://sim/rural_kiosk.gd")
const MfoCounter := preload("res://world/mfo_counter.gd")
const Terrain := preload("res://world/region_terrain.gd")
const Builder := preload("res://world/brod/block_mesh.gd")
# Locations are measured from a town centre except for Brod's market-side door.
const ADDRESSES := {
	"brod": {"name":"Самобранка", "offset":Vector2(36,63), "opens":7, "closes":23, "shop":true},
	"lipki": {"name":"Сельмаг № 2", "offset":Vector2(4,-12), "opens":8, "closes":19, "shop":true},
	"yar": {"name":"Вторые руки", "offset":Vector2(28,4), "opens":9, "closes":20, "rate":0.64},
	"plyos": {"name":"Окно на перевале", "offset":Vector2(0,-16), "opens":7, "closes":17, "rate":0.74},
	"bereg": {"name":"Квитанция у моря", "offset":Vector2(-16,0), "opens":12, "closes":23, "rate":0.83},
}
const CREAM := Color("#f2dfaf")
const BLUE := Color("#527880")
const CHERRY := Color("#884b47")
var lots := {}
var paint := ShaderMaterial.new()

func _init() -> void:
	paint.shader = preload("res://world/brod/frontage.gdshader")
	paint.set_shader_parameter("paint", preload("res://world/brod/facades.webp"))

func install(region) -> void:
	lots.clear()
	for town: String in ADDRESSES:
		var property: Dictionary = ADDRESSES[town]
		var p: Vector2 = property.offset
		if town != "brod":
			p += Vector2(region._towns[town])
		var origin: Vector3 = region._surface_point(p)
		if town == "yar":
			region._sites[BarberStation.SITE] = origin + BarberStation.VISITOR
			region._markers[town].append({"kind":BarberStation.SITE, "name":"Парикмахерская «Вихор»", "at":origin+BarberStation.VISITOR})
		if town == "lipki":
			var grill: Vector3 = region._surface_point(p + LipkiGrill.OFFSET)
			region._sites[Business.SITE] = grill
			region._markers[town].append({"kind":Business.SITE, "name":Business.TITLE, "at":grill})
			lots.get_or_add(Terrain.cell(p + LipkiGrill.OFFSET), []).append({"town":town, "grill":true, "at":grill})
		if town == "plyos":
			region._sites[MfoCounter.SITE] = origin + MfoCounter.DESK
			region._markers[town].append({"kind":MfoCounter.SITE, "name":MfoCounter.TITLE, "at":origin + MfoCounter.DESK})
		region._sites["trade_" + town] = origin
		region._markers[town].append({"kind":"trade_" + town, "name":property.name, "at":origin})
		region._stamp("trade_lot", p, {})
		lots.get_or_add(Terrain.cell(p), []).append({"town":town, "at":origin})

func build_cell(tile: Vector2i, parent: Node3D) -> void:
	for lot: Dictionary in lots.get(tile, []):
		var town: String = lot.town
		if lot.get("grill",false):
			LipkiGrill.build(parent,lot.at,paint,_label)
			continue
		var data: Dictionary = ADDRESSES[town]
		var shop: bool = data.get("shop", false)
		var node := Node3D.new()
		node.name = "Trade_" + town
		parent.add_child(node)
		node.position = lot.at
		var b := Builder.new()
		var color := CHERRY if shop else BLUE
		b.box(Vector3(0,-.18,0),Vector3(7.6,.38,6.6),11,CREAM,2.4,true)
		b.box(Vector3(0,1.56,-3.1),Vector3(7.5,3.12,.16),1,color,2.5,true)
		for hand: float in [-1.,1.]:
			b.box(Vector3(hand*3.67,1.55,0),Vector3(.15,3.1,6.34),1,CREAM,2.5,true)
			b.box(Vector3(hand*2.60,1.55,3.08),Vector3(2.28,3.1,.15),6,CREAM,2.2,true)
		b.box(Vector3(0,3.22,0),Vector3(7.86,.22,6.9),4,color)
		b.box(Vector3(0,2.99,3.27),Vector3(7.44,.70,.16),4,color)
		_label(node,data.name.to_upper(),Vector3(0,3.0,3.37),.009)
		_label(node,"%02d–%02d" % [data.opens,data.closes],Vector3(2.62,1.64,3.22),.005)
		b.box(Vector3(2,.52,-1.12),Vector3(2.25,1.04,.85),3,CREAM,1.4,true)
		b.box(Vector3(2,1.11,-1.15),Vector3(2.35,.12,.99),4,color)
		b.box(Vector3(2.30,1.30,-1.20),Vector3(.37,.3,.31),4,Color("#434f4c"))
		if shop:
			for point: Vector2 in [Vector2(-2.22,2.23),Vector2(2.35,1.90)]:
				b.box(Vector3(point.x,.42,point.y),Vector3(1.12,.84,.60),3,CREAM,1.3,true)
			b.box(Vector3(-2.88,1.05,-.65),Vector3(.15,2.10,3.24),3,CREAM,1.5,true)
			for level in 3:
				b.box(Vector3(-2.64,.26+level*.61,-.65),Vector3(.61,.075,3.24),4,color,1.0,true)
			_label(node,"ЧАЙ     /     ТРИКОТАЖ",Vector3(-1.57,2.22,-2.92),.0055)
		else:
			_label(node,"ОЦЕНКА  ·  ВЫПЛАТА",Vector3(1.65,1.92,-2.94),.0055)
		if town == "yar":
			var barber_station := BarberStation.new()
			node.add_child(barber_station)
			barber_station.build(b)
		if town == "plyos":
			MfoCounter.build(b, node, _label)
		b.finish(node,paint)
		if shop:
			for sku: String in ["tea","sweater","stew","water"]:
				var goods := Builder.new()
				var holder := Node3D.new()
				holder.name = sku
				holder.add_to_group("trade_stock")
				holder.set_meta("trade_town", town)
				holder.set_meta("trade_sku", sku)
				node.add_child(holder)
				for i in 3:
					if sku in ["stew","water"]:
						var x := -2.22 if sku == "stew" else 2.35
						var z := 2.23 if sku == "stew" else 1.90
						var height := .25 if sku == "stew" else .43
						var center := Vector3(x+(i-1)*.27,.86+height*.5,z)
						goods.box(center,Vector3(.21,height,.20),4,CHERRY if sku=="stew" else BLUE,.7)
						goods.box(center+Vector3.UP*(height*.5+.015),Vector3(.21 if sku=="stew" else .09,.035,.17 if sku=="stew" else .09),4,CREAM)
					elif sku == "sweater":
						goods.box(Vector3(-2.57,.98 + i*.083,-1.6),Vector3(.41,.083,.61),3,Color("#81736f") if i==1 else BLUE,1.)
					else:
						goods.box(Vector3(-2.55,1.01,.15+i*.225),Vector3(.21,.24,.18),4,Color("#77805b"),1.)
						goods.box(Vector3(-2.55,1.04,.25+i*.225),Vector3(.15,.09,.016),0,CREAM,1.)
				goods.finish(holder,paint)

func _label(parent: Node3D, caption: String, place: Vector3, scale_px: float) -> void:
	var label := Label3D.new()
	label.font = preload("res://ui/fonts/GolosText.ttf")
	label.text = caption
	label.font_size = 36
	label.outline_size = 3
	label.pixel_size = scale_px
	label.position = place
	label.visibility_range_end = 48.0
	parent.add_child(label)
