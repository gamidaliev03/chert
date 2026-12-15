extends "res://core/zone/paper.gd"
## Shared control rail for mouse, both thumbs and controller. Drawing is in
## logical points, hit testing in viewport coordinates, including portrait.
const Controls:=preload("controls.gd")
const Turn:=preload("turn.gd")
const CHALK:=Color("#fbf7ec")
const WARM:=Color("#ffce58")
const SOFT:=Color("#b8cddd")
const ROSE:=Color("#ff6687")
const AQUA:=Color("#69efda")
const CYAN:=Color("#59dbf5")
const DEEP:=Color("#10172b")
const MAT:=Color(.055,.083,.159,.954)
const PLATE:=Color(.104,.139,.234,.963)
const EDGE:=Color("#42516f")
const PALE:=Color("#263551")
const TEA:=Color("#983153")
const BAD:=Color("#ee644c")
const GLOW:=Color("#7df8db")
const SHADE:=Color(.017,.026,.053,.581)
const TRACKS:=[AQUA,WARM,ROSE,Color("#a9adff")]
const ICONS:={"show":"beat","food":"tray","casino":"table","billiards":"table",
	"company":"home","vinyl":"record","cinema":"movie","bar":"tray"}
const SHORT:={"accept":"E","secondary":"X","third":"F","previous":"Q","next":"Tab","pause":"Esc","confetti":"G","bar":"H","alternate":"Z"}
const JOY:={"accept":"A","secondary":"X","third":"B","previous":"LB","next":"RB","pause":"Start","confetti":"Y","bar":"RS","alternate":"LS"}
var inputs:Controls
var turn:Turn
var buttons:Dictionary={}
var paused:=false
var selection:=0
var fingers:=false
var narrow:=false
var vertical:=false
var clock:=.0
var zoom:=1.
var w:=1280.
var h:=720.
var m:=18.
var button_h:=66.
var dock_y:=636.
var hint_y:=590.
var head_y:=93.
var accent:=AQUA
var _old_phase:=""
var _scale_width:=1.


func build(device:Controls) -> void:
	name="Nightlife"
	prepare()
	inputs=device


func enter(next:Turn) -> void:
	turn=next
	paused=false
	buttons.clear()
	accent={"show":ROSE,"company":AQUA,"casino":WARM,"bar":WARM,"food":WARM,
		"cinema":CYAN,"vinyl":AQUA,"billiards":AQUA}.get(Turn.Listings.zone(next.id),AQUA)
	_old_phase=""
	clock=.0


func menu() -> Array:
	if turn and turn.phase!="play" and not turn.book.disturbance.started and turn.book.rooms.size()>1:
		return ["resume","next","exit"]
	return ["resume","exit"]


func present(dt:float,on_pause:bool,cursor:int) -> void:
	if not turn:
		return
	var state:=turn.phase+str(on_pause)
	if state!=_old_phase:
		buttons.clear()
		_old_phase=state
	paused=on_pause
	selection=cursor
	fingers=inputs.touch and not inputs.pad
	clock+=dt
	queue_redraw()


func hit(p:Vector2) -> String:
	var ids:=buttons.keys()
	for j in range(ids.size()-1,-1,-1):
		if buttons[ids[j]].has_point(p):
			return ids[j]
	return ""


func power_at(p:Vector2) -> float:
	if "power" not in buttons:
		return .6
	var rect:Rect2=buttons.power
	var pixels:=rect.size.x-36.*zoom
	return clampf((p.x-rect.position.x-18.*zoom)/maxf(1.,pixels),.094,1.)


func _geometry() -> void:
	var viewport:=get_viewport().get_visible_rect().size
	vertical=viewport.y>viewport.x*1.126
	zoom=viewport.x/704. if vertical else clampf(minf(viewport.x/1035.,viewport.y/720.),.51,1.663)
	w=viewport.x/zoom
	h=viewport.y/zoom
	narrow=w<973.
	m=16. if fingers or narrow else 21.
	button_h=80. if fingers else 64.
	if vertical:
		button_h=79.
	dock_y=h-m-button_h
	hint_y=dock_y-34.
	head_y=m+(71. if not narrow else 66.)
	draw_set_transform(Vector2.ZERO,.0,Vector2.ONE*zoom)
	buttons.clear()


