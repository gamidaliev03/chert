extends RefCounted
## Horizontal arc length in metres, signed rightward offset in metres, height
## along the bank normal in metres. The set, physics, chase camera and ghosts
## all sample this same unbroken ribbon, including the two braking aprons.
const NAMES:=["Яблочная","Без весов","Последний паром"]
const LENGTHS:=[376.,488.,574.]
const BENDS:=[
	[[0,0],[35,0],[86,31],[140,-25],[180,-28],[245,24],[289,1],[311,-13],[358,0],[376,0]],
	[[0,0],[23,0],[69,-36],[99,-35],[159,39],[196,39],[249,-28],[281,-20],[338,42],[371,31],[430,-29],[469,0],[488,0]],
	[[0,0],[20,0],[61,38],[100,28],[162,-47],[187,-46],[247,39],[296,-13],[331,-14],[371,-50],[434,40],[457,45],[510,-29],[526,-38],[559,0],[574,0]]
]
const SCALE:=2.0
const DX:=1./SCALE
const FINISH_Y:=1.70
var id:=0
var length:=376.
var span:=5.10
var _points:=PackedVector3Array()
var _yaw:=PackedFloat32Array()
var _slope:=PackedFloat32Array()
var _bank:=PackedFloat32Array()
var _last:=0


func _init(track:int=0) -> void:
	id=clampi(track,0,LENGTHS.size()-1)
	length=LENGTHS[id]
	_last=roundi(length*SCALE)
	_points.resize(_last+1)
	_yaw.resize(_last+1)
	_slope.resize(_last+1)
	_bank.resize(_last+1)
	var keys:Array=BENDS[id]
	var ix:=0
	var point:=Vector3.ZERO
	for i:int in _last+1:
		var s:=float(i)*DX
		while ix+2<keys.size() and float(keys[ix+1][0])<s:
			ix+=1
		var left:Array=keys[ix]
		var right:Array=keys[ix+1]
		var t:=smoothstep(left[0],right[0],s)
		var a:=deg_to_rad(lerpf(left[1],right[1],t))
		_yaw[i]=a
		var fall:float=[.122,.132,.143][id]
		var start:=.29+.71*smoothstep(0.,17.,s)
		var end:=smoothstep(12.,64.,length-s)
		_slope[i]=-(fall+.056*sin(.054*s+1.4*id)+.019*sin(.118*s+.7))*start*end
		if i>0:
			var yaw_mid:=(a+_yaw[i-1])*.5
			point+=Vector3(sin(yaw_mid),(_slope[i-1]+_slope[i])*.5,-cos(yaw_mid))*DX
		_points[i]=point
	var gain:=FINISH_Y-point.y
	for i:int in _last+1:
		_points[i].y+=gain
		_bank[i]=clampf(4.2*curvature(i*DX),-.135,.135)


func _sample(values:PackedFloat32Array,s:float) -> float:
	var cursor:=clampf(s*SCALE,.0,float(_last))
	var j:=mini(int(cursor),_last-1)
	return lerpf(values[j],values[j+1],cursor-j)


func yaw(s:float) -> float:
	return _sample(_yaw,s)


func slope(s:float) -> float:
	return _sample(_slope,s)


func bank(s:float) -> float:
	return _sample(_bank,s)


func curvature(s:float) -> float:
	return (yaw(s+1.5)-yaw(s-1.5))/3.


func center(s:float) -> Vector3:
	if s<=.0:
		return _points[0]+Vector3(.0,_slope[0]*s,-s)
	if s>=length:
		return _points[_last]+Vector3(0,0,length-s)
	var cursor:=s*SCALE
	var j:=mini(int(cursor),_last-1)
	return _points[j].lerp(_points[j+1],cursor-j)


func frame(s:float) -> Basis:
	var a:=yaw(s)
	var forward:=Vector3(sin(a),slope(s),-cos(a)).normalized()
	var side:=Vector3(cos(a),.0,sin(a)).rotated(forward,bank(s))
	return Basis(side,side.cross(forward),-forward)


func pos(s:float,x:=.0,y:=.0) -> Vector3:
	var point:=center(s)
	if x==.0 and y==.0:
		return point
	var axes:=frame(s)
	return point+axes.x*x+axes.y*y


func elevation(s:float,x:float) -> float:
	return center(s).y-x*sin(bank(s))/sqrt(1.+slope(s)*slope(s))
