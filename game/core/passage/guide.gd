extends Control

## Placement and symbols are shared by controller, keyboard and touch.
## The page button contains the full conversation and the legacy hotkeys.
const Motion := preload("res://core/passage/motion.gd")
const Table := preload("res://core/passage/table.gd")
const Rig := preload("res://core/passage/rig.gd")
const Icons := preload("res://core/passage/icons.gd")
const FONT := preload("res://ui/fonts/GolosText.ttf")
const INK := Color("#0b272e")
const DARK := Color("#061d24ed")
const SHADE := Color("#0b222ade")
const MINT := Color("#77ebcd")
const SUN := Color("#ffc75c")
const HOT := Color("#ff9161")
const EDGE := Color("#78a6a4")
const PAPER := Color("#fff1ce")
var plan := {}
var table: Table
var rig: Rig
var task: Motion
var pick := 0
var state := "choose"
var reduced := false
var touch := false
var paused := false
var review := false
var drill := false
var new_best := false
var shopping := false
var can_shop := false
var record := {}
var finish := .0
var clock := .0
var last_input := .0
var axis := .0
var hover := ""
var held := {}
var unit := 1.
var screen := Vector2.ZERO
var zones := {}
var cards := []
var gauge := Rect2()
var icons := Icons.new()
var _styles := {}
var _font: FontVariation


func setup_guide() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(layout)
	_font = FontVariation.new()
	_font.base_font=FONT
	_font.variation_embolden=.83
	layout()


func layout() -> void:
	if size.x<1 or size.y<1 or plan.is_empty():
		return
	unit = maxf(.08,minf(size.x/1110.,size.y/676.))
	screen = size/unit
	var cx := screen.x*.5
	var y := screen.y
	var n: int = plan.choices.size()
	var w := clampf((screen.x-218.)/n-12.,102.,311.)
	if n>4:
		w=clampf((screen.x-201.)/n-7.,104.,204.)
	var gap := 7. if n>4 else 12.
	var left := cx-(n*w+(n-1)*gap)*.5
	cards.clear()
	for i in n:
		cards.append(Rect2(left+i*(w+gap),y-125.,w,102.))
	zones = {
		"page":Rect2(screen.x-287.,18.,94.,65.),
		"pause":Rect2(screen.x-183.,18.,76.,65.),
		"back":Rect2(screen.x-97.,18.,76.,65.),
		"retry":Rect2(screen.x-371.,18.,74.,65.),
		"prev":Rect2(left-84.,y-115.,72.,83.),
		"next":Rect2(screen.x-left+12.,y-115.,72.,83.),
		"start":Rect2(cx-116.,y-196.,232.,57.),
		"shop":Rect2(cx-361.,y-196.,224.,57.),
		"try":Rect2(cx+137.,y-196.,224.,57.),
		"again":Rect2(cx-116.,y-123.,232.,59.),
		"left":Rect2(25.,y-108.,136.,85.),
		"right":Rect2(173.,y-108.,136.,85.),
		"action":Rect2(screen.x-306.,y-108.,281.,85.),
		"resume":Rect2(cx-135.,y*.5-47.,270.,94.),
	}
	gauge = Rect2(cx-214.,y-99.,428.,66.)
	if table and table.active:
		table.resize(size)
	queue_redraw()


func zone(p: Vector2) -> String:
	p/=unit
	for id: String in ["page","pause","back"]:
		if zones[id].has_point(p):
			return id
	if paused:
		return "resume"
	if state=="score":
		if zones.start.has_point(p):
			return "start"
		return "again" if zones.again.has_point(p) else ""
	if state=="choose":
		if can_shop and zones.shop.has_point(p):
			return "shop"
		if not shopping and not plan.routes and not review and zones.try.has_point(p):
			return "try"
		for i in cards.size():
			if cards[i].has_point(p):
				return str(i)
		if cards.size()>1:
			for side: String in ["prev","next"]:
				if zones[side].has_point(p):
					return side
		if zones.start.has_point(p) or p.distance_to(_at(rig.focus))<125.:
			return "start"
		return ""
	if state=="run":
		for id: String in ["left","right","action","retry"]:
			if zones[id].has_point(p):
				return id
		return "drag"
	return ""


