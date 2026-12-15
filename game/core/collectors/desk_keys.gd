extends RefCounted

# Keep each press bound to the input device that started it. Releasing one
# finger must not cancel a keyboard hold or another finger on the same button.
const BINDINGS := {
	KEY_W:"up",KEY_UP:"up",KEY_A:"left",KEY_LEFT:"left",
	KEY_S:"down",KEY_DOWN:"down",KEY_D:"right",KEY_RIGHT:"right",
	KEY_SPACE:"attack",KEY_X:"attack",KEY_SHIFT:"dash",KEY_C:"guard",
	KEY_E:"act",KEY_ENTER:"act",KEY_KP_ENTER:"act",KEY_ESCAPE:"pause",
	KEY_P:"pause",KEY_1:"row0",KEY_2:"row1",KEY_3:"row2"
}
const PAD := {
	JOY_BUTTON_DPAD_UP:"up",JOY_BUTTON_DPAD_DOWN:"down",
	JOY_BUTTON_DPAD_LEFT:"left",JOY_BUTTON_DPAD_RIGHT:"right",
	JOY_BUTTON_X:"attack",JOY_BUTTON_A:"act",JOY_BUTTON_B:"dash",
	JOY_BUTTON_LEFT_SHOULDER:"guard",JOY_BUTTON_RIGHT_SHOULDER:"dash",
	JOY_BUTTON_START:"pause",JOY_BUTTON_BACK:"back"
}
const RADIUS := {"attack":62.,"dash":46.,"guard":46.,"stick":83.,"pause":27.}
var size := Vector2(1280.,720.)
var ui := 1.
var portrait := false
var method := "keys"
var sources := {}
var analog := Vector2.ZERO
var drag := Vector2.ZERO
var center := Vector2.ZERO
var buttons := {}
var _finger := ""
var _menu_axis := 0


func reset() -> void:
	sources.clear()
	analog = Vector2.ZERO
	drag = Vector2.ZERO
	_finger = ""
	_menu_axis = 0


func layout(view: Vector2) -> void:
	if view.x<1. or view.y<1.:
		return
	size = view
	portrait = size.aspect()<1.05
	ui = minf(size.x/1280.,size.y/720.)
	if portrait:
		ui = minf(size.x/690.,size.y/960.)
	var gap := lerpf(26.,42.,clampf(1.1-size.aspect(),.0,1.))
	buttons = {
		"attack":size-Vector2(97.,gap+81.)*ui,
		"dash":size-Vector2(218.,gap+58.)*ui,
		"guard":size-Vector2(116.,gap+202.)*ui,
		"stick":Vector2((gap+99.)*ui,size.y-(gap+103.)*ui),
		"pause":Vector2(size.x-50.*ui,45.*ui)
	}
	if _finger.is_empty() or not Rect2(Vector2.ZERO,size).has_point(center):
		center = buttons.stick
		drag = Vector2.ZERO


func option_rect(row: int, total: int) -> Rect2:
	var top := size*.5+Vector2(-192.,-float(total)*29.+44.)*ui
	return Rect2(top+Vector2(0.,row*58.)*ui,Vector2(384.,51.)*ui)


func held(action: String) -> bool:
	return sources.values().has(action)


func motion() -> Vector2:
	var direction := Vector2(float(held("right"))-float(held("left")),float(held("down"))-float(held("up")))
	var stick := analog if drag.length_squared()<analog.length_squared() else drag
	if stick.length()>.15:
		direction += stick.normalized()*clampf((stick.length()-.15)/.78,.0,1.)
	return direction.limit_length(1.)


func _down(key: String, code: String, pressed: bool) -> String:
	if not pressed:
		sources.erase(key)
		if key==_finger:
			_finger = ""
			center = buttons.stick
			drag = Vector2.ZERO
		return ""
	if code.is_empty():
		return ""
	sources[key] = code
	return code


func _inside(which: String, point: Vector2) -> bool:
	return point.distance_to(buttons[which])<=(float(RADIUS[which])+8.)*ui


func _pointer(id: String, point: Vector2, pressed: bool, menu_rows: int, film: bool) -> String:
	if not pressed:
		return _down(id,"",false)
	if menu_rows>0:
		for row in menu_rows:
			if option_rect(row,menu_rows).has_point(point):
				return "row"+str(row)
		return ""
	if _inside("pause",point):
		return "pause"
	if not film and method=="touch":
		for name in ["attack","dash","guard"]:
			if _inside(name,point):
				return _down(id,name,true)
		if point.x<size.x*.47 and point.y>size.y*.44:
			if _finger=="":
				_finger = id
				center = point.clamp(Vector2(59.*ui,size.y*.44),Vector2(size.x*.47,size.y-61.*ui))
				drag = (point-center).limit_length(65.*ui)/(65.*ui)
			return ""
		return ""
	return _down(id,"attack",true)


func map(event: InputEvent, menu_rows: int, film: bool) -> String:
	var menu := menu_rows>0
	if event is InputEventKey and not event.echo:
		var code := int(event.physical_keycode if event.physical_keycode else event.keycode)
		if event.pressed and BINDINGS.has(code):
			method = "keys"
		return _down("k"+str(code),BINDINGS.get(code,""),event.pressed)
	if event is InputEventJoypadButton:
		if event.pressed:
			method = "pad"
		return _down("j%d:%d"%[event.device,event.button_index],PAD.get(event.button_index,""),event.pressed)
	if event is InputEventJoypadMotion:
		if event.axis==JOY_AXIS_LEFT_X:
			analog.x = event.axis_value
		elif event.axis==JOY_AXIS_LEFT_Y:
			analog.y = event.axis_value
			if menu:
				var repeat := 0 if absf(analog.y)<.4 else int(signf(analog.y))
				if repeat!=_menu_axis:
					_menu_axis = repeat
					if repeat!=0:
						return "up" if repeat<0 else "down"
		if analog.length_squared()>.08:
			method = "pad"
	if event is InputEventScreenTouch:
		method = "touch"
		return _pointer("t"+str(event.index),event.position,event.pressed and not event.canceled,menu_rows,film)
	if event is InputEventScreenDrag and _finger=="t"+str(event.index):
		drag = ((event.position-center)/(65.*ui)).limit_length(1.)
	if event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event.pressed and method!="touch":
			method = "keys"
		if event.button_index==MOUSE_BUTTON_RIGHT:
			return _down("m2","guard",event.pressed)
		if event.button_index==MOUSE_BUTTON_LEFT:
			return _pointer("m1",event.position,event.pressed,menu_rows,film)
	if event is InputEventMouseMotion and _finger=="m1":
		drag = ((event.position-center)/(65.*ui)).limit_length(1.)
	return ""


func report() -> Dictionary:
	var areas := {}
	for key: String in buttons:
		var at: Vector2 = buttons[key]
		areas[key] = [roundi(at.x),roundi(at.y)]
	var direction := motion()
	return {"device":method,"move":[snappedf(direction.x,.01),snappedf(direction.y,.01)],
		"attack":held("attack"),"guard":held("guard"),"act":held("act"),"areas":areas,
		"size":[roundi(size.x),roundi(size.y)]}
