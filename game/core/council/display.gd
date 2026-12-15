extends Control

const Stage := preload("res://core/council/tableau.gd")
const Session := Stage.Session
const Keys := preload("res://core/council/controls.gd")
const Brief := preload("res://core/council/brief.gd")
const G := preload("res://core/council/sigils.gd")
const FACE := preload("res://ui/fonts/GolosText.ttf")
const INK := G.INK
const WHITE := G.WHITE
const GOLD := G.GOLD
const MINT := G.MINT
const RED := G.RED
const DUST := Color("#c9c7b6")
const DARK := Color("#102536ea")
const DARKER := Color("#111d2bf7")
const FOIL := Color("#fff0cf5e")
const BLACK := Color("#0e1a29bb")
const DIM := Color("#0c1c2998")
const CAP := Color("#fff1ca")
const WIDE := Color("#122034b2")
const PRESS := Color("#b33630")
const PUBLIC := Color("#166459")
const NEWS := ["КТО ПОДПИСАЛ?","КОМУ НАВЕС?","ЗА ЧЕЙ СЧЁТ?"]
const SERVICE := [G.RED,G.MINT,G.GOLD,G.SKY]
const TOOL := {"chair":"chair","roofs":"home","flash":"camera","race":"chair","shift":"bus","square":"crown"}
const PAUSE := ["Продолжить","Заново с этого места","Вернуться в город"]
const DOWN := ["Попробовать ещё","Вернуться в город"]
var run: Session
var stage: Stage
var keys: Keys
var paused := false
var index := 0
var ui := 1.
var w := 1280.
var h := 720.
var portrait := false
var touch := false
var bold := FontVariation.new()
var box := StyleBoxFlat.new()
var voice := ""
var line := ""
var remaining := .0
var alerts: Array[Dictionary] = []
var sparks := .0
var chain := ""
var delay := .0
var danger := .0
var burst := .0
var won := .0
var pulse := .0
var text_color := MINT
var touch_caption := ""


func prepare(film: Session, arena: Stage, bindings: Keys) -> void:
	run = film
	stage = arena
	keys = bindings
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bold.base_font = FACE
	bold.variation_opentype = {0x77676874:810.}
	resized.connect(_viewport)
	_viewport()


func _viewport() -> void:
	keys.layout(size)
	ui = maxf(.087,keys.ui)
	w = size.x/ui
	h = size.y/ui
	portrait = keys.portrait
	queue_redraw()


func menu() -> Array:
	if paused:
		if run.state=="ending":
			return ["Досмотреть","Завершить"]
		return PAUSE
	return DOWN if run.state=="down" else []


func talk(id: String, clip: Dictionary) -> void:
	if clip.is_empty():
		return
	voice = Brief.who(run,id)
	line = str(clip.line)
	remaining = float(clip.seconds)+.173


func quiet() -> void:
	voice = ""
	line = ""
	remaining = .0
	chain = ""
	delay = .0
	danger = .0
	alerts.clear()


func event(cue: Dictionary) -> void:
	match cue.kind:
		"miss","spill":
			danger = .481
			chain = cue.text
			text_color = RED
			delay = .724
		"passed","wave":
			chain = cue.text
			text_color = MINT if cue.kind=="passed" else GOLD
			delay = 1.016
		"gate","boost","stamp","mic","key","home","private","archive":
			if str(cue.text)!="":
				var hue := GOLD if cue.kind=="private" else MINT
				alerts.append({"at":cue.at+Vector3.UP*.727,"text":cue.text,"ink":hue,"time":.0})
		"shutter":
			burst = .198
		"phase":
			index = 0
			if cue.text=="ending":
				won = .639
				alerts.clear()
		"win":
			won = .71


func step(dt: float) -> void:
	remaining = maxf(.0,remaining-dt)
	danger = maxf(.0,danger-dt)
	delay = maxf(.0,delay-dt)
	burst = maxf(.0,burst-dt)
	won = maxf(.0,won-dt)
	pulse = .5 if stage.calm else (.5+.5*sin(stage.ticks*7.89))
	for i in range(alerts.size()-1,-1,-1):
		alerts[i].time += dt
		if alerts[i].time>.82:
			alerts.remove_at(i)
	queue_redraw()


