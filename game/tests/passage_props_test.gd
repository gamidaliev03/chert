extends SceneTree

const P := preload("res://core/passage/props.gd")
const Plan := preload("res://core/passage/plan.gd")
const Rig := preload("res://core/passage/rig.gd")
const Motion := preload("res://core/passage/motion.gd")
const Guest := preload("res://tests/passage_motion_test.gd")
var objects := {}
var failures := 0
var pieces := 0
var frames := 0
var actions := 0
var top := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var space := Node3D.new()
	root.add_child(space)
	for variant: String in Plan.CARDS:
		var option := Plan._option(Plan.CARDS[variant],variant,"")
		var plan := {"id":"reckoning" if variant=="blame" else "invite","routes":false,"evidence":"phone"}
		_visit(space,plan,option)
		if failures:
			break
		await process_frame
	var routes := {"id":"routes","routes":true,"choices":[]}
	for key: String in Plan.LOCATIONS:
		routes.choices.append(Plan._option([key,Plan.LOCATIONS[key],"route",1,0],key,""))
	for option: Dictionary in routes.choices:
		_visit(space,routes,option)
		await process_frame
	space.queue_free()
	await process_frame
	print("Предметы · действий %d · видов предметов %d · %d мешей · максимум в кадре %d · %d кадров" % [actions,objects.size(),pieces,top,frames])
	quit(failures)


func _visit(parent: Node3D, plan: Dictionary, option: Dictionary) -> void:
	var stage := Rig.new()
	stage.make(parent,plan,option,false)
	objects[option.prop]=true
	actions+=1
	var count := stage.root.find_children("*","MeshInstance3D",true,false).size()
	pieces+=count
	top=maxi(count,top)
	var pieces_of_item := stage.item.find_children("*","MeshInstance3D",true,false).size()
	if pieces_of_item==0:
		_fail("Пустая модель "+option.prop)
	stage.preview(.33)
	var m := Motion.new()
	m.setup(option)
	for frame in 500:
		var gesture := Guest.drive(m)
		m.button(gesture.y>.5)
		m.tick(1./30.,gesture.x)
		stage.play(m,1./30.,.0)
		frames+=1
		if not stage.focus.is_finite() or not stage.left.is_finite() or not stage.right.is_finite():
			_fail("Не удалось получить координаты "+option.verb)
		if m.result:
			break
	if not m.result:
		_fail("Не выполнено "+option.verb)
	for j in 5:
		stage.play(m,.12,.12*(j+1))
	if not stage._reward.visible:
		_fail("Не показано последствие "+option.verb)
	stage.release()


func _fail(message: String) -> void:
	failures+=1
	push_error(message)
