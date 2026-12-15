extends Control

## Play with the original cast at the actual counter. Their ledgers,
## article choices, optional helpers and accessible numbered commands are
## the same ones used by the underlying conversation.
const Issue := preload("res://core/correspondent/issue.gd")
const Parcel := preload("res://core/correspondent/parcel.gd")
const Hands := preload("res://core/correspondent/hands.gd")
const Board := preload("res://core/correspondent/board.gd")
const FONT := preload("res://ui/fonts/GolosText.ttf")
const INK := Board.INK
const DARK := Board.SHADOW
const PAPER := Board.PAPER
const MINT := Board.COOL
const ORANGE := Board.ORANGE
const HOT := Board.HOT
const STEP := .96
var phase := ""
var target := ""
var handover := false
var _serial
var _game
var _actor: Node3D
var _hero: Node3D
var _job := {}
var _title := ""
var _who := ""
var _line := ""
var _rows := []
var _key := ""
var _verbs := []
var _previous := {}
var _props := []
var _space: Node3D
var _item: Node3D
var _cash: Node3D
var _far := 2.4
var _frame_at := Vector3.ZERO
var _closing := false
var _choice := 0
var _time := 0.
var _delay := 0.
var _focused := true
var _auto := false
var _impact := false
var _can_keep := false
var _drag := ""
var _down := Vector2.ZERO
var _drag_at := Vector2.ZERO
var _drop := Vector3.INF
var _hover := ""
var _promise := ""
var _photo := {}
var _icon := Board.new()
var _font: FontVariation
var _buttons := {}
var _unit := 1.
var _canvas := Vector2.ZERO
var _styles := {}
var _reduced := false


func enter(serial, site: Dictionary, person: Node3D, who: String, line: String, rows: Array) -> void:
	_serial = serial
	_game = serial.game
	_actor = person
	_hero = _game.player.visual
	target = str(site.town)
	_job = serial.tour.data.jobs[target]
	phase = str(_job.phase)
	_rows = rows
	_key = serial.rules.stamp()
	for option: Array in serial.tour.menu().rows:
		_verbs.append(str(option[0]))
	_can_keep = "keep" in _verbs
	_title = serial._chapter_line()
	_who = who
	_line = line
	_reduced = bool(_game.hud.reduced)
	_auto = phase == "show" and _game.get_meta("newspaper_return","") != _key
	if _game.has_meta("newspaper_return"):
		_game.remove_meta("newspaper_return")
	name = "CorrespondentExchange"
	var quick := []
	for j in rows.size():
		quick.append([rows[j][0],_take_now.bind(j)])
	# The conversation camera normally turns the player as soon as it opens.
	var walking := _hero.global_transform
	_game._open("serial_talk",_title,_who,_line,quick)
	_game.mode = "correspondent"
	for sibling in _game.hud.overlay.get_children():
		if sibling is CanvasItem:
			sibling.hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = FontVariation.new()
	_font.base_font = FONT
	_font.variation_embolden = .73
	_game.hud.overlay.add_child(self)
	resized.connect(_layout)
	_layout()
	_stage(walking)
	_play(0.)
	_game.sound.cue("latch",-23.)


