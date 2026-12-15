extends "res://tests/street_reactions_test.gd"

const Wire := preload("res://sim/street_wire.gd")
const Vice := preload("res://sim/infamy.gd")
const Court := preload("res://sim/court.gd")
const CLUB := "kunis_night_seryy_barkhat"
const BAR := "kunis_night_sedmoy_yaschik"
const FOOD := ["cafe","eatery","restaurant","diner"]
var count:=0


func _run() -> void:
	_unit()
	game=Main.instantiate()
	game.slot=MemorySlot.new()
	root.add_child(game)
	game.get_window().focus_exited.disconnect(game._focus_lost)
	game._begin(true)
	game.set_process(false)
	game.set_physics_process(false)
	story=game.friday
	street=story.street_people
	reactions=street.reactions
	await story._change_room("home",false)
	if game.mode=="modal":
		game._close()
	story.absolute_minute=680.
	story.intro_shown=true
	game.minutes=680.
	game.visit_was_inside=false
	game.traffic.set_physics_process(false)
	floor_body=_block(STAGE+Vector3.DOWN*.1,Vector3(50.,.20,71.))
	await _reset()
	game.camera.global_position=STAGE+Vector3(2.,2.,-4.)
	game.camera.look_at(STAGE+Vector3.UP)
	await _faces()
	await _gate()
	game.sound.ambience(false)
	for audio:AudioStreamPlayer in game.sound.groups.values():
		audio.stop()
	game.queue_free()
	await process_frame
	await process_frame
	if failures==0:
		print("Слухи · двор, свидетель, весь город, знакомство, ворота, касса, залог, оплаченный билет, условный срок. Проверок ",count)
	quit(int(failures>0))


func _ok(ok: bool, reason: String) -> void:
	count+=1
	_check(ok,reason)


func _unit() -> void:
	var shared:={"minute":672,"campaign":{"intro":"passed"}}
	var rep:=Vice.new(shared)
	var news:=Wire.new(shared)
	_ok(not news.public_face() and not news.barred("casino"),"No spoiler")
	rep.book.story.seats={"people":{OWNER:{"minute":668,"kind":"seat"}}}
	_ok(news.has_news() and news.reaction(OWNER,"market",false).get("why")=="minibus","Бывший попутчик помнит помощь")
	_ok(news.reaction(HIDDEN,"market",false).is_empty(),"Другой пассажир не получает память о чужом рейсе")
	rep.book.story.seats.people[OWNER].saw=true
	_ok(news.reaction(OWNER,"market",false).is_empty(),"После скандала уже не до благодарности")
	rep.book.story.erase("seats")
	rep.act("test/noone","grab",OWNER,"Пропал экран",[],0,"yard")
	shared.minute+=340
	_ok(news.reaction(OWNER,"brod",false).is_empty(),"Owner was away")
	_ok(news.reaction(HIDDEN,"brod",false).is_empty(),"No witness no gossip")
	rep.act("test/cart","cart",LISTENER,"Колесо на брюках",[CATCHER],0,"market")
	shared.minute+=2
	_ok(news.reaction(HIDDEN,"market",true).is_empty(),"No instant voices")
	_ok(news.reaction(LISTENER,"brod",true).get("why")=="personal","Direct complainant")
	_ok(news.reaction(CATCHER,"brod_foundry",false).get("why")=="witness","Direct witness knows elsewhere")
	shared.minute+=141
	_ok(news.reaction(HIDDEN,"market",false).get("source")==CATCHER,"Market knows after witness")
	_ok(news.reaction(HIDDEN,"brod",false).is_empty(),"No remote neighbours")
	rep.repair("test/cart")
	_ok(news.reaction(HIDDEN,"market",false).is_empty(),"Settled grievance does not continue")
	shared.serial={"ending":"surprise"}
	_ok(news.public_face() and not news.barred("nightclub"),"Family picnic is a chapter ending")
	shared.serial.ending="skim"
	_ok(news.barred("nightclub"),"Scandal closes clubs")
	shared.serial.ending="surprise"
	rep.book.story.council={"ending":"returned","news":[{"title":"Оля"}]}
	var seen:={}
	for area in Wire.CITY_NAMES:
		for i in 24:
			var id:="brod.%03d"%(i+1)
			var r:=news.reaction(id,area,i%2==0)
			_ok(r.get("why")=="city","Recognised in "+area)
			seen[r.action]=true
	_ok(seen.size()==6,"Six physical responses")
	for kind:String in Wire.NIGHT:
		_ok(news.barred(kind),"No guest list "+kind)
	for kind:String in FOOD:
		_ok(not news.barred(kind),"No starvation "+kind)
	var law:=Court.new(rep)
	law.hit(OWNER,7.2,[],"cherry",Vector3.ZERO,.0)
	var c:=law.sentence(true)
	_ok(int(c.sentence)==0 and news.probation()==1440,"Court clock on fine")
	law.close("Штраф")
	shared.minute+=1440
	_ok(news.probation()==0,"Condition expired")
	law.hit(OWNER,12.8,[],"cherry",Vector3.ZERO,.0)
	law.sentence(true)
	_ok(law.custody(),"Serious injury")
	var term:=law.release({"credit":451})
	shared.minute+=int(term.served)
	_ok(news.probation()==1891,"Early release carries remaining time")
	var loaded: Dictionary=JSON.parse_string(JSON.stringify(shared))
	_ok(Wire.new(loaded).probation()==1891 and Wire.new(loaded).barred("nightclub"),"Terms on reload")
	var record:Dictionary=rep.book.acts["test/cart"]
	while rep.book.acts.size()<Vice.LIMIT:
		rep.book.acts[str(rep.book.acts.size())]=record.duplicate(true)
	var cash:=int(rep.book.currency)
	var debts:=rep.liability()
	_ok(not rep.act("overflow","night","olya","Проводы",[],999),"Full archive refused safely")
	_ok(rep.book.currency==cash and rep.liability()==debts and Vice.valid(rep.book),"No ghost debt or invalid save")
	_ok(rep.crash("mint","lida",0,1)>0 and Vice.valid(rep.book),"An invoice still survives")


