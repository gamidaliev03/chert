extends RefCounted

# Conversations do not advance the clock, but both sides can still act.
# Compose into the right side of the image, clear of the choice panel.
var key_light: OmniLight3D
var rim_light: OmniLight3D
var actor: Node3D
var active := false
var was_seated := false
var last_view: Transform3D
var last_fov := 63.0
var focus_view: Transform3D
var fov := 44.0
var was_looking := 0.0
var time := 0.0
var cue := 0.0
var duration := 0.0
var shift := 0.0


func _target(game, id:String, speaker:String) -> Node3D:
	var friday = game.friday
	if id=="neighbor" and friday.region!=null:
		var home = friday.region.get("home_resident")
		if is_instance_valid(home) and home.has_method("speaker"):
			return home.speaker(speaker)
	if id=="serial_talk" and friday.region!=null and friday.region.serial!=null:
		return friday.region.serial.cast.cast.get(speaker)
	if id=="credit_lida":
		return game.people.lida
	if id=="jacket":
		return game.people.sanya
	if id.begins_with("talk_"):
		return game.people.get(id.trim_prefix("talk_"))
	if id.begins_with("street_") and game.context.begins_with("resident:") and is_instance_valid(friday.street_people):
		return friday.street_people.actors.get(game.context.trim_prefix("resident:"),{}).get("actor")
	if id=="chief" and friday.room=="office":
		return friday.cast.get("boss")
	if id=="mayor" and friday.region!=null:
		return friday.region.mayor_street.get("mayor_actor")
	if id=="mother" and friday.room=="home":
		return friday.cast.get("valentina")
	if id=="club" and friday.room=="club":
		return friday.cast.get("olya")
	return null


func frame(game,id:String,speaker:String,text:String) -> void:
	var person := _target(game,id,speaker)
	if active and (not is_instance_valid(person) or actor!=person):
		stop(game)
	if not is_instance_valid(person) or not person.is_visible_in_tree() or not person.has_method("pose"):
		return
	var near:Vector3 = game.player.global_position-person.global_position
	near.y=0
	if near.length_squared()>.01 and near.length_squared()<24:
		duration=clampf(text.length()*.044,1.0,4.8)
		cue=.9
		var mood:="curious"
		if id=="chief" or text.contains("отказ"):
			mood="anger"
		elif id=="credit_lida":
			mood="kind" if game.dinner.state.get("credit_result",{}).get("allowed",false) else "anger"
		elif id in ["mother","talk_sanya","jacket"]:
			mood="kind"
		if person.has_method("speaking"):
			person.call("speaking",duration,mood)
		if active:
			return
		was_seated = id in ["talk_timur","neighbor","jacket"] or (id=="talk_sanya" and not game.sanya_at_stop)
		actor=person
		was_looking=actor.rotation.y
		actor.rotation.y=atan2(-near.x,-near.z)
		var at_table := was_seated and id in ["talk_timur","talk_sanya","jacket"]
		if at_table:
			actor.set_meta("chair_heading", was_looking)
			var twist := angle_difference(was_looking, actor.rotation.y)
			actor.rotation.y = was_looking + clampf(twist, -1.23, 1.23)
		if id=="jacket":
			actor.call("hold","jacket")
			actor.call("gesture","give")
		actor.call("pose",0.0,was_seated,0.0)
		last_view=game.camera.global_transform
		last_fov=game.camera.fov
		var height:=1.06 if was_seated else 1.48
		var focus:=actor.global_position+Vector3.UP*height
		var spot:=Vector3.INF
		var best:=.78
		var sidestep:=0.0
		var forward:=near.normalized()
		if at_table:
			forward = -actor.global_basis.z.normalized()
		var distance:=minf(2.55,maxf(1.65,near.length()+.10))
		var angles:=[-.52,.58,-.88,.98,-.27,.27]
		if was_seated:
			angles.append_array([-1.2,1.2,-1.35,1.35])
		for theta:float in angles:
			var side:=forward.rotated(Vector3.UP,theta)
			var candidate: Vector3=game._camera_end(focus,focus+side*distance+Vector3.UP*(.54 if was_seated else .22))
			var score:=candidate.distance_to(focus)-absf(theta)*.18
			if _blocks_view(candidate,focus,game.player.global_position):
				score-=1.6
			if score>best:
				best=score
				spot=candidate
				sidestep=theta
		if not spot.is_finite():
			actor.rotation.y=was_looking
			actor=null
			return
		var gap:=focus.distance_to(spot)
		fov=clampf(rad_to_deg(2.0*atan(.76/gap)),38.0,60.0)
		var right:=spot.direction_to(focus).cross(Vector3.UP).normalized()
		var screen:Vector2=game.get_viewport().get_visible_rect().size
		shift=clampf(554.0/screen.x,.24,.48)
		# Parallel projection offset moves the face toward x=72% of the frame.
		var bias:=gap*tan(deg_to_rad(fov*.5))*screen.aspect()*shift
		var aim:=focus-right*bias-Vector3.UP*.09
		focus_view=Transform3D(Basis.IDENTITY,spot).looking_at(aim)
		active=true
		time=0.0
		if absf(sidestep)>.5:
			actor.rotation.y+=sidestep*.21
		if not game.player.seated and not game.driving:
			game.player.visual.rotation.y=atan2(near.x,near.z)
		# Cut directly to a clear angle. Never interpolate through a wall.
		_light(game,focus,forward,right)
		game.camera.global_transform=focus_view
		game.camera.fov=fov+(.0 if game.hud.reduced else 4.0)


