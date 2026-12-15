extends SceneTree
## The skeletal solver and props share a real 3D tree even in headless CI.
const Revue:=preload("res://core/nightlife/revue.gd")
const Show:=preload("res://core/nightlife/rhythm.gd")
const Rally:=preload("res://core/nightlife/commotion.gd")
const Scene:=preload("res://core/nightlife/floor_show.gd")
const Table:=preload("res://core/nightlife/billiard_room.gd")
const Pool:=Table.Pool
const STEP:=1./30.
var errors:=0
var soles:=0
var grips:=0
var pieces:=0
var writes:=0
var worst_sole:=.0
var worst_grip:=.0
var worst_host:=.0
var worst_paper:=.0
var reactions:=0
var props:=0
var worst_step:=.0
var worst_tool:=.0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok:bool,why:String) -> void:
	if ok:
		return
	if errors<25:printerr(why)
	errors+=1


func _run() -> void:
	for stage:String in ["club","cabaret","karaoke"]:
		_dance(stage)
		await process_frame
	for stage:String in ["club","billiards","dinner"]:
		_incident(stage)
		await process_frame
	_billiards()
	_check(worst_grip<.002,"hand left a prop")
	_check(worst_sole<.002,"sliding above or under the stage")
	_check(worst_host<.005,"host hand left a thrown prop")
	_check(worst_paper<.0002,"confetti missed the floor")
	_check(worst_tool<.002,"hand lost a microphone, slider or prop")
	_check(worst_step<.181,"performer teleported the prop")
	print("Stage marks: %d grips, %.4f mm worst gap, %.2f m/s maximum prop speed"%[props,1000.*worst_tool,worst_step/STEP])
	print("Nightlife contacts: %d feet, %d hands, %d paper, %d imitations, %d pose writes, %d errors"%[soles,grips,pieces,reactions,writes,errors])
	print("Contact maxima in mm: feet %.4f, hands %.4f, host %.4f, confetti %.4f"%[1000.*worst_sole,1000.*worst_grip,1000.*worst_host,1000.*worst_paper])
	quit(int(errors>0))


func _dance(name:String) -> void:
	var book:=Show.Book.new({"kind":name,"seed":11248,"companion":"Ника","companion_id":"cameo","rapport":3})
	var r:=Show.new(book,name)
	r.open()
	var room:=Revue.new()
	root.add_child(room)
	room.build(r,false,false)
	var watch:=.0
	var sway:=.0
	var stamp:=0
	var previous:=room.pass_point
	r.start()
	for j in 246:
		if r.phase!="play":break
		for cue:Dictionary in r.chart:
			if cue.t<=r.playing and not cue.friend and int(cue.result)==0:
				r.command(Show.LANES[cue.lane])
		var hold:={}
		if r.held_lane>=0:hold[r.held_key]=true
		r.advance(STEP,Vector2.ZERO,hold)
		room.update(r,STEP)
		stamp+=1
		_stage_grip(room,r,previous)
		previous=room.pass_point
		for person in room.trio:
			var home:Vector3=person.get_meta("home")
			var low:=INF
			for foot:Node3D in person._feet:
				var y:=room.to_local(foot.global_position).y-.082*person._model.global_basis.y.length()
				low=minf(low,y)
			worst_sole=maxf(worst_sole,absf(low-home.y))
			soles+=1
		watch=maxf(watch,absf(room.lead.gaze))
		sway=maxf(sway,absf(room.hero._chest.rotation.z-room.lead._chest.rotation.z))
	for person in room.trio:
		_check(person.pose_writes==stamp+1,name+" repeated skeletal upload")
		reactions+=person.reactions
		writes+=person.pose_writes
	_check(room.lead.reactions>1 and room.lead.phrase_changes>0,name+" static partner")
	_check(sway>.038 and watch>.071,name+" lockstep bodies")
	_check(room.lead.get_meta("resident_id","")=="cameo",name+" wrong friend")
	_check(room.lead.get_meta("resident_model","")=="olya",name+" friend model changed")
	room.free()


func _palm(room:Revue,person:Revue.Actor,j:int,target:Vector3) -> void:
	var grip:=Vector3((j*2.-1.)*.012,-.291,-.037)
	var point:=room.to_local(person._elbows[j].to_global(grip))
	worst_tool=maxf(worst_tool,target.distance_to(point))
	props+=1


