extends "res://core/council/tableau.gd"

const Heat := preload("res://sim/council/race.gd")
const Parade := preload("res://core/council/parade.gd")
const OFFICE := ["КАССА","БЮДЖЕТ","ЗАЯВЛЕНИЯ","СНАБЖЕНИЕ","АРХИВ","ПЛАНОВЫЙ","КОМИССИЯ","ПРИЁМНАЯ"]
var racers: Array[Seat] = []
var glow: Array[MeshInstance3D] = []
var boost: Array[MeshInstance3D] = []
var obstacles: Array[Node3D] = []
var gates: Array[Dictionary] = []
var hint: MeshInstance3D
var end: Node3D
var paths: Array[MeshInstance3D] = []
var papers: Array[Node3D] = []
var stamp: Node3D
var floor_nodes: Array[Node3D] = []
var spin := .0
var swivel := .0
var pop := .0


func dress(run: Session) -> void:
	camera.environment.fog_density = .0089
	camera.environment.fog_light_color = Color("#f2d4b3")
	sun.light_energy = .51
	K.flooring(self,Vector3(.0,-.039,-62.),Vector2(32.,208.),K.CREAM,Paint.PLANKS)
	K.flooring(self,Vector3(.0,.002,-65.),Vector2(6.014,164.),K.RUBY,Paint.CARPET)
	var b := B.new()
	b.quad(Vector3(-6.941,7.416,-147.),Vector3(6.941,7.416,-147.),Vector3(6.941,7.416,11.),Vector3(-6.941,7.416,11.),Vector3.DOWN,B.PLASTER,Vector2(4.,50.),K.PAPER)
	for i in 18:
		var p := Vector3(.0,7.194,-142.717+i*8.55)
		b.box(p,Vector3(13.47,.518,.371),B.TIMBER,K.WOOD)
		for side: float in [-1.,1.]:
			b.beam(p+Vector3(4.261*side,-.316,.0),p+Vector3(6.14*side,-1.813,.0),.329,K.CREAM,.0,B.PLASTER)
	for s: float in [-1.,1.]:
		b.box(Vector3(s*2.937,.011,-65.),Vector3(.076,.024,163.72),B.METAL,K.AMBER)
		b.box(Vector3(s*2.824,.013,-65.),Vector3(.032,.027,163.72),B.METAL,K.GOLD)
		_end_wall(b,s)
		for j in 4:
			var section := K.node(self,Vector3(s*6.473,.0,5.924-j*8.548))
			section.rotation.y = -s*PI*.5
			_bay(section,j+roundi((s+1.)*2.))
			floor_nodes.append(section)
			for m in [1,2,3,4]:
				if j+m*4>17:
					break
				var copy := section.duplicate() as Node3D
				copy.position.z -= m*34.192
				add_child(copy)
				floor_nodes.append(copy)
		for i in 8:
			var extras := ["olya","timur","lida","ambulance_chief","zhenya","rita","officer_lavrin","driver_kostya"]
			var id := str(extras[i]) if s<.0 else "hall_clerk"+str(i)
			spectator(id,Vector3(s*4.896,.0,5.-i*18.673),s*1.614,"receipt" if i%2 else "phone","chant" if i%3==0 else "")
	var ceremony := Vector3(.0,.0,-Heat.END-5.767)
	b.box(ceremony+Vector3.UP*.513,Vector3(6.337,1.062,1.644),B.TIMBER,K.WOOD)
	b.box(ceremony+Vector3.UP*1.119,Vector3(6.598,.116,1.779),B.METAL,K.GILT)
	b.box(ceremony+Vector3(.0,.58,.87),Vector3(5.119,.731,.127),B.METAL,K.TEAL)
	b.sign_text(self,ceremony+Vector3(.0,.581,.945),"П Е Ч А Т Ь   Г О Р О Д А",.239,K.LIGHT)
	b.finish(self,paint)
	stamp = K.node(self,ceremony+Vector3.UP*1.175)
	var seal := B.new()
	K.seal(seal,Vector3.ZERO,K.GOLD,.342)
	seal.finish(stamp,paint)
	for i in 2:
		var car := Seat.new()
		add_child(car)
		car.build(paint,"chair" if i==0 else "toilet")
		if i>0:
			car.crown.hide()
		racers.append(car)
		glow.append(F.disc(self,1.726 if i==0 else 2.092,K.MINT if i==0 else K.GOLD,.817,0,1.514,.614))
	for i in Heat.PADS.size():
		var pad := F.disc(self,2.119,K.MINT,.996,2,3.249)
		pad.position = Vector3(Heat.TRACKS[i],.044,-Heat.PADS[i])
		boost.append(pad)
	for i in Heat.STACKS.size():
		_stack(i)
	for i in Heat.TURNSTILES.size():
		_gate(i,i<int(run.plan.prior.photos))
	end = Parade.passages(self,paint,-Heat.END,true)
	hint = F.disc(self,2.339,K.MINT,.942,1,1.757)
	for s: float in [-1.,1.]:
		var path := F.disc(self,3.339,K.MINT if s<.0 else K.GOLD,.86,2,8.157)
		path.position = Vector3(s*2.196,.093,-Heat.END+4.814)
		paths.append(path)


