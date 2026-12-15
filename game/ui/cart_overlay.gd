extends Control
## Most of the run can be read from pictures. Touch, pad and physical keys
## all steer the same wheel. Pause/start are separate from held controls.
const Course:=preload("res://sim/cart_course.gd")
const FONT:=preload("res://ui/fonts/GolosText.ttf")
const INK:=Color("#0b2330")
const NAVY:=Color("#0b2330ed")
const GOLD:=Color("#ffc358")
const CREAM:=Color("#fff5dc")
const MINT:=Color("#78efd0")
const CORAL:=Color("#ff745b")
const ICE:=Color("#bde9e9")
const BUTTONS:=["Продолжить","Ещё попытка","Все спуски"]
var host
var touch:=false
var pad:=false
var option:=0
var held:Dictionary={}
var bold:=FontVariation.new()
var panels:Dictionary={}


func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index=87
	bold.base_font=FONT
	bold.variation_opentype={0x77676874:815.}


func reset() -> void:
	held.clear()
	option=0
	queue_redraw()


func pressed(what:String) -> bool:
	return held.values().has(what)


func _pads() -> Dictionary:
	var w:=size.x
	var h:=size.y
	return {"left":Vector2(88.,h-95.),"right":Vector2(228.,h-95.),"stop":Vector2(w-350.,h-78.),"drift":Vector2(w-212.,h-100.),"jump":Vector2(w-79.,h-160.),"charge":Vector2(w-210.,h-236.)}


func _pause_row(i:int) -> Rect2:
	return Rect2(size*.5+Vector2(-181.,-61.+i*74.),Vector2(362.,64.))


func pointer(event:InputEvent) -> void:
	var mouse:=event is InputEventMouseButton
	if mouse and (event.button_index!=MOUSE_BUTTON_LEFT or (touch and event.device==InputEvent.DEVICE_ID_EMULATION)):
		return
	var id:int=-1 if mouse else event.index
	var drag:=event is InputEventScreenDrag
	if not drag and not event.pressed:
		held.erase(id)
		return
	var p:Vector2=event.position
	if host.paused:
		if not drag:
			for i:int in 3:
				if _pause_row(i).has_point(p):
					host.pause_option(i)
					return
		return
	if not drag:
		if host.step=="finish":
			if host.finish_clock>.52:
				host.results()
			return
		if p.y<103. and p.x>size.x-96.:
			host.hold(true)
			return
		if p.y<103. and p.x>size.x-181.:
			host.switch_camera()
			return
		if host.step=="ready":
			host.auto_kick=true
			host.count()
	if touch:
		held.erase(id)
		var pads:=_pads()
		for k:String in pads:
			if p.distance_squared_to(pads[k])<4650.:
				held[id]=k
				return
	elif not drag:
		held[id]="gas"


func _sheet(r:Rect2,c:=NAVY,radius:=16) -> void:
	var k:=int(c.to_rgba32())*64+radius
	if not panels.has(k):
		var s:=StyleBoxFlat.new()
		s.bg_color=c
		s.set_corner_radius_all(radius)
		s.corner_detail=7
		panels[k]=s
	draw_style_box(panels[k],r)


func _txt(s:String,p:Vector2,px:int,c:=CREAM,center:=false,weight:=true) -> void:
	var f:Font=bold if weight else FONT
	if center:
		p.x-=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
	draw_string(f,p.round(),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)


func _disk(p:Vector2,r:float,c:Color) -> void:
	draw_circle(p,r,c,true,-1.,true)


func _fruit(p:Vector2,r:float) -> void:
	_disk(p,r,Color("#469451"))
	_disk(p-Vector2(1,1),r*.86,Color("#bbda62"))
	for a in [-.65,0.,.65]:
		var x:float=r*a
		draw_line(p+Vector2(x*.64,-r*.78),p+Vector2(x*.64,r*.78),Color("#337b4a"),r*.21,true)
	_disk(p+Vector2(-.29,-.33)*r,r*.18,CREAM)


func _coin(p:Vector2,r:float) -> void:
	_disk(p,r,Color("#e58325"))
	_disk(p+Vector2(0,-1.3),r*.92,GOLD)
	draw_arc(p+Vector2(0,-1),r*.70,.0,TAU,24,Color("#fff2bd"),2.,true)
	draw_colored_polygon(PackedVector2Array([p+Vector2(0,-.66)*r,p+Vector2(.39,-.05)*r,p+Vector2(0,.51)*r,p+Vector2(-.39,-.05)*r]),Color("#bd6b18"))


