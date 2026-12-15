extends "res://core/neighbors/overlay.gd"

const Field := preload("res://world/neighbors/hill.gd")
const Road := preload("res://sim/market_road.gd")
const Directory := preload("res://world/neighbors/directory.gd")
var field: Field
var _book: Directory
var _visits: Dictionary
var _tabs: Array[Rect2] = []


func link(scene:Field,controls:Keys,book:Directory,visits:Dictionary) -> void:
	name = "Улицы у парома"
	field = scene
	_book = book
	_visits = visits
	_attach(controls)
	choose(int(visits.get("course",0)))


func remember() -> void:
	if not field.road:
		return
	var k := field.road.id
	_visits[k] = {"spot":field.spot,"dir":field.direction}
	_visits.course = k


func choose(course:int) -> void:
	remember()
	var previous: Dictionary = _visits.get(course,{})
	field.set_course(course,_book.hills(course),previous.get("spot",Vector2.INF),previous.get("dir",1.))
	targets.clear()
	keys.reset()
	queue_redraw()


func handle(code:String,event_:InputEvent) -> void:
	match code:
		"act":
			field.travel(field.toward())
		"guide":
			choose((field.road.id+1)%3)
		"row0","row1","row2":
			choose(int(code.right(1)))
		"alt":
			field.flip()
		"point":
			var p := keys.point/ui
			for i in _tabs.size():
				if _tabs[i].has_point(p):
					if i!=field.road.id:
						choose(i)
					return
			var selected := target_at(keys.point)
			if not selected.is_empty():
				field.travel(selected)
			elif event_ is InputEventScreenTouch:
				keys.drag_start("t"+str(event_.index))
			elif keys.method=="touch":
				keys.drag_start("m1")


func menu() -> Array:
	return ["Продолжить","Вернуться на рынок"] if paused else []


func _title() -> String:
	return Road.NAMES[field.road.id]


func _heading() -> void:
	_tabs.clear()
	var narrow := w<916.
	var span := minf(w-119.,646.)
	if not narrow:
		span = minf(w-321.,646.)
	var x := 24. if narrow else .5*(w-span)
	_pill(Rect2(x,19.,span,56.),TEAL,18.)
	var gap := (span-10.)/3.
	for i in 3:
		var rect := Rect2(x+6.+gap*i,25.,gap-2.,44.)
		_tabs.append(rect)
		var here := i==field.road.id
		if here:
			_pill(rect,GOLD,11.)
		var caption: String =  str(i+1)+"   "+Road.NAMES[i] if keys.method=="keys" else str(Road.NAMES[i])
		_text(rect.get_center(),caption,18,NAVY if here else WHITE,true,true,gap-16.)
	var pause_at: Vector2 = keys.buttons.pause/ui
	draw_circle(pause_at,23.,TEAL)
	G.symbol(self,pause_at,11.,"pause",WHITE)
	if not narrow:
		_pill(Rect2(23.,24.,112.,46.),TEAL,15.)
		var now := field.clock+field.minutes()
		G.symbol(self,Vector2(47.,47.),12.,"moon" if Hours.night(now)>.48 else "star",GOLD)
		_text(Vector2(93.,47.),Hours.text(now),18,WHITE,true,true)
	var y := 87.
	var a := Vector2(x+11.,y)
	var b := Vector2(x+span-11.,y)
	var end := field.road.length-Field.STOP
	draw_line(a,b,TEAL,8.,true)
	for entry: Dictionary in field.entries:
		var u := inverse_lerp(Field.START,end,float(entry.meters))
		var p := a.lerp(b,u)+Vector2.UP*signf(entry.offset)*3.1
		draw_line(p-Vector2.UP*1.8,p+Vector2.UP*1.8,WHITE,2.,true)
	var marker := a.lerp(b,inverse_lerp(Field.START,end,field.spot.y))
	draw_circle(marker,8.,NAVY)
	draw_circle(marker,6.,GOLD)


func _doors() -> void:
	var main := field.toward()
	var options := field.ahead()
	if not options.has(main):
		options.append(main)
	for entry: Dictionary in options:
		if entry.is_empty():
			continue
		var here: bool = entry.id==main.id
		var p := field.project(entry)/ui
		if not p.is_finite():
			p = Vector2(w*.5+signf(entry.offset)*field.direction*(w*.5-53.),h*.63)
		var at := p.clamp(Vector2(63.,138.),Vector2(w-63.,h-133.))
		if keys.method=="touch":
			if at.x>w-224.:
				at.y = minf(at.y,h-323.)
			if at.x<223.:
				at.y = minf(at.y,h-259.)
		var r := 27. if here else 22.
		if at.distance_to(p)>24.:
			draw_line(at,at+(p-at).normalized()*(r+17.),GOLD if here else MINT,3.5,true)
		draw_circle(at+Vector2.DOWN*3.,r+2.,G.SHADE)
		draw_circle(at,r+2.,GOLD if here else MINT)
		draw_circle(at,r,GOLD if here else NAVY)
		G.symbol(self,at,r*.65,"door",NAVY if here else MINT)
		var meters := ceili(field.spot.distance_to(field.target(entry)))
		var text_ := "№ %d"%int(str(entry.id).right(3))
		if meters>2:
			text_ += "  •  %d м"%meters
		var width := _string_width(text_,15,true)+21.
		var rect := Rect2(at.x-width*.5,at.y+r+5.,width,28.)
		rect.position.x = clampf(rect.position.x,9.,w-9.-width)
		_pill(rect,TEAL,12.)
		_text(rect.get_center(),text_,15,WHITE,true,true)
		targets.append({"spot":entry,"at":at*ui,"radius":(r+29.)*ui})


func _navigation() -> void:
	keys.primary_rect = Rect2()
	keys.second_rect = Rect2()
	if keys.method=="touch":
		_touch({"icon":"door"},{"icon":"arrow","kind":"flip"})
		return
	var pad := keys.method=="pad"
	var center := w*.5
	var span := minf(586.,w-28.)
	var segment := (span-23.)*.5
	var left := Rect2(center-span*.5,h-76.,segment,51.)
	var right := Rect2(center+11.,h-76.,segment,51.)
	keys.primary_rect = Rect2(left.position*ui,left.size*ui)
	keys.second_rect = Rect2(right.position*ui,right.size*ui)
	var near := field.toward()
	var text_ := "Войти" if field.spot.distance_to(field.target(near))<.434 else "К дому"
	_button(left,"A" if pad else "E",text_+" № "+str(int(str(near.id).right(3))),"door",GOLD)
	_button(right,"X" if pad else "Q","Разворот","arrow",MINT)
	if w>1048.:
		var hint_ := "Стик   •   Y" if pad else "W A S D    •    Shift"
		_pill(Rect2(27.,h-66.,193.,38.),TEAL,11.)
		_text(Vector2(123.,h-47.),hint_,16,WHITE,true,true)


func _draw() -> void:
	if not is_instance_valid(field) or not field.road or size.x<1.:
		return
	draw_set_transform(Vector2.ZERO,.0,Vector2.ONE*ui)
	targets.clear()
	_heading()
	_doors()
	_navigation()
	if paused:
		_pause()

