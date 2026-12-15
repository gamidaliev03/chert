extends RefCounted
## Keep individual sources. Releasing a note with one finger does not
## release the same key held by another finger, controller or keyboard.
const KEYS:={
	KEY_A:"left",KEY_LEFT:"left",KEY_D:"right",KEY_RIGHT:"right",KEY_W:"up",KEY_UP:"up",KEY_S:"down",KEY_DOWN:"down",
	KEY_E:"accept",KEY_ENTER:"accept",KEY_KP_ENTER:"accept",KEY_SPACE:"accept",
	KEY_X:"secondary",KEY_C:"secondary",KEY_F:"third",KEY_V:"third",
	KEY_G:"confetti",KEY_ESCAPE:"pause",KEY_P:"pause",KEY_BACKSPACE:"exit",
	KEY_TAB:"next",KEY_Q:"previous",KEY_R:"next",KEY_H:"bar",KEY_SHIFT:"precision",
	KEY_Z:"alternate",KEY_T:"choice",KEY_1:"left",KEY_2:"down",KEY_3:"up",KEY_4:"right"
}
const PAD:={
	JOY_BUTTON_A:"accept",JOY_BUTTON_X:"secondary",JOY_BUTTON_B:"third",JOY_BUTTON_Y:"confetti",
	JOY_BUTTON_LEFT_SHOULDER:"previous",JOY_BUTTON_RIGHT_SHOULDER:"next",JOY_BUTTON_BACK:"exit",
	JOY_BUTTON_START:"pause",JOY_BUTTON_DPAD_UP:"up",JOY_BUTTON_DPAD_DOWN:"down",
	JOY_BUTTON_DPAD_LEFT:"left",JOY_BUTTON_DPAD_RIGHT:"right",
	JOY_BUTTON_LEFT_STICK:"alternate",JOY_BUTTON_RIGHT_STICK:"bar"
}
const ACTIONS:={"interact":"accept","ui_accept":"accept","ui_cancel":"pause","pause":"pause",
	"ui_up":"up","ui_down":"down","ui_left":"left","ui_right":"right"}
const ARROWS:=["left","down","up","right"]
var touch:=false
var pad:=false
var held:Dictionary={}
var joy:=Vector2.ZERO
var pad_axis:=Vector2.ZERO
var point:=Vector2.ZERO
var drag:=false
var release:=false
var pointer:=Vector2(-1.,-1.)
var _source:Dictionary={}
var _mouse:=false
var _stage:=-100
var _power:=-100


func reset() -> void:
	held.clear()
	_source.clear()
	joy=Vector2.ZERO
	pad_axis=Vector2.ZERO
	drag=false
	release=false
	_stage=-100
	_power=-100
	_mouse=false


func movement() -> Vector2:
	var keys:=Vector2(float(held.has("right"))-float(held.has("left")),
		float(held.has("down"))-float(held.has("up")))
	var raw:=joy
	for item:Variant in _source:
		if str(item).begins_with("axis"):
			continue
		var key:String=_source[item]
		if key in ["right","left"]:
			raw.x=keys.x
		if key in ["up","down"]:
			raw.y=keys.y
	return raw.limit_length()


func _press(source:Variant,key:String,on:bool) -> String:
	var old:String=_source.get(source,"")
	if on and old==key:
		return ""
	if old!="":
		_source.erase(source)
		var times:=int(held.get(old,0))-1
		if times<=0:
			held.erase(old)
		else:
			held[old]=times
	if not on or key=="":
		return ""
	_source[source]=key
	held[key]=int(held.get(key,0))+1
	return key


func _motion(event:InputEventJoypadMotion) -> String:
	var value:=event.axis_value
	if absf(value)>.281:
		pad=true
	var x:=signf(value)*clampf((absf(value)-.178)/.822,.0,1.)
	var code:="axis"+str(event.axis)
	if event.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
		var horizontal:=event.axis==JOY_AXIS_LEFT_X
		if horizontal:
			joy.x=x
		else:
			joy.y=x
		if absf(x)<.321:
			return _press(code,"",false)
		if absf(x)>=.562:
			var command:=("left" if x<.0 else "right") if horizontal else ("up" if x<.0 else "down")
			return _press(code,command,true)
	elif event.axis==JOY_AXIS_TRIGGER_RIGHT:
		return _press(code,"accept",x>.56)
	elif event.axis==JOY_AXIS_TRIGGER_LEFT:
		return _press(code,"precision",x>.437)
	return ""


func _pointer(index:int,at:Vector2,down:bool,moving:bool,hud) -> String:
	point=at
	drag=moving
	release=not down
	if not down:
		_press(index,"",false)
		if _stage==index:
			_stage=-100
			return "@stage"
		if _power==index:
			_power=-100
			return "@power"
		return ""
	if moving:
		if index==_stage:
			return "@stage"
		if index==_power:
			return "@power"
		var previous:String=_source.get(index,"")
		if previous in ARROWS:
			var next:String=hud.hit(at)
			if next in ARROWS:
				return _press(index,next,true)
		return ""
	var key:String=hud.hit(at)
	if key=="power" and _power==-100:
		_power=index
		return "@power"
	if key=="" and _stage==-100:
		_stage=index
		return "@stage"
	return _press(index,key,true)


func read(event:InputEvent,hud) -> String:
	if event is InputEventKey:
		if event.echo:
			return ""
		var code:int=event.physical_keycode
		if not KEYS.has(code):
			code=event.keycode
		if event.pressed:
			pad=false
			pointer=Vector2(-1.,-1.)
		return _press("key"+str(code),KEYS.get(code,""),event.pressed)
	if event is InputEventJoypadButton:
		if event.pressed:
			pad=true
			pointer=Vector2(-1.,-1.)
		return _press("pad"+str(event.button_index),PAD.get(event.button_index,""),event.pressed)
	if event is InputEventJoypadMotion:
		return _motion(event)
	if event is InputEventScreenTouch:
		if event.device==InputEvent.DEVICE_ID_EMULATION and _mouse:
			return ""
		touch=true
		pad=false
		pointer=Vector2(-1.,-1.)
		return _pointer(event.index,event.position,event.pressed and not event.canceled,false,hud)
	if event is InputEventScreenDrag:
		return _pointer(event.index,event.position,true,true,hud)
	if event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP] and event.pressed:
			return "up" if event.button_index==MOUSE_BUTTON_WHEEL_UP else "down"
		if event.button_index==MOUSE_BUTTON_LEFT:
			_mouse=event.pressed
			if _mouse:
				pad=false
			pointer=event.position
			return _pointer(-1,event.position,_mouse,false,hud)
	if event is InputEventMouseMotion and event.device!=InputEvent.DEVICE_ID_EMULATION:
		pointer=event.position
		if _mouse:
			return _pointer(-1,event.position,true,true,hud)
	if event is InputEventAction:
		return _press("act"+str(event.action),ACTIONS.get(event.action,""),event.pressed)
	return ""

