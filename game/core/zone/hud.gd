extends "paper.gd"
const Stage:=preload("stage.gd")
const Chapter:=Stage.Chapter
const Story:=Chapter.Story
const Record:=Chapter.Record
const Plan:=Chapter.Plan
const Games:=Chapter.Games
const Controls:=preload("controls.gd")
const COVER:=preload("res://art/brod/zone.png")
var stage:Stage
var chapter:Chapter
var device:Controls
var pointer:=Vector2(-1.,-1.)
var stick_radius:=72.
var stick_center:=Vector2.ZERO
var buttons:Dictionary={}
var notice:=""
var remaining:=.0
var _time:=.0
var _cue:=""
var _locations:Dictionary={}
var _touch:=false
var _last:=""
var _chimes:=.0


func build(live:Stage,ch:Chapter,controls:Controls) -> void:
	name="GettingOut"
	prepare()
	stage=live
	chapter=ch
	device=controls


func present(dt:float,caption:String) -> void:
	var status:=chapter.mode+chapter.page+str(chapter.paused)+str(chapter.person)
	if status!=_last:
		buttons.clear()
		pointer=Vector2(-1.,-1.)
		_last=status
	_touch=device.touch and not device.pad
	if not chapter.paused:
		_time+=dt
		remaining=maxf(.0,remaining-dt)
		_chimes=maxf(.0,_chimes-dt)
	_cue=caption
	queue_redraw()


func toast(message:String) -> void:
	notice=message
	remaining=2.307


func hit(p:Vector2) -> String:
	# The last painted target is foremost; the small close button and
	# interactive contact tags should win over a background map.
	var keys:=buttons.keys()
	for j in range(keys.size()-1,-1,-1):
		if buttons[keys[j]].has_point(p):
			return keys[j]
	return ""


func look_enabled() -> bool:
	return not chapter.paused and chapter.mode in ["walk","tray"]


