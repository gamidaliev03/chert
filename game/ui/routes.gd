extends Control

## Foldout in the passenger's hands. Stations are projected from live
## metre coordinates, the places list and the map share the same callbacks.
const Atlas:=preload("res://world/region_atlas.gd")
const FONT:=preload("res://ui/fonts/GolosText.ttf")
const PRINT:=preload("res://art/atlas/regional_atlas.webp")
const SEA:=Color("#197d88")
const SEA_LIGHT:=Color("#56bac0")
const INK:=Color("#102f38")
const CREAM:=Color("#fff4d8")
const GROUND:=Color("#abe0ae")
const PAPER:=Color("#e9ecc2")
const GOLD:=Color("#ffc352")
const RED:=Color("#df5235")
const MINT:=Color("#83efcb")
const MUTED:=Color("#c1d9c8")
const SKY:=Color("#5cb6c7")
const BRICK:=[Color("#dc9457"),Color("#eac581"),Color("#ce7962"),Color("#f2d2a6"),Color("#deb288")]
const SHORT:={
	"home":"Дом","dash":"Забег","park":"Самокат","club":"Клуб","office":"Подстанция",
	"wheel":"Колесо","center":"Рынок","station":"Вокзал","quay":"Заречье",
	"workshop":"Литейная","lookout":"Смотровая","bridge":"Мост","lemon":"Лимонад",
	"cooperative":"Артель","stores":"Конный двор","rail":"Электричка",
	"courts":"Дворы","brod_pier":"Причал","advokatura_pier":"Остров"
}
var link
var points:Array
var hero:Vector2
var paths:Array
var focus:=-1
var boxes:Dictionary={}
var tabs:Array[Rect2]=[]
var heavy:=FontVariation.new()
var area:=Rect2()
var sheet:=Rect2()
var page:=0


func install(host,entries:Array,here:Vector2,geometry:Array,buttons:Array) -> void:
	link=host
	points=entries
	hero=here
	paths=geometry
	page=host.page
	clip_contents=true
	heavy.base_font=FONT
	heavy.variation_opentype={0x77676874:780.}
	mouse_filter=Control.MOUSE_FILTER_STOP
	for i in points.size():
		var choice:Button=buttons[i]
		choice.mouse_entered.connect(highlight.bind(i))
		choice.focus_entered.connect(highlight.bind(i))
	focus=1 if page==0 else 0
	queue_redraw()


func highlight(i:int) -> void:
	if focus==i:
		return
	focus=i
	queue_redraw()


func _gui_input(event:InputEvent) -> void:
	if link==null or link.game.panel!="city_link" or is_queued_for_deletion():
		return
	var tap:bool=event is InputEventScreenTouch and event.pressed or event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed
	if not tap and not event is InputEventMouseMotion:
		return
	var p:Vector2=event.position
	for index:int in tabs.size():
		if tabs[index].has_point(p):
			mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
			if tap:
				accept_event()
				if index==3:
					link.toggle()
				elif index==4:
					link.game.nights.poster.open()
				else:
					link.menu(index)
			return
	for i:int in boxes:
		if boxes[i].has_point(p):
			mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
			highlight(i)
			if tap:
				accept_event()
				link.go(points[i].id)
			return
	mouse_default_cursor_shape=Control.CURSOR_ARROW


func _mark(at:Vector2,txt:String,px:int,ink:Color,font:Font=FONT) -> void:
	if not is_instance_valid(font):
		return
	var len:=font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	draw_string(font,at-Vector2(len*.5,-px*.341),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px,ink)


func _point(pos:Vector2) -> Vector2:
	return sheet.position+sheet.size*(pos-area.position)/area.size