func _plate(rect: Rect2, tone: Color, radius := 11., shade := false) -> void:
	box.set_corner_radius_all(maxi(0,roundi(minf(rect.size.y*.5,radius))))
	if shade:
		box.bg_color = Color("#08152469")
		draw_style_box(box,Rect2(rect.position+Vector2(.0,3.),rect.size))
	box.bg_color = tone
	draw_style_box(box,rect)


func _width(text: String, px: int, strong := true) -> float:
	var font: Font = bold if strong else FACE
	return font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x


func _say(x: float, y: float, text: String, px := 20, tone := WHITE, width := -1., align := 0, strong := true, stroke := 0) -> void:
	if text.is_empty():
		return
	var font: Font = bold if strong else FACE
	var n := px
	if width>.0:
		while n>13 and _width(text,n,strong)>width:
			n -= 1
	var length := _width(text,n,strong)
	var p := Vector2(x,y+n*.355)
	if align==1:
		p.x -= length*.5
	elif align==2:
		p.x -= length
	if stroke>0:
		draw_string_outline(font,p.round(),text,HORIZONTAL_ALIGNMENT_LEFT,width,n,stroke,INK)
	draw_string(font,p.round(),text,HORIZONTAL_ALIGNMENT_LEFT,width,n,tone)


func _title(x: float, y: float, text: String, px := 20, tone := WHITE, width := -1., stroke := 0) -> void:
	_say(x,y,text,px,tone,width,1,true,stroke)


func _mark(key: String, p: Vector2, r: float, ink := WHITE, contrast := INK) -> void:
	G.glyph(self,key,p,r,ink,contrast)


func _meter(p: Vector2, size_px: Vector2, amount: float, tint: Color, parts := 1) -> void:
	var portion := size_px.x/parts
	var gap := 4. if parts>1 else .0
	for j in parts:
		var pos := p+Vector2.RIGHT*j*portion
		var span := Vector2(portion-gap,size_px.y)
		_plate(Rect2(pos,span),Color("#fff0d138"),2.)
		var ratio := clampf(amount*parts-j,.0,1.)
		if ratio>.01:
			_plate(Rect2(pos,span*Vector2(ratio,1.)),tint,2.)


func _point(p: Vector3) -> Vector2:
	return stage.project(p)/ui


func _pause() -> void:
	var p: Vector2 = keys.buttons.pause/ui
	draw_circle(p,27.,DARK,true,-1.,true)
	_mark("pause",p,15.,WHITE)


func _badge(p: Vector2, icon: String, tint: Color, r := 19., lit := false) -> void:
	draw_circle(p,r+2.,DARKER,true,-1.,true)
	draw_circle(p,r,tint,true,-1.,true)
	_mark(icon,p,r*.661,INK,tint)
	if lit:
		draw_arc(p,r+5.+pulse*3.,.0,TAU,38,WHITE,2.4,true)


func _bubble(at: Vector2, text: String, tint: Color, max_w := 216.) -> void:
	var width := minf(_width(text,18)+29.,max_w)
	var p := at.clamp(Vector2(width*.5+9.,91.),Vector2(w-width*.5-9.,h-107.))
	_plate(Rect2(p.x-width*.5,p.y-17.,width,35.),DARKER,10.,true)
	_title(p.x,p.y,text,18,tint,width-14.)