func _draw() -> void:
	buttons.clear()
	_locations.clear()
	if not is_instance_valid(stage):
		return
	if chapter.paused:
		_pause_panel()
		return
	match chapter.mode:
		"intro":
			_cover()
		"walk":
			_workbar()
			_pins(false)
			_feet(false)
		"map":
			_map()
		"talk":
			_talk()
		"tray":
			_soup()
			_feet(true)
		"table","crown":
			_match()
		"pairs":
			_memory()
		"beat":
			_music()
		"stamp":
			_file()
		"closing":
			_exit()
		"result":
			_end()
	if chapter.mode not in ["map","result","closing","intro"]:
		_round("pause",Vector2(size.x-55.,52.),"pause",29.)
	if chapter.mode in ["walk","tray"] and (remaining>.0 or _cue!=""):
		var summary:=notice if remaining>.0 else _cue
		var w:=clampf(_fonts[1].get_string_size(summary,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+39.,217.,minf(768.,size.x-414.))
		var center:=Vector2(size.x*.5,size.y-126.)
		box(Rect2(center-Vector2(w*.5,23.),Vector2(w,46.)),GLASS,19)
		type(summary,center,21,GOLD if remaining>.0 else MILK,1,1,w-28.)


func _round(id:String,p:Vector2,picture:String,r:=29.,selected:=false) -> void:
	var active:=device.down(id) or selected
	var tint:=GOLD if active else GLASS
	var c:=INK if active else MILK
	buttons[id]=Rect2(p-Vector2.ONE*(r+6.),Vector2.ONE*(r+6.)*2.)
	draw_circle(p+Vector2.DOWN*3.,r,SHADOW,true,-1.,true)
	draw_circle(p,r,tint,true,-1.,true)
	ring(p,r-1.,Color(MILK,.274),1.4)
	icon(picture,p,c,r*.566)


func _option(info:Dictionary,rect:Rect2,highlight:bool,light:=false) -> void:
	var key:String=info.id
	var label:String=info.label
	var tone:=int(info.get("tone",0))
	buttons[key]=rect
	var hovered:=rect.has_point(pointer)
	var active:=highlight or hovered
	var bg:=GOLD if light and active else (TEAL if tone!=1 else TOMATO) if active else (GLASS if light else Color("#ecdfc5"))
	var foreground:=NIGHT if light and active else MILK if light or active else RUST if tone==1 else INK
	var border:=GOLD if hovered else (RIM if not active else bg)
	box(rect,bg,10,border,2 if light or not active or hovered else 0)
	var center:=rect.get_center()
	var pos:=Vector2(rect.position.x+19.,center.y)
	if key=="heard":
		var item:Dictionary=chapter.book.memories[chapter.spot]
		icon(item.token,pos+Vector2.RIGHT*9.,foreground,14.)
		pos.x+=32.
	type(label,pos,22,foreground,1,0,rect.end.x-pos.x-47.)
	if active:
		if device.pad:
			ring(Vector2(rect.end.x-27.,center.y),13.,foreground,1.53)
			type("A",Vector2(rect.end.x-27.,center.y),16,foreground,2,1)
		else:
			icon("right",Vector2(rect.end.x-28.,center.y),foreground,12.)


func _options(x:float,y:float,w:float,h:float=53.,gap:float=9.,light:bool=false) -> void:
	var choices:=chapter.menu()
	for i:int in choices.size():
		_option(choices[i],Rect2(x,y+i*(h+gap),w,h),i==chapter.focus,light)


func _cover() -> void:
	var dim:=COVER.get_size()
	var scale_factor:=maxf(size.x/dim.x,size.y/dim.y)
	var target:=dim*scale_factor
	draw_texture_rect(COVER,Rect2((size-target)*.5,target),false)
	draw_texture_rect(_grad,Rect2(Vector2.ZERO,size),false)
	var x:=maxf(56.,size.x*.061)
	var y:=size.y*.5-243.
	box(Rect2(x,y,273.,39.),GOLD,7)
	type("ОСОБАЯ ГЛАВА   /   БРОД",Vector2(x+15.,y+20.),17,INK,2)
	type("Двор № 12",Vector2(x-3.,y+111.),82,MILK,2,0,590.)
	var reason:String={"practice":"Тренировка","traffic":"После суда","bus":"Маршрутка"}.get(chapter.book.reason,"Приговор")
	icon("clock",Vector2(x+14.,y+188.),GOLD,16.)
	type(reason+"    ·    "+Record.hours(chapter.book.card.minutes),Vector2(x+44.,y+188.),23,GOLD,1)
	copy(split_text("Заработай три отметки и выйди своим. Или назови знакомых и сократи срок. В городе это запомнят.",24,475.),Vector2(x,y+248.),24,32.,MILK)
	_options(x,y+364.,349.,61.,11.,true)
	if not _touch:
		_shortcut(Vector2(x,y+520.),"A   Выбрать     B   Назад" if device.pad else "Стрелки    /    E   Выбрать")


func _pause_panel() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color(.036,.079,.098,.62))
	var count:=chapter.menu().size()
	var panel:=Rect2(Vector2.ZERO,Vector2(503.,258.+count*65.))
	panel.position=(size-panel.size)*.5
	card(panel)
	var x:=panel.position.x+35.
	var y:=panel.position.y
	type("ДВОР   /   № 12",Vector2(x,y+46.),18,TEAL,2)
	type("Пауза",Vector2(x,y+96.),46,INK,2)
	var info:="В тренировке прогресс не записывается." if chapter.book.practice else "Отметки и результаты дел сохранятся. В теннисе — со следующей подачи."
	copy(split_text(info,19,425.),Vector2(x,y+154.),19,24.,MUTED)
	_options(x,y+218.,panel.size.x-70.,56.)


