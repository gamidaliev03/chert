extends SceneTree

const Map:=preload("res://world/regions.gd")
const Sun:=preload("res://world/brod/finishes.gd")
const Plan:=preload("res://world/north/survey.gd")
const Shore:=preload("res://world/north/reflection.gd")
var visits:=0
var failures:=0
var checks:=0
var zone:Map


func _initialize() -> void:
	_run.call_deferred()


func _check(condition:bool,label:String)->void:
	checks+=1
	if not condition:
		failures+=1
		if failures<8:
			push_error(label)


func _arrive(point:Vector3)->void:
	zone.follow(point,true)
	zone.set_process(false)
	while zone.warming():
		zone._process(.016)
		await process_frame
	await physics_frame
	await process_frame
	visits+=1
	_check(zone._road_cache.size()<=Map.ROAD_LIMIT,"Лимит участков дорог")
	_check(zone._road_lru.size()==zone._road_cache.size(),"Очередь дорог")
	_check(zone._road_triangles>0 and zone._road_triangles<=Map.ROAD_TRIANGLES,"Предел треугольников")
	var total:=0
	var unique:={}
	for tile:Vector2i in zone._road_lru:
		_check(not unique.has(tile),"Двойной ключ")
		unique[tile]=true
		var row:Dictionary=zone._road_cache[tile]
		total+=int(row.size)
		_check(row.base is ArrayMesh and row.solid is ConcavePolygonShape3D,"Геометрия и столкновения загружены")
		if not zone._cells.has(tile):
			continue
		var body:Node=zone._cells[tile].get_node_or_null("RoadCollision")
		_check(body!=null and body.get_child_count()==1 and body.get_child(0).shape==row.solid,"Та же поверхность под ногами")
	_check(total==zone._road_triangles,"Размер буфера дорог")
	_check(zone._cells.size()<=25,"Прежние районы выгружены")


func _heights()->void:
	var land:=zone._terrain
	var marks:={}
	for ix in [-79,-17,-16,-15,-1,0,15,16,152]:
		for iz in [-582,-16,-9,-1,0,28,47,203]:
			var cell:=Vector2i(ix,iz)
			marks[cell]=land._height_at(cell)
			_check(is_finite(marks[cell]),"Без бесконечной высоты")
	for epoch in 3:
		for count in land.MAX_PAGES+64:
			var point:=Vector2i((count+1)*16-3274,16*epoch-34)
			var h:float=land._height_at(point)
			_check(is_finite(h) and h==land._height_at(point),"Повторное обращение к высоте")
		_check(land._height_ring.size()==land.MAX_PAGES and land._height_map.size()==land.MAX_PAGES,"Стабильный объём буфера")
		for cell:Vector2i in marks:
			_check(absf(land._height_at(cell)-marks[cell])<.000001,"Высота после вытеснения "+str(cell))


func _luminance()->void:
	var before:=Sun.sun_position(0.)
	for tick in range(1,1441):
		var next:=Sun.sun_position((tick%1440)/60.)
		_check(before.distance_to(next)<.039,"Скачок тени, минута "+str(tick))
		before=next
	var water:ImageTexture=zone.quay._bank_paint
	_check(water!=null and Vector2i(water.get_size())==Shore.SIZE,"Профиль набережной")
	var depths:=[]
	for z in [-80.,-70.,-60.,-28.,-22.]:
		for hand in [-1.,1.]:
			var x:float=Plan.BRIDGE_X+hand*1.76
			var bottom:=Plan.pier_bottom(zone,x,z)
			var min_base:=INF
			for i in 9:
				var u:float=lerpf(-.47,.47,i/8.)
				for j in 9:
					var v:float=lerpf(-.59,.59,j/8.)
					min_base=minf(min_base,Plan.earth(zone,x+u,z+v))
			_check(min_base>=bottom+.08,"Углы опоры погружены в склон")
			depths.append(snappedf(min_base-bottom,.01))
	print("Опоры Солнечного моста, запас м ",depths)


func _run()->void:
	zone=Map.new()
	root.add_child(zone)
	zone.set_process(false)
	var start:=zone.stop("brod_station")
	_check(start.is_finite(),"Есть городская остановка")
	_luminance()
	for trip in 2:
		for pos:Vector3 in [start,zone.stop("bereg_station"),zone.site("kunis_hall")]:
			await _arrive(pos)
	await _arrive(start)
	_check(zone._road_hits>0,"Быстрая повторная загрузка города")
	_heights()
	print("Возврат в город · визитов ",visits,", повторных загрузок дорог ",zone._road_hits,", страниц ",zone._terrain._height_map.size(),", проверок ",checks,", ошибок ",failures)
	zone.queue_free()
	await process_frame
	quit(int(failures>0))
