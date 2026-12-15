extends Control
## One canvas and a single hit table for keyboard, pad and multi-touch.
## Coordinates are viewport coordinates, including very wide handsets.
const Race:=preload("race.gd")
const Controls:=preload("controls.gd")
const Road:=Race.Road
const FONT:=preload("res://ui/fonts/GolosText.ttf")
const INK:=Color("#0c232d")
const NIGHT:=Color("#0a1a23")
const BLUE:=Color("#163946")
const DIM:=Color("#a9bec0")
const PAPER:=Color("#fff3d5")
const MINT:=Color("#77ead1")
const GOLD:=Color("#ffc155")
const RED:=Color("#ff785e")
const MILK:=Color("#fffaf0")
const COAL:=Color(.023,.07,.091,.913)
const WASH:=Color(.035,.096,.114,.792)
const TEXT:={"start":"Поехали","resume":"Продолжить","retry":"С последней арки","replay":"С начала",
	"leave":"Выйти из погони","finish":"Завершить","again":"Ещё раз","accept_loss":"Принять результат"}
var race:Race
var controls:Controls
var pointer:=Vector2(-1.,-1.)
var state:="ready"
var paused:=false
var selection:=0
var pulse:=.0
var countdown:=.0
var clock:=.0
var impact:=.0
var line:=""
var toast:=""
var tint:=MINT
var target:=Vector2.ZERO
var visible_target:=false
var notice_time:=.0
var mirror:Texture2D
var rear:=false
var boost_flash:=.0
var buttons:Dictionary={}
var _regular:=FontVariation.new()
var _bold:=FontVariation.new()
var _heavy:=FontVariation.new()
var _paints:Dictionary={}


func prepare(sim:Race,input:Controls) -> void:
	name="PursuitHUD"
	race=sim
	controls=input
	_regular.base_font=FONT
	_regular.variation_opentype={0x77676874:495.}
	_bold.base_font=FONT
	_bold.variation_opentype={0x77676874:706.}
	_heavy.base_font=FONT
	_heavy.variation_opentype={0x77676874:873.}
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func menu() -> Array:
	if paused:
		var commands:=["resume"]
		if race.chapter>0:
			commands.append("retry")
		commands.append("replay")
		commands.append("leave")
		return commands
	if state=="ready":
		return ["start","leave"]
	if state=="result":
		if race.state=="won":
			return ["finish","again"]
		var commands:=[]
		if race.chapter>0:
			commands.append("retry")
		commands.append("replay")
		commands.append("accept_loss")
		return commands
	return []


func command() -> String:
	var entries:=menu()
	return entries[clampi(selection,0,entries.size()-1)] if not entries.is_empty() else ""


func move(step:int) -> void:
	var entries:=menu()
	if not entries.is_empty():
		selection=posmod(selection+step,entries.size())
		pointer=Vector2(-1.,-1.)
		queue_redraw()


func hit(p:Vector2) -> String:
	for id:String in buttons:
		if buttons[id].has_point(p):
			return id
	return ""


func present(mode:String,hold:bool,dt:float,timer:float,caption:String,looking_back:bool) -> void:
	if mode!=state or hold!=paused:
		buttons.clear()
		selection=0
	state=mode
	paused=hold
	rear=looking_back
	countdown=timer
	line=caption
	if not paused:
		clock+=dt
		notice_time=maxf(.0,notice_time-dt)
		impact=maxf(.0,impact-dt*2.64)
		pulse=maxf(.0,pulse-dt*2.917)
		boost_flash=maxf(.0,boost_flash-dt*1.467)
	queue_redraw()


func announce(message:String,shade:Color=MINT,seconds:float=1.56) -> void:
	toast=message
	tint=shade
	notice_time=seconds
	pulse=1.


func _box(rect:Rect2,color:Color,radius:int=12) -> void:
	if rect.size.x<=.0 or rect.size.y<=.0:
		return
	var key:=[color,radius]
	var style:=_paints.get(key) as StyleBoxFlat
	if not style:
		style=StyleBoxFlat.new()
		style.bg_color=color
		style.set_corner_radius_all(radius)
		style.anti_aliasing=true
		if _paints.size()<128:
			_paints[key]=style
	draw_style_box(style,rect)