func _talk() -> void:
	var ch:=chapter
	var w:=minf(547.,size.x*.462)
	var wrap:=w-77.
	var text_size:=22 if _touch else 21
	var lines:=split_text(ch.words,text_size,wrap)
	var row:=29. if _touch else 28.
	var h:=184.+lines.size()*row+ch.buttons.size()*62.
	var y:=maxf(32.,(size.y-h)*.49)
	var x:=size.x-w-maxf(72.,size.x*.064)
	var rect:=Rect2(x,y,w,h)
	card(rect)
	x+=35.
	var who:=Story.host_name(ch.spot)
	var tone:=TEAL
	if ch.page in ["sign","deal","bet","stamp"]:
		tone=TOMATO
	type(who.to_upper(),Vector2(x,y+42.),18,tone,2,0,w-155.)
	rule(Vector2(x,y+67.),w-70.)
	type(ch.title,Vector2(x,y+106.),33,INK,2,0,wrap)
	copy(lines,Vector2(x,y+151.),text_size,row,INK,0,wrap)
	var yy:=y+169.+lines.size()*row
	_options(x,yy,w-70.,53.)
	if ch.page=="personal":
		var info:Dictionary=ch.book.memories[ch.spot]
		icon(info.token,Vector2(x+w-103.,y+43.),tone,15.)
	if ch.page in ["offer","rating"] and ch.book.level(ch.spot)<0:
		var tag:=Rect2(x,y-23.,235.,39.)
		box(tag,TEAL,8)
		type("Чуть проще в этот раз",tag.get_center(),17,MILK,1,1)
	if ch.page=="rating" and ch.action and ch.action.kind!="stamp":
		var pos:=Vector2(x-209.,rect.end.y-68.)
		box(Rect2(pos,Vector2(153.,53.)),GLASS,14)
		_stars(pos+Vector2(31.,26.),ch.action.rating,46.)


func _stars(p:Vector2,n:int,gap:=41.) -> void:
	for i in 3:
		icon("star",p+Vector2.RIGHT*gap*i,GOLD if i<n else Color("#76858a"),18.)


func _workbar() -> void:
	var b:=chapter.book
	var x:=27.
	var y:=23.
	var count:=b.marks()
	var w:=413.
	box(Rect2(x,y,w,62.),GLASS,15)
	type("ДЕЛА",Vector2(x+17.,y+31.),16,DIM,2)
	for i in 3:
		var p:=Vector2(x+95.+i*36.,y+31.)
		if i<count or b.snitch():
			draw_circle(p,13.,MINT,true,-1.,true)
			icon("check",p,INK,10.)
		else:
			ring(p,12.,Color(DIM,.551),2.)
	rule(Vector2(x+199.,y+30.),.0)
	draw_line(Vector2(x+202.,y+15.),Vector2(x+202.,y+47.),Color(DIM,.42),1.4)
	icon("respect",Vector2(x+229.,y+31.),GOLD,15.)
	type("Уважение   %+d"%int(b.card.respect),Vector2(x+252.,y+31.),19,MILK,1,0,144.)
	var goal:="Три разных дела    /    Или к Вере за сделкой"
	if b.snitch():
		goal="Подпись поставлена    /    Забери вещи"
	elif b.released():
		goal="Стол или свобода?   /   Шайба ждёт" if b.can_bet() else "Пора на волю   /   Вера у ворот"
	elif b.card.bun=="kept":
		goal="Отнеси булку Вите Клавише"
	elif b.card.post and b.card.amends=="":
		goal="Письмо   /   Собрано %d из 3"%b.card.boats.size()
	elif b.can_bet():
		goal="Лёня Шайба зовёт сыграть за авторитет"
	var width:=_fonts[1].get_string_size(goal,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+30.
	box(Rect2(x,y+71.,width,36.),GLASS,9)
	type(goal,Vector2(x+15.,y+89.),17,MILK)
	var nav:=Rect2(size.x-274.,23.,164.,60.)
	buttons.map=nav
	box(nav,GLASS,14)
	icon("map",nav.position+Vector2(30.,30.),GOLD,16.)
	type("План" if _touch else ("Y   План" if device.pad else "M   План"),nav.position+Vector2(59.,30.),20,MILK,1)
	if chapter.going!="":
		var rect:=Rect2(size.x*.5-131.,25.,262.,52.)
		box(rect,GLASS,12)
		type("Иду  ·  "+Plan.NAMES[chapter.going],rect.get_center(),19,GOLD,1,1,237.)


func _map() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color(.043,.068,.078,.35))
	box(Rect2(29.,24.,493.,74.),GLASS,14)
	type("План двора",Vector2(48.,61.),27,MILK,2)
	type("Выбери, к кому идти",Vector2(248.,61.),18,DIM)
	_pins(true)
	var p:=stage.screen(stage.cast.hero.position+Vector3.UP*1.22)
	draw_circle(p,14.,INK,true,-1.,true)
	draw_circle(p,8.,GOLD,true,-1.,true)
	ring(p,21.,GOLD,2.)
	var back:=Rect2(size.x-217.,28.,183.,56.)
	_option({"id":"back","label":"Во двор"},back,chapter.selection()=="back",true)
	if not _touch:
		_shortcut(Vector2(38.,size.y-40.),"Стик    /    A   Идти" if device.pad else "Стрелки    /    E   Идти    /    M   Закрыть")


