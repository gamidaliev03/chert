extends RefCounted

const INK := Color("#10242f")
const GOLD := Color("#ffbf4a")
const MINT := Color("#72e9d5")
const RED := Color("#ff6a50")
const WHITE := Color("#fff5dc")
const SKIN := Color("#efae78")


# Paths use a 32-unit design square. They remain legible when the HUD is
# expanded on a touch display and use the same silhouette during a warning.
static func _shape(c: CanvasItem, a: Vector2, s: float, points: Array, hue: Color) -> void:
	var out := PackedVector2Array()
	for i in range(0,points.size(),2):
		out.append(a+Vector2(points[i],points[i+1])*s)
	c.draw_colored_polygon(out,hue)


static func _bar(c: CanvasItem, p: Vector2, s: float, x: float, y: float, width: float, height: float, hue: Color) -> void:
	c.draw_rect(Rect2(p+Vector2(x,y)*s,Vector2(width,height)*s),hue)


static func _line(c: CanvasItem, p: Vector2, s: float, a: Vector2, b: Vector2, v: float, hue: Color) -> void:
	c.draw_line(p+a*s,p+b*s,hue,v*s,true)


static func glyph(c: CanvasItem, key: String, center: Vector2, radius: float, fill: Color, mark := INK) -> void:
	var s := radius/16.
	var a := center-Vector2.ONE*radius
	match key:
		"pause":
			for x: int in [7,19]:
				_bar(c,a,s,x,6,6,20,fill)
		"attack":
			for x: int in [3,10,17,24]:
				var y := 5. if x==3 or x==24 else 3.
				c.draw_circle(a+Vector2(x+2.5,y+2)*s,s*3.15,fill,true,-1.,true)
				_bar(c,a,s,x,y+2,5.5,8,fill)
			_shape(c,a,s,[2,14,30,14,27,23,25,25,8,25,3,21],fill)
			_shape(c,a,s,[3,14,14,13,17,16,13,18,6,18,6,20,2,20],mark)
			_shape(c,a,s,[2,14,11,14,13,16,10,17,4,17,4,21,1,17],fill)
			_bar(c,a,s,8,27,17,4,fill)
		"guard":
			_shape(c,a,s,[16,0,29,5,28,18,24,25,16,32,8,25,4,18,3,5],fill)
			_shape(c,a,s,[16,4,25,8,24,18,21,23,16,27],mark)
		"dash":
			for x: int in [0,14]:
				_shape(c,a+Vector2(x,0)*s,s,[2,4,10,4,18,16,9,28,1,28,10,16],fill)
		"case":
			_bar(c,a,s,10,3,12,6,fill)
			_bar(c,a,s,13,6,6,3,mark)
			_shape(c,a,s,[3,9,29,9,31,11,31,26,29,28,3,28,1,26,1,11],fill)
			_bar(c,a,s,2,16,28,2,mark)
			_bar(c,a,s,12,15,8,5,mark)
		"paper","stamp":
			_shape(c,a,s,[5,1,27,1,27,31,23,28,19,31,15,28,11,31,5,28],fill)
			if key=="paper":
				for y: int in [7,12,17,22]:
					_bar(c,a,s,9,y,10 if y==22 else 14,2,mark)
			else:
				_shape(c,a,s,[8,15,12,11,15,15,22,7,25,11,15,22],mark)
		"warn":
			_shape(c,a,s,[15,1,18,1,32,28,31,30,1,30,0,28],fill)
			_bar(c,a,s,14,10,4,10,mark)
			_bar(c,a,s,14,22,4,4,mark)
		"star":
			var points := PackedVector2Array()
			for i in range(10):
				var arm := radius*(.46 if i%2 else 1.)
				points.append(center+Vector2.UP.rotated(i*TAU/10.)*arm)
			c.draw_colored_polygon(points,fill)
		"play":
			_shape(c,a,s,[8,3,29,16,8,29],fill)
		"arrow":
			_shape(c,a,s,[0,13,20,13,12,5,20,5,32,16,20,27,12,27,20,19,0,19],fill)


static func head(c: CanvasItem, center: Vector2, r: float, boss: bool) -> void:
	var s := r/16.
	var a := center-Vector2.ONE*r
	c.draw_circle(center,r,GOLD if not boss else Color("#c84853"),true,-1.,true)
	c.draw_circle(center+Vector2.DOWN*s*1.6,s*(12.4 if boss else 10.8),SKIN,true,-1.,true)
	_shape(c,a,s,[4,10,7,5,14,6,11,10,10,16,7,16,7,19,5,18],INK)
	for x: int in [13,22]:
		c.draw_circle(a+Vector2(x,16)*s,s*1.4,INK,true,-1.,true)
	if boss:
		for x: int in [7,18]:
			_bar(c,a,s,x,12,11,8,INK)
			_bar(c,a,s,x+1,13,9,6,GOLD)
			_bar(c,a,s,x+2,14,7,4,Color("#724351"))
			_line(c,a,s,Vector2(x+6,14),Vector2(x+3,17),1.25,WHITE)
		_shape(c,a,s,[9,24,12,21,16,20,18,21,21,20,24,21,27,24,22,25,18,23,14,25],INK)
		_shape(c,a,s,[5,7,16,6,26,7,30,10,29,11,11,10,4,10],Color("#1b735e"))
		_bar(c,a,s,6,6,19,2,MINT)
	else:
		_shape(c,a,s,[3,11,4,7,8,3,15,1,22,3,25,8,31,9,31,11,21,11,13,10,7,12],INK)
		_line(c,a,s,Vector2(12,8),Vector2(26,9),1.6,WHITE)
		_shape(c,a,s,[11,22,17,23,24,21,22,25,17,26],INK)
		_bar(c,a,s,14,22,7,1.4,WHITE)
		_shape(c,a,s,[5,25,10,24,16,29,23,26,28,26,23,30,14,32,9,30],RED)