func _header() -> void:
	var a := run.act
	var squaring := run.key=="square"
	var wide := 298. if portrait else 319.
	var end := 212. if portrait else 256.
	var p := Vector2(21.,17.)
	var v := Vector2(w-92.-end,p.y)
	var sequence := "0%d"%int(run.plan.number)
	var head: String = a.stage_title if squaring else run.title
	var chapter := "ВОЛНА  %d / 3"%(mini(3,a.wave+1)) if squaring else "БРОД    /    "+sequence+"    /    06"
	if squaring and a.wave==3:
		chapter = "ФИНАЛ"
	if run.plan.practice:
		chapter += "    ·    ПРОБА"
	if a.easy:
		chapter += "    +"
	_plate(Rect2(p,Vector2(wide,66.)),DARK,14.,true)
	_badge(p+Vector2(35.,33.),TOOL[run.key],GOLD,21.)
	_say(p.x+68.,p.y+18.,chapter,13,GOLD,wide-81.)
	_say(p.x+68.,p.y+43.,head,22,WHITE,wide-78.)
	_plate(Rect2(v,Vector2(end,66.)),DARK,14.,true)
	var count := ""
	var n := 1
	var ratio := a.progress()
	var nameplate := a.label
	var fill := MINT
	match run.key:
		"chair":
			count = "%d / 6"%a.good
		"race":
			count = "%+.1f м"%a.margin
			nameplate = "ОТРЫВ"
			fill = RED if a.margin<.0 else MINT
		"square":
			n = int(a.goal)
			count = "%d / %d"%[a.success,n] if a.wave<3 else "%d %%"%roundi(a.permission*100.)
		_:
			n = a.goal
			count = "%d / %d"%[a.good+a.greedy,n]
	_say(v.x+15.,v.y+23.,nameplate,15,DUST,end-107.)
	_say(v.x+end-14.,v.y+23.,count,23,WHITE,91.,2)
	_meter(v+Vector2(15.,45.),Vector2(end-30.,8.),ratio,fill,n)
	if not portrait:
		_title(w*.5,37.,str(maxi(0,a.score-run.retry_count*75)),28,WHITE,263.,7)
	if run.key in ["shift","square"] and a.limit>.0 and a.started and not (squaring and a.pause>.0):
		var fraction := clampf(a.ttl/a.limit,.0,1.)
		var gauge := Vector2(w*.5-98.,91. if portrait else 63.)
		_plate(Rect2(gauge-Vector2.ONE*4.,Vector2(204.,15.)),DARKER,6.)
		_meter(gauge,Vector2(196.,7.),fraction,RED if fraction<.259 else GOLD)
	if run.key=="flash":
		_meter(p+Vector2(15.,61.),Vector2(wide-31.,4.),a.stamina,MINT)
	_pause()



func _split(point: Vector3, actual: float, office: bool) -> void:
	var left := _point(Vector3(-2.106,1.774,point.z))
	var right := _point(Vector3(2.106,1.774,point.z))
	# The same side of both finish lines always means the same choice.
	var y := clampf(minf(left.y,right.y),123.,h-211.)
	var cx := (left.x+right.x)*.5
	var offset := clampf(absf(right.x-left.x)*.5,117.,w*.298)
	for j in 2:
		var city := j==0
		var pos := Vector2(cx+(-offset if city else offset),y)
		var near := city and actual<=.113 or not city and actual>.113
		var tone := MINT if city else GOLD
		var title := "В город" if city else "Себе"
		if office:
			title = "Для всех" if city else "Доля мэра"
		_plate(Rect2(pos.x-76.,pos.y-21.,152.,43.),tone if near else DARKER,12.,true)
		_mark("home" if city else "envelope",pos+Vector2(-49.,.0),15.,INK if near else tone,tone if near else INK)
		_title(pos.x+18.,pos.y,title,19,INK if near else WHITE,103.)


