extends RefCounted

## Horizontal overlays follow the same triangles as terrain. The walking
## surfaces and their navigation heights remain the original terrain and roads.
const Terrain := preload("res://world/region_terrain.gd")
const Kit := preload("res://world/towns/batch.gd")
const Survey := preload("res://world/towns/survey.gd")
const ASHLAR := 0
const STREET := 1
const STAR := 2
const PLATFORM := 3
const STRIPE := 4
const BORDER := 6
const MARKET := 7
const GRATE := 8
const TILE := [Color("#bca693"),Color("#b6b6ae"),Color("#a39c93"),Color("#bab8aa")]
const STONE := [Color("#ad846e"),Color("#9dabae"),Color("#959697"),Color("#a7aeac")]
const PAINT := [Color("#b55c3b"),Color("#306278"),Color("#ae632f"),Color("#238889")]
const TAR := Color("#505b66")
const CREAM := Color("#ecdfbc")
const YELLOW := Color("#f0b940")
const CROSS := Color("#e6e2cf")
const SLAB := Color("#afa999")

var street := Kit.new()
var pools := Kit.new()
var base: Vector2
var terrain
var style: int
var town: String


func _init(regions, center: Vector2, id: String) -> void:
	terrain = regions
	base = center
	style = Survey.TOWNS.find(id)
	town = id


func build() -> void:
	# Leave the counters' low wooden floors clear of concrete.
	var west := -127. if town=="plyos" else -102.
	var east := 102.
	var top := -34.7
	var bottom := 27.56
	var area := Rect2(west,top,east-west,bottom-top)
	var lots := [area]
	if Survey.Trade.ADDRESSES.has(town):
		var at: Vector2 = Survey.Trade.ADDRESSES[town].offset
		lots = _around(area,Rect2(at-Vector2(3.68,3.15),Vector2(7.36,6.3)))
	for slab: Rect2 in lots:
		_lay(slab.get_center(),slab.size,.033,ASHLAR,TILE[style])
	# The strip nearest the shop windows is set in contrasting stone.
	for z: float in [-25.95,20.05]:
		for side: int in [-1,1]:
			_lay(Vector2(side*65.,z),Vector2(60.,3.47),.043,MARKET,STONE[style])
	for row: Array in Survey.streets(town):
		var start: Vector2 = row[0]
		var finish: Vector2 = row[1]
		var across := start.y == finish.y
		var width := float(row[2])
		var run := finish.distance_to(start)
		var midway := start.lerp(finish,.5)
		_lay(midway,Vector2(run+width+3.,width+3.12),.029 if across else .036,MARKET,STONE[style],not across)
		_lay(midway,Vector2(run+width,width),.048 if across else .056,STREET,TAR,not across,width*.5)
	for z: float in [-69.,68.]:
		var span := 74. if z<0 else 81.
		_lay(Vector2(.35,z),Vector2(15.83,span),.019,ASHLAR,STONE[style])
	for x: float in [-26.,26.,-62.6,62.6]:
		for z: float in [-77.3,-49.51,34.87,66.,97.5]:
			var north := z<0.
			var dx := x if north else (x*.91)
			if x>0. and not north and town=="bereg":
				continue
			_lay(Vector2(dx,z),Vector2(1.52,20.9 if north else 26.),.013,ASHLAR,STONE[style])
	# Medallions align with the two diagonal walks from the bus bay.
	_lay(Vector2(-9.73,-1.27),Vector2(6.19,6.19),.044,STAR,PAINT[style],false,.85)
	_lay(Vector2(11.77,1.95),Vector2(5.1,5.1),.044,STAR,PAINT[style],false,.69)
	_lay(Vector2(7.17,2.49),Vector2(5.1,5.75),.052,PLATFORM,PAINT[style])
	_lay(Vector2(4.94,2.49),Vector2(.31,5.75),.087,BORDER,YELLOW)
	for x: float in [-4.11,4.81]:
		for z: float in [-72.,71.]:
			if town=="plyos" and z<0:
				continue
			if town=="tumannyi_log" and z<0:
				continue
			_lay(Vector2(x,z),Vector2(.347,64.),.077,BORDER,SLAB)
	_crossing(Vector2(.35,6.27),8.4)
	if town!="plyos":
		_crossing(Vector2(.35,-9.78),8.39 if town!="tumannyi_log" else 5.48)
	for z: float in [9.14,14.77,-17.92]:
		_lay(Vector2(4.83,z),Vector2(.34,.57),.092,GRATE,Color("#435158"))
	if town=="bereg":
		_night_street()


