extends SceneTree
## Hit the production charts, including holds, vocal rests and mirror encores.
const Show:=preload("res://core/nightlife/rhythm.gd")
const Vinyl:=preload("res://core/nightlife/vinyl.gd")
const Film:=preload("res://core/nightlife/cinema.gd")
const Band:=preload("res://core/nightlife/band.gd")
const Book:=Show.Book
var checks:=0
var errors:=0
var songs:=0
var cuts:=0
var sets:=0
var sounds:=0
var label:=""


func _initialize() -> void:
	_audio()
	_transport()
	_charts()
	_choices()
	_decks()
	_movies()
	print("Nightlife stages: %d sounds, %d numbers, %d mixes, %d films, %d checks, %d errors"%[sounds,songs,sets,cuts,checks,errors])
	quit(int(errors>0))


func _verify(ok:bool,description:String) -> void:
	checks+=1
	if ok:
		return
	if errors<25:
		printerr(label," ",description)
	errors+=1


func _transport() -> void:
	for hz:int in [14,30,60,90]:
		for lag:float in [.0,.12,.23,.31]:
			var band:=Band.new()
			var delta:=1./hz
			var track:=.0
			label="count-in %d Hz, %.2f s"%[hz,lag]
			for frame in 4*hz:
				var now:=delta*(frame+1)
				var audible:=maxf(.0,now-lag+.009*sin(frame*.31))
				var step:=band._pace(delta,track,audible,track<1.844)
				_verify(step>.0 and step<=1.291*delta,"score time skipped or went backwards")
				track+=step
				if now>=2.0:
					_verify(absf(track-audible)<.064,"arrows out of sync")
			band.free()
	# A cold browser may start the first song well after its first
	# rendered frame. The lag belongs to the intro, never to the player.
	for lag:float in [.72,1.17]:
		for hz:int in [9,30,60]:
			var cold:=Band.new()
			var clock:=.0
			for frame in 5*hz:
				var now:=(frame+1.)/hz
				var sample:=maxf(.0,now-lag+.011*sin(frame*.47))
				var dt:=cold._pace(1./hz,clock,sample,clock<1.818)
				_verify(dt>.0 and dt<=1.29/hz,"startup went backwards")
				clock+=dt
				if clock>=1.86:
					_verify(absf(clock-sample)<.081,"slow browser ahead of count-in")
			cold.free()
	var fallback:=Band.new()
	var time:=.0
	for i in 60:
		time+=fallback._pace(1./30.,time,.0,true)
	_verify(time>1.75 and time<=2.001,"stalled muted clock")
	_verify(fallback._pace(.025,time,INF,false)==.025,"invalid mix clock")
	fallback.free()


func _audio() -> void:
	var band:=Band.new()
	for id:String in Band.CUES.keys()+Band.LOOPS.keys():
		label=id
		var loop:=id in Band.LOOPS
		var stream:=band._sound(id)
		_verify(is_instance_valid(stream),"missing sound")
		if stream:
			var duration:=stream.get_length()
			_verify(duration>.045 and stream.loop==loop,"duration or loop")
			if loop:
				var beats:=duration*float(Band.LOOPS[id])/60.
				_verify(absf(beats-32.)<.019,"drifting music loop")
			sounds+=1
	band.retire()
	band.free()


func _sounds(book:Book) -> void:
	for item:Dictionary in book.pending:
		if item.type=="cue":
			_verify(item.key in Band.CUES and item.pitch>.0,"unknown effect "+str(item.key))
		elif item.type=="music":
			_verify(item.key in Band.LOOPS and item.bpm>0,"unknown theme "+str(item.key))
	book.pending.clear()


