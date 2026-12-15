extends RefCounted
## Input is local to the episode. Individual fingers and pad buttons retain
## their own held state. Releasing one thumb never cancels the other.
const KEYMAP:={
	KEY_A:"left",KEY_LEFT:"left",KEY_D:"right",KEY_RIGHT:"right",KEY_UP:"up",KEY_W:"up",KEY_DOWN:"down",KEY_S:"down",
	KEY_E:"act",KEY_SPACE:"act",KEY_ENTER:"act",KEY_KP_ENTER:"act",KEY_Q:"risk",KEY_F:"exit",KEY_P:"pause",
	KEY_ESCAPE:"pause",KEY_BACKSPACE:"back",KEY_TAB:"back",KEY_H:"easy"
}
const PADMAP:={
	JOY_BUTTON_A:"act",JOY_BUTTON_B:"back",JOY_BUTTON_X:"risk",JOY_BUTTON_Y:"exit",
	JOY_BUTTON_START:"pause",JOY_BUTTON_BACK:"pause",JOY_BUTTON_DPAD_LEFT:"left",JOY_BUTTON_DPAD_RIGHT:"right",
	JOY_BUTTON_DPAD_UP:"up",JOY_BUTTON_DPAD_DOWN:"down",JOY_BUTTON_LEFT_SHOULDER:"left",
	JOY_BUTTON_RIGHT_SHOULDER:"right"
}
var held:={}
var touch:=false
var pad:=false
var hover:=""
var stick:=Vector2.ZERO
var point:=INF
var _drag:=""
var _on:=false
var _mx:=0
var _my:=0
var _trigger:=false


func reset()->void:
	held.clear()
	point=INF
	stick=Vector2.ZERO
	_drag=""
	hover=""
	_mx=0
	_my=0
	_trigger=false


func down(code:String)->bool:
	return held.values().has(code)


func axis()->float:
	var key:=float(down("right"))-float(down("left"))
	return key if absf(key)>.0 else stick.x


func _button(id:String,code:String,on:bool)->String:
	var before:=str(held.get(id,""))
	if not on:
		held.erase(id)
		if not before.is_empty() and not down(before):
			_on=false
			return before
		return ""
	if code=="" or before==code:
		return ""
	var first:=not down(code)
	held[id]=code
	_on=true
	return code if first else ""


func _move(source:String,p:Vector2,hud)->String:
	if _drag==source:
		point=hud.coordinate(p)
		return ""
	if not held.has(source):
		return ""
	var before:=str(held[source])
	if before not in ["left","right",""]:
		return ""
	var next:=str(hud.hit(p))
	if next in ["left","right"] and before!=next:
		return _button(source,next,true)
	return ""


func _pointer(source:String,p:Vector2,on:bool,hud)->String:
	if not on:
		if source==_drag:
			_drag=""
			point=INF
			if hud.can_drop():
				_on=true
				return "drop"
			return ""
		return _button(source,"",false)
	var code:=str(hud.hit(p))
	if code=="grab" and _drag=="":
		_drag=source
		point=hud.coordinate(p)
		return ""
	return _button(source,code,on)


func pressed()->bool:
	return _on


func read(event:InputEvent,hud)->String:
	_on=false
	if event is InputEventKey:
		if event.echo:
			return ""
		var k:int=event.physical_keycode if event.physical_keycode else event.keycode
		if not KEYMAP.has(k) and not (k>=KEY_1 and k<=KEY_5):
			k=event.keycode
		var code:=str(KEYMAP.get(k,""))
		if k>=KEY_1 and k<=KEY_5:
			code="seat"+str(k-KEY_1)
		if event.pressed:
			pad=false
			touch=false
			hover=""
		return _button("k"+str(k),code,event.pressed)
	if event is InputEventJoypadButton:
		if event.pressed:
			pad=true
			hover=""
		return _button("b"+str(event.button_index),PADMAP.get(event.button_index,""),event.pressed)
	if event is InputEventJoypadMotion:
		var v:=clampf(event.axis_value,-1.,1.)
		if absf(v)>.411:
			pad=true
			hover=""
		if event.axis==JOY_AXIS_TRIGGER_RIGHT:
			if v>.57 and not _trigger:
				_trigger=true
				return _button("trigger","act",true)
			if v<.318 and _trigger:
				_trigger=false
				return _button("trigger","act",false)
		if event.axis not in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
			return ""
		var x:=signf(v)*clampf((absf(v)-.211)/.789,.0,1.)
		var horizontal:bool=event.axis==JOY_AXIS_LEFT_X
		var previous:=_mx if horizontal else _my
		var next:=(int(signf(x)) if absf(x)>.502 else (0 if absf(x)<.308 else previous))
		if horizontal:
			stick.x=x
			_mx=next
		else:
			stick.y=x
			_my=next
		if next!=0 and previous!=next:
			_on=true
			return ("left" if next<0 else "right") if horizontal else ("up" if next<0 else "down")
		return ""
	if event is InputEventScreenTouch:
		touch=true
		pad=false
		hover=""
		return _pointer("f"+str(event.index),event.position,event.pressed and not event.canceled,hud)
	if event is InputEventScreenDrag:
		return _move("f"+str(event.index),event.position,hud)
	if event is InputEventMouseButton and event.device!=-1 and event.button_index==MOUSE_BUTTON_LEFT:
		pad=false
		touch=false
		return _pointer("mouse",event.position,event.pressed,hud)
	if event is InputEventMouseMotion and event.device!=-1:
		hover=hud.hit(event.position)
		if event.button_mask&MOUSE_BUTTON_MASK_LEFT:
			return _move("mouse",event.position,hud)
	return ""
