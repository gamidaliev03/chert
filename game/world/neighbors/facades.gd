extends Node3D

## Only the nearest street fronts are drawn in detail. The permanent
## geometry remains in its existing tile batches. All panes of a frontage
## share one material, one array mesh and one array of occupancy values.
const Directory := preload("res://world/neighbors/directory.gd")
const Hours := preload("res://core/neighbors/hours.gd")
const RegionalHome := preload("res://world/region_home_instances.gd")
const Plan := preload("res://world/north/survey.gd")
const Front := preload("res://world/towns/batch.gd")
const Finishes := preload("res://world/brod/finishes.gd")
const Urban := preload("res://world/towns/architecture.gd")
const Cloth := preload("res://world/neighbors/curtains.gdshader")
const BAY := [5,5,5,6,5,6,4,5,5,6,5,8,7,7,6,5,6,4,5,7,4]
const DISTANCE := 22.7
const CAP := 3
var blocks := {}
var light: OmniLight3D
var _seed := -1
var _minute := -1
var _probe := .0
var _raw: Array = []
var _choice := Vector2i(8192,8192)


func _ready() -> void:
	light = OmniLight3D.new()
	light.name = "WarmLight"
	light.light_color = Color("#ffcf8c")
	light.shadow_enabled = false
	light.omni_range = 3.74
	light.light_energy = .491
	light.visible = false
	add_child(light)


func _erase(key:Vector3) -> void:
	var item: Dictionary = blocks[key]
	if is_instance_valid(item.node):
		item.node.hide()
		item.node.queue_free()
	blocks.erase(key)


func street(land,book:Directory,at:Vector3,minute:int,people) -> void:
	if _seed!=book._seed:
		_seed = book._seed
		_choice = Vector2i(8192,8192)
		for key: Vector3 in blocks.keys():
			_erase(key)
	var cell := Directory.cell(at)
	if cell!=_choice:
		_choice = cell
		_raw.clear()
		var tested := {}
		# One search on changing grid cell, no iteration over the
		# households of the rest of the region.
		for x in range(cell.x-4,cell.x+5):
			for z in range(cell.y-4,cell.y+5):
				var bin := Vector2i(x,z)
				if not book.cells.has(bin):
					continue
				for entry: Dictionary in book.cells[bin]:
					if entry.sector in ["hill_gate","estate"] or tested.has(entry.at):
						continue
					tested[entry.at] = true
					_raw.append(entry)
	_refresh(land,book,at,minute,people,_raw)


func hillside(at:Vector3,minute:int,entries:Array,dt:float) -> void:
	_probe -= dt
	if dt>.0 and _probe>.0:
		return
	_probe = .22
	_refresh(null,null,at,minute,null,entries)


func _refresh(land,book,at:Vector3,minute:int,people,rows:Array) -> void:
	var nearest: Array[Dictionary] = []
	var best := PackedFloat32Array()
	for entry: Dictionary in rows:
		var delta: Vector3 = at-entry.at
		var dist := delta.length_squared()
		if dist>DISTANCE*DISTANCE or delta.dot(entry.normal)<-.71:
			continue
		# An authored replacement has a kitchen, a moving front door
		# and two real lamps of its own, driven by OpenWorld's clock.
		if entry.sector=="house" and not str(entry.id).begins_with("forest."):
			if not land._ordinary_home_cells.has(entry.id) or land._promoted_home==entry.id:
				continue
		var rank := best.bsearch(dist)
		if rank>=CAP:
			continue
		nearest.insert(rank,entry)
		best.insert(rank,dist)
		if nearest.size()>CAP:
			nearest.pop_back()
			best.resize(CAP)
	var gone := blocks.keys()
	var night := Hours.night(minute)
	light.visible = false
	for entry: Dictionary in nearest:
		gone.erase(entry.at)
		if not blocks.has(entry.at):
			_build(land,book,entry)
		var data: Dictionary = blocks[entry.at]
		var offset: Vector3 = at-entry.at
		var d := offset.length()
		if data.get("minute",-1)!=minute or entry.sector=="house":
			var values := _status(entry,minute,land,people)
			if data.get("status",null)!=values:
				data.status = values
				data.coat.set_shader_parameter("activity",values)
			data.coat.set_shader_parameter("darkness",night)
			data.minute = minute
		var strength := 1.-smoothstep(16.86,DISTANCE,d)
		data.coat.set_shader_parameter("strength",strength)
		if not light.visible and night>.061 and d<8.5 and data.lamp.is_finite():
			light.visible = true
			light.position = data.lamp
			light.light_energy = .73*night*(1.-smoothstep(5.68,8.5,d))
			if entry.sector=="house" and data.status[0]<.06:
				light.light_energy *= .114
	for key: Vector3 in gone:
		_erase(key)
	_minute = minute