func _pin_color(id:String,on_plan:bool) -> Color:
	if on_plan and chapter.selection()=="go_"+id or not on_plan and chapter.near==id:
		return GOLD
	if chapter.book.done(id) or id=="post" and chapter.book.card.amends!="":
		if id=="table" and chapter.book.can_bet():
			return ALERT
		return MINT
	if id=="gate" and chapter.book.released():
		return MINT
	if id in Plan.JETS:
		return GOLD
	return MILK


func _pin(id:String,p:Vector2,full:bool,palette:Color,numbered:bool=false) -> void:
	var label:String=Plan.NAMES[id]
	var icon_id:=id
	if id in Plan.JETS:
		icon_id="letter"
	if id=="table" and chapter.book.can_bet():
		label="На авторитет"
	if id=="gate" and chapter.book.released():
		label="На волю"
	var w:=maxf(134.,_fonts[1].get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+62.) if full else 44.
	var h:=49. if full else 44.
	var area:=Rect2(p.x-w*.5,p.y-h,w,h)
	if numbered:
		area.position.x=clampf(area.position.x,16.,size.x-w-16.)
		area.position.y=clampf(area.position.y,27.,size.y-area.size.y-23.)
	for existing:Rect2 in _locations.values():
		if existing.intersects(area):
			if not full:
				return
			area.position.y=existing.position.y-h-7.
			if area.position.y<19.:
				area.position.y=existing.end.y+7.
	_locations[id]=area
	var code:="go_"+id
	var selected:=palette==GOLD or area.has_point(pointer)
	var bg:=palette if selected else GLASS
	var front:=INK if selected else palette
	buttons[code]=area.grow(3.)
	var end:=Vector2(area.get_center().x,area.end.y)
	draw_colored_polygon(PackedVector2Array([end+Vector2(-7.,-1.),end+Vector2(7.,-1.),end+Vector2.DOWN*7.]),bg)
	box(area,bg,13 if full else 22)
	icon(icon_id,area.position+Vector2(22.,h*.5),front,15.)
	if full:
		type(label,area.position+Vector2(46.,h*.5),19,front,1,0,w-52.)


func _pins(on_plan:bool) -> void:
	var spots:=chapter.locations()
	if chapter.near in spots:
		spots.erase(chapter.near)
		spots.push_front(chapter.near)
	for id:String in spots:
		var p:=stage.screen(Plan.xyz(Plan.actor(id),.713 if id in Plan.JETS else 2.054))
		if on_plan:
			if id=="post":
				p.x+=33.
			if id=="gate":
				p.y+=52.
			if id=="pairs":
				p.y+=37.
			_pin(id,p,true,_pin_color(id,true),true)
			continue
		if not p.is_finite() or p.x<42. or p.x>size.x-42. or p.y<72. or p.y>size.y-121. or p.y<191. and p.x<462. or p.y<152. and p.x>size.x-254.:
			continue
		var show_label:=chapter.near==id or id==chapter.going or chapter.position.distance_to(Plan.approach(id))<5.31
		_pin(id,p,show_label,_pin_color(id,false))


