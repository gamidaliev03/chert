extends Control
## Typography, ink and hand-drawn symbols used on the court papers.
const FONT:=preload("res://ui/fonts/GolosText.ttf")
const INK:=Color("#202e36")
const NIGHT:=Color("#102531")
const TEAL:=Color("#146861")
const LEAF:=Color("#23644e")
const TOMATO:=Color("#b74336")
const RUST:=Color("#8e402d")
const RIM:=Color("#d2bd98")
const PAPER:=Color("#fcf0d5")
const MILK:=Color("#fffaf0")
const DIM:=Color("#b8ccc7")
const GOLD:=Color("#ffca5d")
const MINT:=Color("#7ce0b9")
const ALERT:=Color("#ff9172")
const MUTED:=Color("#695c50")
const GLASS:=Color(.057,.123,.159,.923)
const SHADOW:=Color(.043,.057,.082,.331)
var _fonts:Array[FontVariation]=[]
var _styles:Dictionary={}
var _grad:=GradientTexture2D.new()


func prepare() -> void:
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for weight:float in [513.,712.,888.]:
		var face:=FontVariation.new()
		face.base_font=FONT
		face.variation_opentype={0x77676874:weight}
		_fonts.append(face)
	var gradient:=Gradient.new()
	gradient.offsets=PackedFloat32Array([.0,.31,.536,.796,1.])
	gradient.colors=PackedColorArray([Color(NIGHT,.928),Color(NIGHT,.861),Color(NIGHT,.564),Color(NIGHT,.114),Color(NIGHT,.033)])
	_grad.width=256
	_grad.height=8
	_grad.gradient=gradient
	_grad.fill_from=Vector2(.0,.5)
	_grad.fill_to=Vector2(1.,.5)


func box(area:Rect2,col:Color,radius:int=11,outline:Color=Color.TRANSPARENT,weight:int=0) -> void:
	if area.size.x<=.0 or area.size.y<=.0:
		return
	var key:=[col,radius,outline,weight]
	var style:=_styles.get(key) as StyleBoxFlat
	if not style:
		style=StyleBoxFlat.new()
		style.bg_color=col
		style.border_color=outline
		style.set_border_width_all(weight)
		style.set_corner_radius_all(radius)
		style.anti_aliasing=true
		if _styles.size()<160:
			_styles[key]=style
	draw_style_box(style,area)


func type(text:String,p:Vector2,px:int,col:Color=MILK,weight:int=1,align:int=0,limit:float=.0) -> void:
	var face:=_fonts[weight]
	var w:=face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if limit>.0 and w>limit:
		px=maxi(12,floori(px*limit/w))
		w=face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	p.x-=w*align*.5
	p.y+=(face.get_ascent(px)-face.get_descent(px))*.5
	draw_string(face,p.round(),text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)


func split_text(message:String,px:int,w:float,weight:int=0) -> PackedStringArray:
	var lines:=PackedStringArray()
	for line:String in message.split("\n"):
		var row:=""
		for part:String in line.split(" ",false):
			var next:=part if row=="" else row+" "+part
			if row!="" and _fonts[weight].get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:
				lines.append(row)
				row=part
			else:
				row=next
		if row!="":
			lines.append(row)
	return lines


func copy(lines:PackedStringArray,p:Vector2,px:int,h:float,color:Color=INK,weight:int=0,cap:float=.0) -> void:
	for line:String in lines:
		type(line,p,px,color,weight,0,cap)
		p.y+=h


func card(area:Rect2) -> void:
	box(area.grow(4.),Color(.03,.05,.08,.306),18)
	box(area,PAPER,14)
	box(area.grow(-7.),Color.TRANSPARENT,10,Color(RIM,.617),1)
	for n in 7:
		var q:=area.position+Vector2(area.size.x-99.+n*11.,18.)
		draw_line(q,q+Vector2(-4.,8.),RIM,1.66,true)


func rule(p:Vector2,length:float,color:Color=RIM) -> void:
	draw_line(p,p+Vector2(length,.0),color,1.43,true)


func ring(p:Vector2,r:float,colour:Color,width:float=2.,end:float=1.) -> void:
	if end>.001:
		draw_arc(p,r,-PI*.5,-PI*.5+TAU*end,48,colour,width,true)