func _stage(walking: Transform3D) -> void:
	var lens: Camera3D = _game.camera
	_previous = {"hero":walking, "actor":_actor.global_transform,
		"fov":lens.fov, "camera":lens.global_transform, "near":lens.near,
		"hero_eye":_hero.get_meta("look_at_point", Vector3.INF), "actor_eye":_actor.get_meta("look_at_point", Vector3.INF)}
	var avg := (_hero.global_position+_actor.global_position)*.5
	var axis := _actor.global_position - _hero.global_position
	axis.y = .0
	if axis.length_squared() < .005:
		axis = Vector3.RIGHT
	axis = axis.normalized()
	_frame_at = avg + Vector3.UP*1.171
	var nearby := _serial.cast.cast.values() as Array
	var neighbours = _serial.story.street_people
	if is_instance_valid(neighbours):
		# Keep transient street chatter out of this tighter camera shot.
		var bubble := neighbours.get("_bubble") as Label3D
		if is_instance_valid(bubble) and bubble.visible:
			_props.append(bubble)
			bubble.hide()
		for profile: Dictionary in neighbours.actors.values():
			var walker := profile.get("actor") as Node3D
			if is_instance_valid(walker) and walker.is_visible_in_tree() and walker.global_position.distance_squared_to(avg)<20.:
				nearby.append(walker)
	var best := -100.
	var bearing := Vector3.FORWARD
	for offset: float in [.0,PI,-.72,.72,2.43,-2.43,1.57,-1.57]:
		var normal := axis.cross(Vector3.UP).rotated(Vector3.UP,offset)
		var towards := (normal+Vector3.UP*.125).normalized()
		var where: Vector3 = _game._camera_end(_frame_at,_frame_at+towards*2.65)
		var available := _frame_at.distance_to(where)
		var merit := available-.095*absf(offset)
		for witness: Node3D in nearby:
			if witness == _actor or not is_instance_valid(witness) or not witness.is_inside_tree():
				continue
			var gap := witness.global_position - avg
			var depth := gap.dot(normal)
			if depth > -.16 and depth < available+.15 and absf(gap.dot(normal.cross(Vector3.UP))) < 1.13:
				merit-=2.
		if merit > best:
			best = merit
			bearing = normal
			_far = maxf(1.01,available)
	_space = Node3D.new()
	_space.name = "NewspaperExchange"
	_game.add_child(_space)
	_space.top_level = true
	_space.global_transform = Transform3D(Basis(Vector3.UP.cross(bearing),Vector3.UP,bearing),avg)
	for i in 2:
		var figure := _hero if i==0 else _actor
		var side := -1. if i==0 else 1.
		var forward := Vector3(.988*side,.0,-.154).normalized()
		var standing := Basis.looking_at(-forward,Vector3.UP)
		var old_scale := figure.global_basis.get_scale()
		figure.global_basis = _space.global_basis * standing * Basis.from_scale(old_scale)
		figure.global_position = _space.to_global(Vector3(side*.553,.0,.0))
		var prop := figure.find_child("HeldProp",true,false)
		if prop and prop.visible:
			_props.append(prop)
			prop.hide()
	_item = Parcel.make(_space,target,"paper" if phase in ["credit","deal"] else "")
	if phase in ["credit","deal"]:
		_cash = Parcel.make(_space,target,"wallet")
		_cash.position = Vector3(-.24,1.08,.229)
		_cash.rotation = Vector3(-.32,.28,.0)
	lens.near = minf(.071,lens.near)
	_actor.call("gesture","give" if phase=="desk" else "receive")
	_hero.call("gesture","receive" if phase=="desk" else "give")
	_look()


func _look() -> void:
	for pair in [[_hero,_actor],[_actor,_hero]]:
		if pair[1].has_method("eye_target"):
			var point: Vector3 = pair[1].call("eye_target")
			if handover and is_instance_valid(_item):
				var watch := .68*sin(PI*clampf(_delay/STEP,.0,1.))
				point = point.lerp(_item.global_position,watch)
			pair[0].set_meta("look_at_point",point)


func _play(dt: float) -> void:
	var progress := clampf(_delay / STEP, .0, 1.)
	var tick := smoothstep(.08,.72,progress)
	var bob := .0 if _reduced else .014*sin(_time*2.81)
	var grip := Parcel.grip(target,1.) if not _cash else Vector3(.084,-.091,-.017)
	var keep := _promise=="keep" or (not handover and _can_keep and _choice==1)
	var item_at := Vector3(.0,1.214+bob-maxf(.0,grip.y)*.68,.256)
	match phase:
		"desk":
			item_at.x = lerpf(.22,-.29,tick)
		"return":
			item_at.x = lerpf(-.196, -.534 if keep else .27,tick)
			if keep:
				item_at.y -= tick*.43
				item_at.z -= tick*.15
		"show":
			item_at.x = -.24 + .12*tick
			item_at.y += .145*tick
		"credit","deal":
			item_at.x = .179+tick*.28
			item_at.y += tick*.175
			_cash.position.y = 1.079 + .179*sin(tick*PI)
	if not _drag.is_empty():
		var span := (_drag_at-_down)*.0028
		item_at.x = clampf(item_at.x+span.x,-.344,.344)
		item_at.y += clampf(-span.y,-.158,.172)
	elif handover and _drop.is_finite():
		item_at = _drop.lerp(item_at,smoothstep(.0,.52,progress))
	_item.position = item_at
	_item.rotation = Vector3(-.1+3.*bob,-.18*signf(item_at.x) + 2.*bob,.08*signf(item_at.x))
	var face := _space.to_global(Vector3(.0,1.233,.0))
	var angle := -.096*sin(progress*PI) if not _reduced else .0
	var lens: Camera3D = _game.camera
	var span := maxf(1.88,3.19/maxf(.52,_canvas.aspect()))
	var span_near := span*(1.+angle)
	lens.fov = clampf(rad_to_deg(2.*atan(span_near/(2.*_far))),31.,103.)
	lens.global_position = _frame_at + (_space.global_basis.z+Vector3.UP*.125).normalized()*_far
	lens.look_at(face)
	_look()
	for i in 2:
		var figure := _hero if i==0 else _actor
		var side := -1. if i==0 else 1.
		var hand: Vector3 = _item.transform*(grip*Vector3(side,1.,1.))
		if _cash and i==0:
			hand = _cash.position+Vector3(-.067,-.087,.0)
		hand.x = minf(-.014,hand.x) if i==0 else maxf(.014,hand.x)
		if handover and keep and i==1:
			hand += Vector3(.30,-.095,.0)*tick
		if i==1 and phase=="show":
			hand = Vector3(.14,1.185,.156)
		if i==0 and phase=="desk":
			hand = Vector3(-.122,.99,.27).lerp(hand,maxf(.7 if not _drag.is_empty() else .0,smoothstep(.0,.42,progress)))
		if i==1 and phase=="return":
			hand = Vector3(.183,1.029,.248).lerp(hand,maxf(.7 if not _drag.is_empty() else .0,smoothstep(.0,.42,progress)))
		_pose(figure,hand,dt)
	if handover and not _impact and progress >= .46:
		_impact = true
		_reaction()


