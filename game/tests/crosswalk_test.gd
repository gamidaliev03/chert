extends SceneTree

const Sim:=preload("res://sim/cart_physics.gd")
const Road:=preload("res://sim/crosswalk.gd")
const Scores:=preload("res://sim/cart_records.gd")
var fails:=0


func check(yes:bool,what:String) -> void:
	if not yes:
		fails+=1
		push_error(what)


func _initialize() -> void:
	var profile:={}
	for i:int in 3:
		var a:=run(i,60)
		var b:=run(i,24)
		check(a.crossing.bumps>0 and a.crossing.bumps==b.crossing.bumps,"Same market at either refresh rate")
		check(a.points==b.points and a.elapsed==b.elapsed,"Deterministic physics")
		Scores.sign(profile,a)
		var old:=Road.learned(profile)
		Scores.sign(profile,b)
		check(Road.learned(profile)==old and Scores.valid(profile),"Profile counts different people, repeated scores never stack")
		print("Street ",i,"   bumps ",a.crossing.bumps,"   misses ",a.crossing.passes,"   total ",old)
	var from_save:=Sim.new()
	var after:Dictionary=JSON.parse_string(JSON.stringify(profile))
	check(Scores.valid(after),"Save format")
	from_save.crossing.learn(Road.learned(after))
	var tier:=from_save.crossing.rank
	check(tier>0 and from_save.crossing.fuel==1.,"Skill restored")
	check(not from_save.crossing.burst(from_save),"No kick when parked")
	from_save.step(.2,.0,1.,.0,false,false)
	var speed:=from_save.v
	check(from_save.crossing.burst(from_save) and from_save.v>speed and from_save.boost>.0,"Faster after active boost")
	check(not from_save.crossing.burst(from_save),"Cannot double spend")
	var evaded:=Sim.new()
	for n in 170:
		evaded.step(1./60.,-1.,1.,.0,false,false)
	check(not evaded.crossing.people[0].hit,"Can miss first shopper by steering")
	print("CROSSWALKS ",fails," failures")
	quit(fails)


func run(id:int,fps:int) -> Sim:
	var sim:=Sim.new(id)
	var seen:={}
	var heights:={}
	for n in fps*55:
		sim.step(1./fps,.0,1.,.0,false,false)
		for ev in sim.events:
			if ev.type=="bump":
				check(not seen.has(ev.index),"Single event per encounter")
				seen[ev.index]=true
			if ev.type=="brush":
				check(not seen.has(ev.index),"No extra close pass")
		sim.events.clear()
		for k:int in seen:
			var person:Dictionary=sim.crossing.people[k]
			heights[k]=maxf(heights.get(k,.0),person.lift)
		if sim.finished:
			break
	for k:int in seen:
		check(heights[k]>.1,"Visible impact arc")
	check(sim.finished and seen.size()==sim.crossing.bumps,"Every impact is accounted for")
	return sim
