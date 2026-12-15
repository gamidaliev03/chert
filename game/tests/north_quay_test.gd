extends SceneTree

## Godot --headless --fixed-fps 60 --path game --script res://tests/north_quay_test.gd
## Use the real terrain, street collision, walker and scooter in a pristine tree.
const Regions := preload("res://world/regions.gd")
const Neighborhood := preload("res://world/neighborhood.gd")
const Dressing := preload("res://world/dressing.gd")
const Plan := preload("res://world/north/survey.gd")
const Walker := preload("res://core/walker.gd")
const Ride := preload("res://core/kickride.gd")
const FX := preload("res://core/street_fx.gd")
const DT := 1./60.

class Visual extends Node3D:
	func pose(_speed:float,_seated:bool,_dt:float) -> void:
		pass
	func locomotion(_y:float,_ground:bool,_steer:float,_turn:float) -> void:
		pass

class Quiet extends RefCounted:
	func cue(_sound:String,_strength:float) -> void:
		pass
	func wheels(_speed:float,_brake:bool) -> void:
		pass

var player:Walker
var fields:Regions
var sound := Quiet.new()
var fx := FX.new()
var weather := {"ground":.0}
var friday := {"room":""}
var visit_was_inside := false
var snow_season := false
var hud := {"radar":{"geometry":[]}}
var failures := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _rumble(_x:float,_y:float) -> void:
	pass


func _expect(ok:bool,label:String) -> void:
	checks += 1
	if not ok:
		print("FAIL ",label)
		failures += 1


