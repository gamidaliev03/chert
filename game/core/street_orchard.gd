extends RefCounted

## One visible piece of fruit goes from the wire basket to the driver's hand
## to the street and potentially back. The caller keeps sole ownership until
## a neighbour takes over its flight, then waits for the release callback.
const Cargo:=preload("res://sim/cart_load.gd")
const Palm:=preload("res://characters/street_reach.gd")
const Reach:=preload("res://core/interaction_reach.gd")
const G:=14.
const ARM:=.325
const END:=.55
var game
var rig
var load:=Cargo.new()
var rack:Array[MeshInstance3D]=[]
var loose:Dictionary={}
var next:=.0
var wrist:=.0
var hand:=-1
var _pace:=.0
var _drop:=.0
var _waiting:=.0
var tossed:=0
var caught:=0
var friends:=0
var target:=""


func _init(owner,cart,goods) -> void:
	game=owner
	rig=cart
	for i:int in Cargo.N:
		var item:=MeshInstance3D.new()
		item.name="Gifts%d"%i
		item.mesh=goods.fruits[Cargo.STYLES[i]]
		item.set_meta("piece",i)
		item.set_meta("weight",Cargo.WEIGHT[Cargo.STYLES[i]])
		item.set_meta("returned_by","")
		item.set_meta("handed",false)
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cart.add_child(item)
		rack.append(item)
		item.transform=Transform3D(Basis(load.orientation[i]),load.position[i])


func close() -> void:
	var street=game.friday.street_people
	if is_instance_valid(street) and street.reactions:
		for id:String in street.reactions.active.keys():
			var evt:Dictionary=street.reactions.active.get(id,{})
			if evt.has("delivery") and evt.delivery.node in rack:
				street.reactions.release(id)
	for item:MeshInstance3D in rack:
		if is_instance_valid(item) and item.get_parent()!=rig:
			item.hide()
			item.queue_free()
	loose.clear()
	rack.clear()
	rig=null
	game=null


func throw_first(_speed:float,_yaw:float) -> bool:
	if wrist>.0 or hand!=-1 or load.remaining<1:
		return false
	var best:=INF
	var shoulder:Vector3=rig.hero._arms[0].global_position
	for i:int in Cargo.N:
		if load.hidden[i]:
			continue
		var score:=shoulder.distance_squared_to(rack[i].global_position)-load.position[i].y*.37
		if score<best:
			best=score
			hand=i
	if hand<0:
		return false
	load.hidden[hand]=1
	load.remaining-=1
	wrist=.0001
	target=""
	game.sound.cue("push",-25.)
	return true


func _arc(from:Vector3,pace:float,angle:float) -> Vector3:
	var ahead:=Vector3.FORWARD.rotated(Vector3.UP,angle)
	var best:=INF
	var launch:=ahead*(6.15+.78*pace)+Vector3.UP*4.32
	var street=game.friday.street_people
	if not is_instance_valid(street):
		return launch
	for id:String in street.actors:
		var actor:CharacterBody3D=street.actors[id].actor
		if not is_instance_valid(actor) or not actor.is_visible_in_tree() or actor._prop_kind=="parcel" or actor._sheltered:
			continue
		var dest:=actor.global_transform*Vector3(-.19,1.16,-.416)
		var gap:=dest-from
		var meters:=gap.length()
		if meters<.9 or meters>8.5 or absf(gap.y)>1.47:
			continue
		var facing:=ahead.dot(gap.normalized())
		if facing<.77:
			continue
		var rated:=meters*.38+(1.-facing)*12.+(2.7 if actor.global_basis.z.dot(gap.normalized())<.05 else .0)
		if rated>=best or not Reach.clear(game.player.get_world_3d(),game.player.position,actor.global_position):
			continue
		var t:=clampf(meters/(8.7+pace*.51),.31,1.1)
		var lead:=actor.velocity.limit_length(2.3)*maxf(.0,t-.37)
		launch=(gap+lead)/t+Vector3.UP*G*t*.5
		target=id
		best=rated
	return launch


func _arm(dt:float,speed:float,yaw:float) -> void:
	if wrist<=.0:
		return
	wrist+=dt
	var hero=rig.hero
	var aim:Vector3=rig.to_global(Vector3(-.37,1.16,.35))
	var attached:=hand>=0
	var phase:=smoothstep(.095,.208,wrist)
	if attached:
		var a:Vector3=rig.to_global(load.position[hand]+Vector3.UP*.066)
		var b:Vector3=rig.to_global(Vector3(-.45,1.48,.82))
		aim=a.lerp(b,phase)
		aim=aim.lerp(rig.to_global(Vector3(-.24,1.50,.06)),smoothstep(.211,ARM,wrist))
	var blend:=smoothstep(.0,.093,wrist)*(1.-smoothstep(ARM,END,wrist))
	Palm._aim(hero._arms[0],hero._elbows[0],Palm.PALM,aim,rig.global_basis*Vector3(-.88,-.4,.22),blend)
	hero._sync_pose()
	if attached:
		var p:Vector3=Palm.palm(hero)+rig.global_basis*Vector3(-.045,.078,-.089)
		rack[hand].global_position=rig.to_global(load.position[hand]).lerp(p,smoothstep(.077,.155,wrist))
		if wrist>=ARM:
			_free_piece(hand,_arc(rack[hand].global_position,speed,yaw))
			tossed+=1
			hand=-1
			game.sound.cue("whip",-20.)
	if wrist>=END:
		wrist=.0


