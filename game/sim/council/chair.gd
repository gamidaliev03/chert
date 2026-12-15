extends "res://sim/council/act.gd"

const END := 88.
const GATES := [9.,22.,35.,48.,61.,74.]
const PATH := [-1.92,1.66,-1.26,2.09,.12,-2.07]
const ROLLS := [16.,29.,43.,55.,68.]
const LANE := 3.94
var x := .0
var distance := .0
var forward := .0
var sideways := .0
var tilt := .0
var swing := .0
var spin := .0
var gates := 0
var glints := 0
var streak := 0
var shocks := {}
var next_arch := 0
var coins := 12
var manual := false
var dropped := 0
var heel := .0


func start(_checkpoint: Dictionary) -> void:
	goal = GATES.size()
	icon = "chair"
	tool = "push"
	other = "brake"
	label = "ЛЕНТЫ"
	line = "Прокати через арки"
	help = "Толкай кресло через ленты. Слева выход к людям, справа конверт."
	aim = Vector2(-.52,-1.)
	_refresh()


func roller(i: int) -> float:
	return sin(clock*(.88+i*.073)+i*1.71)*3.115


func _refresh() -> void:
	hero = Vector3(x,.0,-distance+1.01)
	official = Vector3(x,.0,-distance)
	cursor = official+Vector3.UP*.82
	next_arch = mini(gates,GATES.size())
	if next_arch<GATES.size():
		target = Vector3(PATH[next_arch],.0,-float(GATES[next_arch]))
	else:
		target = Vector3(2.32 if x>.12 else -2.32,.0,-END)
	aim = Vector2(target.x-x,target.z+distance).limit_length(1.)


func step(dt: float) -> void:
	if not started:
		return
	var steering := stick.x
	if absf(steering)>.18:
		manual = true
	if not manual or (easy and neutral>.81):
		var goal_x := target.x
		if next_arch>=GATES.size():
			if x<.21 or not manual:
				goal_x = -2.32
		var assist := 1. if easy or not manual else .84
		steering = clampf((goal_x-x)*.85,-1.,1.)*assist
	var wanted := .0
	if primary or stick.y<-.16:
		wanted = (4.84 if not easy else 4.41)+.46*absf(minf(.0,stick.y))
	if secondary:
		wanted *= .23
	if tap and primary_cd<=.0:
		heel = .52
		primary_cd = .56
		emit("cast",hero)
	heel = maxf(.0,heel-dt)
	var speed := wanted+heel*2.97 if not secondary else wanted
	if upset>.19:
		speed *= .36
	forward = move_toward(forward,speed,dt*(13.1 if secondary else 7.4))
	var grip := 5.3 if secondary else 4.59
	var old := sideways
	sideways = move_toward(sideways,steering*grip,dt*(17.2 if secondary else 10.2))
	x += sideways*dt
	if absf(x)>LANE:
		x = clampf(x,-LANE,LANE)
		sideways *= -.34
	swing += ((old-sideways)*.29-tilt*dt*21.1)
	swing *= exp(-3.83*dt)
	tilt = clampf(tilt+dt*swing,-.328,.328)
	spin += dt*forward/.115
	distance += forward*dt
	if next_arch<GATES.size() and distance>=float(GATES[next_arch]):
		var perfect := absf(x-float(PATH[next_arch]))
		if perfect<(.87 if hard else 1.21):
			good += 1
			streak += 1
			score += 95+15*streak
			if perfect<.45:
				score += 40
				glints += 1
			emit("gate",official,"+%d"%(95+15*streak))
		else:
			errors += 1
			streak = 0
			emit("miss",official,"Мимо")
		gates += 1
	for j in ROLLS.size():
		if shocks.has(j):
			continue
		var offset := x-roller(j)
		if absf(distance-float(ROLLS[j]))<.47 and absf(offset)<.799:
			shocks[j] = true
			upset = .621
			forward *= .34
			sideways = (1. if offset>.0 else -1.)*4.2
			swing -= sideways*.61
			coins = maxi(0,coins-2)
			streak = 0
			dropped += 1
			emit("spill",official,"−2")
	if distance>61. and distance<=61.+forward*dt:
		say("split","smetanin")
	if distance>74.:
		line = "Людям     ·     Себе"
		icon = "fork"
	elif distance>10.:
		line = "Берегись бубликов"
	if distance>=END:
		distance = END
		keep = x>.12
		if gates<=0 or good<(1 if easy else 2):
			lose("Торжественно мимо")
		else:
			score += coins*18
			win(1+int(good>=4)+int(good==6 and dropped==0 and glints>=3))
	_refresh()


func progress() -> float:
	return distance/END


func snapshot() -> Dictionary:
	var info := super.snapshot()
	info.merge({"distance":distance,"x":x,"speed":forward,"gates":gates,"coins":coins,"bumps":dropped,"ribbons":glints})
	return info
