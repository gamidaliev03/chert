extends "ink.gd"
## Readable on a phone without a paragraph of instructions. Shapes, sounds,
## keys and the moving objects describe the same action.
const Round:=preload("res://sim/minibus/plaza_round.gd")
const Stage:=preload("plaza_stage.gd")
const Keys:=preload("controls.gd")
const KEYS:={"left":"A","right":"D","act":"E","easy":"H","resume":"E","leave":"F","exit":"F","pause":"P"}
const PAD:={"left":"◀","right":"▶","act":"A","easy":"X","resume":"A","leave":"Y","exit":"Y","pause":"Ⅱ"}
const ICON:={"tea":"tray","concert":"song","rematch":"fight"}
const WON:={"tea":"Стол накрыт","concert":"Публика зовёт на бис!","rematch":"Круг за тобой"}
const LOST:={"tea":"Три пробки вылетели","concert":"Разошлись в темпе","rematch":"Шаг за линию"}
var run:Round
var keys:Keys
var stage:Stage
var caption:=""
var _fingers:=false
var _cx:=640.
var _pulse:=.0
var _screen:=""


func build(scene:Stage,r:Round,k:Keys)->void:
	name="Сквер"
	prepare()
	run=r
	stage=scene
	keys=k
	refresh("")


func refresh(line:String)->void:
	var target:=run.state+str(run.paused)
	if _screen!=target:
		buttons.clear()
		_screen=target
	caption=line
	queue_redraw()


func hit(p:Vector2)->String:
	for code:String in buttons:
		if buttons[code].has_point(p):
			return code
	if run.paused:
		return ""
	if run.state=="ready":
		return "act"
	if run.state=="play":
		if run.kind=="concert":
			var chosen:=-1
			var best:=114.*unit
			for i in 3:
				var center:=stage.screen_point(stage.tips[i]+Vector3.DOWN*.128)
				var gap:=center.distance_to(p)
				if gap<best:
					chosen=i
					best=gap
			if chosen>=0:
				return Round.LANES[chosen]
		elif run.kind=="tea":
			return "grab"
		else:
			return "act"
	return ""


func coordinate(p:Vector2)->float:
	return clampf((p.x/unit-_cx)/(W*.238),-1.,1.)


func can_drop()->bool:
	return false


func _key(code:String)->String:
	if _fingers:
		return ""
	return str((PAD if keys.pad else KEYS).get(code,""))


func _bar(code:String,box:Rect2,icon:String,desc:String,bg:Color=GARAGE,bright:=false)->void:
	var focus:=bright or keys.hover==code
	var paint:=bg if not keys.down(code) else (SEA if bg==GARAGE else CREAM)
	var fg:=WHITE if paint in [GARAGE,GLASS,SEA] else INK
	card(box,paint,21,GOLD if focus else Color(.88,.97,.94,.17),3 if focus else 1)
	var text:=_key(code)
	var c:=box.get_center()
	var left:=box.position.x+14.
	if not text.is_empty():
		var pill:=Rect2(left,c.y-17.,35.,34.)
		plate(pill,fg,10)
		word(text,pill.get_center(),20,paint,2,30.)
		left+=42.
	if desc.is_empty():
		glyph(icon,c+Vector2.RIGHT*(18. if not text.is_empty() else .0),35.,fg,paint)
	else:
		if icon!="":
			glyph(icon,Vector2(left+16.,c.y),32.,fg,paint)
			left+=38.
		var width:=box.end.x-left-12.
		word(desc,Vector2(left+.5*width,c.y),22,fg,2,width)
	register(code,box)


func _top()->void:
	var wide:=W>1040.
	var w:=301. if wide else minf(W-324.,293.)
	card(Rect2(19.,17.,w,77.),GARAGE,22)
	var c:=Vector2(58.,55.5)
	_dot(c,24.,GOLD)
	glyph(ICON[run.kind],c,35.,INK,GOLD)
	word(run.Ticket.TITLE[run.kind],Vector2(94.,43.),21,WHITE,2,w-89.,0)
	word(str(run.card.name),Vector2(94.,69.),18,MINT,1,w-89.,0)
	var wide_pause:=72. if _fingers else 98.
	var easy:=137. if _fingers else 181.
	_bar("pause",Rect2(W-19.-wide_pause,18.,wide_pause,71.),"pause","")
	_bar("easy",Rect2(W-31.-wide_pause-easy,18.,easy,71.),"help","Помощь" if not run.assist else "Проще",MINT if run.assist else GARAGE)


