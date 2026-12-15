extends RefCounted

## The plan is cheap to keep with the atlas. Only the currently streamed
## cells contain meshes, labels or physical volumes.
const Survey := preload("res://world/towns/survey.gd")
const TownHouse := preload("res://world/towns/architecture.gd")
const Furniture := preload("res://world/towns/furniture.gd")
const Pavilion := preload("res://world/towns/pavilion.gd")
const Kit := preload("res://world/towns/batch.gd")
const Paving := preload("res://world/towns/paving.gd")
const Terrain := preload("res://world/region_terrain.gd")
const Finishes := preload("res://world/brod/finishes.gd")

var _charts := {}
var _cells := {}
var _surface := ShaderMaterial.new()
var _stone := ShaderMaterial.new()
var _paint := Finishes.frontage()
var _pools := ShaderMaterial.new()
var _halo := ShaderMaterial.new()


func _init() -> void:
	_surface.shader = preload("res://world/towns/facade.gdshader")
	_surface.set_shader_parameter("fronts",Finishes.FRONTS)
	_surface.set_shader_parameter("surfaces",Finishes.SURFACES)
	_stone.shader = preload("res://world/towns/paving.gdshader")
	_stone.set_shader_parameter("surfaces",Finishes.SURFACES)
	_pools.shader = preload("res://world/towns/pools.gdshader")
	_halo.shader = preload("res://world/brod/glow.gdshader")
	set_hour(8.)


func install(regions) -> void:
	_charts.clear()
	_cells.clear()
	for id: String in Survey.TOWNS:
		var origin: Vector2 = regions._towns[id]
		var chart := []
		_charts[id] = {"bounds":Rect2(origin-Vector2(146.,138.),Vector2(365.,281.)),"paths":chart}
		for p: Array in Survey.parcels(id):
			var offset := Vector2(p[0],p[1])
			var center := origin+offset
			var extent := Vector2(p[2],p[3])*.5
			var style := str(p[7]) if p.size()>7 else ""
			var cell := Terrain.cell(center)
			if style in ["arcade","night","casino"]:
				# Keep each upper gallery and its supporting frame in one cell.
				cell = Terrain.cell(center+Vector2(0,2.86 if p[5]==0 else -2.86))
			var blocks: Dictionary = _cells.get_or_add(cell,{"id":id,"origin":origin,"streets":{}})
			var group := Vector2i(floori((offset.x+32.)/64.),floori((offset.y+34.)/68.))
			blocks.streets.get_or_add(group,[]).append(p)
			if style!="kiosk":
				chart.append({"kind":"building","start":center-extent,"end":center+extent})
			regions._stamp("town_lot",center,{})
		for road: Array in Survey.streets(id):
			chart.append({"kind":"road","start":origin+road[0],"end":origin+road[1],"width":road[2]})
		_resurface(regions,origin)
		# Keep the timetable, stop position and scenery exclusion. The four
		# urban platforms use their own shelter in place of the village model.
		var stop: Vector3 = regions.stop(id+"_station")
		for parcel: Dictionary in regions._objects.get(Terrain.cell(Vector2(stop.x,stop.z)),[]):
			if parcel.kind=="stop" and stop.is_equal_approx(parcel.at):
				parcel.kind = "town_stop"


func _resurface(regions, base: Vector2) -> void:
	var area := Rect2(base-Vector2(114,30),Vector2(228,55))
	var first := Terrain.cell(area.position)
	var last := Terrain.cell(area.end)
	for z in range(first.y,last.y+1):
		for x in range(first.x,last.x+1):
			for edge: Array in regions._segments.get(Vector2i(x,z),[]):
				if edge[5]=="trail" and edge[4]>=2.4 and area.has_point(edge[0]):
					edge[5] = "pavement"


func build_cell(regions, where: Vector2i, tile: Node3D) -> void:
	if not _cells.has(where):
		return
	var layout: Dictionary = _cells[where]
	var style := Survey.TOWNS.find(layout.id)
	var host := Node3D.new()
	host.name = "Quarter_"+str(layout.id)
	tile.add_child(host)
	if where==Terrain.cell(layout.origin):
		var metal := Kit.new()
		var paint := Kit.new()
		Pavilion.new().build(host,regions,layout.origin,layout.id,metal,paint)
		if DisplayServer.get_name()!="headless":
			_porch(host,regions,layout.origin,style,metal,paint)
		metal.publish(host,"Shelter",_surface,125.)
		paint.publish(host,"ShelterPosts",_paint,116.)
		Kit.haloes(host,paint.bulbs,1.276,_halo)
		var paving := Paving.new(regions,layout.origin,layout.id)
		if DisplayServer.get_name()!="headless":
			paving.build()
		var details := Furniture.new()
		details.build(host,regions,layout.origin,layout.id,paving)
		details.publish(_paint,_halo)
		paving.publish(host,_stone,_pools)
	for group: Vector2i in layout.streets:
		var batch := TownHouse.new(host,regions,style)
		for p: Array in layout.streets[group]:
			batch.build(p,Vector2(layout.origin)+Vector2(p[0],p[1]))
		batch.publish(_surface,_paint,"Block%d_%d" % [group.x,group.y])


func _porch(host: Node3D, regions, base: Vector2, style: int, metal: Kit, paint: Kit) -> void:
	# A direction board on the side of the existing lavatory. The entrance
	# and the ticket window are on its southern side.
	var source: Vector3 = regions._surface_point(base+Vector2(-8.7,13.5))
	var face := source+Vector3.RIGHT*.203
	var color: Color = Pavilion.COLOR[style]
	metal.frame(face,PI*.5)
	paint.frame(face,PI*.5)
	metal.box(Vector3(.0,1.344,.01),Vector3(2.621,2.234,.089),Pavilion.PORCELAIN,color)
	paint.box(Vector3(.0,1.755,.062),Vector3(2.638,.066,.086),Kit.METAL,Kit.CREAM)
	metal.panel(.0,.343,.071,2.414,1.329,Pavilion.MURAL,Pavilion.CAP[style],1,float(style))
	paint.word(host,Vector3(.0,2.092,.092),"←  ТУАЛЕТ",.35,2.293,Kit.PALE,33.)
	paint.box(Vector3(.0,2.644,.173),Vector3(3.253,.207,.15),Kit.METAL,color)


func map_geometry(area: Rect2) -> Array:
	var result := []
	for town: Dictionary in _charts.values():
		if not area.intersects(town.bounds):
			continue
		for record: Dictionary in town.paths:
			if Rect2(record.start,record.end-record.start).abs().grow(3.).intersects(area):
				result.append(record)
	return result


func set_hour(hour: float) -> void:
	var night := 1.-Finishes.daylight(hour)
	_surface.set_shader_parameter("hour",hour)
	for material: ShaderMaterial in [_pools,_surface,_paint,_stone,_halo]:
		material.set_shader_parameter("night",night)


func rainfall(amount:float) -> void:
	_stone.set_shader_parameter("brod_drizzle",amount)


func set_weather(season: int, wetness: float) -> void:
	_pools.set_shader_parameter("wet",wetness)
	for material: ShaderMaterial in [_surface,_paint,_stone]:
		material.set_shader_parameter("season",season)
		material.set_shader_parameter("wet",wetness)
