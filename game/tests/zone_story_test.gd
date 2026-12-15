extends SceneTree
## All playable endings. Use actual commands and JSON checkpoints, including
## the open wager and the unsigned report. No storage or campaign assets.
const Chapter:=preload("res://core/zone/chapter.gd")
const Plan:=Chapter.Plan
const Games:=Chapter.Games
const CASE:="court/14"
const OPTIONS:={"reason":"traffic","crew":["sanya","lekha","sanya","bank"],"witnesses":["timur","hero"],"minutes":1440}
var scene:Chapter
var failures:=0
var resumes:=0
var dt:=1./60.


func _initialize() -> void:
	_routes()
	_start()
	_deliver()
	_mail()
	_hang()
	_music()
	_tennis(true)
	_check(scene.book.can_bet(),"earned a challenge")
	_restore()
	var checkpoint:=scene.snapshot()
	_risk(true)
	_depart("won")
	var leader:=scene.book.result()
	_check(leader.authority and leader.stars==3 and leader.keepsake!="","winner and a personal memento")
	_check(leader.amends=="sanya" and "sanya" in leader.remembered and leader.allies.size()==5,"apology, witness and five allies")
	scene=Chapter.new(OPTIONS,checkpoint,CASE)
	dt=1./30.
	_risk(false)
	_depart("lost")
	var fallen:=scene.book.result()
	_check(fallen.respect<=0 and fallen.lost_crown and "zone_shayba" not in fallen.allies,"lost authority")
	_start()
	_evidence(true)
	_depart("won")
	var witness:=scene.book.result()
	_check(witness.told==["sanya","lekha","timur"] and witness.credit>850 and witness.respect<0 and witness.snitch,"three names and shorter sentence")
	_check(witness.served+witness.credit==1440 and witness.shifts.is_empty(),"court timing")
	_start()
	_evidence(false)
	_check(scene.book.card.told==["sanya"] and scene.book.card.credit<witness.credit,"one name has a different cost")
	_check(not Chapter.new(OPTIONS,scene.snapshot(),"court/15").book.restored,"a new case is separate")
	_check(not Chapter.new({"reason":"practice"},scene.snapshot(),CASE).book.restored,"practice cannot load a sentence")
	_start()
	_misses()
	if failures==0:
		print("PASS Двор № 12. All endpoints, activities, unsigned statements, three endings and ",resumes," checkpoint reloads.")
	quit(1 if failures else 0)


