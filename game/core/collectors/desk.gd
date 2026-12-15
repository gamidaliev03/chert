extends Control

const Run := preload("res://core/collectors/run.gd")
const Stage := preload("res://core/collectors/stage.gd")
const Keys := preload("res://core/collectors/desk_keys.gd")
const Icons := preload("res://core/collectors/icons.gd")
const FACE := preload("res://ui/fonts/GolosText.ttf")
const INK := Icons.INK
const WHITE := Icons.WHITE
const CORAL := Icons.RED
const GOLD := Icons.GOLD
const MINT := Icons.MINT
const GLASS := Color("#0b222eea")
const EDGE := Color("#304c54")
const FOG := Color("#ffffff52")
const DIM := Color("#bdd2d0")
const SHADOW := Color("#07162180")
const OFF := Color("#091b26aa")
const PROGRESS := ["У главного входа","Зона разгрузки","Выездной отдел"]
const DRAMA := ["arrival","director","printing"]
const TICKETS := ["Копия на руках","Ещё одна копия","Весь комплект"]
const PAUSE := ["Продолжить","Заново с этой улицы","Выйти в город"]
const RECOVER := ["Встать и продолжить","Сдаться"]
var run: Run
var keys: Keys
var stage: Stage
var paused := false
var index := 0
var name_tag := ""
var speech := ""
var subtitle_left := .0
var line_id := ""
var w := 1280.
var h := 720.
var ui := 1.
var warning := false
var title := ""
var job := ""
var _bold := FontVariation.new()
var _box := StyleBoxFlat.new()
var _stamp := ""
var _stamp_color := MINT
var _stamp_left := .0
var _hurt := .0
var _combo := .0
var _flares: Array[Dictionary] = []
var _ease := .0
var _start := .0


func prepare(film: Run, arena: Stage, inputs: Keys, context: Dictionary) -> void:
	name = "Отдел"
	run = film
	stage = arena
	keys = inputs
	title = "По звонку Лёхи" if run.reason=="lekha" else "Выездной отдел"
	var amount := int(context.get("amount",0))
	job = "Без обязательств" if run.reason=="practice" else str(context.get("creditor","")).strip_edges()
	if amount>0:
		job += ("   ·   " if not job.is_empty() else "")+str(amount)+" ₽"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bold.base_font = FACE
	_bold.variation_opentype = {0x77676874:810.}
	resized.connect(_resize)
	_resize()


func _resize() -> void:
	keys.layout(size)
	ui = keys.ui
	w = size.x/ui
	h = size.y/ui
	queue_redraw()


func menu() -> Array:
	if paused:
		return PAUSE
	if run.state=="down" and run.age>.83:
		return RECOVER
	return []


func talk(id: String, actor: int, line: Dictionary) -> void:
	if line.is_empty():
		return
	name_tag = "Лёха"
	if actor==-2:
		name_tag = "Кассирша" if id!="cart" else "Из очереди"
	elif actor>=0:
		name_tag = Run.CAST[actor][1]
	speech = str(line.line)
	line_id = id
	subtitle_left = maxf(1.46,float(line.seconds)+.14)


func quiet() -> void:
	subtitle_left = .0
	speech = ""
	line_id = ""


func _badge(text: String, hue := GOLD, time := 1.16) -> void:
	_stamp = text
	_stamp_color = hue
	_stamp_left = time


func _on_head(ev: Dictionary, words: String, pigment: Color) -> void:
	if _flares.size()>=4:
		_flares.pop_front()
	_flares.append({"text":words,"t":.0,"hue":pigment,"anchor":ev.p,"side":1. if _flares.size()%2 else -1.})


func event(ev: Dictionary) -> void:
	match ev.kind:
		"clap":
			_combo = .15
		"tumble":
			_on_head(ev,"+600" if ev.actor==6 else "+200",GOLD)
		"ouch":
			_hurt = .23
		"bill":
			_badge(TICKETS[clampi(roundi(ev.value)-1,0,2)]+"   +3",MINT)
		"spin":
			_badge("Круговая порука",GOLD,.95)
		"block":
			_on_head(ev,"Точно!" if ev.value>=1. else "Блок",MINT)
		"dodge":
			_on_head(ev,"Мимо!",MINT)
		"fold":
			_on_head(ev,"Архив!",WHITE)
		"slip":
			_on_head(ev,"Уехал!",WHITE)
		"clear":
			_badge("Дальше   +4",MINT,1.)
		"pickup":
			_badge("Портфель у Тёмы!",MINT)
		"case":
			_badge("Хватай портфель!",GOLD)
		"reclaim":
			_badge("Забрал обратно!",CORAL)
		"next":
			_start = 2.84
		"retry":
			_badge("Со второго дыхания",MINT,1.42)
			_flares.clear()
		"phase":
			if ev.state in ["arrival","director","printing","down"]:
				_flares.clear()
				_stamp_left = .0
				_start = .0


