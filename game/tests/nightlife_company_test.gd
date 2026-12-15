extends SceneTree
## Dinner, bathhouse, tea and morning are physical, optional activities.
## No debt, bottle, tab or witness generates a second cash operation.
const Book:=preload("res://core/nightlife/book.gd")
const After:=preload("res://core/nightlife/after.gd")
const Meal:=preload("res://core/nightlife/meal.gd")
const Bar:=preload("res://core/nightlife/bar.gd")
var checks:=0
var errors:=0
var rounds:=0
var label:=""


func _initialize() -> void:
	_people()
	_visits()
	_meals()
	_bar()
	print("Nightlife company: %d games, %d checks, %d errors"%[rounds,checks,errors])
	quit(int(errors>0))


func _check(ok:bool,why:String) -> void:
	checks+=1
	if ok:return
	if errors<25:printerr(label," ",why)
	errors+=1


func _people() -> void:
	label="guest"
	var roster:=[{"id":"bridge","name":"Майя","age":33,"model":"lida","plan":"karaoke"},
		{"id":"fountain","name":"Ника","age":34,"model":"olya","plan":"dinner"},
		{"id":"bridge","name":"Другой человек","age":51,"model":"rita"}]
	var entry:={"kind":"adult_cabaret","seed":43,"companion":"Ника Волкова","companion_id":"fountain",
		"host":"Светлана Рябова","host_id":"house","host_role":"владелица","friends":roster,
		"intoxication":1.8,"treated":true,"rapport":2}
	var book:=Book.new(entry)
	_check(book.host_model=="lida" and book.host=="Светлана","fallback model")
	_check(book.first=="cabaret" and book.intoxication==1.,"input normalization")
	_check(book.company.people.size()==2 and book.company.code=="fountain","lead or repeated resident")
	_check(book.company.people[0].age==34 and book.company.model(0,"")=="olya","roster model")
	_check(book.witnesses==["fountain","bridge"],"witness order")
	_check(roster[1].name=="Ника" and not roster[1].has("rapport"),"modified original roster")
	book.record("cabaret","won",94,"show","Бис",7,{"helped_friend":true})
	var response:=book.receipt("cabaret")
	_check(response.invitation=="dinner" and response.rapport_delta==2 and response.company_line.contains("Ника"),"choice of next stop")
	response.company[0].name="Чужая"
	_check(book.company.people[0].name=="Ника","exposed roster")
	entry.kind="karaoke"
	entry.venue="leisure_bereg_sad_vinil"
	entry.title="Винил и пальмы"
	entry.host_model="mikhail"
	var next:=Book.new(entry)
	_check(next.first=="karaoke","explicit meeting lost to venue name")
	_check(next.host_model=="mikhail" and next.host_key==book.host_key and next.host_tone==book.host_tone,"host appearance")
	_check(next.company.hair(0,Color.BLACK)==book.company.hair(0,Color.WHITE),"wardrobe switch")
	entry.rapport=-4
	entry.treated=false
	entry.tab=350
	next=Book.new(entry)
	next.record("karaoke","lost",12,"song","Мимо",7)
	_check(next.company.invitation=="" and next.company.line.contains("счётом"),"unhappy guest")
	entry.rapport=3
	entry.plan="sleepover"
	next=Book.new(entry)
	next.record("karaoke","won",88,"song","Бис",7)
	_check(next.company.invitation=="dinner","forgot unpaid bill")
	entry.promise=true
	next=Book.new(entry)
	next.record("karaoke","won",88,"song","Бис",7)
	_check(next.company.invitation=="sleepover","promise ignored")
	_check(Book.new({"kind":"bar_challenge","venue":"leisure_bereg_sad_vinil"}).first=="bar","direct bar")
	_check(Book.new({"kind":"nightclub","venue":"leisure_bereg_sad_vinil"}).first=="vinyl","record bar")


