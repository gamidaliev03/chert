extends "ink.gd"
const Stage:=preload("stage.gd")
const Controls:=preload("controls.gd")
const Lines:=preload("lines.gd")
const Ride:=Stage.Ride
const B:=Stage.B
const KEY_NAMES:={"left":"A","right":"D","act":"E","exit":"F","risk":"Q","pause":"P","back":"Tab","easy":"H","leave":"F","resume":"E"}
const PAD_NAMES:={"left":"◀","right":"▶","act":"A","exit":"Y","risk":"X","pause":"Ⅱ","back":"B","easy":"↓","leave":"Y","resume":"B"}
var scene:Stage
var ride:Ride
var buttons_in:Controls
var caption:=""
var toast:=""
var ttl:=.0
var time:=.0
var _lamp:=.0
var _state:=""
var _touch:=false
var _w:=.0
var _ruler:=Rect2()
var _tab_y:=.0


func build(stage:Stage,journey:Ride,keys:Controls)->void:
	name="FareSlip"
	prepare()
	scene=stage
	ride=journey
	buttons_in=keys
	present(.0,"")


func present(dt:float,voice:String)->void:
	var state:=ride.mode+str(ride.paused)+str(ride.selected)
	if state!=_state:
		_state=state
		buttons.clear()
	if not ride.paused:
		time+=dt
		ttl=maxf(.0,ttl-dt)
	caption=voice
	_touch=buttons_in.touch and not buttons_in.pad
	queue_redraw()


func show_note(message:String)->void:
	toast=message
	ttl=2.38


func hit(p:Vector2)->String:
	var keys:=buttons.keys()
	for i in range(keys.size()-1,-1,-1):
		var id:String=keys[i]
		if buttons[id].has_point(p):
			return id.replace("face","seat")
	if ride.paused:
		return ""
	if ride.mode=="play":
		match ride.view.kind:
			"fight","wallet","photo":
				return "act"
			"song":
				# Hit the three physical buttons in the moving bellows.
				var instrument:Node3D=scene.tools.pieces.song
				var nearest:=INF
				var picked:=1
				for i in 3:
					var pos:=instrument.transform*Vector3(.109*(i-1),.0,.166)
					var gap:=absf(scene.point(pos).x-p.x)
					if gap<nearest:
						nearest=gap
						picked=i
				return ["left","act","right"][picked]
			"catch","pies","punch":return "grab"
	if ride.mode=="intro":
		return "act"
	return ""


func can_drop()->bool:
	return not ride.paused and ride.mode=="play" and ride.view.kind=="punch" and ride.view.aligned()


func coordinate(p:Vector2)->float:
	if ride.mode!="play":
		return INF
	var kind:=ride.view.kind
	if _ruler.grow(44.).has_point(p/unit):
		return clampf(((p.x/unit-_ruler.position.x)/_ruler.size.x-.5)*2.,-1.,1.)
	var base:=Vector3(.0,.803,B.bay(ride.bay))
	var amplitude:=.271
	if kind=="punch":
		base.y=.825
		amplitude=.257
	elif kind=="catch":
		base=base+Vector3(.122,-.061,.0)
		amplitude=.245
	var a:=scene.point(base-amplitude*Vector3.RIGHT)
	var b:=scene.point(base+amplitude*Vector3.RIGHT)
	return clampf((p.x-a.x)*2./maxf(5.,b.x-a.x)-1.,-1.,1.)


func _draw()->void:
	if not is_instance_valid(scene) or not ride:
		return
	layout()
	_w=W*.5
	_lamp=.5 if ride.reduced else .5+.5*sin(time*6.27)
	_ruler=Rect2()
	_tab_y=H-112.
	match ride.mode:
		"intro":_outside(true)
		"exit":_outside(false)
		"slip":_summary()
		"offer":_offer()
		"aisle","walk":_seating()
		"play":_game()
		"return","caught","present","give":_transfer()
	if ride.paused:
		_pause()


func _hint(x:float,y:float,k:String,fg:Color,bg:Color)->float:
	if _touch:
		return .0
	var key:String=PAD_NAMES.get(k,"") if buttons_in.pad else KEY_NAMES.get(k,"")
	if key=="":
		return .0
	var width:=48 if key.length()>1 else 36
	var r:=Rect2(x,y-18,width,36)
	plate(r,fg,10 if not buttons_in.pad else 18)
	if buttons_in.pad and k in ["left","right"]:
		glyph(k,r.get_center(),23.,bg)
	else:
		word(key,r.get_center(),21,bg,2)
	return width+12.