func _label(text:String,p:Vector2,px:int,color:Color=MILK,weight:int=1,align:int=0,cap:float=.0) -> void:
	var font:FontVariation=[_regular,_bold,_heavy][clampi(weight,0,2)]
	var measure:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
	if cap>.0 and measure.x>cap:
		px=maxi(11,floori(px*cap/measure.x))
		measure=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
	p.x-=measure.x*align*.5
	p.y+=(font.get_ascent(px)-font.get_descent(px))*.5
	draw_string(font,p.round(),text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)


func _shadow(text:String,p:Vector2,px:int,color:Color,weight:int=1,align:int=0,cap:float=.0) -> void:
	_label(text,p+Vector2(1.,2.),px,Color(.015,.05,.065,.723),weight,align,cap)
	_label(text,p,px,color,weight,align,cap)


func _pictogram(center:Vector2,index:int,color:Color,r:float=12.) -> void:
	var v:=PackedVector2Array()
	for i in 10:
		var a:=i*PI*.2-PI*.5
		v.append(center+Vector2(cos(a),sin(a))*r*(.49 if i%2 else 1.))
	if index>0:
		draw_colored_polygon(v,color)
	else:
		v.append(v[0])
		draw_polyline(v,color,1.7,true)


func _icon(id:String,p:Vector2,c:Color,r:float=14.) -> void:
	match id:
		"pause":
			for side:int in [-1,1]:
				_box(Rect2(p+Vector2(side*r*.396-r*.136,-r*.68),Vector2(r*.279,r*1.36)),c,2)
		"leave":
			for side:int in [-1,1]:
				var d:=Vector2(1.,side)*r*.54
				draw_line(p-d,p+d,c,r*.222,true)
		"left","right":
			var x:=Vector2.RIGHT*r*.531*(1. if id=="right" else -1.)
			draw_polyline(PackedVector2Array([p-x+Vector2.UP*r*.83,p+x,p-x+Vector2.DOWN*r*.83]),c,r*.275,true)
		"horn":
			var path:=PackedVector2Array([p+Vector2(-.92,-.223)*r,p+Vector2(-.382,-.223)*r,
				p+Vector2(.201,-.663)*r,p+Vector2(.201,.663)*r,p+Vector2(-.382,.223)*r,p+Vector2(-.92,.223)*r])
			draw_colored_polygon(path,c)
			for gap in [.789,1.116]:
				draw_arc(p-Vector2.RIGHT*r*.166,r*gap,-.647,.647,12,c,r*.123,true)
		"camera":
			_box(Rect2(p+Vector2(-.911,-.56)*r,Vector2(1.82,1.19)*r),c,4)
			_box(Rect2(p+Vector2(-.391,-.772)*r,Vector2(.782,.415)*r),c,3)
			draw_circle(p,r*.417,BLUE)
			draw_circle(p,r*.242,c)
		"rear":
			draw_arc(p,r,-2.553,-.587,18,c,2.9,true)
			draw_arc(p+Vector2.UP*r*1.115,r,.587,2.553,18,c,2.9,true)
			draw_circle(p+Vector2.UP*r*.557,r*.281,c)
		"boost":
			var bolt:=PackedVector2Array()
			for q:Vector2 in [Vector2(-.1,-1.),Vector2(.61,-1.),Vector2(.07,-.143),Vector2(.686,-.143),Vector2(-.461,1.),Vector2(-.136,.134),Vector2(-.696,.134)]:
				bolt.append(p+q*r)
			draw_colored_polygon(bolt,c)


func _button(id:String,rect:Rect2,chosen:bool,label_override:String="") -> void:
	buttons[id]=rect
	var focus:=chosen or rect.has_point(pointer)
	var key:="A" if controls.pad else "E"
	if controls.touch:
		key=""
	var label:=label_override if label_override!="" else str(TEXT.get(id,id))
	_box(Rect2(rect.position+Vector2.DOWN*3.,rect.size),Color(.0,.0,.0,.21),13)
	var color:=GOLD if focus else BLUE
	_box(rect,color,13)
	if focus:
		_box(Rect2(rect.position+Vector2(7.,10.),Vector2(3.,rect.size.y-20.)),Color("#df8733"),2)
	var dim:=rect.size.x
	var mid:=rect.get_center()
	if focus and key!="":
		_box(Rect2(rect.end.x-54.,mid.y-15.,35.,30.),INK,8)
		_label(key,Vector2(rect.end.x-36.,mid.y-1.),19,GOLD,2,1)
		dim-=46.
		mid.x-=14.
	_label(label,mid,22,INK if focus else PAPER,2,1,dim-23.)


