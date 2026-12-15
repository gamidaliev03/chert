extends Node3D

const Chase := preload("res://core/collectors/run.gd")
const Ward := preload("res://core/collectors/street.gd")
const Marks := preload("res://core/collectors/arena_marks.gd")
const Person := preload("res://core/collectors/delegate.gd")
const Actor := preload("res://core/collectors/performer.gd")
const Guest := preload("res://characters/street_skin.gd")
const Stock := preload("res://core/collectors/stock.gd")
const EXTRA := [
	["gardener",-6.08,-4.47,"bench"], ["student",-4.36,-4.2,"phone"],
	["valentina",5.577,-5.576,"counter"], ["courier",3.49,-4.524,"receipt"],
	["neighbour",10.16,-4.55,"phone"], ["student",16.18,-4.51,"receipt"],
	["retired",19.53,-4.563,""], ["gardener",25.765,-5.099,"bench"],
	["inspector",28.96,-5.635,"counter"], ["student",39.048,-4.562,"phone"],
	["courier",46.852,-5.682,"receipt"], ["neighbour",47.655,-5.79,"phone"],
	["valentina",54.913,-4.422,"counter"], ["foreman",57.968,-3.758,""],
]
var street: Ward
var camera: Camera3D
var sun: DirectionalLight3D
var marks: Marks
var cast: Array[Actor] = []
var audience: Array[Guest] = []
var boxes: Array[Node3D] = []
var briefcase: Node3D
var bills: Array[Node3D] = []
var face_value := .0
var calm := false
var _last_stage := -1
var _old_state := ""
var _shake := .0
var _swing := .0
var _frame := .0
var _mid := Vector3.ZERO


func build(run: Chase, reduced: bool, debt: int, shadows: bool = true) -> void:
	name = "Выездной отдел"
	calm = reduced
	air_and_sun(shadows)
	street = Ward.new()
	add_child(street)
	street.build(debt)
	marks = Marks.new(self)
	for i in Chase.CAST.size():
		var player := Actor.new()
		player.name = str(Chase.CAST[i][1])
		add_child(player)
		player.cast(i,street.paint)
		player.hide()
		cast.append(player)
	briefcase = Stock.satchel(self,street.paint)
	briefcase.hide()
	for i in 3:
		var note := Stock.copy(self,street.paint)
		note.hide()
		bills.append(note)
	_extras()
	pose(run,.0)
	camera.make_current()


func air_and_sun(shadows: bool) -> void:
	camera = Camera3D.new()
	camera.name = "Садовая"
	camera.near = .064
	camera.far = 114.
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var palette := ProceduralSkyMaterial.new()
	palette.sky_top_color = Color("#4484bc")
	palette.sky_horizon_color = Color("#ffe1b5")
	palette.ground_horizon_color = Color("#ffdfaa")
	palette.ground_bottom_color = Color("#925856")
	sky.sky_material = palette
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_sky_contribution = .0
	env.ambient_light_color = Color("#d6e5fc")
	env.ambient_light_energy = .352
	env.fog_enabled = true
	env.fog_density = .00235
	env.fog_light_color = Color("#ffdbb3")
	camera.environment = env
	add_child(camera)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-39.,-36.,.0)
	sun.light_color = Color("#ffe0b8")
	sun.light_energy = .674
	sun.shadow_enabled = shadows
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 32.
	sun.directional_shadow_split_1 = .58
	sun.shadow_bias = .063
	sun.shadow_normal_bias = .87
	add_child(sun)


func _extras() -> void:
	for i in EXTRA.size():
		var outfit: Array = EXTRA[i]
		var guest := Guest.new()
		guest.name = "Зритель №%d" % (i+1)
		add_child(guest)
		guest.setup(outfit[0])
		guest.batch_street_rig()
		guest.personality("arcade_office_"+str(i),clampi(25+i*4,21,64))
		guest.position = Vector3(outfit[1],0.,outfit[2])
		guest.rotation.y = PI+(.4 if i%2 else -.4)
		if outfit[3] in ["phone","receipt","counter"]:
			guest.hold("phone" if outfit[3]=="phone" else "receipt")
		if outfit[3]=="counter":
			guest.position.y = .163
		if outfit[3]=="bench":
			guest.set_meta("chair_heading",PI)
		guest.pose(.0,outfit[3]=="bench",1.)
		audience.append(guest)


func face(id: int, run: Chase) -> Node3D:
	if id>=0 and id<cast.size():
		return cast[id]
	if id==-2:
		if run.state=="printing":
			return audience[12]
		if run.stage==1:
			return audience[2]
		return audience[5] if run.stage==2 else audience[8]
	return null


