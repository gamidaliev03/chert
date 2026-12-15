extends RefCounted
## Retain individual sources so lifting the action thumb never cancels the
## steering thumb. Nothing is registered in the host InputMap.
const KEYS:={
	KEY_UP:"up",KEY_W:"up",KEY_DOWN:"down",KEY_S:"down",KEY_LEFT:"left",KEY_A:"left",KEY_RIGHT:"right",KEY_D:"right",
	KEY_E:"accept",KEY_ENTER:"accept",KEY_KP_ENTER:"accept",KEY_SPACE:"accept",
	KEY_ESCAPE:"pause",KEY_P:"pause",KEY_TAB:"map",KEY_M:"map",KEY_SHIFT:"run",KEY_C:"center",KEY_BACKSPACE:"back",
	KEY_Q:"camera_left",KEY_R:"camera_right"
}
const PAD:={
	JOY_BUTTON_A:"accept",JOY_BUTTON_B:"back",JOY_BUTTON_Y:"map",JOY_BUTTON_X:"center",
	JOY_BUTTON_START:"pause",JOY_BUTTON_BACK:"pause",JOY_BUTTON_DPAD_UP:"up",JOY_BUTTON_DPAD_DOWN:"down",
	JOY_BUTTON_DPAD_LEFT:"left",JOY_BUTTON_DPAD_RIGHT:"right",JOY_BUTTON_RIGHT_SHOULDER:"run",
	JOY_BUTTON_LEFT_SHOULDER:"accept"
}
const AXIS_FLOOR:=.169
const TURN:=1.907
var pad:=false
var touch:=false
var held:Dictionary={}
var joy:=Vector2.ZERO
var drag:=Vector2.ZERO
var view:=.0
var _touch_id:=-99
var _view_id:=-99
var _point:=Vector2.ZERO
var _swipe:=.0
var _trigger:=.0
var _mouse:=false


func reset() -> void:
	held.clear()
	joy=Vector2.ZERO
	view=.0
	_trigger=.0
	_swipe=.0
	_touch_id=-99
	_view_id=-99
	drag=Vector2.ZERO
	_mouse=false


func down(code:String) -> bool:
	return code in held.values() or code=="run" and _trigger>.45


func movement() -> Vector2:
	var delta:=Vector2(int(down("right"))-int(down("left")),int(down("down"))-int(down("up")))
	var analogue:=drag if drag.length_squared()>=joy.length_squared() else joy
	return delta.normalized() if delta.length_squared()>.0 else analogue.limit_length()


func turn(dt:float) -> float:
	var yaw:=float(int(down("camera_left"))-int(down("camera_right")))-view
	var total:=yaw*TURN*dt+_swipe
	_swipe=.0
	return total


func _key(source:int,code:String,on:bool) -> String:
	if not on:
		held.erase(source)
		return ""
	if code=="" or held.get(source)==code:
		return ""
	held[source]=code
	return code


func _pointer(id:int,p:Vector2,pressed:bool,moving:bool,hud) -> String:
	if not pressed:
		held.erase(id)
		if id==_touch_id:
			drag=Vector2.ZERO
			_touch_id=-99
		if id==_view_id:
			_view_id=-99
		return ""
	if moving:
		if id==_touch_id:
			drag=((p-hud.stick_center)/hud.stick_radius).limit_length()
			return ""
		if id==_view_id:
			_swipe-=clampf((p.x-_point.x)*.0059,-.49,.49)
			_point=p
			return ""
		if held.get(id,"") in ["left","right",""]:
			var next:String=hud.hit(p)
			if next in ["left","right",""]:
				return _key(id,next,true)
		return ""
	var command:String=hud.hit(p)
	if command=="stick" and _touch_id==-99:
		_touch_id=id
		drag=((p-hud.stick_center)/hud.stick_radius).limit_length()
		return ""
	if command=="" and hud.look_enabled() and _view_id==-99:
		_view_id=id
		_point=p
		return ""
	return _key(id,command,true)


func read(event:InputEvent,hud) -> String:
	if event is InputEventKey:
		if event.echo:
			return ""
		var code:int=event.physical_keycode if event.physical_keycode!=0 else event.keycode
		if not KEYS.has(code) and (code<KEY_1 or code>KEY_8):
			code=event.keycode
		if event.pressed:
			pad=false
		if code>=KEY_1 and code<=KEY_8 and event.pressed and hud.chapter.mode=="pairs" and not hud.chapter.paused:
			return "sock_"+str(code-KEY_1)
		return _key(-256-code,KEYS.get(code,""),event.pressed)
	if event is InputEventJoypadButton:
		if event.pressed:
			pad=true
		return _key(-20-event.button_index,PAD.get(event.button_index,""),event.pressed)
	if event is InputEventJoypadMotion:
		var value:float=event.axis_value
		if absf(value)>.31:
			pad=true
		if event.axis==JOY_AXIS_TRIGGER_RIGHT:
			_trigger=maxf(.0,value)
		var x:=signf(value)*clampf((absf(value)-AXIS_FLOOR)/(1.-AXIS_FLOOR),.0,1.)
		if event.axis==JOY_AXIS_RIGHT_X:
			view=x
		if event.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
			var horizontal:bool=event.axis==JOY_AXIS_LEFT_X
			var prev:=joy.x if horizontal else joy.y
			if horizontal:
				joy.x=x
			else:
				joy.y=x
			if absf(prev)<.525 and absf(x)>=.525:
				return ("right" if x>.0 else "left") if horizontal else ("down" if x>.0 else "up")
	if event is InputEventScreenTouch:
		touch=true
		pad=false
		return _pointer(event.index,event.position,event.pressed and not event.canceled,false,hud)
	if event is InputEventScreenDrag:
		return _pointer(event.index,event.position,true,true,hud)
	if event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION and event.button_index==MOUSE_BUTTON_LEFT:
		_mouse=event.pressed
		return _pointer(-1,event.position,_mouse,false,hud)
	if event is InputEventMouseMotion:
		hud.pointer=event.position
		if _mouse:
			return _pointer(-1,event.position,true,true,hud)
	if event is InputEventAction and event.pressed:
		return {"interact":"accept","ui_accept":"accept","pause":"pause","ui_cancel":"pause"}.get(event.action,"")
	return ""

