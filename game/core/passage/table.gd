extends RefCounted

## The stage belongs to the street's World3D. No town meshes are copied.
## Camera and residents go back to their exact previous transforms on exit,
## even when a guard closes the panel in the middle of a hand movement.
const P := preload("res://core/passage/props.gd")
const B := P.B
const Hands := preload("res://core/correspondent/hands.gd")
const INK := P.INK
const WOOD := P.WOOD
const TEAL := P.TEAL
const BRASS := P.BRASS
const SKY := P.SKY
const WHITE := P.WHITE
const STEEL := P.STEEL
const RUBY := P.RUBY
const TOP := .889
const LEFT := -.736
const RIGHT := .736
var active := false
var root: Node3D
var counter: Node3D
var hero: Node3D
var speaker: Node3D
var camera: Camera3D
var plan := {}
var _people := []
var _hide := []
var _old := {}
var _near := 2.76
var _lens := 2.09
var _ratio := 1.78
var _still := false
var _time := 0.
var _pressed := .0
var _look := Vector3.ZERO
var _walk := Transform3D.IDENTITY
var _ticker := .0
var _light: OmniLight3D


func install(serial, site: Dictionary, page: Dictionary, before: Transform3D) -> void:
	plan = page
	var game = serial.game
	hero = game.player.visual
	camera = game.camera
	_walk = before
	_still = bool(game.hud.reduced)
	var lead := str(site.get("speaker",""))
	var place := str(site.get("site",""))
	if not page.routes:
		speaker = serial.cast.cast.get(lead)
	if is_instance_valid(speaker) and speaker.global_position.distance_squared_to(hero.global_position)>39.:
		speaker = null
	_old = {"camera":camera.global_transform,"near":camera.near,"fov":camera.fov,
		"offset":Vector2(camera.h_offset,camera.v_offset),"aspect":camera.keep_aspect}
	var avg := hero.global_position
	var facing := camera.global_basis.z
	if is_instance_valid(speaker):
		var separation := speaker.global_position-hero.global_position
		avg+=separation*.414
		avg.y = hero.global_position.y
		if separation.length_squared()>.06:
			facing = separation.cross(Vector3.UP)
	var crowd := serial.cast.cast.values() as Array
	var neighbours = serial.story.street_people
	if is_instance_valid(neighbours):
		_conceal(neighbours.get("_bubble"))
		for record: Dictionary in neighbours.actors.values():
			var actor := record.get("actor") as Node3D
			if is_instance_valid(actor) and actor.is_visible_in_tree() and actor.global_position.distance_squared_to(avg)<23.:
				crowd.append(actor)
	# The rail posts and the cash booth canopy have no collision shape.
	# Use surveyed clear areas of the real quay rather than aiming a camera
	# ray through a thin post or seating the actors inside the dining table.
	var normal:=Vector3.ZERO
	match place:
		"banquet_horn":
			avg=serial.world.regions.banquet_point("pilot")+Vector3(.0,.015,-2.175)
			normal=Vector3.RIGHT
			_conceal(serial.gifts.rail)
		"banquet_desk":
			avg=serial.world.regions.banquet_point("desk")+Vector3(.0,.015,.545)
			normal=Vector3.BACK
		"banquet_table":
			avg=serial.world.regions.banquet_point("table")+Vector3(.0,.015,-1.047)
			normal=Vector3.FORWARD
		_:
			normal=_choose_angle(game,avg,facing,crowd)
	root = Node3D.new()
	root.name = "PassageInStreet"
	game.add_child(root)
	root.top_level = true
	root.global_transform = Transform3D(Basis(Vector3.UP.cross(normal),Vector3.UP,normal),avg)
	counter = P.node(root,Vector3(.0,TOP,.127))
	counter.name = "ActionSurface"
	_seat(hero,Vector3(LEFT,.0,-.031),Vector3(.97,.0,.22))
	if is_instance_valid(speaker):
		_seat(speaker,Vector3(RIGHT,.0,-.031),Vector3(-.97,.0,.22))
	for patron: String in site.get("people",[]):
		var guest := serial.cast.cast.get(patron) as Node3D
		if not is_instance_valid(guest) or guest==speaker or _people.size()>=6 or not guest.is_visible_in_tree():
			continue
		var j := _people.size()-2
		if j<0 or guest.global_position.distance_squared_to(avg)>27.:
			continue
		var x: float = [-1.146,1.146,-.371,.371][j]
		var z: float = [-.395,-.395,-.863,-.863][j]
		_seat(guest,Vector3(x,.0,z),Vector3(-x*.7,.0,1.))
	for walker: Node3D in crowd:
		if not is_instance_valid(walker) or not walker.is_visible_in_tree() or walker==speaker or walker==hero:
			continue
		var local := root.to_local(walker.global_position)
		if local.z>-.18 and local.z<_near+.54 and absf(local.x)<1.54 and absf(local.y)<2.4:
			_conceal(walker)
	_furniture()
	_light = OmniLight3D.new()
	root.add_child(_light)
	_light.position = Vector3(-.14,1.91,1.51)
	_light.omni_range = 3.12
	_light.light_energy = .47
	_light.light_color = Color("#ffe5bf")
	_light.shadow_enabled = false
	camera.near = minf(.055,camera.near)
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.h_offset = .0
	camera.v_offset = .0
	active = true
	_look = counter.to_global(Vector3(.0,.22,.0))
	resize(game.get_viewport().get_visible_rect().size)
	_camera(.0)


