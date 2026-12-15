extends "res://characters/street_skin.gd"
## One skin upload after the stance, hand grips, foot contacts and eye line
## are complete. A second actor can still read the current joint transforms.
const Music:=preload("rhythm.gd")
const SWAY:=0
const CLAP:=1
const SNAP:=2
const REACH:=3
const STEP:=4
var on_stage:=false
var phrase:=SWAY
var echo_lane:=-1
var echo:=.0
var wobble:=.0
var gaze:=.0
var twist:=.0
var local_beat:=.0
var lift:=.0
var tap:=.0
var open_arms:=.0
var applaud:=.0
var energy:=.0
var warmth:=.0
var leader:=false
var phrase_changes:=0
var reactions:=0
var _seat:=0
var _handed:=1.
var _last_phase:=""
var _art_time:=.0
var _approach:=.0
var _aim_eye:=.0
var _eye_lead:=.0
var _clock_offset:=.0
var _inertia:=1.
var _max_lean:=1.
var _pickup:=0.
var _new_lane:=-1
var _response_at:=-1.
var _last_hit:=-9.
var _mistakes:=0
var _reaction_age:=8.
var _goodbye:=.0
var _sense:=0
var _at:=.0
var _mood_at:=.0
var _clap_time:=.0
var _batching:=false
var _dirty_pose:=false
var pose_writes:=0
var stage_shadow:MeshInstance3D
var response:=.0
var _observed:=-1
var _due:=-1.
var _sample_at:=-1.
var _social_at:=-1.
var _peer_until:=-1.
var _reply_until:=-1.
var _reply_from:=-1.
var _face_peer:=false
var _agree:=false


func pose_begin(seated:bool,dt:float) -> void:
	_batching=true
	_dirty_pose=false
	if not on_stage:
		pose(.0,seated,dt)
		return
	# The dance itself supplies every joint. Skip the street walking gait.
	_elapsed+=dt
	_talk_left=maxf(.0,_talk_left-dt)
	_mood_left=maxf(.0,_mood_left-dt)
	_gesture_left=maxf(.0,_gesture_left-dt)
	_dirty_pose=true


func pose_end() -> void:
	_batching=false
	if stage_shadow:
		stage_shadow.visible=visible
		if visible:
			stage_shadow.position=Vector3(position.x,stage_shadow.position.y,position.z)
	if visible and _dirty_pose and _skeleton!=null:
		if on_stage:
			_face()
			if _gaze:
				_gaze.position.x=lerpf(_gaze.position.x,-.0063*_eye_lead,.78)
		pose_writes+=1
		super._sync_pose()
	_dirty_pose=false


func _sync_pose() -> void:
	if _batching:
		_dirty_pose=true
	elif _skeleton!=null:
		super._sync_pose()


func _rand() -> float:
	# A separate stream keeps visual improvisation out of all game outcomes.
	_sense=(_sense*48271)%2147483647
	return float(_sense)*.0000000004656612875


func join_show(r:Music,index:int) -> void:
	on_stage=true
	_seat=index
	leader=index==0
	var identity:=str(get_meta("resident_id",_id))
	_sense=1+posmod((identity+"/"+str(index)+"/"+str(r.book.rng.seed)+"/"+str(r.book.visits)).hash(),2147483645)
	_handed=1. if leader or _rand()>.428 else -1.
	_inertia=.842+.39*_rand()
	_max_lean=(.765+.394*_rand())*(1.-.208*_age)
	energy=.539+.374*_rand() if not leader else .793
	_clock_offset=(.037+.287*_rand())*(_handed if index>=3 else 1.) if not leader else .0
	_pickup=.0 if leader else .096+.126*_rand()+.111*float(index>=3)
	phrase=posmod(index*3+int(_rand()*2.),5)
	if leader:phrase=SWAY
	if index==1:phrase=STEP
	_art_time=.349+.317*index+1.043*_rand()
	_mood_at=.327+1.094*_rand()
	_approach=.032 if leader else .461*_rand()


