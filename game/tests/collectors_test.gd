extends SceneTree

const Run := preload("res://core/collectors/run.gd")
const Keys := preload("res://core/collectors/desk_keys.gd")
const ARM := ["alert","shove","prepare","fuss","barge","leap","bang"]
var failures := 0


func check(what: bool, because: String) -> void:
	if not what:
		failures += 1
		push_error(because)


func _initialize() -> void:
	var standard := trip(60)
	for fps: int in [20,30,120]:
		var replay := trip(fps)
		for key: String in ["outcome","hits","score","combo","dashes","blocks","retries","seconds"]:
			check(replay[key]==standard[key],"frame-rate drift %d Hz in %s"%[fps,key])
	check(standard.won and standard.stars==1 and standard.retries in [1,2],"Standard play needs defence on the first director, then adapts.")
	var accessible := trip(24,{"easy":true})
	check(accessible.retries==0 and accessible.stars==1,"A held gesture completes the accessible route.")
	var hard := trip(30,{"hard":true})
	check(hard.won and hard.retries<=3,"Even the difficult route has a recovery path.")
	var master := trip(60,{"reason":"lekha"},"master")
	check(master.receipts==3 and master.retries==0,"All three copies must be reachable on foot in one attempt.")
	check(master.stars==3 and master.blocks>=4 and master.combo>=6 and master.dashes>0,"Timed defence and pickups earn three stars.")
	var defended := trip(30,{"hard":true},"guard")
	check(defended.stars>=2 and defended.retries==0,"The difficult route rewards timely guard.")
	var recovered := trip(60,{},"recover")
	check(recovered.won and recovered.reclaimed==1,"An abandoned case can be recovered once, the encounter remains winnable.")
	interrupted()
	bindings()
	print("Collectors simulation · ",failures," failures")
	quit(0 if failures==0 else 1)


func trip(fps: int, options: Dictionary = {}, route := "hold") -> Dictionary:
	var sim := Run.new(options)
	var dt := 1./float(fps)
	var phases := {}
	var events := {}
	var sections := {}
	var voices := {}
	var quick := false
	for i in range(186*fps):
		sections[sim.stage] = true
		phases[sim.state] = true
		var stick := Vector2.ZERO
		var defense := false
		var attack := true
		if route!="hold":
			for fighter in sim.people:
				if fighter!=sim.hero and fighter.move in ARM and not fighter.contact:
					defense = true
		if route=="master":
			if sim.state=="passage" and not sim.receipts[sim.stage-1] or sim.stage==3 and not sim.receipts[2] and sim.state=="fight":
				var path: Vector2 = Run.PAPER[sim.stage-1]-sim.hero.p
				stick = path.normalized()
				attack = false
			if not quick and sim.state=="fight" and sim.age>.27:
				sim.press("dash")
				quick = true
		if route=="recover" and sim.state=="grab" and sim.reclaimed==0:
			stick = Vector2.LEFT
			attack = false
		if sim.state=="down" and sim.age>=2.43:
			sim.retry()
		sim.tick(dt,stick,attack,defense,false)
		for ev in sim.drain():
			events[ev.kind] = int(events.get(ev.kind,0))+1
			if ev.kind=="voice":
				voices[ev.line] = true
		if not sim.active:
			break
	check(sim.state=="complete" and sim.briefcase,"%s · incomplete at %s block %d"%[route,sim.state,sim.stage])
	check(sections.size()==3,"Only visited "+str(sections))
	for phase in ["arrival","fight","director","passage","grab","carry","printing"]:
		check(phases.has(phase),"No phase "+phase)
	for kind in ["wind","clap","tumble","warning","pickup","stamp","return","confetti","rattle"]:
		check(events.has(kind),"Missing action "+kind)
	for kind in ["lekha" if options.get("reason")=="lekha" else "open","hello","team","boss","case","copy","turn","leave"]:
		check(voices.has(kind),"Missing line "+kind)
	var result := sim.result("won" if sim.briefcase else "lost")
	result["reclaimed"] = sim.reclaimed
	print(fps," Hz · ",route," ",options," · ",result)
	return result


func interrupted() -> void:
	var sim := Run.new()
	sim.begin()
	for i in 1800:
		if sim.state=="down":
			break
		sim.tick(1./30.,Vector2.ZERO,false,false,false)
	check(sim.state=="down" and sim.hero.hp==0,"No permanent invulnerability from being idle.")
	var failure := sim.result("lost")
	check(not failure.won and failure.stars==0 and not failure.briefcase,"No award for conceding.")
	sim.retry()
	check(sim.hero.hp==Run.LIMIT and sim.stage==1 and sim.state=="fight","Recovery resets posture on the same street.")
	sim.press("dash")
	sim.tick(.1,Vector2.RIGHT,false,false,false)
	check(sim.hero.move=="dash" and sim.dashes==1,"Dash must respond to a tap.")
	sim.press("dash")
	sim.tick(.21,Vector2.LEFT,false,false,false)
	check(sim.dashes==1 and sim.dash_cd>.0,"No overlapping dash.")
	sim.clear_input()
	check(not sim.result("left").won and sim.result("left").stars==0,"Leaving has no success side effects.")


func bindings() -> void:
	var keys := Keys.new()
	keys.layout(Vector2(1280.,720.))
	var pointer := InputEventMouseButton.new()
	pointer.position = Vector2(680.,220.)
	pointer.button_index = MOUSE_BUTTON_LEFT
	pointer.pressed = true
	check(keys.map(pointer,0,false)=="attack","Left mouse begins the series.")
	pointer.button_index = MOUSE_BUTTON_RIGHT
	check(keys.map(pointer,0,false)=="guard","Right mouse is guard.")
	pointer.pressed = false
	keys.map(pointer,0,false)
	check(keys.held("attack") and not keys.held("guard"),"Independent mouse buttons.")
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = .08
	keys.map(stick,0,false)
	check(keys.motion().is_zero_approx(),"Ignore stick drift.")
	stick.axis_value = -.92
	keys.map(stick,0,false)
	check(keys.motion().x<-.93,"The left stick owns the path.")
	stick.axis = JOY_AXIS_LEFT_Y
	stick.axis_value = .82
	check(keys.map(stick,3,false)=="down","Analog menu.")
	check(keys.map(stick,3,false)=="","A held axis does not skip the next entry.")
	keys.reset()
	check(keys.motion().is_zero_approx() and not keys.held("attack"),"Cross-device focus loss clears every source.")
