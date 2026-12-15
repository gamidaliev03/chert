extends Control
## Enamel route plates and a paper ticket. All pictograms use the same
## 32-unit grid and are drawn without an icon font or external atlas.
const FACE:=preload("res://ui/fonts/GolosText.ttf")
const INK:=Color("#102e39")
const BLUE:=Color("#1a4752")
const SEA:=Color("#116b65")
const CREAM:=Color("#fff3cf")
const PAPER:=Color("#ffedb8")
const WHITE:=Color("#fffdf2")
const GOLD:=Color("#ffce5a")
const MINT:=Color("#78e8bf")
const AQUA:=Color("#b2e9d9")
const ROSE:=Color("#ff997f")
const RED:=Color("#ab433c")
const PEACH:=Color("#ffb577")
const GARAGE:=Color(.053,.146,.178,.942)
const GLASS:=Color(.035,.113,.146,.855)
const SHADOW:=Color(.025,.054,.07,.395)
const STAR:=Color("#faab32")
const SAND:=Color("#e3cb93")
const MUTE:=Color("#486b6c")
const TONES:=[PEACH,GOLD,MINT]
var unit:=1.
var W:=1280.
var H:=720.
var compact:=false
var fonts:Array[FontVariation]=[]
var rings:={}
var buttons:={}


func prepare()->void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	for k:float in [500.,681.,836.]:
		var face:=FontVariation.new()
		face.base_font=FACE
		face.variation_opentype={0x77676874:k}
		fonts.append(face)


func layout()->void:
	var sz:=get_viewport_rect().size
	compact=sz.x/maxf(1.,sz.y)<1.28
	unit=minf(sz.x/(780. if compact else 1280.),sz.y/720.)
	unit=maxf(.2,unit)
	W=sz.x/unit
	H=sz.y/unit
	buttons.clear()
	draw_set_transform(Vector2.ZERO,.0,Vector2.ONE*unit)


func plate(r:Rect2,color:Color,radius:=17,rim:=Color.TRANSPARENT,weight:=0)->void:
	if r.size.x<.1 or r.size.y<.1:
		return
	var id:=[color,radius,rim,weight]
	var b:StyleBoxFlat=rings.get(id)
	if not b:
		b=StyleBoxFlat.new()
		b.bg_color=color
		b.border_color=rim
		b.set_border_width_all(weight)
		b.set_corner_radius_all(radius)
		b.anti_aliasing=true
		if rings.size()<128:
			rings[id]=b
	draw_style_box(b,r)


func card(r:Rect2,color:=GARAGE,radius:=19,rim:=Color.TRANSPARENT,weight:=0)->void:
	plate(Rect2(r.position+Vector2(0,5),r.size),SHADOW,radius)
	plate(r,color,radius,rim,weight)


func word(s:String,c:Vector2,px:int,col:=WHITE,bold:=1,limit:=.0,anchor:=1)->void:
	if s.is_empty():
		return
	var face:=fonts[bold]
	var width:=face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if limit>0 and width>limit:
		px=maxi(15,floori(px*limit/width))
		width=face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		if width>limit+1.:
			while s.length()>2 and width>limit:
				s=s.left(s.length()-2)+"…"
				width=face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	c.x-=float(anchor)*width*.5
	c.y+=(face.get_ascent(px)-face.get_descent(px))*.5
	draw_string(face,c.round(),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)


func register(id:String,r:Rect2)->void:
	buttons[id]=Rect2(r.position*unit,r.size*unit)


func _dot(pos:Vector2,radius:float,ink:Color)->void:
	draw_circle(pos,radius,ink,true,-1.,true)


func _ring(pos:Vector2,radius:float,ink:Color,px:float)->void:
	draw_arc(pos,radius,.0,TAU,36,ink,px,true)


func _poly(pos:Vector2,k:float,points:Array,ink:Color,stroke:=.0)->void:
	var list:=PackedVector2Array()
	for i in range(0,points.size(),2):
		list.append(pos+Vector2(points[i],points[i+1])*k)
	if stroke==.0:
		draw_colored_polygon(list,ink)
	else:
		draw_polyline(list,ink,stroke*k,true)


func _rect(pos:Vector2,k:float,coords:Array,ink:Color)->void:
	var r:=Rect2(Vector2(coords[0],coords[1]),Vector2(coords[2],coords[3]))
	draw_rect(Rect2(pos+r.position*k,r.size*k),ink)