func _button(id:String,area:Rect2,icon:String,label:String="",color:=GARAGE,face:=CREAM,selected:=false,letter:=true)->void:
	var active:=buttons_in.down(id)
	var hover:=buttons_in.hover==id
	var bg:=color
	var ink:=face
	if active:
		bg=SEA if color==GARAGE else PAPER
		ink=WHITE if color==GARAGE else INK
	var rim:=GOLD if (hover or selected) else Color(.85,.99,.91,.21)
	var line:=4 if selected else (3 if hover else 1)
	card(area,bg,24,rim,line)
	var p:=area.get_center()
	if label.is_empty() and letter and not _touch and area.size.x>104.:
		_hint(p.x-48,p.y,id,ink,bg)
		glyph(icon,p+Vector2(24,0),41.,ink,bg)
	elif label.is_empty():
		glyph(icon,p,43. if icon!="pause" else 34.,ink,bg)
	else:
		var left:=area.position.x+16.
		if letter and not _touch:
			left+=_hint(left,p.y,id,ink,bg)
		if not icon.is_empty():
			glyph(icon,Vector2(left+20.,p.y),38.,ink,bg)
			left+=49.
		var space:=area.end.x-left-16.
		word(label,Vector2(left+space*.5,p.y),26 if area.size.x>268 else 23,ink,2,space)
	register(id,area)


func _corner(cancel:=false)->void:
	_button("pause",Rect2(W-91.,17.,74.,72.),"pause")
	if cancel:
		_button("back",Rect2(W-176.,17.,73.,72.),"back")


func _badge(key:String,x:float,y:float,width:float,caption_text:String,heading:String,accent:=GOLD)->void:
	card(Rect2(x,y,width,79),GARAGE,20)
	var c:=Vector2(x+39.,y+40.)
	_dot(c,25.,accent)
	if key=="line":
		word(ride.party.line,c,24,INK,2,44)
	else:
		glyph(key,c,35.,INK,accent)
	word(caption_text,Vector2(x+76,y+24),17,accent,2,width-89.,0)
	word(heading,Vector2(x+76,y+53),26,WHITE,2,width-89.,0)


func _story_strip(msg:String,y:float,accent:=MINT,limit:=735.)->void:
	if msg.is_empty():
		return
	var width:=minf(minf(W-32.,limit),fonts[1].get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x+75.)
	var area:=Rect2(_w-width*.5,y,width,48)
	plate(area,GLASS,21)
	_dot(Vector2(area.position.x+22.,y+24.),4.5,accent)
	word(msg,Vector2(_w+8.,y+24.),22,WHITE,1,width-55.)


func _outside(boarding:bool)->void:
	var who:=ride.party
	var label:="МАРШРУТКА" if boarding else ("ПРИЕХАЛИ" if ride.outcome=="arrived" else "ДОСРОЧНАЯ ОСТАНОВКА")
	var town:=who.stop if boarding or ride.outcome=="arrived" else "Отдел"
	var area:=Rect2(22.,22.,minf(480.,W-134.),101.)
	card(area,GARAGE,22)
	var plaque:=Rect2(34.,34.,79.,77.)
	plate(plaque,GOLD,14)
	word(who.line,plaque.get_center(),43,INK,2,68.)
	word(label,Vector2(131,51),18,MINT,2,area.size.x-143.,0)
	word(town,Vector2(131,87),33,WHITE,2,area.size.x-136.,0)
	_corner()
	if boarding:
		_button("act",Rect2(W-252.,H-103.,227.,81.),"bus","В салон",MINT,INK)
		if W>1050. and not caption.is_empty():
			plate(Rect2(19.,H-87.,minf(W-308.,626.),57.),GLASS,23)
			word(caption,Vector2(43.,H-59.),22,WHITE,1,minf(W-360.,574.),0)
	elif not caption.is_empty():
		_story_strip(caption,H-78.)


