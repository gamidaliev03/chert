extends SceneTree
## No waypoints are injected into a car. The test driver can see the bend
## ahead, then sends the same discrete steering and pedals as the player.
const Race:=preload("res://core/pursuit/race.gd")
const Road:=Race.Road
var issues:=0
var _turn:=.0
var _sample:=.0


func _initialize() -> void:
	_geometry()
	_steering()
	_attempts()
	_routes()
	if issues==0:
		print("PASS pursuit physics, two banks, six cars and three checkpoints")
	quit(1 if issues else 0)


func _check(ok:bool,label:String) -> void:
	if not ok:
		issues+=1
		printerr("FAIL ",label)


func _geometry() -> void:
	var road:=Road.new()
	for s in range(-23,Road.FINISH+22,7):
		for side:int in [-1,1]:
			var x:float=side*(road.width(s)-1.08)
			var p:=road.map(s,x)
			var projected:=road.project(p,s-1.7)
			_check(absf(projected-s)<.019,"Lane inverse at "+str(s))
			var lift:=road.height(s,x)
			_check(absf(lift-road.height(s+.1,x))<.026,"Continuous ground at "+str(s))
	_check(road.height(521.,9.)-road.height(521.,-9.)>6.,"Bridge clears lower road")


func _steering() -> void:
	var road:=Road.new()
	var car:=Race.Body.new()
	car.place(road,.0,.0)
	for i in 100:
		car.tick(road,1.,.0,false,Race.STEP)
	_check(car.speed>8. and car.speed<12.,"Accelerates gradually")
	var speed:=car.speed
	car.tick(road,.0,.0,false,Race.STEP)
	_check(car.speed<speed and car.speed>speed-.24,"Coasts when gas released")
	for i in 31:
		car.tick(road,1.,1.,true,Race.STEP)
	_check(car.sliding and car.lateral<-.45 and car.omega>.1,"Independent slip and yaw")
	var other:=Race.Body.new("delivery","traffic")
	car.place(road,.0,.0,13.)
	other.place(road,3.27,.0,2.)
	_check(car.contact(other) and car.speed>other.speed,"Oriented contact")
	_check(car.v.y<12.9 and other.v.y>2.1 and car.strike>7.,"Mass and impact impulse")
	_check(not car.contact(other),"Overlap resolved")
	car.place(road,.0,.0,.0)
	for i in 73:
		car.tick(road,-1.,.0,false,Race.STEP)
	_check(car.speed<-.3 and car.s<.0,"Reverse")


func _attempts() -> void:
	var race:=Race.new({"boost":3})
	for run in 2:
		race.advance(.016,1.,.0,false,false,true)
		_check(race.charges==2,"One charge spent")
		race.advance(.016,1.,.0,false,false,true)
		_check(race.charges==2,"Cannot stack boosts")
		for i in 420:
			race.advance(1./30.,.0,.0,false)
			if race.state!="running":
				break
		_check(race.state=="lost" and race.caught_by=="patrol","Patrol catches stationary player")
		race.retry()
		_check(race.charges==3 and race.time==.0,"Retry restores charge and split")
	_check(race.assist,"Driver assistance after two unsuccessful attempts")
	var passive:=Race.new()
	for i in 2000:
		passive.advance(1./30.,1.,.0,false)
		if passive.state!="running":
			break
	_check(passive.state=="lost" and passive.chapter>0,"Full gas without steering cannot clear all sectors")
	if passive.chapter>0:
		var split:=passive.split
		var checkpoint:=passive.chapter
		passive.retry()
		_check(passive.state=="running" and passive.time==split,"Resume at saved split")
		_check(absf(passive.hero.s-Road.CHECKS[checkpoint])<.01 and passive.pressure==.0,"Resume at checkpoint")
	var a:=Race.new()
	var b:=Race.new()
	for i in 120:
		a.advance(1./30.,1.,.0,false)
	for i in 240:
		b.advance(1./60.,1.,.0,false)
	_check(a.hero.p.distance_to(b.hero.p)<.01 and absf(a.time-b.time)<.00001,"Fixed step cadence")


func _routes() -> void:
	var i:=0
	var perfect:=0
	for key:String in Race.Body.Fleet.DRIVERS:
		var branch:=-1. if i%2 else 1.
		var race:=Race.new({"car":key,"hard":i==4,"boost":i%4,"reason":"practice"})
		_turn=.0
		_sample=.0
		var dt:=1./(60. if i%2==0 else 30.)
		for step in 6300:
			if race.time>=_sample:
				_sample+=.111
				_turn=_steer(race,branch)
			var s:=race.hero.s
			var power:=s>43. and s<52. or s>529. and s<541. or s>1099. and s<1106.
			race.advance(dt,1.,_turn,false,race.signal_target()>=0,power)
			if race.state!="running":
				break
		_check(race.state=="won" and race.passed==3,"Finish "+key+" got "+str(race.report()))
		_check(race.route==("bridge" if branch>0. else "quay"),"Route choice "+key)
		_check(race.signals()==3 and race.stars()>=2,"Three horn responses "+key)
		if race.stars()==3:
			perfect+=1
		_check(race.score()>0 and race.time>34.,"Nontrivial finish "+key)
		print("Pursuit %s  %s  %.2f s  %d hits  %d stars"%[key,race.route,race.time,race.hits,race.stars()])
		i+=1
	_check(perfect>=3,"At least half the fleet can earn every star with digital steering")


func _steer(race:Race,branch:float) -> float:
	var car:=race.hero
	var road:=race.road
	var speed:=maxf(1.,car.speed)
	var target:=car.s+clampf(speed*.63+3.,7.,19.)
	var lane:=branch*7.85*(smoothstep(352.,459.,target)-smoothstep(629.,726.,target))
	var d:=road.map(target,lane)-car.p
	var angle:=wrapf(atan2(d.x,d.y)-car.yaw,-PI,PI)
	var lock:=car.lock/(1.+speed*speed*.0064)
	var turn:=atan2(2.*Race.Body.BASE*sin(angle),d.length())/lock*1.2
	return signf(turn) if absf(turn)>.265 else .0