func _draw() -> void:
	if not table or not table.active or not rig or screen==Vector2.ZERO or plan.is_empty():
		return
	draw_set_transform(Vector2.ZERO,.0,Vector2.ONE*unit)
	_heading()
	if state in ["choose","run"]:
		_prompt()
	match state:
		"choose":
			_aim()
			_options()
		"run":
			_controls()
			_meter()
			_mark()
		"finish":
			_answer()
		"score":
			_score()
	if paused:
		draw_rect(Rect2(Vector2.ZERO,screen),Color("#061820c9"))
		_plate(zones.resume,INK,24,MINT)
		icons.draw(self,"play",zones.resume.position+Vector2(48.,47.),21.,MINT)
		_text("Продолжить",Rect2(zones.resume.position+Vector2(76.,4.),Vector2(171.,85.)),24,PAPER)
	elif not reduced and state in ["choose","run"] and held.is_empty() and clock-last_input>2.41:
		_show_tap()


func _heading() -> void:
	_plate(Rect2(21.,18.,369.,70.),DARK,18)
	var dot := Vector2(57.,53.)
	draw_circle(dot,24.,MINT)
	if plan.routes:
		icons.draw(self,"boat",dot,16.,INK)
	else:
		_text(str(plan.chapter),Rect2(dot-Vector2(24.,24.),Vector2(48.,48.)),25,INK)
	var top := "ЗА МОЙ СЧЁТ"
	if shopping:
		top="ЛИЧНЫЕ ПОКУПКИ"
	elif review or drill:
		top="ТРЕНИРОВКА"
	elif plan.routes:
		top="ВЫБЕРИ ПОЕЗДКУ"
	elif state=="run":
		top=str(plan.choices[pick].label).to_upper()
	_text(top,Rect2(97.,23.,273.,23.),14,MINT,HORIZONTAL_ALIGNMENT_LEFT)
	_text(str(plan.title),Rect2(97.,43.,275.,36.),23,PAPER,HORIZONTAL_ALIGNMENT_LEFT)
	for id: String in ["back","pause","page","retry"]:
		if id=="retry" and state!="run":
			continue
		var box := zones[id] as Rect2
		var hilite := id==hover
		_plate(box,INK if hilite else DARK,17,MINT if hilite else Color.TRANSPARENT)
		var glyph := str({"page":"tab","pause":"play" if paused else "pause","back":"x","retry":"retry"}[id])
		var words := not touch and id in ["page","retry"]
		icons.draw(self,glyph,box.get_center()-Vector2(0.,9. if words else 0.),15. if words else 18.,PAPER)
		if words:
			_text("Tab" if id=="page" else "R",Rect2(box.position+Vector2(2.,40.),Vector2(box.size.x-4.,22.)),14,MINT)


