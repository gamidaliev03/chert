extends "res://tests/serial_play_test.gd"

# Real parked cars on both pavements. Follow the same turn assistance as the
# player's X + Shift + W until the walker actually passes the indicated fence.
# Pass the integer index of a scenario after -- to see each navigation corner.
const KEYBOARD := ["look_goal","run","move_forward"]
const GO := Vector3(44.5,.0,242.32)
const BACK := Vector3(29.92,.0,63.11)
const STEP := 1./60.
const RUNS := [
	[17.31,115.15,GO,132.],[18.81,117.41,GO,132.],[16.94,115.01,GO,132.],
	[15.88,112.3,GO,132.],[14.02,112.3,GO,132.],[11.1,111.3,GO,132.],
	[16.27,128.1,BACK,110.],[18.61,129.3,BACK,110.],[13.42,126.,BACK,110.],
	[16.7,201.,GO,219.],[14.77,204.,GO,219.],[15.99,217.,BACK,202.],
	[18.11,216.,BACK,202.],[17.55,222.,BACK,202.],
	[.95,78.1,Vector3(2.4,.0,116.),98.],[1.44,81.1,Vector3(2.4,.0,116.),98.],
	[.3,94.1,Vector3(2.4,.0,63.),80.],[2.2,96.,Vector3(2.4,.0,63.),80.],
	[.01,193.,Vector3(2.4,.0,218.),211.],[1.95,195.2,Vector3(2.4,.0,218.),211.],
	[.78,209.,Vector3(2.4,.0,166.),194.],[2.2,209.,Vector3(2.4,.0,166.),194.],
	[21.2,50.,Vector3(19.4,.0,78.),73.2],[19.6,49.,Vector3(20.8,.0,78.),73.2],
	[21.3,76.,Vector3(19.4,.0,47.),54.],[18.6,77.,Vector3(20.3,.0,47.),54.],
	[21.8,62.7,Vector3(21.1,.0,83.),74.5],[20.62,62.7,Vector3(20.6,.0,44.),52.2],
]
var trace:=false
var scans := 0
var total := 0


func _run_episode() -> void:
	var args := OS.get_cmdline_user_args()
	trace = not args.is_empty()
	for i in RUNS.size():
		if trace and not str(i) in args:
			continue
		var row: Array = RUNS[i]
		var good := await _try(i,Vector3(row[0],.054,row[1]),row[2],float(row[3]))
		if not good:
			_check(false,"Обход машины "+str(i))
	await _change()
	print("Подходы к стоянкам · %d кадров · %d проверок" % [total,scans])


func _try(idx:int, start:Vector3, goal:Vector3, fence:float) -> bool:
	game.player.position=start
	game.player.heading=PI if goal.z>start.z else .0
	world.regions.follow(start,true)
	game.player.stop()
	game.footpath.reset()
	game.radar_target=goal
	await physics_frame
	await physics_frame
	for action: String in KEYBOARD:
		Input.action_press(action)
	var good:=false
	var last:=Vector3.INF
	var mark:=0
	var side:=signf(goal.z-start.z)
	for j in 442:
		await physics_frame
		var here:Vector3=game.player.global_position
		var route:Vector3=game._next_corner(goal)
		game.focus_guide=route
		if game.player.is_on_floor() and game._flat_distance(here,route)>2.25:
			var old:int=game.footpath.cooldown
			game.focus_guide=game.footpath.route(game.player,route,goal)
			if old!=game.footpath.cooldown:
				scans+=int(game.footpath.checks)
		if trace and (j%30==0 or last.distance_squared_to(game.focus_guide)>1.):
			print(j," ",here.snapped(Vector3.ONE*.01)," → ",game.focus_guide.snapped(Vector3.ONE*.01)," · ",route.snapped(Vector3.ONE*.01)," · ",game.footpath.checks)
			last=game.focus_guide
		game._read_view(STEP)
		game.player.walk(STEP)
		mark=j
		total+=1
		if (game.player.position.z-fence)*side>.0:
			good=true
			break
	for action: String in KEYBOARD:
		Input.action_release(action)
	print("Место ",idx," · ",mark," кадров · ",game.player.position.snapped(Vector3.ONE*.01)," · ",good)
	return good

func _change() -> void:
	var player = game.player
	var path = game.footpath
	var start:=Vector3(17.31,.0,115.19)
	player.position=start
	player.stop()
	await physics_frame
	await physics_frame
	path.reset()
	var old:=Vector3(15.7,.0,230.)
	path.route(player,old,GO)
	_check(path._bypass_from.is_finite(),"Начат обход")
	var fresh:=Vector3(14.8,.0,113.3)
	var direction:Vector3=path.route(player,fresh,BACK)
	_check(not path._bypass_from.is_finite() and direction.distance_squared_to(fresh)<.01,"Сменилась цель во время обхода")
	path.reset()
	path.route(player,old,GO)
	path.reset()
	_check(not path._bypass_from.is_finite(),"После поездки нет старого обхода")