func _draw() -> void:
	if race==null or controls==null:
		return
	buttons.clear()
	if paused:
		_sheet(true)
		return
	if state=="ready":
		_ready_screen()
		return
	if state=="result":
		_sheet(false)
		return
	if state=="won" or state=="lost":
		_ending()
		_subtitles()
		return
	_drive()
	if state=="countdown":
		_count()
	else:
		_feedback()
	_subtitles()


func _ready_screen() -> void:
	var pad:=35.
	var h:=size.y
	_box(Rect2(pad,pad,458.,162.),COAL,18)
	var stripe:=Rect2(pad+4.,pad+5.,346.,43.)
	
	_box(Rect2(pad+9.,pad+8.,6.,27.),GOLD,3)
	var tag:="ПРАКТИКА" if race.reason=="practice" else "ПОГОНЯ"
	if race.hard:
		tag="СЛОЖНЫЙ"
	_label(tag+"   /   СОЛНЕЧНЫЙ БРОД",stripe.get_center()+Vector2.RIGHT*4.,17,MINT,2,1,303.)
	_shadow("План-перехват",Vector2(pad+14.,113.),54,PAPER,2)
	var goal:="Довези пакет до часов на рынке" if race.reason=="mall" else "Доберись до часов на рынке"
	if race.reason=="traffic":
		goal="После ДТП патруль на хвосте. К рынку!"
	
	_label(goal,Vector2(pad+15.,175.),23,MILK,1,0,424.)
	var exit_rect:=Rect2(size.x-87.,35.,52.,52.)
	_box(exit_rect,GOLD if selection==1 else COAL,15)
	_icon("leave",exit_rect.get_center(),INK if selection==1 else PAPER,16.)
	buttons.leave=exit_rect
	var bar:=Rect2(pad,h-151.,size.x-pad*2.,121.)
	_box(bar,COAL,19)
	var left:=bar.position.x+24.
	var top:=bar.position.y+35.
	var hint:=Rect2(bar.end.x-238.,bar.position.y+25.,214.,70.)
	var cap:=hint.position.x-left-24.
	var model:String=Race.Body.Fleet.DRIVERS[race.hero.key][2]
	var header:="%s    /    1 146 м    /    3 участка"%model
	if race.boost>0:
		header+="    /    Рывок ×%d"%race.boost
	_label(header,Vector2(left,top),24,PAPER,2,0,cap)
	var tips:="W  газ     S  тормоз     A D  руль     Пробел  занос     G  гудок     C  камера     X  назад"
	if race.boost>0:
		tips+="     Shift  рывок"
	if controls.pad:
		tips="RT  газ     LT  тормоз     Стик  руль     B  занос     X  гудок     Y  камера     LB  назад"
		if race.boost>0:
			tips+="     RB  рывок"
	if controls.touch:
		tips="Автогаз включён. Руль слева, тормоз и гудок справа."
	_label(tips,Vector2(left,top+45.),19,MINT,1,0,cap)
	_button("start",hint,selection==0)
	if line!="":
		_subtitles(h-195.)
	else:
		var pos:=Vector2(size.x*.5,h-194.)
		_box(Rect2(pos-Vector2(329.,23.),Vector2(658.,46.)),COAL,12)
		_pictogram(pos+Vector2(-305.,.0),1,GOLD,11.)
		_label("Финиш",pos+Vector2(-283.,.0),18,PAPER)
		_pictogram(pos+Vector2(-172.,.0),1,GOLD,11.)
		_label("До "+format_time(race.target)+"    ·    Удар +2 с",pos+Vector2(-151.,.0),18,PAPER)
		_pictogram(pos+Vector2(105.,.0),1,GOLD,11.)
		_label("3 гудка друзьям",pos+Vector2(127.,.0),18,PAPER)