func _pose(person: Node3D, at: Vector3, dt: float) -> void:
	person.call("pose",.0,false,dt)
	var arms: Array = person.get("_arms")
	var elbows: Array = person.get("_elbows")
	if arms.size()<2 or elbows.size()<2:
		return
	var up := _space.global_basis.z
	var which := 0 if arms[0].global_position.dot(up) > arms[1].global_position.dot(up) else 1
	Hands.reach(person,which,arms[which],elbows[which],_space.to_global(at))
	if person.has_method("_sync_pose") and person.get("_skeleton")!=null:
		person.call("_sync_pose")


func _reaction() -> void:
	if phase in ["return","credit","deal"]:
		_photo = Issue.collect(_serial,self,target,true)
	var wrong := _promise in ["keep","credit","trick"]
	var upset: bool = wrong or (_promise=="return" and _job.latest=="trick")
	var sound := "flip" if wrong else "choose"
	if _promise=="return" and not upset and not _job.paid:
		sound = "earn"
	elif _promise=="take" and str(Parcel.MODES[target]) in ["keys","pan","magnet"]:
		sound = "latch"
	_game.sound.cue(sound,-17.)
	_actor.call("gesture","shake" if upset else "nod")
	if _actor.has_method("speaking"):
		_actor.call("speaking",.72,"anger" if wrong else ("curious" if upset else "kind"))
	_hero.call("gesture","shrug" if wrong else "nod")
	for resident: Node3D in _serial.cast.cast.values():
		if resident!=_actor and is_instance_valid(resident):
			resident.call("gesture","shrug" if upset else "wave")


func _process(delta: float) -> void:
	if _closing or not _focused:
		return
	if not _present():
		_leave()
		return
	var dt := minf(delta,.113)
	_time += dt
	if handover:
		_delay += dt
		if _delay >= STEP:
			_take_now(_choice)
			return
	elif _auto and _time>1.02:
		_take_now(0)
		return
	_play(dt)
	queue_redraw()


func _present() -> bool:
	return is_instance_valid(_actor) and is_instance_valid(_hero) and _serial!=null and _key==_serial.rules.stamp() and _game.mode=="correspondent" and _game.panel=="serial_talk"


func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_focused = false
		_drag = ""
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN:
		_focused = true


func _begin(index: int) -> void:
	if _closing or handover or index < 0 or index >= _rows.size():
		return
	if phase=="show" or index>=_verbs.size() or _reduced:
		_take_now(index)
		return
	_choice = index
	_promise = str(_verbs[index])
	_drop = _item.position
	_drag = ""
	handover = true
	_delay = 0.
	_auto = false
	_hero.call("gesture","receive" if phase=="desk" else "give")
	_game.sound.cue("latch",-22.)


