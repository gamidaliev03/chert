extends RefCounted

const Terrain := preload("res://world/region_terrain.gd")
const Shell := preload("res://world/brod/architecture.gd")
const Builder := preload("res://world/brod/block_mesh.gd")
const BIRCH := preload("res://art/canon_grove/birch.tscn")
const PARKED := preload("res://vehicles/sedan.glb")
const X := [-351.,-271.,-193.,-120.,-48.]
const Z := [38.,146.,214.,280.]
const DISTRICTS := {
	"brod_old_courts": ["Старые дворы", Vector2(-80,71)],
	"brod_cooperative": ["Артельный двор", Vector2(-156.5,151.65)],
	"brod_foundry": ["Литейные мастерские", Vector2(-310,274.45)],
	"brod_boulevard": ["Кооперативный бульвар", Vector2(-199,182)]
}

var _lots := {}
var _walks := {}
var _furniture := {}
var _blocked: Array[Rect2] = []
var _map_shapes: Array[Dictionary] = []
var _existing_lines := {}
var _paint := ShaderMaterial.new()
var _hour := -1.0

func _init() -> void:
	_paint = preload("res://world/brod/finishes.gd").frontage()
	set_hour(12.0)

func install(regions) -> void:
	if regions._sites.has("brod_old_courts") and not _lots.is_empty():
		return
	_lots.clear()
	_walks.clear()
	_furniture.clear()
	_blocked.clear()
	_map_shapes.clear()
	_existing_lines.clear()
	for cell in regions._segments:
		if cell.x >= -3 and cell.x <= 0 and cell.y >= -1 and cell.y <= 2:
			_existing_lines[cell] = regions._segments[cell].duplicate()
	# The existing round plaza, verge and footpath retain their original contours.
	_blocked.append(Rect2(-94,99,28,28))
	for id: String in DISTRICTS:
		var entry: Array = DISTRICTS[id]
		var at: Vector3 = regions._surface_point(entry[1])
		regions._sites[id] = at
		regions._markers["brod"].append({"kind":id,"name":entry[0],"at":at})
	for x in X.size():
		for z in Z.size()-1:
			_street(regions,Vector2(X[x],Z[z]),Vector2(X[x],Z[z+1]),8.2 if x==2 else 7.0)
	for z in Z.size():
		for x in X.size()-1:
			_street(regions,Vector2(X[x],Z[z]),Vector2(X[x+1],Z[z]),7.6 if z==1 else 6.8)
	# Street mouth beyond the original street's last buildings and the old regional fork.
	regions._link("","",PackedVector2Array([Vector2(9.2,230),Vector2(-11,230),Vector2(-29,224),Vector2(-48,214)]),7.0,"road")
	regions._link("","",PackedVector2Array([Vector2(-120,280),Vector2(-108,285),Vector2(-99,290)]),6.0,"road")
	regions._link("","",PackedVector2Array([Vector2(-3.05,47),Vector2(-20,47),Vector2(-35,44),Vector2(-48,38)]),2.4,"trail")
	# The entrance strip within the hand-built street sits above its grass and pavement.
	_path(regions,Vector2(-3.05,47),Vector2(-20,47),2.4,11,.105,false)
	# Keep the surface of historic diagonal routes continuous through the expanded city.
	for cell in _existing_lines:
		for edge in _existing_lines[cell]:
			var center: Vector2=edge[0].lerp(edge[1],.5)
			if edge[5]=="road" and Rect2(-361,18,319,279).has_point(center):
				_path(regions,edge[0],edge[1],edge[4],25,.12,true)
	for row in Z.size()-1:
		for col in X.size()-1:
			_quarter(regions,col,row)

func set_hour(hour: float) -> void:
	if is_equal_approx(hour,_hour):
		return
	_hour=hour
	var solar := sin((hour-6.)*TAU/24.)
	_paint.set_shader_parameter("night",1.-smoothstep(-.12,.25,solar))

func set_weather(season: int,wet: float) -> void:
	_paint.set_shader_parameter("season",clampi(season,0,3))
	_paint.set_shader_parameter("wet",wet)

func map_geometry(area: Rect2) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item in _map_shapes:
		if Rect2(item.start,item.end-item.start).abs().grow(5.).intersects(area):
			result.append(item)
	return result