func _run() -> void:
	for action in ["move_forward","move_back","move_left","move_right","run","jump","crouch","look_goal"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	root.add_child(Neighborhood.new())
	root.add_child(Dressing.new())
	root.add_child(fx)
	fields = Regions.new()
	root.add_child(fields)
	fields.follow(Vector3(-100.,30.,-103.),true)
	player = Walker.new()
	player.visual = Visual.new()
	player.add_child(player.visual)
	root.add_child(player)
	await physics_frame
	await physics_frame
	var ward := fields.get_node("Zarechye")
	_check_paving(ward.get_node("SunsetPaving"))
	_check_rail(ward)
	var lines := fields.radar_geometry(Rect2(-173.,-169.,332.,224.))
	hud.radar.geometry = lines
	_expect(lines.any(func(path):return path.start==Vector2(-45.,-100.) and path.end==Vector2(-45.,-14.)), "Bridge on the map")
	var buildings := 0
	for row in ward.map_geometry(Rect2(-173.,-169.,332.,224.)):
		if row.kind!="building":
			continue
		buildings += 1
		var a:Vector2 = row.start
		var b:Vector2 = row.end
		for j in 5:
			for i in 5:
				var p := Vector2(lerpf(a.x,b.x,i*.25),lerpf(a.y,b.y,j*.25))
				_expect(not Plan.River.near_track(p,7.),"Train clearance at %s"%p)
	_expect(buildings>=60,"North skyline")
	for id in Plan.SITES:
		var p := fields.site(id)
		_expect(p.is_finite() and p==ward.point(id) and p==fields.point("brod",id),"Registered "+id)
		var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*.55,p-Vector3.UP*.55,1)
		var hit := root.world_3d.direct_space_state.intersect_ray(ray)
		_expect(not hit.is_empty() and absf(hit.position.y-p.y)<.055,"Site level "+id+" "+str(hit))
		_place(p+Vector3.UP*.05,0.)
		await _settle()
		_expect(player.is_on_floor() and player.position.distance_to(p)<.18,"Contact at "+id+" "+str(player.position))
	# This position is close to the first crest and must survive loading a prior game.
	_place(Vector3(-135.60,27.55,-104.35),-PI*.5)
	await _settle()
	_expect(player.is_on_floor() and player.position.distance_to(Vector3(-135.60,27.55,-104.35))<.36,
		"Saved position moved to %s"%player.position)
	for x:float in [-47.23,-46.,-45.,-44.,-42.77]:
		for j in 173:
			var z := Plan.TOP+j*.5
			var gap := Plan.bridge(fields,x,z)-Plan.earth(fields,x,z)
			_expect(gap>=.01,"Bridge buried at %.2f, %.2f (%.3f)"%[x,z,gap])
	for pair:Array in [
		[Vector2(-154.,-104.),Vector2(20.,-104.)],
		[Vector2(-154.,-102.),Vector2(20.,-102.)],
		[Vector2(-134.,-103.),Vector2(.0,-103.)],
		[Vector2(-112.,-98.),Vector2(-76.,-98.)],
		[Vector2(-150.,-132.),Vector2(12.,-132.)],
		[Vector2(-10.,-132.),Vector2(76.,-132.)],
		[Vector2(-10.,-132.),Vector2(-10.,-104.)],
		[Vector2(-6.,-130.4),Vector2(57.,-130.4)],
		[Vector2(-6.,-133.6),Vector2(57.,-133.6)],
		[Vector2(-45.,-151.),Vector2(-45.,-104.)],
		[Vector2(-100.,-104.),Vector2(-100.,-92.4)],
		[Vector2(-134.,-104.),Vector2(-134.,-107.3)],
		[Vector2(-86.,-104.),Vector2(-86.,-107.3)],
		[Vector2(-92.5,-104.),Vector2(-92.5,-132.)],
		[Vector2(-140.,-104.),Vector2(-140.,-91.5)],
		[Vector2(-140.,-91.5),Vector2(-127.,-91.5)],
		[Vector2(-127.,-91.5),Vector2(-127.,-61.5)],
		[Vector2(-127.,-61.5),Vector2(-55.,-61.5)],
		[Vector2(-95.,-61.5),Vector2(-95.,-45.)],
		[Vector2(-55.,-61.5),Vector2(-55.,-104.)],
		[Vector2(-11.,-104.),Vector2(-11.,-81.)],
		[Vector2(76.,-104.),Vector2(76.,-75.)],
		[Vector2(76.,-132.),Vector2(76.,-104.)],
		[Vector2(107.,-132.),Vector2(107.,-104.)],
		[Vector2(135.,-132.),Vector2(135.,-104.)],
		[Vector2(55.,-104.),Vector2(142.,-104.)],
		[Vector2(55.,-132.),Vector2(142.,-132.)],
		[Vector2(-83.25,-104.),Vector2(-83.25,-97.2)],
		[Vector2(76.,-75.),Vector2(135.,-75.)],
		[Vector2(135.,-75.),Vector2(135.,-104.)],
		[Vector2(-48.,38.),Vector2(-45.,20.)],
		[Vector2(-45.,20.),Vector2(-45.,-104.)],
		[Vector2(-46.1,-14.),Vector2(-46.1,-104.)],
		[Vector2(-43.9,-14.),Vector2(-43.9,-104.)],
	]:
		await _route(pair[0],pair[1])
		await _route(pair[1],pair[0])
	for z:float in [-132.,-131.,-133.]:
		await _route(Vector2(-6.,z),Vector2(57.,z),true)
		await _route(Vector2(57.,z),Vector2(-6.,z),true)
	await _route(Vector2(-134.,-103.),Vector2(.0,-103.),true)
	await _route(Vector2(.0,-103.),Vector2(-134.,-103.),true)
	for x:float in [-45.,-46.,-44.]:
		await _route(Vector2(x,-104.),Vector2(x,20.),true)
		await _route(Vector2(x,20.),Vector2(x,-104.),true)
	for pair:Array in [[Vector2(-45.,-73.),Vector2(-45.,-87.)],
			[Vector2(-45.,-87.),Vector2(-54.,-87.)],
			[Vector2(-45.,-87.),Vector2(-37.,-87.)]]:
		await _route(pair[0],pair[1],false,true)
		await _route(pair[1],pair[0],false,true)
	print("Заречье · ",buildings," зданий · ",checks," проверок · ",failures," ошибок")
	quit(0 if failures==0 else 1)


func _check_paving(paving:MeshInstance3D) -> void:
	# The vertices themselves can be correct while a broad street face
	# crosses an unaligned ridge. Check the interiors and edges as well.
	var triangles := paving.mesh.get_faces()
	var sampled := 0
	var lowest := INF
	var problem:Vector3
	for i in range(0,triangles.size(),3):
		var a := triangles[i]
		var b := triangles[i+1]
		var c := triangles[i+2]
		if absf((b-a).cross(c-a).y)<.0001:
			continue
		for p:Vector3 in [(a+b+c)/3.,(a+b)*.5,(a+c)*.5,(b+c)*.5]:
			sampled += 1
			var gap := p.y-Plan.earth(fields,p.x,p.z)
			if gap<lowest:
				problem = p
				lowest = gap
	_expect(sampled>1000 and lowest>.001,"Pavement under the bank at %s, gap %.4f"%[problem,lowest])
	print("Заречье · ",sampled," замеров улиц · минимальный просвет %.4f м"%lowest)