func _choose_angle(game, centre: Vector3, source: Vector3, crowd: Array) -> Vector3:
	source.y = .0
	if source.length_squared()<.001:
		source = Vector3.BACK
	source=source.normalized()
	var focus := centre+Vector3.UP*1.17
	var best := -100.
	var result := source
	for offset: float in [.0,PI,.72,-.72,2.38,-2.38,1.52,-1.52,.33,-.33,2.84,-2.84]:
		var normal := source.rotated(Vector3.UP,offset)
		var right := Vector3.UP.cross(normal)
		var aim := focus+normal*2.93+Vector3.UP*.67
		var where: Vector3 = game._camera_end(focus,aim)
		var room := focus.distance_to(where)
		var rank := room-.077*absf(offset)
		if room<1.87:
			rank -= 2.
		for side: float in [-1.,1.]:
			var face := focus+right*side*.78+Vector3.UP*.21
			var edge: Vector3 = game._camera_end(face,aim)
			if edge.distance_to(face)<room-.39:
				rank-=1.63
		for walker: Node3D in crowd:
			if not is_instance_valid(walker) or not walker.is_visible_in_tree() or walker==speaker or walker==hero:
				continue
			var difference := walker.global_position-centre
			var z := difference.dot(normal)
			if z>-.31 and z<room+.4 and absf(difference.dot(right))<1.27:
				rank-=.73
		if rank>best:
			best = rank
			result = normal
			_near = clampf(room*.922,1.74,2.74)
	return result


func _seat(person: Node3D, point: Vector3, direction: Vector3) -> void:
	var saved := {"actor":person,"transform":_walk if person==hero else person.global_transform,
		"eye":person.get_meta("look_at_point",Vector3.INF),"arch":person.get("_surface_adaptation")}
	_people.append(saved)
	var size := person.global_basis.get_scale()
	person.global_basis = root.global_basis*Basis.looking_at(direction.normalized(),Vector3.UP)*Basis.from_scale(size)
	person.global_position = root.to_global(point)
	if saved.arch!=null:
		person.set("_surface_adaptation",false)
	_conceal(person.find_child("HeldProp",true,false))
	person.call("pose",.0,false,.0)
	if person==speaker:
		person.call("gesture","point")
		person.call("speaking",1.05,"curious")


