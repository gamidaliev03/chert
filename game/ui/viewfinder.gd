extends Control

const EDITION:=preload("res://art/brod/paper.png")
const Book := preload("res://sim/postcards.gd")
const FONT := preload("res://ui/fonts/GolosText.ttf")
const INK := Color("#0b232b")
const GLASS := Color("#0a272fea")
const PAPER := Color("#fff4da")
const MID := Color("#b4d4d1")
const MINT := Color("#78ebd0")
const GOLD := Color("#ffc24f")
const RED := Color("#ff7253")
var album
var zones := {}
var hovered := ""
var bold := FontVariation.new()


func _ready() -> void:
	bold.base_font=FONT
	bold.variation_embolden=.54


func point(p:Vector2) -> void:
	var hover:=hit(p)
	if hover!=hovered:
		hovered=hover
		queue_redraw()


func hit(p:Vector2) -> String:
	for id:String in zones:
		if zones[id].has_point(p):
			return id
	return ""


func _plate(r:Rect2,c:Color,radius:=14) -> void:
	var box:=StyleBoxFlat.new()
	box.bg_color=c
	box.set_corner_radius_all(radius)
	draw_style_box(box,r)


func _text(x:float,y:float,line:String,px:int,col:Color=PAPER,strong:=false,w:float=-1.) -> void:
	var type:Font=bold if strong else FONT
	draw_string(type,Vector2(x,y),line,HORIZONTAL_ALIGNMENT_LEFT,w,px,col)


func _center(r:Rect2,line:String,px:int,col:Color=PAPER,strong:=false) -> void:
	var type:Font=bold if strong else FONT
	draw_string(type,Vector2(r.position.x,r.get_center().y+px*.345),line,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,px,col)


func _bar(commands:Array,y:float) -> void:
	var gap:=12.
	var total:=gap*(commands.size()-1)
	for cmd:Array in commands:
		total+=cmd[2]
	var x:=(size.x-total)*.5
	for cmd:Array in commands:
		var id:String=cmd[0]
		var rect:=Rect2(x,y,float(cmd[2]),62.)
		var main:=cmd.size()>3
		var color:Color=(GOLD if main else GLASS) if hovered!=id else (PAPER if main else Color("#184650"))
		_plate(rect,color,18)
		_center(rect,cmd[1],22,INK if main else PAPER,true)
		zones[id]=rect.grow(4)
		x+=float(cmd[2])+gap


func _draw() -> void:
	if album==null or album.game==null:
		return
	zones.clear()
	var touch:bool=album.game.hud.touch
	var y:=size.y-92.
	var subject:String=Book.CARDS[album.key][0] if album.key in Book.CARDS else "Свободный кадр"
	match album.game.mode:
		"ferris":
			_ride(y,touch)
		"album":
			_book(y,touch)
		"edition","spread":
			_paper(y,touch)
		"photo":
			_photo(y,touch,subject)
		"proof":
			_printed(y,touch,subject)
	if not album.last_note.is_empty():
		var r:=Rect2(size.x*.5-398.,y-65.,796.,50.)
		_plate(r,INK,16)
		_center(r,album.last_note,19,MINT)


func _ride(y:float,touch:bool) -> void:
	var ride=album.game.wheel
	var height:=0. if not is_instance_valid(ride.cabin) else maxf(.0,ride.cabin.global_position.y-2.)
	var x:=size.x*.5
	_plate(Rect2(32,32,302,85),GLASS,18)
	_text(53,62,"ЧЁРТ   /   ЯРМАРКА",15,GOLD,true)
	_text(53,94,"%.1f м    ·    %s"%[height,ride.VIEWS[ride.view]],22,PAPER,true)
	var a:=Vector2(287.,74.)
	draw_arc(a,23.,0,TAU,44,Color("#548385"),4.,true)
	draw_arc(a,23.,PI*.5,PI*.5+ride.angle,44,MINT,4.,true)
	draw_circle(a+Vector2(0,23.).rotated(ride.angle),5.,GOLD,true,-1,true)
	if ride.high:
		var r:=Rect2(x-215.,33.,430.,59.)
		_plate(r,MINT,19)
		_center(r,"Кадр для газеты  ·  Брод с высоты",21,INK,true)
	_bar([["switch","Сменить вид" if touch else "E  ·  Сменить вид",240],
		["photo","Фотографировать" if touch else "K  ·  Снять",260,true],["back","Закончить" if touch else "Esc  ·  Закончить",240]],y)