func _free_piece(i:int,v:Vector3) -> void:
	var item:=rack[i]
	item.reparent(game,true)
	item.set_meta("returned_by","")
	item.set_meta("handed",false)
	loose[i]={"velocity":v,"age":.0,"given":false,"next":.0,"ground":false,"from":"","grace":.0}


func _release(item:Node3D,pos:Vector3,v:Vector3) -> void:
	if not is_instance_valid(item) or not is_instance_valid(rig):
		return
	var i:int=item.get_meta("piece")
	if not loose.has(i):
		return
	var l:Dictionary=loose[i]
	l.given=false
	l.age=.0
	l.velocity=v
	l["from"]=str(item.get_meta("returned_by",""))
	l.next=.65
	l.grace=.12
	l.ground=false
	item.global_position=pos
	if not l["from"].is_empty():
		game.sound.cue("whip",-23.)


func _restore(i:int,person:String) -> void:
	var item:=rack[i]
	var first:=.0
	var best:=-INF
	for col:int in 6:
		var dx:=.154 if col%2 else -.154
		var dz:=Cargo.PIVOT+(col/2-1)*.318
		var score:=1.2
		for j:int in Cargo.N:
			if not load.hidden[j]:
				score=minf(score,load.position[j].distance_squared_to(Vector3(dx,1.08,dz)))
		if score>best:
			best=score
			first=float(col)
	item.reparent(rig,true)
	load.position[i]=Vector3(.154 if int(first)%2 else -.154,1.134,Cargo.PIVOT+(floorf(first*.5)-1.)*.318)
	item.position=load.position[i]
	load.velocity[i]=Vector3.DOWN*.57
	load.hidden[i]=0
	load.remaining+=1
	loose.erase(i)
	caught+=1
	game.sound.cue("trinket",-17.)
	game._rumble(.11,.065)
	if is_instance_valid(game.friday.street_people):
		var known:int=game.friday.street_people.fruit_received(person)
		friends+=int(known==2)
		game.dares.contact("catch",person,game.player.position)
		game.scooter._tag("Запомнил тебя!" if known==2 else "Поймал!    +1",1.4)


func _fly(i:int,dt:float) -> void:
	var s:Dictionary=loose[i]
	if s.given:
		return
	var item:=rack[i]
	var at:=item.global_position
	s.age+=dt
	s.grace-=dt
	if s.age>12. or at.distance_squared_to(rig.global_position)>29.*29.:
		loose.erase(i)
		item.hide()
		return
	var v:Vector3=s.velocity
	var street=game.friday.street_people
	if not str(s["from"]).is_empty():
		if s.grace<=.0 and (at.distance_squared_to(rig.to_global(Vector3(.0,1.13,.02)))<.82*.82 or at.distance_squared_to(game.player.global_position+Vector3.UP*1.11)<.58*.58 or item.get_meta("handed",false)):
			_restore(i,s["from"])
			return
	elif s.age>=s.next and is_instance_valid(street):
		s.next=s.age+(.32 if s.ground else .065)
		if street.offer_fruit(item,v,_release,G):
			s.given=true
			return
	if s.ground:
		return
	var r:=load.radius[i]
	var end:Vector3=at+(v-Vector3.UP*(.5*dt*G))*dt
	v.y-=dt*G
	var ray:=PhysicsRayQueryParameters3D.create(at,end+(end-at).normalized()*r,1|4)
	var hit:Dictionary=game.player.get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		var n:Vector3=hit.normal
		var hit_speed:float=-v.dot(n)
		if hit_speed>.0:
			end=hit.position+n*(r+.006)
			var tangent:=v.slide(n)
			v=tangent*.78+n*hit_speed*.4
			if hit_speed>2.1 and _drop<=.0 and rig.global_position.distance_squared_to(at)<99.:
				_drop=.089
				game.sound.cue("push",lerpf(-27.,-17.,smoothstep(1.,10.,hit_speed)))
			if n.y>.64 and hit_speed<.9 and tangent.length_squared()<.34:
				s.ground=true
				v=Vector3.ZERO
	if v.length_squared()>.001:
		var roll:=Vector3(v.z,.0,-v.x)
		if roll.length_squared()>.0001:
			item.global_basis=Basis(roll.normalized(),minf(.59,roll.length()*dt/r))*item.global_basis
	item.global_position=end
	s.velocity=v


func step(dt:float,yaw:float,speed:float,turn:float,ground:bool,grade:int) -> void:
	if dt<=.0 or not is_instance_valid(rig):
		return
	_drop-=dt
	var force:=Vector3(turn*speed*.60,-14.,clampf((speed-_pace)/dt,-15.,15.)*.58)
	var secure:=1.-.137*grade
	force.x=clampf(force.x*secure,-9.8,9.8)
	force.z*=secure
	if not ground:
		force.y=-.92
	_pace=speed
	var pieces:=clampi(ceili(60.*dt-.001),1,4)
	for sub in pieces:
		load.tick(dt/pieces,force)
	for i:int in load.losses:
		_free_piece(i,game.player.velocity+rig.global_basis*load.velocity[i])
	if not load.losses.is_empty():
		game.sound.cue("push",-19.)
		load.losses.clear()
	for i:int in Cargo.N:
		if not load.hidden[i]:
			rack[i].transform=Transform3D(Basis(load.orientation[i]),load.position[i])
	_arm(dt,speed,yaw)
	if not loose.is_empty():
		for i:int in loose.keys():
			_fly(i,dt)

