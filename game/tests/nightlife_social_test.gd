extends SceneTree
## Pause-free deterministic traces with and without a renderer. Individual
## hesitations and glances must never consume the deck or scoring generator.
const Episode:=preload("res://core/nightlife/nightlife.gd")
const Show:=Episode.Show
const Revue:=preload("res://core/nightlife/revue.gd")
const Club:=preload("res://core/nightlife/barroom.gd")
const Meal:=preload("res://core/nightlife/diner.gd")
const Steam:=preload("res://core/nightlife/refuge.gd")
const STEP:=1./30.
var errors:=0
var checks:=0
var guests:=0
var cues:=0
var smiles:=0
var shifts:=0


func _initialize() -> void:
	call_deferred("_run")


func _check(value:bool,reason:String) -> void:
	checks+=1
	if value:return
	if errors<20:printerr(reason)
	errors+=1


func _visit(id:String,seed_number:int) -> Episode.Book:
	return Episode.Book.new({"kind":id,"seed":seed_number,"visits":3,
		"companion":"Ника","companion_id":"crew2","rapport":3,"host":"Алла",
		"host_model":"lida","host_id":"resident178","host_age":42,
		"friends":[{"name":"Ника","id":"crew2","age":34,"model":"olya"},
			{"name":"Майя","id":"crew1","age":31,"model":"lida"},
			{"name":"Ася","id":"crew3","age":38,"model":"rita"}]})


func _run() -> void:
	for tag:String in ["club","cabaret","karaoke"]:
		_perform(tag,193,false,false)
		_perform(tag,193,true,true)
		await process_frame
	for tag:String in ["bar","dinner","canteen","wine","lounge","sauna"]:
		_tables(tag,491)
		await process_frame
	print("Nightlife responses: %d people, %d calls, %d reactions, %d movements, %d checks, %d errors"%[guests,cues,smiles,shifts,checks,errors])
	quit(int(errors>0))


func _perform(id:String,seed_number:int,budget:bool,quiet:bool) -> void:
	var b:=_visit(id,seed_number)
	var r:=Show.new(b,id)
	var control:=Show.new(_visit(id,seed_number),id)
	r.open()
	control.open()
	var room:=Revue.new()
	root.add_child(room)
	room.build(r,budget,quiet)
	r.start()
	control.start()
	var echo:=0.
	var timing:=[]
	var call:=-1
	var changes:=0
	for j in 249:
		for cue:Dictionary in r.chart:
			if cue.result!=0 or cue.t>r.playing or cue.friend:continue
			var key:String=Show.LANES[cue.lane]
			r.command(key)
			control.command(key)
			cues+=1
		var hold:={}
		if r.held_lane>=0:hold[r.held_key]=true
		r.advance(STEP,Vector2.ZERO,hold)
		control.advance(STEP,Vector2.ZERO,hold)
		var prev:=room.hero.reactions
		var friend:=room.lead.reactions
		room.update(r,STEP)
		if prev!=room.hero.reactions:
			call=j
			changes+=1
		if friend!=room.lead.reactions and call>=0:
			timing.append(j-call)
		echo=maxf(echo,room.lead.echo)
		_check(b.rng.state==control.book.rng.state,id+" art disturbed the chart generator")
		_check(r.note_good==control.note_good and r.score==control.score,id+" animation changed scoring")
	_check(changes>=4 and timing.size()>=3 and echo>.76,id+" partner missed the player")
	for latency:int in timing:
		_check(latency>=2 and latency<=11,id+" no distinct reaction time")
	var forms:={}
	for actor in room.trio:
		guests+=1
		smiles+=actor.reactions
		shifts+=actor.phrase_changes
		forms[actor.phrase]=true
		_check(actor.reactions>0 and actor.phrase_changes>0,id+" unresponsive participant")
	_check(forms.size()>1,id+" all in perfect lockstep")
	room.free()


func _tables(id:String,seed_number:int) -> void:
	var pair:Array=Episode.GAMES[Episode.Book.Listings.zone(id)]
	var b:=_visit(id,seed_number)
	var r:Episode.Turn=pair[0].new(b,id)
	var room:Episode.Room=pair[1].new()
	r.open()
	root.add_child(room)
	room.build(r,false,false)
	r.start()
	var actors:Array=room.audience if room is Club else room.guests
	var stamps:={}
	var looking:={}
	for frame in 127:
		if frame==38:
			if room is Club:
				r.command("third")
			elif room is Meal:
				r.command("secondary")
			elif room is Steam:
				r.command("accept")
		r.advance(STEP,Vector2.ZERO,{})
		var state:=b.rng.state
		room.update(r,STEP)
		_check(state==b.rng.state,id+" gazes modified a game outcome")
		for actor in actors:
			if actor._watch_weight>.3 and actor._watch_head.length()>.04:
				looking[actor]=true
			if actor.reactions>0 and actor not in stamps:
				stamps[actor]=frame
	_check(looking.size()==actors.size(),id+" audience never watched the action")
	_check(stamps.size()==actors.size(),id+" audience did not respond to a new event")
	for actor in actors:
		guests+=1
		smiles+=actor.reactions
	_check(actors[0].get_meta("resident_id","")=="crew2",id+" companion lost")
	if room.emcee:
		_check(room.emcee.get_meta("resident_model","")=="lida",id+" host changed")
	room.free()