func _choose(r:Music,partner:Variant) -> void:
	var chance:=_rand()
	var club:=r.id=="club"
	var next:=SWAY
	if leader:
		next=STEP if r.variant==1 else REACH if r.variant==2 else SNAP
	elif chance<.21 and partner!=self and partner.phrase!=CLAP:
		next=partner.phrase
	elif club and _seat>=3 and chance<.38:
		next=CLAP
	elif chance<.54:
		next=STEP
	elif chance<.72:
		next=REACH
	elif chance<.87:
		next=SNAP
	if next==phrase and not leader:
		next=posmod(next+2,5)
		if next==CLAP and (_seat<3 or not club):
			next=SWAY
	if phrase!=next:
		phrase_changes+=1
	phrase=next
	_art_time=_at+(1.28+_rand()*1.953)*_inertia


func _look_around(r:Music,partner:Variant) -> void:
	var friendly:=r.book.company.assistance
	var front:=_seat<=2
	var glance:=.31+.34*_rand()
	if leader:
		_aim_eye=glance*(1. if partner.position.x>position.x else -1.)
	elif front or _rand()<.38:
		_aim_eye=-signf(position.x)*glance
	else:
		_aim_eye=signf(partner.position.x-position.x)*glance
	_approach=_at+(.389+.61*_rand())*(1.193 if friendly else 1.)
	_mood_at=_approach+.648+_rand()*1.882
	if partner!=self and absf(partner.gaze)>.15 and signf(partner.gaze)!=signf(_aim_eye):
		silent_reaction(.873,"kind" if _rand()>.264 else "curious")


func _pickup_move(r:Music) -> void:
	echo_lane=_new_lane
	_response_at=-1.
	_reaction_age=.0
	reactions+=1
	var cheerful:=r.streak>=3 or r.book.company.assistance
	warmth=1. if cheerful else .681
	if not leader:
		if cheerful and reactions%3==1:
			_aim_eye=-signf(position.x)*.626
			_approach=_at+.627
			silent_reaction(.984,"kind")
		if r.tricks>0 and r.streak%4==0 and _seat>=3:
			_clap_time=_at+1.124
			speaking(.33,"kind")
	elif r.streak>0 and r.streak%4==0:
		silent_reaction(1.1,"kind")


func listen(r:Music,beat:float,dt:float,partner:Variant,quiet:bool) -> void:
	var active:=r.phase=="play"
	var beginning:=_last_phase==""
	if _last_phase!=r.phase:
		_last_phase=r.phase
		_last_hit=-9.
		_mistakes=0
		_response_at=-1.
		if active:
			echo_lane=-1
			_reaction_age=7.
		elif r.phase=="result":
			_goodbye=_at+1.891+_rand()*1.032
			_aim_eye=signf(partner.position.x-position.x)*.557
			_approach=_goodbye
			if r.status=="won" and not leader:
				_clap_time=_goodbye
				silent_reaction(2.37,"kind")
	_at+=dt
	_reaction_age+=dt
	var drift:=.068*sin(_at*1.516+_manner*TAU) if not leader else .0
	var target:=beat-_clock_offset+drift
	if beginning:
		local_beat=target
	else:
		local_beat+=dt*r.bpm/60.*(.7 if quiet else 1.)
		local_beat+=wrapf(target-local_beat,-1.,1.)*minf(.31,dt*3.74)
	if _at>=_art_time:
		_choose(r,partner)
	if _at>=_mood_at and _at>=_approach:
		_look_around(r,partner)
	if _response_at>=.0 and _at>=_response_at:
		_pickup_move(r)
	if active and r.last_lane>=0 and _last_hit!=r.beat_at:
		_last_hit=r.beat_at
		var join:=leader or _seat==1 or _rand()<.327+.072*r.streak+.231*int(r.book.company.assistance)
		if join and _response_at<.0:
			_new_lane=r.last_lane
			_response_at=_at+_pickup+(.0 if leader else _rand()*.042)
			if leader:
				_pickup_move(r)
	if active and _mistakes<r.missed_notes+r.mistakes:
		_mistakes=r.missed_notes+r.mistakes
		if leader:
			wobble=1.
			silent_reaction(.449,"guard")
		elif _seat==1 or _rand()<.14:
			_aim_eye=-signf(position.x)*.563
			_approach=_at+.718
			silent_reaction(.821,"kind" if r.book.company.assistance else "curious")
	if _at>=_approach:
		_aim_eye=.0
	var mix:=clampf(dt*8.1/_inertia,.0,1.)
	_eye_lead=lerpf(_eye_lead,_aim_eye,clampf(dt*24.,.0,1.))
	gaze=lerpf(gaze,_eye_lead,mix)
	twist=lerpf(twist,.293*gaze,mix*.419)
	wobble=move_toward(wobble,.0,dt*2.618)
	warmth=move_toward(warmth,.0,dt*.419)
	var encouragement:=minf(.27,r.streak*.054) if active else .0
	var energy_goal:=(.69 if active else .458)+encouragement+.211*warmth-.216*wobble
	if _at<_goodbye:
		energy_goal+=.199
	energy=lerpf(energy,clampf(energy_goal*_max_lean,.316,1.244),mix*.374)
	var response:=(.41+.172*_inertia)*60./r.bpm
	echo=smoothstep(.0,.09,_reaction_age)*(1.-smoothstep(.116,response+.126,_reaction_age))
	if leader and r.held_lane>=0:
		echo=maxf(echo,.663)
	lift=lerpf(lift,float(phrase==SNAP),mix*.618)
	tap=lerpf(tap,float(phrase==STEP),mix*.574)
	open_arms=lerpf(open_arms,float(phrase==REACH),mix*.618)
	applaud=lerpf(applaud,float(phrase==CLAP or _at<_clap_time),mix)