func _path() -> void:
	var a := run.act
	if a.icon=="fork":
		_split(a.target,a.x,run.key=="race")
		return
	if run.key=="chair":
		var fair: Session.Chair = a
		var p := _point(fair.target+Vector3.UP*1.733)
		if fair.gates<6 and p.y>97. and p.y<h-139.:
			_badge(p,"arrow",MINT,17.,false)
		for i in fair.ROLLS.size():
			var d := float(fair.ROLLS[i])-fair.distance
			if d>-.126 and d<6.41 and not fair.shocks.has(i):
				var x := fair.roller(i)
				if absf(x-a.hero.x)<1.567:
					_badge(_point(Vector3(x,1.834,-fair.ROLLS[i])),"warn",RED,18.,true)
	else:
		var race: Session.Race = a
		if race.gate<9.61:
			var b := _point(race.target+Vector3.UP*1.353)
			_badge(b,"arrow",MINT,22.,true)
		if race.incoming<5.521 and race.incoming>.216:
			var j := _point(race.target+Vector3.UP*1.174)
			_badge(j,"jump",GOLD,20.,race.ready())
		var seal := "Ты" if race.margin>=.0 else "Зам"
		var limit := 296.
		if portrait:
			limit = 226.
		var middle := Vector2(w*.5,113. if portrait else 87.)
		_plate(Rect2(middle-Vector2(limit*.5,6.),Vector2(limit,12.)),DARKER,6.)
		var base := Vector2(middle.x-limit*.5,middle.y)
		var t := race.distance/race.END
		draw_circle(base+Vector2.RIGHT*(race.opp_dist/race.END)*limit,7.9,GOLD,true,-1.,true)
		draw_circle(base+Vector2.RIGHT*t*limit,8.7,INK,true,-1.,true)
		draw_circle(base+Vector2.RIGHT*t*limit,6.4,MINT,true,-1.,true)
		if race.distance<.823:
			_title(base.x-26.,base.y,seal,16,MINT,42.,6)


func _load() -> void:
	var a: Session.Roofs = run.act
	if a.falling or a.grace>.34:
		return
	var p := _point(a.target)
	var q := _point(a.cursor+Vector3.UP*.16)
	var hue := RED if a.spot<0 else (MINT if a.spot<5 else GOLD)
	draw_dashed_line(p,q,DARKER,6.,8.)
	draw_dashed_line(p,q,hue,3.,8.)
	draw_arc(p,18.+pulse*4.,.0,TAU,36,DARKER,7.,true)
	draw_arc(p,18.+pulse*4.,.0,TAU,36,hue,3.,true)
	draw_circle(p,4.,hue,true,-1.,true)
	_badge(q,"drop",hue,17.,a.ready())
	if a.spot>=0:
		_bubble(p+Vector2(.0,48.),"Дом" if a.spot<5 else "Навес зама",hue,177.)


func _camera() -> void:
	var a: Session.Flash = run.act
	if a.shutter>.0:
		_paper(a)
		return
	var p := _point(a.cursor)
	var half := clampf(_point(a.cursor+Vector3.RIGHT*a.oblique).distance_to(p),49.,112.)
	var t := Vector2(half,half*1.578)
	var hue := RED if a.hidden else (MINT if a.ready() else WHITE)
	var size_r := 27.
	for x: float in [-1.,1.]:
		for y: float in [-1.,1.]:
			var u := p+t*Vector2(x,y)
			var corner := PackedVector2Array([u-Vector2(size_r*x,.0),u,u-Vector2(.0,size_r*y)])
			draw_polyline(corner,DARKER,8.,true)
			draw_polyline(corner,hue,4.,true)
	draw_circle(p,4.7,INK,true,-1.,true)
	draw_circle(p,2.8,hue,true,-1.,true)
	if a.hidden:
		_badge(p-Vector2.UP*(t.y-5.),"warn",RED,21.)
	elif a.ready():
		_bubble(p-Vector2.UP*(t.y+29.),a.line,MINT,281.)
	for j in 2:
		var point := _point(a.figure(j)+Vector3.UP*1.933)
		if point.x<52. or point.x>w-52.:
			var toward := -1. if point.x<.0 else 1.
			var origin := Vector2(w*.5+(w*.5-42.)*toward,h*.439)
			_badge(origin,"hall" if j==0 else "heart",MINT if j==0 else GOLD,22.)
			G.arrow(self,origin+Vector2.DOWN*41.,15.,Vector2.RIGHT*toward,WHITE)


