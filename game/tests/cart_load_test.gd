extends SceneTree

const Ride:=preload("res://sim/cart_physics.gd")
const Course:=preload("res://sim/cart_course.gd")
const Load:=preload("res://sim/cart_load.gd")
var faults:=0
var count:=0

func check(ok:bool,note:String) -> void:
	count+=1
	if not ok:
		faults+=1
		push_error(note)


func _initialize() -> void:
	for stage in 3:
		var guided:=travel(stage,true,60)
		var coast:=travel(stage,false,60)
		check(guided.finished and guided.medal==3,"Gold with steering alone %d"%stage)
		check(guided.hits==0 and guided.cargo.remaining==Load.N,"Clean line with twelve fruit")
		check(guided.coins>=guided.road.coins-3,"All but three tokens in reach")
		check(guided.jumps>=guided.road.ramps.size() and guided.longest>9.,"Ramp takeoff")
		check(coast.elapsed>guided.elapsed and coast.hits>0,"Blind run slower than a clean line")
		check(coast.medal<3 and coast.cargo.remaining<Load.N,"Danger matters")
		print("Hill %d  %.3fs  coins %d/%d   crates %d   fruit %d/12   straight %.2fs, %d/12"%[stage,guided.elapsed,guided.coins,guided.road.coins,guided.hits,guided.cargo.remaining,coast.elapsed,coast.cargo.remaining])
	var baseline:=travel(0,false,30)
	var unlocked:=travel(0,false,120)
	check(baseline.elapsed==unlocked.elapsed and baseline.points==unlocked.points,"Fixed contact step")
	check(baseline.cargo.position==unlocked.cargo.position and baseline.cargo.velocity==unlocked.cargo.velocity,"Fixed load integration")
	var lower:=hop(false)
	var upper:=hop(true)
	check(upper>lower+.10 and lower>.38,"Variable jump")
	var test:=Ride.new(2)
	var saw:={}
	for i in 720:
		test.step(1./60.,sin(float(i)/8.),1.,float(i>550),i%60<45,i%90<16)
		for e in test.events:
			saw[e.type]=true
		test.events.clear()
	check(saw.has("drift") and saw.has("boost") and saw.has("jump") and saw.has("land"),"Slide, boost, jump, landing")
	check(test.v<.05 and test.brake>.99,"Brake on gradient")
	var load_state:=Load.new()
	for i in 180:
		load_state.tick(Ride.TICK,Vector3.DOWN*9.8)
	check(load_state.remaining==12,"Cargo rests in a basket")
	load_state.recoil(Vector3(3.1,3.4,-1.1))
	for i in 118:
		load_state.tick(Ride.TICK,Vector3.DOWN*9.8)
	check(load_state.remaining in range(1,12) and load_state.losses.size()+load_state.remaining==12,"Impulse ejects only exposed produce")
	print("CART PHYSICS  %d checks, %d errors"%[count,faults])
	quit(1 if faults else 0)


func hop(held:bool) -> float:
	var d:=Ride.new(0)
	var top:=.0
	for i in 80:
		d.step(1./60.,.0,1.,.0,false,i==2 or (held and i>2))
		top=maxf(top,d.height)
	return top


func travel(id:int,directed:bool,fps:int) -> Ride:
	var ride:=Ride.new(id)
	var previous:=.0
	var steer:=.0
	var valid:=true
	var lost:=0
	for i in (fps*82):
		# Digital keys sampled 10 times per second. Never write the
		# controller's position, velocity, basket, coin, or finish state.
		if directed and i%6==0:
			var aim:=ride.road.route(ride.s+ride.v*.31)
			var side:=clampf((aim-ride.x)*.58-ride.u*.128+.027*ride.road.curvature(ride.s)*ride.v*ride.v,-1.,1.)
			steer=signf(side) if absf(side)>.23 else .0
		ride.step(1./fps,steer,1.,.0,false,false)
		valid=valid and ride.s>=previous and absf(ride.x)<=ride.road.span and ride.y>=ride.road.elevation(ride.s,ride.x)-.04 and ride.transform().is_finite()
		previous=ride.s
		for event:Dictionary in ride.events:
			if event.type=="loss":
				lost+=1
		ride.events.clear()
		if ride.finished:
			break
	check(valid and ride.finished,"Trajectory valid %d, %d"%[id,fps])
	check(lost+ride.cargo.remaining==Load.N,"Each loss has one event")
	return ride