func _photo(y:float,touch:bool,subject:String) -> void:
	var rect:=Rect2(45,96,size.x-90,y-116)
	var white:=Color("#fff4daee")
	for side in [-1,1]:
		for edge in [-1,1]:
			var c:=rect.get_center()+Vector2(side,edge)*rect.size*.5
			draw_polyline(PackedVector2Array([c-Vector2(side*42,0),c,c-Vector2(0,edge*42)]),white,4.,true)
	var mark:=size*.5
	draw_arc(mark,10.,0,TAU,40,Color("#fff6db9e"),1.5,true)
	draw_circle(mark,2.,PAPER)
	var intro:=Rect2(45.,23.,350.,55.)
	_plate(intro,GLASS)
	draw_circle(Vector2(72,50),8.,MINT if album.key in Book.CARDS else GOLD)
	_text(94.,58.,subject,21,PAPER,true)
	var hint:=Rect2(size.x-627.,23.,581.,55.)
	_plate(hint,GLASS)
	var help:="Веди пальцем по кадру" if touch else "Тяни мышью или используй WASD"
	_center(hint,help+"   /   %.0f°"%album.game.camera.fov,20)
	var choices:=[["back","Назад" if touch else "Esc  ·  Назад",164],["widen","−",65],["zoom","+",65],["reset","Сброс",122]]
	if album.from_ride or album.orbit:
		choices.append(["front","Ракурс" if touch else "R  ·  Ракурс",166])
	choices.append(["book","Альбом" if touch else "Y  ·  Альбом",171])
	choices.append(["take","Снять" if touch else "E  ·  Снять",214,true])
	_bar(choices,y)


func _printed(y:float,touch:bool,subject:String) -> void:
	var r:=Rect2(28,27,472,88)
	_plate(r,GLASS,20)
	draw_circle(Vector2(65,71),20,MINT)
	draw_polyline(PackedVector2Array([Vector2(55,71),Vector2(62,78),Vector2(76,64)]),INK,4.,true)
	_text(99,59,"СОХРАНЕНО   /   %d ИЗ 6"%album.count_cards(),16,MINT,true)
	_text(99,94,subject,26,PAPER,true)
	if album.paid:
		var pay:=Rect2(size.x-501,27,471,68)
		_plate(pay,GOLD,19)
		_center(pay,"Гонорар за репортаж   +%d ₽"%Book.PAY,22,INK,true)
	var note:="На устройстве останется последний свободный кадр."
	if album.key in Book.CARDS:
		note="Мама   /   "+str(Book.CARDS[album.key][3])
	var line:=Rect2(size.x*.5-585,y-69.,1170.,52.)
	_plate(line,GLASS)
	_center(line,note,20,PAPER)
	var buttons:=[["photo","Снять ещё" if touch else "K  ·  Снять ещё",215],["download","Скачать JPG" if touch else "D  ·  Скачать JPG",252],
		["book","Альбом" if touch else "Y  ·  Альбом",185]]
	if album.game.dinner.state.get("photo_fee",false):
		buttons.append(["paper","Газета" if touch else "N  ·  Газета",193,true])
	buttons.append(["back","Готово" if touch else "E  ·  Готово",212,true])
	_bar(buttons,y)

