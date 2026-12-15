extends SceneTree
## Verify the visible gestures against the actual rig and the yard's
## floor. No running campaign or user data is required.
const Stage:=preload("res://core/zone/stage.gd")
const Chapter:=Stage.Chapter
const Plan:=Chapter.Plan
const Actor:=preload("res://characters/actor.gd")
const DT:=1./60.
var stage:=Stage.new()
var scene:=Chapter.new({"reason":"practice"})
var failures:=0
var soles:=[PackedVector3Array(),PackedVector3Array()]
var contact_low:=INF
var contact_high:=-INF


func _initialize() -> void:
	_run.call_deferred()


func _check(ok:bool,label:String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL ",label)


func _shoe_samples() -> void:
	# The street skin packs all surfaces. Collect the soles on an unbatched
	# instance of the same model in joint space, then discard that instance.
	var body:=Actor.new()
	root.add_child(body)
	body.setup("hero")
	for i in 2:
		var foot:=body._feet[i]
		var rel:=foot.global_transform.affine_inverse()
		for part:MeshInstance3D in foot.find_children("*","MeshInstance3D",true,false):
			var local:=rel*part.global_transform
			for s in part.mesh.get_surface_count():
				for v:Vector3 in part.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
					var point:=local*v
					if point.y<-.054:
						soles[i].append(point)
		_check(soles[i].size()>20,"sole geometry")
	body.free()


func _contact() -> void:
	var low:=INF
	for i in 2:
		var trans:=stage.cast.hero._feet[i].global_transform
		for point:Vector3 in soles[i]:
			low=minf(low,(trans*point).y)
	contact_low=minf(contact_low,low)
	contact_high=maxf(contact_high,low)


func _carry() -> void:
	var peak:=.0
	var total:=.0
	scene._start("tray")
	for tick in 103:
		scene.step(DT,Vector2.RIGHT)
		stage.update(scene,DT)
		for i in 2:
			var place:=stage.pieces.tray.transform*Vector3(.298*(2*i-1),-.013,.058)
			peak=maxf(peak,place.distance_to(stage.cast.palm(stage.cast.hero,i)))
		if tick>26:
			total=maxf(total,absf(scene.view_position().x-stage.cast.hero.position.x))
	_check(peak<.033,"tray within the hands, max "+str(peak))
	_check(total<.001,"rendered position matches fixed step interpolation")


func _table() -> void:
	scene._start("table")
	var grip:=.0
	for tick in 151:
		if scene.action.game.serve:
			scene.command("accept")
		scene.step(DT,Vector2.RIGHT*signf(sin(.08*tick)))
		stage.update(scene,DT)
		_contact()
		var g:=scene.action.game
		if g.player_swing<=0 and g.rival_swing<=0 and tick>3:
			for i in 2:
				var hit:=stage.pieces.paddle[i].transform*(Vector3.UP*.086)
				var expected:=Plan.xyz(Plan.TABLE,1.078)+Vector3(g.player if i==0 else g.rival,.0,(1.-2*i)*1.48)
				grip=maxf(grip,hit.distance_to(expected))
	_check(grip<.109,"ball meets a paddle face, peak offset "+str(grip))
	_check(contact_low>-.009 and contact_high<.012,"court supporting sole "+str(Vector2(contact_low,contact_high)))


func _read() -> void:
	scene.book.card.post=true
	for id:String in Plan.JETS:
		scene._walk()
		scene.position=Plan.approach(id)
		scene._address(id)
		for tick in 24:
			scene.step(DT)
			stage.update(scene,DT)
		var boat:Node3D=stage.pieces.boats[id]
		var grip:=stage.cast.palm(stage.cast.hero,0).lerp(stage.cast.palm(stage.cast.hero,1),.5)
		_check(boat.visible and boat.position.distance_to(grip)<.024,"hold the recovered letter "+id)
		_check(Plan.ROOM.has_point(Plan.xz(stage.camera.position)),"camera stays inside "+id)
		if id=="boat_2":
			_check(stage.camera.position.x<scene.position.x-.75,"read in front of the scoreboard")


func _run() -> void:
	_shoe_samples()
	root.add_child(stage)
	stage.build(scene,true,true)
	scene.command("enter")
	_carry()
	_table()
	_read()
	stage.queue_free()
	await process_frame
	await process_frame
	if failures==0:
		print("PASS Zone poses, tray, paddle, boat close-ups. Supporting sole %.4f..%.4f m."%[contact_low,contact_high])
	quit(1 if failures else 0)