func handed() -> float:
	return _handed



## Take in a physical event, then look towards its source. Small glances
## use the same neck and eye solver used by people out on the street.
## A viewer may catch a neighbour's eye before turning back to the table.
func attend(point:Vector3,neighbour:Variant,sequence:int,approves:bool,quiet:bool,seed_number:int) -> void:
	if _sense==0:
		_sense=1+posmod((str(seed_number)+"/"+_id+"/"+str(get_index())+"/audience").hash(),2147483645)
		_observed=sequence
		_social_at=_elapsed+.313+_rand()*2.722
	if sequence!=_observed:
		_observed=sequence
		_agree=approves
		_due=_elapsed+.054+.243*_rand()+.11*_age
	if _due>=.0 and _elapsed>=_due:
		_due=-1.
		reactions+=1
		_reply_from=_elapsed
		_reply_until=_elapsed+.37+_rand()*.881
		_peer_until=-1.
		_social_at=_reply_until+.383+_rand()*.943
		_sample_at=_elapsed
		if _rand()<.42:
			speaking(.201+.412*_rand(),"kind" if _agree else "curious")
		else:
			silent_reaction(.652+.533*_rand(),"kind" if _agree else "curious")
	if _elapsed>=_sample_at:
		var next:=.093+_rand()*.079
		_sample_at=_elapsed+next
		if _elapsed>=_social_at and _elapsed>_reply_until:
			_face_peer=_rand()<.532 or neighbour._talk_left>.0
			_peer_until=_elapsed+.327+.545*_rand()
			_social_at=_peer_until+1.326+_rand()*2.704
			if _face_peer and neighbour._talk_left>.0 and _rand()<.577:
				silent_reaction(.554,"kind")
		if _elapsed<_peer_until and not quiet:
			if _face_peer:
				point=neighbour.eye_target()
			elif has_meta("look_at_point"):
				remove_meta("look_at_point")
				return
		if _elapsed>=_peer_until or _face_peer or quiet:
			set_meta("look_at_point",point)
	var active:=_reply_until>_elapsed
	response=smoothstep(.0,.153,minf(_elapsed-_reply_from,_reply_until-_elapsed)) if active else .0
	if active and not quiet:
		var sign_y:=1. if _agree else -1.
		var nod:=sin(13.71*(_reply_until-_elapsed))*.084*response
		_head.rotation.x+=nod
		_head.rotation.z+=sign_y*.083*response

