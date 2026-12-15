extends RefCounted
## The street building is a through passage. Fabric yields on both sides,
## including to a player leaving by the yard, without a second door collider.
const Kit := preload("res://world/brod/urban_mesh.gd")
const Finishes := preload("res://world/brod/finishes.gd")
const ENTRY := Vector3(2.59,0.,-1.8)
const SIDE := Vector3(5.77,0.,-.36)
const VELVET := 46
const Brass := Color("#efa849")
const Ink := Color("#221831")
const Red := Color("#ac234d")
var paint := Finishes.frontage()
var tracks: Array[Node3D] = []
var frontage: Node3D


func build(parent: Node3D) -> void:
	frontage=parent
	var work := Kit.new()
	work.box(Vector3(.0,-.004,.0),Vector3(12.34,.027,4.91),Kit.TIMBER,Color("#583442"))
	var at := Vector3(2.59,.016,.35)
	work.box(at,Vector3(1.92,.016,4.15),VELVET,Color("#a42647"))
	for side in [-1.,1.]:
		work.box(at+Vector3(.851*side,.009,0),Vector3(.045,.005,4.14),VELVET,Brass)
		for ix in 13:
			var step := Vector3(.73*side,.009,.303*ix-1.81)
			var a := at+step
			work.beam(a+Vector3(-.061*side,.0,-.04),a,.021,Brass,.005)
			work.beam(a,a+Vector3(-.061*side,.0,.04),.021,Brass,.005)
		var post := ENTRY+Vector3(side*1.40,.0,.0)
		work.box(post+Vector3.UP*1.82,Vector3(.17,3.64,.27),Kit.TIMBER,Ink)
		work.box(post+Vector3(.0,1.84,.16),Vector3(.045,3.12,.055),Kit.BULB,Color("#ec566d"))
		work.box(post+Vector3(.0,.125,0),Vector3(.22,.25,.35),Kit.METAL,Brass)
		work.box(post+Vector3(.0,1.54,.0),Vector3(.18,.081,.28),Kit.METAL,Brass)
		for i in 4:
			var peak := Vector3(1.99*side, .0, 1.10-i*.72)+Vector3(2.59,.0,0.)
			work.box(peak+Vector3(.0,3.66,.0),Vector3(.19,.16,.19),Kit.METAL,Ink)
			work.oval(peak+Vector3(.0,3.52,.0),Vector3(.088,.137,.088),Color("#ffb164"),Kit.BULB)
	work.box(ENTRY+Vector3.UP*3.2,Vector3(2.88,.568,.31),Kit.METAL,Ink)
	work.box(ENTRY+Vector3(.0,2.921,.0),Vector3(2.88,.075,.342),Kit.METAL,Brass)
	work.box(ENTRY+Vector3(.0,3.46,.0),Vector3(2.88,.075,.342),Kit.METAL,Brass)
	for i in 11:
		var high:=.31-.05*absf(i-5)
		work.box(ENTRY+Vector3((i-5)*.158,3.20,.184),Vector3(.051,high,.04),Kit.BULB,Brass)
	work.box(SIDE+Vector3.UP*2.66,Vector3(.21,.17,2.09),Kit.METAL,Ink)
	work.finish(parent,paint)
	_folds(ENTRY,1.31,2.99,.0)
	_folds(SIDE,.94,2.62,PI*.5)


func _folds(hook: Vector3, span: float, h: float, yaw: float) -> void:
	var rail := Node3D.new()
	rail.name="Бархат"
	frontage.add_child(rail)
	rail.position=hook
	rail.rotation.y=yaw
	tracks.append(rail)
	for side in [-1.,1.]:
		var leaf:=Node3D.new()
		rail.add_child(leaf)
		leaf.position.x=span*side
		var fabric:=Kit.new()
		var width:=span/9.
		for i in 9:
			var p:=Vector3(-width*side*(i+.5),.0,.02 if i%2==0 else -.02)
			var pigment := Red if i%2==0 else Color("#8b1c45")
			fabric.rod(p+Vector3.UP*.025,p+Vector3.UP*h,width*.65,pigment,VELVET,9)
			fabric.rod(p+Vector3.UP*.081,p+Vector3.UP*.123,width*.68,Brass,Kit.METAL,9)
			fabric.rod(p+Vector3.UP*(h-.28),p+Vector3.UP*(h-.16),width*.70,Ink,VELVET,9)
		fabric.finish(leaf,paint)


var moving := false
func follow(feet: Vector3, eye: Vector3, delta: float) -> void:
	if not is_instance_valid(frontage):
		return
	if not moving and feet.distance_squared_to(frontage.position)>324.:
		return
	var at:=feet-frontage.position
	var lens:=eye-frontage.position
	moving=false
	for rail in tracks:
		# When the player is already outside, keep the curtain parted until
		# the follow camera itself has cleared the fabric.
		var ray:=Geometry3D.get_closest_point_to_segment(rail.position+Vector3.UP*1.34,at+Vector3.UP*1.34,lens)
		var space:=rail.position.distance_to(at)
		if ray.y<3.28:
			space=minf(space,Vector2(ray.x-rail.position.x,ray.z-rail.position.z).length())
		var target:=.112+.888*smoothstep(.91,2.12,space)
		var current:float=rail.get_child(0).scale.x
		var rate:=12.6 if current>target else 2.45
		var width:=move_toward(current,target,delta*rate)
		moving=moving or width<.999
		if absf(width-current)>.0001:
			for leaf:Node3D in rail.get_children():
				leaf.scale=Vector3(width,1.,1.)