func _box_for(id:String,rect:Rect2) -> void:
	buttons[id]=Rect2(rect.position*zoom,rect.size*zoom)


func _width(text:String,px:int,weight:=1) -> float:
	return _fonts[weight].get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x


func _hint(id:String) -> String:
	if fingers:
		return ""
	return str((JOY if inputs.pad else SHORT).get(id,""))


func _keycap(text:String,p:Vector2,bright:bool) -> float:
	if text=="":
		return .0
	var width:=maxf(28.,_width(text,15)+12.)
	var tint:=Color(DEEP,.159) if bright else Color(CHALK,.116)
	box(Rect2(p.x,p.y-14.,width,28.),tint,7,Color(DEEP,.184) if bright else Color(CHALK,.147),1)
	type(text,p+Vector2(width*.5,.0),15,DEEP if bright else CHALK,2,1)
	return width+10.


func _star(p:Vector2,r:float,tint:Color,tips:=5,phase:=-PI*.5) -> void:
	var verts:=PackedVector2Array()
	for j in tips*2:
		var a:=phase+PI*j/tips
		verts.append(p+Vector2(cos(a),sin(a))*r*(1. if j%2==0 else .465))
	draw_colored_polygon(verts,tint)


func _symbol(id:String,p:Vector2,c:Color,r:float) -> void:
	match id:
		"confetti":_star(p,r,c)
		"record":
			ring(p,r,c,2.6)
			ring(p,r*.561,c,2.1)
			draw_circle(p,r*.18,c,true,-1.,true)
		"movie":
			for s:float in [-1.,1.]:
				ring(p+Vector2(s*r*.537,-r*.38),r*.469,c,2.)
			box(Rect2(p.x-.922*r,p.y+.15*r,r*1.89,r*.792),c,3)
		"exit":
			var x:=Vector2.RIGHT*r
			var y:=Vector2.DOWN*r
			draw_polyline(PackedVector2Array([p-x*.051-y*.81,p-x*.734-y*.81,p-x*.734+y*.81,p-x*.051+y*.81]),c,2.5,true)
			draw_line(p-x*.288,p+x*.891,c,2.52,true)
			draw_polyline(PackedVector2Array([p+x*.417-y*.428,p+x*.889,p+x*.417+y*.428]),c,2.58,true)
		"resume":
			draw_colored_polygon(PackedVector2Array([p+Vector2(-r*.643,-r*.78),p+Vector2(r*.771,.0),p+Vector2(-r*.643,r*.783)]),c)
		_:
			icon(id,p,c,r)


func _arrow(id:String,p:Vector2,r:float,tint:Color) -> void:
	var d:=Vector2.RIGHT if id=="right" else Vector2.LEFT if id=="left" else Vector2.UP if id=="up" else Vector2.DOWN
	var t:=d.orthogonal()
	var points:=PackedVector2Array()
	for v in [Vector2(1.,.0),Vector2(.01,-.866),Vector2(.01,-.326),Vector2(-.914,-.326),
			Vector2(-.914,.326),Vector2(.01,.326),Vector2(.01,.866)]:
		points.append(p+r*(d*v.x+t*v.y))
	draw_colored_polygon(points,tint)


func _plate(rect:Rect2,color:Color,edge:Color=EDGE,r:=18) -> void:
	box(Rect2(rect.position+Vector2(.0,4.),rect.size),SHADE,r)
	box(rect,color,r,edge,2)