func _tag(id:int)->void:
	var selected:=id==ride.selected
	var completed:=ride.party.helped.size()>id
	var color:=MINT if completed else GOLD
	var pos3:=Vector3(-.538,.963,B.bay(id))
	var head:=scene.point(pos3+Vector3.UP*.357)/unit
	var p:=scene.point(pos3-Vector3.UP*.804)/unit
	var c:=Vector2(head.x,p.y+11.)
	var w:=minf(173.,W*.145)
	var h:=44.
	if compact:
		c=Vector2(.5*W+(id-2)*W*.191,H-307.)
		w=W*.174
	if c.x<.0 or c.x>W:
		return
	var badge:=Rect2(c.x-w*.5,c.y-h*.5,w,h)
	if selected:
		plate(badge,color,21)
	else:
		plate(badge,GLASS,21)
	var shade:=INK if selected else CREAM
	if completed:
		glyph("done",Vector2(c.x-w*.5+21.,c.y),23.,shade)
	else:
		word(str(id+1),Vector2(c.x-w*.5+22.,c.y),21,INK if selected else GOLD,2)
	word(Lines.first(ride,id),Vector2(c.x+12.,c.y),21,shade,2,w-53.)
	var left:=minf(c.x-w*.53,head.x-w*.43)
	var top:=maxf(103.,head.y-36.)
	var hit_area:=Rect2(left,top,maxf(w*1.07,head.x-left+w*.49),maxf(h,c.y+29.-top))
	if compact:
		var torso:=scene.point(Vector3(-B.X,.834,B.bay(id)))/unit
		var left_edge:=scene.point(Vector3(-B.X,.834,B.bay(id)+.468))/unit
		var radius:=absf(torso.x-left_edge.x)
		if torso.x>-.46*radius and torso.x<W+radius*.46:
			var person:=Rect2(torso.x-radius,top,2.*radius,maxf(55.,p.y-top))
			register("face"+str(id),person.intersection(Rect2(0,0,W,H-344.)))
		hit_area=badge.grow(7.)
	register("seat"+str(id),hit_area)
	if selected:
		var anchor:=scene.point(Vector3(-B.X,1.424,B.bay(id)))/unit
		if anchor.x>26. and anchor.x<W-26.:
			var at:=Vector2(anchor.x,anchor.y-15.-_lamp*7.)
			glyph("down",at,33.,INK)
			glyph("down",at,25.,color)


func _seating()->void:
	var i:=ride.selected
	var ride_party:=ride.party
	var p:=ride_party.people[i]
	var complete:=ride_party.helped.size()>=5
	var info:=Lines.opening(ride)
	if ride.mode=="walk":
		info=Lines.exchange(ride) if not ride.parcel.is_empty() and i==ride_party.helped.size() else "К месту "+str(i+1)+"   ·   "+str(p.name)
	if ttl>.0:
		info=toast
	for id in 5:
		_tag(id)
	_corner()
	if compact:
		_badge("line",17.,17.,W-126.,ride_party.origin+"   →",ride_party.stop)
		_story_strip(info,116.,GOLD,W-26.)
	else:
		_badge("line",17.,17.,301.,ride_party.origin+"   →",ride_party.stop)
		var holder:=Rect2(330.,17.,W-697.,79.)
		card(holder,GARAGE,20)
		word(str(p.name),Vector2(holder.position.x+19.,40.),20,MINT,2,holder.size.x-35.,0)
		word(info,Vector2(holder.position.x+19.,69.),23,WHITE,1,holder.size.x-35.,0)
		var cash:=ride_party.bonus+ride_party.earnings()
		_badge("coin",W-355.,17.,251.,"В ПОЕЗДКЕ",Lines.money(cash),MINT)
	var bar:=minf(W-32.,1174.)
	var a:=_w-bar*.5
	var gap:=11.
	var side:=115. if not compact else 89.
	var h:=91.
	var y:=H-111.
	var risk_button:=238. if not compact else 181.
	var go_button:=231. if not compact else 169.
	var action:=bar-4.*gap-2.*side-risk_button-go_button
	var job:String=Lines.TOOLS[mini(4,ride_party.helped.size())]
	if complete:
		job="photo" if ride_party.can_present(i) else "exit"
	if compact:
		y=H-235.
		_button("left",Rect2(a,y,side,h),"left")
		_button("act",Rect2(a+side+gap,y,bar-side*2.-gap*2.,h),job,Lines.suggestion(ride),MINT,INK)
		_button("right",Rect2(a+bar-side,y,side,h),"right")
		y=H-121.
		if ride_party.available(i):
			_button("risk",Rect2(a,y,bar*.5-6,h),"risk","Кошелёк",GARAGE,ROSE)
		_button("exit",Rect2(_w+6.,y,bar*.5-6.,h),"bus","Доехать")
	else:
		_button("left",Rect2(a,y,side,h),"left")
		a+=side+gap
		if ride_party.available(i):
			_button("risk",Rect2(a,y,risk_button,h),"risk","Кошелёк",GARAGE,ROSE)
		else:
			_badge("done",a,y+6.,risk_button,"СЫГРАНО","Один раз",AQUA)
		a+=risk_button+gap
		_button("act",Rect2(a,y,action,h),job,Lines.suggestion(ride),MINT,INK)
		a+=action+gap
		_button("exit",Rect2(a,y,go_button,h),"bus","Доехать")
		_button("right",Rect2(_w+bar*.5-side,y,side,h),"right")


