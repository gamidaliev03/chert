extends RefCounted

## One owner per finger or physical key. A pause, lost focus or cancelled
## pointer can never complete a costly secondary interaction.
const BINDINGS := {
	KEY_W:"up",KEY_UP:"up",KEY_S:"down",KEY_DOWN:"down",
	KEY_A:"left",KEY_LEFT:"left",KEY_D:"right",KEY_RIGHT:"right",
	KEY_E:"act",KEY_SPACE:"act",KEY_ENTER:"act",KEY_KP_ENTER:"act",
	KEY_SHIFT:"fast",KEY_Q:"alt",KEY_F:"alt",KEY_P:"pause",KEY_ESCAPE:"pause",
	KEY_1:"row0",KEY_2:"row1",KEY_3:"row2",KEY_TAB:"guide"
}
const PAD := {
	JOY_BUTTON_DPAD_UP:"up",JOY_BUTTON_DPAD_DOWN:"down",JOY_BUTTON_DPAD_LEFT:"left",
	JOY_BUTTON_DPAD_RIGHT:"right",JOY_BUTTON_A:"act",JOY_BUTTON_X:"alt",
	JOY_BUTTON_B:"pause",JOY_BUTTON_Y:"guide",JOY_BUTTON_RIGHT_SHOULDER:"fast",
	JOY_BUTTON_START:"pause",JOY_BUTTON_BACK:"pause"
}
const RADIUS := {"stick":81.,"act":59.,"alt":43.,"fast":41.,"pause":26.}
var size := Vector2(1280.,720.)
var ui := 1.
var portrait := false
var method := "keys"
var sources := {}
var analog := Vector2.ZERO
var drag := Vector2.ZERO
var center := Vector2.ZERO
var buttons := {}
var point := Vector2.ZERO
var _finger := ""
var _axis := 0
var primary_rect := Rect2()
var second_rect := Rect2()


func layout(view: Vector2) -> void:
	if view.x<1. or view.y<1.:
		return
	size = view
	portrait = size.aspect()<1.07
	ui = minf(size.x/1280.,size.y/720.)
	if portrait:
		ui = minf(size.x/690.,size.y/974.)
	var gap := 38. if portrait else 22.
	buttons = {
		"act":size-Vector2(101.,gap+82.)*ui,
		"alt":size-Vector2(108.,gap+211.)*ui,
		"fast":size-Vector2(221.,gap+67.)*ui,
		"stick":Vector2(gap+102.,size.y/ui-gap-101.)*ui,
		"pause":Vector2(size.x/ui-48.,46.)*ui
	}
	if _finger.is_empty():
		center = buttons.stick


func reset() -> void:
	sources.clear()
	_finger = ""
	analog = Vector2.ZERO
	drag = Vector2.ZERO
	_axis = 0
	center = buttons.get("stick",Vector2.ZERO)


func held(code: String) -> bool:
	return sources.values().has(code)


func motion() -> Vector2:
	var keys := Vector2(float(held("right"))-float(held("left")),float(held("down"))-float(held("up")))
	var player := analog if analog.length_squared()>drag.length_squared() else drag
	if player.length()>.129:
		keys += player.normalized()*clampf((player.length()-.129)/.769,.0,1.)
	return keys.limit_length()


func option_rect(row: int,total: int) -> Rect2:
	return Rect2(size*.5+Vector2(-182.,row*62.-total*31.+33.)*ui,Vector2(364.,53.)*ui)


func _source(id: String,key: String,value: bool) -> String:
	if not value:
		sources.erase(id)
		if _finger==id:
			_finger = ""
			drag = Vector2.ZERO
			center = buttons.get("stick",Vector2.ZERO)
		return ""
	if key.is_empty() or sources.has(id):
		return ""
	sources[id] = key
	return key


func _area(key: String,at: Vector2) -> bool:
	return buttons.has(key) and at.distance_to(buttons[key])<=(RADIUS[key]+6.)*ui


func _pointer(id: String,at: Vector2,down: bool,menu: int) -> String:
	if not down:
		return _source(id,"",false)
	if menu>0:
		for i in menu:
			if option_rect(i,menu).has_point(at):
				return "row%d"%i
		return ""
	if _area("pause",at):
		return "pause"
	if method=="touch":
		for key: String in ["act","fast","alt"]:
			if _area(key,at):
				return _source(id,key,true)
		if _area("stick",at) and _finger.is_empty():
			_finger = id
			center = buttons.stick
			drag = ((at-center)/(68.*ui)).limit_length()
			return ""
	if primary_rect.has_point(at):
		return _source(id,"act",true)
	if second_rect.has_point(at):
		return _source(id,"alt",true)
	point = at
	return "point"


func drag_start(id: String) -> void:
	if _finger.is_empty() and method=="touch" and point.x<size.x*.478 and point.y>size.y*.449:
		_finger = id
		center = point.clamp(Vector2(55.*ui,size.y*.44),Vector2(size.x*.466,size.y-55.*ui))
		drag = ((point-center)/(68.*ui)).limit_length()


func map(event: InputEvent,menu: int) -> String:
	if event is InputEventKey and not event.echo:
		var code := int(event.physical_keycode if event.physical_keycode else event.keycode)
		if event.pressed and BINDINGS.has(code):
			method = "keys"
		return _source("k"+str(code),BINDINGS.get(code,""),event.pressed)
	if event is InputEventJoypadButton:
		if event.pressed:
			method = "pad"
		return _source("j%d_%d"%[event.device,event.button_index],PAD.get(event.button_index,""),event.pressed)
	if event is InputEventJoypadMotion:
		if event.axis==JOY_AXIS_LEFT_X:
			analog.x = event.axis_value
		elif event.axis==JOY_AXIS_LEFT_Y:
			analog.y = event.axis_value
			if menu>0:
				var next := 0 if absf(analog.y)<.47 else int(signf(analog.y))
				if next!=_axis:
					_axis = next
					if next!=0:
						return "up" if next<0 else "down"
		if analog.length_squared()>.075:
			method = "pad"
	if event is InputEventScreenTouch:
		method = "touch"
		return _pointer("t"+str(event.index),event.position,event.pressed and not event.canceled,menu)
	if event is InputEventScreenDrag and _finger=="t"+str(event.index):
		drag = ((event.position-center)/(68.*ui)).limit_length()
	if event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event.pressed and method!="touch":
			method = "keys"
		if event.button_index==MOUSE_BUTTON_RIGHT:
			return _source("m2","alt",event.pressed)
		if event.button_index==MOUSE_BUTTON_LEFT:
			return _pointer("m1",event.position,event.pressed,menu)
	if event is InputEventMouseMotion and _finger=="m1":
		drag = ((event.position-center)/(68.*ui)).limit_length()
	return ""


func report() -> Dictionary:
	var zones := {}
	for id: String in buttons:
		var p: Vector2 = buttons[id]
		zones[id] = [roundi(p.x),roundi(p.y)]
	var v := motion()
	return {"device":method,"move":[v.x,v.y],"act":held("act"),"alt":held("alt"),
		"fast":held("fast"),"areas":zones,"size":[size.x,size.y]}

