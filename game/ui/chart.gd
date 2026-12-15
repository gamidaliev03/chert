extends Control

# One gesture vocabulary for the paper atlas and for the larger street plan.
const MAP_INK := Color("#0d3236")
const SAND := Color("#ffedc8")
const FONT := preload("res://ui/fonts/GolosText.ttf")
var factor := 1.0
var base_zoom := 1.0
var offset := Vector2.ZERO
var dragging := false
var drag_start: Vector2
var held := false
var over := ""
var areas := {}
var used: Array[Rect2] = []
var marks: Array[Dictionary] = []
var pointer := Vector2.INF


func prepare() -> void:
	clip_contents = true
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = CURSOR_DRAG
	mouse_exited.connect(_exit_chart)


func _exit_chart() -> void:
	pointer = Vector2.INF
	over = ""
	queue_redraw()


func frame(extent: Vector2, start := Vector2(.5,.5)) -> Rect2:
	var center := size*.5 - start*extent*base_zoom
	center = size*.5 + (center - size*.5)*factor + offset
	return Rect2(center,extent*factor*base_zoom)


func _step_zoom(point: Vector2, ratio: float) -> void:
	var old := factor
	factor = clampf(old*ratio,1.0/base_zoom,7.0)
	var move := point - size*.5
	offset = move+(offset-move)*(factor/old)
	_bound()


func _bound() -> void:
	var limit := size*(.73*base_zoom*factor)
	offset = offset.clamp(-limit,limit)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		pointer = event.position
		if held:
			if dragging or pointer.distance_to(drag_start)>4:
				dragging = true
				offset += event.relative
				_bound()
		_refresh_hover()
		return
	if not event is InputEventMouseButton:
		return
	pointer=event.position
	if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		_step_zoom(pointer,1.27 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.27)
		accept_event()
	elif event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		if event.pressed:
			drag_start=pointer
			held=true
		else:
			var click := held and not dragging
			held=false
			dragging=false
			if click:
				var id := hit(pointer)
				match id:
					"+":
						_step_zoom(size*.5,1.45)
					"-":
						_step_zoom(size*.5,1.0/1.45)
					"=":
						factor=1.0
						offset=Vector2.ZERO
						queue_redraw()
					_:
						if not id.is_empty():
							_activate(id)
			_refresh_hover()


func _activate(_id:String) -> void:
	pass


func _refresh_hover() -> void:
	var id := hit(pointer) if not dragging else ""
	mouse_default_cursor_shape = CURSOR_MOVE if dragging else (CURSOR_DRAG if id.is_empty() else CURSOR_POINTING_HAND)
	if over!=id:
		over=id
		queue_redraw()


func hit(point: Vector2) -> String:
	for id:String in areas:
		if areas[id].has_point(point):
			return id
	var dist := 15.0
	var nearest := ""
	for marker in marks:
		var d: float = point.distance_to(marker.pos)
		if d<dist:
			nearest=marker.id
			dist=d
	return nearest


func begin_labels() -> void:
	used.clear()
	marks.clear()
	areas.clear()
	used.append(Rect2(size.x-67,0,67,75))
	used.append(Rect2(0,size.y-55,138,55))
	used.append(Rect2(size.x-159,size.y-62,159,62))


func add_point(id: String,title: String,at: Vector2,weight: int) -> void:
	if Rect2(Vector2.ZERO,size).grow(2).has_point(at):
		marks.append({"id":id,"title":title,"pos":at,"weight":weight+(50 if over==id else 0)})
		used.append(Rect2(at-Vector2(6,6),Vector2(12,12)))


func captions(light:bool) -> void:
	var inner := Rect2(Vector2.ONE*5,size-Vector2.ONE*10)
	marks.sort_custom(func(a,b):return a.weight>b.weight)
	for row:Dictionary in marks:
		var hot:bool = over==row.id
		var px := 16 if row.weight>=3 else 14
		var extent := FONT.get_string_size(row.title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).ceil()+Vector2(10,4)
		var side := -1.0 if row.pos.x<size.x*.5 else 1.0
		var best := Rect2()
		var stem := Vector2.ZERO
		for dy: float in [0,-1,1,-2,2,-3,3]:
			for bias: float in [side,-side]:
				var start: Vector2 = row.pos + Vector2(12*bias,dy*(extent.y+1))
				var rect := Rect2(start-Vector2(extent.x if bias<0 else 0.0,extent.y*.5),extent)
				if not inner.encloses(rect):
					continue
				var taken := false
				for blocker:Rect2 in used:
					if rect.grow(1.5).intersects(blocker):
						taken=true
						break
				if not taken:
					best=rect
					stem=start
					break
			if best.has_area():
				break
		if best.has_area():
			areas[row.id]=best
			used.append(best)
			var bold:bool = hot or row.weight>=4
			var foreground := SAND if light or bold else MAP_INK
			var background := MAP_INK if bold else (Color("#0e262fba") if light else Color("#ffefd2cc"))
			if hot:
				background=Color("#a84621")
			if stem.distance_to(row.pos)>19:
				draw_line(row.pos,stem,Color(MAP_INK,.66) if not light else SAND,1.3,true)
			draw_rect(best,background)
			draw_string(FONT,best.position+Vector2(5,2+FONT.get_ascent(px)),row.title,HORIZONTAL_ALIGNMENT_LEFT,-1,px,foreground)
	# On compact screens the user can still read the label at the cursor.
	if not over.is_empty() and not areas.has(over):
		for row in marks:
			if row.id!=over:
				continue
			var extent := FONT.get_string_size(row.title,HORIZONTAL_ALIGNMENT_LEFT,-1,16)+Vector2(16,7)
			var at := Vector2(row.pos.x,row.pos.y-42).clamp(Vector2.ONE*3,size-extent-Vector2.ONE*3)
			draw_rect(Rect2(at,extent),MAP_INK)
			draw_string(FONT,at+Vector2(8,20),row.title,HORIZONTAL_ALIGNMENT_LEFT,-1,16,SAND)


func controls() -> void:
	for i in 3:
		var rect := Rect2(size-Vector2(139-i*42,50),Vector2(38,38))
		var id := ["-","=","+"][i] as String
		areas[id]=rect
		draw_rect(rect,Color("#bb572a") if over==id else MAP_INK)
		draw_string(FONT,rect.position+Vector2(0,26),["−","1:1","+"][i],HORIZONTAL_ALIGNMENT_CENTER,38,17 if i==1 else 23,SAND)