func _offer()->void:
	var y:=H-245.
	_badge("risk",17.,17.,minf(432.,W-138.),"ЧУЖОЙ КОШЕЛЁК",str(ride.party.people[ride.selected].name),ROSE)
	_corner()
	card(Rect2(16.,y,W-32.,228.),GARAGE,29)
	var who:=ride.party.people[ride.selected]
	var calls:bool=who.reaction=="reported"
	var clue:="Заметят — вызовут наряд." if calls else "Бой подушками. Проиграешь — в отдел."
	var width:=minf(W-98.,820.)
	var left:=_w-width*.5
	var line:=y+85.
	glyph("risk",Vector2(_w-244.,y+38.),39.,MINT)
	word("Поймай в обруче два раза",Vector2(_w+18.,y+37.),30,WHITE,2,W-167.)
	glyph("coin",Vector2(left+21.,line),33.,GOLD)
	word("Может быть пусто",Vector2(left+47.,line),22,GOLD,1,.306*width-41.,0)
	var warning:=left+.359*width
	glyph("phone" if calls else "fight",Vector2(warning,line),39.,ROSE)
	word(clue,Vector2(warning+32.,line),22,ROSE,1,.629*width-36.,0)
	var w:=minf(W*.421,344.)
	_button("back",Rect2(_w-w-7.,y+125.,w,85.),"back","Оставить",BLUE,WHITE)
	_button("act",Rect2(_w+7.,y+125.,w,85.),"risk","Рискнуть",ROSE,INK)


func _meter(m,caption_text:String)->void:
	var width:=minf(567.,W*.62)
	var bg:=Rect2(_w-width*.5,_tab_y-78.,width,70.)
	card(bg,GARAGE,22)
	word(caption_text,Vector2(_w,bg.position.y+20.),19,CREAM,2,bg.size.x-43.)
	var line:=Rect2(bg.position.x+27.,bg.position.y+42.,bg.size.x-54.,13.)
	_ruler=line
	plate(line,BLUE,6)
	var pos:=line.get_center()
	var size:=line.size.x*.5
	var tolerance:float=m.tolerance
	var marker_x:float=m.x
	var target_x:float=m.target
	var aligned:bool=m.aligned()
	if m.kind=="fight":
		marker_x=2.*float(m.charge)-1.
		target_x=.55
		tolerance=.45
	var range_x:=clampf(pos.x+size*target_x,line.position.x+.0,line.end.x-.0)
	var a:=maxf(line.position.x,range_x-size*tolerance)
	var end:=minf(line.end.x,range_x+size*tolerance)
	plate(Rect2(a,line.position.y,end-a,line.size.y),SEA,7)
	plate(Rect2(a+2.,line.position.y+3.,maxf(.0,end-a-4.),line.size.y-6.),MINT,4)
	var c:=Vector2(pos.x+clampf(marker_x,-1.,1.)*size,pos.y)
	_dot(c,13.,INK)
	_dot(c,10.,GOLD if aligned else WHITE)
	if m.kind=="catch":
		glyph("down",Vector2(range_x,pos.y-7.-float(m.y)*9.),19.,GOLD)