func _street(regions, a: Vector2,b: Vector2,width: float) -> void:
	_map_shapes.append({"kind":"road","start":a,"end":b,"width":width})
	var from := "brod_junction_%d_%d" % [int(a.x),int(a.y)]
	var to := "brod_junction_%d_%d" % [int(b.x),int(b.y)]
	regions._link(from,to,PackedVector2Array([a,b]),width,"routing")
	_path(regions,a,b,width,25,.092,true)
	for i in range(1,ceili(a.distance_to(b)/12.0)):
		var curb := a.lerp(b,i*12.0/a.distance_to(b))
		regions._stamp("brod_paved_street",curb,{})
	if width >= 7.5:
		for i in range(1,floori(a.distance_to(b)/10.0)):
			var mark := a.move_toward(b,i*10.0)
			_path(regions,mark,mark+a.direction_to(b)*2.6,.12,26,.107,false)
	var along := a.direction_to(b)
	var side := along.orthogonal()
	for hand: int in [-1,1]:
		var shift := side*hand*(width*.5+1.55)
		# Set corners back so the existing road collider stays flat at intersections.
		var start := a + along*5.5 + shift
		var end := b - along*5.5 + shift
		_path(regions,start,end,3.1,11,.131,true)
		for i in range(2):
			var post := start.lerp(end,.27+.48*i)+side*hand*1.24
			if not _old_road_close(post,1.2):
				_item(post,["lamp",atan2(-side.x*hand,-side.y*hand)])

func _path(regions,a: Vector2,b: Vector2,w: float,texture: int,lift: float,solid: bool) -> void:
	var n := maxi(1,ceili(a.distance_to(b)/3.9))
	var flank := a.direction_to(b).orthogonal()*w*.5
	for i in n:
		var p := a.lerp(b,float(i)/n)
		var q := a.lerp(b,float(i+1)/n)
		if texture==11 and solid and _old_road_close((q+p)*.5,1.):
			# Flush crossing rather than a curb across a pre-existing traffic lane.
			_store_walk(regions,p,q,flank,texture,.095)
		else:
			_store_walk(regions,p,q,flank,texture,lift)

func _store_walk(regions,p: Vector2,q: Vector2,flank: Vector2,texture: int,lift: float) -> void:
	# Cut at the same diagonal as terrain.cell_mesh. Every street vertex now sits exactly
	# above the rendered, nonplanar ground, including across a bank or sloping intersection.
	var outline:=PackedVector2Array([p+flank,q+flank,q-flank,p-flank])
	var bounds:=Rect2(outline[0],Vector2.ZERO)
	for pos in outline:
		bounds=bounds.expand(pos)
	var grid_size:=Terrain.STEP
	var dest: Array=_walks.get_or_add(Terrain.cell((p+q)*.5),[])
	for iz in range(floori(bounds.position.y/grid_size),floori(bounds.end.y/grid_size)+1):
		for ix in range(floori(bounds.position.x/grid_size),floori(bounds.end.x/grid_size)+1):
			var v:=Vector2(ix,iz)*grid_size
			var u:=v+Vector2(grid_size,0)
			var w:=v+Vector2(0,grid_size)
			var end:=v+Vector2.ONE*grid_size
			for triangle in [PackedVector2Array([v,u,w]),PackedVector2Array([u,end,w])]:
				for clipped in Geometry2D.intersect_polygons(outline,triangle):
					var polygon := PackedVector3Array()
					for xy in clipped:
						polygon.append(Vector3(xy.x,regions.height_at(xy.x,xy.y)+lift,xy.y))
					if polygon.size()>=3:
						dest.append([polygon,texture,p,flank])


func _item(point: Vector2,data: Array) -> void:
	var list: Array = _furniture.get_or_add(Terrain.cell(point),[])
	list.append([point,data])

