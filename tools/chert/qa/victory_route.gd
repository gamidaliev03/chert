extends SceneTree

class RouteGame extends "res://core/main.gd":
	var save_for_qa := false
	func _save() -> void:
		if save_for_qa:
			super()

var game
var story
var venues
var rep
var checks := 0
var failed := 0
var chosen := {}
var roster := []
var last_meal := 0

func _initialize() -> void:
	call_deferred("run")

func note(ok:bool,line:String) -> bool:
	checks+=1
	if not ok:
		failed+=1
		push_error(line)
	return ok

func click(words:String) -> bool:
	for b in game.hud.choices:
		if words in b.text:
			b.pressed.emit()
			return true
	return note(false,"No button '"+words+"' in "+game.panel+" at "+str(story.absolute_minute))

func visit(id:String, site:Vector3, stream:=true) -> bool:
	if game.mode!="play":game._close()
	game.player.position=site+Vector3.UP*.08
	game.player.stop()
	if stream:
		print("arrive ",id," ",int(story.absolute_minute))
		for i in 5:await process_frame
		story.region.regions.follow(site,true)
		venues.anchors.follow(site)
	await process_frame
	await process_frame
	await physics_frame
	game._refresh_context()
	if not note(game.context==id,"Expected "+id+" at "+str(site)+", got "+game.context):return false
	game._act()
	return true

func feed() -> void:
	# Between regional legs this fixture uses the same food, water, clothes and shower buttons as at home.
	if game.mode!="play":game._close()
	story._household();click("душ");click("зубы");click("Переодеться");click("Налить воды")
	story._household();click("Поесть")
	last_meal=int(story.absolute_minute)

func advance(to:int) -> void:
	if to<=int(story.absolute_minute):return
	var at:=int(story.absolute_minute)
	while at<to:
		at=mini(at+15,to)
		story.absolute_minute=at
		story._step_clock()
		venues.advance()
		if at-last_meal>600:
			feed()
			await process_frame
			await process_frame

func pick() -> void:
	for town:String in rep.locations:
		var best := {}
		var best_score:=INF
		for id:String in venues.records:
			var record:Dictionary=venues.records[id]
			if record.settlement_id!=town or int(record.entry_rub)<=0 or not id.begins_with("leisure_"): continue
			var opening:=510
			while opening<1440*8 and not venues.schedule.is_open(id,opening):opening+=15
			var score:float=float(opening)+(.2 if not venues.sessions.plans.has(id) else 0)
			if score<best_score:
				best={"id":id,"town":town,"start":opening}
				best_score=score
		chosen[town]=best.id
		roster.append(best)
	roster.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return a.start<b.start)

func issue(entry:Dictionary) -> void:
	var id:String=entry.id
	await advance(maxi(int(story.absolute_minute),entry.start))
	var door:Dictionary=venues.anchors.entry(id)
	if not await visit(id,door.point):return
	if not click("Пообещать помочь"):return
	if not await visit(id,door.point,false):return
	if not click("вход в долг"):return
	if not venues.sessions.plans.has(id):
		await create_timer(.9).timeout
	else:
		if not await visit(id,door.inside,false):return
	if not note(venues.own_venues[id].has("tab") and venues.own_venues[id].pending=="" and venues.own_venues[id].promise.result=="open","valid promise and ticket: "+id):return
	if venues.sessions.state.session.get("id")==id:venues.sessions.leave()
	if game.mode!="play":game._close()
	print("issued ",entry.town," ",id," minute ",int(story.absolute_minute))

func refusal(town:String) -> bool:
	var id:String=chosen[town]
	var now:=int(story.absolute_minute)
	while not venues.schedule.is_open(id,now) and now<int(story.absolute_minute)+1440*35:now+=15
	await advance(now)
	var door:Dictionary=venues.anchors.entry(id)
	if not await visit(id,door.point):return false
	if not click("вход в долг"):return false
	return note(rep.site_status(town,id)=="red","refusal recorded "+town)

func site_action(id:String,choice:String) -> bool:
	if not await visit(id,story.region.point(id)):return false
	return click(choice)