func _conceal(item) -> void:
	if is_instance_valid(item) and item.visible:
		_hide.append(item)
		item.hide()


func _furniture() -> void:
	var b := B.new()
	var pier: bool = plan.id in ["reckoning","cashier","table","horn","shore","island","fish"]
	var shop: bool = plan.id in ["car","crane","load","garage","garage_stop","garage_return","chairs","depot"]
	var trim := TEAL if pier else (P.BLUE if shop else _coat(plan.id))
	var timber := Color("#ab7240") if pier else Color("#936034")
	for i in 5:
		var z := -.37+.164*i
		b.box(Vector3(.0,-.053,z),Vector3(1.91,.101,.161),B.METAL if shop else B.TIMBER,
			STEEL.darkened(.12 if i%2 else .19) if shop else timber.lightened(.038*(i%2)))
	for edge: float in [-1.,1.]:
		b.box(Vector3(.902*edge,-.439,.255),Vector3(.082,.916,.095),B.METAL,INK)
		b.box(Vector3(.902*edge,-.439,-.323),Vector3(.082,.916,.095),B.METAL,INK)
		b.box(Vector3(edge*.919,-.047,-.041),Vector3(.081,.147,.835),B.METAL,trim)
		b.box(Vector3(edge*.902,-.124,.374),Vector3(.107,.207,.028),B.METAL,BRASS)
		for y: float in [-.061,-.17]:
			P.round_at(b,edge*.902,y,.017,INK,.393)
	b.box(Vector3(.0,-.256,.304),Vector3(1.77,.384,.09),B.TIMBER,trim)
	b.box(Vector3(.0,-.044,.367),Vector3(1.811,.062,.052),B.METAL,INK)
	b.box(Vector3(.0,-.092,.363),Vector3(1.775,.021,.044),B.METAL,BRASS)
	b.box(Vector3(.0,-.406,.365),Vector3(1.775,.016,.026),B.METAL,BRASS)
	b.box(Vector3(.0,.003,.0),Vector3(1.551,.012,.621),B.CLOTH,INK)
	b.box(Vector3(.0,.009,.0),Vector3(1.514,.009,.584),B.CLOTH,Color("#245c61") if not shop else Color("#354d5f"))
	if pier:
		for s: float in [-1.,1.]:
			var p := Vector3(.797*s,.0,-.169)
			b.rod(p,p+Vector3.UP*.109,.051,INK,B.METAL,10)
			b.rod(p+Vector3.UP*.109,p+Vector3.UP*.14,.066,STEEL,B.METAL,10)
			for i in 4:
				var at := p+Vector3.UP*(.022+i*.019)
				b.rod(at,at+Vector3.UP*.017,.068,WHITE,B.CLOTH,10)
		for i in 2:
			var p := Vector3((i*2.-1.)*.63,-.245,.368)
			P.Loan._ring(b,p,.093,.021,WHITE)
			for s: float in [-1.,1.]:
				b.box(p+Vector3(s*.093,.0,.0),Vector3(.038,.062,.046),B.CLOTH,RUBY)
	else:
		for i in 7:
			for s: float in [-1.,1.]:
				var p := Vector3((.35+i*.062)*s,-.292,.363)
				b.beam(p,p+Vector3(.047*s,.134,.0),.027,BRASS if shop else trim.lightened(.15),.007,B.METAL)
	if plan.id=="routes":
		for j in 6:
			var p := Vector3((j-2.5)*.248,.023,.014)
			b.box(p,Vector3(.246,.007,.506),B.SOLID,P.PAPER if j%2 else WHITE)
	b.finish(counter,P.Finish.frontage())


func _coat(key: String) -> Color:
	match key:
		"invite","split","music","music_club": return RUBY
		"linen","linen_find","linen_return","flowers","flowers_hotel": return P.DEEP
		"report": return P.BLUE
	return Color("#3a6f67")