func _arrow(p:Vector2,dir:float,c:Color,r:=20.) -> void:
	var a:=Vector2.from_angle(dir)
	var b:=a.orthogonal()
	var end:=p+a*r
	draw_line(end,p-a*r,c,7.,true)
	draw_polyline(PackedVector2Array([p+b*r,end,p-b*r]),c,7.,true)


func _settings() -> void:
	var a:=Vector2(size.x-53,53)
	var b:=a-Vector2(74.,0.)
	for p in [a,b]:
		_disk(p,31 if touch else 26,NAVY)
	for i in [-1,1]:
		draw_line(a+Vector2(i*6,-10),a+Vector2(i*6,10),CREAM,6.,true)
	draw_rect(Rect2(b.x-13,b.y-8,26,17),CREAM)
	draw_rect(Rect2(b.x-7,b.y-12,12,5),CREAM)
	_disk(b,7.,INK)
	_disk(b,4.,MINT)


func _status() -> void:
	var sim=host.sim
	var id:int=sim.road.id
	var w:=size.x
	var h:=size.y
	var top:=Vector2(24.,23.)
	var total:float=sim.road.length
	var ratio:=clampf(sim.s/total,0.,1.)
	_sheet(Rect2(top,Vector2(320.,76.)))
	_txt(Course.NAMES[id],top+Vector2(17,30),21)
	_txt("%d м"%maxi(0,ceili(total-sim.s)),top+Vector2(269.,30),17,MINT,true)
	var bar:=top+Vector2(18,53)
	draw_line(bar,bar+Vector2(273,0),Color("#48696d"),6.)
	draw_line(bar,bar+Vector2(ratio*273.,0),MINT,6.)
	_disk(bar+Vector2(273.*ratio,.0),7.,GOLD)
	for j:int in 8:
		draw_rect(Rect2(bar.x+273.+float(j%4)*5.,bar.y-5.+floorf(j/4.)*5.,5.,5.),INK if (j+int(j>3))%2 else CREAM)
	var tray:=Vector2(w*.5,49)
	_sheet(Rect2(tray-Vector2(129,26),Vector2(258,58)))
	_fruit(tray+Vector2(-101,3),15.)
	_txt("%d"%sim.cargo.remaining,tray+Vector2(-71,11),23,CORAL if sim.cargo.remaining<Course.FRUIT_GOAL[id] else CREAM,true)
	_txt("/ 12",tray+Vector2(-51,10),18,ICE)
	_coin(tray+Vector2(23,3),16.+host.flash*24.)
	_txt("%d"%sim.coins,tray+Vector2(55,11),23,GOLD,true)
	_txt("/ %d"%Course.TOKEN_GOAL[id],tray+Vector2(74,10),18,MINT if sim.coins>=Course.TOKEN_GOAL[id] else ICE)
	_sheet(Rect2(w-338.,23.,159.,60.))
	var watch:=Vector2(w-312.,53.)
	draw_arc(watch,11,0.,TAU,28,GOLD,2.,true)
	draw_line(watch,watch+Vector2.from_angle(sim.elapsed*TAU/5.-PI*.5)*8.,GOLD,2.,true)
	draw_line(watch-Vector2(4,15),watch+Vector2(4,-15),GOLD,3.,true)
	_txt("%05.2f"%sim.elapsed,Vector2(w-241.,63.),26,CREAM if sim.elapsed<Course.TARGET[id] else CORAL,true)
	if sim.combo>2:
		_sheet(Rect2(tray+Vector2(4.,38.),Vector2(113.,32.)),INK,16)
		_txt("× %d"%sim.combo,tray+Vector2(60.,62.),20,GOLD,true)
	if host.step in ["run","count"]:
		var base:=Vector2(w*.5,h-57.) if touch else Vector2(w-146.,h-66.)
		_sheet(Rect2(base-Vector2(108,46),Vector2(216,83)))
		_txt("%d"%roundi(sim.v*3.6),base+Vector2(-54,5.),42,MINT if sim.boost>.05 else CREAM,true)
		_txt("км/ч",base+Vector2(-6,2),19,ICE)
		var boost:=clampf(sim.charge if sim.charge>.0 else sim.boost,0.,1.)
		_arrow(base+Vector2(74,-10),-.66,MINT if sim.charge>=.34 or sim.boost>.0 else GOLD,11.)
		draw_line(base+Vector2(-86,20),base+Vector2(86,20),Color("#395966"),6.)
		draw_line(base+Vector2(-86,20),base+Vector2(-86+172*boost,20),MINT if boost>.34 else GOLD,6.)
		draw_line(base+Vector2(-27,14),base+Vector2(-27,26),CREAM,2.)


