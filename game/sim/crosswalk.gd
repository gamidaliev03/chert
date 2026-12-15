extends RefCounted
## Pedestrians are simulated in road space on the same 120 Hz clock as the
## four wheels. Each slot is a unique encounter, in either direction. The
## target lane and time are fixed when that pedestrian leaves the kerb.
const Course:=preload("res://sim/cart_course.gd")
const START:=5.53
const CUTS:=[
	[[21.,-1,.15],[46.,1,2.6],[83.,1,.33],[114.,-1,-1.3],[153.,-1,.1],[187.,1,2.75],[221.,1,.08],[250.,-1,-2.65],[292.,1,3.24],[325.,-1,-.16],[358.,1,1.83]],
	[[22.,1,.14],[56.,-1,-3.57],[94.,1,2.73],[127.,1,.06],[164.,-1,-1.07],[199.,1,.11],[233.,-1,-2.02],[260.,1,3.85],[293.,1,.39],[317.,-1,-2.7],[352.,1,.47],[389.,1,.42],[415.,-1,-3.6],[454.,-1,.12],[471.,1,1.98]],
	[[19.,-1,-.1],[51.,-1,-1.55],[89.,1,1.75],[119.,-1,-.24],[140.,1,.52],[169.,1,.46],[201.,-1,-.72],[234.,1,2.59],[259.,1,-.03],[297.,1,-.72],[321.,-1,-2.13],[346.,1,.05],[391.,-1,-.24],[428.,1,.15],[466.,1,1.99],[498.,-1,-.14],[532.,-1,-.30],[558.,1,2.51]]
]
const TITLES:=["Без очереди","Локтями вперёд","Гроза тротуара","Князь базара"]
const LIMITS:=[0,1,4,9]
var people:Array[Dictionary]=[]
var bumps:=0
var passes:=0
var fuel:=.0
var rank:=0
var total:=0
var bumped:=0
var whistle:=.0
var surge:=.0
var road:Course
var previous:=-1


static func grade(n:int) -> int:
	return 3 if n>=LIMITS[3] else (2 if n>=LIMITS[2] else (1 if n>=1 else 0))


static func learned(profile:Dictionary) -> int:
	var n:=0
	for key:String in ["0","1","2"]:
		n+=int(profile.get(key,{}).get("market",0))
	return n


func _init(route:Course) -> void:
	road=route
	var i:=0
	for cut:Array in CUTS[road.id]:
		var s:float=cut[0]
		var sign_x:float=cut[1]
		var x:=START*sign_x
		var pos:=road.pos(s,x,.16)
		people.append({"s":s,"x":x,"at":pos,"side":sign_x,"to":float(cut[2]),"state":"wait","rate":.0,"u":.0,
			"age":.0,"called":false,"v":.0,"bow":.0,"lift":.0,"jump":.0,"spin":.0,"roll":.0,"alarm":.0,"sprint":.0,"hit":false,"choice":i%6,"stop":.0})
		i+=1


func learn(n:int) -> void:
	total=clampi(n,0,44)
	rank=grade(total)
	fuel=.0 if rank==0 else 1.


func burst(sim) -> bool:
	if rank==0 or fuel<.996 or sim.v<3. or sim.finished or surge>.0:
		return false
	fuel=.0
	surge=.42+.105*rank
	sim._accelerate(.48+.22*rank,3.63+rank*1.64)
	whistle=.65
	return true


