extends RefCounted
## Table coordinates use the real size of the board. Each return is a pair
## of ballistic arcs joined at the bounce. Horizontal speed is continuous.
const EDGE:=1.48
const TOP:=.797
const HAND:=1.078
const BOUND:=.81
var level:=0
var stake:=false
var quota:=3
var player:=.0
var rival:=.0
var player_speed:=.0
var player_swing:=.0
var rival_swing:=.0
var ball:=Vector3(0.,HAND,EDGE)
var serve:=true
var break_time:=.0
var direction:=-1
var rally:=0
var total:=0
var best:=0
var won:=0
var lost:=0
var flash:=.0
var smash:=.0
var locked:=.0
var powerful:=false
var event:=""
var notice:=""
var rating:=-1
var phase:=.0
var duration:=1.
var start:=.0
var aim:=.0
var seed:=0
var _velocity:=.0
var _bounce_v:=.0
var _before:=.0
var _after:=.0
var _cooldown:=.0
var _rng:=RandomNumberGenerator.new()


func _init(difficulty:int=0,final:bool=false,save:Dictionary={}) -> void:
	level=difficulty
	stake=final
	quota=5 if stake else 3
	won=clampi(int(save.get("won",0)),0,quota)
	lost=clampi(int(save.get("lost",0)),0,quota)
	best=clampi(int(save.get("best",0)),0,100)
	total=clampi(int(save.get("total",0)),0,10000)
	seed=12523+won*547+lost*971+int(stake)*327
	_rng.seed=seed
	_target_rating()


func state() -> Dictionary:
	return {"won":won,"lost":lost,"best":best,"total":total}


func _target_rating() -> void:
	if won>=quota:
		rating=3 if lost<=1 else 2
	elif lost>=quota:
		rating=1 if won>0 else 0


func ready_to_hit() -> bool:
	return direction==1 and not serve and break_time<=.0 and duration-phase<=.25-.026*level


func tap() -> void:
	if rating>=0 or break_time>.0:
		return
	if serve:
		serve=false
		_send(-1,false)
	elif locked<=.0:
		smash=.34-.029*level
		locked=.47
		player_swing=.16


func _send(side:int,fast:bool) -> void:
	direction=side
	start=ball.x
	phase=.0
	powerful=fast
	if side==-1:
		var drift:=clampf(player_speed*.135,-.33,.33)
		var across:=-signf(rival) if absf(rival)>.14 else signf(.02-player)
		aim=clampf(.41*across+drift+_rng.randf_range(-.12,.12),-.74,.74)
		player_swing=.29
		duration=maxf(.72,1.10-.043*rally)-(.183 if fast else .0)
		event="smash" if fast else "wood"
	else:
		var side_bias:=1. if player<-.10 else -1. if player>.10 else (-1. if _rng.randf()<.5 else 1.)
		aim=side_bias*_rng.randf_range(.345,.695)
		if _rng.randf()<.24:
			aim*=.345
		rival_swing=.27
		duration=maxf(.613,1.10-.047*rally-.063*level-.068*int(stake))
		event="wood"
	var bounce:=.714
	_before=duration*bounce
	_after=duration-_before
	var gravity:=maxf(5.4,3.07/(duration*duration))
	_velocity=(TOP-HAND)/_before+gravity*_before*.5
	_bounce_v=(HAND-TOP)/_after+gravity*_after*.5
	if side==1:
		rally+=1


func _point(for_player:bool) -> void:
	if for_player:
		won+=1
	else:
		lost+=1
	notice="Очко Тёме" if for_player else "Очко Лёне"
	event="point" if for_player else "drop"
	best=maxi(best,rally)
	flash=.928
	break_time=1.103
	rally=0
	smash=.0
	locked=.0
	powerful=false
	# The next checkpoint is a fresh service, never a ball in mid-flight.


func _human() -> void:
	var opening:=smash>.0
	var radius:=.278-.034*level+(.18 if opening else .0)
	if absf(player-ball.x)<=radius:
		total+=1
		_send(-1,opening)
		smash=.0
	else:
		_point(false)


func _machine(dt:float) -> void:
	var difficulty:=float(level)+(.91 if stake else .0)
	var delay:=.284-.032*difficulty+(.085 if powerful else .0)
	var speed:=clampf(1.23+.171*difficulty-.109*rally,.43,1.82)
	if phase>=delay:
		rival=move_toward(rival,aim,speed*dt)
	if phase<duration:
		return
	# Long exchanges tire the opponent and always end, even on easy mode.
	var radius:=.194+.039*difficulty-(.082 if powerful else .0)
	if rally>=clampi(4+level+int(stake),2,7) or absf(rival-ball.x)>radius:
		_point(true)
	else:
		_send(1,false)


func step(dt:float,steer:float) -> void:
	event=""
	if rating>=0:
		return
	player_swing=maxf(.0,player_swing-dt)
	rival_swing=maxf(.0,rival_swing-dt)
	smash=maxf(.0,smash-dt)
	locked=maxf(.0,locked-dt)
	flash=maxf(.0,flash-dt)
	player_speed=move_toward(player_speed,steer*2.36,dt*(23.4 if absf(steer)>.18 else 34.2))
	player=clampf(player+player_speed*dt,-BOUND,BOUND)
	if break_time>.0:
		break_time=maxf(.0,break_time-dt)
		ball.z+=direction*dt*2.93
		ball.y=maxf(.04,ball.y-dt*(1.08+2.83*(1.-break_time)))
		rival=move_toward(rival,.0,dt*1.44)
		if break_time<=.0:
			_target_rating()
			serve=true
		return
	if serve:
		ball=Vector3(player,HAND,EDGE)
		return
	var t:=phase
	phase=minf(duration,phase+dt)
	var gravity:=maxf(5.4,3.07/(duration*duration))
	if phase>=_before and t<_before:
		event="bounce"
	var u:=phase/duration
	var lift:=phase-_before
	ball=Vector3(lerpf(start,aim,u),
		TOP+_bounce_v*lift-gravity*.5*lift*lift if lift>.0 else HAND+_velocity*phase-gravity*.5*phase*phase,
		EDGE*(2.*u-1.)*direction)
	if direction<0:
		_machine(dt)
	elif phase>=duration:
		_human()

