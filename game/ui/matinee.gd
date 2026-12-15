extends Control
## The shot is live. Only the letterbox, subtitles and ticket insert are drawn.
const FONT := preload("res://ui/fonts/GolosText.ttf")
const INK:=Color("#081c23")
const GOLD:=Color("#ffc050")
const PAPER:=Color("#fff1d3")
const MINT:=Color("#73e9cd")
var title:=""
var sentence:=""
var total:=.0
var progress:=.0
var ticket:=.0
var fade:=.0
var touch:=false
var pad:=false
var heavy:=FontVariation.new()


func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	z_index=82
	heavy.base_font=FONT
	heavy.variation_embolden=.62
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _letters(at:Vector2,body:String,px:int,col:Color,bold:=true) -> void:
	draw_string(heavy if bold else FONT,at,body,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)


func _draw() -> void:
	var width:=size.x
	var height:=size.y
	var band:=maxf(72.,height*.112)
	draw_rect(Rect2(0,0,width,band*.72),INK)
	draw_rect(Rect2(0,height-band,width,band),INK)
	draw_rect(Rect2(0,height-3,width*progress,3),GOLD)
	var tag:="САДОВАЯ, 12     /     ПЯТНИЦА     /     08:00"
	_letters(Vector2(34,band*.36+7),tag,18,MINT)
	var hint:="Коснись, чтобы пропустить" if touch else ("A   Пропустить" if pad else "E   Пропустить")
	var x:=width-FONT.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x-34
	_letters(Vector2(x,band*.36+7),hint,19,PAPER,false)
	var px:=26
	var name_px:=19
	var leader:=title.to_upper()
	var nw:=heavy.get_string_size(leader,HORIZONTAL_ALIGNMENT_LEFT,-1,name_px).x
	var allowed:=width-90.-nw
	var tw:=FONT.get_string_size(sentence,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	while tw>allowed and px>14:
		px-=1
		tw=FONT.get_string_size(sentence,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var left:=(width-nw-26.-tw)*.5
	var y:=height-band*.51
	_letters(Vector2(left,y+7),leader,name_px,MINT if title=="Мама" else GOLD)
	_letters(Vector2(left+nw+26,y+float(px)*.35),sentence,px,PAPER,false)
	if ticket>.001:
		_stub(ticket)
	if fade>.0:
		draw_rect(Rect2(Vector2.ZERO,size),Color(INK,fade))


func _stub(amount:float) -> void:
	var center:=size*Vector2(.242,.61)+Vector2(-300.,60.)*(1.-amount)
	var unit:=minf(size.x/1280.,size.y/720.)
	draw_set_transform(center,-.105-((1.-amount)*.44),Vector2.ONE*unit)
	draw_rect(Rect2(-145,-62,304,144),Color("#081c2366"))
	draw_rect(Rect2(-152,-72,304,144),PAPER)
	draw_rect(Rect2(-152,-72,304,32),Color("#de4b35"))
	_letters(Vector2(-136,-49),"КАТЕР  «АВАНС»",17,PAPER)
	_letters(Vector2(-136,12),"1 БИЛЕТ",41,INK)
	_letters(Vector2(-136,49),"СОЛНЕЧНЫЙ БРОД",16,INK,false)
	draw_dashed_line(Vector2(86,-68),Vector2(86,70),INK,1.5,5.,true)
	for j in 21:
		draw_rect(Rect2(99,-31+j*4,40,1+j%3),INK)
	draw_set_transform(Vector2.ZERO)
