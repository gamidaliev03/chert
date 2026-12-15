extends RefCounted
# Every model in the petitioner row comes from one saved person's record.
# A handful of familiar onlookers fill the gallery without signing a claim.
const Base := preload("res://core/council/tableau.gd")
const Hearing := preload("res://sim/council/square.gd")
const Player := Base.Player
const Session := Base.Session
const Crest := Base.Crest
const K := Base.K
const F := Base.F
const SPECIAL := ["valentina","olya","sanya","smetanin"]
const WATCH := ["lida","timur","driver_kostya","rita","officer_lavrin","zhenya","mayor_kunis","ambulance_chief","lekha","mikhailych","petrovich","arsen"]
const EDGES := [
	Vector3(-6.341,.0,-2.816),Vector3(6.25,.0,-2.734),Vector3(-6.361,.0,2.727),
	Vector3(6.522,.0,2.946),Vector3(-4.946,.0,4.297),Vector3(4.991,.0,4.376),
	Vector3(-5.729,.0,-3.924),Vector3(5.267,.0,-4.976),Vector3(-6.582,.0,-1.591),
	Vector3(6.314,.0,-1.663),Vector3(-6.279,.0,1.689)
]
var stage: Base
var entries: Array[Dictionary] = []
var votes := {}
var speaker: Player
var mother: Player
var producer: Player
var close_shot := false
var active := ""
var _places: Array[Vector3] = []
var _widths: Array[float] = []


func _home(a: Hearing, index: int) -> Vector3:
	if index<6:
		var lane := posmod(int(Hearing.QUEUE[index])+a._queue_seed,3)-1
		var before := index<3
		return Vector3(lane*Hearing.REACH+(-.738 if before else .771),.0,-4.654-(index%2)*.257)
	if index<11:
		var n := index-6
		var corner := posmod(int(Hearing.FACES[n])+a._queue_seed,4)
		var variant := -.719 if n==4 else (.742 if n==1 else .0)
		match corner:
			0: return Vector3(1.811 if variant>=0 else -1.826,.0,-4.618)
			1: return Vector3(6.48,.0,variant)
			2: return Vector3(1.884 if variant>=0 else -2.332,.0,4.782)
			_: return Vector3(-6.52,.0,variant)
	return EDGES[(index-11)%EDGES.size()]


func _add(person: Dictionary, location: Vector3, number: int, active_voter: bool) -> void:
	var id: String = person.id
	if votes.has(id):
		return
	var relative := stage.yaw_to(location,Vector3.ZERO)
	var model := stage.person(id,location,relative,person)
	var placard: Node3D
	if person.get("prop","")!="":
		model.hold(person.prop)
	elif active_voter and (person.claim or number%2==0):
		placard = Crest.board(stage,stage.paint,person,number%2==0,not stage.light or number<6)
		placard.scale = Vector3.ONE*.793
		placard.visible = false
	elif number%2!=0:
		model.hold("receipt" if person.get("claim",false) else "phone")
	F.shadow(model,1.193,.868)
	var row := {"person":model,"id":id,"origin":location,"board":placard,
		"listed":active_voter,"number":number,"claim":person.get("claim",false),"spring":.0,
		"effort":.0,"info":person}
	entries.append(row)
	votes[id] = row
	_places.append(location)
	_widths.append(.567 if str(person.get("prop","")).begins_with("tv/") else .411)


func build(table: Base, run: Session) -> void:
	stage = table
	var a: Hearing = run.act
	for i in run.plan.public.size():
		_add(run.plan.public[i],_home(a,i),i,true)
	var roster: Array = SPECIAL.duplicate()
	roster.append_array(WATCH)
	var count := 0
	for id: String in roster:
		if votes.has(id) or not run.plan.crew.has(id):
			continue
		var location := Vector3((-1. if count%2 else 1.)*(.673+floori(count*.5)*1.547),.158,-6.317)
		if id=="smetanin":
			location = a.official+Vector3.RIGHT*.252
		else:
			count += 1
		_add(run.plan.crew[id],location,entries.size(),false)
		if count>=(5 if stage.light else 9):
			break
	mother = stage.face("valentina")
	producer = stage.face("olya")


func face(id: String) -> Player:
	return stage.face(id)


func caller_sight() -> Vector3:
	return stage.to_local(speaker.face()) if speaker else Vector3.ZERO


func _microphone(a: Hearing) -> Vector3:
	var reach := a.target*Vector3(1.,.0,1.)
	return reach.normalized()*3.968


func _base(a: Hearing, row: Dictionary, lead: bool) -> Vector3:
	var landing: Vector3 = row.origin
	if a.wave==3 and row.id=="valentina":
		return Vector3(-3.659,.0,-3.877)
	if lead and a.pause<=.0:
		if a.wave==0:
			return Vector3(a.side,.0,-4.081)
		if a.wave==1:
			return _microphone(a)
	if a.wave==2 and row.number in [11,12,13]:
		return landing+Vector3(.461*signf(-landing.x),.0,.0)
	return landing


