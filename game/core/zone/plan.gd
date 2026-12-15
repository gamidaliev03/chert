extends RefCounted
## Floor plan in local XZ metres. Movement, camera walls, geometry and
## touch-to-walk share these points so that a target is always on foot.
const HOME:=Vector2(-3.87,4.56)
const SPAWN_YAW:=.31
const ROOM:=Rect2(-11.62,-8.58,23.24,17.16)
const CANTEEN:=Rect2(-12.,-4.95,2.85,9.11)
const TABLE:=Vector2(6.44,-.34)
const CLOTH:=Vector2(-2.46,-6.97)
const BAR:=Vector2(7.67,5.67)
const STAND:=Vector2(7.43,-6.65)
const POST:=Vector2(-8.58,6.57)
const DESKS:=[Vector2(-4.32,-2.88),Vector2(-.55,2.88),Vector2(2.22,-3.05)]
const STOPS:=[Vector2(-4.32,-1.43),Vector2(-.55,1.43),Vector2(2.22,-1.60)]
const BIRCH:=[Vector2(-7.85,-5.71),Vector2(9.64,5.23),Vector2(-4.89,7.67)]
const ACTORS:={
	"tray":Vector2(-9.62,.72),"pairs":Vector2(.63,-6.36),"table":Vector2(6.44,-2.23),
	"beat":Vector2(8.16,6.14),"post":Vector2(-8.98,7.15),"gate":Vector2(7.62,-7.44)
}
const AT:={
	"tray":Vector2(-7.95,.77),"pairs":Vector2(.10,-5.39),"table":Vector2(5.16,-1.65),
	"beat":Vector2(7.29,4.70),"post":Vector2(-7.87,5.64),"gate":Vector2(7.30,-5.64),
	"boat_1":Vector2(-6.91,-5.67),"boat_2":Vector2(10.15,-.33),"boat_3":Vector2(1.92,7.20)
}
const NAMES:={"tray":"Столовая","pairs":"Бельё","table":"Теннис","beat":"Оркестр","post":"Почта","gate":"Проходная",
	"boat_1":"У берёзы","boat_2":"У счёта","boat_3":"У скамейки"}
const JETS:={"boat_1":Vector2(-7.19,-5.89),"boat_2":Vector2(10.63,-.24),"boat_3":Vector2(2.27,7.54)}
# Face the open side of the yard while reading each page. In particular
# the tennis scoreboard is a solid backdrop, not a place for the camera.
const LETTER_VIEW:={"boat_1":Vector2(1.055,2.183),"boat_2":Vector2(-2.147,1.151),"boat_3":Vector2(1.194,-2.109)}
const RAD:=.31
const GRID:=.40
var blocks:Array[Rect2]=[]
var route:=AStarGrid2D.new()


static func xyz(p:Vector2,y:float=.0) -> Vector3:
	return Vector3(p.x,y,p.y)


static func xz(p:Vector3) -> Vector2:
	return Vector2(p.x,p.z)


static func center(point:Vector2,w:float,h:float) -> Rect2:
	var size:=Vector2(w,h)
	return Rect2(point-size*.5,size)


func _init() -> void:
	blocks.assign([CANTEEN,center(TABLE,1.72,2.95),center(ACTORS.table,.69,.68),center(ACTORS.pairs,.61,.61),
		center(CLOTH,4.83,.32),center(BAR,2.76,1.08),center(STAND,2.04,.74),center(POST,1.74,.73),
		center(ACTORS.post,1.52,.69),center(ACTORS.gate,.76,.89),center(ACTORS.beat,.71,.82),
		center(Vector2(1.94,8.03),2.52,.60),center(Vector2(11.20,-.25),.65,2.61),
		center(Vector2(-10.27,6.06),.56,.68),center(Vector2(-8.94,-.05),.39,4.93)])
	for tree:Vector2 in BIRCH:
		blocks.push_back(center(tree,.47,.47))
	for table:Vector2 in DESKS:
		blocks.push_back(center(table,2.42,1.92))
	route.region=Rect2i(-29,-21,59,43)
	route.cell_size=Vector2.ONE*GRID
	route.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	route.update()
	for x in range(-29,30):
		for z in range(-21,22):
			if not clear(Vector2(x,z)*GRID,.045):
				route.set_point_solid(Vector2i(x,z))


func clear(point:Vector2,extra:float=.0) -> bool:
	if not ROOM.grow(-extra).has_point(point):
		return false
	for shape:Rect2 in blocks:
		if shape.grow(RAD+extra).has_point(point):
			return false
	return true


func move(point:Vector2,delta:Vector2) -> Vector2:
	var end:=point+delta
	if clear(end):
		return end
	var first:=Vector2(end.x,point.y)
	if clear(first):
		point=first
	var second:=Vector2(point.x,end.y)
	return second if clear(second) else point


func line(from:Vector2,to:Vector2,extra:float=.0) -> bool:
	for shape:Rect2 in blocks:
		var area:=shape.grow(RAD+extra)
		if AABB(xyz(area.position,-1.),xyz(area.size,2.)).intersects_segment(xyz(from),xyz(to))!=null:
			return false
	return true


func _nearest(point:Vector2) -> Vector2i:
	var grid:=Vector2i((point/GRID).round())
	if route.is_in_boundsv(grid) and not route.is_point_solid(grid):
		return grid
	var best:=grid
	var cost:=INF
	for x in range(-2,3):
		for z in range(-2,3):
			var candidate:=grid+Vector2i(x,z)
			var distance:=point.distance_squared_to(Vector2(candidate)*GRID)
			if distance<cost and route.is_in_boundsv(candidate) and not route.is_point_solid(candidate):
				best=candidate
				cost=distance
	return best


func path(from:Vector2,to:Vector2) -> Array[Vector2]:
	var points:Array[Vector2]=[]
	if not clear(from) or not clear(to):
		return points
	var route_to:=route.get_point_path(_nearest(from),_nearest(to))
	route_to.append(to)
	var i:=0
	var p:=from
	while i<route_to.size():
		var last:=i
		for j:int in range(route_to.size()-1,i,-1):
			if line(p,route_to[j],.012):
				last=j
				break
		p=route_to[last]
		points.append(p)
		i=last+1
	return points


static func approach(id:String) -> Vector2:
	return AT.get(id,HOME)


static func actor(id:String) -> Vector2:
	return ACTORS.get(id,JETS.get(id,HOME))


static func reach(id:String) -> float:
	return 1.71 if id=="tray" or id=="table" or id=="pairs" else 1.53 if id in ACTORS else 1.18


static func near(point:Vector2,id:String) -> bool:
	return point.distance_squared_to(approach(id))<reach(id)*reach(id)