func _drive() -> void:
	var top:=22.
	var left:=24.
	var small:=controls.touch
	var w:=313.
	var aside:=Rect2(left,top,w,89.)
	_box(aside,COAL,15)
	var name:String=Road.TITLES[race.chapter]
	var stage:=str(race.chapter+1)+" / 3"
	_box(Rect2(left+12.,top+12.,59.,31.),MINT,8)
	_label(stage,Vector2(left+41.5,top+27.),17,INK,2,1)
	_label(name,Vector2(left+83.,top+27.),21,PAPER,2,0,w-96.)
	var segment:float=Road.CHECKS[race.chapter+1]
	var length:=ceili(maxf(.0,segment-race.hero.s))
	var distance:="%d м  до "%length+("рынка" if race.chapter==2 else "арки")
	_label(distance,Vector2(left+16.,top+57.),16,DIM,1)
	for i in 3:
		var bw:=(w-40.)/3.
		var bx:=left+13.+i*(bw+7.)
		var fraction:=clampf(inverse_lerp(Road.CHECKS[i],Road.CHECKS[i+1],race.best_s),.0,1.)
		_box(Rect2(bx,top+73.,bw,5.),BLUE,3)
		_box(Rect2(bx,top+73.,bw*fraction,5.),MINT,3)
	var right:=size.x-24.
	var pause_button:=Rect2(right-55.,top,55.,55.)
	_box(pause_button,COAL,15)
	_icon("pause",pause_button.get_center(),PAPER,16.)
	buttons.pause=pause_button
	_pressure(Rect2(right-301.,top,234.,89.))
	if mirror and not rear:
		_mirror()
	elif small:
		_badges(Vector2(size.x*.5,top+21.))
	if small:
		_touch()
	else:
		_meter()
		_badges(Vector2(left+104.,size.y-47.))
		if race.boost>0:
			_booster(Vector2(left+104.,size.y-102.))
	if race.time<7.1 and state=="running" and not controls.touch:
		var cue:="W   Газ     A D   Руль     Пробел   Занос"
		if controls.pad:
			cue="RT   Газ     Стик   Руль     B   Занос"
		var p:=Vector2(size.x*.5,size.y-33.)
		_box(Rect2(p-Vector2(194.,19.),Vector2(388.,38.)),WASH,11)
		_label(cue,p,16,PAPER,1,1)


func _pressure(rect:Rect2) -> void:
	_box(rect,COAL,15)
	var amount:=race.pressure
	var alert:=amount>.62 or race.pin>.61
	var color:=RED if alert else GOLD if amount>.25 else MINT
	var x:=rect.position.x+16.
	var y:=rect.position.y+23.
	var key:="ПРИЖАЛИ" if race.pin>.62 else "ПАТРУЛЬ"
	_label(key,Vector2(x,y),16,color,2)
	_label("%d м"%roundi(race.gap),Vector2(rect.end.x-15.,y),19,PAPER,2,2)
	var track:=Rect2(x,y+18.,rect.size.x-32.,8.)
	_box(track,BLUE,4)
	_box(Rect2(track.position,Vector2(track.size.x*amount,track.size.y)),color,4)
	var remaining:=race.limit-race.time
	var time:="Осталось  %s"%format_time(remaining)
	_label(time,Vector2(x,y+43.),16,RED if remaining<13. else DIM,1)
	if amount>.027:
		_label(str(roundi(amount*100.))+"%",Vector2(rect.end.x-15.,y+43.),17,color,2,2)


func _badges(at:Vector2) -> void:
	_box(Rect2(at-Vector2(104.,22.),Vector2(208.,44.)),COAL,13)
	_icon("horn",at+Vector2(-77.,.0),GOLD,13.)
	for i in 3:
		var full:bool=(race.mask&(1<<i))!=0
		_pictogram(at+Vector2(-49.+i*23.,.0),int(full),GOLD if full else DIM,9.1)
	draw_line(at+Vector2(16.,-12.),at+Vector2(16.,12.),BLUE,2.)
	_label(format_time(race.clean_time()),at+Vector2(58.,.0),17,RED if race.clean_time()>race.target else PAPER,2,1)