func _options() -> void:
	var selected := plan.choices[pick] as Dictionary
	if cards.size()>1:
		for id: String in ["prev","next"]:
			var btn := zones[id] as Rect2
			_plate(btn,INK if id==hover else SHADE,20,MINT if id==hover else EDGE)
			var center := btn.get_center()
			icons.draw(self,"left" if id=="prev" else "right",center-Vector2(.0,.0 if touch else 9.),17.,PAPER)
			if not touch:
				_text("A" if id=="prev" else "D",Rect2(center-Vector2(23.,-7.),Vector2(46.,28.)),16,PAPER)
	for i in cards.size():
		var card := cards[i] as Rect2
		var entry := plan.choices[i] as Dictionary
		var live := i==pick
		var line := _tone(entry)
		var foreground := INK if live else PAPER
		if live:
			card.position.y-=3.
		if hover==str(i) or live:
			_plate(card.grow(4.),Color("#fff7db47"),23)
		_plate(card,line if live else DARK,20,PAPER if live else EDGE)
		var compact := card.size.x<195.
		var bubble := card.position+(Vector2(card.size.x*.5,30.) if compact else Vector2(42.,51.))
		var r := 23. if compact else 29.
		draw_circle(bubble,r,INK if live else line)
		icons.draw(self,str(entry.verb),bubble,r*.661,line if live else INK)
		if compact:
			if shopping:
				_text(entry.label,Rect2(card.position+Vector2(6.,53.),Vector2(card.size.x-12.,24.)),17,foreground)
				_text(entry.note,Rect2(card.position+Vector2(6.,76.),Vector2(card.size.x-12.,21.)),15,foreground if live else line)
			else:
				_text(entry.label,Rect2(card.position+Vector2(7.,55.),Vector2(card.size.x-14.,38.)),19,foreground)
		else:
			var wide := card.size.x-95.
			var offset := 30. if entry.note.is_empty() else 14.
			_text(entry.label,Rect2(card.position+Vector2(78.,offset),Vector2(wide,42.)),24,foreground)
			if not entry.note.is_empty():
				_text(entry.note,Rect2(card.position+Vector2(78.,54.),Vector2(wide,34.)),18,foreground if live else line)
		if not touch and i<9:
			_text(str(i+1),Rect2(card.end-Vector2(25.,99.),Vector2(20.,22.)),13,INK if live else EDGE)
	if can_shop:
		_small(zones.shop,"shop","back" if shopping else "gift","Назад" if shopping else "К празднику","G",SUN)
	if not shopping and not review and not plan.routes:
		_small(zones.try,"try","retry","На пробу","T",MINT)
	var button := zones.start as Rect2
	if hover=="start":
		_plate(button.grow(4.),Color("#ffe1b568"),21)
	var locked:bool=selected.get("locked",false)
	var owned:bool=selected.get("owned",false)
	_plate(button,INK,17,_tone(selected))
	icons.draw(self,("check" if owned else "x") if locked else "tap",button.position+Vector2(35.,28.),17.,_tone(selected))
	var instruction := "В путь" if plan.routes else "Играть"
	if not touch:
		instruction="E   /   ПРОБЕЛ"
	if shopping:
		instruction=("Оплачено" if owned else "Не хватает") if locked else ("Заказать" if touch else "E   Заказать")
	if review:
		instruction="На пробу" if touch else "E   На пробу"
	_text(instruction,Rect2(button.position+Vector2(59.,1.),Vector2(157.,55.)),20,PAPER)
	if not shopping and not plan.routes and cards[pick].size.x<195. and not str(selected.note).is_empty():
		var cap := Rect2(screen.x*.5-158.,screen.y-244.,316.,39.)
		_plate(cap,DARK,14)
		_text(selected.note,cap.grow(-3.),19,PAPER)


func _aim() -> void:
	var at := _at(rig.focus)
	var r := 78. if reduced else 81.+3.*sin(clock*3.7)
	var shade := _tone(plan.choices[pick])
	for side: float in [-1.,1.]:
		for h: float in [-1.,1.]:
			var c := at+Vector2(side,h)*r
			draw_line(c,c-Vector2(17.*side,.0),shade,4.,true)
			draw_line(c,c-Vector2(.0,17.*h),shade,4.,true)