func _progress(center:Vector2)->void:
	var size_x:=311.
	var box:=Rect2(center-Vector2(size_x*.5,29.),Vector2(size_x,58.))
	card(box,GLASS,22)
	var left:=Vector2(center.x-123.,center.y)
	if run.kind=="rematch":
		for i in 2:
			var tone:=MINT if i==0 else PEACH
			var p:=left+Vector2.RIGHT*(246.*i)
			glyph("fight",p,33.,tone)
			for j in 2:
				var at:=p+Vector2.RIGHT*(39.+j*34.)*(1.-i*2.)
				glyph("star",at,32.,tone if j<run.points[i] else MUTE)
		glyph("clock",center,27.,CREAM)
	elif run.kind=="tea":
		for i in 3:
			var pos:=left+Vector2.RIGHT*(i*27.)
			_flask(pos,26.,TONES[i] if i>=run.spills else MUTE)
			if i<run.spills:
				glyph("close",pos,22.,ROSE)
		var path:=Rect2(left+Vector2(82.,-6.),Vector2(136.,12.))
		plate(path,MUTE,6)
		plate(Rect2(path.position,Vector2(path.size.x*run.progress,12.)),MINT,6)
		for p:float in run.hazards:
			_dot(Vector2(path.position.x+p*136.,center.y),4.,GOLD if p>=run.progress else INK)
		glyph("tray",left+Vector2(247.,.0),28.,GOLD)
	else:
		var d:=size_x-112.
		for i in run.melody.size():
			var at:=left+Vector2.RIGHT*i*d/16.
			_dot(at,4.6,MINT if i<run.due else (GOLD if i==run.due else MUTE))
		word("%d/%d"%[run.hits,run.melody.size()],left+Vector2(222.,.0),21,CREAM,2,62.)


func _info(label:String,y:float)->void:
	if label=="":
		return
	var w:=clampf(fonts[1].get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+56.,139.,W-64.)
	var pill:=Rect2(_cx-w*.5,y-23.,w,46.)
	plate(pill,GLASS,23)
	word(label,pill.get_center(),21,WHITE,1,w-29.)


func _flask(p:Vector2,h:float,tone:Color)->void:
	var k:=h/32.
	_poly(p,k,[-4,-15,4,-15,4,-7,8,-3,8,14,-8,14,-8,-3,-4,-7],tone)
	_rect(p,k,[-5,-16,10,3],WHITE)
	_rect(p,k,[-7,2,14,6],CREAM)
	_dot(p+Vector2.DOWN*5.*k,2.*k,INK)


func _balance(y:float)->void:
	var x:=_cx
	var h:=clampf(W*.176,122.,197.)
	var box:=Rect2(x-h-25.,y-31.,h*2.+50.,62.)
	card(box,GARAGE,26)
	var q:=run.support
	var pos:=Vector2(x+clampf(q,-1.,1.)*h,y)
	var p:=Vector2(x,y)
	for side in [-1.,1.]:
		draw_line(p+Vector2.RIGHT*h*.677*side,p+Vector2.RIGHT*h*side,ROSE,9.,true)
		_dot(p+Vector2.RIGHT*h*side,5.,ROSE)
	draw_line(p-Vector2.RIGHT*h*.677,p+Vector2.RIGHT*h*.677,MINT,10.,true)
	_dot(p,7.,MINT)
	_dot(pos,19.,GOLD if absf(q)<.859 else ROSE)
	_ring(pos,19.,INK,3.)
	glyph("tray",pos,27.,INK,GOLD)
	if absf(q)>.523:
		glyph("left" if q>.0 else "right",p+Vector2.RIGHT*(-39. if q>.0 else 39.),33.,GOLD)
	if run.alarm>.05:
		draw_arc(pos,23.,-PI*.5,TAU*run.alarm-PI*.5,32,ROSE,4.,true)