func _charts() -> void:
	var places:={"club":["","leisure_brod_polnoch","leisure_brod_elochka","leisure_bereg_shag","leisure_yar_sapog","leisure_kamyshi_trska"],
		"cabaret":["","kunis_night_seryy_barkhat","leisure_bereg_vecher"],
		"karaoke":Show.Karaoke.SONGS.keys()+["","leisure_brod_shalman","leisure_olkhovka_pesnya"]}
	for id:String in places:
		for venue:String in places[id]:
			for variant in 3:
				var book:=Book.new({"seed":1342,"kind":id,"venue":venue,"balance":411})
				var r:=Show.new(book,id)
				r.variant=variant
				r.open()
				label="%s %s %d"%[id,venue,variant]
				var normal:=r.chart.duplicate(true)
				if id=="karaoke" and venue in Show.Karaoke.SONGS and variant==0:
					var canonical:Dictionary=Show.Karaoke.SONGS[venue]
					_verify(r.heading==canonical.title and normal.size()==canonical.steps.size(),"wrong venue chart")
					for j in normal.size():
						_verify(normal[j].lane==canonical["keys"][j],"local melody changed")
						_verify(normal[j].t==canonical.steps[j],"local timing changed")
				for repeat in 2:
					r.command("accept")
					_verify(r.chart[0].lane==(3-int(normal[0].lane) if repeat else int(normal[0].lane)),"mirror encore")
					_perform(r,1./28. if repeat else 1./54.)
					_verify(r.phase=="result" and r.score==100 and r.note_good==r.total,"guided performance "+str(r.report()))
					_verify(r.missed_notes==0 and r.perfect==r.total,"dropped notes")
					if id=="karaoke":
						_verify(book.performance.accuracy==100 and book.performance.total==r.total,"karaoke summary")
					_verify(book.rounds==repeat+1 and book.balance==411,"duplicate award")
					_sounds(book)
					songs+=1


func _perform(r:Show,dt:float) -> void:
	for i in 1850:
		if r.phase!="play":break
		for cue:Dictionary in r.chart:
			if cue.t<=r.playing and not cue.friend and int(cue.result)==0:
				r.command(Show.LANES[cue.lane])
		var hold:={}
		if r.held_lane>=0:
			hold[r.held_key]=true
		r.advance(dt,Vector2.ZERO,hold)


func _choices() -> void:
	label="hold"
	var book:=Book.new({"kind":"karaoke","venue":"kunis_night_kamni"})
	for paused in [false,true]:
		var r:=Show.new(book,"karaoke")
		r.open()
		r.command("accept")
		for i in 1800:
			if r.held_lane>=0 or r.phase!="play":break
			for cue:Dictionary in r.chart:
				if cue.t<=r.playing and int(cue.result)==0:
					r.command(Show.LANES[cue.lane])
			if r.held_lane==-1:
				r.advance(1./45.,Vector2.ZERO,{})
		_verify(r.held_lane>=0,"no long note")
		if paused:r.rejoin()
		r.advance(.128,Vector2.ZERO,{})
		_verify(int(paused)==int(r.held_lane>=0),"pause lost a hold or premature release counted")
		if paused:
			_perform(r,1./30.)
			_verify(r.status=="won","rejoined hold")
	book=Book.new({"kind":"karaoke","venue":"kunis_night_posledniy"})
	var final_song:=Show.new(book,"karaoke")
	final_song.open()
	var initial:=final_song.total
	final_song.command("secondary")
	_verify(final_song.total==initial-3,"last verse not reassigned")
	final_song.command("accept")
	_perform(final_song,1./30.)
	_verify(book.performance.gift=="friend","friend verse")
	book=Book.new({"kind":"karaoke","venue":"kunis_night_na_vynos"})
	var card:=Show.new(book,"karaoke")
	card.open()
	card.command("accept")
	_perform(card,1./30.)
	card.command("secondary")
	_verify(book.performance.gift=="postcard" and book.receipt("karaoke").line.contains("Открытка"),"recording lost")
	var idle:=Show.new(Book.new({}),"club")
	idle.open()
	idle.start()
	for i in 900:
		if idle.phase!="play":break
		idle.advance(1./22.,Vector2.ZERO,{})
	_verify(idle.missed_notes==idle.total and idle.status=="lost","empty show")