func _book(y:float,touch:bool) -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#061d25f4"))
	var x:=size.x*.5-576.
	var top:float=(size.y-720.)*.5+30.
	_text(x,top+14,"БРОДСКИЕ ВЕСТИ    /    ЗАДАНИЕ РЕДАКЦИИ",16,MINT,true)
	_text(x,top+62,"Мам, я на работе",41,PAPER,true)
	var intro:="Собери шесть кадров. Гонорар за полосу — %d ₽."%Book.PAY
	if bool(album.game.dinner.state.get("photo_fee",false)):
		intro="Полоса вышла! Гонорар у тебя на карте."
	_text(x+469,top+54,intro,20,MID)
	_text(x+1080,top+57,"%d / 6"%album.count_cards(),27,GOLD,true)
	var step:=Vector2(390.,204.)
	for i:int in Book.CARDS.size():
		var id:String=Book.CARDS.keys()[i]
		var chosen:bool=i==album.card
		var box:=Rect2(Vector2(x,top+85)+Vector2(i%3,floori(i/3.))*step,Vector2(369,184))
		var pos:=box.position
		var ready:bool=album.thumbs.has(id)
		var key:="pick_%d"%i
		zones[key]=box.grow(4.)
		if hovered==key or chosen:
			_plate(box.grow(5.),GOLD if chosen else MINT,14)
		_plate(box,PAPER if ready else Color("#173a42"),10)
		var frame:=Rect2(pos+Vector2(8.,8.),Vector2(353.,128.))
		if ready:
			var texture:Texture2D=album.thumbs[id]
			var natural:=texture.get_size()
			var scale:=maxf(frame.size.x/natural.x,frame.size.y/natural.y)
			var area:=Rect2((natural-frame.size/scale)*.5,frame.size/scale)
			draw_texture_rect_region(texture,frame,area)
		else:
			_plate(frame,Color("#0d2b35"),5)
			_icon(frame.get_center(),i)
		var pad:=Rect2(pos+Vector2(17.,16.),Vector2(47.,35.))
		_plate(pad,INK,10)
		_center(pad,"%02d"%(i+1),18,GOLD,true)
		_text(pos.x+17.,pos.y+168.,Book.CARDS[id][0],21,INK if ready else PAPER,true)
		if ready:
			_text(pos.x+287,pos.y+167,"Готово",17,Color("#196e62"),true)
	var selection:String=Book.CARDS.keys()[album.card]
	var done:bool=album.thumbs.has(selection)
	var note:String=Book.CARDS[selection][1]
	var tag:="ЗАДАНИЕ"
	if done:
		note=Book.CARDS[selection][3]
		tag="МАМА"
	_text(x+1,top+523,tag,16,MINT,true)
	_text(x+149,top+525,note,21,PAPER)
	var tip:="Выбери карточку, затем нажми «Маршрут». Снимай фото через «Ещё»." if touch else "K  ·  Камера     1–6  ·  Карточка     E  ·  Маршрут     Y  ·  Закрыть альбом"
	_text(x,top+562,tip,18,MID)
	var controls:=[["back","Вернуться",166],["photo","Камера",149]]
	if album.thumbs.has("free"):
		controls.append(["free","Свободный кадр ↓",239])
	if done:
		controls.append(["postcard","Скачать фото" if album.original_id==selection else "Миниатюра ↓",197])
	if album.game.dinner.state.get("photo_fee",false):
		controls.append(["pin","Маршрут",167])
		controls.append(["paper","Газета" if touch else "N  ·  Газета",187,true])
	else:
		controls.append(["pin","Маршрут",215,true])
	_bar(controls,minf(top+597.,y))


