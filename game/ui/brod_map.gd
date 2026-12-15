extends "res://ui/chart.gd"

const ROAD := Color("#fff4d8")
const FILL := Color("#c5d6ae")
const EDGE := Color("#738f73")
const RAIL := Color("#665d55")
const WATER := Color("#4ba3a7")
const MARK := Color("#cc4824")
const NIGHT := Color("#823765")
const TRANSIT := Color("#23718a")
const RETAIL := Color("#a15a35")
const BLOOM := Color("#fbd562")

var bounds: Rect2
var strokes: Array
var places: Array
var player: Vector2
var destination: String
var select: Callable
var yaw := 0.0
var goal := Vector3.INF
var start_at := Vector2(.5,.5)


func _init(section: Rect2, lines: Array, markers: Array, here: Vector2, target: String, callback: Callable) -> void:
	bounds = section
	strokes = lines
	places = markers
	player = here
	destination = target
	select = callback
	prepare()
	custom_minimum_size = Vector2(450,330)
	if bounds.size.x<1500:
		base_zoom=1.94
		var off := Vector2(12,115)
		if here.is_finite() and here.distance_to(off)>156.0:
			off=here
		start_at=(off-bounds.position)/bounds.size


func _activate(id:String) -> void:
	select.call(id)


func _draw() -> void:
	var section := _frame()
	var k := section.size.x/bounds.size.x
	var card := Rect2(Vector2.ZERO,size)
	draw_rect(card,FILL)
	# The grid stays anchored to world metres when zooming.
	var lines := 50 if k>1.25 else (100 if k>.5 else 250)
	var every := float(lines)*k
	var zero := _screen(Vector2.ZERO,section)
	var gx := fposmod(zero.x,every)
	while gx<size.x:
		draw_line(Vector2(gx,0),Vector2(gx,size.y),Color(EDGE,.32),.8)
		gx+=every
	var gy := fposmod(zero.y,every)
	while gy<size.y:
		draw_line(Vector2(0,gy),Vector2(size.x,gy),Color(EDGE,.32),.8)
		gy+=every
	var roads := []
	for line:Dictionary in strokes:
		var a := _screen(line.start,section)
		var b := _screen(line.end,section)
		if not (Rect2(a,b-a).abs().grow(24).intersects(card)):
			continue
		var width := maxf(2,float(line.get("width",0.0))*k)
		match str(line.kind):
			"building":
				var stamp := Rect2(a,b-a).abs()
				draw_rect(Rect2(stamp.position+Vector2(1.5,2.5),stamp.size),Color("#9f8966"))
				draw_rect(stamp,Color("#efd2a5"))
				if stamp.size.x>7:
					draw_rect(stamp,Color("#ab8666"),false,1.0)
			"water":
				draw_line(a,b,WATER,maxf(6,width),true)
				draw_line(a,b,Color("#89d4c9"),1.1,true)
			"rail":
				draw_dashed_line(a,b,RAIL,2,4,true)
			_:
				draw_line(a,b,EDGE,width+2,true)
				roads.append([a,b,width])
	for row:Array in roads:
		draw_line(row[0],row[1],ROAD,row[2],true)
		if row[2]>=6.0:
			draw_circle(row[0],float(row[2])*.5,ROAD,true,-1,true)
	var my := _screen(player,section)
	begin_labels()
	used.append(Rect2(my-Vector2.ONE*12,Vector2.ONE*24))
	var next := _screen(Vector2(goal.x,goal.z),section)
	if goal.is_finite() and bounds.has_point(Vector2(goal.x,goal.z)) and player.is_finite() and my.distance_to(next)>15:
		draw_dashed_line(my,next,MARK,2.5,6,true)
		draw_circle(next,12,BLOOM,true,-1,true)
		draw_arc(next,12,0,TAU,32,MARK,2.0,true)
	for point:Dictionary in places:
		var at := _screen(point.at,section)
		var tracked:bool = destination==point.id or (goal.is_finite() and next.distance_to(at)<4)
		var kind := MAP_INK
		match str(point.id):
			"office","home","hospital":kind=MARK
			"brod_pier","taxi_stand","brod_rail_station","brod_station","bridge_south","bridge_north":kind=TRANSIT
			"food_court","brod_market","store","fairground","pawnshop":kind=RETAIL
			"brod_night","do_poluchki":kind=NIGHT
		var hot:bool = over==point.id
		var r := 8.0 if tracked or hot else (5.3 if int(point.weight)>1 else 4.2)
		draw_circle(at,r+2.1,Color("#fff5d8"),true,-1,true)
		draw_circle(at,r,kind,true,-1,true)
		draw_circle(at,r*.45,BLOOM if tracked else Color.WHITE,true,-1,true)
		if hot:
			draw_arc(at,r+3,0,TAU,32,MARK,2,true)
		add_point(point.id,point.label,at,5 if tracked else (3 if kind==MARK else int(point.weight)))
	if player.is_finite():
		var dir := Vector2(-sin(yaw),-cos(yaw))
		var side := dir.orthogonal()*7.5
		draw_circle(my,13,Color("#136560"),true,-1,true)
		draw_arc(my,13,0,TAU,32,SAND,2.0,true)
		draw_colored_polygon(PackedVector2Array([my+dir*10,my-dir*6+side,my-dir*3.4,my-dir*6-side]),Color("#8afbe1"))
	captions(false)
	var arrow := Vector2(size.x-32.0,34.0)
	draw_circle(arrow,22,SAND,true,-1,true)
	draw_string(FONT,arrow-Vector2(5,2),"С",HORIZONTAL_ALIGNMENT_LEFT,-1,15,MAP_INK)
	draw_colored_polygon(PackedVector2Array([arrow+Vector2(0,1),arrow+Vector2(-6,13),arrow+Vector2(6,13)]),MARK)
	var scale_m := 10
	for distance:int in [500,200,100,50,20]:
		if distance*k<96:
			scale_m=distance
			break
	var ruler := Vector2(21,size.y-21)
	draw_rect(Rect2(ruler-Vector2(8,25),Vector2(113,34)),Color("#fff1d5e3"))
	draw_line(ruler,ruler+Vector2(scale_m*k,0),MAP_INK,3)
	draw_string(FONT,ruler-Vector2(0,6),"%d м"%scale_m,HORIZONTAL_ALIGNMENT_LEFT,-1,14,MAP_INK)
	controls()


func _frame() -> Rect2:
	var available := size-Vector2(26,26)
	var k := minf(available.x/bounds.size.x,available.y/bounds.size.y)
	return frame(bounds.size*k,start_at)


func _screen(at: Vector2, section: Rect2) -> Vector2:
	return section.position+(at-bounds.position)/bounds.size*section.size