func _paper(a: Session.Flash) -> void:
	# The photograph is the real camera close-up through this paper aperture.
	var x := w*.5
	var y := h*.5
	var cut := Vector2(minf(238.,w*.362),minf(211.,h*.299))
	var tone := MINT if a.winner=="smetanin" else GOLD
	var top := y-cut.y
	var bottom := y+cut.y
	var side := x-cut.x
	draw_rect(Rect2(.0,.0,w,top),DIM)
	draw_rect(Rect2(.0,bottom,w,h-bottom),DIM)
	draw_rect(Rect2(.0,top,side,2.*cut.y),DIM)
	draw_rect(Rect2(x+cut.x,top,side,2.*cut.y),DIM)
	var extra := 17.
	draw_rect(Rect2(x-cut.x-extra,top-57.,2.*(cut.x+extra),57.),CAP)
	draw_rect(Rect2(x-cut.x-extra,bottom,2.*(cut.x+extra),54.),CAP)
	for d: float in [-1.,1.]:
		var q := x+d*(cut.x+extra*.5)
		draw_rect(Rect2(q-extra*.5,top,extra,2.*cut.y),CAP)
	draw_rect(Rect2(x-cut.x,top,cut.x*2.,cut.y*2.),INK,false,3.)
	_title(x,top-30.,NEWS[mini(a.stage,2)],28,PRESS,2.*cut.x-24.)
	_title(x,bottom+24.,a.printed,23,INK,2.*cut.x-26.)
	_badge(Vector2(x+cut.x-6.,top+16.),"camera",tone,24.)


func _dispatch() -> void:
	var a: Session.Shift = run.act
	var center := _point(Vector3.UP*1.594)
	if not a.locked:
		var hue: Color = SERVICE[a.at]
		_badge(center,a.stamp,hue,24.,a.focus==a.at and a.ready())
		var arrow := _point(a.cursor+Vector3.UP*1.016)
		var selected := a.focus==a.at or a.focus==2
		var crossing := GOLD if a.focus==2 else (MINT if selected else WHITE)
		draw_circle(arrow,19.,DARK,true,-1.,true)
		G.arrow(self,arrow,16.,arrow-center,crossing)
		var demand := _point(a.target+Vector3.UP*1.466)
		draw_arc(demand,31.+pulse*4.,.0,TAU,42,hue,3.,true)
		var lower := _point(Vector3(.0,1.11,3.887))
		_bubble(lower+Vector2(.0,24.),"Мой парад",GOLD,148.)


func _hearing() -> void:
	var a: Session.Square = run.act
	if a.pause>.0:
		return
	var hint := MINT if a.ready() else GOLD
	match a.wave:
		0:
			if a._scored:
				return
			var p := _point(a.boat+Vector3.UP*.385)
			draw_arc(p,24.,-.5*PI,TAU*a.caution-PI*.5,40,hint,4.,true)
			if a.caution>.466:
				_badge(p+Vector2.UP*46.,"stamp",hint,17.,a.ready())
		1:
			var where := _point(a.target+Vector3.UP*.307)
			_badge(where,"mic",hint,18.)
			draw_arc(where,26.,.0,TAU,37,DARKER,5.,true)
			draw_arc(where,26.,-PI*.5,TAU*a.answer-PI*.5,37,MINT,4.,true)
		2:
			if not a._scored:
				var key := _point(a.key_position)
				draw_arc(key,36.+pulse*4.,.0,TAU,46,hint,3.,true)
				if a.ready():
					_badge(key+Vector2.UP*51.,"jump",MINT,17.)
		3:
			for side: float in [-1.,1.]:
				var pos := _point(Vector3(side*a.REACH,2.667,a.REAR-.537))
				var title := "Городу" if side<.0 else "Оставь себе"
				if side>.0 and run.plan.ready and not run.plan.practice:
					title = "Забрать всё"
				_bubble(pos,title,MINT if side<.0 else GOLD)
			if a.podium!="":
				var pin := _point(a.hero+Vector3.UP*2.13)
				draw_arc(pin,36.,.0,TAU,47,DARKER,7.,true)
				draw_arc(pin,36.,-PI*.5,TAU*a.permission-.5*PI,47,hint,4.,true)


