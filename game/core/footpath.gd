extends RefCounted

# Use the walker's own capsule so that routes also work when a new tree,
# flower box or parked vehicle changes the usable width of the pavement.
const LOOK_AHEAD := 8.5
const GRID := .70
const PORTAL_MARGIN := .74
const STEPS := [Vector2i(0,1),Vector2i(1,1),Vector2i(-1,1),Vector2i(1,0),Vector2i(-1,0),Vector2i(1,-1),Vector2i(-1,-1),Vector2i(0,-1)]
var body: CharacterBody3D
var next := Vector3.INF
var last := Vector3.INF
var last_at := Vector3.INF
var cooldown := 0
var width := .085
var forward: Vector3
var right: Vector3
var here: Vector3
var wanted: Vector3
var stop: Vector3
var checks := 0
var hit := KinematicCollision3D.new()
var _destination := Vector3.INF
var _bypass_from := Vector3.INF
var _bypass_dir := Vector3.ZERO
var _bypass_expiry := 0


func reset() -> void:
	last=Vector3.INF
	_bypass_from=Vector3.INF
	next=Vector3.INF
	last_at=Vector3.INF
	cooldown=0
	checks=0


func _clear(a:Vector3,b:Vector3) -> bool:
	checks+=1
	if a.distance_squared_to(b)<.0001:
		return true
	var t:=body.global_transform
	t.origin=a+Vector3.UP*.18
	var d:=b-a
	if not body.test_move(t,d,hit,width):
		return true
	if hit.get_collision_count()==0:
		return false
	# A horizontal probe grazes uphill ground at low clearance.
	# Retry along that floor, with the same capsule and obstacle margin.
	var normal:=hit.get_normal()
	if normal.y<.975:
		return false
	var lift:float=-normal.dot(d)/normal.y
	if lift<=.0 or lift>1.3:
		return false
	return not body.test_move(t,d+Vector3.UP*(lift+.025),null,width)


func _bypass(frame:int) -> Vector3:
	# A bend may temporarily take us outside the normal pavement lane.
	# Do not steer back into the car just because a centre-line correction
	# replaced the next distant junction. Keep walking round the obstacle.
	if _destination.is_finite() and wanted.distance_squared_to(here)>LOOK_AHEAD*LOOK_AHEAD:
		_bypass_from=here
		_bypass_dir=forward
		_bypass_expiry=frame+6*Engine.physics_ticks_per_second
	return next


func route(hero:CharacterBody3D, goal:Vector3, destination:=Vector3.INF) -> Vector3:
	body=hero
	here=hero.global_position
	var frame:=Engine.get_physics_frames()
	if destination.is_finite() and (not _destination.is_finite() or _destination.distance_squared_to(destination)>2.2):
		reset()
	_destination=destination
	if _bypass_from.is_finite():
		var path:=here-_bypass_from
		var along:=path.dot(_bypass_dir)
		if not destination.is_finite() or frame>=_bypass_expiry or path.length_squared()>130. or along>=LOOK_AHEAD or along< -2.0:
			_bypass_from=Vector3.INF
		elif goal.distance_squared_to(here)<33. and goal.distance_squared_to(last)>16. and last.distance_squared_to(here)>33.:
			goal=last
	wanted=Vector3(goal.x,here.y,goal.z)
	var distance:=wanted.distance_to(here)
	if distance<1.68 or not is_finite(distance):
		reset()
		return goal
	if last.distance_squared_to(goal)>2.2 or last_at.distance_squared_to(here)>30:
		reset()
	if next.is_finite() and next.distance_squared_to(here)<.58:
		next=Vector3.INF
		cooldown=0
	if cooldown>frame:
		return next if next.is_finite() else goal
	forward=here.direction_to(wanted)
	right=forward.cross(Vector3.UP)
	last=goal
	last_at=here
	stop=here+forward*minf(LOOK_AHEAD,distance-PORTAL_MARGIN)
	checks=0
	cooldown=frame+12
	# A local detour must not be abandoned while still facing the obstacle.
	if _clear(here,stop):
		next=Vector3.INF
		return goal
	if next.is_finite() and here.distance_to(next)<7.0 and _clear(here,next):
		return next
	next=Vector3.INF
	if _clear(here,here+forward*minf(3.25,distance-PORTAL_MARGIN)) and distance>5.2:
		return goal
	# First try a single bend on either side of the obstruction.
	for x:float in [.82,1.32,1.87,2.45,3.10,4.0]:
		for y:float in [1.7,.38,2.65,-.36]:
			for side:float in [1,-1]:
				var bend:=here+right*side*x+forward*minf(y,(distance-PORTAL_MARGIN)*.7)
				if _clear(here,bend) and _clear(bend,stop):
					next=bend
					return _bypass(frame)
	next=_local_search()
	cooldown=frame+17
	return _bypass(frame) if next.is_finite() else goal


func _point(cell:Vector2i) -> Vector3:
	return here + (forward*cell.y + right*cell.x)*GRID


func _local_search() -> Vector3:
	# Bounded A* in a small rectangle aligned with the requested direction.
	# Recheck each segment when smoothing. This is advice only. It never moves the player.
	var open:Dictionary={Vector2i.ZERO:0.0}
	var cost:Dictionary={Vector2i.ZERO:0.0}
	var closed:Dictionary={}
	var prev:Dictionary={}
	var start_gap:=here.distance_to(stop)
	var best:=Vector2i.ZERO
	var gap:=start_gap
	for it in 74:
		var min_cost:=INF
		var current:=Vector2i.ZERO
		for coord:Vector2i in open:
			var value:float=open[coord]
			if value<min_cost:
				min_cost=value
				current=coord
		if not is_finite(min_cost):
			break
		open.erase(current)
		closed[current]=true
		var a:=_point(current)
		var d:=a.distance_to(stop)
		if d<gap:
			best=current
			gap=d
		if d<.68 or (current!=Vector2i.ZERO and _clear(a,stop)):
			best=current
			break
		for step:Vector2i in STEPS:
			var neighbor:=current+step
			if closed.has(neighbor) or absi(neighbor.x)>7 or neighbor.y< -4 or neighbor.y>13:
				continue
			var c:float=float(cost[current])+Vector2(step).length()*GRID
			if float(cost.get(neighbor,INF))<=c:
				continue
			var b:=_point(neighbor)
			if not _clear(a,b):
				continue
			cost[neighbor]=c
			prev[neighbor]=current
			open[neighbor]=c+b.distance_to(stop)*1.09
	if best==Vector2i.ZERO or gap>start_gap-.25:
		return Vector3.INF
	for i in 30:
		if best==Vector2i.ZERO:
			break
		var point:=_point(best)
		if _clear(here,point):
			return point
		best=prev[best]
	return Vector3.INF

