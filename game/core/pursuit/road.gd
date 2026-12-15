extends RefCounted
## Survey for the market run. Plan view uses +Y for north and +X for east.
## The chassis integrates Cartesian velocity. Chainage is only used to find
## the ground, solve contact with the kerbs and place scenery.
const START := -52
const FINISH := 1146
const END := FINISH + 116
const CHECKS := [0., 302., 738., float(FINISH)]
const TITLES := ["Садовая", "Два берега", "Садовый рынок"]
const FRIENDS := [183., 538., 1041.]
const HELLO := 45.
const CHOICE := 422.
const MERGE := 672.
const TURNS := [
	[-52,0], [53,0], [144,27], [152,27], [237,-18], [244,-18],
	[301,4], [308,4], [376,31], [390,31], [457,12], [465,12],
	[569,-14], [583,-14], [697,-30], [708,-30], [778,8], [829,39],
	[843,39], [921,-27], [959,-27], [1047,34], [1053,34],
	[1113,0], [1262,0]
]
const PUDDLES := [
	[71.,-4.1,7.,2.1], [150.,2.6,5.2,2.65], [211.,-2.4,8.,1.8],
	[280.,4.6,8.,2.3], [353.,-4.,6.,2.7], [437.,-7.,6.,2.3],
	[507.,-9.,9.,2.5], [548.,-6.7,6.,2.55], [595.,8.1,8.,2.6],
	[659.,-9.3,5.,2.1], [712.,4.5,8.,2.25], [796.,6.,4.,1.7],
	[872.,-5.,7.,2.6], [931.,1.,6.5,2.1], [1024.,-4.2,6.5,2.6],
	[1081.,3.,8.,2.4]
]
var points := PackedVector2Array()
var directions := PackedFloat32Array()


func _init() -> void:
	var p:=Vector2(.0,START)
	var i:=0
	for s in range(START,END+1):
		while s>TURNS[i+1][0]:
			i+=1
		var a:Array=TURNS[i]
		var b:Array=TURNS[i+1]
		var angle:=deg_to_rad(lerpf(a[1],b[1],smoothstep(a[0],b[0],s)))
		directions.append(angle)
		if s>START:
			p+=forward(.5*(directions[s-START-1]+angle))
		points.append(p)


static func forward(yaw:float) -> Vector2:
	return Vector2(sin(yaw),cos(yaw))


static func right(yaw:float) -> Vector2:
	return Vector2(cos(yaw),-sin(yaw))


static func to3(p:Vector2,h:float=.0) -> Vector3:
	return Vector3(p.x,h,-p.y)


func heading(s:float) -> float:
	var fi:=clampf(s-START,.0,directions.size()-1.001)
	var j:=int(fi)
	return lerpf(directions[j],directions[j+1],fi-j)


func center(s:float) -> Vector2:
	var fi:=clampf(s-START,.0,points.size()-1.001)
	var j:=int(fi)
	return points[j].lerp(points[j+1],fi-j)


func map(s:float,x:float=.0) -> Vector2:
	return center(s)+right(heading(s))*x


func project(p:Vector2,hint:float) -> float:
	var s:=hint
	for i in 3:
		var d:=p-center(s)
		var angle:=heading(s)
		var along:=d.dot(forward(angle))
		if absf(along)<.00015:
			break
		var k:=heading(s+.5)-heading(s-.5)
		s=clampf(s+along/clampf(1.-k*d.dot(right(angle)),.57,1.48),START,END)
	return s


func pos(s:float,x:float=.0,y:float=.0) -> Vector3:
	return to3(map(s,x),height(s,x)+y)


func width(s:float) -> float:
	var wide:=smoothstep(374.,457.,s)-smoothstep(639.,720.,s)
	var market:=smoothstep(928.,982.,s)-smoothstep(1060.,1126.,s)
	return 8.7+5.85*wide-1.32*market


func median(s:float) -> float:
	return 4.12*(smoothstep(CHOICE,471.,s)-smoothstep(624.,MERGE,s))


func base(s:float) -> float:
	return 4.8-2.35*smoothstep(73.,216.,s)-1.3*smoothstep(296.,381.,s)+1.65*smoothstep(741.,838.,s)-1.95*smoothstep(886.,982.,s)


func height(s:float,x:float) -> float:
	var lift:=.0
	if x>.0 and s>CHOICE and s<MERGE:
		lift=6.8*(smoothstep(431.,499.,s)-smoothstep(595.,662.,s))
	return base(s)+lift


func pitch(s:float,x:float) -> float:
	return atan((height(s+1.,x)-height(s-1.,x))*.5)


func in_puddle(s:float,x:float) -> bool:
	for pool:Array in PUDDLES:
		if absf(s-pool[0])<pool[2] and Vector2((s-pool[0])/pool[2],(x-pool[1])/pool[3]).length_squared()<=1.:
			return true
	return false


func side_at(i:int,s:float,x:float) -> float:
	if i==1:
		return -1. if s<MERGE and x<.0 else 1.
	return 1. if i==0 else -1.


func friend_in_range(s:float) -> int:
	for i in FRIENDS.size():
		if s>=FRIENDS[i]-HELLO and s<=FRIENDS[i]+7.:
			return i
	return -1