func _spot() -> void:
	match run.key:
		"chair","race": _path()
		"roofs": _load()
		"flash": _camera()
		"shift": _dispatch()
		"square": _hearing()
	for chip in alerts:
		var p: Vector2 = _point(chip.at)+Vector2.UP*chip.time*65.
		if p.y>83. and p.y<h-83.:
			_title(p.x,p.y,chip.text,24,chip.ink,181.,6)



func _button(key: String, main: bool, hue: Color) -> void:
	var p: Vector2 = keys.buttons[key]/ui
	var r := float(Keys.RADIUS[key])
	var held := keys.primary() if main else keys.secondary()
	var ready := Brief.trigger(run) if main else run.act.secondary_cd<=.0
	var lit := held or ready and main
	var icon := run.act.tool if main else run.act.other
	draw_circle(p,r+4.,DARKER,true,-1.,true)
	draw_circle(p,r,hue if lit else BLACK,true,-1.,true)
	draw_arc(p,r,.0,TAU,54,hue,3.3,true)
	_mark(icon,p,r*.474,INK if lit else hue,hue if lit else INK)
	if ready and main:
		draw_arc(p,r+6.+pulse*6.,.0,TAU,51,WHITE,3.,true)
	if not ready and not main:
		draw_arc(p,r*.76,.0,TAU*clampf(run.act.secondary_cd/2.55,.0,1.),41,RED,4.,true)
	var tag := Brief.action(run,main)
	var label_width := minf(111.,_width(tag,15)+20.)
	_plate(Rect2(p.x-label_width*.5,p.y+r-9.,label_width,24.),DARKER,6.)
	_title(p.x,p.y+r+3.,tag,15,hue,label_width-9.)


func _touch() -> void:
	var origin := keys.center/ui
	var r := float(Keys.RADIUS.stick)
	draw_circle(origin,r,BLACK,true,-1.,true)
	draw_arc(origin,r,.0,TAU,55,FOIL,3.,true)
	for j in 4:
		var direction := Vector2.UP.rotated(j*.5*PI)
		var offset := direction.orthogonal()*10.
		draw_colored_polygon([origin+direction*72.,origin+direction*57.+offset,origin+direction*57.-offset],FOIL)
	var point := origin+keys.motion()*r*.62
	draw_circle(point,r*.434,DARKER,true,-1.,true)
	draw_arc(point,r*.434,.0,TAU,36,MINT if keys.drag.length()>.18 else WHITE,3.,true)
	var aim := run.act.aim
	if run.key=="chair" or run.key=="race":
		aim = Vector2(aim.x*4.291,-.431)
	if run.key=="square" and run.act.wave==3 and run.act.podium=="":
		aim = Vector2.ZERO
	if aim.length()>.1:
		G.arrow(self,origin+aim.normalized()*r*.678,15.,aim,MINT)
	_button("attack",true,GOLD)
	_button("dash",false,MINT)


func _hotkey(p: Vector2, key: String, meaning: String, hue: Color, held: bool, max_w: float) -> void:
	var lw := _width(key,15)+21.
	var area := Rect2(p.x,p.y-15.,lw,31.)
	_plate(area,hue if held else DARKER,7.)
	if not held:
		draw_line(Vector2(area.position.x+6.,area.end.y),Vector2(area.end.x-6.,area.end.y),hue,2.8,true)
	_title(area.get_center().x,p.y,key,15,INK if held else hue)
	_say(area.end.x+12.,p.y,meaning,17,WHITE,max_w-lw-18.)


func _two_columns() -> bool:
	return run.key=="square" and not touch and not portrait


func _keys() -> void:
	var pad := keys.method=="pad"
	var width := minf(617.,w-25.)
	var y := h-38.
	var first := w*.5-width-7. if _two_columns() else w*.5-width*.5
	_plate(Rect2(first,y-26.,width,54.),DARK,14.,true)
	_hotkey(Vector2(first+15.,y),"L" if pad else "WASD",Brief.move(run),MINT,keys.motion().length()>.09,171.)
	_hotkey(Vector2(first+199.,y),"A" if pad else "Пробел",Brief.action(run,true),GOLD,keys.primary(),205.)
	_hotkey(Vector2(first+411.,y),"B" if pad else "Shift",Brief.action(run,false),MINT,keys.secondary(),195.)