func _shortcut(p:Vector2,message:String) -> void:
	var w:=_fonts[1].get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+35.
	box(Rect2(p.x,p.y-20.,w,40.),Color(NIGHT,.872),11)
	type(message,p+Vector2.RIGHT*17.,17,MILK,1)


func _feet(carry:bool) -> void:
	var pos:=Vector2(size.x*.5,size.y-61.)
	if _touch:
		stick_center=Vector2(146.,size.y-144.)
		stick_radius=75.
		buttons.stick=Rect2(stick_center-Vector2.ONE*118.,Vector2.ONE*236.)
		draw_circle(stick_center,95.,Color(NIGHT,.418),true,-1.,true)
		ring(stick_center,90.,Color(MILK,.53),2.42)
		for i in 4:
			icon(["right","down","left","up"][i],stick_center+Vector2.from_angle(i*PI*.5)*73.,Color(MILK,.713),11.)
		draw_circle(stick_center+device.drag*63.,39.,Color(PAPER,.92),true,-1.,true)
		var run:=Vector2(size.x-104.,size.y-102.)
		_action("run",run,"Бег",55.)
		if carry or chapter.near!="":
			_action("accept",run+Vector2(-142.,-43.),"Ровнее" if carry else "Говорить" if chapter.near in Chapter.TASKS else "Взять",68.)
		return
	if not carry and chapter.near!="":
		var label:=Story.host_name(chapter.near) if chapter.near in Chapter.TASKS else "Поднять кораблик"
		var rect:=Rect2(pos.x-172.,pos.y-32.,344.,64.)
		_option({"id":"accept","label":("A    " if device.pad else "E    ")+label},rect,true,true)
	elif carry:
		_shortcut(Vector2(32.,size.y-46.),"Стик   Нести     /     A   Ровнее" if device.pad else "W A S D    Нести     /     Пробел    Ровнее")
	else:
		_shortcut(Vector2(28.,size.y-45.),"Стик   Шаг     /     A   Говорить     /     Y   План" if device.pad else "W A S D   Шаг     /     E   Говорить     /     Мышь   Обзор")
		if chapter.step_time<9. and chapter.going=="":
			_shortcut(Vector2(size.x-386.,size.y-45.),"Выбери значок, чтобы подойти")


func _action(id:String,p:Vector2,label:String,r:=55.,hot:=false) -> void:
	var active:=hot or device.down(id)
	var bg:=GOLD if active else GLASS
	var front:=INK if active else MILK
	buttons[id]=Rect2(p-Vector2.ONE*(r+4.),Vector2.ONE*(r+4.)*2.)
	draw_circle(p,r,bg,true,-1.,true)
	ring(p,r-4.,Color(front,.314),2.)
	type(label,p,21,front,2,1,r*1.75)