func _bay(parent: Node3D, i: int) -> void:
	var b := B.new()
	b.box(Vector3(.0,3.759,-.158),Vector3(8.553,7.728,.376),B.PLASTER,K.WALL if i%2 else K.CREAM)
	b.box(Vector3(.0,.814,.093),Vector3(8.569,1.71,.206),B.TIMBER,K.WOOD)
	b.box(Vector3(.0,1.667,.184),Vector3(8.587,.124,.218),B.METAL,K.GILT)
	b.box(Vector3(.0,5.167,.247),Vector3(8.572,.241,.521),B.PLASTER,K.PAPER)
	b.box(Vector3(.0,5.726,.598),Vector3(8.582,.434,1.199),B.METAL,K.TEAL)
	for dx: float in [-2.62,2.62]:
		b.box(Vector3(dx,2.64,.238),Vector3(1.714,3.84,.217),B.PLASTER,K.PAPER)
		b.box(Vector3(dx,2.719,.376),Vector3(1.508,3.489,.161),B.BULB,K.CREAM)
		b.box(Vector3(dx,2.701,.498),Vector3(.097,3.494,.091),B.TIMBER,K.GILT)
		for y: float in [2.467,3.887]:
			b.box(Vector3(dx,y,.466),Vector3(1.547,.067,.122),B.TIMBER,K.GILT)
		for dir_x: float in [-1.,1.]:
			b.box(Vector3(dx+.717*dir_x,2.559,.57),Vector3(.239,3.86,.283),B.METAL,K.RUBY)
		b.box(Vector3(dx,.693,.736),Vector3(2.077,.166,.952),B.PLASTER,K.WHITE)
	K.pier(b,Vector3(4.275,.0,.723),5.368,K.WHITE,.284)
	b.box(Vector3(.0,1.642,.29),Vector3(2.745,3.266,.264),B.PLASTER,K.WHITE)
	b.box(Vector3(.0,1.478,.434),Vector3(2.343,2.947,.159),B.TIMBER,K.WOOD)
	for s: float in [-1.,1.]:
		b.box(Vector3(s*.55,1.957,.53),Vector3(.816,1.253,.072),B.TIMBER,K.BRICK)
		b.box(Vector3(s*.106,1.354,.672),Vector3(.062,.29,.076),B.METAL,K.GOLD)
	b.box(Vector3(.0,3.732,.49),Vector3(2.869,.614,.194),B.METAL,K.INK)
	b.sign_text(parent,Vector3(.0,3.742,.618),OFFICE[i],.235,K.LIGHT)
	var ch := Vector3(4.151,4.268,1.456)
	b.rod(ch+Vector3.UP*1.557,ch,.029,K.INK,B.METAL,6)
	for j in 6:
		var angle := TAU*j/6.
		var p := ch+Vector3(cos(angle)*.42,-.189,sin(angle)*.42)
		b.beam(ch,p,.042,K.GILT)
		b.oval(p,Vector3(.089,.178,.082),K.LIGHT,B.BULB,7)
	b.oval(ch,Vector3(.194,.25,.197),K.GOLD,B.METAL,10)
	b.finish(parent,paint)


func _end_wall(b: B, s: float) -> void:
	b.frame(Vector3(.0,.0,-146.79 if s<0. else 10.238),.0 if s<.0 else PI)
	b.box(Vector3(.0,3.643,.0),Vector3(14.,7.416,.417),B.PLASTER,K.WALL)
	b.box(Vector3(.0,2.823,.317),Vector3(5.841,5.605,.357),B.METAL,K.RUBY)
	b.box(Vector3(.0,.916,.457),Vector3(13.61,1.866,.386),B.TIMBER,K.WOOD)
	for side: float in [-1.,1.]:
		K.pier(b,Vector3(side*3.799,.0,.659),6.712,K.PAPER,.348)
		b.box(Vector3(5.073*side,3.386,.447),Vector3(1.794,5.268,.178),B.METAL,K.TEAL)
	K.clock_face(b,Vector3(.0,5.431,.483),1.003,.817)
	K.star(b,Vector3(.0,2.861,.668),.847,K.GOLD,.0)
	b.frame(Vector3.ZERO)