func _quarter(regions,col: int,row: int) -> void:
	var west: float=X[col]
	var east: float=X[col+1]
	var north: float=Z[row]
	var south: float=Z[row+1]
	var mid := (west+east)*.5
	var center := (north+south)*.5
	var id := row*4+col
	var seed := id*47+11
	var industry := col==0 or (col==1 and row==2)
	var old := col>=2 and row<2
	var style := 3 if industry else (0 if old else 1)
	# Two street fronts face opposite directions; linked openings give the courts a second exit.
	for end: int in [0,1]:
		var face := 0.0 if end==0 else PI
		var side := 1. if end==0 else -1.
		var road := north if end==0 else south
		var depth := 9.2 if old else (12.0 if industry else 10.8)
		var pos := Vector2(mid,road+side*(8.7+depth*.5))
		var span := (east-west) * (.64 if end==0 else .53)
		var kind: int = style if end==0 else (3 if industry else [4,0,1][(row+col)%3])
		var stories := (2+int((seed+end)%3==0)) if kind!=1 else 3+(id+end)%3
		if kind==3:
			stories=1+int((id+end)%3==0)
		var arcade := kind!=3 and stories>=2
		if not _lot(regions,pos,span,depth,stories,kind,seed+end,face,arcade):
			# A through road sometimes cuts one half of a frontage. Keep the other half.
			for hand: int in [-1,1]:
				var half_width := span*.42
				var shifted := pos+Vector2(hand*(span*.26+1.7),0)
				_lot(regions,shifted,half_width,depth,stories,kind,seed+end+hand+4,face,false)
	# The side streets have their own short fronts. Depth leaves a clear route through the middle.
	for hand: int in [-1,1]:
		var edge := west if hand<0 else east
		var side_x: float = edge-hand*11.6
		var style_side := 2 if old or (id+hand)%3==0 else (3 if industry else 4)
		if south-north > 85:
			for offset: int in [-13,13]:
				_lot(regions,Vector2(side_x,center+offset),15.3,7.3,1+int(style_side==4),style_side,seed+17+offset,PI*.5 if hand<0 else -PI*.5,false)
		else:
			_lot(regions,Vector2(side_x,center),16.6,7.3,1+int(style_side==4),style_side,seed+19+hand,PI*.5 if hand<0 else -PI*.5,false)
	var parking := Vector2(east-15.9,center+9.)
	if id in [2,6,8] and _free(Rect2(parking-Vector2(1.6,3.1),Vector2(3.2,6.2)),1.):
		_item(parking,["car",PI+.07*float(id%3)])
	if not industry:
		_path(regions,Vector2(mid,north+5.4),Vector2(mid,south-5.4),2.5,15,.105,false)
		# East court beside the existing fountain is an open civic space.
		for tree_spot in [Vector2(mid+10.8,center-3.8),Vector2(mid-10.8,center+8.5)]:
			if _free(Rect2(tree_spot-Vector2(3.,3.),Vector2(6.,6.)),1.1):
				_item(tree_spot,["birch",float(id)*1.8])
		var bench := Vector2(mid+6.3,center+5.)
		if _free(Rect2(bench-Vector2(2,1),Vector2(4,2)),0.7):
			_item(bench,["bench",PI*.5])
		var line := Vector2(mid-8.,center)
		if _free(Rect2(line-Vector2(4.1,1.),Vector2(8.2,2.)),1.):
			_item(line,["linen",0.])
	else:
		var shed := Vector2(mid+5.,center)
		if _free(Rect2(shed-Vector2(4.,2.),Vector2(8.,4.)),2.):
			_item(shed,["rack",0.])

func _lot(regions,p: Vector2,w: float,d: float,floors: int,style: int,serial: int,angle: float,arch: bool) -> bool:
	var size := Vector2(d,w) if absf(sin(angle))>.5 else Vector2(w,d)
	var rect := Rect2(p-size*.5,size)
	if not _free(rect,1.35):
		return false
	var low := INF
	var high := -INF
	for dx in [-.5,0.,.5]:
		for dz in [-.5,0.,.5]:
			var v := p+Vector2(dx*size.x,dz*size.y)
			var ground: float = regions.height_at(v.x,v.y)
			low = minf(low,ground)
			high = maxf(high,ground)
	if high-low>5.2:
		return false
	_blocked.append(rect.grow(.9))
	_map_shapes.append({"kind":"building","start":rect.position,"end":rect.end})
	var entrances := []
	var bays:=maxi(3,floori(w/(4.1 if style==3 else 3.25)))
	for front: int in [-1,1]:
		var door := Vector2(-w*.5+1.5*w/bays,front*(d*.5+.1)).rotated(-angle)+p
		var ground: float=regions.height_at(door.x,door.y)
		entrances.append(ground-high+.13)
	var list: Array = _lots.get_or_add(Terrain.cell(p),[])
	list.append({"at":p,"w":w,"d":d,"base":high+.12,"low":low,"floors":floors,"style":style,"seed":absi(serial),"angle":angle,"arch":arch,"entrances":entrances})
	var samples := maxi(1,ceili(maxf(w,d)/11.0))
	for i in samples:
		var offset := (float(i)+.5)/samples-.5
		var site := p+Vector2(size.x*offset,0) if size.x>size.y else p+Vector2(0,size.y*offset)
		regions._stamp("brod_building_lot",site,{})
	return true

func _free(rect: Rect2,pad: float) -> bool:
	for prior in _blocked:
		if rect.grow(pad).intersects(prior):
			return false
	return not _intersects_old_road(rect,pad)

func _old_road_close(at: Vector2,pad: float) -> bool:
	return _intersects_old_road(Rect2(at-Vector2(.1,.1),Vector2(.2,.2)),pad)

