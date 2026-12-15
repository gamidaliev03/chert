extends Node3D

## Заречье. A permanent skyline over the local river, attached to the same
## region graph as the city blocks. No separate save state or timers.
const Plan := preload("res://world/north/survey.gd")
const Avenue := preload("res://world/north/avenue.gd")
const Fronts := preload("res://world/north/fronts.gd")
const Boulevard := preload("res://world/north/boulevard.gd")
const Landmarks := preload("res://world/north/landmarks.gd")
const Finishes := preload("res://world/brod/finishes.gd")

var _paths:Array[Dictionary] = []
var _sites := {}
var _paint := Finishes.frontage()
var _wall := ShaderMaterial.new()
var _paving := ShaderMaterial.new()
var _halo := ShaderMaterial.new()
var _landmarks := Landmarks.new()
var _bank_paint:ImageTexture


func _init() -> void:
	name = "Zarechye"
	_wall.shader = preload("res://world/north/facade.gdshader")
	_wall.set_shader_parameter("fronts",Finishes.FRONTS)
	_wall.set_shader_parameter("surfaces",Finishes.SURFACES)
	_wall.set_shader_parameter("panorama",Finishes.VIEW)
	_paving.shader = preload("res://world/north/paving.gdshader")
	_paving.set_shader_parameter("surfaces",Finishes.SURFACES)
	_halo.shader = preload("res://world/brod/glow.gdshader")


func _ready() -> void:
	_reflection()


func _reflection() -> void:
	if _bank_paint and is_inside_tree():
		get_tree().call_group("brod_water","north_houses",_bank_paint)


func install(regions) -> void:
	if get_parent()==null:
		regions.add_child(self)
	if not is_in_group("brod_zarechye"):
		add_to_group("brod_zarechye")
	if _paths.is_empty():
		Avenue.new().build(self,regions,_paths,_paint,_paving,_halo)
		var elevations:=Fronts.new()
		elevations.build(self,regions,_paths,_paint,_wall)
		_bank_paint=elevations.shore.result()
		_reflection()
		_landmarks.build(self,regions,_paths,_paint,_halo)
		Boulevard.new().build(self,regions,_paint,_halo)
	for id:String in Plan.SITES:
		var site:Array = Plan.SITES[id]
		var xz:Vector2 = site[1]
		var at := Vector3(xz.x,Plan.walk_height(regions,xz.x,xz.y),xz.y)
		_sites[id] = at
		if not regions._sites.has(id):
			regions._markers["brod"].append({"kind":id,"name":site[0],"at":at})
		regions._sites[id] = at


func point(id:String) -> Vector3:
	return _sites.get(id,Vector3.INF)


func map_geometry(area:Rect2) -> Array[Dictionary]:
	var result:Array[Dictionary] = []
	if not area.intersects(Rect2(-171.,-171.,326.,220.)):
		return result
	for item:Dictionary in _paths:
		if Rect2(item.start,item.end-item.start).abs().grow(5.6).intersects(area):
			result.append(item)
	return result


func set_hour(hour:float) -> void:
	var night := 1.-Finishes.daylight(hour)
	_paint.set_shader_parameter("night",night)
	_paving.set_shader_parameter("night",night)
	_wall.set_shader_parameter("night",night)
	_halo.set_shader_parameter("night",night)
	_landmarks.water.set_shader_parameter("night",night)
	_landmarks.set_hour(hour)


func set_weather(season:int,wet:float) -> void:
	_landmarks.water.set_shader_parameter("season",season)
	for material:ShaderMaterial in [_paint,_wall,_paving]:
		material.set_shader_parameter("season",season)
		material.set_shader_parameter("wet",wet)
