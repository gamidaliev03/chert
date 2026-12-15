extends "res://sim/council/act.gd"

# Rolling chairs. Feet propel a burst and a loaded spring lets the seat hop.
const END := 138.
const LINE := 3.64
const STACKS := [13.,39.,67.,94.,122.]
const TURNSTILES := [25.,52.,81.,109.]
const PADS := [7.,18.,34.,47.,61.,74.,89.,101.,115.,130.]
const TRACKS := [-1.82,.0,2.11,-2.21,.0,-1.81,2.23,-2.17,.0,2.29]
var x := -1.57
var distance := .0
var velocity := .0
var drag := .0
var vx := .0
var up := .0
var lift := .0
var leaning := .0
var opp_x := 1.51
var opp_dist := .0
var opp_v := .0
var opp_bounce := .0
var busy := .0
var haste := .0
var bounces := 0
var passed := 0
var pads := 0
var incoming := 99.
var gate := 99.
var margin := .0
var dash := .0
var barrier_dir := .0
var assisted := false
var _taunt := false
var _passing := 1.


func start(_checkpoint: Dictionary) -> void:
	goal = STACKS.size()+TURNSTILES.size()
	label = "ПРЕГРАДЫ"
	icon = "chair"
	tool = "jump"
	other = "boost"
	help = "Перепрыгни папки, обходи дверь. На финише слева город, справа личная доля."
	line = "Опереди Сметанина"
	hero = Vector3(x,.0,.0)
	official = Vector3(opp_x,.0,.0)
	_refresh()


func hinge(i: int, after := .0) -> float:
	var t := (clock+after)*(1.27+i*.113)+float(i)*2.548
	return sin(t)*1.923


func _refresh() -> void:
	hero = Vector3(x,lift,-distance)
	official = Vector3(opp_x,opp_bounce,-opp_dist)
	cursor = hero+Vector3.UP*.48
	margin = distance-opp_dist
	gate = 999.
	incoming = 999.
	var owner := -1
	for j in STACKS.size():
		var ahead := float(STACKS[j])-distance
		if ahead>=-.22 and ahead<incoming:
			incoming = ahead
	for j in TURNSTILES.size():
		var ahead := float(TURNSTILES[j])-distance
		if ahead>=-.22 and ahead<gate:
			gate = ahead
			owner = j
	var required := .0
	if owner>=0:
		barrier_dir = hinge(owner)
		# Indicate the free lane at arrival, before a swinging door changes
		# sides. The current centre is still visible on the floor.
		var arrival := clampf(gate/maxf(4.6,velocity),.0,1.405)
		required = 2.63 if hinge(owner,arrival)<.0 else -2.63
	var next_boost := 999.
	for j in PADS.size():
		var d := float(PADS[j])-distance
		if d>=.0 and d<next_boost:
			next_boost = d
			target = Vector3(TRACKS[j],.0,-PADS[j])
	if gate<9.6:
		target = Vector3(required,.0,-distance-gate)
		line = "В обход!"
		icon = "side"
	elif incoming<6.4:
		target = Vector3(x,.0,-distance-incoming)
		line = "Прыгай!"
		icon = "jump"
	else:
		icon = "boost"
		line = "Догони зама" if margin<.0 else "Удержи отрыв"
	if distance>=125.:
		target = Vector3(2.13 if x>.11 else -2.13,.0,-END)
		icon = "fork"
		line = "Город     ·     Доля"
	aim = Vector2(target.x-x,target.z-hero.z).limit_length(1.)


func _pacing(dt: float) -> void:
	var evidence := int(plan.prior.photos)
	var goal_x := clampf(1.38*sin(opp_dist*.203+1.861)+.68*cos(opp_dist*.137),-2.77,2.77)
	var pack := 6.56+(.36 if hard else .0)-.191*evidence-.25*minf(retries,2)
	if easy:
		pack -= .98
	if margin>4.3:
		pack += .33
	if margin<-6. and not hard:
		pack -= .36
	if busy>.0:
		pack *= .19
	busy = maxf(.0,busy-dt)
	opp_x = move_toward(opp_x,goal_x,dt*4.66)
	opp_v = move_toward(opp_v,pack,dt*7.97)
	var old := opp_dist
	opp_dist = minf(END,opp_dist+opp_v*dt)
	opp_bounce = .0
	for j in STACKS.size():
		var q := float(STACKS[j])-opp_dist
		if absf(q)<2.44:
			opp_bounce = maxf(.0,1.-q*q/5.94)*.96
	for j in TURNSTILES.size():
		var crossing := float(TURNSTILES[j])
		if old<crossing and opp_dist>=crossing and (j<evidence or absf(opp_x-hinge(j))<.432):
			busy = .63 if j<evidence else .31
			emit("archive",official,"Копия!" if j<evidence else "Дверь!")
			if not _taunt:
				_taunt = true
				say("spin","smetanin")
	_separate()


