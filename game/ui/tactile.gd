extends Control

# Touch only. The virtual stick sends ordinary analogue Input actions, so
# momentum, stopping distance and jump height follow the keyboard controller.
const INK := Color("#092830cb")
const RING := Color("#b4eae6b0")
const GOLD := Color("#ffc358")
const IVORY := Color("#fff6db")
const MINT := Color("#71edc9")
const AXES := ["move_left","move_right","move_forward","move_back","run"]
const DEFAULT := preload("res://ui/fonts/GolosText.ttf")
const RADIUS := 99.
var game
var enabled := false
var stick_id := -1
var view_id := -1
var pad := Vector2.ZERO
var drag := Vector2.ZERO
var home := Vector2.ZERO
var hot := {}
var held := {}
var pressed := {}
var tracking := false
var signature := ""
var prev_mode := ""
var notice := .0

func setup(owner_game) -> void:
	game=owner_game
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)
	hide()
	var mobile:=DisplayServer.is_touchscreen_available()
	if OS.has_feature("web"):
		mobile=bool(JavaScriptBridge.eval("navigator.maxTouchPoints>0 && (matchMedia('(pointer:coarse)').matches || innerWidth<1110)"))
	if mobile:
		activate()


func activate() -> void:
	enabled=true
	game.hud.touch_layout()
	set_process(true)
	_refresh(true)


func _exit_tree() -> void:
	if enabled:
		_clear()


func _clear() -> void:
	for id in held.keys():
		_lift(id)
	_reset_stick()
	if tracking:
		Input.action_release("look_goal")
	tracking=false
	view_id=-1
	pressed.clear()
	queue_redraw()


func _process(dt:float) -> void:
	notice=maxf(0.,notice-dt)
	_refresh()


func _refresh(force:=false) -> void:
	var mode:String=game.mode
	if mode!=prev_mode:
		if prev_mode=="play":
			_clear()
		prev_mode=mode
	var phase:=str([mode,game.panel,size,game.driving,game.road.live(),game.road.approach(),game.porch.carried(),game.porch.action,game.scooter.active,game.scooter.basket,game.street_games.gates(),game.context,game.friday.room,game.friday.active,game.visit_was_inside,game.hud.radar.visible])
	if not force and phase==signature:
		return
	signature=phase
	hot.clear()
	visible=mode in ["play","modal","serial_cut","serial_toss"]
	var w:=size.x
	var h:=size.y
	home=Vector2(163,h-158)
	if stick_id<0:
		pad=home
	if mode=="play":
		var slot_x:=w*.5+49.
		for j in 5:
			var id:String=["journal","world_map","phone","more","pause"][j]
			var label:String=["Дела","Карта","Тел.","Ещё","II"][j]
			var where:=Vector2(slot_x+(j-2)*101.,59)
			_button(id,where,42,label,"bar")
		if game.road.approach() and game.road.state.active().reason=="receiver":
			# Bigger targets replace the usual vehicle and cart controls.
			hot.clear()
			_button("pause",Vector2(w-74,57),45.,"II","bar")
			_button("road_help",Vector2(w-108,h-112),66.,"Вернуть","primary")
			_button("road_deal",Vector2(w-258,h-112),57.,"Деньги")
			_button("road_item",Vector2(w-135,h-266),57.,"Взятка ТВ")
			queue_redraw()
			return
		if game.porch.carried() and not game.road.live():
			_button("look_goal",Vector2(w-253,h-102),52.,"Цель")
			if not game.porch.action.is_empty():
				_button("porch",Vector2(w-112,h-120),68.,"Ломбард" if game.porch.action=="pawn" else ("Вернуть" if game.porch.action=="return" else "Вещь"),"primary")
			queue_redraw()
			return
		if not game.porch.action.is_empty() and game.context!="porch":
			_button("porch",Vector2(w-384,h-380),52.,"Дверь" if game.porch.action=="visit" else "Вещь")
		if game.friday.active:
			_button("photo",Vector2(w-242,h-346),41.,"Кадр")
		_button("jump",Vector2(w-105,h-264),54.,"Ручник" if game.driving else "Прыжок")
		if game.road.approach():
			var inspection:bool=game.road.state.active().reason=="inspect"
			_button("road_help",Vector2(w-112,h-120),68.,"Штраф" if inspection else "Скорая","primary")
			if inspection:
				_button("road_deal",Vector2(w-388,h-410),53.,"Конверт")
		else:
			_button("act",Vector2(w-112,h-120),68.,"Действие" if not game.context.is_empty() else "E","primary")
		if not game.driving:
			_button("crouch",Vector2(w-246,h-217),52.,"Занос" if game.scooter.basket else ("Трюк" if game.scooter.active else "Вниз"))
			if game.scooter.basket:
				_button("stage_pop",Vector2(w-371,h-225),50.,"Бросок")
			elif game.friday.active and game.friday.room.is_empty() and not game.visit_was_inside and not game.street_games.active():
				_button("stage_bar",Vector2(w-371,h-225),50.,"Тележка")
			_button("look_goal",Vector2(w-373,h-78),49.,"Цель")
		else:
			_button("radio",Vector2(w-246,h-217),52.,"Радио")
			if game.friday.active:
				_button("crouch",Vector2(w-374,h-194),43.,"Вид")
				_button("stage_pop",Vector2(w-368,h-306),48.,"Гудок")
				if game.downhill.grade()>0 or game.infamy.grade("wheels")>0:
					_button("run",Vector2(w-378,h-78),53.,"Рывок")
		if game.driving or game.context in ["board_taxi","car","exit_car","stop","exit_taxi","exit_transit"] or (game.friday.region!=null and game.friday.region.in_transit()):
			_button("transport",Vector2(w-252,h-81),51.,"Выйти" if game.driving else "Ехать")
		elif game.friday.active and game.friday.room.is_empty() and not game.visit_was_inside:
			_button("scooter",Vector2(w-252,h-81),51.,"Сложить" if game.scooter.active else "Самокат")
	elif mode=="modal" and not game.panel in ["serial_field","intro_result","jacket","prison_sentence","death_final","hero_crisis"]:
		if not game.panel in ["atlas","brod_map"]:
			_button("pause",Vector2(w-76,56),45.,"Назад","bar")
		else:
			_button("pause",Vector2(94,48),45.,"Назад","bar")
	elif mode in ["serial_cut","serial_toss"]:
		_button("pause",Vector2(w-89,h-52),44.,"Далее" if mode=="serial_cut" else "Выйти","bar")
	queue_redraw()