func _hitbox(id:String,c:Vector2,active:bool,tone:Color,icon:String)->void:
	var r:=Rect2(c-Vector2(51.,43.),Vector2(102.,86.))
	var down:=keys.down(id)
	var lit:=active or down or keys.hover==id
	var bg:=tone if lit else GARAGE
	var shade:=INK if lit else tone
	card(r,bg,25,tone,3 if lit else 1)
	var text:=_key(id)
	if icon=="flask":
		_flask(c+Vector2.LEFT*(18. if text!="" else .0),42.,shade)
	else:
		glyph(icon,c+Vector2.LEFT*(18. if text!="" else .0),39.,shade,bg)
	if text!="":
		word(text,c+Vector2.RIGHT*22.,25,shade,2)
	register(id,r)


func _carry()->void:
	var y:=H-74.
	_hitbox("left",Vector2(74.,y),run.support>.501,MINT,"left")
	_hitbox("right",Vector2(191.,y),run.support<-.501,MINT,"right")
	var label:="Идти" if keys.down("act") else "Держи"
	_bar("act",Rect2(W-218.,y-43.,193.,86.),"up",label,GOLD)
	_balance(y if W>991. else y-93.)
	if run.speed<.08 and run.time>1.3 and run.progress<1.:
		_info("Держи, чтобы идти",y-(76. if W>991. else 151.))


func _duet()->void:
	var t:=run.clock
	var y:=H-78.
	var span:=minf(139.,W*.159)
	for i in 3:
		var x:=_cx+(i-1)*span
		var col:Color=TONES[i]
		var ready:bool=run.due<run.melody.size() and run.melody[run.due]==i and absf(run.scheduled(run.due)-t)<(.476 if run.assist else .292)
		if ready:
			plate(Rect2(x-58.,y-50.,116.,100.),WHITE,27)
		var track:=Rect2(x-7.,y-174.,14.,132.)
		plate(track,GLASS,6)
		glyph("down",Vector2(x,y-61.),27.,col)
		_hitbox(Round.LANES[i],Vector2(x,y),ready,col,"flask")
		var half:=stage.screen_point(stage.tips[i])/unit
		if ready or run.recent==i and run.recent_age<.166:
			var loc:=half+Vector2.UP*(27.+_pulse*4.)
			_dot(loc,20.,col)
			glyph("down",loc,29.,INK)
	for j in range(run.due,mini(run.due+3,run.melody.size())):
		var until:=run.scheduled(j)-t
		if until>1.226:
			break
		var lane:int=run.melody[j]
		var loc:=Vector2(_cx+(lane-1)*span,y-51.-clampf(until,.0,1.226)*101.)
		_dot(loc,21.,INK)
		_dot(loc,18.,TONES[lane])
		glyph("song",loc,25.,INK)
	if run.recent_ok and run.recent_age<.388:
		var spot:=stage.screen_point(stage.tips[run.recent])/unit
		var q:=spot+Vector2.UP*(38.+run.recent_age*126.)
		glyph("star",q,37.,GOLD)
	if run.combo>=3:
		var streak:=Rect2(_cx+span+73.,y-23.,86.,46.)
		plate(streak,GLASS,19)
		word("×"+str(run.combo),streak.get_center(),26,GOLD,2)


func _pillow()->void:
	var y:=H-74.
	_hitbox("left",Vector2(74.,y),false,MINT,"left")
	_hitbox("right",Vector2(191.,y),false,MINT,"right")
	var hold:float=run.charged[0]
	var tag:="Отпусти" if hold>.551 else "Держи"
	var rect:=Rect2(W-236.,y-43.,211.,86.)
	_bar("act",rect,"fight",tag,GOLD if hold<.551 else MINT)
	var bar:=Rect2(rect.position.x+17.,rect.end.y-14.,rect.size.x-34.,6.)
	plate(bar,BLUE,4)
	plate(Rect2(bar.position,Vector2(hold*bar.size.x,6.)),CREAM,4)
	var plan:=Rect2(_cx-117.,y-22.,234.,44.)
	card(plan,GARAGE,21)
	draw_line(plan.get_center()-Vector2.RIGHT*91.,plan.get_center()+Vector2.RIGHT*91.,MUTE,5.,true)
	for i in 2:
		var x:=_cx+float(run.x[i])/Round.BOUND*91.
		var col:=MINT if i==0 else PEACH
		_dot(Vector2(x,y),11.,col)
		_ring(Vector2(x,y),11.,INK,2.)
		plate(Rect2(_cx-94.+i*182.,y-14.,6.,28.),CREAM,3)
	if run.rest>.0:
		_info("%d   :   %d"%[run.points[0],run.points[1]],H-181.)
	elif float(run.charged[1])>.461:
		var p:=stage.screen_point(stage.folks.active_guest.position+Vector3.UP*1.91)/unit
		_dot(p,23.,INK)
		glyph("warning",p,32.,ROSE)