func _button(id:String,rect:Rect2,label:String,primary:=false,hue:Color=Color.TRANSPARENT,focused:=false) -> void:
	_box_for(id,rect)
	var hot:=focused or rect.has_point(inputs.pointer/zoom)
	var down:=inputs.held.has(id)
	var area:=rect
	if down:
		area.position.y+=3.
	var key:=_hint(id)
	var danger:=id=="confetti" or id=="third" and label=="Сбить!"
	var bright:=primary or hue.a>.0
	var fill:Color=(hue if hue.a>.0 else WARM) if bright else TEA if danger else PLATE
	if hot:
		fill=fill.lightened(.091)
	if down:
		fill=fill.darkened(.148)
	var edge:=CHALK if hot else fill.lightened(.217) if bright or danger else EDGE
	var color:=DEEP if bright else CHALK
	_plate(area,fill,edge,mini(18,roundi(area.size.y*.332)))
	var center:=area.get_center()
	var lone_arrow:=id in Controls.ARROWS and label==""
	if lone_arrow:
		if hue.a>.0:
			_arrow(id,center,minf(24.,area.size.y*.318),color)
		else:
			icon(id,center,color,minf(20.,area.size.y*.311))
		return
	if label=="":
		_symbol(id,center,color,area.size.y*.306)
		return
	var available:=area.size.x-24.
	var x:=area.position.x+12.
	var has_symbol:=id in ["confetti","next","previous","resume","exit"] or id in Controls.ARROWS
	if has_symbol and id!="next":
		var radius:=minf(18.,area.size.y*.293)
		var what:="left" if id=="previous" else id
		_symbol(what,Vector2(x+radius,center.y),WARM if id=="confetti" else color,radius)
		x+=radius*2.+8.
		available-=radius*2.+8.
	if key!="" and area.size.x>110.:
		var used:=_keycap(key,Vector2(x,center.y),bright)
		available-=used
		x+=used
	if id=="next":
		icon("right",Vector2(area.end.x-19.,center.y),color,12.)
		available-=24.
	var font_size:=24 if fingers else 21
	if rect.size.y<55.:
		font_size=18
	type(label,Vector2(x+available*.5,center.y-.4),font_size,color,2 if bright else 1,1,available)


func _rail(items:Array,start:float,end:float,y:float,height:float,gap:=10.) -> void:
	if items.is_empty():
		return
	var widths:=[]
	var full:=(items.size()-1)*gap
	for a:Array in items:
		var label:=str(a[1])
		var desired:=height*1.157
		if label!="":
			var have_key:=_hint(a[0])!=""
			var icon_space:=43. if a[0] in Controls.ARROWS else .0
			var wanted:=_width(label,24 if fingers else 21,2)+icon_space+42.+(39. if have_key else .0)
			desired=clampf(wanted,157. if a[2] else 122.,297.)
		widths.append(desired)
		full+=desired
	var available:=end-start
	var ratio:=minf(1.,(available-gap*(items.size()-1))/(full-gap*(items.size()-1)))
	var x:=start+maxf(.0,(available-full)*.5)
	for i in items.size():
		var a:Array=items[i]
		var width:=float(widths[i])*ratio
		var rect:=Rect2(x,y,width,height)
		_button(a[0],rect,a[1],a[2])
		x+=width+gap


func _pill(note:String,at:Vector2,limit:float,ink:Color=CHALK,color:Color=MAT,px:=20) -> void:
	if note=="" or limit<36.:
		return
	var width:=minf(limit,34.+_width(note,px,1))
	var height:=px+20.
	var rect:=Rect2(at-Vector2(width,height)*.5,Vector2(width,height))
	box(rect,color,int(height*.46))
	type(note,at,px,ink,1,1,width-26.)


func _strip(rect:Rect2,amount:float,color:Color=GLOW) -> void:
	if rect.size.x<2.:
		return
	box(rect,Color(CHALK,.157),5)
	if amount>.001:
		box(Rect2(rect.position,Vector2(rect.size.x*clampf(amount,.0,1.),rect.size.y)),color,5)