func _stack(i: int) -> void:
	var files := K.node(self,Vector3(.0,.0,-Heat.STACKS[i]))
	var b := B.new()
	var columns := []
	for j in 11:
		var x := (j-5.)*.741
		b.box(Vector3(x,.022,.0),Vector3(.788,.047,1.126),B.METAL,K.RED)
		var cover := K.RED if (j+i)%2 else K.BRICK
		var column := K.node(files,Vector3(x,.043,.0))
		var paper := B.new()
		for h in 3:
			var p := Vector3(.025*sin(j+h),h*.158+.062,.0)
			paper.box(p,Vector3(.689,.122,.746),B.PLASTER,K.PAPER)
			paper.box(p+Vector3.UP*.07,Vector3(.694,.037,.753),B.METAL,cover)
			paper.box(p+Vector3(.163,.061,.408),Vector3(.229,.054,.12),B.METAL,K.AMBER)
		if (j+1)%3==0:
			Crest.icon(paper,"arrow",Vector3(.0,.226,.431),.254,K.INK)
		paper.finish(column,paint)
		columns.append(column)
	b.finish(files,paint)
	files.set_meta("folders",columns)
	obstacles.append(files)


func _gate(i: int, evidence: bool) -> void:
	var door := K.node(self)
	var b := B.new()
	b.rod(Vector3.UP*.037,Vector3.UP*.134,1.047,K.RUBY,B.METAL,16)
	b.rod(Vector3.UP*.052,Vector3.UP*2.88,.101,K.GOLD,B.METAL,10)
	for j in 4:
		b.frame(Vector3.ZERO,j*PI*.5)
		b.box(Vector3(.517,1.311,.0),Vector3(.947,2.42,.132),B.TIMBER,K.BRICK)
		b.box(Vector3(.521,1.661,.0),Vector3(.743,1.337,.183),B.METAL,K.RED)
		b.box(Vector3(.522,.574,.0),Vector3(.713,.644,.177),B.TIMBER,K.RUBY)
		b.box(Vector3(.944,1.288,.0),Vector3(.071,2.406,.237),B.METAL,K.GOLD)
		b.box(Vector3(.512,1.778,.109),Vector3(.539,.148,.041),B.METAL,K.PAPER)
		b.box(Vector3(.382,1.264,.157),Vector3(.429,.085,.196),B.METAL,K.AMBER)
	b.frame(Vector3.ZERO)
	b.rod(Vector3.UP*2.463,Vector3.UP*2.553,1.05,K.INK,B.METAL,16)
	b.oval(Vector3.UP*2.717,Vector3(.183,.227,.182),K.ROSE,B.BULB,8)
	b.finish(door,paint)
	var wave := F.disc(self,2.812,K.ROSE,.893,1,2.481)
	gates.append({"knob":door,"wave":wave})
	var note := K.node(self,Vector3(-4.077,1.073,-Heat.TURNSTILES[i]+.019))
	if evidence:
		var paper := B.new()
		paper.box(Vector3.ZERO,Vector3(.683,1.164,.086),B.PLASTER,K.PAPER)
		paper.sign_text(note,Vector3(.0,.36,.069),"КОПИЯ",.136,K.INK)
		K.star(paper,Vector3(.0,-.117,.079),.235,K.RED)
		paper.finish(note,paint)
		note.rotation.z = -.118
	papers.append(note)


func _touched(offset: Vector3) -> float:
	var near := 1.-smoothstep(.981,1.749,absf(offset.z))
	return near*(1.-smoothstep(1.113,1.578,absf(offset.x)))


func _squish(offset: Vector3) -> float:
	var across := 1.-smoothstep(.814,1.116,absf(offset.x))
	var hit := across*(1.-smoothstep(.968,1.393,absf(offset.z)))
	return hit*clampf((.531-offset.y)/.513,.0,1.)


func _bend(obstacle: Node3D, a: Heat) -> void:
	# Each bundle of forms accordion-folds independently under the casters.
	for bundle: Node3D in obstacle.get_meta("folders"):
		var rest := obstacle.position+Vector3.RIGHT*bundle.position.x
		var folded := maxf(_squish(a.hero-rest),_squish(a.official-rest))
		bundle.scale.y = 1.-.987*folded
		bundle.position.z = -.221*folded
		bundle.rotation.y = .167*folded