func _task(label:String,detail:String,accent:Color=GOLD) -> void:
	var w:=maxf(312.,maxf(_fonts[2].get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x,_fonts[1].get_string_size(detail,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x)+52.)
	w=minf(528.,w)
	box(Rect2(27.,22.,w,80.),GLASS,14)
	type(label,Vector2(48.,48.),26,MILK,2,0,w-41.)
	type(detail,Vector2(48.,81.),18,accent,1,0,w-41.)


func _soup() -> void:
	var task:=chapter.action
	var n:=task.bowls
	_task("Стол %d из 3"%(n+1),"Остановись у номера" if task.place<=.0 else "Отдаём миску…")
	var x:=size.x-368.
	box(Rect2(x,23.,250.,80.),GLASS,14)
	var p:=Vector2(x+43.,62.)
	var liquid:=GOLD if task.liquid>.486 else ALERT
	ring(p,26.,Color(MILK,.32),2.)
	ring(p,26.,liquid,3.,task.liquid)
	draw_circle(p+task.slosh.rotated(chapter.gaze).limit_length()*15.,7.5,liquid,true,-1.,true)
	type("Суп    %d%%"%roundi(100*task.liquid),Vector2(x+84.,49.),21,MILK,2)
	type("Тише!" if task.splash>.0 else "Держи ровно",Vector2(x+84.,81.),17,ALERT if task.splash>.0 else DIM)
	if n<3:
		var point:=chapter.target()
		var target:=stage.screen(Plan.xyz(point,.819))
		var edge:=not target.is_finite() or target.y>size.y-104. or target.y<136. or target.x<47. or target.x>size.x-47.
		if edge:
			var d:=chapter.position.direction_to(point).rotated(chapter.gaze)
			target=size*.5+d*Vector2(size.x*.43,size.y*.309)
		draw_circle(target,31.,GLASS,true,-1.,true)
		ring(target,26.,GOLD,2.8 if task.place<=.0 else 4.1,maxf(.03,task.place/.287) if task.place>.0 else 1.)
		type(str(n+1),target,24,GOLD,2,1)
		if edge:
			var a:=chapter.position.direction_to(point).rotated(chapter.gaze)
			draw_colored_polygon(PackedVector2Array([target+a*49.,target+a*27.+a.orthogonal()*9.,target+a*27.-a.orthogonal()*9.]),GOLD)
		else:
			draw_line(target+Vector2.DOWN*33.,target+Vector2.DOWN*46.,GOLD,2.43,true)
	if stage.reduced or task.splash<=.0:
		return
	var alpha:=clampf(task.splash*2.,.0,.84)
	var s:=size.x*.5
	box(Rect2(s-82.,151.,164.,44.),Color(TOMATO,alpha),13)
	type("Расплескал!",Vector2(s,173.),19,MILK,1,1)


func _memory() -> void:
	var g:=chapter.action
	var label:="Запоминай   ·   %d"%ceili(g.peek) if g.peek>.0 else "Пары   %d / 4"%(g.paired.size()/2)
	_task(label,"Осталось ошибок   %d"%(g.allowance-g.wrong),ALERT if g.miss>.0 else MINT)
	for i in 8:
		var p:Vector3=stage.pieces.socks[i].position
		var center:=stage.screen(p+Vector3.DOWN*.328)
		var height:=absf(stage.screen(p).y-stage.screen(p+Vector3.DOWN*.678).y)
		var rect:=Rect2(center-Vector2(height*.491,height*.548),Vector2(height*.982,height*1.096))
		buttons["sock_"+str(i)]=rect
		if i in g.paired:
			var mark:=rect.end-Vector2(22.,24.)
			draw_circle(mark,19.,TEAL,true,-1.,true)
			icon("check",mark,MILK,15.)
		elif g.peek<=.0 and (i in g.picked or i==g.index and not _touch or rect.has_point(pointer)):
			box(rect,Color(NIGHT,.051),15,ALERT if g.miss>.0 and i in g.picked else TEAL if i in g.picked else GOLD,4)
	var tip:="Когда носки развернутся, выбери пару" if g.peek>.0 else ("Касайся двух одинаковых носков" if _touch else "Стрелки  /  A   Открыть" if device.pad else "1 – 8    /    Мышь    /    Стрелки и E")
	_shortcut(Vector2(25.,size.y-43.),tip)


func _match() -> void:
	var g:=chapter.action.game
	var area:=Rect2(25.,23.,279.,89.)
	box(area,GLASS,14)
	type("ТЁМА",area.position+Vector2(19.,26.),16,GOLD,2)
	type("ЛЁНЯ",area.position+Vector2(260.,26.),16,MINT,2,2)
	type("%d  –  %d"%[g.won,g.lost],area.position+Vector2(140.,27.),24,MILK,2,1)
	rule(area.position+Vector2(18.,50.),242.,Color(DIM,.241))
	type(("За авторитет" if g.stake else "Кубок двора")+"   ·   до "+str(g.quota),area.position+Vector2(140.,69.),17,DIM,1,1)
	var caption:="Подача" if g.serve else "Отбивай!"
	var hot:=g.serve or g.ready_to_hit()
	var center:=Vector2(size.x*.5,size.y-75.)
	if g.flash>.0 or g.serve:
		var msg:=g.notice if g.flash>.0 else "Твоя подача"
		box(Rect2(center.x-136.,center.y-25.,272.,50.),GLASS,12)
		type(msg,center,22,MINT if g.notice=="Очко Тёме" and g.flash>.0 else GOLD,2,1)
	elif g.direction==1:
		var point:=Plan.xyz(Plan.TABLE)+Vector3(g.aim,.824,1.29)
		var p:=stage.screen(point)
		var aligned:=absf(g.player-g.aim)<.294
		var mark:=MINT if aligned else GOLD
		draw_line(p-Vector2.RIGHT*24.,p+Vector2.RIGHT*24.,mark,6.,true)
		var orb:=stage.screen(Plan.xyz(Plan.TABLE)+g.ball)
		if g.ready_to_hit():
			ring(orb,17.,mark,2.43)
			box(Rect2(center.x-79.,center.y-22.,158.,44.),GLASS,11)
			type("Удар!",center,21,GOLD,2,1)
	elif chapter.step_time<6.:
		box(Rect2(center.x-183.,center.y-21.,366.,42.),GLASS,11)
		type("Веди ракетку к метке",center,20,MILK,1,1)
	if _touch:
		_round("left",Vector2(102.,size.y-95.),"left",59.)
		_round("right",Vector2(241.,size.y-95.),"right",59.)
		_action("accept",Vector2(size.x-131.,size.y-111.),caption,74.,hot)
	else:
		_shortcut(Vector2(28.,size.y-43.),"Стик   Ракетка    /    A   Удар" if device.pad else "A D   Ракетка    /    E   Удар")


func _music() -> void:
	var g:=chapter.action
	_task("Ложки   %d / %d"%[g.hits,Games.NOTES.size()],"Рекорд подряд    %d"%g.longest,MINT)
	var center:=Vector2(size.x*.262,size.y-119.)
	var wide:=size.x-(226. if _touch else 59.)
	var track:=Rect2(29.,center.y-48.,wide,96.)
	box(track,GLASS,16)
	draw_line(Vector2(52.,center.y),Vector2(track.end.x-24.,center.y),Color(DIM,.361),2.,true)
	var step:=minf(148.,(track.end.x-center.x-62.)*.23)
	for k in range(-4,18):
		var dx:=(k-g.beat)*step
		if center.x+dx>track.position.x+16. and center.x+dx<track.end.x-16.:
			draw_line(center+Vector2(dx,-12.),center+Vector2(dx,12.),Color(DIM,.429),2.)
	for n in range(g.note_id,Games.NOTES.size()):
		var away:=float(Games.NOTES[n])-g.beat
		var dx:=away*step
		if center.x+dx>track.end.x-26.:
			break
		var colour:=MINT if absf(away)*Games.SECONDS<g.limit else GOLD
		draw_circle(center+Vector2.RIGHT*dx,21.,colour,true,-1.,true)
		icon("beat",center+Vector2.RIGHT*dx,NIGHT,13.)
	var tint:=MINT if g.pulse>.0 else ALERT if g.miss>.0 else MILK
	ring(center,34.,tint,4.47)
	if g.beat<.0:
		type("Вступай на ноль",Vector2(57.,center.y),20,MILK,1,0,center.x-102.)
		type(str(ceili(-g.beat)),center,22,MILK,2,1)
	elif g.pulse>.0 or g.miss>.0:
		type(g.status,Vector2(57.,center.y),22,tint,2)
	if _touch:
		_action("accept",Vector2(size.x-104.,center.y),"Удар",70.,g.pulse>.0)
		buttons.accept=Rect2(.0,153.,size.x,size.y-153.)
	_shortcut(Vector2(28.,size.y-37.),"Коснись экрана, когда нота в кольце" if _touch else "A    Нота в кольце" if device.pad else "Пробел    Когда нота в кольце")


func _file() -> void:
	var g:=chapter.action
	_task("Печати   %d / 3"%g.hits,"Попыток осталось   %d"%(g.allowance-g.ink.size()),MINT)
	var center:=Vector2(size.x*.5,size.y-144.)
	var span:=minf(472.,size.x*.337)
	box(Rect2(center.x-span-31.,center.y-29.,span*2.+62.,58.),GLASS,16)
	draw_line(center-Vector2.RIGHT*span,center+Vector2.RIGHT*span,Color(DIM,.47),4.)
	box(Rect2(center.x+(g.stamp_spot-g.stamp_w)*span,center.y-17.,2*g.stamp_w*span,34.),MINT,7)
	var current:=center+Vector2.RIGHT*g.stamp_x*span
	draw_circle(current,14.,NIGHT,true,-1.,true)
	draw_circle(current,10.,GOLD,true,-1.,true)
	if g.pulse>.0 or g.miss>.0:
		var pos:=Vector2(size.x*.5,77.)
		box(Rect2(pos-Vector2(101.,23.),Vector2(202.,46.)),GLASS)
		type(g.status,pos,22,MINT if g.pulse>.0 else ALERT,2,1)
	var label:="Касание" if _touch else "A" if device.pad else "Пробел"
	var rect:=Rect2(center.x-236.,size.y-91.,472.,61.)
	_option({"id":"accept","label":label+"   ·   Когда метка на зелёном"},rect,true,true)
	if _touch:
		buttons.accept=Rect2(0.,142.,size.x,size.y-142.)


func _exit() -> void:
	if _cue!="":
		var rect:=Rect2(size.x*.5-386.,size.y-101.,772.,54.)
		box(rect,GLASS,15)
		type(_cue,rect.get_center(),21,MILK,1,1,734.)
	_option({"id":"skip","label":"Дальше"},Rect2(size.x-204.,29.,178.,54.),false,true)


func _end() -> void:
	var b:=chapter.book
	var result:=b.result()
	var w:=518.
	var rect:=Rect2(size.x-w-54.,size.y*.5-274.,w,548.)
	card(rect)
	var x:=rect.position.x+37.
	var y:=rect.position.y
	type("СПРАВКА   /   ОСВОБОЖДЕНИЕ",Vector2(x,y+44.),17,TEAL,2)
	rule(Vector2(x,y+72.),w-74.)
	type(b.title(),Vector2(x,y+117.),37,INK,2,0,w-69.)
	copy(split_text(chapter.words,21,w-78.),Vector2(x,y+175.),21,28.)
	var rows:=[["Отбыл",Record.hours(result.served)],["Сокращение",Record.hours(result.credit)],["Уважение","%+d"%result.respect]]
	if b.keepsake()!="":
		rows[1]=["На память",b.keepsake()]
	elif b.snitch():
		rows[2]=["Названо имён",str(b.card.told.size())]
	for i:int in rows.size():
		var py:=y+306.+i*42.
		rule(Vector2(x,py-19.),w-74.)
		type(rows[i][0],Vector2(x,py),18,MUTED)
		type(rows[i][1],Vector2(x+w-74.,py),21,TEAL,2,2)
	box(Rect2(x,y+421.,127.,39.),GLASS,10)
	_stars(Vector2(x+27.,y+440.),result.stars,36.)
	type("%d очков"%result.score,Vector2(x+w-74.,y+441.),19,INK,1,2)
	_options(x,y+473.,w-74.,52.)

