extends RefCounted

## The illustrated atlas is retained for buses, boats and delivery jobs.
## Walkable neighbourhoods are compact, in world metres. The boundary is a
## transfer stop, never a forced teleport or an out-of-bounds reset.
const Atlas:=preload("res://world/region_atlas.gd")
const Census:=preload("res://sim/population.gd")
const River:=preload("res://world/north/survey.gd")
const BROD:=Rect2(-384.,-174.,734.,490.)
const PANELS:=[
	Rect2(-375.,20.,434.,282.),   # Old yards, cooperative and foundry
	Rect2(-72.,-28.,158.,320.),   # Sadovaya, market, park and fair
	Rect2(-167.,-163.,311.,101.), # North terrace
	Rect2(-96.,-105.,137.,128.),  # River and the bridge
	Rect2(133.,72.,210.,237.),    # Residential lanes east of the tracks
	Rect2(60.,110.,100.,39.),     # Footway from the mall
]
const HUBS:=["brod","yar","plyos","tumannyi_log","bereg"]
const STATIONS:=["brod_pier","advokatura_pier"]
const AROUND:={
	"brod": ["Рынок","Часовая площадь","Ярмарка","Старая литейная"],
	"yar": ["Рыбацкий мост","Берёзовка","Крутой Лог","Плотина"],
	"plyos": ["Автовокзал","Выселки","Горки","Подножье"],
	"tumannyi_log": ["Рынок запчастей","Камыши","Торфяное","Ольховка"],
	"bereg": ["Набережная","Цветущий Сад","Бухта","Дальняя Коса"],
}
const GATE:={
	"brod_pier":"Южная набережная",
	"advokatura_pier":"Остров адвокатуры"
}
var zones:Array[Rect2]=[]
var ids:=PackedStringArray()
var range_map:Dictionary={}
var names:Dictionary={}
var preferred:Dictionary={}
var towns:Dictionary={}
var _which:=-1
var region:int=0


func _init() -> void:
	for panel:Rect2 in PANELS:
		_add("brod",panel)
	for record:Array in Census.ATLAS:
		var id:String=record[0]
		var main:bool=record[5]==""
		var base:=Atlas.world(Atlas.SETTLEMENTS[id])
		names[id]=record[1]
		preferred[id]=id if main else record[5]
		towns[id]=base
		if id!="brod":
			var reach:=Vector2(118.,118.) if main else Vector2(102.,83.)
			_add(id,Rect2(base-reach,reach*2.))
	# The pier and the island are distinct neighbourhoods with a ferry.
	var harbor:=Atlas.world(Atlas.BROD_PIER)
	var island:=Atlas.world(Atlas.ISLAND_PIER)
	names.merge(GATE)
	towns["brod_pier"]=harbor
	towns["advokatura_pier"]=island
	_add("brod_pier",Rect2(harbor-Vector2(96.,89.),Vector2(201.,173.)))
	var office:=Atlas.ISLAND_WORLD+Vector2(-39.,18.)
	_add("advokatura_pier",Rect2(island,office-island).abs().grow(43.))


func _add(id:String,rect:Rect2) -> void:
	var offset:=zones.size()
	zones.append(rect)
	ids.append(id)
	for iy in range(floori(rect.position.y/128.),floori(rect.end.y/128.)+1):
		for ix in range(floori(rect.position.x/128.),floori(rect.end.x/128.)+1):
			var group:Array=range_map.get_or_add(Vector2i(ix,iy),[])
			group.append(offset)


func _nearest(p:Vector2) -> String:
	var town:=""
	var best:=INF
	for id:String in towns:
		var d:=p.distance_squared_to(towns[id])
		if d<best:
			best=d
			town=id
	return town


func fit(world) -> void:
	# Protect every existing door. Remote businesses, service stations and
	# quest addresses keep a pedestrian corridor back to their host town.
	if not is_instance_valid(world) or region==world.get_instance_id():
		return
	region=world.get_instance_id()
	for source:Dictionary in [world._sites,world._stops,world._homes]:
		for point:Vector3 in source.values():
			if not point.is_finite():
				continue
			var p:=Vector2(point.x,point.z)
			if probe(p)>7.:
				continue
			var id:=_nearest(p)
			var home:Vector2=towns[id]
			var span:=home.distance_to(p)
			_add(id,Rect2(p-Vector2.ONE*25.,Vector2.ONE*50.))
			if span<315.:
				var parts:=ceili(span/24.)
				for k in range(1,parts):
					var mid:=home.lerp(p,float(k)/parts)
					if probe(mid)<13.:
						_add(id,Rect2(mid-Vector2.ONE*21.,Vector2.ONE*42.))