func _pads(left:String,center:String,right:String,lit:=0)->void:
	var gap:=12.
	var width:=minf(W-42.,889.)
	var edge:=minf(.239*width,201.)
	var y:=_tab_y
	_button("left",Rect2(_w-width*.5,y,edge,91.),"left",left,PEACH if lit==-1 else GARAGE,INK if lit==-1 else CREAM)
	_button("act",Rect2(_w-width*.5+edge+gap,y,width-2.*edge-2.*gap,91.),"",center,MINT if lit==0 else GARAGE,INK if lit==0 else WHITE)
	_button("right",Rect2(_w+width*.5-edge,y,edge,91.),"right",right,PEACH if lit==1 else GARAGE,INK if lit==1 else CREAM)


func _progress_dots(m)->void:
	var count:int=m.count
	var space:=39.
	var z:=Vector2(_w,52.)
	if compact:z.y=139.
	var width:=space*count+20.
	plate(Rect2(z.x-width*.5,z.y-26.,width,52.),GLASS,25)
	for i in count:
		var p:=Vector2(z.x+(i-(count-1.)*.5)*space,z.y)
		_dot(p,12.5,SEA if i>=m.progress else MINT)
		if i==m.progress:
			_ring(p,14.,GOLD,3.)
		if i<m.progress:
			glyph("done",p,19.,INK)


func _song(m)->void:
	var current:=1+int(m.target)
	var width:=minf(W-44.,794.)
	var w:=(width-26.)/3.
	var keys:=[{ "button":"left","label":"До" },{"button":"act","label":"Ми"},{"button":"right","label":"Соль"}]
	for i in 3:
		var c:Color=TONES[i]
		var x:=_w-width*.5+i*(w+13.)
		var top:=_tab_y-(11.+6.*_lamp if i==current else .0)
		_button(keys[i].button,Rect2(x,top,w,89.),"note",keys[i].label,c if i==current else GARAGE,INK if i==current else c)
	var aim:=scene.point(scene.tools.cue_target)/unit
	_ring(aim,39.+6.*_lamp,INK,6.)
	_ring(aim,39.+6.*_lamp,TONES[current],4.)
	glyph("down",aim-Vector2(0,67.+_lamp*5.),33.,GOLD)


func _photo(m)->void:
	var c:=Vector2(_w,H*.485)
	var half:=Vector2(minf(221.,W*.234),minf(172.,H*.247))
	var tint:=MINT if m.aligned() else WHITE
	for sx:float in [-1.,1.]:
		for sy:float in [-1.,1.]:
			var p:=c+half*Vector2(sx,sy)
			for k in 2:
				var end:=p-Vector2(43.*sx,.0) if k==0 else p-Vector2(.0,43.*sy)
				draw_line(p,end,INK,9.,true)
				draw_line(p,end,tint,5.,true)
	var target:=scene.photo_anchor/unit
	_ring(c,37.,INK,5.)
	_ring(c,37.,tint,3.)
	_dot(c,3.,INK)
	glyph("photo",target-Vector2(0,77.),41.,INK)
	glyph("photo",target-Vector2(0,77.),35.,GOLD)
	_pads("","Снять","",0 if m.aligned() else (1 if m.x<.0 else -1))


func _action_mark(key:String,point:Vector3,tone:Color,offset:=.0)->void:
	var center:=scene.point(point)/unit
	center.y=clampf(center.y+offset,171. if not compact else 254.,_tab_y-113.)
	if center.x<41. or center.x>W-41.:
		return
	_dot(center,20.,GLASS)
	glyph(key,center,27.,tone)


func _tug(m)->int:
	var drift:float=m.x+.427*m.v+.353*(m.roll+.51*m.spring)
	if absf(drift)<.265 or not m.ready():
		return 2
	var direction:=-1 if drift>.0 else 1
	_action_mark("left" if direction<0 else "right",scene.cast.goal,GOLD,-75.-3.*_lamp)
	return direction


func _landing(m)->void:
	if not m.ready() or float(m.y)<.09:
		return
	var aim:=scene.tools.cue_target
	_action_mark("down",aim,MINT if m.aligned() else GOLD,-36.-9.*_lamp)
	var start:=scene.point(scene.cast.goal)/unit
	var end:=scene.point(aim)/unit
	if start.distance_to(end)<126.:
		return
	for i in 3:
		var point:=start.lerp(end,.226*i+.216)
		if point.y>158. and point.y<end.y-69.:
			_dot(point,6.,GLASS)
			_dot(point,4.,MINT if m.aligned() else GOLD)


