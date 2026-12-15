extends Control

## Screen-space instruments. All labels in the regular journal are still
## populated, even when only the short live view is shown.
const Cast:=preload("res://ui/faces.gd")
const Fame:=preload("res://sim/infamy.gd")
const Friends:=preload("res://vehicles/friends/catalog.gd")
const INK:=Color("#0a2028")
const GLASS:=Color("#102832ed")
const DARK:=Color("#071824bb")
const CREAM:=Color("#fff5d7")
const MUTED:=Color("#cfdfd8")
const MINT:=Color("#77f5cb")
const SKY:=Color("#85d7fc")
const GOLD:=Color("#ffce50")
const ORANGE:=Color("#f98334")
const ALERT:=Color("#ff735b")
const RED:=Color("#cf3b3e")
var game
var ui
var face:TextureRect
var other:TextureRect
var font:Font
var regular:Font
var standing:=0
var debt:=0
var tier:=0
var debt_change:=0
var rep_change:=0
var clock:=.0
var surge:=.0
var cash:=0
var hp:=100
var water:=100
var food:=100
var odor:=0
var skill:=0
var is_car:=false
var dashboard:=.0
var wear:=0
var cooldown:=.0
var horn:=.0
var boost:=.0
var controls:=[]
var active_car:=""
var hint:=""
var key:=""
var where:=""
var job:=""
var news:=""
var line:=""
var current_run:=""
var icon_rect:=Rect2()
var profiles:={}
var _paints:={}
var _fit:={}
var displayed:=false
var help:=false
var bar_text:=""
var racing:=false
var wrap:Array[String]=[]
var clock_text:=""


func setup(owner_game) -> void:
	game=owner_game
	ui=game.hud
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	font=ui.primary_font
	regular=ui.TYPEFACE
	face=Cast.insert(self,0,63)
	face.size=Vector2.ONE*63
	other=Cast.insert(self,0,55)
	other.size=Vector2.ONE*55
	other.hide()
	hide()
	for i in Cast.IDS.size():
		profiles[i]=Cast.portrait(i)


func _rect(box:Rect2,bg:Color,curve:=12,border:=Color.TRANSPARENT,width:=1) -> void:
	var id:=hash([bg,curve,border,width])
	if not _paints.has(id):
		var style:=StyleBoxFlat.new()
		style.bg_color=bg
		style.set_corner_radius_all(curve)
		style.border_color=border
		style.set_border_width_all(width if border.a>0 else 0)
		style.anti_aliasing=true
		_paints[id]=style
	draw_style_box(_paints[id],box)


func _shadow(box:Rect2,r:=12) -> void:
	_rect(Rect2(box.position+Vector2(.0,3.),box.size),Color("#07192479"),r)
	_rect(box,GLASS,r,Color("#b1edd72c"))


