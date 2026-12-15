extends RefCounted

const Stage := preload("res://core/serial_field_stage.gd")
const Assignment := preload("res://sim/serial_assignment.gd")
const B := preload("res://world/brod/urban_mesh.gd")
const Landmarks := preload("res://core/correspondent/landmarks.gd")
const INK := Stage.INK
const RED := Stage.RED
const STEEL := Stage.STEEL
const GOLD := Stage.GOLD
const PAPER := Stage.PAPER
const WOOD := Stage.WOOD
var signs: Array[Node3D] = []
var _locals: Array[Node3D] = []
var _performed := -1
var _barrier: Node3D
var _alarm: Node3D
var _clearance := .0
var _crossing := false
var stage: Stage
var run: Assignment
var near := -1
var contacts := 0
var _marker: Array[Node3D] = []


func build(scene: Stage, _people: Array) -> void:
	stage = scene
	run = scene.run
	_local_signs()
	_extend()
	_citizens()
	for i in 2:
		var ring := stage._node(stage.root, Vector3.ZERO)
		_marker.append(ring)
		var b := B.new()
		for j in 20:
			var a := Vector3(cos(j*TAU/20.), .0, sin(j*TAU/20.)) * 1.50
			var d := Vector3(cos((j+.72)*TAU/20.), .0, sin((j+.72)*TAU/20.)) * 1.50
			b.rod(a,d,.052,Stage.TONES[i],B.BULB,5)
		b.finish(ring,stage.paint)


func reset() -> void:
	near = -1
	contacts = 0
	_performed = -1
	_clearance = .0
	_crossing = false


func advance(dt: float, axis: float) -> void:
	if run.mode==Assignment.ROAD and _clearance < .95 and run.stage!="ready":
		var pressed := run.brake
		var hold := run.x >= -6.78 and axis > .0
		if hold:
			if not _crossing:
				_crossing = true
				contacts += 1
			run.brake = true
		run.tick(dt,axis)
		run.brake = pressed
	else:
		run.tick(dt,axis)


func update(_dt: float, t: float, _done: float, reduced: bool) -> void:
	var where := run.x
	_react(t, reduced)
	if run.mode == Assignment.ROAD:
		_crosswalk(t,reduced)
	var radius := 1.36
	var z := .0
	var floor := .06
	match run.mode:
		Assignment.RIVER:
			radius = 1.68
			z = Stage.START_Z - Assignment.RUNWAY
			floor = .106
		Assignment.MAGNET:
			radius = run.reach()
			where = run.magnet_head()
			floor = .38
		Assignment.TRAY:
			radius = 1.57
			floor = .27
	near = run.zone(where, radius)
	for i in 2:
		var marker := _marker[i]
		var size := radius / 1.50
		marker.position = Vector3(run.target(i),floor,z)
		marker.scale = Vector3.ONE * size * (1. + (.0 if reduced or i!=near else .048*sin(t*6.)))
		marker.rotation.y = .0 if reduced else t*(1.25 if i==near else .3)


func _local_signs() -> void:
	for plate in stage.root.find_children("*","Label3D",true,false):
		if plate.text in [run.targets[0].to_upper(),run.targets[1].to_upper()]:
			plate.hide()
		elif plate.text=="БРОД":
			plate.text = "№ " + str(run.course+1)
		elif plate.text=="РАДИО КУНИС":
			plate.text = "СЦЕНА" if run.id=="olkhovka" else "ЗВУК"
		elif plate.text=="ВЫДАЧА":
			plate.text = str(Landmarks.ART[run.id])
	if run.mode in [Assignment.ROAD, Assignment.RIVER]:
		for i in 2:
			var x := run.target(i)
			var obj := Landmarks.build(stage.root,stage,i)
			signs.append(obj)
			if run.mode == Assignment.ROAD:
				obj.position = Vector3(x,.713,-3.31)
				obj.scale = Vector3.ONE*1.09
			else:
				obj.position = Vector3(x,.531,-6.34)
				obj.scale = Vector3.ONE*1.22