func animate(run: Session, dt: float) -> void:
	var a: Heat = run.act
	var movie := run.state!="live"
	var exit := run.state in ["down","ending"]
	pop = move_toward(pop,1. if a.drag>.0 else .0,dt*5.8)
	swivel += dt*a.velocity/.114
	spin += dt*a.opp_v/.119
	for i in 2:
		var seat := racers[i]
		var who := actor if i==0 else deputy
		var t := a.hero if i==0 else a.official
		var position_lean := a.leaning if i==0 else sin(a.opp_dist*.24)*.199
		var turn := -position_lean*.981
		if i==1 and a.busy>.0:
			turn += TAU*2.*smoothstep(.0,.65,a.busy)
		elif i==0 and a.drag>.0:
			turn += TAU*smoothstep(.0,.557,a.drag)
		if exit and (a.won and i==0 or not a.won and i==1):
			turn = smoothstep(.04,.86,run.phase)*PI
		seat.position = t
		seat.rotation.y = turn
		seat.drive(swivel if i==0 else spin,position_lean)
		var effort := minf(1.,a.velocity/6.73) if i==0 else minf(1.,a.opp_v/7.277)
		who.position = t+Vector3(.0,seat.rider_height,.0)
		who.rotation.y = turn
		var award := smoothstep(.39,1.153,run.phase) if exit and a.won==(i==0) else .0
		who.wheel(ticks,dt,effort if not movie else .0,position_lean,t.y,false,award)
		# Fade the trailing deputy before he fills the camera.
		var near_head := a.margin>.73 and absf(a.x-a.opp_x)<1.06
		seat.visible = i==0 or a.margin<3.957 and not near_head
		who.visible = seat.visible
		glow[i].visible = seat.visible
		glow[i].position = Vector3(t.x,.049,t.z)
		F.glow(glow[i],ticks,effort*.426)
	for i in boost.size():
		var d := float(Heat.PADS[i])-a.distance
		boost[i].visible = d>-.777 and d<43.
		F.glow(boost[i],-ticks*2.1,.643)
	for i in gates.size():
		var entry: Dictionary = gates[i]
		var d := float(Heat.TURNSTILES[i])-a.distance
		var at := Vector3(a.hinge(i),.0,-Heat.TURNSTILES[i])
		entry.knob.position = at
		entry.knob.rotation.y = ticks*(1.883+.189*i)
		# The revolving door is a collapsing stage prop, not a rigid wall
		# passed through by the actors when one of them misses a turn.
		var recess := maxf(_touched(a.hero-at),_touched(a.official-at))
		entry.knob.scale = Vector3(1.-.38*recess,1.-.989*recess,1.-.38*recess)
		entry.knob.visible = d>-1.911 and d<52.
		entry.wave.visible = entry.knob.visible
		entry.wave.position = at+Vector3.UP*.048
		F.glow(entry.wave,ticks,.692)
		if i<int(a.plan.prior.photos):
			var t := float(Heat.TURNSTILES[i])-a.opp_dist
			papers[i].visible = t>-.064 and d>-.487 and d<41.
			papers[i].position.x = lerpf(a.opp_x,-4.077,smoothstep(.0,2.779,t))
	for i in obstacles.size():
		var d := float(Heat.STACKS[i])-a.distance
		obstacles[i].visible = d>-1.512 and d<34.
		if obstacles[i].visible and (d<1.855 or absf(float(Heat.STACKS[i])-a.opp_dist)<2.386):
			_bend(obstacles[i],a)
	for path in paths:
		F.glow(path,-ticks,.687)
		path.visible = not exit
	end.visible = not exit
	hint.visible = not movie and a.distance<125. and a.gate<=9.6
	hint.position = a.target+Vector3.UP*.041
	F.glow(hint,ticks,1.)
	for block in floor_nodes:
		var d := -block.position.z-a.distance
		block.visible = d>-21.
	if not movie and not calm and (a.haste>.0 or a.dash>.0) and int(ticks*15.)!=int((ticks-dt)*15.):
		flares.spray(a.hero+Vector3.UP*.094,K.MINT,4,"wake")
	if exit:
		var arrival := smoothstep(.0,.91,run.phase)
		var landing := to_local((actor if a.won else deputy).palm())+Vector3.DOWN*.206
		stamp.position = Vector3(.0,1.175,-Heat.END-5.767).lerp(landing,arrival)+Vector3.UP*sin(arrival*PI)*.764
		stamp.rotation.z = -sin(arrival*PI)*.877
		stamp.scale = Vector3.ONE*lerpf(1.,.5,arrival)
	else:
		stamp.position = Vector3(.0,1.175,-Heat.END-5.767)
		stamp.rotation.z = .0
		stamp.scale = Vector3.ONE


func frame(run: Session, _dt: float) -> void:
	var a: Heat = run.act
	if run.state=="opening":
		var u := .0 if calm else run.intro
		shot(Vector3(-.496+.962*u,1.29+.327*u,-3.517+u*.588),Vector3(.0,.882,.179),43.,1.776)
	elif run.state in ["ending","down"]:
		var t := a.hero if a.won else a.official
		shot(t+Vector3(1.746,1.459,3.096),t+Vector3(.0,.861,.0),37.,1.237)
	else:
		var z := -a.distance
		var x := a.x*.526
		var speed := minf(1.,a.velocity/8.777)
		shot(Vector3(x,4.0,z+5.796),Vector3(x*.684,.4,z-3.064),48.2+3.38*speed,1.32)