func _button(id:String,at:Vector2,r:float,label:String,style:="disc") -> void:
	hot[id]={"at":at,"r":r,"label":label,"style":style}


func _button_at(p:Vector2) -> String:
	if game.mode=="play":
		if game.friday.active and not game.road.live() and Rect2(12,11,260,70).has_point(p):
			return "book"
		if game.road.approach() and game.road.state.active().reason=="receiver":
			for key:String in hot:
				if hot[key].at.distance_to(p)<hot[key].r+8.:
					return key
			return ""
		if game.road.approach() and game.hud.live.bill_box().grow(4).has_point(p):
			return "road_help"
		if game.patrol.displayed() and game.hud.live.bill_box().grow(5).has_point(p):
			return "pay_now"
		var hint=game.hud.prompt_frame
		if hint.is_visible_in_tree() and hint.get_global_rect().grow(7).has_point(p):
			return "transport" if game.context in ["car","exit_car"] else "act"
		if game.hud.radar.is_visible_in_tree() and game.hud.radar.get_global_rect().has_point(p):
			return "world_map"
	for key:String in hot:
		var b:Dictionary=hot[key]
		if b.style=="bar":
			if Rect2(b.at-Vector2(49,40),Vector2(98,80)).has_point(p):
				return key
		elif (b.at as Vector2).distance_to(p)<float(b.r)+8.:
			return key
	return ""


func _input(event:InputEvent) -> void:
	if not enabled:
		if event is InputEventScreenTouch and event.pressed:
			activate()
		else:
			return
	if not visible:
		return
	if event is InputEventMouse and (game.mode=="play" or notice>.0) and event.device==-1:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		var finger:int=event.index
		var p:Vector2=event.position
		if not event.pressed or event.canceled:
			if held.has(finger) or finger==stick_id or finger==view_id:
				_lift(finger)
				get_viewport().set_input_as_handled()
			return
		var key:=_button_at(p)
		if not key.is_empty():
			get_viewport().set_input_as_handled()
			notice=.075
			_press(finger,key)
		elif game.mode=="play":
			get_viewport().set_input_as_handled()
			if p.x<size.x*.45 and p.y>size.y*.36 and stick_id<0:
				stick_id=finger
				pad=home if p.distance_to(home)<130. else p
				_move(p)
			elif view_id<0:
				view_id=finger
	elif event is InputEventScreenDrag:
		if event.index==stick_id:
			_move(event.position)
			get_viewport().set_input_as_handled()
		elif event.index==view_id:
			if tracking and event.relative.length()>2.:
				track(false)
			if not game.driving:
				game.turn_help=.0
				game.player.aim(event.relative*1.82)
			get_viewport().set_input_as_handled()
		elif held.has(event.index):
			get_viewport().set_input_as_handled()


func _press(id:int,key:String) -> void:
	held[id]=key
	pressed[key]=true
	queue_redraw()
	if key=="look_goal":
		track(not tracking)
	elif key=="more":
		_actions()
	elif key in ["road_help","road_deal","road_item"]:
		game.road._touch=key.trim_prefix("road_")
	elif key=="pay_now":
		game.patrol.touch=true
	elif key=="jump":
		Input.action_press("jump")
	elif key=="crouch" and game.scooter.basket:
		Input.action_press("crouch")
	else:
		_invoke(key)