func _extend() -> void:
	var b := B.new()
	match run.mode:
		Assignment.ROAD:
			# The original close-up stopped at the edge of its frame. The
			# street camera can see behind either end on a wide phone.
			b.box(Vector3(0,-.55,-.65),Vector3(76.,.77,48.),B.TRACK,Stage.TRACK)
			b.box(Vector3(0,4.42,-13.7),Vector3(76.,10.65,1.4),B.PLASTER,Color("#97c4bf"))
			for s: float in [-1.,1.]:
				for j in 3:
					var x := s*(16.+j*4.38)
					b.box(Vector3(x,2.37,-7.91),Vector3(4.24,6.49,1.83),B.BRICK,Color("#b96c49") if j%2==0 else Color("#dcbb79"))
					for y: float in [1.51,4.05]:
						b.box(Vector3(x,y,-6.98),Vector3(2.52,1.69,.08),B.FLAT,Stage.CREAM,1.65)
					stage._tree(b,Vector3(x-.22,.0,-4.42),3.82+sin(x),run.prop=="cabin")
			for i in 2:
				var x := run.target(i)
				for j in 9:
					b.oval(Vector3(x-1.23+j*.307,2.747,-2.628),Vector3.ONE*.097,PAPER,B.BULB,7)
				b.box(Vector3(x,.735,-3.41),Vector3(2.20,.058,.825),B.METAL,STEEL)
			_roadblock()
		Assignment.RIVER:
			b.box(Vector3(0,-.43,-.18),Vector3(80.,.6,61.),B.SOLID,Stage.GRASS)
			for side: float in [-1.,1.]:
				for j in 8:
					var p := Vector3(side*(11.48+.6*sin(j)),0.,-7.3+j*2.12)
					stage._tree(b,p,3.82+.73*cos(j*5.14))
			# Keep the two working piers distinct from the open water.
			for i in 2:
				var x := run.target(i)
				for s: float in [-1.,1.]:
					b.rod(Vector3(x+s*1.54,.51,-6.1),Vector3(x+s*1.54,2.54,-6.1),.049,STEEL,B.METAL,9)
					b.oval(Vector3(x+s*1.54,2.58,-6.1),Vector3(.15,.172,.15),GOLD,B.BULB,8)
					b.box(Vector3(x+s*1.311,2.237,-6.1),Vector3(.46,.45,.057),B.CLOTH,Stage.TONES[i])
		_:
			b.box(Vector3(0.,-.36,3.8),Vector3(64.,.556,19.66),B.TIMBER,Stage.WARM)
			b.box(Vector3(0.,4.91,-5.56),Vector3(58.,12.22,1.29),B.BRICK,Stage.TEAL)
			b.box(Vector3(0.,8.65,-1.22),Vector3(36.,1.48,4.5),B.TIMBER,Stage.WOOD)
			for side: float in [-1.,1.]:
				for rail: float in [2.45,3.02]:
					b.rod(Vector3(side*5.75,rail,-1.664),Vector3(side*8.66,rail,-1.664),.057,STEEL,B.METAL,8)
				for j in 5:
					var x := side*(5.76+.725*j)
					b.rod(Vector3(x,.08,-1.66),Vector3(x,3.05,-1.66),.036,INK,B.METAL,8)
				if run.mode == Assignment.TRAY:
					var x := run.target(0) if signf(run.target(0))==side else run.target(1)
					b.box(Vector3(x,6.55,-.74),Vector3(2.62,.171,1.34),B.METAL,INK)
			_rack(b)
	b.finish(stage.root,stage.paint)


