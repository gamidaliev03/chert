extends Control
## Hand-painted radio scale. The needle follows the physical dial.
const Tune:=preload("tune.gd")
const Regular:=preload("res://ui/fonts/GolosText.ttf")
const INK:=Color("#142931")
const MINT:=Color("#76ebc1")
const IVORY:=Color("#fff3ce")
const GOLD:=Color("#ffc24c")
const PINK:=Color("#e96944")
const SLATE:=Color("#496169")
var tune:Tune
var head:FontVariation
var touch:=false
var target:=Rect2()
var stop:=Rect2()
var yes:=Rect2()
var no:=Rect2()
var finger:=-14


func setup(item:Tune,mobile:bool) -> void:
	tune=item
	touch=mobile
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	head=FontVariation.new()
	head.base_font=Regular
	head.variation_embolden=.68
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layout()


func _layout() -> void:
	var w:=minf(554.,size.x-250.)
	target=Rect2((size.x-w)*.5,size.y-97.,w,50.)
	stop=Rect2(size.x-76.,20.,54.,54.)
	yes=Rect2(size.x*.5+6.,size.y-99.,261.,66.)
	no=Rect2(size.x*.5-251.,size.y-99.,235.,66.)


func _pill(frame:Rect2,color:Color,arc:=20,edge:=Color.TRANSPARENT) -> void:
	var card:=StyleBoxFlat.new()
	card.bg_color=color
	card.set_corner_radius_all(arc)
	if edge.a>.0:
		card.border_color=edge
		card.set_border_width_all(2)
	draw_style_box(card,frame)


func _text(at:Vector2,line:String,px:int,col:Color,heavy:=true,center:=true) -> void:
	var f:Font=head if heavy else Regular
	var p:=at
	if center:
		p.x-=f.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
	p.y+=px*.33
	draw_string(f,p.round(),line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)


func money(value:int) -> String:
	return str(floori(value/1000.))+" %03d ₽"%[value%1000] if value>=1000 else str(value)+" ₽"


func _draw() -> void:
	if tune==null:
		return
	_layout()
	var center:=size.x*.5
	if tune.pause:
		draw_rect(Rect2(Vector2.ZERO,size),Color("#061c23b5"))
		_pill(Rect2(center-290.,size.y-188.,580.,175.),INK,28)
		_text(Vector2(center,size.y-145.),"Перерыв в эфире",24,IVORY)
		_pill(no,SLATE)
		_pill(yes,GOLD)
		_text(no.get_center(),"Уйти с ТВ" if touch else "2   Уйти с ТВ",20,IVORY)
		_text(yes.get_center(),"Продолжить" if touch else "1   Продолжить",20,INK)
		return
	if tune.state=="exit":
		return
	_pill(Rect2(25.,21.,229.,58.),Color("#142931e9"),17)
	_text(Vector2(45.,40.),"ЛОМБАРД   /   ДВА УСА",14,MINT,true,false)
	_text(Vector2(45.,61.),"«%s»   ·   %d%%"%[tune.lot.title,tune.lot.condition],18,IVORY,true,false)
	_pill(stop,Color("#142931d9"),22)
	for s in [-1,1]:
		var x:=stop.get_center()+Vector2(s*4.65,.0)
		draw_line(x-Vector2.UP*9.,x+Vector2.UP*9.,IVORY,4.4,true)
	if tune.state=="offer":
		_pill(no,INK,26,IVORY)
		_text(no.get_center(),"Забрать ТВ" if touch else "Q   Забрать ТВ",20,IVORY)
		_pill(yes,GOLD,26,IVORY)
		_text(yes.get_center(),("Продать   " if touch else "E   Продать   ")+money(tune.wage),20,INK)
		return
	var base:=target.get_center()
	var band:=Rect2(target.position-Vector2(32.,46.),target.size+Vector2(64.,76.))
	_pill(band,Color("#0819204d"),35)
	_pill(Rect2(band.position+Vector2(.0,-5.),band.size),Color("#102932f8"),35,Color("#604931"))
	var checked:=tune.state=="watch"
	var label:String=["Аквариум","Футбол","Вечерний Брод"][tune.channel] if checked else ("Веди стрелку к цели" if touch else "A     ‹     Поймай канал     ›     D")
	if not touch and not Input.get_connected_joypads().is_empty() and not checked:
		label="↔   Поймай канал"
	_text(Vector2(center,target.position.y-21.),label,18,IVORY)
	for j in 3:
		var bulb:=Vector2(target.position.x+7.+j*24.,target.position.y-20.)
		draw_circle(bulb,7.,MINT if j<tune.stations else SLATE,true,-1.,true)
	_text(target.position+Vector2(target.size.x-43.,-21.),money(tune.wage),17,GOLD)
	var y:=base.y
	_pill(target,Color("#eec781"),12)
	var x0:=target.position.x
	var range_width:=target.size.x*tune.width()
	var center_dial:=x0+tune.target()*target.size.x
	_pill(Rect2(center_dial-range_width,y-21.,range_width*2.,42.),Color("#21826f"),8)
	for j in 61:
		var h:=13. if j%5==0 else 6.
		var x:=x0+target.size.x*j/60.
		draw_line(Vector2(x,y-h*.5),Vector2(x,y+h*.5),INK if absf(x-center_dial)>range_width else IVORY,1.8,true)
	var dial:=Vector2(x0+tune.dial*target.size.x,y)
	var follow:=MINT if tune.focus>.02 else PINK
	draw_line(dial+Vector2.UP*26.,dial+Vector2.DOWN*26.,INK,7.,true)
	draw_line(dial+Vector2.UP*25.,dial+Vector2.DOWN*25.,follow,4.,true)
	draw_circle(dial,10.,INK,true,-1.,true)
	draw_circle(dial,6.,follow,true,-1.,true)
	if tune.focus>.0:
		draw_arc(dial,15.,-PI*.5,TAU*tune.focus-PI*.5,31,IVORY,3.,true)
	if tune.state=="tune" and tune.elapsed<9. and not touch:
		_text(Vector2(center,size.y-34.),"Остановись в зелёном или нажми E",13,IVORY,false)
	else:
		_text(Vector2(center,size.y-34.),"Сигнал пойман" if checked else "Удержи в зелёном",13,MINT,false)

