extends RefCounted
## The saved controller and inventory never move for a cut. Move the rig only.
const Overlay:=preload("res://ui/matinee.gd")
const Text:=preload("res://audio/drama.gd").LINES
const ORIGIN:=preload("res://world/friday_places.gd").PLACES.home.origin
# Line, actor, expression, room tone after, gesture.
const TAKES:=[
	["salad",0,"kind",.12,""],
	["seats",0,"curious",.27,"give"],
	["chat",1,"relief",.21,"give"],
	["asked",0,"guard",.46,"receive"],
	["one",1,"curious",.51,"give"],
	["window",1,"kind",.31,""],
	["shift",0,"kind",.37,"give"]]
var game
var screen:Overlay
var index:=-1
var elapsed:=.0
var local:=.0
var total:=.0
var wait:=.0
var old_view:=Transform3D.IDENTITY
var old_fov:=63.
var rig_view:=Transform3D.IDENTITY
var mum_view:=Transform3D.IDENTITY
var hero:Node3D
var mother:Node3D
var lights:Array[OmniLight3D]=[]
var repeat:=false
var spoken:=false
var first_frame:=false


func start(host,replay:=false) -> void:
	if host.friday.room!="home" or not is_instance_valid(host.friday.cast.get("valentina")):
		return
	game=host
	repeat=replay
	if host.mode=="modal":
		host._close()
	host.mode="opening"
	host.hud.hud.hide()
	host.hud.notice.get_parent().hide()
	host.hud.notice_timer.stop()
	host.sound.groups.Voice.stop()
	host.sound.queued_line=""
	hero=host.player.visual
	mother=host.friday.cast.valentina
	rig_view=hero.transform
	mum_view=mother.transform
	old_view=host.camera.transform
	old_fov=host.camera.fov
	hero.global_position=ORIGIN+Vector3(.72,.02,.25)
	mother.global_position=ORIGIN+Vector3(-1.47,.009,-.32)
	hero.rotation.y=1.79
	mother.rotation.y=-1.82
	hero.call("hold","phone")
	screen=Overlay.new()
	host.hud.root.add_child(screen)
	screen.touch=host.hud.touch
	screen.pad=not Input.get_connected_joypads().is_empty()
	total=.51
	for take:Array in TAKES:
		total+=Text[take[0]].seconds+float(take[3])
	elapsed=0.
	wait=.51
	local=0.
	index=-1
	first_frame=true
	_light(Vector3(-.40,2.23,1.64),Color("#ffe0b1"),1.05,4.1)
	_light(Vector3(-.26,2.08,-1.78),Color("#ffc769"),1.74,3.9)
	_light(Vector3(2.33,1.84,-.24),Color("#fff5dd"),.68,2.34)
	_draw_shot()
	host._publish_qa()


func _light(pos:Vector3,col:Color,energy:float,distance:float) -> void:
	if DisplayServer.get_name()=="headless":
		return
	var light:=OmniLight3D.new()
	game.add_child(light)
	light.global_position=ORIGIN+pos
	light.light_color=col
	light.light_energy=energy
	light.omni_range=distance
	light.light_specular=.36
	lights.append(light)


func _next() -> void:
	index+=1
	if index>=TAKES.size():
		finish()
		return
	var take:Array=TAKES[index]
	var id:String=take[0]
	var actor:=hero if take[1]==1 else mother
	if id=="one":
		hero.call("hold","receipt")
		game.sound.cue("choose",-11.)
	if take[4]!="":
		actor.call("gesture",take[4])
	screen.sentence=Text[id].line
	screen.title="Артём" if actor==hero else "Мама"
	wait=game.sound.dialogue(id,actor,take[2])+float(take[3])
	local=0.
	spoken=false
	game._publish_qa()