func _take_now(index: int) -> void:
	if _closing or index < 0 or index >= _rows.size():
		return
	var callback: Callable = _rows[index][1]
	var valid := _present()
	var serial = _serial
	var game = _game
	var publication := valid and phase in ["return","credit","deal"] and index<_verbs.size()
	var before := int(serial.rules.cash()) if publication else 0
	var capture := _photo if not _photo.is_empty() else (Issue.collect(serial,self,target,false) if publication else {})
	var action := str(_verbs[index]) if publication else ""
	_release()
	if valid and callback.is_valid():
		callback.call()
		if publication and is_instance_valid(game) and game.panel in ["serial_published","serial_refusal"]:
			Issue.new().show_issue(serial,target,action,before,capture)
	elif _game and _game.mode=="modal" and _game.panel=="serial_talk":
		_game._close()


func _leave() -> void:
	if _closing:
		return
	_release()
	if is_instance_valid(_game) and _game.mode=="modal" and _game.panel=="serial_talk":
		_game._close()


func _details() -> void:
	if _closing or not _present():
		return
	_release()
	_game._open("serial_talk",_title,_who,_line,_rows)


func _release() -> void:
	if _closing:
		return
	_closing = true
	set_process(false)
	set_process_input(false)
	if is_instance_valid(_space):
		_space.hide()
		_space.queue_free()
	for prop: Node3D in _props:
		if is_instance_valid(prop):
			prop.show()
	if not is_instance_valid(_game):
		return
	if _game.mode=="correspondent":
		_game.mode = "modal"
	if _previous.is_empty():
		return
	for pair in [[_hero,"hero"],[_actor,"actor"]]:
		var person: Node3D = pair[0]
		var role := str(pair[1])
		if not is_instance_valid(person) or not person.is_inside_tree():
			continue
		person.global_transform = _previous[role]
		var look: Vector3 = _previous[role+"_eye"]
		if look.is_finite():
			person.set_meta("look_at_point",look)
		elif person.has_meta("look_at_point"):
			person.remove_meta("look_at_point")
		person.call("pose",0.,false,.0)
	if is_instance_valid(_game.camera) and _game.camera.is_inside_tree():
		_game.camera.global_transform = _previous.camera
		_game.camera.fov = _previous.fov
		_game.camera.near = _previous.near


func _exit_tree() -> void:
	_release()
	_serial = null
	_game = null


func _input(event: InputEvent) -> void:
	if _closing or not is_visible_in_tree():
		return
	if event is InputEventKey and event.is_echo():
		get_viewport().set_input_as_handled()
		return
	var key := -1
	if event is InputEventKey:
		key = event.physical_keycode if event.physical_keycode else event.keycode
	if event.is_action_pressed("pause") or event.is_action_pressed("journal") or event.is_action_pressed("ui_cancel"):
		_leave()
	elif not handover:
		if key >= KEY_1 and key <= KEY_9 and event.is_pressed():
			_take_now(key-KEY_1)
		elif key in [KEY_TAB,KEY_I] and event.is_pressed():
			_details()
		elif event.is_action_pressed("act") or event.is_action_pressed("jump") or event.is_action_pressed("ui_accept"):
			_begin(_choice)
		elif _can_keep and (event.is_action_pressed("move_left") or event.is_action_pressed("ui_left")):
			_focus(1)
		elif _can_keep and (event.is_action_pressed("move_right") or event.is_action_pressed("ui_right")):
			_focus(0)
		elif event is InputEventScreenTouch:
			_pointer(str(event.index),event.position,event.pressed,event.canceled)
		elif event is InputEventScreenDrag:
			_slide(str(event.index),event.position)
		elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.device!=-1:
			_pointer("mouse",event.position,event.pressed,false)
		elif event is InputEventMouseMotion and event.device!=-1:
			_hover = ""
			for key_id: String in _buttons:
				if _buttons[key_id].has_point(event.position/_unit):
					_hover = key_id
			if event.button_mask&MOUSE_BUTTON_MASK_LEFT:
				_slide("mouse",event.position)
	get_viewport().set_input_as_handled()


func _focus(index: int) -> void:
	if index==_choice or (index==1 and not _can_keep):
		return
	_choice = index
	_game.sound.cue("tick",-18.)


func _pointer(id: String, pixel: Vector2, pressed: bool, cancelled: bool) -> void:
	var p := pixel / _unit
	if pressed:
		if not _drag.is_empty():
			return
		if _buttons.back.has_point(p):
			_leave()
		elif _buttons.info.has_point(p):
			_details()
		elif _buttons.take.has_point(p):
			_begin(0)
		elif _can_keep and _buttons.keep.has_point(p):
			_begin(1)
		else:
			var centre: Vector2 = _game.camera.unproject_position(_item.global_position) / _unit
			if p.distance_to(centre)>149.:
				return
			_drag = id
			_down = p
			_drag_at = p
			_auto = false
			_focus(0)
	elif _drag==id:
		_slide(id,pixel)
		_drag = ""
		if cancelled:
			_focus(0)
		elif _choice==1 and (_down.x-p.x<79. or p.x>_canvas.x*.44):
			# An accidental tap on the hero must never incur a debt.
			_focus(0)
		else:
			_begin(_choice)