func _decks() -> void:
	for venue:String in ["leisure_bereg_sad_vinil","leisure_yar_smola","leisure_vyselki_yashik"]:
		for variant in 3:
			label=venue+" "+str(variant)
			var book:=Book.new({"kind":"listening","venue":venue,"seed":1234+variant})
			var r:=Vinyl.new(book,"vinyl")
			r.variant=variant
			r.open()
			r.start()
			if variant==0 and venue=="leisure_yar_smola":
				_verify(r.slot==3,"missing forest groove")
			if variant==0 and venue=="leisure_vyselki_yashik":
				_verify(r.slot==4,"missing aerial")
			var scratch:=false
			for i in 1500:
				if r.phase!="play":break
				var move:=Vector2.ZERO
				if r.mode=="seek":
					var at:Vector2=Vinyl.CENTERS[r.side]+Vector2.DOWN*float(Vinyl.RADII[r.target])
					r.point(at,false,false)
					r.point(at,false,true)
					_verify(r.cursor==r.target,"record hit test")
					r.command("accept")
				elif r.mode=="mix":
					if not scratch:
						var center:Vector2=Vinyl.CENTERS[r.side]
						r.point(center+Vector2.RIGHT*.143,false,false)
						r.point(center+Vector2.DOWN*.143,true,false)
						r.point(center+Vector2.DOWN*.143,false,true)
						_verify(r._slip<-.4 and not r._touching,"scratch did not brake platter")
						scratch=true
					if absf(r.phase_error)<.118:
						r.command("accept")
					else:
						move.x=-signf(r.phase_error)
				r.advance(1./30.,move,{})
			_verify(r.phase=="result" and r.matched==3 and r.status=="won","transition")
			_verify(r._seen.size()==3 and book.last.details.track==r.heading,"music summary")
			_sounds(book)
			sets+=1


func _movies() -> void:
	for venue:String in ["leisure_brod_ekran","leisure_krutoy_log_oskol","leisure_torfyanoe_vagon"]:
		for n in 9:
			label=venue+" "+str(n)
			var book:=Book.new({"kind":"cinema","venue":venue,"seed":8+n})
			var r:=Film.new(book,"cinema")
			r.variant=n%3
			r.open()
			r.start()
			var tests:=n<6
			var slide:=false
			var jumped:=false
			var froze:=false
			var dt:=1./(60. if n<3 else 23.)
			for i in 2460:
				if r.phase!="play":break
				if tests and r.crossed<r.total:
					var obstacle:=r.obstacles[r.crossed]
					var lead:=(r.road(obstacle)-r.x)/r.pace
					if (lead<.41 and lead>.283 or r.stopped) and (not r.frame or r.stopped):
						if obstacle.kind==Film.BAGS:r.command("accept")
						if obstacle.kind==Film.BANNER:r.command("secondary")
					if absf(lead)<.101 and obstacle.kind==Film.EASY:
						r.command("third")
				r.advance(dt,Vector2.ZERO,{})
				slide=slide or r.crouch>.284
				jumped=jumped or r.y>.241
				froze=froze or r.stopped
				if r.y<-.0001 or r.crouch>1.01:
					_verify(false,"invalid ground pose")
					break
			_verify(r.phase=="result" and r.crossed==r.total,"movie did not end")
			if tests:
				_verify(r.status=="won" and jumped,"jump sequence")
				_verify(r.variant==0 or slide,"missing crouch")
				_verify(not r.frame or froze,"projector never stopped")
				_verify(r.tickets>=r.total-2,"missing tickets")
			else:
				_verify(r.status=="lost" and r.misses>=2,"unattended run")
			_verify(book.last.details.credits and book.last.details.title==r.heading,"credits")
			_sounds(book)
			cuts+=1