func _faces() -> void:
	story.campaign.progress.reputation_seen=true
	var neighbour:=_walker(OWNER,Vector3(0,0,4.21))
	var hidden:=_walker(HIDDEN,Vector3(4.,.0,.0),PI/2.)
	var wall:=_block(STAGE+Vector3(2.,1.,.0),Vector3(.18,2.48,2.4))
	await physics_frame
	reactions._watchers()
	reactions._encounters()
	_ok(reactions.active.get(OWNER,{}).get("report",{}).get("why")=="city","Familiar face "+str(reactions.active.keys()))
	_ok(not reactions.active.has(HIDDEN),"Cannot recognise through a wall")
	_frames(19)
	_ok(neighbour.has_meta("reacting") and not hidden.has_meta("reacting"),"Body moves")
	_ok(is_instance_valid(street._bubble) and not street._bubble.text.is_empty(),"Words follow gesture")
	_frames(200)
	_ok(not reactions.active.has(OWNER),"Bystander moves on")
	story.campaign.progress.reputation_seen=false
	wall.queue_free()
	street.clear_people()
	await physics_frame


func _gate() -> void:
	story.campaign.progress.intro="passed"
	story._continue_week()
	var venue=story.region.venues
	var ledger=venue.schedule.ledger
	var price:=int(venue.records[CLUB].entry_rub)
	var day:=0
	var start:=int(venue.records[CLUB].schedule.opens_minute)+31
	while day<52 and not venue.schedule.is_open(CLUB,start+day*1440):
		day+=1
	var now:=start+day*1440
	story.absolute_minute=now
	story.campaign.advance(now)
	var lot:Dictionary=venue.anchors.entry(CLUB)
	game.player.position=lot.point
	venue.update()
	var ticket:String=venue.schedule.buy(CLUB,"entry",price,now,true,true)
	_ok(not ticket.is_empty() and not ledger.credit.document().is_empty(),"Paid before ban %s · %d ₽"%[ticket,price])
	if ticket.is_empty():
		return
	venue.own_venues[CLUB]={"pending":ticket,"completed":0}
	story.campaign.progress.reputation_seen=true
	story.absolute_minute+=3
	venue.update()
	_ok(venue.anchors._opened[CLUB],"Prior ticket gives access")
	game.player.position=lot.inside
	venue.panel(CLUB)
	_ok(venue.own_venues[CLUB].completed==1 and game.panel=="venue_activity","Already paid exactly once")
	game._close()
	venue.update()
	_ok(venue.anchors._opened[CLUB],"Can always exit")
	game.player.position=lot.point
	venue.update()
	_ok(not venue.anchors._opened[CLUB],"Door closes after exit, same minute")
	venue.panel(CLUB)
	_ok(game.panel=="venue_refusal","Desk still accepts payments")
	var cash:int=ledger.balance("hero")
	var id:String=ledger.credit.document().contract
	venue._old_receipt(CLUB,id,price)
	_ok(game.panel=="venue_blacklist" and ledger.credit.document().is_empty(),"Paid, documents back, still denied")
	_ok(ledger.balance("hero")==cash-price,"Exactly the old balance")
	cash=ledger.balance("hero")
	for choice in [[false,false,""],[true,true,""],[false,false,"sanya"]]:
		var stale:String=venue.schedule.buy(CLUB,"entry",price,now+3,choice[0],choice[1],choice[2])
		_ok(stale=="" and ledger.balance("hero")==cash and ledger.credit.document().is_empty(),"No stale purchase")
	venue._buy(CLUB,price)
	_ok(game.panel=="venue_blacklist" and ledger.balance("hero")==cash,"UI purchase refused")
	game._close()
	_ok(story._closed_club(),"Side entrance at the prologue club")
	story.interact("door_club")
	_ok(game.panel=="venue_blacklist" and story.room=="","No alternate entrance")
	game._close()
	_ok(not story.conflict.prop_refusal().is_empty(),"Props refused")
	story.campaign.progress.reputation_seen=false
	game.infamy.book.story.get_or_add("court",{}).probation_until=game.infamy.now()+77
	_ok(story.conflict.prop_refusal().contains("1 ч 17 мин"),"Exact deadline")
	game.infamy.book.story.court.probation_until=game.infamy.now()
	_ok(story.conflict.prop_refusal()=="","Counter reopens")
	print("Адрес клуба ",lot.point," вход ",lot.door," внутри ",lot.inside," угол ",lot.yaw," минуты ",now)
	await physics_frame