func _place(at:Vector3,heading:float) -> void:
	player.stop()
	player.position = at
	player.heading = heading


func _settle() -> void:
	for i in 12:
		await physics_frame
		player.walk(DT)


func _route(a:Vector2,b:Vector2,ride:=false,under:=false) -> void:
	var along := a.direction_to(b)
	var target := Plan.walk_height(fields,b.x,b.y)
	var start := Plan.walk_height(fields,a.x,a.y)
	if under:
		if absf(a.x+45.)<=Plan.HALF_SPAN:
			start = Plan.earth(fields,a.x,a.y)
		if absf(b.x+45.)<=Plan.HALF_SPAN:
			target = Plan.earth(fields,b.x,b.y)
	_place(Vector3(a.x,start+.089,a.y),atan2(-along.x,-along.y))
	await _settle()
	var deck := Ride.new()
	deck.yaw = player.heading
	Input.action_press("move_forward")
	Input.action_press("run")
	var length := a.distance_to(b)
	var drift := .0
	var gap := .0
	var on_deck := true
	var frames := 0
	for i in ceili(length*17.)+129:
		await physics_frame
		frames = i
		if ride:
			deck.step(self,DT)
		else:
			player.walk(DT)
		var p := Vector2(player.position.x,player.position.z)
		drift = maxf(drift,absf((p-a).cross(along)))
		if p.y>=-96. and p.y<=-17. and absf(p.x+45.)<2.38:
			var deck_height := Plan.earth(fields,p.x,p.y) if under else Plan.walk_height(fields,p.x,p.y)
			on_deck = on_deck and absf(deck_height-player.position.y)<.4
		gap = p.distance_to(b)
		if (p-a).dot(along)>=length-.042:
			break
	Input.action_release("move_forward")
	Input.action_release("run")
	var title := "Scooter" if ride else "Walk"
	var note := "%s %s → %s ended %s, drift %.2f, frames %d"%[title,a,b,player.position,drift,frames]
	_expect(gap<.44 and drift<.44 and absf(player.position.y-target)<.32 and on_deck,note)
	if ride:
		print(note)


func _check_rail(ward:Node3D) -> void:
	var scene := preload("res://vehicles/railcar.glb").instantiate() as Node3D
	root.add_child(scene)
	var envelope := AABB()
	for model:MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
		envelope = envelope.merge(model.global_transform*model.get_aabb())
	scene.free()
	var hull := BoxShape3D.new()
	hull.size = envelope.size+Vector3(.78,.517,.82)
	var query := PhysicsShapeQueryParameters3D.new()
	query.collision_mask = 1
	query.shape = hull
	var path := fields.rail_route(Regions.RAIL_FROM,Regions.RAIL_TO)
	var space := root.world_3d.direct_space_state
	var samples := 0
	var clearance := INF
	for i in path.size()-1:
		var p := path[i]+Vector3.UP*.125
		if p.z> -105. or p.z< -162.:
			continue
		for dir:int in [-1,1]:
			var basis := Basis.looking_at((path[i+1]-path[i])*dir,Vector3.UP)
			query.transform = Transform3D(basis,p+basis*envelope.get_center())
			var hits := space.intersect_shape(query)
			_expect(not hits.any(func(hit):return ward.is_ancestor_of(hit.collider)), "Train blocked at %s"%p)
			var eye := p+Vector3.UP*2.35
			for s:int in [-1,1]:
				var offset := Vector3(7.*s,14.7*sin(.42),14.7*cos(.42)).rotated(Vector3.UP,basis.get_euler().y)
				var ray := PhysicsRayQueryParameters3D.create(eye,eye+offset,1)
				var hit := space.intersect_ray(ray)
				_expect(hit.is_empty() or not ward.is_ancestor_of(hit.collider),"Train camera blocked %s → %s"%[eye,eye+offset])
				# The deck has one-sided collision. Independently measure the
				# camera ray against the visible underside, beam depth included.
				for j in 41:
					var q := eye+offset*(j*.025)
					if not Plan.CROSSING.grow(.22).has_point(Vector2(q.x,q.z)):
						continue
					var roof := Plan.viaduct(fields,q.x,q.z)-.723
					clearance = minf(clearance,roof-q.y)
			samples += 1
	_expect(samples>100 and is_finite(clearance) and clearance>.51,"Train camera at %.3f m from the girders"%clearance)
	print("Railcar ",envelope.size," · ",samples," cross-section probes · camera clearance %.3f m"%clearance)
