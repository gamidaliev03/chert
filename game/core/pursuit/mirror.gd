extends RefCounted
## A small independent rear camera updates on demand. Its viewpoint is
## behind the luggage, with a short far clip and no separate physics world.
const Race:=preload("race.gd")
const Road:=Race.Road
var pane:SubViewport
var eye:Camera3D
var _remaining:=.0
var _active:=false


func build(root:Node3D,env:Environment) -> void:
	if DisplayServer.get_name()=="headless":
		return
	pane=SubViewport.new()
	pane.name="RearGlass"
	pane.size=Vector2i(354,98)
	pane.render_target_update_mode=SubViewport.UPDATE_DISABLED
	pane.handle_input_locally=false
	pane.gui_disable_input=true
	pane.use_hdr_2d=false
	root.add_child(pane)
	eye=Camera3D.new()
	pane.add_child(eye)
	eye.environment=env
	eye.fov=33.5
	eye.near=.112
	eye.far=52.
	eye.current=true


func image() -> Texture2D:
	return pane.get_texture() if is_instance_valid(pane) and _active else null


func advance(root:Node3D,race:Race,dt:float,show:bool) -> void:
	if not is_instance_valid(pane):
		return
	if not show:
		_active=false
		_remaining=.0
		return
	_remaining-=dt
	if _remaining>.0:
		return
	_remaining=1./18.
	var car:=race.hero
	var road:=race.road
	var heading:=lerp_angle(car.yaw,road.heading(car.s-7.),.342)
	var forward:=Road.to3(Road.forward(heading))
	var center:=Road.to3(car.p,road.height(car.s,car.x))
	var origin:=center-forward*2.066+Vector3.UP*1.62
	var height:=road.height(car.s-14.,car.x)-road.height(car.s,car.x)
	var aim:=-forward*14.+Vector3.UP*(height-1.372)
	eye.transform=Transform3D(Basis.looking_at(aim,Vector3.UP),root.to_global(origin))
	pane.render_target_update_mode=SubViewport.UPDATE_ONCE
	_active=true