func _target(run: Session, a: Hearing, row: Dictionary, lead: bool) -> Vector3:
	var at := _base(a,row,lead)
	if run.state=="opening" and stage.speaking==row.id:
		at = Vector3(-1.361,.0,-3.623)
	if run.state=="ending" and at.z>3.74:
		at.x = signf(at.x)*(6.365 if absf(at.x)>4.51 else 4.781)
	if run.state=="ending" and not a.keep and row.id=="valentina":
		# Come round the left side of the pedestal to receive the key.
		var d: Vector3 = row.person.position-a.hero
		if d.z<-.87 and d.x>-.62:
			at = a.hero+Vector3(-1.17,.0,-1.537)
		elif d.z<.391:
			at = a.hero+Vector3(-1.734,.0,.462)
		elif d.z<1.134:
			at = a.hero+Vector3(-1.409,.0,1.221)
		else:
			at = a.hero+Vector3(-.671,.0,1.56)
	return at


func _arrivals(run: Session, a: Hearing, dt: float, seat: Vector3) -> void:
	# Predict the whole row before any gestures. A speaker can step up to
	# the mic without crossing a neighbour; the line gives them room.
	var first := -1
	var returning := run.state=="ending" and not a.keep
	var cut := close_shot or stage._last_state=="opening"
	for i in entries.size():
		var row := entries[i]
		var lead: bool = row.id==active
		var handoff: bool = returning and row.id=="valentina"
		if (lead and not returning) or handoff:
			first = i
		var previous: Vector3 = row.person.position
		var goal := _target(run,a,row,lead)
		var speed := 5.33 if lead and a.wave==1 or handoff else 3.26
		previous.y = goal.y
		_places[i] = goal if cut else previous.move_toward(goal,speed*dt)
	for pass_index in 4:
		var moving := false
		for i in entries.size():
			var delta := _places[i]-seat
			delta.y = .0
			var radius := 1.196+_widths[i]
			if delta.length_squared()<radius*radius:
				if delta.is_zero_approx():
					delta = Vector3.LEFT*.0001
				_places[i] += delta.normalized()*(radius-delta.length())
				moving = true
			for j in i:
				var d := _places[i]-_places[j]
				d.y = .0
				var width := _widths[i]+_widths[j]
				if d.length_squared()>=width*width-.0001:
					continue
				moving = true
				if d.is_zero_approx():
					d = Vector3.RIGHT*.0001
				var separate := d.normalized()*(width-d.length())
				var bias := .0 if i==first else (1. if j==first else .5)
				_places[i] += separate*bias
				_places[j] -= separate*(1.-bias)
		if not moving:
			break


func advance(run: Session, dt: float, seat: Vector3) -> void:
	var a: Hearing = run.act
	close_shot = run.state=="opening"
	active = stage.speaking if close_shot else a.caller
	speaker = face(active)
	var stamping := a.wave==0
	var chanting := a.wave==1
	var energized := minf(1.,.385+a.elapsed*.113) if not close_shot else .46
	var return_key := run.state=="ending" and not a.keep
	_arrivals(run,a,dt,seat)
	for i in entries.size():
		var row := entries[i]
		var person: Player = row.person
		var lead := person.identity==active
		var close := lead and close_shot
		var handoff := return_key and person.identity=="valentina"
		var previous := person.position
		var travel := _places[i]
		previous.y = travel.y
		var front_camera := close or handoff
		var gait := minf(3.3,(travel-previous).length()/maxf(.003,dt))
		var speech := 1. if front_camera or lead and (stamping or chanting) else .0
		row.effort = lerpf(float(row.effort),speech,1.-exp(-dt*7.76))
		var proximity := clampf(float(row.effort),.0,1.)
		var lean := sin(stage.ticks*(3.731+person.phase*.233)+person.phase)*.116
		var rebound := float(row.spring)
		row.spring = maxf(.0,rebound-dt*1.38)
		if not stage.calm:
			travel.y += .247*sin(rebound*PI)
		person.position = travel
		var focus := a.hero+Vector3.UP*1.412
		if close:
			focus = Vector3(-.733,1.576,-1.621)
		elif handoff:
			focus = stage.actor.position+Vector3.UP*1.272
		elif lead and chanting:
			focus = Vector3.ZERO
		var heading := stage.yaw_to(person.position,focus)
		person.rotation.y = heading if close else rotate_toward(person.rotation.y,heading,maxf(.018,5.067*dt))
		person.glance(stage.to_global(focus))
		var volume := clampf(energized*(1. if row.claim else .667)+lean,.0,1.)
		var sign_held: Node3D = row.board
		var show := sign_held!=null and not front_camera and not (lead and chanting) and (person.position.z<3.86 or a.wave==3)
		if run.state=="ending" and person.position.z>a.hero.z+1.54:
			show = false
		if handoff or row.info.get("prop","")!="":
			person.pose(gait,false,dt)
		else:
			person.picket(stage.ticks,dt,gait,volume,show,proximity)
		if sign_held!=null:
			sign_held.visible = show
			if not show:
				continue
			var hand := stage.to_local(person.palm())
			sign_held.rotation.z = lean*1.1+.178
			sign_held.rotation.y = wrapf(person.rotation.y+PI,-PI,PI)*.596
			sign_held.rotation.x = -.112-.108*lean
			sign_held.position = hand+sign_held.basis*Vector3.BACK*.05


func signal_event(cue: Dictionary) -> void:
	if cue.kind in ["stamp","key","mic","passed","win"]:
		for row in entries:
			if row.id==cue.id or cue.kind in ["passed","win"]:
				row.spring = .986
	if cue.kind=="voice" and votes.has(cue.id):
		votes[cue.id].person.silent_reaction(2.2,"anger" if votes[cue.id].claim else "curious")

