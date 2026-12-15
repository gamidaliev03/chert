extends RefCounted

const Stage := preload("res://core/serial_field_stage.gd")
const Assignment := preload("res://sim/serial_assignment.gd")
const INK := Color("#09252e")
const SHADOW := Color("#02191fcf")
const DEEP := Color("#031619")
const PAPER := Color("#fff1ce")
const ORANGE := Color("#ffc451")
const EDGE := Color("#86afaa")
const COOL := Color("#77ebcd")
const HOT := Color("#ff9161")
const TONES := [COOL,HOT]
const WORD := {"road":"Тормоз", "river":"Весло", "magnet":"Захват", "tray":"Стоп"}
const ICON := {"road":"brake", "river":"oar", "magnet":"magnet", "tray":"tray"}
const MOVE := {"road":"К площадке", "river":"К причалу", "magnet":"К предмету", "tray":"Подставь поднос"}
var _canvas := Vector2.ZERO
var _unit := 1.
var _time := .0
var _calm := false
var _touch := false


func layout(canvas: Vector2) -> Dictionary:
	_canvas = canvas
	var w := canvas.x
	var y := canvas.y-97.
	return {
		"back": Rect2(w-88.,20.,66.,56.),
		"pause": Rect2(w-164.,20.,66.,56.),
		"left": Rect2(24.,y,140.,76.),
		"right": Rect2(175.,y,140.,76.),
		"action": Rect2(w-270.,y,248.,76.),
	}


func paint(view, t: float, axis: float, paused: bool, touch: bool, reduced: bool) -> void:
	_time = t
	_calm = reduced or paused
	_unit = view._unit
	_touch = touch
	var task: Assignment = view.run
	var at_end := task.result >= 0
	_header(view, task)
	_buttons(view,task,axis)
	if at_end:
		_finished(view,task)
	else:
		for i in 2:
			_tag(view,task,i)
		_sight(view,task)
		_cue(view,task)
	if not paused:
		_coach(view,task,axis)
	if paused:
		view.draw_rect(Rect2(Vector2.ZERO,_canvas),Color("#02191fbc"))
		var box := Rect2(_canvas*.5-Vector2(173,69),Vector2(346,138))
		view._plate(box,INK,22,EDGE)
		_icon(view,"play",box.get_center()-Vector2(0,26),24.,ORANGE)
		view._label("Продолжить", Rect2(box.position+Vector2(7,78),Vector2(332,44)),27,PAPER,true)


func _coach(v, task: Assignment, axis: float) -> void:
	# A repeated, silent demonstration. It points at actual controls,
	# never selects a moral outcome and yields immediately to player input.
	if _calm or absf(axis)>.12 or not v._held.is_empty() or not v._pointer.is_empty():
		return
	var quiet: float = _time-v._last_input
	if quiet<1.95 or task.stage in ["down","up"]:
		return
	var button := "action"
	if task.result<0:
		var near := int(v.detail.near)
		var can_brake := near>=0
		if task.mode==Assignment.RIVER:
			can_brake = near>=0 and task.progress>Assignment.RUNWAY-1.3
		elif task.mode==Assignment.TRAY:
			can_brake = absf(task.x-task.target(task.parcel()))<1.34
		if not can_brake:
			var side := floori((quiet-1.95)/2.15)%2
			var where := task.target(side)
			if task.mode==Assignment.TRAY:
				where = task.target(task.parcel())
			button = "left" if where<task.x else "right"
	var beat := fmod(quiet-1.95,2.15)
	if beat>1.24:
		return
	var pulse := sin(PI*beat/1.24)
	var zone: Rect2 = v._zones[button]
	var p := Vector2(zone.end.x-12.,zone.position.y+7.-11.*absf(sin(beat*PI*1.9)))
	v.draw_circle(p,23.*pulse,INK)
	v.draw_arc(p,22.*pulse,.0,TAU,22,PAPER,2.,true)
	if pulse>.61:
		v.draw_line(p+Vector2(-3.,4.),p+Vector2(-3.,-12.),PAPER,5.,true)
		v.draw_line(p+Vector2(-2.,8.),p+Vector2(-12.,-.5),PAPER,4.,true)
		v.draw_circle(p+Vector2(2.,5.),8.5,PAPER)
		for j in 3:
			v.draw_line(p+Vector2(1.+j*4.,6.),p+Vector2(1.+j*4.,-5.+j*2.),PAPER,4.,true)


