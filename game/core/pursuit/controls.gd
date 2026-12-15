extends RefCounted
## Device-independent input latch. A release clears only its own source,
## so a second thumb can tap the horn while steering and accelerating.
const KEYS:={
	KEY_W:"gas",KEY_UP:"gas",KEY_S:"brake",KEY_DOWN:"brake",
	KEY_A:"left",KEY_LEFT:"left",KEY_D:"right",KEY_RIGHT:"right",
	KEY_SPACE:"drift",KEY_SHIFT:"boost",KEY_G:"horn",KEY_H:"horn",
	KEY_C:"camera",KEY_V:"camera",KEY_X:"rear",KEY_ESCAPE:"pause",KEY_P:"pause",
	KEY_ENTER:"accept",KEY_KP_ENTER:"accept",KEY_E:"accept",KEY_R:"retry",
	KEY_TAB:"next",KEY_BACKSPACE:"back"
}
const PAD:={
	JOY_BUTTON_A:"gas",JOY_BUTTON_B:"drift",JOY_BUTTON_X:"horn",
	JOY_BUTTON_Y:"camera",JOY_BUTTON_START:"pause",JOY_BUTTON_BACK:"pause",
	JOY_BUTTON_LEFT_SHOULDER:"rear",JOY_BUTTON_RIGHT_SHOULDER:"boost",
	JOY_BUTTON_DPAD_LEFT:"left",JOY_BUTTON_DPAD_RIGHT:"right",
	JOY_BUTTON_DPAD_UP:"up",JOY_BUTTON_DPAD_DOWN:"down"
}
const ACTIONS:=["gas","brake","left","right","drift","horn","boost","rear"]
var pad:=false
var touch:=false
var auto_gas:=true
var held:Dictionary={}
var _stick:=.0
var _throttle:=.0
var _braking:=.0
var _menu_y:=.0
var _power:=false
var _beep:=false
var _pointing:=false


func clear() -> void:
	held.clear()
	_stick=.0
	_throttle=.0
	_braking=.0
	_menu_y=.0
	_power=false
	_beep=false
	_pointing=false


func down(action:String) -> bool:
	return held.values().has(action)


func gas() -> float:
	var forward:=1. if down("gas") or touch and auto_gas and not pad else _throttle
	var reverse:=1. if down("brake") else _braking
	return -reverse if reverse>.02 else forward


func turn() -> float:
	var digital:=int(down("right"))-int(down("left"))
	return float(digital) if digital!=0 else _stick


func horn() -> bool:
	var pressed:=_beep
	_beep=false
	return pressed


func boost() -> bool:
	var pressed:=_power
	_power=false
	return pressed


func _latch(source:int,action:String,pressed:bool) -> String:
	if not pressed:
		held.erase(source)
		return ""
	if held.get(source,"")==action:
		return ""
	held[source]=action
	if action=="boost":
		_power=true
	elif action=="horn":
		_beep=true
	return action


func _pointer(pointer:int,point:Vector2,pressed:bool,moving:bool,hud) -> String:
	if not pressed:
		held.erase(pointer)
		return ""
	var action:String=hud.hit(point)
	if moving:
		if action not in ACTIONS or held.get(pointer,"") not in ACTIONS:
			if held.get(pointer,"") in ACTIONS:
				held[pointer]=""
			elif held.has(pointer) and held[pointer]=="" and action in ACTIONS:
				return _latch(pointer,action,true)
			return ""
	return _latch(pointer,action,pressed)


func read(event:InputEvent,hud,menu:bool) -> String:
	if event is InputEventKey:
		if event.echo:
			return ""
		var code:int=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
		var action:String=KEYS.get(code,"")
		if action=="" and code!=event.keycode:
			code=event.keycode
			action=KEYS.get(code,"")
		if action=="":
			return ""
		if event.pressed:
			pad=false
		if menu and code in [KEY_UP,KEY_DOWN,KEY_SPACE]:
			action="up" if code==KEY_UP else "down" if code==KEY_DOWN else "accept"
		return _latch(-100-code,action,event.pressed)
	if event is InputEventJoypadButton:
		var cmd:String=PAD.get(event.button_index,"")
		if cmd=="":
			return ""
		if event.pressed:
			pad=true
		if menu and event.button_index in [JOY_BUTTON_A,JOY_BUTTON_B]:
			cmd="accept" if event.button_index==JOY_BUTTON_A else "back"
		return _latch(-11-event.button_index,cmd,event.pressed)
	if event is InputEventJoypadMotion:
		var raw:float=event.axis_value
		var action:=""
		if absf(raw)>.32:
			pad=true
		match event.axis:
			JOY_AXIS_LEFT_X:
				var axis:=clampf((absf(raw)-.129)/.871,.0,1.)
				_stick=signf(raw)*axis*(.68+.32*axis)
			JOY_AXIS_LEFT_Y:
				if absf(raw)>.61 and absf(_menu_y)<.36:
					action="down" if raw>.0 else "up"
				_menu_y=raw
			JOY_AXIS_TRIGGER_RIGHT:
				if raw>.38 and _throttle<=.38:
					action="gas"
				_throttle=clampf((raw-.06)/.94,.0,1.)
			JOY_AXIS_TRIGGER_LEFT:
				_braking=clampf((raw-.06)/.94,.0,1.)
		return action
	if event is InputEventScreenTouch:
		touch=true
		pad=false
		return _pointer(event.index,event.position,event.pressed and not event.canceled,false,hud)
	if event is InputEventScreenDrag:
		return _pointer(event.index,event.position,true,true,hud)
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.device==InputEvent.DEVICE_ID_EMULATION:
			return ""
		_pointing=event.pressed
		return _pointer(-1,event.position,event.pressed,false,hud)
	if event is InputEventMouseMotion:
		hud.pointer=event.position
		if _pointing:
			return _pointer(-1,event.position,true,true,hud)
	return ""