static func _status(entry:Dictionary,minute:int,land,people) -> PackedFloat32Array:
	var cells := PackedFloat32Array()
	cells.resize(32)
	var seed_id := Hours.seed_for(entry.id)
	if entry.sector=="house":
		var pop = land._population
		var home: Dictionary = pop.homes.get(entry.home_id,{})
		var residents: Array = home.get("residents",home.get("people",[]))
		var occupied := 0
		for id: String in residents:
			if id=="hero" or not pop.people.has(id):
				continue
			var present: bool = people.at_door(id,entry.home_id) if people!=null else (
				pop.at(minute,id).get("activity")=="home")
			if present:
				occupied += 1
		cells[0] = (.32 if Hours.night(minute)>.88 else 1.) if occupied>0 else .0
		var keeper := Hours.status(seed_id,1,minute)
		cells[1] = cells[0] if occupied>1 else (.32 if keeper.asleep else 1.)
		return cells
	for i in mini(32,entry.floors*2):
		var live := Hours.status(seed_id,i,minute)
		cells[i] = .0 if live.away else (.32 if live.asleep else 1.)
	return cells


func _build(land,book,entry:Dictionary) -> void:
	var model := Node3D.new()
	model.name = str(entry.id).replace(".","_")
	add_child(model)
	var coat := ShaderMaterial.new()
	coat.shader = Cloth
	coat.set_shader_parameter("fronts",Finishes.FRONTS)
	coat.set_shader_parameter("surfaces",Finishes.SURFACES)
	var b := Front.new()
	var a: Vector3 = entry.at
	var n: Vector3 = entry.normal
	b.frame(a,atan2(n.x,n.z))
	var port := Vector3.INF
	var meta: Dictionary = book.fronts.get(a,{}) if book!=null else {}
	match entry.sector:
		"garden":
			port = _garden(b,entry)
		"west":
			port = _west(b,entry,meta)
		"quay":
			port = _north(b,entry,meta,land)
		"town":
			port = _town(b,entry,meta,land)
		"house":
			port = _house(b,entry,land)
		"hill":
			port = _hill(b,entry)
	if port.is_finite():
		_switch(b,entry,port)
	var lamp := b.world(Vector3(.0,2.28,port.z+.56)) if port.is_finite() else Vector3.INF
	b.flush_draw(model,coat,"Life",false)
	b.finish(model,coat)
	blocks[a] = {"node":model,"coat":coat,"lamp":lamp,"id":entry.id}


static func _switch(b:Front,entry:Dictionary,anchor:Vector3) -> void:
	var pitch := clampf(.444/entry.floors,.035,.077)
	var size := Vector2(.186,pitch*entry.floors+.09)
	var lo := anchor.y-size.y*.5
	b.panel(anchor.x,lo,anchor.z,size.x,size.y,64,Color.WHITE,1)
	for i in mini(32,entry.floors*2):
		var x := anchor.x+(-.038 if i%2==0 else .038)
		var y := lo+.044+pitch*(.5+i/2)
		var d := minf(.043,pitch*.75)
		b.panel(x,y-d*.5,anchor.z+.006,d,d,32+i,Color.WHITE,1)


static func _pane(b:Front,flat:int,x:float,y:float,z:float,width:float,height:float,arched:=false) -> void:
	var seed := fposmod(13.426*x+.244*y+2.1*z+flat*.147,1.)
	b.panel(x,y-height*.5,z,width,height,flat,Color.BLACK if arched else Color.WHITE,1,seed)


static func _garden(b:Front,entry:Dictionary) -> Vector3:
	var i := int(str(entry.id).right(2))
	var count: int = BAY[i]
	var home := i==0
	var shifted := i in [12,16]
	var glass := -.33+.043
	var door := .0
	if home:
		door = 2.18
		glass = -.75+.043
	for floor_index in entry.floors:
		for j in count:
			var x := (j-(count-1)*.5)*2.03-door
			if floor_index==0 and absf(x)<1.605:
				continue
			_pane(b,2*floor_index+int(j>=count/2),x,1.719+floor_index*2.76,glass,1.229,1.264)
	if home:
		# The keypad is part of FridayPlaces. Its LED board is mounted
		# immediately beneath the existing keys, not across the usable door.
		return Vector3(1.072,1.471,-.144)
	return Vector3(.866,1.439,-.18 if shifted else -.248)


static func _west(b:Front,entry:Dictionary,data:Dictionary) -> Vector3:
	var q: Dictionary = data.lot
	var count: int = data.bays
	for level in entry.floors:
		for j in count:
			var x: float = -q.w*.5+(j+.5)*q.w/count
			if (q.arch and absf(x)<3.2 and level<2) or (level==0 and j==1):
				continue
			if level==0 and data.side==-1 and q.style in [0,4] and j>1 and (j+q.seed)%4<2:
				continue
			var width := 2.552 if q.style==3 else 1.457
			var dx: float = (x-data.x)*data.side
			_pane(b,2*level+int(dx>.0),dx,q.base-entry.at.y+1.65+level*2.86,-.301,width,1.48)
	return Vector3(.848,1.42,-.295)