func _header(v, task: Assignment) -> void:
	var done := task.result >= 0
	var box := Rect2(22.,18.,385.,79.)
	v._plate(box,SHADOW,18)
	v._plate(Rect2(30.,26.,63.,63.),COOL if task.result!=1 else HOT,13)
	if DisplayServer.get_name() != "headless":
		v.draw_texture_rect(v.stage.view.get_texture(),Rect2(30.,26.,63.,63.),false)
	var accent: Color = TONES[task.result] if done else COOL
	v._label(v._town.to_upper(),Rect2(108,25,275,25),15,accent,true,HORIZONTAL_ALIGNMENT_LEFT)
	v._label(task.title,Rect2(108,46,281,39),22,PAPER,true,HORIZONTAL_ALIGNMENT_LEFT)
	var watch := Rect2(_canvas.x-304.,20.,130.,56.)
	v._plate(watch,SHADOW,16)
	var dot := watch.position+Vector2(22.,28.)
	v.draw_circle(dot,6.,HOT if not done else COOL)
	if not done and not _calm:
		v.draw_arc(dot,9.+1.6*sin(_time*4.),0.,TAU,22,Color("#ff916181"),1.5,true)
	var seconds := int(task.elapsed)
	v._label("%02d:%02d" % [floori(seconds / 60.),seconds%60],Rect2(watch.position+Vector2(34,3),Vector2(88,50)),25,PAPER,true)
	for id: String in ["back","pause"]:
		var card: Rect2 = v._zones[id]
		v._plate(card,INK if v._hover==id else SHADOW,16)
		_icon(v,"x" if id=="back" else "pause",card.get_center(),16.,PAPER)


func _tag(v, task: Assignment, i: int) -> void:
	var anchor := Vector3(task.target(i),.0,.0)
	match task.mode:
		Assignment.ROAD:
			anchor += Vector3(.0,3.89,-2.64)
		Assignment.RIVER:
			anchor += Vector3(.0,2.24,-5.25)
		Assignment.MAGNET:
			anchor += Vector3(.0,2.12,.18)
		Assignment.TRAY:
			anchor = Vector3(signf(task.target(i))*6.24,4.73,-2.31)
	var pin: Vector2 = v.location.project(anchor) / _unit
	var accent: Color = TONES[i]
	var label: String = task.targets[i]
	var width := clampf(float(v._bold.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x)+65.,128.,226.)
	var y := clampf(pin.y-17.,118.,_canvas.y-193.)
	var hi := int(v.detail.near)==i
	if task.mode == Assignment.RIVER:
		hi = hi and task.progress > Assignment.RUNWAY-1.2
	var box := Rect2(clampf(pin.x-width*.5,16.,_canvas.x-width-16.),y-19.,width,42.)
	var fill := accent if hi else SHADOW
	var ink := DEEP if hi else PAPER
	v._plate(box,fill,14,accent if not hi else PAPER)
	var c := box.position+Vector2(22,21)
	v.draw_circle(c,13.75,INK if hi else accent)
	_icon(v,"check" if i==0 else "trick",c,9.5,accent if hi else INK)
	v._label(label,Rect2(box.position+Vector2(42,0),box.size-Vector2(51,0)),19,ink,true)
	var tail := Vector2(box.get_center().x,box.end.y+3.)
	var float_y := .0 if _calm else 3.*sin(_time*4.+i)
	var point := tail + Vector2(0.,float_y)
	v.draw_colored_polygon(PackedVector2Array([point+Vector2(-8,0),point+Vector2(8,0),point+Vector2(0,10)]),accent)
	if task.mode==Assignment.TRAY:
		for j in 2:
			var mark := tail+Vector2(-64.+j*19.,13.)
			v.draw_circle(mark,7.,INK)
			v.draw_circle(mark,5.,accent if task.score[i]>j else EDGE.darkened(.42))