func _controls() -> void:
	var active := task.pressed
	for key: String in ["left","right"]:
		var box := zones[key] as Rect2
		var pressed := axis<-.1 if key=="left" else axis>.1
		var shade := INK if pressed else PAPER
		_plate(box,MINT if pressed else DARK,20,MINT if hover==key else EDGE)
		icons.draw(self,key,box.get_center()+Vector2(.0 if touch else 15.,.0),23.,shade)
		if not touch:
			_text("A" if key=="left" else "D",Rect2(box.position+Vector2(13.,17.),Vector2(36.,50.)),21,shade)
	var button := zones.action as Rect2
	var green := task.aligned()
	var paint := MINT if green else SUN
	if green or hover=="action":
		_plate(button.grow(5.),Color("#fff8cd68"),23)
	_plate(button,paint.darkened(.15) if active else paint,19,PAPER if green else SUN)
	var center := button.position+Vector2(49.,42.5)
	var symbol := "hold" if task.kind in Motion.HOLD else "tap"
	if task.kind in ["drive","cart"]:
		symbol="brake"
	if task.kind=="crane":
		symbol="magnet"
	if green and task.kind=="press":
		symbol="check"
	icons.draw(self,symbol,center,24.,INK)
	var command := "Отпусти" if green and task.kind=="press" else str(Motion.PRESS[task.kind])
	if task.kind in ["drive","cart"] and not green and absf(task.v)<.12:
		command = "Толкнуть"
	_text(command,Rect2(button.position+Vector2(89.,4.),Vector2(174.,75. if touch else 44.)),24,INK)
	if not touch:
		_text("E   /   ПРОБЕЛ",Rect2(button.position+Vector2(89.,43.),Vector2(174.,31.)),16,INK)
	if task.kind in ["fish","balance","cart","drive","listen","horn","turn"] and task.amount>.001:
		draw_arc(center,33.,-PI*.5,-PI*.5+TAU*clampf(task.amount,.0,1.),32,INK,4.,true)


func _meter() -> void:
	var card := gauge.grow(9.)
	_plate(card,DARK,20,EDGE)
	var center := gauge.get_center()
	var passed := task.stage=="land" and task.success
	var miss := task.stage=="land" and not task.success
	var good := passed or task.aligned()
	var accent := HOT if miss else (MINT if good else SUN)
	var hint := task.hint()
	if passed:
		hint = "Есть!"
	_text(hint,Rect2(gauge.position+Vector2(46.,.0),Vector2(290.,31.)),20,accent)
	var right := gauge.end.x-12.
	for i in task.steps:
		var on := i<task.count or (i==task.count and passed)
		var dot := Vector2(right-19.*(task.steps-i-1),gauge.position.y+15.)
		draw_circle(dot,6.,MINT if on else EDGE,on,-1. if on else 2.,true)
	var y := center.y+15.
	var x := center.x
	var w := gauge.size.x*.442
	draw_line(Vector2(x-w,y),Vector2(x+w,y),EDGE,5.,true)
	var segment := Rect2(x+w*(task.target-task.width),y-9.,2.*w*task.width,18.)
	segment = segment.intersection(Rect2(x-w-2.,y-15.,2.*w+4.,30.))
	_plate(segment,MINT if good else Color("#347062"),7,MINT)
	if task.kind in ["fish","balance"]:
		draw_line(Vector2(x-task.amount*w,y+12.),Vector2(x+task.amount*w,y+12.),MINT,3.,true)
	var indicator := Vector2(x+clampf(task.cursor(),-1.,1.)*w,y)
	draw_circle(indicator,12.,INK)
	draw_circle(indicator,9.,accent)
	draw_line(indicator+Vector2(.0,-11.),indicator+Vector2(.0,-17.),accent,4.,true)
	icons.draw(self,"trick" if miss else ("check" if passed else "move"),gauge.position+Vector2(20.,15.),11.,accent)


func _mark() -> void:
	if task.kind=="route":
		return
	var color := MINT if task.aligned() else SUN
	var p := _at(rig.grip_target)
	p.y=clampf(p.y+34.,109.,screen.y-151.)
	var gap := .0 if reduced else 4.*sin(clock*5.)
	var center := p+Vector2(0.,gap)
	draw_colored_polygon(PackedVector2Array([center-Vector2(13.,.0),center+Vector2(13.,.0),center-Vector2(.0,14.)]),color)
	if task.kind=="crane":
		var claw := _at(Vector3(task.cursor()*Rig.X,.39,.073))
		for j in range(1,7,2):
			draw_line(claw.lerp(center,j/8.),claw.lerp(center,(j+.65)/8.),color,2.7,true)
	


