extends RefCounted
## Orthographic colour strips, local to the two terraces of Заречье.
## Horizontal texels are 50 cm wide. Alpha stores 0 (air), .5 (stone)
## or a higher value (the warm windows). The water breaks up this image.
const HALF := 192
const H := 112
const SIZE := Vector2i(HALF*4,H*2)
var face:Image=Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)


func _span(row:int,a:float,b:float,h:float,top:float,coat:Color)->void:
	var left:=clampi(roundi((a+HALF)*2.),0,SIZE.x)
	var right:=clampi(roundi((b+HALF)*2.),0,SIZE.x)
	var bottom:=clampi(roundi(h*2.),0,H-1)
	var high:=clampi(roundi(top*2.),0,H-1)
	if right>left and high>bottom:
		face.fill_rect(Rect2i(left,row*H+bottom,right-left,high-bottom),coat)


func house(x:float,z:float,width:float,foot:float,eaves:float,coat:Color,roof:Color)->void:
	if z< -116.:
		return
	var row:=int(z< -81.)
	var half:=width*.5
	_span(row,x-half,x+half,maxf(.0,foot-1.3),eaves,Color(coat,.50))
	for i in 4:
		var span:=half*(1.-i*.144)
		_span(row,x-span,x+span,eaves+.5*i,eaves+.5*(i+1),Color(roof,.50))


func pane(x:float,z:float,width:float,y:float,seed_value:int)->void:
	if z< -116.:
		return
	var half:=width*.26
	var bright:=posmod(seed_value,7)<4
	_span(int(z< -81.),x-half,x+half,y-.905,y+.905,Color(.16,.24,.29,.94 if bright else .5))


func result()->ImageTexture:
	return ImageTexture.create_from_image(face)