func icon(key:String,p:Vector2,colour:Color,r:float=12.) -> void:
	var line:=maxf(2.,r*.17)
	var x:=Vector2.RIGHT*r
	var y:=Vector2.DOWN*r
	match key:
		"pause":
			for side:int in [-1,1]:
				box(Rect2(p+Vector2(r*(.398*side-.147),-r*.664),Vector2(r*.294,r*1.342)),colour,2)
		"up","down","left","right":
			var a:=x if key=="right" else -x if key=="left" else y if key=="down" else -y
			var b:=a.orthogonal()
			draw_polyline(PackedVector2Array([p-a*.386+b*.726,p+a*.421,p-a*.386-b*.726]),colour,line,true)
		"check":
			draw_polyline(PackedVector2Array([p-x*.691,p-x*.241+y*.513,p+x*.707-y*.592]),colour,line,true)
		"x":
			draw_line(p-x*.6-y*.6,p+x*.6+y*.6,colour,line,true)
			draw_line(p-x*.6+y*.6,p+x*.6-y*.6,colour,line,true)
		"map":
			for i in 3:
				var dx:=(i-1)*.632
				var t:=.128 if i==1 else -.108
				var a:=p+x*(dx-.317)+y*(t-.66)
				var b:=p+x*(dx+.316)+y*(-t-.66)
				draw_polyline(PackedVector2Array([a,b,b+y*1.32,a+y*1.32,a]),colour,line*.693,true)
		"post","letter","home":
			draw_rect(Rect2(p-x*.836-y*.589,Vector2(r*1.672,r*1.178)),colour,false,line*.812,true)
			draw_polyline(PackedVector2Array([p-x*.826-y*.544,p+y*.075,p+x*.826-y*.544]),colour,line*.812,true)
		"tray":
			draw_line(p-x*.843-y*.101,p+x*.843-y*.101,colour,line,true)
			draw_arc(p-y*.122,r*.708,.0,PI,20,colour,line,true)
			for n:int in [-1,0,1]:
				draw_line(p+x*n*.381-y*.399,p+x*n*.381-y*.714,colour,line*.671,true)
		"table","crown":
			draw_circle(p-x*.24-y*.23,r*.551,colour,true,-1.,true)
			draw_line(p-x*.07,p+x*.632+y*.662,colour,line*1.34,true)
			draw_circle(p+x*.603-y*.373,r*.188,colour,true,-1.,true)
		"pairs":
			draw_polyline(PackedVector2Array([p-x*.428-y*.572,p-x*.428+y*.524,p-x*.112+y*.524]),colour,line*1.88,true)
			draw_polyline(PackedVector2Array([p+x*.187-y*.684,p+x*.187+y*.381,p+x*.493+y*.381]),colour,line*1.88,true)
		"beat":
			for side:int in [-1,1]:
				var base:=p+x*.471*side-y*.123*side
				draw_circle(base+y*.474-x*.178,r*.303,colour,true,-1.,true)
				draw_line(base+y*.493,base-y*.672,colour,line,true)
			draw_line(p-x*.482-y*.549,p+x*.482-y*.799,colour,line*1.28,true)
		"gate":
			draw_polyline(PackedVector2Array([p+x*.206+y*.773,p-x*.649+y*.773,p-x*.649-y*.779,p+x*.206-y*.779]),colour,line,true)
			draw_line(p-x*.214,p+x*.697,colour,line,true)
			icon("right",p+x*.492,colour,r*.543)
		"respect","star":
			var points:=PackedVector2Array()
			for i in 10:
				points.append(p+Vector2.from_angle(i*PI*.2-PI*.5)*r*(.514 if i%2 else .934))
			draw_colored_polygon(points,colour)
		"clock":
			ring(p,r*.783,colour,line)
			draw_polyline(PackedVector2Array([p-y*.47,p,p+x*.351+y*.21]),colour,line,true)
		"car","wheel":
			box(Rect2(p-x*.861-y*.274,Vector2(r*1.74,r*.665)),colour,3)
			draw_polyline(PackedVector2Array([p-x*.634-y*.165,p-x*.412-y*.579,p+x*.321-y*.579,p+x*.502-y*.18]),colour,line,true)
			for side:int in [-1,1]:
				draw_circle(p+x*.489*side+y*.441,r*.194,colour)
		"phone":
			box(Rect2(p-x*.47-y*.869,Vector2(r*.94,r*1.738)),Color.TRANSPARENT,3,colour,2)
			draw_circle(p+y*.561,r*.106,colour)
		"bill","file":
			draw_rect(Rect2(p-x*.618-y*.765,Vector2(r*1.236,r*1.531)),colour,false,line*.873,true)
			for k:int in 3:
				draw_line(p-x*.326+y*.354*(k-1),p+x*.282+y*.354*(k-1),colour,line*.696,true)
		_:
			draw_circle(p,r*.637,colour,true,-1.,true)