func _invoke(key:String) -> void:
	var event:=InputEventAction.new()
	event.action=key
	event.pressed=true
	if game.mode=="serial_toss":
		Input.parse_input_event(event)
		var release:=event.duplicate() as InputEventAction
		release.pressed=false
		Input.parse_input_event(release)
	else:
		game._unhandled_input(event)


func _lift(id:int) -> void:
	if id==view_id:
		view_id=-1
	if id==stick_id:
		_reset_stick()
	if held.has(id):
		var key:String=held[id]
		held.erase(id)
		if not key in held.values():
			pressed.erase(key)
			if key in ["road_help","road_deal","road_item"] and game.road._touch==key.trim_prefix("road_"):
				game.road._touch=""
			if key=="pay_now":
				game.patrol.touch=false
			if key in ["jump","crouch"]:
				Input.action_release(key)
	queue_redraw()


func _move(p:Vector2) -> void:
	drag=(p-pad).limit_length(RADIUS)
	var vec:=drag/RADIUS
	if vec.length()<.13:
		vec=Vector2.ZERO
	if absf(vec.x)<.18:
		vec.x=.0
	if absf(vec.y)<.12:
		vec.y=.0
	var levels:=[-vec.x,vec.x,-vec.y,vec.y,1. if vec.length()>.86 else .0]
	for i in AXES.size():
		if levels[i]>.01:
			Input.action_press(AXES[i],minf(1.,levels[i]*1.35))
		else:
			Input.action_release(AXES[i])
	queue_redraw()


func _reset_stick() -> void:
	if stick_id>=0:
		for key:String in AXES:
			Input.action_release(key)
	stick_id=-1
	drag=Vector2.ZERO
	pad=home


func track(value:bool) -> void:
	tracking=value
	if tracking:
		Input.action_press("look_goal")
		game.turn_help=.35
	else:
		Input.action_release("look_goal")
		game.turn_help=.0
	queue_redraw()


func _actions() -> void:
	var rows:=[["Вещи и деньги",_return_to.bind("pockets")]]
	if game.friday.active:
		rows.append(["Забеги и заезды",_return_to.bind("races")])
		rows.append(["Фотоальбом",game.album.gallery])
		rows.append(["По городу без ожидания",game.trips.menu])
		rows.append(["Транспорт",_return_to.bind("transport")])
		rows.append(["Затеять ссору",_return_to.bind("provoke")])
		rows.append(["Гонка в тележке",game.downhill.directory.bind(false)])
	rows.append(["Управление и настройки",game._help.bind(false)])
	rows.append(["Назад",game._close])
	game._open("touch_more","СОЛНЕЧНЫЙ БРОД","Ещё действия","Слева джойстик. К краю круга — бег. Веди пальцем справа для обзора. «Цель» направляет к метке. Жёлтую подсказку можно нажать.",rows)


func _return_to(which:String) -> void:
	game._close()
	_invoke(which)


func _draw() -> void:
	if game.mode=="play":
		draw_circle(pad,RADIUS,Color("#09283078"))
		draw_arc(pad,RADIUS,0,TAU,48,RING,2.,true)
		draw_arc(pad,RADIUS+5.,PI*1.21,PI*1.79,18,MINT if drag.length()>83. else RING,5.,true)
		for i in 4:
			var u:=Vector2.UP.rotated(i*PI*.5)
			var right:=u.orthogonal()
			var head:=pad+u*84.
			draw_colored_polygon(PackedVector2Array([head,head-u*11.+right*9.,head-u*11.-right*9.]),RING)
		draw_circle(pad+drag,41.,MINT if drag.length()>83. else Color("#feeac69d"))
		draw_circle(pad+drag,43.,Color("#fff5ddd6"),false,2.,true)
	for key:String in hot:
		var b:Dictionary=hot[key]
		var c:Vector2=b.at
		var lit:bool=pressed.has(key) or (key=="look_goal" and tracking)
		var main:bool=key=="act" and not game.context.is_empty()
		var color:Color=MINT if lit else (GOLD if main else INK)
		var text:Color=Color("#0b2c30") if lit or main else IVORY
		if b.style=="bar":
			var rect:=Rect2(c-Vector2(46.,32.),Vector2(92,64))
			var style:=StyleBoxFlat.new()
			style.bg_color=color
			style.set_corner_radius_all(16)
			style.border_color=RING
			style.set_border_width_all(2)
			draw_style_box(style,rect)
		else:
			draw_circle(c,b.r,color,true,-1.,true)
			draw_circle(c,b.r,RING if not lit else IVORY,false,2.5,true)
		var font:Font=game.hud.primary_font if game.hud.primary_font!=null else DEFAULT
		var px:=17 if str(b.label).length()>=7 else 21
		if b.label=="E": px=31
		draw_string(font,c+Vector2(-61.,px*.36),b.label,HORIZONTAL_ALIGNMENT_CENTER,122.,px,text)