func _tag(anchor: Vector2, top: String, text: String, width: float, hue: Color, plain := false) -> void:
	var high := 89. if not plain else 56.
	var room := width-34.
	var lines := PackedStringArray()
	var raw := text
	if _width(raw,18,false)>room:
		var split := raw.rfind(" ",roundi(raw.length()*.587))
		if split>4:
			lines.append(raw.left(split))
			raw = raw.substr(split+1)
	lines.append(raw)
	if lines.size()>1:
		high += 13.
	var x := anchor.x
	var y := anchor.y-high
	_plate(Rect2(x-width*.5,y,width,high),DARKER,14.,true)
	if not plain:
		_title(x,y+22.,top,18,hue,room)
	for i in lines.size():
		var offset := 28. if plain else 57.
		if lines.size()>1:
			offset -= 7.
		_say(x,y+offset+i*24.,lines[i],18 if plain else 20,WHITE,room,1,false)


func _coach() -> void:
	var a := run.act
	var touch_h := (213. if portrait else 6.) if touch else 81.
	var y := h-touch_h-13.
	var width := minf(w-36.,616.)
	if touch and not portrait:
		width = minf(w-616.,633.)
	var center := w*.5
	# The crowd at the near microphone, the seal, and both voting circles
	# stay visible even when a claimant has two lines of dialogue.
	if _two_columns():
		width = 612.
		center = w*.5+314.
		y = h-11.
	var bonus := .0
	if remaining>.0 and not line.is_empty():
		_tag(Vector2(center,y),voice,line,width,GOLD)
		bonus = 103.
	elif run.key=="square" and a.wave<3 and not a.unit.is_empty():
		var call: String = str(a.unit.caption)
		if call=="":
			call = str(a.unit.sign)
		_tag(Vector2(center,y),str(a.unit.name),call,width,MINT)
		bonus = 106.
	elif not a.started or a.age<3.1 or run.key=="square" and a.wave==3 or run.key=="shift" and a.index<2:
		_tag(Vector2(center,y),"",Brief.caption(run),width,GOLD,true)
		bonus = 63.
	var button := "кнопку" if touch else ("A" if keys.method=="pad" else "пробел")
	var label := Brief.prompt(run,button)
	var hue := GOLD if Brief.trigger(run) else WHITE
	if delay>.0:
		label = chain
		hue = text_color
	if bonus>.0 and not portrait and (run.key=="square" or remaining>.0 or touch):
		# Put the command beside the action, not on top of the appeal text.
		if touch:
			center = w-139.
			y = h-238.
		elif _two_columns():
			center = w*.5-314.
			y = h-93.
		else:
			center = 152.
			y = h-71.
	else:
		y -= bonus+19.
		if touch and not portrait and bonus<=.0:
			y -= 22.
	var length := minf(279.,_width(label,20)+76.)
	var body := Vector2(center,y)
	_plate(Rect2(body.x-length*.5,body.y-20.,length,41.),DARKER,13.,true)
	var target := body+Vector2(-length*.5+24.,.0)
	var ring := a.tool if Brief.trigger(run) else a.icon
	if delay>.0:
		ring = "warn" if text_color==RED else "star"
	if run.key=="square" and a.wave==3 and a.podium=="":
		ring = "fork"
	_mark(ring,target,13.,hue)
	_title(body.x+15.,body.y,label,20,hue,length-60.)