func react(run: Chase, event: Dictionary) -> void:
	match str(event.kind):
		"clap":
			_shake = maxf(_shake,.044+.027*float(event.value))
		"ouch","tumble","landing","boss_arrives":
			_shake = .128
			_swing = .48
		"block","stamp","confetti":
			_shake = .078
		"phase":
			if event.state in ["director","printing"]:
				_swing = .0
	if event.kind in ["tumble","slip","spin","block","clear","confetti","pickup"]:
		for i in audience.size():
			var guest := audience[i]
			if absf(guest.position.x-run.hero.p.x)<11. and i%3!=2:
				guest.gesture("wave" if i%2 else "flinch")


func _crowd(run: Chase, dt: float) -> void:
	var target := cast[0].eye_target()
	if run.state=="director" or run.state=="printing" and run.age>2.12:
		target = cast[Chase.DIRECTOR].eye_target()
	for i in audience.size():
		var spectator := audience[i]
		var dist := spectator.position.x-_mid.x
		spectator.visible = absf(dist)<17.5
		if not spectator.visible:
			continue
		var local := to_local(target)-spectator.position
		var look := atan2(-local.x,-local.z)
		spectator.rotation.y = lerp_angle(spectator.rotation.y,look,minf(1.,dt*3.28))
		spectator.set_meta("look_at_point",target)
		spectator.pose(.0,EXTRA[i][3]=="bench",dt)


func pose(run: Chase, delta: float) -> void:
	var dt := minf(delta,.18)
	_frame += dt
	street.pose(run,dt,calm)
	var restored := run.stage!=_last_stage or run.state=="fight" and _old_state=="down"
	for actor in cast:
		actor.visible = false
	var focus := run.nearest()
	for person in run.people:
		var actor := cast[person.number]
		var due := person.wait>1.5 and person!=run.boss
		actor.visible = not due
		if not actor.visible:
			continue
		if person==run.hero and focus:
			actor.set_meta("look_at_point",to_global(focus.location()+Vector3.UP*1.56))
		elif person!=run.hero:
			actor.set_meta("look_at_point",to_global(run.hero.location()+Vector3.UP*1.54))
		elif actor.has_meta("look_at_point"):
			actor.remove_meta("look_at_point")
		actor.perform(person,run,.0 if restored else dt)
	_props(run)
	_purse(run)
	marks.draw(run,calm)
	_view(run,dt)
	_crowd(run,dt)
	_last_stage = run.stage
	_old_state = run.state


func _props(run: Chase) -> void:
	if run.stage!=_last_stage or boxes.size()>run.objects.size():
		for box in boxes:
			box.hide()
			box.queue_free()
		boxes.clear()
	while boxes.size()<run.objects.size():
		var obj := run.objects[boxes.size()]
		boxes.append(Stock.prop(self,street.paint,obj.kind))
	for i in boxes.size():
		var prop := run.objects[i]
		var node := boxes[i]
		node.visible = not prop.folded
		node.position = Vector3(prop.p.x,.0,prop.p.y)
		var flex := sin(prop.spring*34.)*prop.spring*.28 if not calm else .0
		node.rotation = Vector3(flex,prop.yaw,-.7*flex)
		if prop.kind=="mascot" and not calm:
			node.rotation.x += .044*sin(_frame*2.3)
			node.rotation.z += .043*cos(_frame*3.68)
		if prop.kind=="cart":
			node.rotation.y = atan2(prop.velocity.x*.49,1.)
		if prop.kind=="chair":
			node.rotation.z += clampf(prop.velocity.x,-5.,5.)*.022
	for i in bills.size():
		var note := bills[i]
		var p: Vector2 = Chase.PAPER[i]
		note.visible = run.stage==i+1 and not run.receipts[i] and not run.state in ["printing","director"]
		note.position = Vector3(p.x,.77 if calm else .77+.121*sin(_frame*3.22),p.y)
		note.rotation = Vector3(-.34,.0 if calm else sin(_frame*1.66)*.73,.153)


func _purse(run: Chase) -> void:
	briefcase.visible = run.stage==3
	if run.stage!=3:
		return
	match run.state:
		"grab":
			briefcase.position = Vector3(run.case_p.x,.534+run.case_y,run.case_p.y)
			briefcase.rotation = Vector3(.0,.31,run.case_angle)
		"carry":
			_attach(cast[0],1)
		"printing","complete":
			var u := smoothstep(.0,.67,run.age) if run.state!="complete" else 1.
			briefcase.rotation = Vector3(.0,.25*(1.-u),.0)
			briefcase.position = to_local(cast[0].palm(1)).lerp(street.tray.position+Vector3.UP*.476,u)
			briefcase.position.y += sin(PI*u)*.63
			# The copier rejects the case before accepting the signature.
			var drop := clampf((run.age-.919)/.83,.0,1.) if run.state!="complete" else 1.
			briefcase.position += Vector3(-.194*drop,1.86*drop-3.03*drop*drop,1.294*drop)
			briefcase.rotation.y += drop*(TAU-.41)
			briefcase.rotation.z += .51*sin(PI*drop)
		"down":
			if run.grip:
				briefcase.position = cast[0].position+Vector3(.69,.54,.08)
				briefcase.rotation = Vector3.ZERO
			else:
				_attach(cast[Chase.DIRECTOR],0)
		_:
			_attach(cast[Chase.DIRECTOR],0)