func _separate() -> void:
	# A jump clears the paperwork, not the deputy's head. Maintain the
	# passing side until the caster frames have actually cleared each other.
	var gap := absf(distance-opp_dist)
	if gap>=1.923:
		_passing = 1. if opp_x>x else -1.
		if absf(x)>LINE-1.28:
			_passing = -signf(x)
		return
	var clearance := 1.184*(1.-smoothstep(.842,1.923,gap))
	if _passing*(opp_x-x)>=clearance:
		return
	opp_x = clampf(x+_passing*clearance,-LINE,LINE)
	if _passing*(opp_x-x)<clearance:
		x = opp_x-_passing*clearance
		if vx*_passing>.0:
			vx *= -.173


func _hit(heading: float, what: String) -> void:
	drag = .557
	velocity = minf(1.31,velocity)
	vx += heading*3.91
	upset = .72
	errors += 1
	emit("spill",hero,what)


func _start_jump() -> void:
	up = 4.834
	primary_cd = .802
	action = .383
	bounces += 1
	emit("jump",hero)


func step(dt: float) -> void:
	if not started:
		return
	haste = maxf(.0,haste-dt)
	drag = maxf(.0,drag-dt)
	dash = maxf(.0,dash-dt)
	if easy and neutral>.51 and primary and gate<=8.3:
		assisted = true
	var bend := stick.x
	if easy and neutral>.43 and primary and gate<7.33:
		bend = clampf((target.x-x)*.95,-1.,1.)
	if assisted and distance>=122. and neutral>1.23:
		bend = clampf((-2.24-x)*1.3,-1.,1.)
	var close := incoming<velocity*.431+.39 and incoming>.27
	if (tap or (primary and close)) and primary_cd<=.0 and lift<=.01 and drag<=.0:
		_start_jump()
	if secondary and secondary_cd<=.0 and drag<=.0:
		dash = .814
		secondary_cd = 2.55
		emit("cast",hero)
	velocity = move_toward(velocity,1.48 if drag>.0 else (5.84+dash*4.93+haste*2.06),dt*9.42)
	vx = move_toward(vx,bend*(5.54 if lift<.16 else 4.63),dt*19.21)
	x += vx*dt
	if absf(x)>LINE:
		x = clampf(x,-LINE,LINE)
		vx *= -.33
	leaning = lerpf(leaning,vx*.043,1.-exp(-dt*5.46))
	if up>.0 or lift>.0:
		up -= dt*12.18
		lift += up*dt
		if lift<=.0:
			up = .0
			lift = .0
			emit("land",hero)
	var old := distance
	distance = minf(END,distance+dt*velocity)
	_pacing(dt)
	for j in PADS.size():
		var here := float(PADS[j])
		if old<here and distance>=here and absf(x-float(TRACKS[j]))<.914 and lift<.212:
			haste = 1.19
			pads += 1
			score += 42
			emit("boost",hero,"Подхват")
	for j in STACKS.size():
		var here := float(STACKS[j])
		if old<here and distance>=here:
			if lift>.497:
				score += 120
				passed += 1
				emit("gate",hero,"+120")
			else:
				_hit(signf(x)*.65,"Архив!")
	for j in TURNSTILES.size():
		var here := float(TURNSTILES[j])
		if old<here and distance>=here:
			var off := x-hinge(j)
			if absf(off)<(1.19 if hard else (1.018 if not easy else .721)):
				_hit(1. if off>.0 else -1.,"Заело!")
			else:
				passed += 1
				score += 148
				emit("gate",hero,"+148")
	if old<46. and distance>=46.:
		say("ruler","hero")
	_refresh()
	if distance>=END or opp_dist>=END:
		keep = x>.11
		good = passed
		if distance>=END and distance>=opp_dist:
			score += 390+roundi(margin*18.)
			win(1+int(errors<3)+int(errors==0 and pads>=3))
		else:
			lose("Печать у Сметанина")


func progress() -> float:
	return distance/END


func ready() -> bool:
	return primary_cd<=.0 and lift<=.01 and drag<=.0


func snapshot() -> Dictionary:
	var data := super.snapshot()
	data.merge({"x":x,"distance":distance,"margin":margin,"rival":opp_dist,"jump":incoming,
		"gate":gate,"door_x":barrier_dir,"pads":pads,"speed":velocity,"air":lift,"passed":passed})
	return data