func _icon(c:Vector2,id:int) -> void:
	var color:=Color("#829fa2")
	var light:=Color("#c1ded5")
	var size_icon:=31.
	match id:
		0:
			draw_polyline(PackedVector2Array([c+Vector2(-38,-8),c+Vector2(0,-38),c+Vector2(38,-8)]),light,4.,true)
			draw_rect(Rect2(c+Vector2(-27,-16),Vector2(54.,46.)),color,false,4.)
			draw_rect(Rect2(c+Vector2(-7.,5.),Vector2(14,25)),light)
		1:
			draw_arc(c-Vector2(0,6),size_icon,0,TAU,48,light,4.,true)
			for i:int in 8:
				var p:=c-Vector2(0,6)
				var end:=p+Vector2.UP.rotated(TAU*i/8.)*size_icon
				draw_line(p,end,color,2.,true)
				draw_circle(end,4.,light)
			draw_polyline(PackedVector2Array([c+Vector2(-19,35),c-Vector2(0,6),c+Vector2(19,35)]),color,4.,true)
		2:
			draw_polyline(PackedVector2Array([c+Vector2(-37,25),c+Vector2(11,9),c+Vector2(28,-7),c+Vector2(-2,-35)]),light,5.,true)
			draw_line(c+Vector2(-12,-32),c+Vector2(9,-39),light,5.)
			for p:Vector2 in [Vector2(-30,26),Vector2(33,-1)]:
				draw_arc(c+p,8.,0,TAU,32,color,4.,true)
		3:
			draw_rect(Rect2(c-Vector2(33.,13.),Vector2(66.,41.)),color,false,4.)
			for i:int in 5:
				var off:=c+Vector2(-32.+i*16.,-4.)
				draw_line(off,off+Vector2(.0,-25.),light if i%2==0 else color,12.)
				draw_circle(off,6.,light if i%2==0 else color)
		4:
			draw_rect(Rect2(c-Vector2(31,31),Vector2(62.,54.)),light,false,4.)
			draw_rect(Rect2(c-Vector2(23,23),Vector2(46,24)),color)
			for side in [-1,1]:
				draw_circle(c+Vector2(side*20,14),5.,light)
				draw_line(c+Vector2(side*20,25),c+Vector2(side*20,33),light,8.)
		5:
			draw_polyline(PackedVector2Array([c+Vector2(-43,3),c+Vector2(43,3),c+Vector2(30,25),c+Vector2(-30,25),c+Vector2(-43,3)]),light,4.,true)
			draw_rect(Rect2(c-Vector2(25,18),Vector2(50,21)),color,false,4.)
			draw_line(c+Vector2(8,-18),c+Vector2(8,-32),light,10.)


func _paper(y:float,touch:bool) -> void:
	var spread:bool=album.game.mode=="spread"
	var ready:bool=album.proof_page!=null
	if not spread:
		var natural:=EDITION.get_size()
		var span:=size/maxf(size.x/natural.x,size.y/natural.y)
		draw_texture_rect_region(EDITION,Rect2(Vector2.ZERO,size),Rect2((natural-span)*.50,span))
		var at:=Vector2(size.x*.048,size.y*.42-188.)
		_plate(Rect2(at,Vector2(425.,368.)),GLASS,20)
		var x:=at.x+26.
		var row:=at.y
		_text(x,row+39,"БРОДСКИЕ ВЕСТИ    /    № 12",18,MINT,true)
		_text(x,row+92,"Сын в газете",39,PAPER,true)
		_text(x,row+149,"— Мам, зачем ты купила",23)
		_text(x,row+180,"одиннадцать экземпляров?",23)
		_text(x,row+233,"— Ровно по одному на всех.",23)
		_text(x,row+264,"И тебе купила бы, да ты уже",23)
		_text(x,row+295,"внутри.",23)
		_text(x,row+342,"Гонорар   ·   %d ₽ на карте"%Book.PAY,20,GOLD,true)
		_bar([["back","Альбом" if touch else "Y  ·  Альбом",210],["spread",("Моя полоса" if touch else "E  ·  Моя полоса") if ready else "Печатаем…",277,true]],y)
	else:
		draw_rect(Rect2(Vector2.ZERO,size),INK)
		if ready:
			var span:Vector2=album.proof_page.get_size()
			var cut:=span*minf((size.x-84.)/span.x,(y-41.)/span.y)
			var rect:=Rect2(Vector2((size.x-cut.x)*.5,20.),cut)
			draw_texture_rect(album.proof_page,rect,false)
		_bar([["back","Назад",187],["book","Альбом" if touch else "Y  ·  Альбом",200],["page","Скачать JPG" if touch else "D  ·  Скачать JPG",284,true]],y)