func _game()->void:
	var m:=ride.view
	var i:=ride.selected
	var help:=m.easy
	var who:=str(ride.party.people[i].name)
	_badge(m.kind,17.,17.,minf(438.,W-218.),who,Lines.job(ride),MINT if help else GOLD)
	_corner(not ride.committed())
	if m.kind=="fight":
		var p:=Vector2(_w,137. if compact else 54.)
		plate(Rect2(p-Vector2(113.,29.),Vector2(226.,58.)),GARAGE,19)
		for side in 2:
			var sign_side:=2.*side-1.
			var tone:=MINT if side==0 else PEACH
			glyph("fight",p+Vector2(78.*sign_side,.0),32.,tone)
			word(str(m.rival if side==0 else m.progress),p+Vector2(34.*sign_side,.0),30,WHITE,2)
		_dot(p,4.,GOLD)
	else:
		_progress_dots(m)
	if not caption.is_empty():
		_story_strip(caption,189. if compact else 104.,AQUA)
	elif ttl>.0:
		_story_strip(toast,189. if compact else 104.,AQUA)
	match m.kind:
		"pies":
			_meter(m,"Держи пирог в середине")
			_pads("","Упереться","",_tug(m))
		"punch":
			_meter(m,"Совмести с кольцом")
			_pads("","Пробить","",0 if m.aligned() else (1 if m.x<m.target else -1))
		"catch":
			_landing(m)
			_meter(m,"Подставь кепку")
			_pads("","Подхватить","",0 if m.aligned() else (1 if m.x<m.target else -1))
		"song":_song(m)
		"photo":_photo(m)
		"wallet":
			_meter(m,"Лови в обруче")
			_button("act",Rect2(_w-173.,_tab_y,346.,89.),"risk","Лови!" if m.aligned() else "Поймать",MINT if m.aligned() else GARAGE,INK if m.aligned() else WHITE)
		"fight":
			var lift:=not m.ready() or (buttons_in.down("act") and not m.held)
			var caption_text:="Зажми до зелёной полосы" if not lift else "Отпусти и зажми снова"
			var action:="Отпускай!" if lift or m.aligned() else ("Зажми ещё раз" if m.progress+m.rival>0 else "Удерживай")
			_meter(m,caption_text)
			_button("act",Rect2(_w-189.,_tab_y,378.,91.),"fight",action,MINT if m.aligned() or lift else GOLD,INK)
	if m.flash>.0 and not m.good and not ride.committed():
		var message:="Ещё раз"
		if m.kind=="punch":
			message="Ближе к метке"
		_story_strip(message,_tab_y-134.,ROSE,306.)


func _transfer()->void:
	if scene.picture.fired and not ride.reduced and ride.mode=="return" and ride.selected==4 and ride.delivery=="help" and ride.age<.16:
		draw_rect(Rect2(0,0,W,H),Color(1.,.98,.89,.34*(1.-ride.age/.16)))
	_corner()
	var nice:=ride.mode!="caught"
	var msg:=Lines.exchange(ride)
	var who:=str(ride.party.people[ride.selected].name)
	if ride.mode=="caught":
		msg={"reported":"Звонок в отдел","fight":"Подушки наготове!","jailed":"В отдел"}.get(ride.delivery,"Пассажир заметил")
	elif ride.mode=="present":
		msg="Снимок на память • "+who
	_badge("done" if nice else "warning",18.,18.,minf(594.,W-144.),who,msg,MINT if nice else ROSE)
	if ride.mode=="give":
		_story_strip(Lines.RECEIVING[ride.selected],H-103.,AQUA)
	elif not caption.is_empty():
		_story_strip(caption,H-103.)
	elif ride.mode=="present" or (ride.mode=="return" and ride.delivery=="help"):
		if not ride.party.stories.is_empty():
			_story_strip(ride.party.stories.back().line,H-99.,AQUA,947.)