func _answer() -> void:
	var entry := plan.choices[pick] as Dictionary
	var shade := _tone(entry)
	var half := Vector2(210.,42.)
	var box := Rect2(Vector2(screen.x*.5,screen.y-89.)-half,2.*half)
	_plate(box,DARK,21,shade)
	var c:=box.position+Vector2(48.,42.)
	draw_circle(c,28.,shade)
	icons.draw(self,"trick" if entry.tone<0 else "check",c,18.,INK)
	_text(entry.label,Rect2(box.position+Vector2(93.,4.),Vector2(304.,74. if entry.note.is_empty() else 45.)),25,PAPER)
	if not entry.note.is_empty():
		_text(entry.note,Rect2(box.position+Vector2(93.,45.),Vector2(304.,32.)),19,shade)
	if is_instance_valid(table.speaker) and table.speaker.has_method("eye_target"):
		var eye := table.speaker.call("eye_target") as Vector3
		var where := table.camera.unproject_position(eye)/unit+Vector2(91.,-16.)
		where=where.clamp(Vector2(50.,121.),screen-Vector2(54.,178.))
		draw_circle(where,36.,INK)
		draw_circle(where,30.,shade)
		icons.draw(self,"trick" if entry.tone<0 else "check",where,19.,INK)


func _show_tap() -> void:
	var id := "start" if state=="choose" else "action"
	if state=="choose" and plan.choices[pick].get("locked",false):
		id="next"
	if state=="run" and task.kind in Motion.STEER and not task.aligned() and task.kind not in ["catch","balance"]:
		id="left" if task.cursor()>task.target else "right"
	var button := zones[id] as Rect2
	var beat := fmod(clock-last_input-2.41,2.61)
	if beat>1.5:
		return
	var p := Vector2(button.end.x-11.,button.position.y+5.-12.*absf(sin(beat*PI*1.74)))
	draw_circle(p,23.,INK)
	icons.draw(self,"tap",p,15.,PAPER)
	draw_arc(p,22.,.0,TAU,22,MINT,2.,true)


func _at(pos: Vector3) -> Vector2:
	return table.camera.unproject_position(table.counter.to_global(pos))/unit


func _tone(entry: Dictionary) -> Color:
	return HOT if int(entry.tone)<0 else (SUN if int(entry.tone)==0 else MINT)


func _plate(box: Rect2, color: Color, radius: int, edge := Color.TRANSPARENT) -> void:
	if box.size.x<1. or box.size.y<1.:
		return
	var code := str(color)+str(radius)+str(edge)
	if not _styles.has(code):
		var block := StyleBoxFlat.new()
		block.bg_color = color
		block.set_corner_radius_all(radius)
		if edge.a>.0:
			block.border_color=edge
			block.set_border_width_all(2)
		_styles[code]=block
	draw_style_box(_styles[code],box)


