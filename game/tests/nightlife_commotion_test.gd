extends SceneTree
## Host accounting and physical outcomes at a deliberately coarse 30 Hz.
const Show:=preload("res://core/nightlife/commotion.gd")
const Ledger:=preload("res://core/nightlife/book.gd")
const Event:=preload("res://core/nightlife/aftermath.gd")
const Step:=1./30.
var failed:=0
var sessions:=0
var items_saved:=0


func _initialize() -> void:
	for activity:String in Ledger.Listings.POSTERS:
		var profile:Array=Event.ROSTER[activity]
		for attempt in 6:
			_run(activity,profile,attempt)
	var defaults:=Ledger.new({"kind":"bar","companion":"Ника"})
	_require(defaults.witnesses.is_empty(),"invented a witness for a string name")
	var companion:=Ledger.new({"kind":"bar","companion_id":"night_m","friends":[{"id":"night_m"},{"id":"night_a"}]})
	_require(companion.witnesses==["night_m","night_a"],"friends lost on entry")
	print("Nightlife commotion: %d sessions, %d catches, %d failures"%[sessions,items_saved,failed])
	quit(mini(failed,1))


func _require(ok:bool,tag:String) -> void:
	if not ok:
		failed+=1
		printerr(tag)


func _run(id:String,profile:Array,n:int) -> void:
	var entry:={"kind":id,"seed":18301+n,"intoxication":1. if n>3 else .13,
		"host":"Рита","host_id":"host","witnesses":["oak","oak",""],"companion_id":"piper","balance":1213}
	var book:=Ledger.new(entry)
	var r:=Show.new(book,id)
	r.open()
	var tag:="%s scenario %d "%[id,n]
	var deflected:=false
	var jumped:=false
	var rails:=false
	var steps:=0
	if n==0:
		r.separate()
	elif n==1:
		r.command("third")
	while r.phase=="play" and steps<1300:
		if n>=3:
			if r.mode=="pop":
				if r.lane==1 and r.time<.151:r.command("left")
				if r.time>.767 and r.time<.806:r.command("accept")
			elif r.mode=="windup":
				if r.segment==Show.AVOID:
					if r.aim==r.lane:r.command("right" if r.lane==0 else "left")
				elif r.aim!=r.lane:r.command("right" if r.aim>r.lane else "left")
			elif r.mode=="air" and not r.passed:
				if r.launch-r.air<.221 and r.counter<=.0 and r.leap<=.0:r.command("accept")
		r.advance(Step,Vector2.ZERO,{})
		if r.mode=="air":
			if r.reflected:deflected=true
			if r.segment==Show.BOUNCE and r.leap>.347:jumped=true
			if r.segment==Show.BANK and r.arc_hit:rails=true
		steps+=1
	_require(steps<1300,tag+"game did not finish")
	var before:=book.rounds
	r.separate()
	_require(before==book.rounds and before==1,tag+"double settlement")
	var receipt:=book.receipt(id)
	var d:Dictionary=receipt.disturbance
	_require(d.started and d.confetti and d.variant==profile[0],tag+"profile")
	_require(d.host_id=="host" and d.host=="Рита" and d.host_line!="",tag+"host")
	_require(d.witnesses==["oak","piper"],tag+"witnesses")
	_require(receipt.events.size()==2 and receipt.events[0].event=="confetti" and receipt.events[1].event=="disturbance",tag+"journal")
	_require(receipt.money==0 and receipt.balance==1213,tag+"damage charged immediately")
	_require(d.items.size()==d.broken and d.saved+d.broken==4,tag+"dishes lost")
	var cost:=0
	var unique:=[]
	for item:Dictionary in d.items:
		_require(item.id not in unique,tag+"repeated dish")
		unique.append(item.id)
		_require(item.price==profile[2 if item.id.begins_with("plate") else 1],tag+"dish price")
		cost+=item.price
	_require(cost==d.damage,tag+"receipt total")
	if n in [0,1]:
		_require(d.escaped and d.peaceful and d.apologized==(n==1),tag+"peaceful")
		_require(d.exit==("leave" if n==0 else "apology"),tag+"exit")
		_require(d.broken==4 and d.damage==2*(profile[1]+profile[2]),tag+"exit after popping")
	elif n==2:
		_require(not d.won and d.exit=="out" and d.recorded,tag+"idle loss")
	else:
		_require(d.won and d.exit=="won" and d.recorded and r.saves==9,tag+"failed guided play")
		_require(d.saved>0,tag+"tray did not catch a dish")
		_require(d.guard==(d.variant!=Event.TRAY),tag+"wrong responder")
		match d.variant:
			Event.TRAY:_require(r.secondary_score>0,tag+"no catch")
			Event.RETURN:_require(rails and deflected,tag+"no bank shot")
			Event.SHOW:_require(jumped and deflected,tag+"no jump or reflection")
	items_saved+=d.saved
	sessions+=1