func _stage_grip(room:Revue,r:Show,prior:Vector3) -> void:
	if r.id=="cabaret":
		var target:=room.props[r.variant]
		var tip:=target.position-target.basis.y*(.457 if r.variant==2 else .0)
		if room.pass_hand>=0:
			_palm(room,room.passed_by,room.pass_hand,tip)
		worst_step=maxf(worst_step,tip.distance_to(prior))
	elif r.id=="karaoke":
		for j in 2:
			var person:=room.trio[j]
			var breath:=sin(person._elapsed*2.831+.229*j)
			var pole:=Vector3((j*2.-1.)*.661,1.146+.023*breath,.572)
			_palm(room,person,1-j,pole)
	else:
		for j in 2:
			var y:=1.231+.017*room.lift_bar(r.playing+4.,j)
			_palm(room,room.dj,j,Vector3(-.699+(1.-j*2.)*.246,y,-.964))


func _incident(id:String) -> void:
	var book:=Rally.Book.new({"kind":id,"seed":138,"intoxication":1.,"night_step":2})
	var r:=Rally.new(book,id)
	r.open()
	var room:=Scene.new()
	root.add_child(room)
	room.build(r,false,false)
	var checked_paper:=false
	for k in 238:
		if r.mode=="pop" and k==10:
			r.command("left")
		if r.mode=="windup" and r.lane!=r.aim:
			r.command("left" if r.aim<r.lane else "right")
		elif r.mode=="air" and r.launch-r.air<.21 and not r.passed and r.counter<.01:
			r.command("accept")
		r.advance(STEP,Vector2.ZERO,{})
		room.update(r,STEP)
		for j in 2:
			var side:=j*2.-1.
			var socket:=Vector3(.012*side,-.291,-.037)
			var palm:=room.to_local(room.hero._elbows[j].to_global(socket))
			if room.cone.visible:
				if j==0:continue
				worst_grip=maxf(worst_grip,palm.distance_to(room.cone.position))
			elif room.tray.visible:
				var tray:=room.tray.position+Vector3.RIGHT*.329*side
				worst_grip=maxf(worst_grip,palm.distance_to(tray))
			else:
				var pillow:=room.cushion.position+Vector3(side*.219,.0,.098)
				worst_grip=maxf(worst_grip,palm.distance_to(pillow))
			grips+=1
			if r.mode=="windup":
				var hand:=room.to_local(room.marshal._elbows[j].to_global(socket))
				var handle:=Vector3(r.guard_x-side*.212,1.348,Rally.START)
				worst_host=maxf(worst_host,hand.distance_to(handle))
		if k==184:
			_check(room.speeds.size()>=100,"missing paper")
			for i in room.speeds.size():
				var dots:=room.paper if i<room.paper.instance_count else room.sparks
				var index:=i if dots==room.paper else i-room.paper.instance_count
				_check(room._printed[i]!=0,id+" paper hovering")
				# The rendering dummy accepts writes but has no GPU readback.
				if DisplayServer.get_name()!="headless":
					var p:=dots.get_instance_transform(index).origin
					worst_paper=maxf(worst_paper,absf(p.y-room.contacts[i]))
				pieces+=1
			checked_paper=true
	_check(checked_paper and book.disturbance.broken==4,id+" damaged inventory count")
	for i in r.utensils.size():
		if r.utensils[i].fragile:
			_check(not room.debris[i].visible and room.fragments[i].visible,id+" broken object still intact")
	room.free()


func _billiards() -> void:
	var r:=Pool.new(Pool.Book.new({"kind":"billiards","seed":3}),"billiards")
	var room:=Table.new()
	root.add_child(room)
	r.open()
	room.build(r,false,true)
	r.start()
	room.update(r,STEP)
	for pocket:Vector2 in Pool.Slate.POCKETS:
		var point:=room.to_global(Vector3(pocket.x,Pool.R,pocket.y))
		var at:=room.camera.unproject_position(point)
		var cue:=room.interaction(at)
		_check(cue.distance_to(pocket)<.001,"cue pointer projection")
		_check(root.get_visible_rect().has_point(at),"pocket cropped")
	room.free()