func resize(size: Vector2) -> void:
	if size.y>.5:
		_ratio = size.aspect()
		_lens = maxf(2.116,2.775/maxf(.57,_ratio))


func _camera(weight: float) -> void:
	var focus := Vector3(.0,1.064+weight*.027,.12)
	var step := 1.-.069*weight
	var span := _lens*step
	camera.fov = clampf(rad_to_deg(2.*atan(span/(2.*_near))),29.,102.)
	camera.global_position = root.to_global(focus+Vector3(.0,.22,1.).normalized()*_near)
	camera.look_at(root.to_global(focus))


func update(dt: float, left: Vector3, right: Vector3, gaze: Vector3, playing: bool, finish: float) -> void:
	if not active:
		return
	_time+=dt
	_pressed=lerpf(_pressed,1. if playing else .0,1.-exp(-dt*8.))
	_camera(.0 if _still else _pressed+.62*sin(clampf(finish,.0,1.)*PI))
	_look = _look.lerp(counter.to_global(gaze),1.-exp(-dt*7.5))
	_ticker += dt
	var advance := _ticker>.041
	for i in _people.size():
		var person := _people[i].actor as Node3D
		if not is_instance_valid(person) or not person.is_inside_tree():
			continue
		if i>1 and not advance:
			continue
		var target := _look
		if not playing and finish<.01 and is_instance_valid(speaker):
			var partner := hero if person!=hero else speaker
			if partner.has_method("eye_target"):
				var face := partner.call("eye_target") as Vector3
				target = target.lerp(face,.62 if _still else .42+.22*sin(_time*2.31+i*.81))
		person.set_meta("look_at_point",target)
		person.call("pose",.0,false,_ticker if i>1 else dt)
		if i<2:
			_pose(person,counter.to_global(left if i==0 else right))
	if advance:
		_ticker = .0


func _pose(actor: Node3D, goal: Vector3) -> void:
	var arms: Array = actor.get("_arms")
	var lower: Array = actor.get("_elbows")
	if arms.size()<2 or lower.size()<2:
		return
	var front := root.global_basis.z
	var i := 0 if front.dot(arms[0].global_position-arms[1].global_position)>.0 else 1
	Hands.reach(actor,i,arms[i],lower[i],goal)
	if actor.has_method("_sync_pose") and actor.get("_skeleton")!=null:
		actor.call("_sync_pose")


func react(good: bool, witnessed: bool) -> void:
	for row: Dictionary in _people:
		var person := row.actor as Node3D
		if not is_instance_valid(person):
			continue
		var motion := "nod" if good else "shrug"
		if person==hero:
			motion = "give" if good else "shake"
		elif witnessed:
			motion = "wave" if good else "shake"
		person.call("gesture",motion)
		if person==speaker:
			person.call("speaking",.84,"kind" if good else ("anger" if witnessed else "curious"))


func release() -> void:
	if not active:
		return
	active = false
	for item in _hide:
		if is_instance_valid(item):
			item.show()
	for row: Dictionary in _people:
		var person := row.actor as Node3D
		if not is_instance_valid(person) or not person.is_inside_tree():
			continue
		person.global_transform = row.transform
		if row.arch!=null:
			person.set("_surface_adaptation",row.arch)
		if row.eye.is_finite():
			person.set_meta("look_at_point",row.eye)
		elif person.has_meta("look_at_point"):
			person.remove_meta("look_at_point")
		person.call("pose",.0,false,.0)
	_people.clear()
	_hide.clear()
	if is_instance_valid(camera) and camera.is_inside_tree():
		camera.global_transform = _old.camera
		camera.near = _old.near
		camera.fov = _old.fov
		camera.keep_aspect = _old.aspect
		camera.h_offset = _old.offset.x
		camera.v_offset = _old.offset.y
	if is_instance_valid(root):
		root.hide()
		root.queue_free()