func _streaks() -> void:
	if host.game.hud.reduced or host.paused:
		return
	var a:float=clampf(maxf(host.pulse*1.85,host.sim.boost),.0,1.)
	if a>.02:
		var center:=size*Vector2(.5,.43)
		for i in 41:
			var ray:=Vector2.from_angle(float(i)*2.40+1.67)
			var fade:=fposmod(8.32*i+host.clock*1.98,1.)
			var extent:=.5/maxf(absf(ray.x)/size.x,absf(ray.y)/size.y)
			var from:=extent*(.61+.53*fade)
			var to:=from+extent*(.06+fade*.23)
			var ink:=Color(MINT if i%3==0 else CREAM,.7*a*fade)
			draw_line(center+ray*from,center+ray*to,ink,1.85+i%4,true)
	if host.sim.hurt>.0:
		draw_rect(Rect2(Vector2.ZERO,size),Color(CORAL,.12*minf(1.,host.sim.hurt*4.)))


func _controls() -> void:
	if not touch:
		if host.game.hud.hide_tips:
			return
		var p:=Vector2(24.,size.y-75.)
		var names:=["W","A D","C","▭","S","R"] if not pad else ["RB","L","LB","B","X","Y"]
		var vals:=[host.sim.push>.0,absf(host.sim.steer)>.15,host.sim.charging,host.sim.air>.09,host.sim.brake>.0]
		var labels:=["Газ","Руль","Занос","Прыжок","Тормоз"]
		_sheet(Rect2(p,Vector2(660.,49.)),NAVY,12)
		var x:=p.x+13.
		for i:int in labels.size():
			var pressed_now:bool=vals[i]
			var button:=Rect2(x,p.y+8.,40.,33.)
			_sheet(button,GOLD if pressed_now else Color("#33606c"),7)
			if i==3 and not pad:
				draw_polyline(PackedVector2Array([button.position+Vector2(8,12),button.position+Vector2(8,21),button.position+Vector2(32,21),button.position+Vector2(32,12)]),INK if pressed_now else CREAM,3.,true)
			else:
				_txt(names[i],button.get_center()+Vector2(0,6),17,INK if pressed_now else CREAM,true)
			_txt(labels[i],Vector2(x+47.,p.y+31.),17,CREAM,false,false)
			x+=float([104,117,125,153,138][i])
		return
	var pads:=_pads()
	for action:String in pads:
		var down:=pressed(action)
		var p:Vector2=pads[action]
		var ink:=INK if down else CREAM
		_disk(p,57.,GOLD if down else NAVY)
		draw_arc(p,54.,0.,TAU,48,CREAM if down else MINT,3.,true)
		match action:
			"left": _arrow(p,PI,ink)
			"right": _arrow(p,.0,ink)
			"charge":
				_bolt(p,1.42,MINT if host.sim.crossing.fuel>=.995 and not down else ink)
			"stop":
				for i:int in 3:
					draw_line(p+Vector2(-19,-13+i*13),p+Vector2(19,-13+i*13),ink,6.)
			"jump":
				_arrow(p+Vector2(0,-7),-PI*.5,ink,18.)
				draw_line(p+Vector2(-22,24),p+Vector2(22,24),ink,4.)
			"drift":
				draw_arc(p,21.,.12*PI,1.56*PI,36,ink,6.,true)
				draw_polyline(PackedVector2Array([p+Vector2(-1,-34),p+Vector2(12,-21),p+Vector2(-1,-9)]),ink,6.,true)


func _bolt(p:Vector2,k:float,ink:Color) -> void:
	var pts:=PackedVector2Array()
	for v in [Vector2(-1,-15),Vector2(12,-15),Vector2(3,-3),Vector2(13,-3),Vector2(-9,18),Vector2(-4,3),Vector2(-13,3)]:
		pts.append(p+v*k)
	draw_colored_polygon(pts,ink)