func _film() -> void:
	var opening := run.state=="opening"
	var top := 25.
	var center := w*.5
	var gap := 21.
	var title := run.title if opening else Brief.conclusion(run)
	if not opening and run.key=="square" and run.act.verdict=="crown" and run.finale<.566:
		title = "Решение площади"
	var width := minf(w-132.,maxf(274.,_width(title,25)+66.))
	_plate(Rect2(gap,top-8.,width,72.),DARKER,14.,true)
	_say(gap+19.,top+11.,Brief.LOCATION[run.key] if opening else "РЕШЕНО",14,MINT if opening else GOLD,width-32.)
	_say(gap+18.,top+39.,title,25,WHITE,width-35.)
	_pause()
	if not opening:
		for j in 3:
			var point := Vector2(gap+27.+j*42.,top+88.)
			draw_circle(point,18.,DARKER,true,-1.,true)
			_mark("star",point,14.,GOLD if j<run.act.stars else FOIL)
	if remaining>.0:
		var nameplate := voice
		if run.key=="square" and stage.speaking in run.plan.crew:
			var claim: Dictionary = run.plan.crew[stage.speaking]
			if claim.get("amount",0)>0 and opening:
				nameplate += "    ·    %d ₽"%claim.amount
		_tag(Vector2(center,h-66.),nameplate,line,minf(774.,w-38.),GOLD)
	elif opening:
		_tag(Vector2(center,h-66.),"",Brief.caption(run),minf(714.,w-28.),GOLD,true)
	elif run.key=="square" and run.act.verdict!="":
		_tag(Vector2(center,h-66.),"",str(Session.Journal.FINALS[run.act.verdict][1]),minf(788.,w-38.),GOLD,true)
	var next := "К делу" if opening else "Дальше"
	next += "    ·    "+("коснись" if touch else ("A" if keys.method=="pad" else "пробел"))
	var span := _width(next,16)+35.
	var point := Vector2(center,h-33.)
	_plate(Rect2(point.x-span*.5,point.y-17.,span,35.),DARKER,10.)
	_title(point.x,point.y,next,16,WHITE)


func _menu() -> void:
	var rows := menu()
	var origin := w*.5
	var mid := h*.5
	draw_rect(Rect2(.0,.0,w,h),Color("#0a152075"))
	var height := 219.+rows.size()*59.
	_plate(Rect2(origin-246.,mid-height*.5,492.,height),DARKER,21.,true)
	var top := mid-height*.5
	_title(origin,top+31.,run.plan.title.to_upper(),16,GOLD,438.)
	_title(origin,top+70.,"Пауза" if paused else run.act.line,28,WHITE,453.)
	for j in rows.size():
		var rect := keys.option_rect(j,rows.size())
		rect = Rect2(rect.position/ui,rect.size/ui)
		var lit := j==index
		var color := INK if lit else WHITE
		_plate(rect,GOLD if lit else Color("#203e4f"),11.)
		_mark("play" if j==0 else ("arrow" if j==1 and rows.size()>2 else "home"),Vector2(rect.position.x+28.,rect.get_center().y),13.,color)
		_title(origin+8.,rect.get_center().y,rows[j],20,color,311.)
	var info := "Можно продолжить отсюда"
	if not paused:
		info = "Повтор с этой волны" if run.key=="square" else "За повтор денег не берём"
		if run.retry_count>=1:
			info += "  ·  легче"
	_title(origin,mid+height*.5-33.,info,16,DUST,459.)


func _draw() -> void:
	if run==null or not is_instance_valid(stage) or keys.buttons.is_empty():
		return
	touch = keys.method=="touch"
	draw_set_transform(Vector2.ZERO,.0,Vector2.ONE*ui)
	if run.state=="live":
		_spot()
		_header()
		if touch:
			_touch()
		else:
			_keys()
		if run.key!="flash" or run.act.shutter<=.0:
			_coach()
	elif run.state in ["opening","ending"]:
		_film()
	if danger>.0 and not stage.calm:
		draw_rect(Rect2(.0,.0,w,h),Color(1.,.094,.035,danger*.23),false,19.)
	if burst>.0 and not stage.calm:
		draw_rect(Rect2(.0,.0,w,h),Color(1.,.956,.774,burst*3.27))
	if paused or run.state=="down":
		_menu()

