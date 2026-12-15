extends RefCounted

## Door anchors, in world space at foot level. Build after the landscape has
## its lots, once per seed. A second entrance shares its building's identity.
const Entrances := preload("res://world/neighbors/entrances.gd")
const Reach := preload("res://core/interaction_reach.gd")
const Plan := preload("res://world/north/survey.gd")
const North := preload("res://world/north/fronts.gd")
const Towns := preload("res://world/towns/survey.gd")
const Estate := preload("res://world/estate/catalog.gd")
const Road := preload("res://sim/market_road.gd")
const RADIUS := 2.25
const CELL := 6.
# The little row in Neighborhood and the returns in GardenStreet are
# hand-placed meshes (neither source is part of the streamed parcel plan).
# [x,z,floors,clockwise quarter turns,floor level], with Sadovaya 12 first.
const SADOVAYA := [
	[-10.33,203.14,4,0,.0],
	[-18.4,6.5,4,0,.0],[-11.6,19.,4,0,.0],[25.,45.,5,2,.0],
	[26.,74.,4,2,.0],[-13.,116.,5,0,.0],[-9.2,162.,4,0,.0],
	[25.,183.,4,2,.0],[-8.,213.6,5,0,.0],[-10.44,189.98,4,0,.0],
	[-8.63,173.65,5,1,.0],[-24.3,168.19,4,1,-.125],[-31.76,201.3,5,1,-.112],
	[-24.76,128.29,3,0,-.11],[-27.23,93.,4,1,-.129],[-13.82,32.68,4,0,.0],
	[32.97,165.19,5,-1,-.163],[25.23,166.97,3,0,-.14],
	[33.94,200.12,5,-1,-.132],[39.82,216.07,4,0,.0],[25.63,15.,4,2,-.148]
]
const STREETS := ["Уездная","Базарная","Кирпичная","Слободка","Швейная"]
const QUAY := ["Панорамная","Бечева","Часовая","Бульвар","Яблоневая"]
const DISTRICTS := ["Яр","Плёс","Туманный Лог","Кунис"]
const MARKET := Vector3(18.42,.04,60.26)

var houses := {}
var doors: Array[Dictionary] = []
var climbs: Array = [[],[],[]]
var cells := {}
var fronts := {}
var _world_id := 0
var _seed := 0
var _n := 0


class TerracePlan extends "res://world/hill/fronts.gd":
	func _house(_v: int) -> void:
		pass # No facade meshes needed while compiling the address book.


class TerraceList extends "res://world/hill/stock.gd":
	var list: Array[Dictionary] = []

	# Use the artist's seeded placement function itself. It stamps a house
	# once and omits the gaps occupied by the market and fruit trees.
	func street(id:String,s:float,x:float,height:float,_angle:=.0,
			_size:=Vector3.ONE,_sight:=MIDDLE,_banked:=false) -> void:
		var v := id.trim_prefix("Terrace").to_int()
		var floors: int = [2,3,3,2,4,3,2,4][v]
		if road.id == 0:
			floors = 2 + int(v in [1,3,7])
		list.append({"meters":s,"offset":x,"floors":floors,
			"at":road.pos(s,x,height),"course":road.id,"scale_":Vector2(_size.x,_size.y),"variant":v})


func ensure(land) -> bool:
	if not is_instance_valid(land) or land._homes.is_empty():
		return false
	if land.get_instance_id()==_world_id and land._seed==_seed and land._homes.size()==_n:
		return true
	_world_id = land.get_instance_id()
	_seed = land._seed
	_n = land._homes.size()
	houses.clear()
	doors.clear()
	cells.clear()
	fronts.clear()
	_rows()
	_west(land)
	_north(land)
	_quarters(land)
	_cottages(land)
	_properties(land)
	var gate := _door("hill_gate",MARKET,Vector3.BACK,0,"Улицы на холмах","hill_gate")
	gate.label = "На холмы пешком"
	var prior := land.get_node_or_null("CourtyardEntries") as Node3D
	if prior!=null:
		if prior.get_meta("seed",0)==_seed:
			for item: Dictionary in prior.get_meta("additions",[]):
				houses[item.id] = _door(item.id,item.at,item.normal,item.floors,item.address,
					item.sector,item.settlement,item.home_id)
			_prune()
			return true
		land.remove_child(prior)
		prior.queue_free()
	var start := doors.size()
	var porches := Entrances.new()
	porches.name = "CourtyardEntries"
	land.add_child(porches)
	porches.build(land,self)
	porches.set_meta("seed",_seed)
	porches.set_meta("additions",doors.slice(start))
	_prune()
	return true