func glyph(id:String,pos:Vector2,scale_to:float,color:Color,cut:=INK)->void:
	var k:=scale_to/32.
	var right:=Vector2.RIGHT*k
	var down:=Vector2.DOWN*k
	match id:
		"left","right","back","up","down":
			var dir:=1. if id in ["right","down"] else -1.
			if id=="back":
				_poly(pos,k,[-15,1,-4,-11,-4,-4,5,-4,11,-1,14,5,14,12,9,7,5,5,-4,5,-4,12],color)
			elif id in ["left","right"]:
				_poly(pos,k,[-14*dir,-3,4*dir,-3,-2*dir,-9,2*dir,-13,15*dir,0,2*dir,13,-2*dir,9,4*dir,3,-14*dir,3],color)
			else:
				_poly(pos,k,[0,14*dir,13*dir,-3*dir,5*dir,-3*dir,5*dir,-11*dir,-5*dir,-11*dir,-5*dir,-3*dir,-13*dir,-3*dir],color)
		"pause":
			for xx in [-9,3]:
				_rect(pos,k,[xx,-11,6,22],color)
		"close":
			for sign_side:float in [-1.,1.]:
				_poly(pos,k,[-10,-10*sign_side,10,10*sign_side],color,4.5)
		"play":
			_poly(pos,k,[-8,-12,13,0,-8,12],color)
		"done":
			_poly(pos,k,[-12,1,-4,9,13,-9],color,5.)
		"star":
			var points:=[]
			for i in 10:
				var r:=14.7 if i%2==0 else 6.6
				points.append(r*sin(i*PI/5.))
				points.append(-r*cos(i*PI/5.))
			_poly(pos,k,points,color)
		"tray","pies":
			_poly(pos,k,[-15,5,15,5,11,10,-11,10],color)
			_poly(pos,k,[-13,2,-11,-4,-5,-8,4,-8,10,-5,13,2],color)
			for xx in [-4,2]:
				_poly(pos,k,[xx-1,-8,xx+1,-3],cut,2.1)
			for xx in [-8,1,8]:
				_poly(pos,k,[xx,-11,xx+2,-15],color,1.8)
		"punch","ticket":
			_rect(pos,k,[-14,-10,28,20],color)
			for side:float in [-1.,1.]:
				_dot(pos+right*side*14,3.6*k,cut)
			for yy in [-8,-3,2,7]:
				_dot(pos+right*5+down*yy,k*1.18,cut)
			_poly(pos,k,[-10,0,-6,4,1,-4],cut,2.8)
		"catch","hat":
			_poly(pos,k,[-15,-6,13,-6,10,4,3,10,-5,10,-11,5],color)
			_rect(pos,k,[-13,-5,25,3],cut)
			_poly(pos,k,[8,1,16,2,11,6,7,6],color)
			_dot(pos-down*11,3.4*k,color)
		"song","notes","note":
			_poly(pos,k,[-7,7,-7,-10,11,-14,11,4,8,4,8,-8,-4,-5,-4,7],color)
			_dot(pos-right*8+down*8,4.9*k,color)
			_dot(pos+right*7+down*5,4.9*k,color)
		"photo","print":
			_rect(pos,k,[-14,-8,28,19],color)
			_poly(pos,k,[-8,-8,-5,-12,5,-12,8,-8],color)
			_dot(pos+down,7.6*k,cut)
			_dot(pos+down,4.2*k,color)
			_dot(pos+right*10-down*5,1.4*k,cut)
		"bus","exit":
			_poly(pos,k,[-12,10,-12,-10,-9,-14,9,-14,12,-10,12,10],color)
			_rect(pos,k,[-10,-8,20,10],cut)
			_rect(pos,k,[-1,-8,2,10],color)
			for side:float in [-1.,1.]:
				_dot(pos+right*side*7+down*6,2.2*k,cut)
				_rect(pos,k,[7*side-2,9,4,5],color)
		"coin","money":
			_dot(pos,13.4*k,color)
			word("₽",pos,roundi(20*k),cut,2)
		"wallet","risk":
			_poly(pos,k,[-14,0,-10,-7,10,-7,14,0,13,10,8,13,-8,13,-13,10],color)
			for side:float in [-1.,1.]:
				var center:=pos+right*side*7-down*7
				_dot(center,6.15*k,color)
				_dot(center,3.59*k,cut)
				_dot(center+right-down,1.09*k,color)
			_poly(pos,k,[-8,4,-4,7,4,7,8,4],cut,2.4)
		"fight":
			_poly(pos,k,[-14,-12,-5,-9,5,-10,14,-13,12,-2,14,11,3,9,-5,9,-14,12,-12,0],color)
			_dot(pos,3.3*k,cut)
		"phone":
			_rect(pos,k,[-8,-14,16,28],color)
			_rect(pos,k,[-6,-10,12,16],cut)
			_dot(pos+down*9,1.77*k,cut)
			_poly(pos,k,[10,-6,13,-9,10,-12],color,1.9)
		"clock":
			_ring(pos,12.4*k,color,3.*k)
			_poly(pos,k,[0,-8,0,0,6,4],color,2.8)
		"person":
			_dot(pos-down*6,6.*k,color)
			_poly(pos,k,[-12,12,-11,6,-6,2,6,2,11,6,12,12],color)
		"help":
			_poly(pos,k,[-15,-3,-12,-8,-7,-10,0,-7,7,-10,12,-8,15,-3,13,3,0,14,-13,3],color)
		"warning":
			_poly(pos,k,[0,-15,16,13,-16,13],color)
			_rect(pos,k,[-1.7,-6,3.4,9],cut)
			_dot(pos+down*7,1.92*k,cut)
		"hand":
			_poly(pos,k,[-9,0,-6,2,-6,-12,-3,-14,0,-11,0,-5,5,-4,11,-1,11,6,7,13,-3,13,-12,3],color)
		_:
			_dot(pos,k*12,color)