func _show_start()->void:
	var y:=H-78.
	var label="Начать"
	if run.kind=="tea":
		label="Держи"
	elif run.kind=="rematch":
		label="В круг"
	_bar("act",Rect2(_cx-118.,y-42.,236.,84.),"play",label,GOLD,true)
	if not _fingers:
		_bar("exit",Rect2(21.,y-31.,174.,62.),"back","Уйти")
	if caption!="":
		_info(caption,H-167.)
		return
	var hint:=""
	match run.kind:
		"tea":
			hint="Держи, чтобы идти. Стрелками выравнивай поднос."
		"concert":
			hint="Лови ноты, когда они касаются бутылок."
		"rematch":
			hint="Подойди, прижми подушку и отпусти. До двух очков."
	_info(hint,H-167.)


func _result()->void:
	var won:=run.state=="won"
	var y:=H-95.
	var area:=Rect2(_cx-343.,y-71.,686.,142.)
	card(area,GARAGE,28)
	for i in 3:
		var c:=area.position+Vector2(42.+44*i,37.)
		glyph("star",c,39.,GOLD if i<run.stars else MUTE)
	if won:
		word(("+%d ₽"%run.tender) if run.tender>0 else "Звёзды",area.position+Vector2(171.,37.),26,MINT,2,113.,0)
		word(str(run.score)+("  ·  Рекорд" if run.score>int(run.card.get("best",0)) else ""),area.position+Vector2(281.,37.),19,CREAM,1,159.,0)
	else:
		_bar("exit",Rect2(area.position+Vector2(237.,14.),Vector2(163.,56.)),"back","Уйти",BLUE)
	var head:=str((WON if won else LOST)[run.kind])
	word(head,area.position+Vector2(30.,95.),30,WHITE,2,402.,0)
	_bar("act",Rect2(area.position+Vector2(458.,30.),Vector2(205.,82.)),"done" if won else "back",("Забрать" if run.tender>0 else "Готово") if won else "Ещё раз",GOLD)


func _pause()->void:
	draw_rect(Rect2(.0,.0,W,H),Color(.022,.057,.079,.471))
	var frame:=Rect2(_cx-242.,H*.5-143.,484.,286.)
	card(frame,GARAGE,32)
	word("Пауза",frame.position+Vector2(242.,48.),33,CREAM,2)
	_bar("resume",Rect2(frame.position+Vector2(32.,88.),Vector2(420.,73.)),"play","Продолжить",GOLD if run.choice==0 else BLUE)
	_bar("leave",Rect2(frame.position+Vector2(32.,176.),Vector2(420.,73.)),"back","Забрать и уйти" if run.state=="won" else "Вернуться на площадь",GOLD if run.choice==1 else BLUE)


func _draw()->void:
	if not is_instance_valid(stage) or not run:
		return
	layout()
	_cx=W*.5
	_fingers=keys.touch and not keys.pad
	_pulse=.5 if run.reduced else .5+.5*sin(run.elapsed*6.14)
	if run.paused:
		_pause()
		return
	_top()
	if run.state=="ready":
		_show_start()
	elif run.state=="play":
		_progress(Vector2(_cx,56. if W>1015. else 138.))
		match run.kind:
			"tea": _carry()
			"concert": _duet()
			"rematch": _pillow()
	elif run.state in ["won","lost"]:
		_result()