func _mirror() -> void:
	var w:=minf(342.,size.x-703.)
	var rect:=Rect2(size.x*.5-w*.5,20.,w,86.)
	_box(Rect2(rect.position-Vector2(5.,4.),rect.size+Vector2(10.,10.)),NIGHT,17)
	draw_texture_rect(mirror,Rect2(rect.position,Vector2(-rect.size.x,rect.size.y)),false)
	_box(Rect2(rect.position+Vector2(-5.,25.),Vector2(6.,35.)),RED if race.pressure>.52 else BLUE,3)
	_box(Rect2(rect.end-Vector2(1.,60.),Vector2(6.,35.)),RED if race.pressure>.52 else BLUE,3)


func _meter() -> void:
	var p:=Vector2(size.x-112.,size.y-106.)
	var speed:=absf(race.hero.speed)
	var limit:=race.hero.vmax+7.
	var turn:=clampf(speed/limit,.0,1.)
	draw_circle(p,86.,COAL,true,-1.,true)
	var from:=PI*.741
	var to:=PI*2.259
	draw_arc(p,72.,from,to,44,BLUE,7.,true)
	if turn>.002:
		draw_arc(p,72.,from,lerpf(from,to,turn),44,MINT if race.hero.burn==.0 else GOLD,7.,true)
	for i in 17:
		var a:=lerpf(from,to,i/16.)
		var axis:=Vector2(cos(a),sin(a))
		draw_line(p+axis*58.,p+axis*(66. if i%4==0 else 62.),PAPER if i%4==0 else DIM,1.7,true)
	_label(str(roundi(speed*3.6)),p+Vector2.UP*4.,49,PAPER,2,1)
	_label("км/ч",p+Vector2.DOWN*27.,16,DIM,1,1)
	var gear:="R" if race.hero.speed<-.33 else str(clampi(1+floori(speed/5.7),1,5))
	_label(gear,p+Vector2.DOWN*57.,18,GOLD,2,1)


func _booster(at:Vector2) -> void:
	var color:=GOLD if race.boost_ready() else DIM
	_box(Rect2(at-Vector2(104.,22.),Vector2(208.,44.)),COAL,13)
	_icon("boost",at+Vector2(-78.,.0),color,12.)
	var key:="RB" if controls.pad else "Shift"
	_label(key+"   Рывок",at+Vector2(-58.,.0),16,color,2)
	for i in race.boost:
		_box(Rect2(at.x+49.+i*14.,at.y-8.,9.,16.),GOLD if i<race.charges else BLUE,3)


func _pad(id:String,rect:Rect2,caption:String="",hint:String="") -> void:
	var active:=controls.down(id) or (id=="auto" and controls.auto_gas)
	var highlight:=(id=="horn" and race.signal_target()>=0) or (id=="boost" and race.boost_ready())
	buttons[id]=rect
	var fill:=MINT if active else GOLD if highlight else COAL
	var ink:=INK if active or highlight else PAPER
	_box(rect,fill,22 if rect.size.y>69. else 16)
	var p:=rect.get_center()
	if id in ["left","right","horn","camera","rear","boost"]:
		_icon(id,p+Vector2.UP*(9. if hint!="" else .0),ink,25. if rect.size.y>72. else 18.)
	if caption!="":
		_label(caption,p,22,ink,2,1,rect.size.x-15.)
	if hint!="":
		_label(hint,Vector2(p.x,rect.end.y-17.),16,ink,2,1,rect.size.x-13.)


func _touch() -> void:
	var w:=size.x
	var h:=size.y
	var bottom:=h-24.
	var edge:=24.
	_pad("left",Rect2(edge,bottom-121.,125.,121.))
	_pad("right",Rect2(edge+137.,bottom-121.,125.,121.))
	_pad("rear",Rect2(edge,bottom-213.,83.,77.),"","Назад")
	_pad("camera",Rect2(edge+95.,bottom-213.,83.,77.))
	_pad("drift",Rect2(w-edge-254.,bottom-109.,117.,109.),"Занос")
	_pad("brake",Rect2(w-edge-126.,bottom-126.,126.,126.),"Тормоз")
	_pad("horn",Rect2(w-edge-113.,bottom-241.,113.,103.),"","Гудок")
	_pad("auto",Rect2(w-edge-262.,bottom-199.,137.,77.),"Автогаз")
	if race.boost>0:
		_pad("boost",Rect2(w-edge-106.,bottom-348.,106.,95.),"","×%d"%race.charges)
	var p:=Vector2(w*.5,h-53.)
	_box(Rect2(p-Vector2(74.,27.),Vector2(148.,54.)),COAL,13)
	_label("%d км/ч"%roundi(absf(race.hero.speed)*3.6),p,25,PAPER,2,1)
	if mirror and not rear:
		_badges(Vector2(128.,153.))