func step(dt:float) -> void:
	if first_frame:
		first_frame=false
		return
	dt=minf(.12,dt)
	local+=dt
	elapsed+=dt
	if local>=wait:
		_next()
		if index<0:
			return
	if index==2 and not spoken and local>wait*.60:
		hero.call("gesture","give")
		spoken=true
	if index==0 and not spoken and local>1.53:
		mother.call("gesture","receive")
		spoken=true
	var glance:=index<=0 or (index==2 and local<.8) or (index==4 and local<.48)
	hero.set_meta("look_at_point",hero.global_position+Vector3(-.63,1.16,-.12) if glance else mother.global_position+Vector3.UP*1.50)
	mother.set_meta("look_at_point",hero.global_position+Vector3.UP*(1.16 if index==4 else 1.63))
	for person:Node3D in [hero,mother]:
		person.call("pose",0.,false,dt)
	_draw_shot()


func _draw_shot() -> void:
	var time:=elapsed
	var t:=smoothstep(.0,wait,local)
	var motion:=not bool(game.hud.reduced)
	if not motion:
		t=.51
	var spot:=Vector3.ZERO
	var look:=Vector3.ZERO
	var lens:=38.
	if index<0 or (index==0 and local<1.32):
		var dolly:=smoothstep(.0,2.6,time) if motion else .5
		spot=Vector3(2.21-dolly*.83,1.53+dolly*.29,.65+dolly*.18)
		look=Vector3(2.26,.93,-.49)
		lens=37.
	elif index==0 or index==6:
		var dolly:=smoothstep(1.32,wait,local) if index==0 else t
		if not motion:
			dolly=.5
		spot=Vector3(-.51+dolly*.33,1.55,3.19-dolly*.15)
		look=Vector3(-.3,1.30,-.08)
		lens=37.
	elif index==1 or index==3:
		var close:=index==3
		spot=Vector3(.055-.165*t,1.60,.52+(.28 if close else .44))
		look=Vector3(-1.32,1.53 if close else 1.405,-.30)
		lens=24. if close else 34.
	else:
		var close:=index>=4
		var k:=t
		if close and motion:
			k=smoothstep(0.,2.22,local+(1.18 if index==5 else .0))
		spot=Vector3(-.69+k*.105,1.56,1.23-k*.14)
		look=Vector3(.526,1.526 if close else 1.413,.121 if not close else .078)
		lens=30. if close else 35.
	var camera:Camera3D=game.camera
	camera.global_position=ORIGIN+spot
	camera.look_at(ORIGIN+look)
	camera.fov=lens
	screen.progress=clampf(elapsed/total,0.,1.)
	screen.fade=maxf(1.-smoothstep(.0,.54,elapsed),smoothstep(total-.27,total,elapsed)) if motion else .0
	screen.ticket=0.
	if index in [4,5]:
		screen.ticket=1. if not motion else (smoothstep(.05,.36,local) if index==4 else smoothstep(.02,.26,wait-local))
	screen.queue_redraw()


func input(event:InputEvent) -> bool:
	if (event is InputEventKey or event is InputEventJoypadButton or event is InputEventScreenTouch or event is InputEventMouseButton) and event.is_pressed() and not event.is_echo():
		finish()
	elif event is InputEventJoypadMotion and absf(event.axis_value)>.45 and event.axis<=JOY_AXIS_RIGHT_Y:
		finish()
	return true


func finish() -> void:
	if not is_instance_valid(screen):
		return
	game.sound.hush()
	screen.hide()
	screen.queue_free()
	screen=null
	for light in lights:
		light.hide()
		light.queue_free()
	lights.clear()
	hero.transform=rig_view
	mother.transform=mum_view
	for actor:Node3D in [hero,mother]:
		if actor.has_meta("look_at_point"):
			actor.remove_meta("look_at_point")
		actor.call("speaking",0.)
		actor.call("pose",0.,false,0.)
	hero.call("hold","")
	game.camera.transform=old_view
	game.camera.fov=old_fov
	game.reset_camera=true
	index=-1
	game._close()
	game._follow_camera(.016)
	if not repeat:
		game.hud.message("Первый день  ·  Разговор с мамой изменит проводы.")
	game._publish_qa()


func report() -> Dictionary:
	return {"take":index,"elapsed":elapsed,"total":total,"id":TAKES[index][0] if index>=0 else ""}