func _rack(b: B) -> void:
	var left := run.target(0)<0.
	var h := 3.73 if run.mode==Assignment.MAGNET else 3.33
	for i in 2:
		var x := -2.59 if (i==0)==left else 2.59
		var col: Color = Stage.TONES[i]
		b.box(Vector3(x,h,-3.711),Vector3(3.6,2.03,.12),B.METAL,INK)
		b.box(Vector3(x,h,-3.61),Vector3(3.40,1.84,.12),B.TIMBER,Stage.WOOD)
		for j in 7:
			b.box(Vector3(x-1.44+j*.481,h+.732,-3.498),Vector3(.212,.156,.072),B.SOLID,col)
		b.box(Vector3(x,h-.746,-3.457),Vector3(3.10,.15,.61),B.METAL,col)
		# The far shelf demonstrates both objects even before the first
		# parcel drops, which also makes the choices legible without text.
		var proof := Stage.Props.object(stage.root,stage.paint,run.prop,bool(i))
		proof.position = Vector3(x,h-.67,-3.35)
		proof.scale = Vector3.ONE*.96
		signs.append(proof)


func _citizens() -> void:
	var n := 0
	for resident in stage.actors:
		if resident.get_parent()!=stage.root or n>1:
			continue
		var i := 0 if (run.target(0)<.0)==(n==0) else 1
		var side := -1. if n==0 else 1.
		var x := run.target(i)
		match run.mode:
			Assignment.ROAD:
				resident.position = Vector3(x-side*1.72,.09,-2.637)
			Assignment.RIVER:
				resident.position = Vector3(x+side*.97,.524,-5.866)
				resident.scale = Vector3.ONE*1.15
			_:
				resident.position = Vector3(side*6.47,2.334,-2.235)
				resident.scale = Vector3.ONE*1.18
		_locals.append(resident)
		n+=1


func _react(t: float, reduced: bool) -> void:
	if _performed!=run.event:
		_performed = run.event
		for i in _locals.size():
			var person := _locals[i]
			var side := 0 if (run.target(0)<.0)==(i==0) else 1
			var motion := "point" if side==0 else "wave"
			var voice := "curious"
			if run.result>=0:
				motion = "wave" if run.result==0 else "shake"
				voice = "kind" if run.result==0 else "anger"
				if run.result!=side:
					motion = "nod" if run.result==0 else "shrug"
			elif run.event>0:
				match run.mode:
					Assignment.TRAY:
						motion = "give" if run.parcel()==side else "nod"
						if run.note.begins_with("Пролетело"):
							motion = "shrug"
					Assignment.RIVER:
						motion = "shake" if run.hits>0 else "wave"
					Assignment.MAGNET:
						motion = "receive" if run.picked==side else "point"
			person.call("gesture",motion)
			if run.event>0 and person.has_method("speaking"):
				person.call("speaking",.82,voice)
	if reduced:
		return
	for i in signs.size():
		var obj := signs[i]
		obj.rotation.y = .21*sin(t*.97+i*PI)
		if obj.name == "siren":
			obj.rotation.y = fmod(t*4.,TAU)


func _roadblock() -> void:
	# A real hinged crossing arm. The player can stop early and ask for
	# passage. The attendant will lift it on their own when the lane clears.
	var x := -4.296
	var b := B.new()
	var upper := 3.41 if run.prop=="cabin" else 1.22
	b.box(Vector3(x,upper*.5,-1.387),Vector3(.317,upper,.357),B.METAL,INK)
	b.box(Vector3(x,upper,-1.387),Vector3(.466,.58,.547),B.METAL,GOLD)
	_barrier = stage._node(stage.root,Vector3(x,upper,-1.35))
	var arm := B.new()
	for i in 10:
		arm.box(Vector3(0.,0.,i*.25+.125),Vector3(.105,.116,.253),B.METAL,Stage.RED if i%2 else Stage.PAPER)
	arm.finish(_barrier,stage.paint)
	_alarm=stage._node(stage.root,Vector3(x,upper+.42,-1.385))
	var lens := B.new()
	lens.oval(Vector3.ZERO,Vector3.ONE*.263,Stage.TOMATO,B.BULB,12)
	lens.finish(_alarm,stage.paint)
	b.finish(stage.root,stage.paint)


func _crosswalk(t: float, reduced: bool) -> void:
	var f := 1. if run.brake and not _crossing else smoothstep(.46,1.22,run.elapsed)
	_clearance = maxf(_clearance,f)
	_barrier.rotation.x = -_clearance*PI*.506
	_alarm.visible = _clearance < .95 and (reduced or sin(t*7.)>.0)