func _visits() -> void:
	for id:String in ["sauna","lounge","sleepover"]:
		for i in 6:
			label=id+" "+str(i)
			var guided:=i<4
			var opts:={"kind":id,"seed":1002+i,"companion":"Ася","companion_id":"ticket_coat",
				"balance":1111,"tab":465 if i==0 else 0,"promise":true,"night_step":2,"rapport":3 if i%2 else 0}
			var book:=Book.new(opts)
			var r:=After.new(book,id)
			r.variant=i%3
			r.open()
			r.command("accept")
			var trouble:=i==3
			var tossed:=0
			var rising:=false
			for j in 2800:
				if r.phase!="play":break
				if guided:
					if r.mode=="steam":
						if r.warmth+r.pressure*.22<r.goal-.091:r.command("accept")
						if r.warmth+r.pressure*.22>r.goal+.096:r.command("secondary")
					if r.mode=="aim":
						r.point(Vector2(r.cup(r.target).x,.0),false,false)
						r.command("accept")
						tossed+=1
					if r.mode=="search":
						var index:=-1
						for spot in 5:
							var pick:=int(r.objects[spot])>2 if trouble and not r.confused else int(r.objects[spot])<3
							if pick and not r.found_at[spot]:
								index=spot
								break
						if index>=0:
							var pos:Vector3=After.CUSHIONS[index]
							r.point(Vector2(pos.x,pos.z),false,false)
				r.advance(1./30.,Vector2.ZERO,{})
				rising=rising or r.bagel.y>1.
			_check(r.phase=="result" and book.rounds==1,"did not finish")
			var result:=book.receipt(id)
			_check(result.money==0 and result.balance==1111,"charged company")
			if guided:
				_check(r.status=="won","unreachable objective")
			if id=="sleepover":
				_check(result.invitation=="bus" and result.morning.caught_bus==guided,"bus")
				var claim:="bill" if i==0 else "mixup" if trouble else ""
				_check(result.morning.claim==claim and result.morning.tab==opts.tab,"wrong morning")
			elif id=="lounge" and guided:
				_check(rising and tossed==7 and r.good==7,"bagel flight")
			elif id=="sauna" and guided:
				_check(r.good==3 and result.rapport_delta==2,"steam and fan")
			r.separate()
			_check(book.rounds==1,"outcome paid twice")
			rounds+=1


func _meals() -> void:
	for id:String in ["canteen","dinner","wine"]:
		for n in 9:
			label=id+" "+str(n)
			var venue:String=["kunis_night_na_mizinec","kunis_night_sedmoy_yaschik","kunis_night_teplyy_sklon"][n%3]
			var book:=Book.new({"kind":id,"seed":2831+n,"companion":"Ника","venue":venue if id=="wine" else "inn"+str(n)})
			var r:=Meal.new(book,id)
			r.variant=n%3
			r.open()
			r.start()
			if n%2:r.command("secondary")
			var guided:=n<6
			var dt:float=1./float([30.,60.,23.][n%3])
			var droplets:=false
			for i in 5600:
				if r.phase!="play":break
				if guided:
					if id=="canteen":
						r.point(Vector2(r.fly_to,.0),false,false)
						if r.mode=="sail" and r.duration-r.fall_time<.196:r.command("accept")
					elif id=="dinner" and r.mode=="turn":
						if r.selected==r.want:r.command("accept")
						elif not r._picked:r.command("right" if posmod(r.selected+1,3)==r.want else "left")
					elif id=="wine":
						if r.mode=="serve":r.command("accept" if r.selected==r.order else "left")
						if r.mode=="pour" and r.height+r.flow*.237>=r.goal:r.command("accept")
				r.advance(dt,Vector2.ZERO,{})
				droplets=droplets or not r.drips().is_empty()
			_check(r.phase=="result" and book.rounds==1 and r.total==r.good+r.misses,"incomplete service")
			if guided:
				_check(r.status=="won" and r.good>=r.total-1,"controlled service failed")
			if id=="wine" and guided:
				_check(droplets and book.last.details.bottles.size()==4,"drips or receipts")
			if n%2:
				_check(book.last.details.dill and r.response.to_lower().contains("укроп"),"lost dill gag")
			_check(not book.bar.played and not book.bar.home,"dining opened the ride home")
			rounds+=1


func _bar() -> void:
	var wins:=0
	for n in 15:
		label="bar "+str(n)
		var book:=Book.new({"kind":"bar","seed":128229+n,"intoxication":.812 if n>6 else .0,
			"witnesses":["a","b","c"],"balance":731})
		var r:=Bar.new(book,"bar")
		r.variant=n%3
		r.open()
		r.start()
		var bounced:=false
		for i in 3000:
			if r.phase!="play":break
			if i==23 and n==0:r.command("third")
			if i==31 and n==1:r.command("secondary")
			if n>2 and r.mode=="target" and absf(r.throw_x-r.slot(r.target).x)<.043:
				r.command("accept")
			var steer:=clampf(r.tilt*6.762,-1.,1.) if n>=8 else .0
			r.advance(1./30.,Vector2(steer,.0),{})
			for cup:Dictionary in r.cups:
				bounced=bounced or cup.state=="roll" and cup.v.y>.2
				if cup.p.y<.079 or not cup.p.is_finite():
					_check(false,"cup beneath floor")
					break
		if r.status=="won":wins+=1
		var result:=book.receipt("bar")
		_check(r.phase=="result" and result.rounds==1,"no close")
		_check(result.bar.played and result.bar.home and result.bar.witnesses==["a","b"],"home invitation")
		_check(result.bar.rally==r.rally and result.money==0 and result.balance==731,"score or wallet")
		_check(result.bar.wobble>=.0 and result.bar.wobble<=1. and result.bar.trouble in [0,1,2,3],"out of range")
		if n==0:
			_check(bounced and result.bar.trouble==3 and result.event=="foam","deliberate spill")
		if n==1:
			_check(result.bar.trouble==0 and result.outcome=="played","peaceful exit")
		rounds+=1
	_check(wins>0,"no winning route")