func tick(sim,dt:float) -> void:
	whistle=maxf(.0,whistle-dt)
	surge=maxf(.0,surge-dt)
	if sim.v>5. and rank>0:
		fuel=minf(1.,fuel+dt*(.071+.024*rank+sim.slip*.125))
	for i:int in people.size():
		var p:Dictionary=people[i]
		var gap:float=p.s-sim.s
		if gap>54.:
			break
		if gap< -34. and not p.hit:
			continue
		p.age+=dt
		p.alarm=move_toward(p.alarm,.0,dt*1.15)
		if p.state=="wait":
			var radius:=clampf(sim.v*1.89,26.,46.)
			if gap>radius:
				continue
			p.state="cross"
			p.age=.0
			var reaction:=1.58 if i!=0 else 1.56
			p.rate=clampf(absf(p.x-p.to)/reaction,1.37,3.94)
		var previous_x:float=p.x
		if p.state=="cross":
			p.x=move_toward(p.x,p.to,dt*p.rate)
			if absf(p.x-p.to)<.001:
				p.state="look"
				p.age=.0
		elif p.state=="look":
			if p.age>.96 or gap< -1.7 or (p.alarm>.75 and not p.called):
				p.state="hurry"
				p.age=.0
		elif p.state=="hurry":
			p.x=move_toward(p.x,-START*p.side,dt*4.36)
			if absf(p.x+START*p.side)<.001:
				p.state="end"
		elif p.state=="fly":
			# The parcel, body and shopping scatter on independent arcs.
			p.s+=p.v*dt
			p.x+=p.sprint*dt
			if absf(p.x)>4.77:
				p.x=signf(p.x)*4.77
				p.sprint*=-.45
			p.jump-=16.5*dt
			p.lift+=p.jump*dt
			p.spin+=p.sprint*1.4*dt
			p.roll=lerpf(p.roll,1.09*sin(minf(PI,p.age*3.58)),dt*10.)
			if p.lift<=0. and p.jump<0.:
				p.lift=.0
				p.state="land"
				p.age=.0
		elif p.state=="land":
			p.s+=p.v*dt
			p.v*=exp(-dt*8.)
			p.roll=move_toward(p.roll,.0,dt*2.5)
			p.bow=sin(minf(1.,p.age/.48)*PI)
			if p.age>.52:
				p.state="chase"
				p.age=.0
		elif p.state=="chase":
			if gap< -1.6 and p.age<3.7:
				p.s+=dt*4.65
				p.x=move_toward(p.x,sim.x,dt*1.52)
			else:
				p.state="end"
		if p.state!="fly" and p.state!="land":
			p.u=(p.x-previous_x)/dt
		var edge:=smoothstep(4.95,5.53,absf(p.x))*.146
		p.at=road.pos(p.s,p.x,edge+p.lift+road.rise(p.s,p.x))
		if p.hit or p.state=="end":
			continue
		var dx:float=p.x-sim.x
		if gap>1.1 and gap<8.3 and not p.called:
			p.called=true
			if absf(dx)<1.78:
				p.alarm=1.
				sim._emit("gasp",1.,i)
		if gap>1.08 or gap<-.76:
			continue
		if absf(dx)<.82 and sim.height<.79 and sim.v>2.6:
			_flip(sim,p,dx,i)
		elif absf(dx)<1.27 and gap<.08 and not p.get("near",false):
			p.near=true
			sim._chain(.97)
			passes+=1
			sim._emit("brush",.66,i)


func _flip(sim,p:Dictionary,dx:float,i:int) -> void:
	p.hit=true
	p.age=.0
	p.state="fly"
	p.alarm=1.
	bumps+=1
	previous=i
	bumped|=(1<<i)
	var sign_x:float=signf(dx) if absf(dx)>.14 else p.side
	if absf(p.x)>3. and p.x*sign_x>.0:
		sign_x=-sign_x
	var level:float=clampf(sim.v/18.,.45,1.)
	p.v=sim.v*(.96+.17*level)
	p.sprint=(2.35+level*2.81)*sign_x
	p.jump=3.05+level*3.69
	p.spin=.0
	p.roll=.0
	var soft:=surge>.0
	sim._chain(1.82)
	sim._emit("bump",level,i)
	if not soft:
		sim.v*=1.-.09*level
		sim.u-=sign_x*.64
		sim.compression-=.48*level
		sim.cargo.recoil(Vector3(sign_x*.68,1.04,-.68)*level)
		sim.impact=maxf(sim.impact,.39*level)
	fuel=1.
	rank=grade(total+bumps)