func _attach(who: Actor, hand: int) -> void:
	briefcase.position = to_local(who.palm(hand))
	briefcase.rotation.y = who.rotation.y+PI*.5
	briefcase.rotation.z = sin(_frame*6.36)*.108 if not calm else .0
	briefcase.rotation.x = -.12


func _view(run: Chase, dt: float) -> void:
	var ratio := get_viewport().get_visible_rect().size.aspect()
	var portrait := 1.-smoothstep(.56,1.26,ratio)
	var p := run.hero.p
	var seek := run.target()
	var chase := run.state in ["carry","passage"]
	var lead := clampf((seek.x-p.x)*.41,-1.91,1.91)
	var depth := p.y*.73+clampf((seek.y-p.y)*.28,-1.1,1.1)
	var focus := Vector3(p.x+lead,1.06-.17*portrait,depth)
	var reach := 8.58+minf(1.19,p.distance_to(seek)*.19)+(1.01 if chase else .0)
	var lens := lerpf(42.,67.,portrait)
	var y := lerpf(3.71,5.03,portrait)
	if run.state=="fight" and not calm:
		var close := (1.-smoothstep(1.61,5.36,p.distance_to(seek)))*(1.-portrait)
		reach -= 1.76*close
		lens -= 1.39*close
		y -= .52*close
	var over := Vector3(.38 if chase else -.63,y,reach)
	var transition := run.state!=_old_state
	if run.state=="arrival":
		var u := smoothstep(2.21,5.62,run.age)
		if calm:
			u = .38
		var speaker := run.reason=="lekha"
		focus = Vector3(-1.89,1.08,.26)
		over = Vector3(-1.77 if not speaker else 1.59,1.43,6.63).lerp(over,u)
	elif run.state=="director":
		var u := smoothstep(3.41,4.79,run.age)
		if calm:
			u = .42
		var intro := Vector3(35.48,1.53,-3.58).lerp(Vector3(34.76,1.2,-2.08),smoothstep(.32,2.38,run.age))
		var boom := Vector3(-1.106,1.22,5.32).lerp(Vector3(-1.78,.364,3.44),smoothstep(.0,3.22,run.age))
		focus = intro.lerp(focus,u)
		over = boom.lerp(over,u)
		lens = lerpf(44.+14.*portrait,lens,u)
	elif run.state=="printing":
		var u := .5 if calm else smoothstep(.36,2.83,run.age)
		focus = Vector3(55.427,1.392,-1.682).lerp(Vector3(54.62,1.357,-1.808),u)
		over = Vector3(-.584,1.34,6.081).lerp(Vector3(.071,.539,5.177),u)
		lens = lerpf(40.,65.,portrait)
	elif run.state=="down":
		focus = run.hero.location()+Vector3.UP*.61
		over = Vector3(-.15,1.84,5.05)
	if ratio<1.14:
		var min_width := 7.424 if run.state in ["fight","passage","carry","grab"] else 5.76
		var distance := min_width/(2.*maxf(.3,ratio)*tan(deg_to_rad(lens)*.5))
		if over.length()<distance:
			over = over.normalized()*distance
	if not calm:
		over += Vector3(.06*sin(_frame*1.38),.048*cos(_frame*1.71),.0)
		lens -= _swing*3.41
	var jump := _old_state=="" or transition and run.state in ["director","printing"]
	var slide := 1. if jump else 1.-exp(-dt*(9.4 if not calm else 7.6))
	_mid = _mid.lerp(focus,slide)
	face_value = lerpf(face_value,lens,slide)
	camera.position = camera.position.lerp(focus+over,slide)
	camera.fov = clampf(face_value,21.,76.)
	camera.look_at(to_global(_mid),Vector3.UP)
	if not calm and _shake>.001:
		camera.position += Vector3(_shake*sin(_frame*113.47),_shake*cos(_frame*102.71),.0)
		camera.rotate_object_local(Vector3.BACK,_shake*.135*sin(_frame*53.))
	_shake = move_toward(_shake,.0,dt*.97)
	_swing = move_toward(_swing,.0,dt*1.9)


func project(local: Vector3) -> Vector2:
	return camera.unproject_position(to_global(local))