func _prune() -> void:
	# A wall facing into another lot or buried below a steep bank has
	# been superseded by a built entrance. Keep the legacy landscape
	# anchors intact for the existing regional and story interactions.
	for q: Dictionary in doors.duplicate():
		if q.sector not in ["garden","house"] or houses[q.id].at==q.at:
			continue
		doors.erase(q)
		var a := cell(q.at-Vector3.ONE*RADIUS)
		var b := cell(q.at+Vector3.ONE*RADIUS)
		for x in range(a.x,b.x+1):
			for z in range(a.y,b.y+1):
				cells[Vector2i(x,z)].erase(q)


func hills(course: int) -> Array:
	var index := clampi(course,0,2)
	if climbs[index].is_empty():
		var road := Road.new(index)
		var stock := TerraceList.new(null,road,null)
		TerracePlan.new().build(stock)
		stock.list.sort_custom(func(a,b): return a.meters<b.meters)
		for i in stock.list.size():
			var item: Dictionary = stock.list[i]
			item.merge({"id":"hill%d_%03d"%[index,i+1],"home_id":"","sector":"hill",
				"address":"%s, %d"%[Road.NAMES[index],i+1],"settlement":"brod",
				"normal":Basis(Vector3.UP,-road.yaw(item.meters)).x * -signf(item.offset),
				"label":"Подъезд • %d эт."%item.floors})
		climbs[index] = stock.list
	return climbs[index]


static func cell(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x/CELL),floori(at.z/CELL))


func _door(id: String, at: Vector3, normal: Vector3, floors: int, address: String,
		sector: String, settlement := "brod", home := "") -> Dictionary:
	var entry := {
		"id":id,"at":at,"normal":normal,"floors":floors,"address":address,
		"sector":sector,"settlement":settlement,"home_id":home,
		"label":"Сени" if floors==1 else "Подъезд • %d эт."%floors
	}
	if not houses.has(id) and floors>0:
		houses[id] = entry
	doors.append(entry)
	# Overlap small lookup cells on insertion rather than probing nine
	# neighbourhoods per frame. Exact range and line of sight still apply.
	var a := cell(at-Vector3.ONE*RADIUS)
	var b := cell(at+Vector3.ONE*RADIUS)
	for x in range(a.x,b.x+1):
		for z in range(a.y,b.y+1):
			var bin: Array = cells.get_or_add(Vector2i(x,z),[])
			bin.append(entry)
	return entry


func nearest(at: Vector3, space: World3D) -> Dictionary:
	var best: Dictionary = {}
	var dist := RADIUS*RADIUS
	var key := cell(at)
	if not cells.has(key):
		return best
	for index: Dictionary in cells[key]:
		var offset: Vector3 = at-index.at
		var d := offset.length_squared()
		if d>dist or absf(offset.y)>1.54:
			continue
		if index.sector!="hill_gate" and offset.dot(index.normal)<-.84:
			continue
		if space!=null and not Reach.clear(space,at,index.at):
			continue
		best = index
		dist = d
	return best


func _rows() -> void:
	var copies := {}
	for i in SADOVAYA.size():
		var r: Array = SADOVAYA[i]
		var norm := Vector3.BACK.rotated(Vector3.UP,float(r[3])*PI*.5)
		var p := Vector3(r[0],r[4],r[1])
		var at := p+norm*3.89
		var number := 3+absi(roundi(p.z*3.-p.x*5.))%28
		if i==0:
			number = 12
			at = Vector3(-8.15,.0,207.45)
		var letter: int = copies.get(number,0)
		copies[number] = letter+1
		var suffix := "" if letter==0 else " • корп. %d"%(letter+1)
		_door("garden_%02d"%i,at,norm,r[2],"Садовая, %d"%number+suffix,"garden")


func _west(land) -> void:
	for group: Array in land._brod_blocks._lots.values():
		for q: Dictionary in group:
			var id := "court_%d_%d"%[roundi(q.at.x*10.),roundi(q.at.y*10.)]
			var bays := maxi(3,floori(q.w/(4.1 if q.style==3 else 3.25)))
			var x: float = -q.w*.5+1.5*q.w/bays
			# Arched lots sometimes drop the first-floor bay. Keep the
			# jamb on the solid half of the frontage in those cases.
			if q.arch and absf(x)<3.2:
				x = -minf(q.w*.5-.92,3.45)
			for side: int in [-1,1]:
				var p: Vector2 = q.at+Vector2(x,side*(q.d*.5+.36)).rotated(-q.angle)
				var y: float = q.base+q.entrances[0 if side<0 else 1]
				var norm := Vector3.BACK.rotated(Vector3.UP,q.angle)*side
				var addr := "%s, %d"%[STREETS[q.style],q.seed+1]
				var entry := _door(id,Vector3(p.x,y,p.y),norm,q.floors,addr,"west")
				fronts[entry.at] = {"lot":q,"side":side,"bays":bays,"x":x}


