extends SceneTree

# All nine events take place in the real streamed city. The harness positions
# the entrant at the start, then uses only keys until the results panel opens.
class Trial extends "res://core/main.gd":
	func _save() -> void:
		pass

const Race := preload("res://sim/street_race.gd")
const Tape:=preload("res://core/time_trial.gd")
const Archive:=preload("res://core/portable.gd")
const CONTROLS := ["move_forward","move_back","jump","run","crouch","look_goal"]
const DT := 1./60.
var faults := 0
var game
var hero
var session
var spent := 0


func _initialize() -> void:
	main.call_deferred()


func check(ok:bool,description:String) -> void:
	if not ok:
		push_error(description)
		faults+=1


func main() -> void:
	game = Trial.new()
	root.add_child(game)
	game._begin(true)
	game.set_process(false)
	game.set_physics_process(false)
	game.friday.room=""
	game.friday.started=true
	game.visit_was_inside=false
	game.weather.ground=0
	game.world.call("set_hour",10.)
	hero=game.player
	session=game.street_games
	var jobs:int=game.friday.campaign.ledger.balance("jobs")
	var start:int=game.friday.campaign.ledger.balance("hero")
	for i:int in [6,7,8,0,1,2,3,4,5]:
		await ride(i)
	var bank=game.friday.campaign.ledger
	check(bank.balance("jobs")+spent==jobs and bank.balance("hero")==start+spent,"Each prize is a real transfer")
	check(Archive._race_records(game.dinner.state),"All nine records pass archive and replay validation")
	for probe:int in [0,8,5]:
		await ride(probe,true)
	var tapes:Dictionary=game.dinner.state.race_tapes
	check(tapes.size()==9,"One tape per event")
	var damaged:Dictionary=tapes["0"].duplicate(true)
	damaged.splits[2]=-.1
	check(Tape.decode(damaged,Race.new(0)).is_empty(),"Invalid split safely rejected")
	damaged=tapes["8"].duplicate(true)
	damaged.data="A".repeat(58)
	check(Tape.decode(damaged,Race.new(8)).is_empty(),"Partial frame safely rejected")
	check(bank.balance("hero")==start+spent,"Do not pay twice for gold")
	penalties()
	game.queue_free()
	await process_frame
	await process_frame
	print("Проверено уличных трасс — %d, призы %d, ошибок %d"%[Race.OFFERS.size(),spent,faults])
	quit(faults)


func release() -> void:
	for id:String in CONTROLS:
		Input.action_release(id)


func ride(id:int,replay:=false) -> void:
	release()
	var trial:=Race.new(id)
	game.scooter.drop(game)
	game.driving=trial.motor
	game.player.visible=not trial.motor
	game.car.position=trial.start if trial.motor else Vector3(8,.04,13)
	game.car.rotation.y=0 if trial.direction>0 else PI
	game.car.reset_motion()
	hero.position=trial.start
	hero.heading=.0 if trial.direction<0 else PI
	hero.stop()
	hero.set_crouched(false)
	game.mode="play"
	game.panel=""
	for i in 9:
		await physics_frame
		if not trial.motor:
			hero.walk(DT)
	session.result={}
	session.stage(id)
	var race:Race=session.run
	var triggered:={}
	var jump_left:=0
	var brake:=false
	var peaks:=[]
	var peak:=.0
	var saw_air:=false
	var missed:=[]
	var ghost_seen:=false
	var ghost_split:=false
	var closest:=999.0
	var before:int=0
	var timeout:=int(trial.gold*60*2.5)+190
	for frame in timeout:
		await physics_frame
		if not session.active() or game.mode!="play":
			break
		var index:=race.index
		var gate:=race.types[index]
		var gap:float=(race.points[index].z-hero.position.z)*race.direction
		if session.current=="go":
			if replay and session.tape!=null and session.tape.on_track:
				if session.tape.elapsed>.2 and trial.start.distance_to(session.tape.at)<12.:
					ghost_seen=true
				if is_finite(session.tape.delta):
					ghost_split=true
			Input.action_press("move_forward")
			if not trial.motor:
				Input.action_press("run")
				if id==3:
					Input.action_press("look_goal")
					game._update_marker()
			if trial.motor:
				var v:float=absf(game.car.speed)
				var need:float=maxf(0,(v*v-7.98*7.98)/(2*14.8))
				brake=gate=="B" and (gap<need+1.15 or (brake and v>7.52))
				if brake:
					Input.action_press("jump")
				else:
					Input.action_release("jump")
			elif gate in ["J","H"] and not triggered.has(index) and gap < (3.24 if trial.wheel else 2.29):
				triggered[index]=true
				jump_left=22
				Input.action_press("jump")
			elif gate=="L" and gap<2.34 and not triggered.has(index):
				triggered[index]=true
				hero.duck()
			if jump_left==15 and trial.wheel and id>6:
				game.scooter.trick()
			if jump_left>0:
				jump_left-=1
				if jump_left==0:
					Input.action_release("jump")
		game._physics_process(DT)
		if race.misses>before:
			missed.append([index,gate,snappedf(hero.position.y,.01),snappedf(game.car.speed*3.6,.1),game.scooter.streak])
			before=race.misses
		if trial.wheel:
			peak=maxf(peak,hero.position.y)
			if not hero.is_on_floor(): saw_air=true
			if saw_air and hero.is_on_floor():
				peaks.append(snappedf(peak,.01))
				peak=.0
				saw_air=false
		closest=minf(closest,absf(race.points.back().z-hero.position.z))
	release()
	var result:Dictionary=session.result
	print("№ %d · %s · %s · промахи %s · высота %s · финиш %s"%[id,Race.OFFERS[id][0],result,missed,peaks,hero.position])
	if replay:
		check(ghost_seen and ghost_split,"Interpolated rival with working split times %d"%id)
	var stored:Dictionary=game.dinner.state.get("race_tapes",{}).get(str(id),{})
	check(not Tape.decode(stored,trial).is_empty(),"Complete recorded race %d"%id)
	check(not game.traffic.event_lane,"Traffic resumes after track %d"%id)
	check(game.panel=="race_result","Finish %d reached %d/%d. Nearest approach %.1f m"%[id,race.index,race.points.size(),closest])
	check(result.get("medal",0)==3,"Gold reachable on track %d"%id)
	check(result.get("money",-1)==(0 if replay else Race.OFFERS[id][8]),"Purse for track %d"%id)
	if not result.is_empty():
		spent+=int(result.money)
	if session.active():
		session.clear()


func penalties() -> void:
	var race:=Race.new(0)
	check(race.step(DT,race.points[0]+Vector3.RIGHT*4.,0,false,0)<0,"A missed gate costs time")
	check(race.penalty==2.0 and race.chain==0,"Miss resets chain")
	race.index=race.points.size()-1
	check(race.step(DT,race.points.back()+Vector3.LEFT*15.,0,false,0)==0 and not race.done,"Do not finish by walking past a side street")
	check(race.step(DT,race.points.back(),0,false,0)>0 and race.medal()==2,"A delayed finish still awards silver")
	var drive:=Race.new(4)
	drive.index=2
	check(drive.step(DT,drive.points[2],0,false,40)<0 and drive.penalty==2.5,"Excess speed at a yellow gate")