func _intersects_old_road(rect: Rect2,pad: float) -> bool:
	var basis := rect.grow(pad+12.)
	var start := Terrain.cell(basis.position)
	var end := Terrain.cell(basis.end)
	for x in range(start.x,end.x+1):
		for z in range(start.y,end.y+1):
			for line in _existing_lines.get(Vector2i(x,z),[]):
				var expanded := rect.grow(pad+float(line[4])*.5)
				var a: Vector2=line[0]
				var b: Vector2=line[1]
				if expanded.has_point(a) or expanded.has_point(b):
					return true
				if not Rect2(a,Vector2.ZERO).expand(b).grow(.01).intersects(expanded):
					continue
				var c := expanded.position
				var e := expanded.end
				for corners in [[c,Vector2(e.x,c.y)],[Vector2(e.x,c.y),e],[e,Vector2(c.x,e.y)],[Vector2(c.x,e.y),c]]:
					if Geometry2D.segment_intersects_segment(a,b,corners[0],corners[1])!=null:
						return true
	return false

func build_cell(regions,where: Vector2i,tile: Node3D) -> void:
	if not (_lots.has(where) or _walks.has(where) or _furniture.has(where)) or tile.has_node("BrodFrontages"):
		return
	var b := Builder.new()
	for walk in _walks.get(where,[]):
		var p: PackedVector3Array=walk[0]
		b.ground(p,walk[1],Color("#d3d1ca") if walk[1]==11 else (Color("#b4b2a3") if walk[1]==15 else Color.WHITE),walk[1]!=26,walk[2],walk[3])
	# Broad ground strips reach all the way to Sadovaya. Do not use their
	# combined bounds for every apartment in the western quarter.
	b.flush_draw(tile,_paint,"BrodStreetBed",false)
	for lot: Dictionary in _lots.get(where,[]):
		b.frame(Vector3(lot.at.x,lot.base,lot.at.y),lot.angle)
		Shell.building(b,lot)
	for entry in _furniture.get(where,[]):
		var at: Vector2=entry[0]
		var data: Array=entry[1]
		var level: float=regions.height_at(at.x,at.y)
		if data[0] in ["birch","car"]:
			var instance: Node3D = (BIRCH if data[0]=="birch" else PARKED).instantiate()
			tile.add_child(instance)
			instance.position=Vector3(at.x,level,at.y)
			instance.rotation.y=data[1]
			if data[0]=="birch":
				instance.scale*=.79
				instance.position.y-=.11
			else:
				for part in instance.find_children("*","MeshInstance3D",true,false):
					part.visibility_range_end=86.0
				# Regional parked cars share the same one-piece body silhouette as the player's sedan.
				b.frame(instance.position,instance.rotation.y)
				b.collider(Vector3(0,.62,0),Vector3(1.62,1.24,3.75))
			continue
		b.frame(Vector3(at.x,level+.13,at.y),data[1])
		_furnish(b,data[0])
	b.finish(tile,_paint)

func _furnish(b: Builder,kind: String) -> void:
	var steel := Color("#718078")
	var wood := Color("#ac916b")
	match kind:
		"lamp":
			b.box(Vector3(0,3.0,0),Vector3(.13,6.0,.13),4,steel,2.3,true)
			b.box(Vector3(0,5.99,.52),Vector3(.12,.12,1.12),4,steel)
			b.box(Vector3(0,5.90,1.),Vector3(.44,.16,.74),4,steel)
			b.quad(Vector3(-.2,5.81,.7),Vector3(.2,5.81,.7),Vector3(.2,5.81,1.3),Vector3(-.2,5.81,1.3),Vector3.DOWN,0,Vector2.ONE,Color("#efd8a1"),2.)
		"bench":
			for x in [-.88,.88]:
				b.box(Vector3(x,.26,0),Vector3(.2,.48,.55),2,steel)
			b.box(Vector3(0,.50,0),Vector3(2.36,.12,.56),3,wood,2.,true)
			b.box(Vector3(0,.81,.24),Vector3(2.36,.42,.12),3,wood)
		"linen":
			for x in [-3.4,3.4]:
				b.box(Vector3(x,1.40,0),Vector3(.09,2.8,.09),4,steel)
			b.box(Vector3(0,2.71,0),Vector3(6.8,.023,.025),4,steel)
			for i in 4:
				var color: Color=[Color("#c8a99d"),Color("#d1cbb3"),Color("#8aadb2"),Color("#a7ac93")][i]
				b.box(Vector3(-2.2+i*1.22,2.25,0),Vector3(.83,.9,.04),0,color)
		"rack":
			for x in [-2.4,2.4]:
				b.box(Vector3(x,.76,0),Vector3(.2,1.50,1.65),4,steel)
			for y in [0.48,1.28]:
				b.box(Vector3(0,y,0),Vector3(6.42,.18,1.65),3,wood,2.,true)