func _north(land) -> void:
	for j in North.BLOCKS.size():
		var group: Array = North.BLOCKS[j]
		for i in group.size():
			var row: Array = group[i]
			var z: float = row[0]
			var x: float = row[1]
			var w: float = row[2]
			var d: float = row[3]
			var river := z>=Plan.QUAY.position.y and z<=Plan.QUAY.end.y
			var base := Plan.walk_height(land,x,z) if river else Plan.earth(land,x,z)
			var high := base
			for a: float in [x-w*.5,x,x+w*.5]:
				for b: float in [z,z-d*.5,z-d]:
					high = maxf(high,Plan.earth(land,a,b))
			var floors := int(row[4])+maxi(0,ceili((high-base-3.6)/North.STORY))
			var bays := maxi(2,roundi(w/2.71))
			var front := x+(.0 if row.size()>6 or bays%2 else w*.5/bays)
			base = Plan.walk_height(land,front,z) if river else Plan.earth(land,front,z)
			var foot := Plan.walk_height(land,x,z) if river else Plan.earth(land,x,z)
			var entry := _door("quay_%d_%02d"%[j,i],Vector3(front,base,z+.43),Vector3.BACK,
				floors,"%s, %d"%[QUAY[j],i+1],"quay")
			fronts[entry.at] = {"x":x,"bays":bays,"step":w/bays,"shop":row.size()>6,
				"river":river,"top":foot+.866+floors*North.STORY}


func _quarters(land) -> void:
	for j in Towns.TOWNS.size():
		var town: String = Towns.TOWNS[j]
		var center: Vector2 = land._towns[town]
		var parcels := Towns.parcels(town)
		for i in parcels.size():
			var p: Array = parcels[i]
			var face := int(p[5])
			var w := float(p[2 if face%2==0 else 3])
			var d := float(p[3 if face%2==0 else 2])
			var label := str(p[6]) if p.size()>6 else ""
			var kind := str(p[7]) if p.size()>7 else ""
			var bays := maxi(2,roundi(w/(3.52 if j==2 else 2.89)))
			var x := .0 if bays%2 else w*.5/bays
			var distance := d*.5
			if kind in ["arcade","casino","night","studio","hotel","municipal","corner","kiosk"]:
				x = .0
				if kind in ["arcade","casino","night"]:
					distance = 2.86
				elif kind=="kiosk":
					distance = 3.27
			elif not label.is_empty():
				var bay := minf(w-.68,9.25)
				x = .0 if bay>5.7 else -bay*.5+.62
			var yaw := face*PI*.5
			var pos := center+Vector2(p[0],p[1])+Vector2(x,distance+.4).rotated(-yaw)
			var addr := "%s • %s, %d" % [DISTRICTS[j],"Вокзальная" if absf(p[1])<43 else "Кольцевая",i+1]
			var id := "%s_%d_%d" % [town,roundi(p[0]*100.),roundi(p[1]*100.)]
			var entry := _door(id,land._surface_point(pos),Vector3.BACK.rotated(Vector3.UP,yaw),p[4],addr,"town",town)
			fronts[entry.at] = {"x":x,"bays":bays,"w":w,"d":d,"zone":j,"label":label,
				"kind":kind,"distance":distance,"center":center+Vector2(p[0],p[1])}


func _cottages(land) -> void:
	var pop = land._population
	for id: String in land._homes:
		var household: Dictionary = pop.homes.get(id,{})
		var occupants: Array = household.get("residents",household.get("people",[]))
		var title := str(household.get("address","Сторожка"))
		if household.has("street"):
			title = "%s, %d"%[household.street,household.number]
		elif not occupants.is_empty():
			title = pop.people[occupants[0]].address
		_door(id,land._homes[id],Vector3.BACK,1,title,"house",household.get("settlement","brod"),id)


func _properties(land) -> void:
	for id: String in Estate.DATA:
		var record: Dictionary = Estate.DATA[id]
		var norm := Vector3.BACK.rotated(Vector3.UP,record.yaw)
		var floors := 2 if id=="loft" else 1
		var pos: Vector3 = land.estates._plots[id].origin
		var edge: float = {"room":3.64,"loft":4.20,"cottage":4.16}[id]
		var y: float = {"room":.0,"loft":3.18,"cottage":.105}[id]
		for at: Vector3 in [land.site("estate_"+id),pos+norm*edge+Vector3.UP*y]:
			_door("estate_"+id,at,norm,floors,record.address,"estate",record.town)