func _draw() -> void:
	if link==null or size.x<80. or size.y<180.:
		return
	boxes.clear()
	tabs.clear()
	var band:=54.
	var rect:=Rect2(0.,band,size.x,size.y-band-64.)
	if page<2:
		sheet=rect
		area=Rect2(-203.,-167.,339.,466.) if page==0 else Rect2(-400.,-179.,565.,514.)
		_city(rect)
	else:
		area=Rect2(Atlas.MINIMUM,Atlas.SIZE)
		var ratio:=minf(rect.size.x/1.23,rect.size.y)
		var fitted:=Vector2(ratio*1.23,ratio)
		sheet=Rect2(rect.get_center()-fitted*.5,fitted)
		draw_rect(rect,Color("#183d36"))
		draw_texture_rect(PRINT,sheet,false)
		draw_rect(sheet,Color("#07334428"))
	var at:=_point(hero)
	if rect.has_point(at):
		draw_circle(at,12.,Color("#15342d"),true,-1,true)
		draw_circle(at,9.,MINT,true,-1,true)
		draw_circle(at,4.,INK,true,-1,true)
	var occupied:Array[Rect2]=[]
	if rect.has_point(at):
		occupied.append(Rect2(at-Vector2.ONE*15.,Vector2.ONE*30.))
	for i:int in points.size():
		var station:Dictionary=points[i]
		if not station.at.is_finite():
			continue
		var pin:=_point(station.at)
		if not rect.grow(2.).has_point(pin):
			continue
		var key:String=station.id
		var label:String=SHORT.get(key,station.label)
		if label.length()>19:
			label=label.left(17)+"…"
		var width:=FONT.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+55.
		var badge:=Vector2(width,36.)
		var place:=Rect2()
		var side_first:float=-1. if key in ["station","home","dash","lookout","workshop","stores","club","brod_pier"] else 1.
		for orient:float in [side_first,-side_first]:
			for dy:float in [0.,-44.,44.,-85.,85.]:
				var offset:=Vector2(16. if orient>0 else -width-16.,dy-badge.y*.5)
				var here:=Rect2(pin+offset,badge)
				if not rect.grow(-4.).encloses(here):
					continue
				var ok:=true
				for taken:Rect2 in occupied:
					if taken.grow(4.).intersects(here):
						ok=false
						break
				if ok:
					place=here
					break
			if place.has_area():
				break
		if not place.has_area():
			place=Rect2((pin-Vector2(16.,18.)).clamp(rect.position+Vector2.ONE*4.,rect.end-Vector2(40.,41.)),Vector2(36.,36.))
			label=""
		occupied.append(place)
		boxes[i]=place
		var marked:=i==focus
		var base:=GOLD if marked else (RED if station.story else INK)
		var color:=INK if marked else CREAM
		var end:=Vector2(clampf(pin.x,place.position.x+12.,place.end.x-12.),place.get_center().y)
		draw_line(pin,end,INK,5.,true)
		draw_line(pin,end,base if marked else CREAM,2.,true)
		draw_circle(pin,6.5,INK,true,-1,true)
		draw_circle(pin,4.,GOLD if marked else CREAM,true,-1,true)
		var tag:=StyleBoxFlat.new()
		tag.bg_color=base
		tag.set_corner_radius_all(7)
		tag.set_border_width_all(1)
		tag.border_color=INK if marked else Color("#fff3dba5")
		tag.shadow_color=Color("#09272b4c")
		tag.shadow_size=3
		tag.shadow_offset=Vector2(1.,3.)
		draw_style_box(tag,place)
		var num:=place.position+Vector2(18.,18.)
		draw_circle(num,11.7,INK if marked else CREAM,true,-1,true)
		_mark(num,str(i+1),15,GOLD if marked else INK,heavy)
		if label!="":
			draw_string(FONT,place.position+Vector2(36.,23.6),label,HORIZONTAL_ALIGNMENT_LEFT,width-39,16,color)
	draw_rect(Rect2(0.,0.,size.x,band),INK)
	draw_rect(Rect2(0.,rect.end.y,size.x,64.),INK)
	var tab_w:=size.x/4.
	for i:int in 4:
		var t:=Rect2(i*tab_w,1.,tab_w-2.,band-6.)
		tabs.append(t)
		var active:bool=link.cabin if i==3 else mini(page,2)==i
		var caption:String
		if i==3:
			caption=("✓ " if active else ("" if link.game.hud.touch else "B  "))+"САЛОН"
		else:
			caption=link.PAGE_NAMES[i].to_upper()
		draw_rect(t,(MINT if active else Color("#165b60")) if i==3 else (GOLD if active else Color("#214856")))
		var width:=heavy.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
		var font_size:=clampi(floori(16.*(t.size.x-5.)/maxf(width,1.)),10,16)
		_mark(t.get_center(),caption,font_size,INK if active else CREAM,heavy)
	var hint:="Коснись номера на карте" if link.game.hud.touch else "Выбери номер на карте"
	if focus>=0 and focus<points.size():
		var picked:Dictionary=points[focus]
		hint=picked.label
		if picked.at.is_finite():
			var metres:=roundi(hero.distance_to(picked.at))
			hint+=("   ·   %.1f км"%(metres/1000.)) if metres>=1000 else ("   ·   %d м"%metres)
	var poster:=Rect2(size.x-minf(132.,size.x*.36)-4.,size.y-56.,minf(132.,size.x*.36),48.)
	tabs.append(poster)
	var limit:=poster.position.x-9.
	var scale:=clampi(floori(18.*limit/maxf(heavy.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x,1.)),12,18)
	draw_string(heavy,Vector2(3.,size.y-31.+scale*.34),hint,HORIZONTAL_ALIGNMENT_CENTER,limit,scale,MINT)
	var label:="АФИША" if link.game.hud.touch else "N  АФИША"
	draw_rect(poster,Color("#b94946"))
	_mark(poster.get_center(),label,clampi(floori(poster.size.x/6.4),10,17),CREAM,heavy)