func _feedback() -> void:
	var center:=size.x*.5
	if impact>.0:
		var color:=Color(RED,.26*impact)
		for x in [.0,size.x-9.]:
			draw_rect(Rect2(x,.0,9.,size.y),color)
	if boost_flash>.0:
		for i in 16:
			var a:=float(i)*2.412+clock*.15
			var ray:=Vector2(cos(a),sin(a))
			var start:=Vector2(.818+.082*sin(19.*clock+i),.892)*size*.5
			draw_line(size*.5+ray*start,size*.5+ray*size*.716,Color(MINT,.287*boost_flash),2.,true)
	var first:=race.signal_target()
	if first>=0:
		var key:="X" if controls.pad else "G"
		var hint:="Гудок" if controls.touch else "Гудок  "+key
		var who:String=Race.FRIEND_NAMES[first]
		var pos:=Vector2(center,157.)
		var strip:=Rect2(pos-Vector2(134.,26.),Vector2(268.,52.))
		_box(strip,GOLD,14)
		_icon("horn",pos+Vector2(-106.,.0),INK,14.)
		_label(who+"    "+hint,pos+Vector2.RIGHT*13.,21,INK,2,1,207.)
	elif notice_time>.0:
		var width:=minf(432.,maxf(172.,_bold.get_string_size(toast,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+54.))
		var pos:=Vector2(center,152.-pulse*6.)
		_box(Rect2(pos-Vector2(width*.5,22.),Vector2(width,44.)),COAL,13)
		_label(toast,pos,21,tint,2,1,width-30.)
	elif race.pressure>.58:
		var pos:=Vector2(center,152.)
		_box(Rect2(pos-Vector2(129.,22.),Vector2(258.,44.)),RED,13)
		_label("Патруль рядом!",pos,21,INK,2,1)
	if visible_target and first>=0:
		var point:=Vector2(clampf(target.x,55.,size.x-55.),clampf(target.y,204.,size.y*.69))
		draw_circle(point,23.,INK,true,-1.,true)
		draw_circle(point,19.,GOLD,true,-1.,true)
		_icon("horn",point,INK,12.)
		var arrow:=PackedVector2Array([point+Vector2(-8.,18.),point+Vector2(8.,18.),point+Vector2(.0,31.)])
		draw_colored_polygon(arrow,GOLD)
	if race.hero.sliding and race.combo>2.1:
		var p:=Vector2(center,size.y*.752)
		_shadow("Занос   %d м"%roundi(race.combo),p,23,GOLD,2,1)


func _count() -> void:
	var t:=size*.5
	var numeral:="2" if countdown>.72 else "1" if countdown>.199 else "ПОШЁЛ!"
	if race.chapter>0 and countdown>.38:
		numeral="ЭТАП  "+str(race.chapter+1)
	var diameter:=194. if numeral.length()>1 else 103.
	_box(Rect2(t-Vector2(diameter*.5,51.),Vector2(diameter,102.)),COAL,31)
	_label(numeral,t,69 if diameter<120. else 36,GOLD,2,1)
	if race.assist:
		_shadow("Помощь с рулём включена",t+Vector2.DOWN*86.,22,MINT,2,1)


func _subtitles(y:float=-1.) -> void:
	if line=="":
		return
	if y<.0:
		y=size.y-(125. if controls.touch else 95.)
	var cap:=size.x-(611. if controls.touch else 480.)
	var w:=minf(cap,maxf(239.,_bold.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+48.))
	var center:=Vector2(size.x*.5,y)
	_box(Rect2(center-Vector2(w*.5,24.),Vector2(w,48.)),COAL,12)
	_label(line,center,21,PAPER,1,1,w-31.)


func _ending() -> void:
	var text:="Под часами!" if race.state=="won" else "Время вышло" if race.caught_by=="clock" else "Догнали"
	var p:=Vector2(size.x*.5,112.)
	_shadow(text,p,53,MINT if race.state=="won" else GOLD,2,1)


func _sheet(is_pause:bool) -> void:
	var win:=race.state=="won"
	var choices:=menu()
	var height:=clampf((327. if is_pause else 398.)+choices.size()*65.,469.,size.y-54.)
	var rect:=Rect2(size.x-515.,(size.y-height)*.5,476.,height)
	draw_rect(Rect2(Vector2.ZERO,size),Color(.02,.069,.09,.288 if is_pause else .127))
	_box(rect,COAL,23)
	var p:=rect.position+Vector2(29.,36.)
	var tint_top:=MINT if win or is_pause else GOLD
	_box(Rect2(p.x,p.y-7.,7.,18.),tint_top,4)
	_label("ПЛАН-ПЕРЕХВАТ    /    ЭТАП "+str(race.chapter+1),p+Vector2.RIGHT*19.,16,tint_top,2)
	var title:="Пауза" if is_pause else "Успел к рынку!" if win else "Время вышло" if race.caught_by=="clock" else "Патруль догнал"
	_label(title,p+Vector2.DOWN*54.,40,PAPER,2,0,415.)
	var section:="Два берега"
	if race.route!="":
		section="По мосту" if race.route=="bridge" else "Через причал"
	if not win:
		section=Road.TITLES[race.chapter]
	var distance:=str(mini(Road.FINISH,roundi(race.best_s)))+" м"
	_label(section+"    /    "+distance+"    /    "+str(race.score())+" очк.",p+Vector2.DOWN*99.,19,DIM,1,0,415.)
	draw_line(p+Vector2.DOWN*126.,p+Vector2(416.,126.),BLUE,2.)
	if is_pause:
		var device:="W / S    Газ и тормоз       A / D    Руль"
		var second:="Пробел    Занос     G    Гудок     C    Камера"
		if controls.pad:
			device="RT / LT    Газ и тормоз       Стик    Руль"
			second="B    Занос      X    Гудок      Y    Камера"
		if controls.touch:
			device="Удерживай стрелки для поворота."
			second="Кнопка «Автогаз» включает и выключает газ."
		_label(device,p+Vector2.DOWN*154.,19,PAPER,1,0,415.)
		_label(second,p+Vector2.DOWN*188.,19,PAPER,1,0,415.)
		_label("До арки по дороге. Друзьям подай гудок.",p+Vector2.DOWN*228.,17,MINT,1,0,415.)
	else:
		var conditions:=[win,win and race.clean_time()<=race.target,win and race.signals()==3]
		var words:=["Доехать до рынка","До "+format_time(race.target)+" со штрафами","Поприветствовать друзей"]
		var badges:=["%d / 3"%race.passed,format_time(race.clean_time()),"%d / 3"%race.signals()]
		for i in 3:
			var baseline:=p+Vector2.DOWN*(157.+i*37.)
			_pictogram(baseline+Vector2.RIGHT*12.,int(conditions[i]),GOLD if conditions[i] else DIM,12.)
			_label(words[i],baseline+Vector2.RIGHT*37.,18,PAPER,1,0,292.)
			_label(badges[i],baseline+Vector2.RIGHT*415.,20,MINT if conditions[i] else DIM,2,2)
		var clock_line:="В пути  %s     /     Удары  %d     /     +%d с"%[format_time(race.time),race.hits,race.hits*2]
		_label(clock_line,p+Vector2.DOWN*271.,17,DIM,1,0,416.)
		if race.retries>=1 and not race.hard and not win:
			_label("С новой попытки поможем с рулём.",p+Vector2.DOWN*304.,17,MINT,1)
	var start:=rect.end.y-choices.size()*65.-20.
	for i in choices.size():
		var id:String=choices[i]
		_button(id,Rect2(p.x,start+65.*i,417.,54.),selection==i)


static func format_time(value:float) -> String:
	var total:=maxi(0,ceili(value))
	return "%d:%02d"%[total/60,total%60]