func _renown() -> void:
	var cross=host.sim.crossing
	var filled:bool=cross.fuel>.995
	var start:=Vector2(23.,110.)
	var ink:=GOLD if not filled else MINT
	_sheet(Rect2(start,Vector2(236.,55.)),NAVY,14)
	var p:=start+Vector2(28.,26.)
	draw_arc(p,18.,-PI*.5,PI*1.5,36,Color("#386264"),4.,true)
	draw_arc(p,18.,-PI*.5,-PI*.5+TAU*cross.fuel,36,ink,4.,true)
	_bolt(p,.69,ink)
	_txt("НАГЛОСТЬ",start+Vector2(56,23),14,ink)
	for j in 3:
		draw_rect(Rect2(start.x+56+j*29.,start.y+33.,25.,7.),ink if cross.rank>j else Color("#42606b"))
	if filled and not touch:
		_sheet(Rect2(start.x+152.,start.y+11.,72.,32.),MINT,8)
		_txt("RB" if pad else "Shift",start+Vector2(188.,33.),18,INK,true)
	else:
		_txt("%d"%cross.bumps,start+Vector2(184.,37.),26,CREAM,true)
	if host.zap>.0 and not host.game.hud.reduced:
		var z:float=1.-host.zap/.64
		var loc:=size*Vector2(.5,.56)
		for i:int in 16:
			var v:=Vector2.from_angle(i*2.4)
			var hit:=loc+v*(45.+215.*z)
			var adj:=v.orthogonal()*7.*(1.-z)
			draw_colored_polygon(PackedVector2Array([hit+adj,hit-adj,hit+v*(49.-27.*z)]),Color(GOLD if i%2 else CREAM,1.-z))


func _draw() -> void:
	if not is_instance_valid(host) or host.sim==null:
		return
	var center:=size*.5
	var sim=host.sim
	_streaks()
	if host.paused:
		draw_rect(Rect2(Vector2.ZERO,size),Color("#0a27349a"))
		_sheet(Rect2(center-Vector2(202.,173.),Vector2(404.,356.)),INK,22)
		_txt("Пауза",center+Vector2(0,-99),40,CREAM,true)
		for i:int in 3:
			var r:=_pause_row(i)
			_sheet(r,GOLD if i==option else Color("#254852"),11)
			var col:=INK if i==option else CREAM
			_txt(BUTTONS[i],r.get_center()+Vector2(10.,7.),22,col,true)
			var p:=r.position+Vector2(33.,32.)
			if i==0:
				draw_colored_polygon(PackedVector2Array([p+Vector2(-8,-13),p+Vector2(13,0),p+Vector2(-8,13)]),col)
			elif i==1:
				draw_arc(p,12.,-1.17,PI*1.32,28,col,3.,true)
				draw_polyline(PackedVector2Array([p+Vector2(5,-5),p+Vector2(-4,-10),p+Vector2(3,-17)]),col,3.,true)
			else:
				for j in [-1,0,1]:
					draw_line(p+Vector2(-11,j*8),p+Vector2(11,j*8),col,3.)
		return
	_status()
	if host.step=="run":
		_renown()
	if host.step!="finish":
		_settings()
	var start:bool=host.step=="ready"
	if start:
		var p:=Vector2(center.x,size.y-88.)
		var beat:float=.0 if host.game.hud.reduced else sin(host.clock*5.2)*2.
		_sheet(Rect2(p-Vector2(265.,53.),Vector2(530.,123.)),NAVY,25)
		var key:="Коснись экрана" if touch else ("A    ·    Старт" if pad else "W    ·    Старт")
		_sheet(Rect2(p-Vector2(166.,37.+beat),Vector2(332.,58.)),GOLD,29)
		_txt(key,p+Vector2(0,1.-beat),26,INK,true)
		_arrow(p+Vector2(129.,-7.-beat),.0,INK,12.)
		_coin(p+Vector2(-205.,46.),13.)
		_fruit(p+Vector2(205.,46.),13.)
		_txt("Скандал даёт рывок. Береги груз!",p+Vector2(0,52.),19,CREAM,true)
	elif host.step=="count":
		var t:float=host.countdown/.68
		var p:=center-Vector2(0.,64.)
		var scale_px:=64.+8.*pow(fposmod(t,1.),4.)
		_disk(p,scale_px,NAVY)
		draw_arc(p,scale_px-4.,-PI*.5,-PI*.5+TAU*fposmod(t,1.),64,GOLD,6.,true)
		_txt(str(ceili(t)),p+Vector2(0,26),74,CREAM,true)
		_controls()
	elif host.step=="finish":
		var p:=Vector2(center.x,size.y*.79)
		_sheet(Rect2(p-Vector2(205.,41.),Vector2(410.,82.)),INK,21)
		_txt("ФИНИШ    %.2f с"%sim.elapsed,p+Vector2(0.,13.),38,GOLD,true)
	else:
		_controls()
		if host.sign_time>.0:
			var p:=Vector2(center.x,149.)
			var d:=bold.get_string_size(host.line,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+46.
			_sheet(Rect2(p-Vector2(d*.5,22.),Vector2(d,44.)),INK,22)
			_txt(host.line,p+Vector2(0,7.),21,host.tone,true)