func _city(field:Rect2) -> void:
	draw_rect(field,GROUND)
	var shade:=Color("#61977962")
	for i in 13:
		var x:float=field.position.x+field.size.x*i/12.
		draw_line(Vector2(x,field.position.y),Vector2(x,field.end.y),shade,1.)
	for i in 11:
		var y:float=field.position.y+field.size.y*i/10.
		draw_line(Vector2(field.position.x,y),Vector2(field.end.x,y),shade,1.)
	var roads:=[]
	var buildings:=[]
	var water:=[]
	for piece:Dictionary in paths:
		var a:=_point(piece.start)
		var b:=_point(piece.end)
		if not field.intersects(Rect2(a,b-a).abs().grow(22.)):
			continue
		var width:=maxf(2.1,float(piece.get("width",.0))*field.size.y/area.size.y)
		if piece.kind=="water":
			water.append([a,b,width])
		elif piece.kind=="building":
			buildings.append(Rect2(a,b-a).abs())
		elif piece.kind=="rail":
			draw_dashed_line(a,b,INK,2.5,4.0,true)
		else:
			roads.append([a,b,width])
	for line:Array in water:
		draw_line(line[0],line[1],SEA,line[2]+4.,true)
		draw_circle(line[0],line[2]*.5+2.,SEA,true,-1,true)
	for line:Array in water:
		draw_line(line[0],line[1],SEA_LIGHT,line[2]-1.,true)
		draw_circle(line[0],maxf(1.,line[2]*.5-.5),SEA_LIGHT,true,-1,true)
	for line:Array in roads:
		draw_line(line[0],line[1],Color("#729778"),line[2]+1.9,true)
	for line:Array in roads:
		draw_line(line[0],line[1],PAPER,line[2],true)
	for i:int in buildings.size():
		var box:Rect2=buildings[i]
		if box.size.x<1.5 or box.size.y<1.5:
			continue
		draw_rect(Rect2(box.position+Vector2(1.4,2.7),box.size),Color("#857450"))
		draw_rect(box,BRICK[i%BRICK.size()])
		if box.size.x>5. and box.size.y>5.:
			draw_line(box.position,box.position+Vector2(box.size.x,0.),CREAM,1.)
			draw_rect(box,Color("#9a7649"),false,.92)

