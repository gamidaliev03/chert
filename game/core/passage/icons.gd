extends RefCounted

## Consistent silhouettes on cards, props, navigation aids and touch controls.
const Board := preload("res://core/correspondent/board.gd")
const GROUPS := {
	"voice":["promise","listen","speakers"], "call":["dodge"], "cash":["collect","borrow","fair","payback","pay","self_pay","donate"],
	"pocket":["keep_rita_share","pocket","depot_short","garage_rent","island_sale","skim","hide","linen_sell","flowers_gift"],
	"list":["list","truth","receipt","remember","clear","flowers_copy","island_walk","flowers_account"],
	"people":["together","name_everyone"], "person":["own_role","alone","reverse","escort","delegate"],
	"mother":["front","petrovich"], "back":["back","change","ditch"], "boat":["horn","route","seat"],
	"star":["streamers","play_crane","found","hoist"], "sweep":["sweep"], "alert":["rush"], "box":["usual","snacks"],
	"walk":["walk"], "wheel":["my_car","borrow_car"], "chairs":["drivers","stay","picnic"], "quiet":["silent"],
	"pin":["depot","depot_ride","play_print","punch"], "towel":["shawl","linen","linen_take","towel","linen_help"],
	"flag":["lights","banner","music_ad","blame"], "fish":["fish","play_fish"], "soup":["fish_soup"],
	"flower":["flowers","flowers_take","flowers_deliver"], "disc":["music","music_take","play_music"],
	"bus":["garage","garage_search","garage_bus"], "bag":["garage_pick","garage_honest"],
	"seal":["island","island_stamp","island_bank","keep","seal","stamp"], "camera":["surprise"],
}
var _icon := Board.new()
var _v: Control
var _c: Vector2
var _r: float
var _ink: Color
var _line: float