static func _north(b:Front,entry:Dictionary,data:Dictionary,land) -> Vector3:
	var step: float = data.step
	var z: float = entry.at.z-.43
	var count: int = data.bays
	for j in count:
		var x := (j-(count-1)*.5)*step
		var world_x: float = x+data.x
		var grade := Plan.walk_height(land,world_x,z) if data.river else Plan.earth(land,world_x,z)
		var spare := 3.59 if data.shop and absf(x)<3.47 else (2.71 if not data.shop and j==count/2 else .35)
		var high := maxi(1,floori((data.top-grade-spare)/Directory.North.STORY))
		for row in mini(high,entry.floors):
			var flat := 2*(int(entry.floors)-1-row)+int(j>=count/2)
			var y: float = data.top-(row+.467)*Directory.North.STORY-entry.at.y
			_pane(b,flat,world_x-entry.at.x,y,-.367,step*.446,Directory.North.STORY*.459)
	return Vector3.INF if data.shop else Vector3(.911,1.448,-.305)


static func _town(b:Front,entry:Dictionary,data:Dictionary,land) -> Vector3:
	var w: float = data.w
	var d: float = data.d
	var pos := Vector3(data.center.x,.0,data.center.y)
	var high := -INF
	for x: float in [-w*.5,.0,w*.5]:
		for z: float in [-d*.5,.0,d*.5]:
			var p := pos+b.rotation*Vector3(x,.0,z)
			high = maxf(high,land.height_at(p.x,p.z))
	var origin := pos+b.rotation*Vector3(.0,.0,d*.5)
	var deck := minf(high+.065,land.height_at(origin.x,origin.z)+.64)
	var kind: String = data.kind
	var arcade := kind in ["arcade","casino","night"]
	var addition := kind in ["municipal","corner","hotel","studio"]
	var commercial := arcade or addition or kind=="kiosk"
	var headline := not str(data.label).is_empty()
	if addition or kind=="kiosk":
		var offset := 4.55 if kind=="municipal" else (5.92 if kind=="corner" else .0)
		deck = land.height_at(pos.x,pos.z+offset)
	if arcade:
		deck = -INF
		for x: float in [-3.,.0,3.]:
			for z: float in [2.86,.16,-2.69]:
				var p := pos+b.rotation*Vector3(x,.0,z)
				deck = maxf(deck,land.height_at(p.x,p.z))
	var first := (4.94 if kind=="casino" else 3.30) if commercial else (3.82 if headline else 3.11)
	if addition:
		first = 3.668 if kind=="municipal" else (2.637 if kind=="corner" else 3.538)
	var count: int = data.bays
	var zone: int = data.zone
	var dw := w/count
	var width := dw*(.622 if zone==2 else (.526 if zone==3 else .434))
	var depth: float = d*.5-data.distance-.387
	for j in count:
		var dx: float = (j-(count-1)*.5)*dw-data.x
		for level in entry.floors:
			if level==0 and (commercial or headline or j==count/2):
				continue
			var ht := first+.087 if level==0 else Urban.STORY
			var y: float = deck-entry.at.y+first+level*Urban.STORY-ht*.473
			var h := ht*(.509 if zone==2 else .461)
			_pane(b,level*2+int(j>=count/2),dx,y,depth,width,h,zone==0)
	return Vector3.INF if headline or commercial else Vector3(-.788,1.37,-.303)


static func _house(b:Front,entry:Dictionary,land) -> Vector3:
	var forest := str(entry.id).begins_with("forest.")
	if forest and entry.normal!=Vector3.BACK:
		return Vector3(.582,1.27,-.131)
	var number := 0
	var p: Vector3 = entry.at
	p.z -= 3.05 if forest else RegionalHome.PORCH_Z
	p.y = land.height_at(p.x,p.z)+(.092 if forest else .0)
	if not forest:
		var key = land._ordinary_home_cells[entry.id]
		for parcel: Dictionary in land._ordinary_parcels_by_cell[key]:
			if parcel.data.id==entry.id:
				number = int(parcel.data.index)
				p.y = parcel.at.y
				break
	var w := 4.7 if forest else 6.42+(number%4)*.38
	var h := 2.44 if forest else 2.82+(number%3)*.19
	var y: float = p.y-entry.at.y
	var front := -.545 if forest else -.67
	for i in 2:
		_pane(b,i,w*(.33 if i else -.33),h*.56+y,front+.182,1.032,.946)
	return Vector3(-.703,y+1.45,front+.086)


static func _hill(b:Front,entry:Dictionary) -> Vector3:
	var scale_: Vector2 = entry.scale_
	for i in 2:
		for floor_index in range(1,int(entry.floors)):
			var y := (floor_index*3.06+.543+.968)*scale_.y
			var arch := (floor_index+int(entry.variant))%3==1
			var z := .043 if arch else .109
			_pane(b,2*floor_index+i,(2.57 if i else -2.57)*scale_.x,y,z,1.154*scale_.x,1.78*scale_.y,arch)
	return Vector3(.93*scale_.x,1.453*scale_.y,.044)