func _summary()->void:
	draw_rect(Rect2(0,0,W,H),Color(.026,.075,.109,.545))
	var book:=ride.receipt
	var c:=Vector2(_w,H*.5)
	var w:=minf(W-52.,675.)
	var p:=c-Vector2(w*.5,281.)
	var y:=p.y
	var area:=Rect2(p,Vector2(w,562.))
	card(area,CREAM,29)
	plate(Rect2(p,Vector2(w,104.)),INK,27)
	draw_rect(Rect2(p.x,y+68,w,36),INK)
	var route:="№ "+ride.party.line+"     "+ride.party.origin+"   →   "+ride.party.stop
	word(route,Vector2(_w,y+30.),21,MINT,1,w-47.)
	word(Lines.BONUS.get(ride.outcome,"Конечная"),Vector2(_w,y+72.),37,WHITE,2,w-42.)
	var quiet_ride:bool=book.arrived and book.deeds.is_empty()
	if quiet_ride:
		for side:float in [-1.,1.]:
			for k in 7:
				_dot(Vector2(_w+(79.+k*21.)*side,y+178.),4.,MUTE)
			_dot(Vector2(_w+232.*side,y+178.),15.,SEA)
			_ring(Vector2(_w+232.*side,y+178.),8.,PAPER,4.)
		glyph("bus",Vector2(_w,y+174.),88.,SEA)
	elif not book.arrived:
		glyph("phone" if book.reported else "fight",Vector2(_w-131.,y+181.),63.,RED)
		word(str(ride.party.people[ride.selected].name),Vector2(_w+49.,y+181.),29,RED,2,w-273.)
	else:
		_achievements(p,w,book)
	for i in 25:
		draw_line(Vector2(p.x+21+i*(w-39.)/25.,y+249.),Vector2(p.x+33+i*(w-39.)/25.,y+249.),SAND,3.)
	if quiet_ride:
		word("В пути   "+str(book.minutes)+" мин",Vector2(_w,y+299.),29,SEA,2,w-109.)
	elif book.honest:
		word("За помощь",Vector2(_w-109.,y+294.),25,MUTE,1)
		word(Lines.money(book.bonus),Vector2(_w+115.,y+294.),31,SEA,2,246.)
	else:
		word("Кошельки    "+Lines.money(book.loot)+"    ·    Помощь    "+Lines.money(book.bonus),Vector2(_w,y+290.),25,RED,2,w-62.)
	word(Lines.invitation(ride),Vector2(_w,y+357.),27,INK,2,w-52.)
	var next_stop:="Маршрут № "+ride.party.line
	if not book.invitation.is_empty():
		next_stop="Ещё → По городу → №9   ·   Заречье" if _touch else "H → 9   ·   Заречье   ·   До полуночи"
	word(next_stop,Vector2(_w,y+397.),22,SEA,1,w-48.)
	_button("act",Rect2(_w-205.,y+444.,410.,91.),"exit","Выйти",INK,CREAM)


func _achievements(p:Vector2,w:float,book:Dictionary)->void:
	var y:=p.y
	var exposure:=scene.picture.image
	var center_x:=_w
	if exposure:
		center_x+=71.
		var polaroid:=Rect2(p.x+24.,y+119.,139.,113.)
		card(polaroid,WHITE,6,SAND,2)
		draw_texture_rect(exposure,Rect2(polaroid.position+Vector2(7,7),Vector2(125,94)),false)
	for j in 3:
		glyph("star",Vector2(center_x+(j-1)*71.,y+155.),59.,STAR if j<book.stars else SAND)
	var info:="Помощь   "+str(book.helped.size())+" / 5     ·     "+str(book.score)+" очков"
	word(info,Vector2(center_x,y+210.),26,INK,2,w-(201. if exposure else 55.))


func _pause()->void:
	buttons.clear()
	draw_rect(Rect2(0,0,W,H),Color(.013,.047,.068,.664))
	var locked:=ride.committed()
	var h:=365. if locked else 455.
	var x:=_w-278.
	var y:=H*.5-h*.5
	card(Rect2(x,y,556.,h),GARAGE,31)
	word("Пауза",Vector2(_w,y+47.),38,WHITE,2)
	_button("resume",Rect2(x+32.,y+89.,492.,80.),"play","Продолжить",MINT,INK,ride.choices==0,false)
	_button("easy",Rect2(x+32.,y+185.,492.,80.),"help","Поддержка включена" if ride.help_is_on else "Помочь с управлением",BLUE,WHITE,ride.choices==1,false)
	if not locked:
		var caption_text:="Выйти здесь" if ride.can_leave() else "Доехать до остановки"
		_button("leave",Rect2(x+32.,y+281.,492.,80.),"exit",caption_text,BLUE,WHITE,ride.choices==2,false)
	word("Игра продолжится с этого места" if locked else "Все поступки в этой поездке сохранятся",Vector2(_w,y+h-45.),19,AQUA,1,478.)