func draw(v: Control, key: String, center: Vector2, radius: float, ink: Color) -> void:
	_v=v
	_c=center
	_r=radius
	_ink=ink
	_line=maxf(2.,radius*.147)
	var kind := key
	for group: String in GROUPS:
		if key in GROUPS[group]:
			kind=group
			break
	match kind:
		"gift":
			_box(-.786,-.273,1.572,1.072)
			_box(-.918,-.448,1.836,.305)
			_edge(.0,-.469,.0,.799)
			for s:float in [-1.,1.]:
				_path([.0,-.473,s*.188,-.892,s*.438,-.936,s*.591,-.675,s*.436,-.456])
		"dessert":
			_box(-.811,.167,1.622,.583)
			_box(-.495,-.297,.99,.458)
			_edge(.0,-.739,.0,-.33)
			_dot(.0,-.884,.11)
		"voice":
			for i in 5:
				var x := (i-2)*.353
				var height: float = [.22,.62,.91,.44,.31][i]
				_edge(x,-height,x,height)
		"call":
			_path([-.94,-.35,-.74,-.68,.74,-.68,.94,-.35,.94,-.01,.51,-.01,.38,-.26,-.38,-.26,-.51,-.01,-.94,-.01,-.94,-.35])
			_path([-.51,.19,-.67,.76,.67,.76,.51,.19])
		"cash":
			_box(-.94,-.58,1.88,1.16)
			_dot(.0,.0,.322,false)
			_dot(-.66,.0,.078)
			_dot(.66,.0,.078)
		"pocket":
			_path([-.81,-.71,.81,-.71,.81,.49,.0,.93,-.81,.49,-.81,-.71])
			_edge(-.81,-.31,.81,-.31)
			_dot(.0,-.02,.115)
		"list","quiet":
			_box(-.684,-.836,1.368,1.672)
			if kind=="list":
				for j in 3:
					_edge(-.359,-.417+j*.406,.34,-.417+j*.406)
			else:
				_edge(-.839,.94,.84,-.936)
		"people":
			for i in 3:
				_person((i-1)*.55,.0 if i==1 else .19,.61 if i==1 else .45)
		"person","mother":
			_person(.0,.0,.98)
			if kind=="mother":
				_path([-.496,-.268,-.34,-.794,.0,-.943,.342,-.794,.499,-.268])
		"boat":
			_path([-.973,.144,.973,.144,.615,.717,-.618,.717,-.973,.144])
			_box(-.613,-.449,1.12,.548)
			_path([-.177,-.442,-.177,-.929,.141,-.929,.141,-.449])
		"star":
			var points := PackedVector2Array()
			for j in 10:
				var rad := radius*(.97 if j%2==0 else .49)
				var a := TAU*j/10.-PI*.5
				points.append(center+Vector2(cos(a),sin(a))*rad)
			v.draw_colored_polygon(points,ink)
		"sweep":
			_edge(.69,-.91,-.13,.17)
			_path([-.052,-.234,-.81,-.011,-.938,.542,-.21,.91,.171,.732,.348,.068,-.052,-.234])
		"alert":
			_path([.117,-.942,-.672,.088,-.064,.088,-.117,.938,.688,-.172,.09,-.172,.117,-.942])
		"box":
			_box(-.832,-.712,1.664,1.424)
			_box(-.231,-.711,.462,.676)
		"walk":
			_dot(.16,-.67,.211)
			_path([-.71,-.069,-.06,-.344,.453,-.052,.799,-.12])
			_path([-.063,-.351,-.201,.091,.187,.363,.427,.877])
			_edge(-.184,.151,-.65,.749)
		"wheel":
			_dot(.0,.0,.839,false)
			_dot(.0,.0,.221)
			for j in 3:
				var a:=j*TAU/3.+PI*.5
				_edge(.0,.0,.811*cos(a),.811*sin(a))
		"chairs":
			_path([-.611,-.773,.315,-.773,.315,.063,-.611,.063,-.611,-.773])
			_edge(-.695,.168,.74,.168)
			_edge(-.469,.168,-.647,.903)
			_edge(.405,.168,.603,.903)
		"pin":
			_box(-.931,-.542,1.862,1.084)
			for j in 3:
				_edge(.36,-.47+j*.36,.36,-.287+j*.36)
			_dot(-.298,.0,.196)
		"towel":
			_box(-.761,-.667,1.522,1.176)
			_edge(-.741,-.273,.741,-.273)
			for j in 5:
				_edge((j-2)*.342,.493,(j-2)*.342,.863)
		"flag":
			_path([-.535,.943,-.535,-.882,.818,-.489,-.535,-.006])
		"fish":
			_path([-.92,.531,-.92,-.531,-.453,-.015,.014,-.516,.616,-.493,.919,-.007,.638,.423,.003,.44,-.453,-.015,-.92,.531])
			_dot(.457,-.136,.096)
		"soup":
			v.draw_arc(center,radius*.797,.0,PI,20,ink,_line,true)
			_edge(-.91,.0,.91,.0)
			for j in 3:
				_edge((j-1)*.372,-.262,(j-1)*.372+.109,-.764)
		"flower":
			for j in 5:
				_dot(.479*cos(j*TAU/5.),.479*sin(j*TAU/5.),.311)
			_dot(.0,.0,.12)
		"disc":
			_dot(.0,.0,.847,false)
			_dot(.0,.0,.284,false)
			v.draw_arc(center,radius*.552,-1.34,-.25,11,ink,_line,true)
		"bus":
			_box(-.773,-.789,1.546,1.356)
			_edge(-.772,-.044,.773,-.044)
			_edge(.0,-.74,.0,-.06)
			for side: float in [-1.,1.]:
				_dot(side*.462,.263,.103)
				_edge(side*.515,.528,side*.515,.863)
		"bag":
			_box(-.834,-.419,1.668,1.163)
			_box(-.325,-.813,.65,.394)
			_edge(-.83,.043,.83,.043)
			_edge(-.377,-.103,-.377,.297)
			_edge(.377,-.103,.377,.297)
		"seal":
			_dot(.0,-.414,.372,false)
			_edge(.0,-.084,.0,.331)
			_box(-.667,.339,1.334,.393)
		"camera":
			_box(-.893,-.53,1.786,1.203)
			_box(-.289,-.788,.578,.258)
			_dot(.0,.093,.327,false)
			_dot(.62,-.26,.063)
		"tab":
			_path([-.879,-.718,-.222,-.628,.0,-.449,.222,-.628,.879,-.718,.879,.622,.272,.622,.0,.765,-.272,.622,-.879,.622,-.879,-.718])
			_edge(.0,-.45,.0,.644)
		"tap","hold":
			v.draw_arc(center+Vector2(-.13,-.433)*radius,radius*.341,PI*.87,2.07*PI,16,ink,_line*.72,true)
			_edge(-.122,-.458,-.122,.348)
			for j in 3:
				_edge(.104+j*.229,-.103+j*.063,.104+j*.229,.311)
			_edge(-.58,.177,-.127,.622)
			_dot(.197,.416,.435)
		"back":
			_path([.129,-.729,-.511,-.16,.129,.449])
			_path([-.465,-.16,.546,-.16,.742,.065,.742,.688])
		"check","retry","left","right","x","pause","play","move","trick","brake","oar","magnet","tray":
			_icon._icon(v,kind,center,radius,ink)
		_:
			_icon._icon(v,"check",center,radius,ink)
	_v=null


func _edge(ax: float, ay: float, bx: float, by: float) -> void:
	_v.draw_line(_c+Vector2(ax,ay)*_r,_c+Vector2(bx,by)*_r,_ink,_line,true)


func _dot(x: float, y: float, r: float, full := true) -> void:
	_v.draw_circle(_c+Vector2(x,y)*_r,r*_r,_ink,full,-1. if full else _line,true)


func _box(x: float, y: float, w: float, h: float) -> void:
	_v.draw_rect(Rect2(_c+Vector2(x,y)*_r,Vector2(w,h)*_r),_ink,false,_line,true)


func _path(points: Array) -> void:
	var poly := PackedVector2Array()
	for i in range(0,points.size(),2):
		poly.append(_c+Vector2(points[i],points[i+1])*_r)
	_v.draw_polyline(poly,_ink,_line,true)


func _person(x: float, y: float, f: float) -> void:
	_dot(x,y-.427*f,.327*f)
	var p := _c+Vector2(x,y+.647*f)*_r
	_v.draw_arc(p,.411*_r*f,PI,TAU,15,_ink,maxf(3.,.373*_r*f),true)