func step(delta: float) -> void:
	if not paused:
		_ease += delta
		subtitle_left = maxf(.0,subtitle_left-delta)
		_stamp_left = maxf(.0,_stamp_left-delta)
		_hurt = maxf(.0,_hurt-delta)
		_start = maxf(.0,_start-delta)
		_combo = maxf(.0,_combo-delta)
		for i in range(_flares.size()-1,-1,-1):
			_flares[i].t += delta
			if _flares[i].t>.74:
				_flares.remove_at(i)
	queue_redraw()


func _plate(rect: Rect2, color: Color, radius := 12., shade := false) -> void:
	_box.set_corner_radius_all(maxi(0,roundi(minf(radius,rect.size.y*.5))))
	if shade:
		_box.bg_color = SHADOW
		draw_style_box(_box,Rect2(rect.position+Vector2(.0,3.),rect.size))
	_box.bg_color = color
	draw_style_box(_box,rect)


func _length(text: String, px: int, bold := true) -> float:
	var font: Font = _bold if bold else FACE
	return font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x


func _say(at: Vector2, text: String, px: int, ink := WHITE, align := HORIZONTAL_ALIGNMENT_LEFT, bold := true, width := -1., stroke := 0) -> void:
	var font: Font = _bold if bold else FACE
	var n := px
	if width>.0:
		while n>12 and _length(text,n,bold)>width:
			n -= 1
	var length := _length(text,n,bold)
	var p := at
	p.y += n*.354
	if align==HORIZONTAL_ALIGNMENT_CENTER:
		p.x -= length*.5
	elif align==HORIZONTAL_ALIGNMENT_RIGHT:
		p.x -= length
	if stroke>0:
		draw_string_outline(font,p.round(),text,HORIZONTAL_ALIGNMENT_LEFT,width,n,stroke,INK)
	draw_string(font,p.round(),text,HORIZONTAL_ALIGNMENT_LEFT,width,n,ink)


func _title(at: Vector2, text: String, px := 18, pigment := WHITE, width := -1.) -> void:
	_say(at,text,px,pigment,HORIZONTAL_ALIGNMENT_CENTER,true,width)


func _icon(id: String, x: float, y: float, scale: float, shade := WHITE, mark := INK) -> void:
	Icons.glyph(self,id,Vector2(x,y),scale,shade,mark)


func _paint_pause() -> void:
	var p: Vector2 = keys.buttons.pause/ui
	draw_circle(p,26.,GLASS,true,-1.,true)
	Icons.glyph(self,"pause",p,16.,WHITE)


func _meter(rect: Rect2, ratio: float, color: Color, n: int) -> void:
	_plate(rect,EDGE,7.)
	var filled := rect.size.x*clampf(ratio,.0,1.)
	if filled>1.:
		_plate(Rect2(rect.position,Vector2(filled,rect.size.y)),color,5.)
	for i in range(1,n):
		var at := rect.position+Vector2(rect.size.x*i/n,.0)
		draw_line(at,at+Vector2(.0,rect.size.y),INK,1.5)


