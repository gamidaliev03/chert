extends SceneTree

# Exercise production entry, shifts, equipment, score and witness memory without writing a user save.
class TestGame extends "res://core/main.gd":
	func _save() -> void:
		pass

const Gear := preload("res://world/leisure_equipment.gd")
var game
var venue
var sessions
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, meaning: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(meaning)

func run() -> void:
	game=TestGame.new()
	root.add_child(game)
	await process_frame
	game._begin(true)
	game.friday.room=""
	game.friday.campaign.progress.intro="passed"
	game.friday.intro_shown=true
	game.friday._continue_week()
	venue=game.friday.region.venues
	sessions=venue.sessions
	var ledger = venue.schedule.ledger
	ledger.transfer("jobs","hero",20000,"qa_funding")
	var counts := {}
	var all_places:Array=JSON.parse_string(FileAccess.get_file_as_string("res://world/data/author_leisure_places.json")).places
	var separately_managed := ["nightclub", "casino", "slots", "adult_cabaret"]
	var expected := 0
	for record: Dictionary in all_places:
		if record.kind in separately_managed:
			continue
		expected += 1
		check(sessions.plans.has(record.id), "authored play at " + str(record.id))
	check(sessions.plans.size() == expected, "Every other address has a physical activity plan")
	for id:String in sessions.plans:
		var plan:Dictionary=sessions.plans[id]
		var mode:String=plan.mechanic
		counts[mode]=int(counts.get(mode,0))+1
		var where:Dictionary=venue.anchors.entry(id)
		var day:int=0
		while day<56 and not venue.schedule.is_open(id,day*1440+int(venue.records[id].schedule.opens_minute)+5):
			day+=1
		check(day<56,"calendar "+id)
		var minute:int=day*1440+int(venue.records[id].schedule.opens_minute)+5
		game.friday.absolute_minute=minute
		game.player.position=where.point
		var before:int=ledger.balance("hero")
		var cost:int=venue.records[id].entry_rub
		var ticket:String=venue.schedule.buy(id,"entry",cost,minute)
		check(ticket!="" and ledger.balance("hero")==before-cost,"entry cost "+id)
		if ticket=="": continue
		var visit:Dictionary=venue.own_venues.get_or_add(id,{"completed":0})
		visit.pending=ticket
		game.friday.absolute_minute+=2
		venue._collect(id,ticket)
		check(not venue.schedule.data.orders[ticket].taken,"outside cannot redeem "+id)
		game.player.position=where.inside
		venue.panel(id)
		check(game.panel=="venue_activity" and venue.schedule.data.orders[ticket].taken and sessions.rig_id==id,"inside admission "+id)
		if sessions.rig_id!=id: continue
		if mode=="scope":
			check(sessions.rig.signals.size()==3 and sessions.rig.signals[0].get_child_count()>0,"staged signals "+id)
		if mode=="cinema":
			sessions._reel("chronicle")
		else:
			game._close()
		if mode=="cinema":
			go(0);sessions.act()
			game.friday.absolute_minute=float(sessions.state.session.start)+4
			sessions.update();sessions.act()
			check(sessions.state.gallery.get("1",{}).get("frame",-1)==1,"father screenshot in phone")
			game._close()
			go(2);sessions.act();sessions._send(1)
		elif mode in ["scope","observe"]:
			var answer:=int(plan.get("answer",0))
			game.friday.absolute_minute+=.2+3.8*answer
			go(answer if mode=="observe" else 0);sessions.act()
		elif mode in ["table", "craft"]:
			if mode == "craft":
				go((int(plan.answers[0]) + 1) % 3)
				sessions.act()
				check(int(sessions.state.session.step) == 0, "Wrong tool does not advance " + id)
			for slot in plan.answers:
				game.friday.absolute_minute += 1
				go(int(slot)); sessions.act()
		elif mode == "bath":
			go(2); sessions.act()
			check(not sessions.state.session.is_empty(), "Bench alone does not end a bath " + id)
			for slot in [0, 1, 2]:
				game.friday.absolute_minute += 1
				go(slot); sessions.act()
		elif mode == "lift":
			go(2); sessions.act()
			check(int(sessions.state.session.get("weight", -1)) == 2, "Chooses a real work station " + id)
			go(0); sessions.act()
			check(int(sessions.state.session.step) == 0, "Nearby station does not count for the chosen weight " + id)
			for step in range(3):
				var angle := PI - asin(sessions._lift_target(step, 2) * 2.0 - 1.0) + step * TAU
				game.friday.absolute_minute = float(sessions.state.session.start) + angle / 1.38
				go(2); sessions.act()
		else:
			for step in 3:
				game.friday.absolute_minute+=1
				go(step if mode=="course" else step%2)
				sessions.act()
		check(game.panel=="venue_result" and sessions.state.session.is_empty(),"completed "+id)
		check(sessions.state.records.get(id,{}).get("plays",0)==1,"saved score "+id)
		if mode in ["scope","observe","course","cinema","table","craft","bath","lift"]:
			check(sessions.state.records[id].last_score > 0, "positive result "+id)
		var staff:String=venue.schedule.data.orders[ticket].staff
		var history:Array=game.dinner.state.region_memories.get(staff,[])
		var last_event:Dictionary=game.dinner.state.region_events.back()
		check(last_event.kind=="leisure_result" and last_event.place==id and history.any(func(m:Dictionary): return m.event==last_event.id),"shift witness "+id)
		game._close()
	print("Venue gameplay ",counts," checks=",checks," failed=",failures)
	game.sound.ambience(false)
	game.queue_free()
	await process_frame
	# The audio mixer releases stopped Ogg voices on its own thread.
	await create_timer(.4).timeout
	quit(failures)

func go(slot:int) -> void:
	game.player.position=sessions.rig.to_global(Gear.PLACES[slot])