func _night_street() -> void:
	# Preserve the two paved walks at the doors of the existing night clubs.
	_lay(Vector2(152.,47.65),Vector2(100.,40.18),.034,ASHLAR,TILE[style])
	for side: int in [-1,1]:
		_lay(Vector2(140.,48.+side*6.27),Vector2(102.,4.21),.046,MARKET,STONE[style])
		_lay(Vector2(139.,48.+side*4.67),Vector2(.347,101.),.077,BORDER,CREAM,true)
	for x: float in [99.,141.,176.65]:
		_crossing(Vector2(x,48),8.93,true)


func _crossing(at: Vector2, length: float, vertical := false) -> void:
	var bars := roundi(length/.78)
	var pitch := length/bars
	for i in bars:
		var offset := pitch*(float(i)-float(bars-1)*.5)
		var p := at+(Vector2.DOWN if vertical else Vector2.RIGHT)*offset
		_lay(p,Vector2(pitch*.59,2.36),.096,STRIPE,CROSS,vertical)


func lamp_pool(at: Vector2, radius: float, shade: Color) -> void:
	_lay(at,Vector2.ONE*radius*2.,.126,10,shade,false,radius)


func _around(area: Rect2, hole: Rect2) -> Array:
	return [
		Rect2(area.position,Vector2(area.size.x,hole.position.y-area.position.y)),
		Rect2(area.position.x,hole.end.y,area.size.x,area.end.y-hole.end.y),
		Rect2(area.position.x,hole.position.y,hole.position.x-area.position.x,hole.size.y),
		Rect2(hole.end.x,hole.position.y,area.end.x-hole.end.x,hole.size.y),
	]


func _lay(at: Vector2, size: Vector2, lift: float, tile: int, tint: Color, turn := false, scale := 1.) -> void:
	var p := at+base
	var x := Vector2.DOWN if turn else Vector2.RIGHT
	var z := Vector2.LEFT if turn else Vector2.DOWN
	var w := x*size.x*.5
	var h := z*size.y*.5
	var hull := PackedVector2Array([p-w-h,p+w-h,p+w+h,p-w+h])
	var ids := Vector2(tile,scale)
	var target := pools if tile==10 else street
	for piece: PackedVector2Array in Terrain.ground_facets(hull):
		var start := target.vertices.size()
		var flat := tile==ASHLAR or tile==MARKET
		for at2: Vector2 in piece:
			target.vertices.append(Vector3(at2.x,terrain.height_at(at2.x,at2.y)+lift,at2.y))
			target.normals.append(Vector3.UP)
			target.colors.append(tint)
			var rel := at2-p
			target.uv.append(at2-base if flat else Vector2(rel.dot(x),rel.dot(z)))
			target.uv2.append(ids)
		for i in range(1,piece.size()-1):
			var face := (piece[i]-piece[0]).cross(piece[i+1]-piece[0])
			if absf(face)<.00001:
				continue
			target.indices.append(start)
			target.indices.append(start+i if face>.0 else start+i+1)
			target.indices.append(start+i+1 if face>.0 else start+i)


func publish(parent: Node3D, paint: Material, light: Material) -> void:
	lamp_pool(Vector2(6.54,2.51),4.4,Color("#ffe7a3"))
	pools.publish(parent,"LampPools",light,113.,false)
	street.publish(parent,"Stonewalks",paint,308.,false)

