extends Control
## Original double-page printed keepsake. The six frames come only from the
## current player's local photo album. Nothing is posted or uploaded.
const Book:=preload("res://sim/postcards.gd")
const FONT:=preload("res://ui/fonts/GolosText.ttf")
const DIMENSIONS:=Vector2i(1800,1080)
const IVORY:=Color("#f2e9ce")
const TYPE:=Color("#182f37")
const TEAL:=Color("#176b68")
const RED:=Color("#bb4229")
const DUST:=Color("#93654814")
var bold:=FontVariation.new()
var photos:Dictionary
var dates:Dictionary


func _ready() -> void:
	bold.base_font=FONT
	bold.variation_embolden=.66
	size=Vector2(DIMENSIONS)
	mouse_filter=Control.MOUSE_FILTER_IGNORE


func _text(x:float,y:float,line:String,px:int,col:=TYPE,strong:=false) -> void:
	draw_string(bold if strong else FONT,Vector2(x,y),line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)


func _rule(y:float,thick:=2.,ink:=TYPE) -> void:
	draw_rect(Rect2(51.,y,1698.,thick),ink)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),IVORY)
	var rng:=RandomNumberGenerator.new()
	rng.seed=52198
	for j in 3300:
		var at:=Vector2(rng.randf_range(0,size.x),rng.randf_range(0,size.y))
		draw_rect(Rect2(at,Vector2(rng.randf_range(.5,4.),1.)),DUST)
	_rule(40.,6.)
	_rule(51.)
	_text(49,128,"БРОДСКИЕ ВЕСТИ",78,TYPE,true)
	_text(938,95,"РЕПОРТАЖ    /    СОЛНЕЧНЫЙ БРОД",26,RED,true)
	_text(938,131,"Шесть фотографий Артёма Зуева",26,TYPE)
	draw_rect(Rect2(1537,65,211,73),TEAL)
	_text(1565,114,"№ 12   /   6",30,IVORY,true)
	_rule(151.,4.)
	_text(50,226,"«Мам, я на работе»",65,TEAL,true)
	_text(862,199,"Мы попросили его показать город, который он знает с детства.",26,TYPE)
	_text(862,232,"Подписи попросили у человека, который с детства знает его.",26,TYPE)
	_rule(254.)
	for k in Book.CARDS.size():
		var id:String=Book.CARDS.keys()[k]
		var info: Array=Book.CARDS[id]
		var o:=Vector2(52+575*(k%3),275+378*floori(k/3.))
		var box:=Rect2(o,Vector2(545,234))
		if photos.has(id):
			var tx:Texture2D=photos[id]
			var natural:=tx.get_size()
			var span:=box.size/maxf(box.size.x/natural.x,box.size.y/natural.y)
			draw_texture_rect_region(tx,box,Rect2((natural-span)*.5,span))
		draw_rect(box.grow(1.),TYPE,false,2.)
		var record:Dictionary=dates.get(id,{})
		var minute:=int(record.get("minute",0))
		var heading:="%02d  %s"%[k+1,info[0]]
		_text(o.x,o.y+274.,heading,30,TYPE,true)
		var hour:="%02d:%02d"%[floori(minute/60.),minute%60]
		_text(o.x+468,o.y+273.,hour,23,RED,true)
		draw_multiline_string(FONT,o+Vector2(0,310),"«"+str(info[3])+"»",HORIZONTAL_ALIGNMENT_LEFT,542,24,3,TYPE)
	_rule(1013.,4.)
	_text(51,1050,"ВНЕШТАТНЫЙ ФОТОКОРРЕСПОНДЕНТ   /   АРТЁМ ЗУЕВ",22,TEAL,true)
	_text(979,1050,"ОБЩЕСТВЕННЫЙ РЕДАКТОР   /   ВАЛЕНТИНА ЗУЕВА",22,TEAL,true)
