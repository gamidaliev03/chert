extends "res://world/brod/urban_mesh.gd"

## Short-range objects are grouped by street and given a shared draw distance.
## Distant silhouettes have their own low-poly meshes and stay in the skyline.
const CREAM := Color("#ffefd0")
const BRASS := Color("#f5b238")
const INK := Color("#203b4a")
const SCARLET := Color("#d63822")
const LAGOON := Color("#12847c")
const PINK := Color("#ed4083")
const COPPER := Color("#ac572c")
const BLUE := Color("#2865ad")
const BONE := Color("#eac694")
const CLOVER := Color("#569233")
const BRONZE := Color("#7b3b26")


func _detail_levels() -> Dictionary:
	return {}


func publish(parent:Node3D, title:String, material:Material, distance:=.0, shade:=true) -> void:
	if not indices.is_empty():
		flush_draw(parent,material,title,shade)
		var draw := parent.get_child(-1) as MeshInstance3D
		draw.visibility_range_end = distance
		draw.visibility_range_end_margin = 4. if distance>0. else .0
	finish(parent,material)


func barrier(a:Vector3,b:Vector3,height:float,depth:float) -> void:
	var across := b-a
	var pose := rotation
	var center := world((a+b)*.5+Vector3.UP*height*.5)
	var here := origin
	origin = center
	rotation *= Basis(Quaternion(Vector3.RIGHT,across.normalized()))
	collider(Vector3.ZERO,Vector3(across.length()+.03,height,depth))
	rotation = pose
	origin = here


func word(host:Node3D,at:Vector3,title:String,h:float,width:float,color:=CREAM,yaw:=.0,range_m:=52.) -> Label3D:
	var letter := sign_text(host,at,title,h,color,yaw)
	var extent := letter.font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,letter.font_size).x
	letter.pixel_size = minf(letter.pixel_size,width/maxf(extent,1.))
	letter.visibility_range_end = range_m
	letter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return letter


# A short line of geraniums. A continuous bank of leaves reads at a distance,
# the individual flowers and overhanging stems share the close-up mesh.
func geraniums(at:Vector3,width:float,petals:Color,clay:=COPPER) -> void:
	box(at+Vector3.UP*.101,Vector3(width,.201,.324),TIMBER,clay)
	box(at+Vector3.UP*.185,Vector3(width+.048,.052,.367),SOLID,clay.lightened(.18))
	box(at+Vector3.UP*.25,Vector3(width-.04,.107,.304),FOLIAGE,Color("#325c2c"))
	var count := ceili(width/.202)
	for i in count:
		var center := at+Vector3(((i+.5)/count-.5)*width,.294+.036*cos(i*3.7),.077)
		for side:int in [-1,1]:
			var leaf := Vector3(.096*side,.066,.0)
			var s := Vector3(.101,.0,-.035*side)
			var shoot := Vector3(.158*side,.228+.07*sin(i*1.63),-.089)
			var bend := Vector3(.061*side,.073,.102)
			var tip := Vector3(.078*side,-.083,.161)
			var green := CLOVER.lightened(.15+.14*cos(i*2.84))
			quad(center,center+leaf-s,center+shoot,center+leaf+s,Vector3.BACK,FOLIAGE,Vector2.ONE,green)
			quad(center,center+bend-s,center+tip,center+bend+s,Vector3.BACK+Vector3.UP,FOLIAGE,Vector2.ONE,green.darkened(.17))
		var bloom := center+Vector3(.048*sin(i),.081+.076*cos(i*2.34),.064)
		_flower(bloom,.115,sin(i*3.71),petals.lightened(.09*(i%3)))