func _check(ok:bool,label:String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL ",label," [",scene.mode,"/",scene.page,"]" if scene else "")


func _start() -> void:
	scene=Chapter.new(OPTIONS,null,CASE)
	scene.command("enter")
	scene.events.clear()


func _routes() -> void:
	var plan:=Plan.new()
	var targets:Array=[Plan.HOME]+Plan.AT.values()+Plan.STOPS
	for a:Vector2 in targets:
		for b:Vector2 in targets:
			if a==b:
				continue
			var p:=a
			var path:=plan.path(a,b)
			for point in path:
				_check(plan.line(p,point),"walk block at %s → %s"%[p,point])
				p=point
			_check(p.distance_to(b)<.01,"full path reaches "+str(b))


func _restore() -> void:
	var card:=scene.snapshot()
	var raw:Dictionary=JSON.parse_string(JSON.stringify(card))
	var new_scene:=Chapter.new(OPTIONS,raw,CASE)
	_check(new_scene.book.restored,"restore correct file")
	_check(new_scene.book.marks()==scene.book.marks() and int(new_scene.book.card.respect)==int(scene.book.card.respect),"no duplicated work or reputation")
	_check(new_scene.book.card.boats==scene.book.card.boats and new_scene.book.card.told==scene.book.card.told,"recovered names and letters")
	if new_scene.paused:
		new_scene.command("resume")
	resumes+=1
	scene=new_scene


func _go(id:String) -> void:
	_check(scene.mode=="walk","start walking to "+id)
	scene.command("map")
	scene.command("go_"+id)
	for frame in 600:
		if scene.mode!="walk":
			break
		scene.step(dt)
	_check(scene.mode=="talk" and scene.spot==id,"arrived at "+id)
	scene.events.clear()


func _deliver() -> void:
	_go("tray")
	scene.command("start")
	var done:=0
	for frame in 1200:
		if scene.mode!="tray":
			break
		var p:Vector2=Plan.STOPS[scene.action.bowls]
		var axis:=scene.position.direction_to(p) if scene.position.distance_to(p)>.49 else Vector2.ZERO
		scene.step(dt,axis)
		if scene.action.bowls>done:
			done=scene.action.bowls
			_restore()
	_check(scene.action.rating==3 and done==3,"all three lunches delivered safely")
	scene.command("take")
	_restore()
	scene.command("share")
	_restore()
	_check(scene.book.card.bun=="kept","bun saved for musician")


func _mail() -> void:
	_go("post")
	scene.command("seek")
	_restore()
	for id:String in ["boat_2","boat_3","boat_1"]:
		_go(id)
		scene.command("back")
		_restore()
	_go("post")
	scene.command("send")
	_restore()
	_check(scene.book.card.amends=="sanya","letter sent once")


func _hang() -> void:
	_go("pairs")
	scene.command("start")
	for design:int in 4:
		var view:Array=scene.report().activity.view
		var first:=view.find(design)
		var second:=view.rfind(design)
		for i in 35:
			scene.step(.1)
		scene.command("sock_"+str(first))
		scene.command("sock_"+str(second))
		_restore()
	_check(scene.action.rating==3,"memory from a visible pattern")
	scene.command("take")
	_restore()


func _music() -> void:
	_go("beat")
	scene.command("again")
	scene.command("start")
	var restored:=-1
	for frame in 1700:
		if scene.mode!="beat":
			break
		var run:=scene.action
		if run.note_id<Games.NOTES.size() and absf(run.beat-float(Games.NOTES[run.note_id]))<.08:
			scene.command("accept")
		if run.note_id==8 and restored==-1:
			restored=8
			_restore()
		scene.step(dt)
	_check(scene.action.hits==Games.NOTES.size() and scene.action.rating==3,"complete percussion phrase")
	scene.command("take")
	_restore()


func _tennis(win:bool,final:bool=false) -> void:
	if not final:
		_go("table")
		scene.command("start")
	var points:=0
	for frame in 6700:
		if not scene.mode in ["table","crown"]:
			break
		var g:=scene.action.game
		if g.serve or win and g.ready_to_hit() and g.duration-g.phase<.13:
			scene.command("accept")
		var target:=g.aim if g.direction==1 else .0
		var dx:=target-g.player
		var steer:=clampf(dx*4.2,-1.,1.) if win else -1.
		scene.step(dt,Vector2.RIGHT*steer)
		if points!=g.won+g.lost:
			points=g.won+g.lost
			if points==1:
				_restore()
				_check(scene.action.game.won+scene.action.game.lost==points,"resuming at service preserves score")
	_check(scene.mode=="talk" and (scene.action.rating>=2)==win,"tennis outcome %s"%win)
	if not final:
		scene.command("take")


func _risk(win:bool) -> void:
	_go("table")
	scene.command("bet")
	scene.command("risk")
	_restore()
	scene.pause(true)
	_check(scene.menu().size()==2,"a lost wager cannot be abandoned")
	scene.pause(false)
	_tennis(win,true)
	scene.command("back")
	_restore()


func _evidence(all_names:bool) -> void:
	_go("gate")
	scene.command("deal")
	scene.command("everyone" if all_names else "single")
	scene.command("seal")
	var count:=0
	for frame in 620:
		if scene.mode!="stamp":
			break
		scene.step(dt)
		var g:=scene.action
		if absf(g.stamp_x-g.stamp_spot)<.14:
			scene.command("accept")
		if g.hits!=count:
			count=g.hits
			_restore()
	_check(scene.page=="sign" and not scene.book.snitch(),"no statement without signature")
	scene.command("sign")
	_restore()
	_check(scene.book.snitch() and scene.book.released(),"paperwork accepted")


func _depart(outcome:String) -> void:
	_go("gate")
	scene.command("free")
	_restore()
	_check(scene.mode=="result","exit sequence can be resumed")
	scene.command("return")
	_check(scene.events[-1].event=="finish" and scene.events[-1].value==outcome,"release called once with "+outcome)


func _misses() -> void:
	_go("beat")
	scene.command("start")
	for attempt in 2:
		for frame in 145:
			scene.step(.12)
		_check(scene.action.rating==0,"missed beat can be retried")
		scene.command("retry")
	_check(scene.action.level==-1,"easier after two misses")
	for frame in 145:
		scene.step(.12)
	scene.command("take")
	_check(scene.book.done("beat") and int(scene.book.card.respect)==-1,"accept poor work without trapping the player")