func _slide(id: String, pixel: Vector2) -> void:
	if id == _drag:
		_drag_at = pixel/_unit
		if _can_keep:
			if _down.x-_drag_at.x>=79. and _drag_at.x<_canvas.x*.44:
				_focus(1)
			else:
				_focus(0)


func _layout() -> void:
	if size.x<1. or size.y<1.:
		return
	_unit = maxf(.1,minf(size.x/980.,size.y/664.))
	_canvas = size/_unit
	var cx := _canvas.x*.5
	var y := _canvas.y-111.
	_buttons = {
		"info":Rect2(_canvas.x-197.,18.,94.,64.),
		"back":Rect2(_canvas.x-93.,18.,71.,64.),
		"take":Rect2(cx+22. if _can_keep else cx-150.,y,300.,85.),
		"keep":Rect2(cx-322.,y,300.,85.),
	}
	queue_redraw()


func _draw() -> void:
	if _closing or not is_instance_valid(_item) or _canvas==Vector2.ZERO:
		return
	draw_set_transform(Vector2.ZERO,.0,Vector2.ONE*_unit)
	var header := Rect2(22.,18.,349.,76.)
	_plate(header,DARK,19)
	var side := str(_serial.tour.place(target)).to_upper()
	_text(side,Rect2(42.,24.,306.,26.),16,MINT,HORIZONTAL_ALIGNMENT_LEFT)
	_text(str(_serial.tour.title(target)),Rect2(42.,45.,306.,39.),22,PAPER,HORIZONTAL_ALIGNMENT_LEFT)
	_plate(_buttons.back,INK if _hover=="back" else DARK,17,PAPER if _hover=="back" else Color.TRANSPARENT)
	_icon._icon(self,"x",_buttons.back.get_center(),17.,PAPER)
	_plate(_buttons.info,INK if _hover=="info" else DARK,17,PAPER if _hover=="info" else Color.TRANSPARENT)
	var info: Vector2 = _buttons.info.get_center()
	for j in 3:
		draw_line(info+Vector2(-18.,(j-1)*9.),info+Vector2(18.,(j-1)*9.),PAPER,3.5,true)
	if handover:
		_respond()
		return
	var at: Vector2 = _game.camera.unproject_position(_item.global_position)/_unit
	var pulse := .0 if _reduced else sin(_time*4.2)
	var radius := 75.+pulse*3.
	var color := HOT if _choice==1 else MINT
	for side_x: float in [-1.,1.]:
		for side_y: float in [-1.,1.]:
			var corner := at+Vector2(side_x,side_y)*radius
			draw_line(corner,corner-Vector2(side_x*18.,0.),color,4.,true)
			draw_line(corner,corner-Vector2(0.,side_y*18.),color,4.,true)
	var action := ""
	match phase:
		"desk": action = "Взять"
		"show": action = "Попробовать"
		"return": action = "Вернуть"
		_: action = "В долг"
	var instruction := ""
	if phase in ["desk","return"]:
		instruction = str(Parcel.Paper.NEWS[target][2])
		instruction = instruction.left(1).to_upper()+instruction.substr(1)
	elif phase=="show":
		instruction = ""
	else:
		instruction = "Пустой кошелёк"
	if phase!="show":
		var w := clampf(_font.get_string_size(instruction,HORIZONTAL_ALIGNMENT_CENTER,-1.,22).x+47.,171.,410.)
		var flag := Rect2(_canvas.x*.5-w*.5,_canvas.y-178.,w,45.)
		_plate(flag,DARK,16)
		_text(instruction,flag.grow(-5.),22,PAPER)
	_action(_buttons.take,action,0, _can_keep)
	if _can_keep:
		_action(_buttons.keep,"Себе",1,true)
		if not _game.hud.touch:
			var cue := Rect2(_canvas.x*.5-137.,_canvas.y-225.,274.,37.)
			_plate(cue,DARK,15)
			_text("A   ←     E  /  ПРОБЕЛ     →   D",cue.grow(-3.),17,PAPER)
	if _auto:
		var p: Vector2 = _buttons.take.position + Vector2(24.,80.)
		draw_line(p,p+Vector2(252.*clampf(_time/1.02,.0,1.),.0),INK,4.,true)