func _w(body:String,px:int,bold:=true) -> float:
	return (font if bold else regular).get_string_size(body,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x


func _fit_line(body:String,px:int,span:int,small:=11) -> int:
	var id:=hash([body,px,span,small])
	if _fit.has(id):
		return _fit[id]
	while px>small and _w(body,px)>span:
		px-=1
	if _fit.size()>256:
		_fit.clear()
	_fit[id]=px
	return px


func _put(at:Vector2,body:String,px:int,tint:Color=CREAM,bold:=true,outline:=0) -> void:
	if body.is_empty():
		return
	var f:Font=font if bold else regular
	if outline>0:
		draw_string_outline(f,at,body,HORIZONTAL_ALIGNMENT_LEFT,-1,px,outline,DARK)
	draw_string(f,at,body,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)


func _center(at:Vector2,body:String,px:int,tint:Color=CREAM,bold:=true,outline:=0) -> void:
	_put(at-Vector2(_w(body,px,bold)*.5,.0),body,px,tint,bold,outline)


func _end(at:Vector2,body:String,px:int,tint:Color=CREAM,bold:=true,outline:=0) -> void:
	_put(at-Vector2(_w(body,px,bold),.0),body,px,tint,bold,outline)


func _wrapped(caption:String,px:int,limit:float) -> Array[String]:
	var rows:Array[String]=[]
	var span:=""
	for word:String in caption.replace("\n"," ").split(" ",false):
		var added:=span+" "+word if not span.is_empty() else word
		if _w(added,px)>limit and not span.is_empty():
			rows.append(span)
			span=word
		else:
			span=added
	if not span.is_empty():
		rows.append(span)
	return rows


func _mode(use:bool) -> void:
	visible=use
	if displayed!=use:
		ui.needs.visible=not use
		ui.objective_frame.visible=not use
		ui.time_label.get_parent().get_parent().visible=not use
	displayed=use
	if not use:
		return
	ui.controls.get_parent().hide()
	if not ui.touch:
		ui.prompt_frame.hide()


func sample() -> void:
	_mode(game.mode=="play" and game.friday.active)
	if not visible:
		return
	var rep=game.infamy
	var total:int=rep.liability()
	var score:int=rep.standing()
	var run:=str(game.dinner.state.get("run_id",""))
	if run!=current_run:
		current_run=run
		surge=.0
		debt_change=0
		rep_change=0
	elif score!=standing or total!=debt:
		surge=2.77
		rep_change=score-standing
		debt_change=total-debt
	tier=rep.tier()
	debt=total
	standing=score
	cash=int(game.dinner.state.cash)+int(game.dinner.state.card)
	var body=game.friday.hygiene
	hp=ceili(body.body.hp)
	water=roundi(100.*float(body.body.water)/body.FULL_WATER)
	food=roundi(100.*game.friday.week.satiety())
	odor=roundi(body.scent())
	face.position=Vector2(18,17)
	face.texture=profiles[15 if ui.hero_worried else 0]
	is_car=game.driving
	skill=maxi(game.downhill.grade(),mini(1,game.infamy.grade("wheels")))
	help=not ui.hide_tips and not ui.touch
	hint=ui.hint.text
	key=""
	if hint.contains("·"):
		var parts:=hint.split("·",true,1)
		if parts[0].strip_edges().length()<8:
			key=parts[0].strip_edges()
			hint=parts[1].strip_edges()
	active_car=""
	if not is_car and game.friday.room.is_empty() and not game.visit_was_inside and not game.player.seated:
		var vehicle=game.motor_pool.nearest(game)
		if vehicle and not vehicle.friend_id.is_empty():
			active_car=vehicle.friend_id
			if game.context in ["","car"]:
				var who:Array=Friends.DRIVERS[active_car]
				key="F"
				hint="За руль «%s»    ·    %s"%[who[2],who[1]]
	if is_car and game.context=="exit_car":
		hint=""
	racing=game.street_games.active()
	clock_text=ui.time_label.text.replace("  "," ")
	where=ui.location_label.text.capitalize()
	bar_text=ui.status_label.text
	if job!=ui.objective_label.text:
		job=ui.objective_label.text
		wrap=_wrapped(job,17,313.)
	news=ui.story_label.text
	controls.clear()
	if is_car:
		wear=game.car.wear
		controls=[["F","Выйти"],["G","Гудок"],["C","Камера"],["R","Радио"]]
		if not ui.touch and absf(game.car.speed)>5.:
			controls=[["Пробел","Ручник"],["X","Назад"],["C","Камера"]]
	elif help:
		var tips:String=ui.controls.text.replace("      ","|").replace("    ","|").replace("   ","|").replace("  ","|")
		for tip:String in tips.split("|",false):
			var parts:=tip.split("·",false,1)
			if parts.size()>1:
				controls.append([parts[0].strip_edges(),parts[1].strip_edges()])
			elif tip.strip_edges().length()>1:
				controls.append(["",tip.strip_edges()])
	other.hide()
	if game.keys.notice_time>0 and not game.keys.speaker.is_empty():
		line=game.keys.line
		var id:String=game.keys.speaker
		if Friends.DRIVERS.has(id):
			id=Friends.DRIVERS[id][0]
		var index:=Cast.IDS.find(id)
		if index>=0:
			other.texture=profiles[index]
			other.show()
	else:
		line=""
	queue_redraw()


func tick(dt:float) -> void:
	if not visible:
		return
	clock+=dt
	surge=maxf(.0,surge-dt)
	if is_car:
		dashboard=lerpf(dashboard,game.car.speed*3.6,1.-exp(-dt*14.))
		horn=game.keys.horn
		cooldown=game.keys.cooldown
		boost=game.keys.dashing
	else:
		dashboard=.0
	if is_car or surge>.0 or not line.is_empty():
		queue_redraw()


func _wallet() -> void:
	# The ring grows in the negative direction. An expense never resembles
	# a positive skill increase and the floor of the last rank is unbounded.
	var a:=Vector2(50.,48.)
	var c:=ALERT if tier>0 else GOLD
	_shadow(Rect2(44,17,231,63),14)
	draw_circle(a,36.,INK,true,-1,true)
	for i:int in 2:
		var d:=1. if i else -1.
		var wing:=PackedVector2Array([a+Vector2(13*d,-27),a+Vector2(26*d,-31),a+Vector2(35*d,-40),a+Vector2(33*d,-19),a+Vector2(25*d,-10)])
		draw_colored_polygon(wing,RED)
		draw_polyline(wing,INK,2.8,true)
		draw_line(wing[1],wing[2],GOLD,1.8,true)
	var threshold:int=Fame.STEPS[mini(tier+1,Fame.STEPS.size()-1)]
	var ratio:=clampf(float(-standing-Fame.STEPS[tier])/maxf(1.,threshold-Fame.STEPS[tier]),.0,1.) if tier<Fame.LAST else 1.
	if tier==Fame.LAST-1:
		ratio=minf(ratio,.95)
	draw_arc(a,34.,-.5*PI,-.5*PI-TAU*maxf(.018,ratio),60,c,3.,true)
	_put(Vector2(90,34),"АВТОРИТЕТ",11,MINT if tier==0 else ALERT)
	if game.infamy.book.currency>=4 or not ui.touch:
		var can:bool=game.infamy.book.currency>=4 and game.infamy.book.high>=5
		var tag:String=("+"+str(int(game.infamy.book.currency))) if can else "U"
		_rect(Rect2(172.,20.,34.,19.),GOLD if can else Color("#264d57"),5)
		_center(Vector2(189,34),tag,_fit_line(tag,12,30),INK if can else CREAM)
	_put(Vector2(90,56),Fame.TITLES[tier],_fit_line(Fame.TITLES[tier],17,168),CREAM)
	var num:="−%d"%-standing if standing<0 else "0"
	var bump:=roundi(3.*smoothstep(2.43,2.63,surge)) if rep_change!=0 and not ui.reduced else 0
	_end(Vector2(263,40),num,20+bump,c)
	for i:int in 8:
		var at:=Vector2(91.+i*21.,65.)
		var fill:=fposmod(ratio*8.,1.) if i==floori(ratio*8.) else (1. if i<ratio*8. else .0)
		draw_line(at,at+Vector2(17.,0),Color("#3f5458"),4.)
		if fill>.01:
			draw_line(at,at+Vector2(17.*fill,.0),c,4.)
	var x:=23.
	for row:Array in [[ui._rubles(cash)+" ₽",MINT],["Долг "+ui._rubles(debt)+" ₽",ALERT if debt>0 else CREAM]]:
		var px:=_fit_line(row[0],15,142)
		var wide:=_w(row[0],px)+20.
		_rect(Rect2(x,84,wide,27),GLASS,9)
		_put(Vector2(x+10,103),row[0],px,row[1])
		x+=wide+4.
	if surge>.0 and (rep_change!=0 or debt_change!=0):
		var label:="Авторитет  %s%d"%["+" if rep_change>0 else "−",absi(rep_change)] if rep_change else ""
		if debt_change!=0:
			label+=("   " if rep_change else "")+("Долг  +" if debt_change>0 else "Долг  −")+ui._rubles(absi(debt_change))+" ₽"
		var drift:=.0 if ui.reduced else smoothstep(2.49,2.77,surge)*8.
		_put(Vector2(25,135+drift),label,16,ALERT.lightened(.25) if rep_change<0 or debt_change>0 else MINT,true,5)
	if game.road.live() or (game.road.state and game.road.state.phase()=="wanted"):
		_on_scene()
	elif game.patrol.displayed():
		_collection()
	else:
		_vitals(surge>.0)


func _vitals(lower:bool) -> void:
	var x:=23.
	var top:=144. if lower else 116.
	var rows:Array=[[hp,ALERT,"Здоровье"],[water,SKY,"Вода"],[food,GOLD,"Сытость"]]
	if odor>64:
		rows.append([100-odor,MINT,"Запах"])
	for i:int in rows.size():
		var data:Array=rows[i]
		if data[0]>42 and (i!=3 or odor<70):
			continue
		var col:Color=data[1]
		if data[0]<20:
			col=ALERT
		var value:=str(data[0] if i!=3 else odor)
		var body:String=data[2]+" "+value+("%" if i!=0 else "")
		var length:=_w(body,13)+18.
		_rect(Rect2(x,top,length,25),GLASS,7)
		_put(Vector2(x+9,top+17),body,13,col)
		x+=length+4.


func _mission() -> void:
	if wrap.is_empty():
		return
	var xpos:=size.x-24.
	var intro:float=28. if not news.is_empty() else 9.
	var tall:=mini(3,wrap.size())*21.+intro+12.
	var wide:=minf(351.,maxf(192.,_w(news,12)+36.))
	for title:String in wrap:
		wide=maxf(wide,minf(351.,_w(title,17)+39.))
	var box:=Rect2(xpos-wide,17,wide,tall)
	_shadow(box,11)
	var side:=box.position.x+15.
	var y:=box.position.y+intro+15.
	if not news.is_empty():
		_put(Vector2(side,box.position.y+18.),news,_fit_line(news,12,int(wide-26),10),GOLD)
	for i:int in mini(3,wrap.size()):
		_put(Vector2(side,y),wrap[i],_fit_line(wrap[i],17,int(wide-25.),12),CREAM)
		y+=21.
	if ui.story_bar.visible:
		draw_line(Vector2(side,box.end.y-6),Vector2(xpos-15,box.end.y-6),Color("#536261"),2.)
		if ui.story_bar.value>.0:
			draw_line(Vector2(side,box.end.y-6),Vector2(side+(wide-30.)*ui.story_bar.value*.01,box.end.y-6),GOLD,3.)
	if ui.touch or not ui.radar.visible:
		_end(Vector2(xpos,box.end.y+22.),clock_text,16,CREAM,true,5)
	if (racing or game.scooter.active) and not bar_text.is_empty():
		_end(Vector2(xpos,box.end.y+(46 if ui.touch else 23)),bar_text,15,MINT,true,5)


func _watch() -> void:
	if ui.touch or not ui.radar.visible:
		return
	var r:Rect2=ui.radar.get_rect()
	var pos:=Vector2(r.end.x,r.position.y-9.)
	_end(pos,clock_text,14,CREAM,true,4)
	_put(Vector2(r.position.x,pos.y),where,_fit_line(where,14,int(r.size.x-84.)),GOLD,true,4)


func _cap(at:Vector2,id:String,r:=10.,accent:=CREAM) -> float:
	var px:=roundi(r*1.18)
	var w:=maxf(2.*r,_w(id,px)+12.)
	_rect(Rect2(at.x,at.y,w,2.*r+2.),INK,int(r*.52))
	_rect(Rect2(at.x,at.y,w,2.*r),accent,int(r*.43))
	_center(at+Vector2(w*.5,r*1.4),id,px,INK)
	return w


func _tips() -> void:
	if not help or controls.is_empty():
		return
	var left:=24.
	var base:=size.y-44.
	for pair:Array in controls:
		var px:=13
		var wide:=_w(pair[1],px)
		var measure:=maxf(20.,_w(pair[0],12)+12.)+wide+19.
		if left+measure>size.x*.5-205.:
			break
		_rect(Rect2(left-3.,base-3.,measure-3.,28.),DARK,8)
		if not pair[0].is_empty():
			left+=_cap(Vector2(left,base),pair[0])+6.
		_put(Vector2(left,base+15.),pair[1],px,CREAM,true)
		left+=wide+13.


func _interaction() -> void:
	icon_rect=Rect2()
	if hint.is_empty() or ui.touch or game.road.live():
		return
	var px:=_fit_line(hint,18,355,13)
	var right:=18.
	var inset:=maxf(_w(key,19)+18.,38.) if not key.is_empty() else 5.
	var span:=_w(hint,px)+inset+right+16.
	var words:=_wrapped(hint,px,380.)
	var tall:=49.
	if words.size()>1:
		span=470.
		tall=33.+words.size()*(px+4)
	var frame:=Rect2((size.x-span)*.5,size.y-tall-21.,span,tall)
	icon_rect=frame
	_rect(Rect2(frame.position+Vector2(0,4),frame.size),INK,16)
	_rect(frame,Color("#102733fa"),16,GOLD,2)
	var pt:=frame.position+Vector2(9.,frame.size.y*.5)
	var advance:=0.
	if not key.is_empty():
		advance=_cap(pt-Vector2(0,16),key,16.,GOLD)+11.
	if words.size()>1:
		var v:=frame.position.y+px+13.
		for word:String in words:
			_put(Vector2(pt.x+advance,v),word,px)
			v+=px+4
	else:
		_put(pt+Vector2(advance,px*.35),hint,px)


func _dial() -> void:
	var a:=Vector2(94.,size.y-130.)
	if ui.touch:
		a=Vector2(87,242)
	var radius:=64.
	var quick:=absf(dashboard)
	var pop:=boost>.0
	var lit:=MINT if pop else GOLD
	var floor_angle:=.77*PI
	var span:=1.46*PI
	draw_circle(a,radius+3.,Color("#07192491"),true,-1,true)
	draw_circle(a,radius,GLASS,true,-1,true)
	draw_arc(a,radius-3.,floor_angle,floor_angle+span,42,Color("#39525a"),6.,true)
	var max_speed:float=game.car._spec.forward*3.6
	var gain:=clampf(quick/maxf(1.,max_speed),.0,1.)
	if gain>.005:
		draw_arc(a,radius-3.,floor_angle,floor_angle+span*gain,48,lit,6.,true)
	for j in 21:
		var v:=Vector2.from_angle(floor_angle+span*float(j)/20.)
		draw_line(a+v*50.,a+v*(58. if j%5==0 else 54.),CREAM if j%5==0 else MUTED,2. if j%5==0 else 1.,true)
	_center(a+Vector2(.0,-22.),"R" if dashboard<-.8 else ("N" if quick<.6 else "D"),13,ALERT if dashboard<-.8 else lit)
	_center(a+Vector2(.0,13.),str(roundi(quick)),35)
	_center(a+Vector2(.0,29.),"км/ч",13,MUTED)
	var percent:=100-wear
	var sign_color:=MINT if percent>=72 else (GOLD if percent>=36 else ALERT)
	_rect(Rect2(a+Vector2(-34,36),Vector2(68,23)),INK,8)
	_car_icon(a+Vector2(-20,47),sign_color,1.)
	_put(a+Vector2(-6,52),str(percent)+"%",13,sign_color)
	if ui.touch:
		return
	var top:=Vector2(171.,size.y-119.)
	if horn>.15:
		for j in 3:
			draw_arc(a+Vector2(49.,-28.),20.+j*8.,-.38*PI,-.08*PI,15,Color(GOLD,clampf(horn*2.-j*.12,.05,.96)),3.,true)
	if skill>0:
		_shadow(Rect2(top.x-3.,top.y-9.,119.,48.),9)
		_cap(top,"Shift",10.,MINT if cooldown<=.0 or pop else MUTED)
		_put(top+Vector2(49,15),"Рывок",14,CREAM)
		var progress:=1.-clampf(cooldown/(8.6-1.28*skill),.0,1.)
		for i in 3:
			var at:=top+Vector2(5.+35.*i,29.)
			draw_line(at,at+Vector2(30.,0),Color("#405c65"),4.)
			var amount:=clampf(progress*skill-i,.0,1.)
			if amount>.02:
				draw_line(at,at+Vector2(amount*30.,0),MINT,4.)
	elif help:
		_rect(Rect2(top+Vector2(-4,-5),Vector2(165,32)),DARK,10)
		_cap(top,"L",10.,GOLD)
		_put(top+Vector2(27,15),"Заезды за рывок",14)


func _car_icon(pos:Vector2,color:Color,k:float) -> void:
	draw_set_transform(pos,.0,Vector2.ONE*k)
	draw_colored_polygon(PackedVector2Array([Vector2(-9,4),Vector2(-9,-2),Vector2(-6,-3),Vector2(-5,-7),Vector2(5,-7),Vector2(6,-3),Vector2(9,-2),Vector2(9,4)]),color)
	draw_rect(Rect2(-4,-6,8,3),INK)
	for x in [-6,6]:
		draw_rect(Rect2(x-1,0,3,2),INK)
		draw_rect(Rect2(x-2,4,4,3),color)
	draw_set_transform(Vector2.ZERO,.0,Vector2.ONE)


func _reply() -> void:
	if line.is_empty():
		return
	var px:=_fit_line(line,16,347.)
	var w:=_w(line,px)+87.
	var left:=24. if not ui.touch else (size.x-w)*.5
	var y:=size.y-130. if not is_car else size.y-268.
	if ui.touch:
		y=172.
	var id:=str(game.keys.speaker)
	var tint:=Color(Friends.PAINT.get(id,"#ffce50"))
	if ui.receipt.visible and not ui.touch:
		y-=67.
	_shadow(Rect2(left+15.,y,w-15.,58.),14)
	other.position=Vector2(left,y+1.)
	_put(Vector2(left+63.,y+20.),str(Friends.DRIVERS[id][1]).to_upper() if Friends.DRIVERS.has(id) else "ГОРОД",13,tint.lightened(.28))
	_put(Vector2(left+63.,y+42.),line,px)


func _draw() -> void:
	if not displayed or not game or game.mode!="play" or not game.friday.active:
		return
	_wallet()
	_mission()
	_watch()
	_tips()
	if is_car:
		_dial()
	_reply()
	_interaction()
	if not game.porch.action.is_empty() and game.context!="porch" and not ui.touch and not game.road.live():
		var tag:String=game.porch.label
		var pos:=Vector2(size.x*.5,size.y-111.)
		var width:=minf(433.,_w(tag,16)+81.)
		var area:=Rect2(pos-Vector2(width*.5,21.),Vector2(width,40.))
		_rect(area,DARK,14,GOLD,1)
		_cap(area.position+Vector2(10.,10.),"N",10.,GOLD)
		_center(pos+Vector2(16.,5.),tag,_fit_line(tag,16,int(width)-50),CREAM)

func bill_box() -> Rect2:
	return Rect2(23.,154. if surge>.0 else 122.,273.,67.)


func _collection() -> void:
	var patrol=game.patrol
	if not patrol.displayed():
		return
	var box:=bill_box()
	var p:=box.position
	var chasing:bool=not patrol.chase.is_empty()
	var row:Dictionary=patrol.amount
	var tint:=ALERT if chasing or int(row.remaining)<=0 else GOLD
	_shadow(box,14)
	var a:=p+Vector2(30,30)
	draw_circle(a,18.,Color("#253b47"),true,-1,true)
	draw_arc(a,19.,0,TAU,40,tint,2.1,true)
	_center(a+Vector2(.0,5.),"₽" if ui.touch else "O",17,tint)
	if patrol.progress>.0:
		draw_arc(a,22.,-PI*.5,TAU*patrol.progress-PI*.5,38,MINT,4.5,true)
	var issue:String=str(patrol.SPEECH.get(row.kind,"Счёт"))+"   ·   "+ui._rubles(row.amount)+" ₽"
	if chasing:
		issue="Догоняют!   ·   %d м"%clampi(roundi(patrol.range_m),0,99)
	_put(p+Vector2(62,24),issue,_fit_line(issue,15,201),tint)
	var state:="до выезда %d мин."%maxi(0,int(row.remaining))
	if chasing:
		state=ui._rubles(row.amount)+" ₽"
	var text:="Удерживай  ·  "+state
	if game.infamy.ledger.balance("hero")<int(row.amount):
		text="Tab  ·  Внести часть" if not chasing else "Уйди от отдела"
	_put(p+Vector2(62,45),text,_fit_line(text,13,195),CREAM)
	var ratio:=clampf(patrol.safe/4.45,.0,1.) if chasing else clampf(1.-float(row.remaining)/115.,.0,1.)
	draw_line(p+Vector2(16,57),p+Vector2(254,57),Color("#3b5454"),3.)
	if ratio>.004:
		draw_line(p+Vector2(16,57),p+Vector2(16.+238*ratio,57),MINT if chasing else tint,3.)


func _on_scene() -> void:
	var road=game.road
	var row:Dictionary=road.state.active()
	var inspecting:bool=row.reason=="inspect"
	var current:String=road.state.phase()
	var slim:=current=="wanted" or current=="court" or current=="zone"
	var property:bool=row.reason=="receiver" and not slim
	var box:=Rect2(21.,154. if surge>.0 else 123.,277.,69. if slim else (153. if property else 105.))
	var pos:=box.position
	var accent:=MINT if row.assisted else (SKY if inspecting else ALERT)
	_shadow(box)
	_rect(Rect2(pos+Vector2(13.,14.),Vector2(27.,14.)),Color("#658bf7") if ui.reduced or sin(road._clock*8.)<.3 else SKY,4)
	_rect(Rect2(pos+Vector2(41.,14.),Vector2(27.,14.)),Color("#f4433a") if ui.reduced or sin(road._clock*8.)>.3 else ALERT.lightened(.38),4)
	var message:String="ЧЕЙ ТВ?" if row.reason=="receiver" else ("ПАТРУЛЬ" if inspecting else "ДТП")
	if current=="wanted":
		message="В РОЗЫСКЕ"
	elif current=="court":
		message="СУД  ·  САЛОН" if row.reason=="bus" else "СУД"
	elif row.assisted:
		message="СКОРАЯ В ПУТИ"
	_put(pos+Vector2(80.,27.),message,_fit_line(message,15,127),accent)
	for i:int in 3:
		var at:=pos+Vector2(217.+i*18,21)
		var points:=PackedVector2Array()
		for v:int in 10:
			points.append(at+Vector2.from_angle(-PI*.5+PI*v/5.)*(8.7 if v%2==0 else 4.3))
		draw_colored_polygon(points,GOLD if i<int(row.star) else Color("#546172"))
	if slim:
		var text:="Штраф    −%s ₽"%str(ui._rubles(row.fine))
		if current=="wanted":
			text="Дело открыто    ·    %d свид."%row.seen.size()
		elif int(row.sentence)>0:
			text="Срок   %d ч     −%s ₽"%[ceili(float(row.sentence)/60.),str(ui._rubles(row.fine))]
		_put(pos+Vector2(14.,52.),text,_fit_line(text,16,245.),CREAM)
		return
	var line:="Остановись или начнётся погоня"
	var mobile:bool=ui.touch
	var key:="Держи" if mobile else "Держи E"
	var state_line:=""
	if property:
		var pad:bool=not Input.get_connected_joypads().is_empty()
		var letter:=["A","LB","Y"] if pad else ["E","Q","G"]
		var controls:=["Вернуть","Конверт","Отдать ТВ"] if mobile else letter
		var cost:=str(ui._rubles(road.state.price()))+" ₽"
		var enough:bool=game.infamy.ledger.balance("hero")>=road.state.price()
		var compact:=["Возврат   −1 150 ₽","Взятка   −"+cost,"Взятка телевизором"]
		for i:int in 3:
			var y:=pos.y+51.+23.*i
			var hot:bool=(i==0 and road.aid>.01) or (i==1 and road._asked=="cash") or (i==2 and road._asked=="tv")
			var rejected:bool=(i==1 and ("cash" in row.get("declined",[]) or not enough)) or (i==2 and "tv" in row.get("declined",[]))
			var shade:Color=MUTED if rejected else (MINT if hot else (GOLD if i else CREAM))
			var width:=73. if mobile else 33.
			_rect(Rect2(pos.x+13.,y-15,width,20.),shade,5)
			_center(Vector2(pos.x+13.+width*.5,y),str(controls[i]),12,Color("#142c35"))
			var desc:String=compact[i]
			if rejected:
				desc="Не хватает  ·  "+cost if i==1 and not enough else "Отказался"
			_put(Vector2(pos.x+21.+width,y),desc,_fit_line(desc,14,237.-width),shade)
		var answer:String=road._answer if road._feedback>.0 else ("Удерживай  ·  побег ведёт в суд" if road._clock<5.5 else "Осталось  %d с"%ceili(road.SECONDS-road._clock))
		_put(pos+Vector2(14.,122.),answer,_fit_line(answer,14,248),ALERT if road._feedback>.0 else MUTED)
	elif road.stopped>.07:
		if inspecting:
			line=key+"  ·  Принять штраф"
			var bribe:int=mini(33000,9700+int(road.state.data.get("bribes",0))*3150)
			state_line=("Конверт  " if mobile else "Q   Конверт  ")+"−"+str(ui._rubles(bribe))+" ₽"
		elif row.assisted:
			line="Дождись патруля"
			state_line="Вызов приняли"
		else:
			line=key+"  ·  Вызвать скорую"
	if not property and state_line.is_empty():
		state_line="Патруль уже выехал" if inspecting else "Прохожих  %d    Свидетелей  %d"%[row.victims.size(),row.seen.size()]
	if property:
		pos.y+=46.
	else:
		_put(pos+Vector2(14.,52.),line,_fit_line(line,15,248),CREAM)
		_put(pos+Vector2(14.,76.),state_line,_fit_line(state_line,14,248),GOLD if inspecting else MUTED)
	var ratio:=clampf(1.-road._clock/road.SECONDS,.0,1.)
	draw_line(pos+Vector2(14,91),pos+Vector2(261,91),Color("#335161"),4.)
	var held:=maxf(road.aid,road.bribing)
	if held>.0:
		ratio=held
		accent=MINT
	if ratio>.004:
		draw_line(pos+Vector2(14,91),pos+Vector2(14.+247.*ratio,91),accent,4.)