func _text(s: String, box: Rect2, px: int, color: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	if s.is_empty():
		return
	while px>12 and _font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>box.size.x:
		px-=1
	var y := box.position.y+(box.size.y-_font.get_height(px))*.5+_font.get_ascent(px)
	draw_string(_font,Vector2(box.position.x,y),s,align,box.size.x,px,color)


func _small(area: Rect2, id: String, glyph: String, words: String, key: String, color: Color) -> void:
	_plate(area,INK if hover==id else DARK,16,color if hover==id else EDGE)
	icons.draw(self,glyph,area.position+Vector2(31.,area.size.y*.5),15.5,color)
	var label:=words if touch else key+"   "+words
	_text(label,Rect2(area.position+Vector2(52.,.0),area.size-Vector2(65.,.0)),20,PAPER)


func _prompt() -> void:
	var selected:=plan.choices[pick] as Dictionary
	var lines:Array=selected.get("explain",[])
	if state=="run":
		lines=_gesture()
	if lines.size()!=3:
		return
	var end:float=zones["retry" if state=="run" else "page"].position.x-13.
	var width:=minf(444.,end-404.)
	var area:=Rect2(clampf(screen.x*.5-width*.5,404.,end-width),18.,width,70.)
	var shade:=_tone(selected)
	if state=="run":
		shade=MINT if task.aligned() else SUN
	_plate(area,DARK,18)
	var at:=area.position+Vector2(34.,35.)
	if state=="run" and not reduced and lines[0] in ["left","right"]:
		at.x+=sin(clock*5.1)*3.
	icons.draw(self,str(lines[0]),at,17.4,shade)
	_text(str(lines[1]),Rect2(area.position+Vector2(65.,4.),Vector2(width-74.,25.)),15,shade,HORIZONTAL_ALIGNMENT_LEFT)
	_text(str(lines[2]),Rect2(area.position+Vector2(65.,29.),Vector2(width-79.,35.)),20,PAPER,HORIZONTAL_ALIGNMENT_LEFT)


func _gesture() -> Array:
	var header:="УПРАВЛЕНИЕ"
	var button:="кнопку" if touch else "E"
	var move:="правее" if task.cursor()<task.target else "левее"
	var arrow:="right" if task.cursor()<task.target else "left"
	if drill or review:
		header="ПРОБА  ·  БЕЗ ПОСЛЕДСТВИЙ"
	elif task.assisted:
		header="С ПОМОЩЬЮ"
	elif shopping:
		header="ЗАКАЗ  ·  "+str(plan.choices[pick].note)
	if task.stage=="flight":
		return ["move",header,"Летит!"]
	if task.stage=="winch":
		return ["magnet",header,"Опускаем" if task.age<.52 else "Поднимаем"]
	if task.stage=="land":
		return ["check" if task.success else "retry",header,"Готово" if task.success else "Попробуй ещё раз"]
	if task.kind in Motion.TIMING:
		if task.assisted:
			return ["hold",header,"Можно просто удерживать "+button]
		return ["tap",header,"Жми "+button+" на зелёной метке"]
	if task.kind in Motion.TOSS:
		if task.assisted:
			return ["hold",header,"К метке и держи "+button]
		return ["tap",header,"Целься и жми "+button+" в зелёной зоне"]
	match task.kind:
		"press":
			return ["hold",header,"Держи "+button+", отпусти на метке"]
		"crane":
			if task.assisted:
				return ["hold",header,"Удерживай "+button+" для захвата"]
			if task.aligned():
				return ["magnet",header,"Жми "+button+" над звездой"]
			return [arrow,header,"Веди "+move+" к звезде"]
		"cart","drive":
			if task.aligned() or absf(task.v)>1.18:
				return ["brake",header,"Притормози на метке"]
			return [arrow,header,"Сдвинь "+move+" и тормози"]
		"fish":
			return ["hold" if task.x<task.target else "tap",header,"Натяни и чуть отпусти леску"]
		"catch":
			return [arrow,header,"Подставь корзинку" if shopping else "Подставь вазу"]
		"balance":
			return ["hold",header,"Выровняй или держи "+button]
		"route":
			return ["boat",header,"Прокладываем маршрут"]
	return ["hold",header,"Сдвинь "+move+" или держи "+button]


func _score() -> void:
	var card:=Rect2(screen.x*.5-267.,screen.y-354.,534.,143.)
	_plate(card,DARK,21,MINT)
	icons.draw(self,"star" if new_best else "check",card.position+Vector2(63.,69.),32.,SUN)
	var headline:="Новый рекорд!" if new_best else "Проба без расходов"
	_text(headline,Rect2(card.position+Vector2(113.,11.),Vector2(401.,40.)),26,MINT,HORIZONTAL_ALIGNMENT_LEFT)
	_text("%.2f с   ·   промахов %d" % [task.elapsed,task.misses],Rect2(card.position+Vector2(113.,52.),Vector2(401.,38.)),23,PAPER,HORIZONTAL_ALIGNMENT_LEFT)
	_text("Лучший результат %.2f с   ·   промахов %d" % [record.get("best",0.),record.get("misses",0)],Rect2(card.position+Vector2(113.,96.),Vector2(401.,31.)),18,EDGE,HORIZONTAL_ALIGNMENT_LEFT)
	_small(zones.start,"start","retry","Ещё раз","E",MINT)
	_small(zones.again,"again","back","К выбору","Esc",PAPER)