func _light(game,focus: Vector3,forward: Vector3,right:Vector3) -> void:
	if DisplayServer.get_name()=="headless":
		return
	if not is_instance_valid(key_light):
		key_light=OmniLight3D.new()
		rim_light=OmniLight3D.new()
		for light in [key_light,rim_light]:
			game.add_child(light)
			light.omni_range=3.0
			light.light_specular=.40
	key_light.show()
	rim_light.show()
	key_light.light_color=Color("#ffdaa9")
	key_light.light_energy=.81
	key_light.global_position=focus+forward*1.4-right*.67+Vector3.UP*.53
	rim_light.light_color=Color("#ffb962")
	rim_light.light_energy=.97
	rim_light.global_position=focus-forward*.71+right*.70+Vector3.UP*.52


func _blocks_view(start:Vector3,finish:Vector3,point:Vector3) -> bool:
	var path:=Vector2(finish.x-start.x,finish.z-start.z)
	if path.length_squared()<.002:
		return true
	var offset:=Vector2(point.x-start.x,point.z-start.z)
	var t:=clampf(offset.dot(path)/path.length_squared(),0.,1.)
	var h:=lerpf(start.y,finish.y,t)-point.y
	return t<.93 and h<1.94 and h>.18 and offset.distance_squared_to(path*t)<.49*.49


func animate(game,delta:float) -> void:
	if not active:
		return
	if not is_instance_valid(actor) or not actor.is_visible_in_tree():
		stop(game)
		return
	time+=delta
	cue-=delta
	duration-=delta
	if cue<=0 and duration>0:
		actor.call("gesture","give" if duration>1.25 else "receive")
		cue=2.
	if not game.driving and actor.has_method("eye_target") and game.player.visual.has_method("eye_target"):
		actor.set_meta("look_at_point",game.player.visual.call("eye_target"))
		game.player.visual.set_meta("look_at_point",actor.call("eye_target"))
	actor.call("pose",0.0,was_seated,delta)
	if not game.driving:
		game.player.visual.call("pose",0.0,game.player.seated,delta)
	if not game.hud.reduced:
		game.camera.fov=fov+4.0*exp(-time*6.0)


func stop(game) -> void:
	if not active:
		return
	active=false
	if is_instance_valid(key_light):
		key_light.hide()
		rim_light.hide()
	if is_instance_valid(actor):
		if actor.has_meta("look_at_point"):
			actor.remove_meta("look_at_point")
		actor.rotation.y=was_looking
		if actor.has_method("speaking"):
			actor.call("speaking",0.)
	if is_instance_valid(game.player.visual) and game.player.visual.has_meta("look_at_point"):
		game.player.visual.remove_meta("look_at_point")
	actor=null
	game.camera.global_transform=last_view
	game.camera.fov=last_fov