func run() -> void:
	game=RouteGame.new()
	root.add_child(game)
	await process_frame
	game._begin(true)
	story=game.friday
	story.room=""
	story.campaign.progress.intro="passed"
	story.intro_shown=true
	story.started=true
	story._continue_week()
	venues=story.region.venues
	rep=story.campaign.reputation
	pick()
	checks+=1
	for entry:Dictionary in roster:await issue(entry)
	await advance(int(story.absolute_minute)+3000)
	for town:String in chosen:
		var cr:Dictionary=rep._criteria(town)
		print("before refusal ",town," acts ",cr.acts.size()," circles ",cr.circles.size())
		await refusal(town)
	print("qualified ",rep.data.qualified.keys()," qualified count ",rep.count())
	note(rep.count()==19 and not rep.won() and rep.map().filter(func(row:Dictionary):return row.status=="red").size()==19,"19 map marks, Kunis award still locked")
	# Exercise the exact elapsed-active-time gate without occupying a machine for 50 hours.
	story.region.mayor.advance(50.0*3600.0,true)
	var plants: Array = story.region.mayor.FACTORY_GATES.keys()
	for gate: String in plants:
		await site_action(gate, "Отойти")
	await site_action("kunis_hall","Принять сделку")
	for gate: String in plants:
		await site_action(gate, "Отойти")
	note(story.region.mayor.state.handed_over.size()==plants.size(),"all agreements checked")
	var final_id:String=chosen.bereg
	var lot:Dictionary=venues.anchors.entry(final_id)
	var open_at:=int(story.absolute_minute)
	while not venues.schedule.is_open(final_id,open_at) or not venues.schedule.is_open(final_id,open_at+90):open_at+=15
	await advance(open_at)
	feed()
	await process_frame
	await process_frame
	await visit("kunis_hall",story.region.point("kunis_hall"))
	game._close()
	game.player.heading=0.0
	save_checkpoint("hall-19")
	if await visit("kunis_hall",story.region.point("kunis_hall"),false):
		click("Сдать бумаги")
	note(story.region.mayor.state.betrayed and rep.count()==19,"mayor exposed; last live refusal still required")
	game._close()
	await visit(final_id,lot.point)
	game._close()
	game.player.heading=lot.yaw
	save_checkpoint("desk-19")
	await refusal("bereg")
	note(rep.count()==20 and rep.won() and rep.map().all(func(row:Dictionary):return row.status=="red") and rep.win_scene().site==final_id,"all map pins red after real refusal at "+final_id)
	game._close()
	story.absolute_minute+=1.1
	story._step_clock()
	note(game.panel=="reputation_final","earned final award")
	save_checkpoint("first-title-20")
	click("Остаться")
	note(rep.count()==20 and story.campaign.progress.reputation_seen and game.mode=="play","persisted free play")
	save_checkpoint("free-play-20")
	var final_position:Vector3=game.player.position
	venues=null
	story=null
	game.sound.ambience(false)
	game.queue_free()
	await process_frame
	await create_timer(.25).timeout
	game=RouteGame.new()
	root.add_child(game)
	await process_frame
	game._resume()
	note(game.player.position.distance_to(final_position)<1.0,"restored position from native save")
	story=game.friday
	rep=story.campaign.reputation
	note(rep.count()==20 and story.campaign.progress.reputation_seen and game.mode=="play","cold campaign restoration")
	var restored_menu:bool=game.friday.region!=null
	note(rep.win_scene().evaded_capture,"award records evasion at the instant of the last refusal")
	game._phone();click("Итог кампании")
	note(restored_menu and game.panel=="reputation_final","review after reload")
	print("FINAL ROUTE ", final_id," porch=",lot.point," hall=",story.region.point("kunis_hall")," outcome=",rep.win_scene())
	for town:String in chosen:
		var cr:Dictionary=rep._criteria(town)
		if not rep.data.qualified.has(town):print("unqualified ",town," acts ",cr.acts.size()," circles ",cr.circles.size()," refused ",not cr.refusal.is_empty())
	print("END QA checks ",checks," failures ",failed)
	game.sound.ambience(false);game.queue_free()
	await process_frame
	await create_timer(.5).timeout
	quit(failed)


func save_checkpoint(id:String) -> void:
	game.save_for_qa=true
	game._save()
	game.save_for_qa=false
	var f:=FileAccess.open(ProjectSettings.globalize_path("res://../"+id+".json"),FileAccess.WRITE)
	f.store_string(JSON.stringify(game.saved))
	f.close()