func _sight(v, task: Assignment) -> void:
	if task.mode == Assignment.MAGNET:
		var upper: Vector2 = v.location.project(v.stage.magnet.position - Vector3.UP*.46) / _unit
		var lower: Vector2 = v.location.project(Vector3(task.magnet_head(),.54,.0)) / _unit
		if upper.distance_to(lower)>22.:
			v.draw_dashed_line(upper,lower,Color("#fff9ddcf"),2.,7.,true,true)
		var near := int(v.detail.near)
		var tint: Color = TONES[near] if near>=0 else ORANGE
		v.draw_arc(lower,16.,0.,TAU,24,tint,3.,true)
	elif task.mode == Assignment.TRAY:
		var p: Vector2 = v.location.project(Vector3(task.item_x(),.76,.0)) / _unit
		var q: Vector2 = v.location.project(Vector3(task.item_x(),task.item_height()+.62,.0)) / _unit
		if p.distance_to(q)>21.:
			v.draw_dashed_line(q,p,Color("#fff9dd89"),2.,8.,true,true)
		v.draw_arc(p,17.,.12,PI-.12,16,TONES[task.parcel()],4.,true)


func _buttons(v, task: Assignment, axis: float) -> void:
	var done := task.result >= 0
	var hot := v._held.values().has("action") as bool
	for i in 2:
		var key := "left" if i==0 else "right"
		var b: Rect2 = v._zones[key]
		var live := not done and ((i==0 and axis<-.2) or (i==1 and axis>.2))
		var ink := DEEP if live else PAPER
		v._plate(b, COOL if live else SHADOW,19,COOL if v._hover==key else EDGE)
		var centre := b.get_center()
		if done:
			_icon(v,"retry" if i==0 else "x",centre+Vector2(-37,0),16.,ink)
			v._label("Ещё" if i==0 else "Назад",Rect2(b.position+Vector2(54,5),Vector2(72,66)),21,ink,true)
		else:
			_icon(v,key,centre+Vector2(.0 if _touch else 17.,0.),23.,ink)
			if not _touch:
				v._label("A" if i==0 else "D",Rect2(b.position+Vector2(18,13),Vector2(32,50)),23,ink,true)
	var action: Rect2 = v._zones.action
	var bright: bool = done or v.detail.near >= 0 or v._hover == "action"
	var color: Color = COOL if done and task.result == 0 else (HOT if done else ORANGE)
	if bright and not _calm:
		v._plate(action.grow(5.),Color("#fff0b84d"),23)
	v._plate(action,color.darkened(.16) if hot else color,19,PAPER if bright else ORANGE)
	_icon(v,"check" if done else ICON[task.mode],action.position+Vector2(42.,38.),22.,DEEP)
	var label: String = "В номер" if done else WORD[task.mode]
	v._label(label,Rect2(action.position+Vector2(74,2),Vector2(156.,72. if _touch else 41.)),25,DEEP,true)
	if not _touch:
		v._label("E   /   ПРОБЕЛ",Rect2(action.position+Vector2(74,37),Vector2(156,30)),15,INK,true)
	if task.timer > .0 and task.mode in [Assignment.ROAD, Assignment.RIVER]:
		var progress := task.timer / (.46 if task.mode==Assignment.ROAD else .32)
		v.draw_arc(action.position+Vector2(42.,38.),29.,-PI*.5,-PI*.5+TAU*minf(progress,1.),36,DEEP,4.,true)


func _cue(v, task: Assignment) -> void:
	var centre := Vector2(_canvas.x*.5+20.,_canvas.y-58.)
	var cue := str(MOVE[task.mode])
	var shape := "move"
	if task.stage != "ready":
		if task.note_left > .0:
			cue = task.note
		elif v.detail.near >= 0:
			cue = "Держи тормоз" if task.mode == Assignment.ROAD else str(WORD[task.mode])
			shape = str(ICON[task.mode])
		elif task.mode == Assignment.RIVER and task.progress < 6.5:
			cue = "Обойди буйки"
	if task.stage in ["down","up"]:
		cue = "Захват"
		shape = "magnet"
	if task.mode==Assignment.ROAD and v.detail._crossing and v.detail._clearance < .95:
		cue = "Шлагбаум"
		shape = "brake"
	var box := Rect2(centre-Vector2(146.,25.),Vector2(292.,50.))
	v._plate(box,SHADOW,17)
	_icon(v,shape,box.position+Vector2(31,25),15.,COOL)
	v._label(cue,Rect2(box.position+Vector2(53,1),Vector2(225.,47.)),20,PAPER,true)