func _action(box: Rect2, words: String, choice: int, split: bool) -> void:
	var live := _choice==choice
	var tint := MINT if choice==0 else HOT
	var ink := INK if live else PAPER
	var under := ""
	if split:
		if choice==1:
			under = "Долг 350 ₽"
		elif _job.latest!="trick" and not _job.paid:
			under = "+950 ₽"
		else:
			under = "Отдать соседу"
	else:
		under = "E   /   ПРОБЕЛ" if not _game.hud.touch else ""
	if _hover==("keep" if choice==1 else "take"):
		_plate(box.grow(5.),Color("#fff1ce80"),24)
	_plate(box,tint if live else DARK,21,PAPER if live else tint)
	var dot := box.position+Vector2(48.,42.)
	draw_circle(dot,28.,INK if live else tint)
	if choice==1:
		_pocket(dot,tint if live else INK)
	else:
		_palm(dot,tint if live else INK)
	_text(words,Rect2(box.position+Vector2(86.,6.),Vector2(192.,(74. if under.is_empty() else 42.))),26,ink)
	if not under.is_empty():
		_text(under,Rect2(box.position+Vector2(86.,43.),Vector2(192.,31.)),17,ink)
	if live and split:
		var arrow := box.get_center()-Vector2(0.,60.)
		draw_colored_polygon(PackedVector2Array([arrow+Vector2(-11.,-9.),arrow+Vector2(11.,-9.),arrow+Vector2(0.,5.)]),tint)


func _respond() -> void:
	if not _impact:
		return
	var wrong := _promise in ["keep","credit","trick"]
	var colour := HOT if wrong else MINT
	var eye: Vector3 = _actor.call("eye_target") if _actor.has_method("eye_target") else _actor.global_position+Vector3.UP*1.55
	var where: Vector2 = _game.camera.unproject_position(eye) / _unit
	where += Vector2(105.,-41.)
	where.y = maxf(where.y,115.)
	where.x = minf(where.x,_canvas.x-51.)
	draw_circle(where,35.,INK)
	draw_circle(where,30.,colour)
	_icon._icon(self,"trick" if wrong else "check",where,21.,INK)
	var label := ""
	if _promise=="keep":
		label = "Долг 350 ₽"
	elif _promise=="credit":
		label = "В долг не дадут"
	elif _promise=="return" and _job.latest!="trick" and not _job.paid:
		label = "+950 ₽"
	if not label.is_empty():
		var box := Rect2(_canvas.x*.5-152.,_canvas.y-108.,304.,69.)
		_plate(box,DARK,19,colour)
		_text(label,box.grow(-5.),23,colour)


func _palm(c: Vector2, ink: Color) -> void:
	draw_circle(c+Vector2(1.,5.),10.,ink)
	draw_line(c+Vector2(-5.,9.),c+Vector2(-15.,-1.),ink,5.,true)
	for j in 4:
		var x := -6.+j*5.
		draw_line(c+Vector2(x,3.),c+Vector2(x,-[11.,15.,13.,8.][j]),ink,4.,true)


func _pocket(c: Vector2, ink: Color) -> void:
	draw_polyline(PackedVector2Array([c+Vector2(-13.,-11.),c+Vector2(13.,-11.),c+Vector2(13.,9.),c+Vector2(.0,15.),c+Vector2(-13.,9.),c+Vector2(-13.,-11.)]),ink,3.5,true)
	draw_line(c+Vector2(-11.,-4.),c+Vector2(11.,-4.),ink,3.,true)


func _plate(r: Rect2, tint: Color, radius: int, edge := Color.TRANSPARENT) -> void:
	var code := str(tint)+str(radius)+str(edge)
	if not _styles.has(code):
		var style := StyleBoxFlat.new()
		style.bg_color = tint
		style.set_corner_radius_all(radius)
		if edge.a>0.:
			style.border_color = edge
			style.set_border_width_all(2)
		_styles[code]=style
	draw_style_box(_styles[code],r)


func _text(line: String, box: Rect2, size_px: int, tint: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var px := size_px
	while px>12 and _font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1.,px).x>box.size.x:
		px -= 1
	var baseline := box.position.y+(box.size.y-_font.get_height(px))*.5+_font.get_ascent(px)
	draw_string(_font,Vector2(box.position.x,baseline),line,align,box.size.x,px,tint)