func _top() -> void:
	var narrow := w<1030.
	var duel := run.state=="fight" and run.stage==3
	var hero := run.hero
	var span := 258. if narrow else 301.
	_plate(Rect2(22.,19.,span,69.),GLASS,17.,true)
	Icons.head(self,Vector2(56.,52.),24.,false)
	_say(Vector2(92.,40.),"Наглость",17,WHITE)
	_say(Vector2(span+3.,39.),"%d / %d"%[hero.hp,hero.max_hp],15,WHITE,HORIZONTAL_ALIGNMENT_RIGHT)
	var paint := CORAL if hero.hp<=5 else GOLD
	if _hurt>.05:
		paint = WHITE
	_meter(Rect2(92.,58.,span-89.,13.),float(hero.hp)/hero.max_hp,paint,8)
	for i in range(7):
		var x := 92.+i*(span-86.)/7.
		_plate(Rect2(x,76.,(span-86.)/7.-3.,4.),MINT if run.focus>i else EDGE,2.)
	if duel:
		var right := w-92.
		_plate(Rect2(right-span,19.,span,69.),GLASS,17.,true)
		Icons.head(self,Vector2(right-34.,52.),24.,true)
		_say(Vector2(right-span+16.,40.),"Семён Процентович",17,WHITE,HORIZONTAL_ALIGNMENT_LEFT,true,span-84.)
		_meter(Rect2(right-span+16.,58.,span-84.,13.),float(run.boss.hp)/run.boss.max_hp,CORAL,6)
	var goal := run.state in ["grab","carry"]
	var task := "До окна   %d м"%ceili(run.hero.p.distance_to(run.target())) if run.grip else "Портфель"
	var left := 22.
	var base := 99.
	var length := 170.
	_plate(Rect2(left,base,length,35.),GLASS,18.,true)
	_icon("paper",left+21.,base+17.,12.,MINT)
	_say(Vector2(left+40.,base+17.),"%d / 3"%run.count(),16,WHITE)
	var points := "%05d"%run.total_score()
	_say(Vector2(left+length-13.,base+17.),points,16,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	if narrow and duel:
		return
	var chip := w*.5 if not narrow else w-210.
	var y := 43.
	var label: String = task if goal else PROGRESS[run.stage-1]
	_plate(Rect2(chip-115.,y-23.,230.,57.),GLASS,16.,true)
	_title(Vector2(chip,y),label,18,WHITE,204.)
	if goal:
		var covered := 1.-clampf(run.hero.p.distance_to(run.target())/24.,.0,1.)
		_meter(Rect2(chip-76.,y+17.,152.,5.),covered if run.grip else .0,MINT,6)
	else:
		for i in 3:
			var tint := GOLD if run.stage==i+1 else (MINT if run.stage>i+1 else EDGE)
			_plate(Rect2(chip-76.+i*52.,y+17.,48.,5.),tint,2.)


func _status() -> void:
	if run.combo>=2:
		var bump := .0 if stage.calm else _combo/.15
		var center := Vector2(90.,171.)
		_plate(Rect2(center-Vector2(67.,24.),Vector2(134.,51.)),GLASS,18.,true)
		var shade := MINT if run.combo>=6 else GOLD
		_say(center-Vector2(54.,1.),"×%d"%run.combo,27+roundi(5.*bump),shade)
		_say(center+Vector2(54.,.0),"СЕРИЯ",14,WHITE,HORIZONTAL_ALIGNMENT_RIGHT)
		if run.combo_left>.0:
			_plate(Rect2(center.x-52.,center.y+18.,104.*run.combo_left/1.72,3.),shade,1.)
	if _stamp_left>.0:
		var y := 109.+(4.*smoothstep(.0,.2,_stamp_left) if not stage.calm else .0)
		if w<980.:
			y += 58.
		var width := _length(_stamp,18)+35.
		_plate(Rect2(w*.5-width*.5,y-18.,width,36.),_stamp_color,11.,true)
		_title(Vector2(w*.5,y),_stamp,18,INK)


func _objective() -> void:
	var take := run.state=="grab"
	var motion := run.state in ["passage","carry"]
	if not take and not motion:
		return
	var goal := run.target()
	var height := run.case_y+1.19 if take else (1.97 if run.grip else 1.39)
	var point := stage.project(Vector3(goal.x,height,goal.y))/ui
	var at := point.clamp(Vector2(54.,163.),Vector2(w-54.,h-162.))
	if not stage.calm:
		at.y += sin(_ease*5.33)*6.
	draw_circle(at,25.,INK,true,-1.,true)
	var tint := GOLD if take else MINT
	Icons.glyph(self,"case" if take else ("stamp" if run.grip else "arrow"),at,15.,tint)
	draw_arc(at,23.,.0,TAU,32,tint,3.,true)
	var edge := absf(point.x-at.x)>26.
	var n := Vector2.RIGHT*signf(point.x-at.x) if edge else Vector2.DOWN
	var side := n.orthogonal()*10.
	draw_colored_polygon([at+n*23.-side,at+n*38.,at+n*23.+side],tint)


func _actors() -> void:
	warning = false
	if run.state not in ["fight","grab","carry","passage"]:
		return
	for actor in run.people:
		if actor==run.hero or actor.hp<=0 and actor!=run.boss or actor.wait>1.11:
			continue
		var head := 2.42 if actor==run.boss else 2.12
		var at := stage.project(actor.location()+Vector3.UP*head)/ui
		var alarm := actor.move in ["alert","prepare","fuss","leap","shove","barge"] and not actor.contact
		if alarm:
			warning = true
			var light := 1. if stage.calm else .95+.08*sin(_ease*17.32)
			at = at.clamp(Vector2(27.,121.),Vector2(w-27.,h-150.))
			draw_circle(at,22.*light,INK,true,-1.,true)
			draw_arc(at,23.*light,-PI/2.,-PI/2.+TAU*actor.progress(),24,CORAL,4.,true)
			Icons.glyph(self,"warn",at,15.*light,GOLD)
		else:
			if actor==run.boss:
				continue
			var box := Rect2(at.x-32.,at.y-6.,64.,13.)
			_plate(box,INK,6.)
			_meter(box.grow(-3.),float(actor.hp)/actor.max_hp,CORAL if actor.move!="cover" else MINT,3)
	if _start>.0 and run.stage==1 or not keys.held("attack") and run.hits==0:
		var pos := stage.project(run.hero.location()+Vector3.UP*2.22)/ui
		_plate(Rect2(pos.x-29.,pos.y-12.,58.,24.),GOLD,10.,true)
		_title(pos,"ТЫ",14,INK)
		draw_colored_polygon([pos+Vector2(-7.,12.),pos+Vector2(7.,12.),pos+Vector2(.0,21.)],GOLD)
	if not run.receipts[run.stage-1] and run.state in ["fight","passage"]:
		var point: Vector2 = Run.PAPER[run.stage-1]
		var raw := stage.project(Vector3(point.x,1.37,point.y))/ui
		var pos := raw.clamp(Vector2(34.,174.),Vector2(w-34.,h-(316. if keys.method=="touch" else 117.)))
		# Do not pair a label with the wrong fighter when the copy is near a
		# camera boundary. Only pin a marker at the horizontal edge.
		if raw.y<pos.y+42. or absf(raw.x-pos.x)>28.:
			draw_circle(pos,15.,GLASS,true,-1.,true)
			Icons.glyph(self,"paper",pos,10.,MINT)
			if absf(raw.x-pos.x)>23.:
				var out := signf(raw.x-pos.x)
				draw_colored_polygon([pos+Vector2(14.*out,-6.),pos+Vector2(23.*out,.0),pos+Vector2(14.*out,6.)],MINT)
	_objective()
	for tag in _flares:
		var ground: Vector2 = tag.anchor
		var at := stage.project(Vector3(ground.x,1.92,ground.y))/ui
		var f := float(tag.t)/.74
		at += Vector2(float(tag.side)*(29.+f*48.),-.0 if stage.calm else -78.*sin(f*2.11))
		_say(at,tag.text,22,tag.hue,HORIZONTAL_ALIGNMENT_CENTER,true,-1.,5)


func _hotkey(a: Vector2, value: String, action: String, held: bool, tint: Color) -> void:
	var width := _length(value,14)+18.
	_plate(Rect2(a.x,a.y-14.,width,28.),tint if held else EDGE,7.)
	_title(a+Vector2(width*.5,.0),value,14,INK if held else WHITE)
	_say(a+Vector2(width+9.,.0),action,16,tint if held else WHITE)


func _hotkeys() -> void:
	var pad := keys.method=="pad"
	var actionable := run.state in ["grab","carry"]
	var width := 565. if not pad else 501.
	var x := (w-width)*.5
	var y := h-47.
	_plate(Rect2(x,y-26.,width,52.),GLASS,18.,true)
	_hotkey(Vector2(x+16.,y),"Стик" if pad else "WASD","Шаг",keys.motion().length()>.14,MINT)
	x += 119. if pad else 142.
	var task := "Забрать" if run.state=="grab" else "Отнести"
	var assist := actionable or run.hits==0
	var glyph := ("A" if pad else "E") if actionable else ("X" if pad else "Пробел")
	_hotkey(Vector2(x,y),glyph,task if actionable else "Серия",keys.held("attack") or keys.held("act") or assist,GOLD)
	x += 146. if pad else 163.
	_hotkey(Vector2(x,y),"LB" if pad else "C","Блок",keys.held("guard") or warning,MINT)
	x += 116. if pad else 105.
	_hotkey(Vector2(x,y),"B" if pad else "Shift","Рывок",run.dash_cd>.0 or warning,CORAL if run.dash_cd>.0 else GOLD)


func _button(id: String, glyph: String, hue: Color) -> void:
	var point: Vector2 = keys.buttons[id]/ui
	var held := keys.held(id) or id=="attack" and keys.held("act")
	var radius := float(Keys.RADIUS[id])*(.91 if held and not stage.calm else 1.)
	var charging := run.dash_cd>.0 and id=="dash"
	var lit := id=="attack"
	var danger := warning and id!="attack" and not charging
	var ink := hue if lit or held else GLASS
	if held:
		ink = WHITE
	draw_circle(point+Vector2(.0,4.),radius+3.,SHADOW,true,-1.,true)
	draw_circle(point,radius+2.,INK,true,-1.,true)
	draw_circle(point,radius,ink,true,-1.,true)
	if charging:
		draw_arc(point,radius-1.5,-PI/2.,TAU*(1.-run.dash_cd/.91)-PI/2.,36,hue,4.,true)
	else:
		draw_arc(point,radius-3.,.0,TAU,40,INK if lit else hue,2.,true)
	Icons.glyph(self,glyph,point,radius*.47,(INK if lit or held else (DIM if charging else hue)),ink)
	if danger or lit and not held and run.hits==0:
		var edge := 6.+(4.*sin(_ease*10.36) if not stage.calm else .0)
		draw_arc(point,radius+edge,.0,TAU,44,WHITE,4.,true)


func _touch() -> void:
	var origin: Vector2 = keys.center/ui
	var radius := float(Keys.RADIUS.stick)
	draw_circle(origin,radius,OFF,true,-1.,true)
	draw_arc(origin,radius-2.,.0,TAU,48,FOG,4.,true)
	for i in 4:
		var dir := Vector2.UP.rotated(i*PI*.5)
		var edge := dir.orthogonal()*10.
		draw_colored_polygon([origin+dir*69.,origin+dir*56.-edge,origin+dir*56.+edge],Color("#fffdec95"))
	var point := origin+keys.motion()*radius*.63
	draw_circle(point,radius*.45,GLASS,true,-1.,true)
	draw_arc(point,radius*.45,.0,TAU,36,MINT if keys.drag.length()>.12 else WHITE,3.,true)
	var glyph := "attack"
	if run.state=="grab":
		glyph = "case"
	elif run.state=="carry":
		glyph = "stamp"
	elif run.state=="passage":
		glyph = "arrow"
	_button("attack",glyph,GOLD)
	_button("guard","guard",MINT)
	_button("dash","dash",WHITE)


func _command() -> void:
	var hint := ""
	var glyph := ""
	var highlight := GOLD
	var touch := keys.method=="touch"
	var pad := keys.method=="pad"
	if warning and (run.stage==3 or run.blocks==0):
		glyph = "guard"
		hint = "Блок" if touch else ("Держи LB" if pad else "Держи C")
		highlight = MINT
	elif run.hits==0 and not keys.held("attack"):
		hint = "Зажми" if touch else ("Зажми X" if pad else "Зажми пробел")
		glyph = "attack"
	elif run.state=="grab" and _stamp_left<=.0:
		hint = "Забрать" if touch else ("Зажми A" if pad else "Зажми E")
		glyph = "case"
	elif run.state=="carry" and run.age>1. and not keys.held("attack") and not keys.held("act"):
		hint = "В окно сверки"
		glyph = "stamp"
		highlight = MINT
	elif run.state=="passage" and _stamp_left<=.0:
		hint = "Дальше"
		glyph = "arrow"
	if hint.is_empty():
		return
	var width := _length(hint,19)+63.
	var at := Vector2(w*.5,h-125.)
	if touch and keys.portrait:
		at.y = h-362.
	if subtitle_left>.0:
		at.y -= 83.
	_plate(Rect2(at.x-width*.5,at.y-22.,width,44.),highlight,18.,true)
	Icons.glyph(self,glyph,at-Vector2(width*.5-24.,.0),13.,INK,highlight)
	_title(at+Vector2(16.,.0),hint,19,INK)


func _film() -> void:
	var height := minf(39.,h*.044)
	draw_rect(Rect2(.0,.0,w,height),INK)
	draw_rect(Rect2(.0,h-height,w,height),INK)
	var skip := "Пропустить"
	if keys.method=="keys":
		skip = "Пробел   ·   "+skip
	elif keys.method=="pad":
		skip = "A   ·   "+skip
	if run.state!="printing" or run.age>1.84:
		_say(Vector2(w-28.,h-height*.5),skip,14,DIM,HORIZONTAL_ALIGNMENT_RIGHT)
	var label := title
	match run.state:
		"director":
			label = "Семён Процентович"
		"printing":
			label = "Контрольная копия"
	_say(Vector2(28.,height*.5),label,17,GOLD)
	if run.state=="arrival" and not job.is_empty():
		var space := w-_length(label,17)-137.
		_say(Vector2(w-102.,height*.5),job,15,WHITE,HORIZONTAL_ALIGNMENT_RIGHT,true,space)


func _speech() -> void:
	if subtitle_left<=.0 or speech.is_empty():
		return
	var active := run.state not in DRAMA
	var narrow := w<988.
	var font := 23 if not active else 18
	var lower := h-(52. if not active else 89.)
	var width := minf(836.,w-76.)
	if active and keys.method=="touch":
		if narrow:
			lower = h-300.
		else:
			width = minf(619.,w-608.)
	var phrase := PackedStringArray()
	var words := ""
	for word in speech.split(" "):
		var next := words+" "+word if not words.is_empty() else word
		if not words.is_empty() and _length(next,font)>width-44.:
			phrase.append(words)
			words = word
		else:
			words = next
	phrase.append(words)
	var required := _length(name_tag,14)
	for line in phrase:
		required = maxf(required,_length(line,font))
	var height := (font+5.)*phrase.size()+35.
	var full := minf(width,required+48.)
	var start := lower-height
	_plate(Rect2((w-full)*.5,start,full,height),GLASS,14.,true)
	_title(Vector2(w*.5,start+16.),name_tag,14,MINT if name_tag=="Артём" else GOLD)
	for i in phrase.size():
		_title(Vector2(w*.5,start+28.+font*.55+(font+5.)*i),phrase[i],font,WHITE,full-16.)


func _menu(rows: Array) -> void:
	draw_rect(Rect2(.0,.0,w,h),Color("#061923a8"))
	var first := keys.option_rect(0,rows.size()).position/ui
	var bounds := Rect2(first-Vector2(25.,121.),Vector2(434.,float(rows.size())*58.+140.))
	_plate(bounds,INK,24.,true)
	var center := w*.5
	var headline := "Перекур" if paused else "Пять минут посижу"
	_title(Vector2(center,first.y-83.),headline,28,WHITE,390.)
	var hint := "Улица %d из 3   ·   %s"%[run.stage,PROGRESS[run.stage-1]]
	if not paused:
		hint = "Попробуй блок, когда видишь знак"
	_title(Vector2(center,first.y-43.),hint,17,MINT,393.)
	for i in rows.size():
		var screen := keys.option_rect(i,rows.size())
		var rect := Rect2(screen.position/ui,screen.size/ui)
		var chosen := i==index
		var hue := GOLD if chosen else EDGE
		_plate(rect,hue,13.)
		if chosen:
			_icon("play",rect.position.x+22.,rect.get_center().y,12.,INK)
		_title(rect.get_center(),rows[i],19,INK if chosen else WHITE,rect.size.x-69.)


func _draw() -> void:
	if run==null or keys==null or not is_instance_valid(stage):
		return
	draw_set_transform(Vector2.ZERO,.0,Vector2.ONE*ui)
	var rows := menu()
	if run.state in DRAMA:
		_film()
	elif run.state!="down":
		_actors()
		_top()
		_status()
		if not paused:
			if keys.method=="touch":
				_touch()
			else:
				_hotkeys()
			_command()
	if not paused and run.state!="down":
		_paint_pause()
	if not rows.is_empty():
		_menu(rows)
	if not paused:
		_speech()