func probe(at:Vector2) -> float:
	_which=-1
	var key:=Vector2i(floori(at.x/128.),floori(at.y/128.))
	if not range_map.has(key):
		return -INF
	var best:=-INF
	for i:int in range_map[key]:
		var zone:=zones[i]
		if not zone.has_point(at):
			continue
		var inner:=at-zone.position
		var outer:=zone.end-at
		var d:=minf(minf(inner.x,outer.x),minf(inner.y,outer.y))
		if d>best:
			best=d
			_which=i
	return best


func label(at:Vector2) -> String:
	probe(at)
	return ids[_which] if _which>=0 else ""


func closest(at:Vector2) -> String:
	var current:=label(at)
	return current if current!="" else _nearest(at)


func district(at:Vector2) -> String:
	var id:=label(at)
	if id!="brod":
		return names.get(id,"Междугородняя дорога")
	if at.y< -59.:
		return "Заречье"
	if at.y< -16. and absf(at.x+45.)<6.:
		return "Солнечный мост"
	if at.x>129.:
		return "Восточные дворы"
	if at.x< -231. and at.y>201.:
		return "Литейные мастерские"
	if at.x< -136.:
		return "Кооперативный бульвар"
	if at.x< -43. and at.y>=24.:
		return "Старые дворы"
	if at.y<13.:
		return "Набережная"
	if at.x>27. and at.y>217.:
		return "Ярмарка"
	if at.x>44. and at.y>162.:
		return "Парк «Без сдачи»"
	if at.x>14. and at.y>49. and at.y<78.:
		return "Центральный рынок"
	if at.y>154.:
		return "Садовая"
	return "Солнечный Брод"


static func from3(pos:Vector3) -> Vector2:
	return Vector2(pos.x,pos.z)


static func bridge_step(a:Vector3,b:Vector3,land) -> Vector3:
	# Walkers must use the deck, not the bottom of the river directly
	# under it. Join the upper and lower streets at open intersections.
	if not is_instance_valid(land) or not BROD.has_point(from3(a)) or not BROD.has_point(from3(b)):
		return Vector3.INF
	var on_deck:=a.z>=-100.8 and a.z< -13. and absf(a.x+45.)<3.3 and a.y>River.bridge(land,a.x,a.z)-1.
	var up:=b.z<= -65.
	if on_deck:
		if absf(b.x+45.)<2.5 and b.z<-14. and b.z>=-100. and b.y>River.bridge(land,b.x,b.z)-.6:
			return b
		var z:float=clampf(a.z+(-12. if up else 12.),-102.1,-10.8)
		return Vector3(-45.,River.walk_height(land,-45.,z),z)
	if not up and a.z>=-15. and a.z<54. and b.z>40. and b.x> -20.:
		if a.x> -59. and a.x< -34. and a.z<37.5:
			return Vector3(-46.,land.height_at(-46.,38.6),38.6)
		if a.z>=36. and a.x< -33.:
			return Vector3(-32.6,land.height_at(-32.6,44.65),44.65)
		if a.z>=37. and a.x< -19.5:
			return Vector3(-18.7,.12,47.)
		if a.x<1.67 and a.z>=43. and a.z<=51. and b.z>52.:
			return Vector3(2.45,.06,47.)
	if (a.z< -64.)==up:
		return Vector3.INF
	if up:
		if a.z>44.:
			if a.x>1.4 and a.x<37. and a.z>53.:
				return Vector3(2.47,0.,maxf(47.,a.z-21.)) if a.x<5.7 else Vector3(14.85,.01,47.)
			if a.x> -34. and a.x<6. and a.z>52.:
				return Vector3(2.43,.0,a.z) if absf(a.x-2.43)>1.6 else Vector3(2.43,.0,47.)
			if a.x<-66. and a.z>48.:
				return Vector3(-48.,land.height_at(-48.,38.),38.)
		if a.z>33. and a.x> -33.:
			if a.x> -20.:
				if a.x>2.8 and absf(a.z-47.)>1.72:
					return Vector3(maxf(a.x,2.5),.0,47.)
				return Vector3(-20.,.0,47.)
			return Vector3(-44.5,land.height_at(-44.5,39.),39.)
		if a.z>26. and absf(a.x+46.)>4.:
			return Vector3(-46.,land.height_at(-46.,38.),38.)
		if a.z< -1. and absf(a.x+45.)>2.1:
			return Vector3(-45.,River.walk_height(land,-45.,-9.6),-9.6)
		return Vector3(-45.,River.walk_height(land,-45.,-16.),-16.)
	if absf(a.x+45.)>1.36:
		if a.z<-108. or a.z> -99.:
			return Vector3(a.x,River.walk_height(land,a.x,-103.),-103.)
		return Vector3(-45.,River.walk_height(land,-45.,-103.),-103.)
	return Vector3(-45.,River.walk_height(land,-45.,-95.),-95.)

