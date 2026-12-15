extends Node3D
## A ring of live actors covers only the nearest pavement. Each mark
## remembers who turned, stepped aside or waved to Tyoma on this attempt.
const Race:=preload("race.gd")
const A:=preload("atelier.gd")
const Road:=A.Road
const Walk:=preload("ribbons.gd")
const Actor:=preload("res://characters/street_skin.gd")
const Wardrobe:=preload("res://characters/wardrobe.gd")
const MODELS:=["tenant","retired","student","neighbour","courier","gardener","foreman","student","tenant","courier","gardener","neighbour"]
const COATS:=["#3487cc","#d77647","#f17973","#4e997d","#d19535","#c75781","#5977a7","#f5ac35","#ab767a","#ce553c","#409f92","#65943f"]
const AGES:=[47,63,19,39,23,45,54,21,33,27,51,36]
const FRIENDS:=["olya","sanya","lekha"]
const REACT:=["wave","point","flinch","shrug","wave","flinch"]
var friends:Array[Actor]=[]
var citizens:Array[Actor]=[]
var marks:Array[Dictionary]=[]
var seen:=0
var reactions:=0
var cheers:=0
var _road:Road
var _first:=0
var _time:=.0
var _signals:=0
var _reduced:=false
var _slots:=PackedInt32Array()


func build(stock:A,budget:bool,quiet:bool) -> void:
	name="Pavement"
	_road=stock.road
	_reduced=quiet
	for i in FRIENDS.size():
		var person:=_make(FRIENDS[i],i,true)
		person.name="Friend_%d"%i
		friends.append(person)
	var pool:=8 if budget else 12
	_slots.resize(pool)
	_slots.fill(-1)
	for i in pool:
		var person:=_make(MODELS[i],i,false)
		person.name="PasserBy_%d"%i
		citizens.append(person)
	for side:int in [-1,1]:
		for s in [-18.5,-7.3,6.4,18.72,1161.,1164.,1176.]:
			_mark(stock,s+side*.638,side,1.219)
	var step:=0
	var s:=31.
	while s<1151.:
		var side:=-1 if step%2==0 else 1
		_mark(stock,s,side,1.118)
		if step%3==2 or s>973.:
			_mark(stock,s+1.631,side,1.436)
		if step%4!=0:
			_mark(stock,s+3.2,-side,1.256)
		s+=9.6+3.871*absf(sin(step*3.729))
		step+=1
	marks.sort_custom(func(a,b):return a.s<b.s)


func _make(id:String,index:int,named:bool) -> Actor:
	var actor:=Actor.new()
	actor.collision_layer=0
	actor.collision_mask=0
	add_child(actor)
	actor.setup(id)
	if named:
		actor.batch_street_rig()
	else:
		var key:="chase.witness.%d"%index
		var look:=Wardrobe.look({"id":key,"name":"","age":AGES[index]})
		look.coat=Color(COATS[index])
		actor.proportions(look.height,look.width,look.build)
		actor.personality(key,AGES[index])
		actor.batch_street_rig(look)
		if index in [2,8]:
			actor.hold("phone")
			actor.set_meta("street_action","photo")
	if actor._body:
		actor._body.lod_bias=.51 if named else .321
	actor.set_person_solid(false)
	actor.hide()
	return actor


func _mark(stock:A,base:float,side:int,dist:float) -> void:
	for trial in 11:
		var s:=base+.391*trial
		var x:=(dist+_road.width(s))*side
		if not _room(s,x,side) or not stock.clear_for_actor(s,x):
			continue
		var can_move:=stock.clear_for_actor(s,x+side*.612)
		var run:=can_move and stock.clear_for_actor(s+1.2,x) and stock.clear_for_actor(s-.83,x)
		marks.append({"s":s,"x":x,"side":side,"room":can_move,"walk":run,
			"noticed":false,"touched":false,"offset":.0})
		return


func _room(s:float,x:float,side:int) -> bool:
	if absf(s-858.)<6.3 or absf(s-395.)<1.913:
		return false
	for cp:float in Road.CHECKS:
		if absf(s-cp)<1.37:
			return false
	for friend:float in Road.FRIENDS:
		if absf(s-friend)<1.618:
			return false
	for mark in marks:
		if mark.side==side and absf(mark.s-s)<1.457 and absf(mark.x-x)<.966:
			return false
	for span in [[-19.,-8.],[48.,55.],[154.,162.],[263.,277.],[319.,327.],[801.,808.],[902.,913.]]:
		if s>span[0] and s<span[1] and dist_inside(s,x)<.832:
			return false
	return true