func _finished(v, task: Assignment) -> void:
	var c := _canvas*.5
	var box := Rect2(c.x-260.,_canvas.y-208.,520.,83.)
	v._plate(box,SHADOW,21,TONES[task.result])
	var dot := box.position+Vector2(45.,41.5)
	v.draw_circle(dot,26.,TONES[task.result])
	_icon(v,"check" if task.result==0 else "trick",dot,17.,INK)
	v._label(task.targets[task.result],Rect2(box.position+Vector2(88.,5.),Vector2(413.,39.)),26,PAPER,true,HORIZONTAL_ALIGNMENT_LEFT)
	v._label("Дело сделано" if task.result==0 else "Проделку заметили",Rect2(box.position+Vector2(88.,40.),Vector2(413.,34.)),19,TONES[task.result],true,HORIZONTAL_ALIGNMENT_LEFT)


func _icon(v, kind: String, c: Vector2, r: float, ink: Color) -> void:
	var line := maxf(2.,r*.175)
	match kind:
		"play":
			v.draw_colored_polygon(PackedVector2Array([c+Vector2(-.59,-.86)*r,c+Vector2(1.,0.)*r,c+Vector2(-.59,.86)*r]),ink)
		"check":
			v.draw_polyline(PackedVector2Array([c+Vector2(-.77,.03)*r,c+Vector2(-.2,.57)*r,c+Vector2(.84,-.61)*r]),ink,line*1.33,true)
		"trick":
			v.draw_polyline(PackedVector2Array([c+Vector2(.54,-.87)*r,c+Vector2(-.46,.02)*r,c+Vector2(.21,.11)*r,c+Vector2(-.47,.86)*r]),ink,line*1.5,true)
		"x":
			for k: float in [-1.,1.]:
				var d := Vector2(k*.68,.68)*r
				v.draw_line(c-d,c+d,ink,line,true)
		"pause", "brake":
			for k: float in [-1.,1.]:
				var u := c+Vector2(k*.27*r,0.)
				v.draw_line(u-Vector2(0.,r*.53),u+Vector2(0.,r*.53),ink,line*1.4,true)
			if kind == "brake":
				v.draw_arc(c,r*.88,.0,TAU,30,ink,line,true)
		"retry":
			v.draw_arc(c,r*.78,-.78,4.2,25,ink,line,true)
			v.draw_polyline(PackedVector2Array([c+Vector2(-.77,-.11)*r,c+Vector2(-.4,-.74)*r,c+Vector2(.18,-.49)*r]),ink,line,true)
		"magnet":
			v.draw_arc(c,r*.66,.0,PI,20,ink,line*1.5,true)
			for side: float in [-1.,1.]:
				var p := c+Vector2(side*r*.66,0.)
				v.draw_line(p,p-Vector2(0.,r*.78),ink,line*1.5,true)
		"tray":
			v.draw_polyline(PackedVector2Array([c+Vector2(-.9,.13)*r,c+Vector2(-.68,.54)*r,c+Vector2(.68,.54)*r,c+Vector2(.9,.13)*r]),ink,line,true)
			v.draw_circle(c-Vector2(.0,.34*r),.28*r,ink)
		"oar":
			v.draw_line(c+Vector2(.61,-.89)*r,c+Vector2(-.5,.59)*r,ink,line,true)
			v.draw_line(c+Vector2(-.18,.12)*r,c+Vector2(-.67,.84)*r,ink,line*2.61,true)
		_:
			v.draw_line(c-Vector2(r,0.),c+Vector2(r,0.),ink,line,true)
			for sign_x: float in [-1.,1.]:
				if (kind=="left" and sign_x>0.) or (kind=="right" and sign_x<0.):
					continue
				for sign_y: float in [-1.,1.]:
					v.draw_line(c+Vector2(r*sign_x,0.),c+Vector2(.44*sign_x,.56*sign_y)*r,ink,line,true)