func dist_inside(s:float,x:float) -> float:
	return absf(x)-_road.width(s)


func reset() -> void:
	_slots.fill(-1)
	_first=0
	_time=.0
	_signals=0
	seen=0
	cheers=0
	reactions=0
	for mark in marks:
		mark.noticed=false
		mark.touched=false
		mark.offset=.0


func advance(race:Race,dt:float,behind:bool) -> void:
	var car:=race.hero
	_time+=dt
	var back:=51. if behind else 11.6
	var ahead:=28. if behind else 73.
	while _first>0 and marks[_first-1].s>=car.s-back:
		_first-=1
	while _first<marks.size() and marks[_first].s<car.s-back:
		_first+=1
	var aim:=_road.pos(car.s+car.speed*.044,car.x,1.221)
	var total:=citizens.size()
	for i in total:
		var actor:=citizens[i]
		var id:=_first+posmod(i-_first,total)
		if id>=marks.size() or marks[id].s>car.s+ahead:
			actor.hide()
			_slots[i]=-1
			continue
		var site:Dictionary=marks[id]
		var gap:float=site.s-car.s
		var fresh:=_slots[i]!=id
		if fresh:
			_slots[i]=id
			actor.show()
			if not site.noticed:
				seen+=1
				site.noticed=true
		var direction:float=site.side
		var same_side:bool=car.x*direction>.0
		var startled:=same_side and absf(car.x-site.x)<5.26 and car.speed>7.
		var watch:=gap<24. and gap>-9.
		var attention:=race.current_horn>.3 and absf(gap)<34.
		if not site.touched and (gap<11.8 or attention):
			site.touched=true
			reactions+=1
			actor.gesture("flinch" if startled else "wave" if attention else REACT[id%6])
			if id%3==0:
				actor.speaking(.683,"kind" if attention else "curious")
		var offset:=.581 if startled and watch and gap<11. and site.room else .0
		var prev:float=site.offset
		site.offset=move_toward(site.offset,offset,dt*(1.813 if offset>.0 else .592))
		var wander:float=.0 if not site.walk else .593*sin(_time*.98+id*.97)
		var s:float=site.s+wander
		var speed:float=absf(site.offset-prev)/maxf(.001,dt)
		if not watch and site.walk:
			speed=maxf(speed,absf(.651*cos(_time*.98+id*.97)))
		actor.position=_road.pos(s,site.x+direction*site.offset,Walk.WALK+.015)
		var angle:=-_road.heading(s)+direction*PI*.5
		if site.walk and not watch:
			angle=-_road.heading(s)+(PI if cos(_time*.98+id*.97)<.0 else .0)
		if watch:
			var d:=aim-actor.position
			angle=atan2(-d.x,-d.z)
		actor.rotation.y=angle if fresh else rotate_toward(actor.rotation.y,angle,dt*5.235)
		var d2:=actor.position.distance_squared_to(aim)
		if actor._body:
			actor._body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if d2<396. else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if fresh:
			actor.pose(speed,false,.211)
		else:
			actor.walk_at(speed,d2,dt)
	for i in friends.size():
		var actor:=friends[i]
		var s:float=Road.FRIENDS[i]
		if absf(s-car.s)>85.:
			actor.hide()
			continue
		var side:=_road.side_at(i,car.s,car.x)
		var called:bool=(race.mask&(1<<i))!=0
		var p:=_road.pos(s,side*(_road.width(s)+1.086),Walk.WALK+.016)
		var fresh:=not actor.visible
		var trigger:bool=called and (_signals&(1<<i))==0
		if trigger:
			_signals|=1<<i
			cheers+=1
			actor.gesture("wave")
			actor.speaking(.869,"kind")
		elif absf(s-car.s)<46. and actor._gesture_left<=.0:
			actor.gesture("wave" if called else "point")
		actor.show()
		var d:=aim-p
		if called and not _reduced:
			p.y+=.175*absf(sin(_time*6.38))
		actor.position=p
		var angle:=atan2(-d.x,-d.z)
		actor.rotation.y=angle if fresh else rotate_toward(actor.rotation.y,angle,dt*5.568)
		actor.set_meta("look_at_point",to_global(aim))
		actor.walk_at(.0,d.length_squared(),dt)

