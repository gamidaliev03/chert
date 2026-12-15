extends Node3D

## The animal has a jointed tail, planted alternating paws, separate ears,
## eyelids and a head that turns to the bowl even when the body is still.
const Kit := preload("res://world/neighbors/kit.gd")
const Plan := preload("res://core/neighbors/plan.gd")
const GINGER := Color("#de772b")
const TOFFEE := Color("#9b4418")
const WHITE := Color("#fff0cd")
const PINK := Color("#f17b78")
const BLUE := Color("#195963")
const NOSE := Color("#432634")

var spine: Node3D
var head: Node3D
var eyes: Node3D
var tail: Array[Node3D] = []
var paws: Array[Node3D] = []
var ears: Array[Node3D] = []
var phase := .0
var _yaw := .0
var _clock := .0
var _care := .0


func _joint(parent: Node3D,at: Vector3) -> Node3D:
	var point := Node3D.new()
	point.position = at
	parent.add_child(point)
	return point


func build(palette: Dictionary) -> void:
	name = "Рыжий"
	spine = _joint(self,Vector3(.0,.252,.0))
	head = _joint(spine,Vector3(.0,.149,-.231))
	eyes = _joint(head,Vector3(.0,.021,-.107))
	var body := Kit.new()
	body.oval(Vector3(.0,.0,.038),Vector3(.159,.169,.279),GINGER,Kit.SOLID,12)
	body.oval(Vector3(.0,.016,.171),Vector3(.164,.18,.161),GINGER,Kit.SOLID,10)
	body.oval(Vector3(.0,.019,-.143),Vector3(.151,.18,.131),WHITE,Kit.SOLID,10)
	body.oval(Vector3(.0,.076,-.178),Vector3(.141,.074,.131),BLUE,Kit.SOLID,10)
	body.oval(Vector3(.0,-.01,-.277),Vector3.ONE*.037,Kit.GILT,Kit.METAL,8)
	for i in 4:
		var location := Vector3(.0,.0,-.076+i*.086)
		body.loop(location,Vector3.RIGHT*.157,Vector3.UP*.167,.012,TOFFEE,Kit.SOLID,
			8,.574,2.555)
	body.done(spine,palette.coat,"Tabby")
	var face := Kit.new()
	face.oval(Vector3.ZERO,Vector3(.178,.148,.138),GINGER,Kit.SOLID,14)
	face.oval(Vector3(.0,-.041,-.111),Vector3(.089,.062,.063),WHITE,Kit.SOLID,8)
	face.oval(Vector3(.0,-.025,-.174),Vector3(.025,.015,.013),NOSE,Kit.SOLID,8)
	var gaze := Kit.new()
	for s: int in [-1,1]:
		var m := Vector3(s*.073,.0,-.018)
		gaze.oval(m,Vector3(.041,.044,.024),Color("#a5c350"),Kit.GLASS,10)
		gaze.oval(m-Vector3.BACK*.02,Vector3(.022,.037,.014),Kit.OLD,Kit.GLASS,8)
		gaze.oval(m+Vector3(-.009,.017,-.031),Vector3.ONE*.009,WHITE,Kit.BULB)
		face.oval(Vector3(s*.052,-.047,-.136),Vector3(.059,.042,.041),WHITE,Kit.SOLID,8)
		for i in 3:
			face.line(Vector3(s*.077,-.058+i*.012,-.169),
				Vector3(s*(.201+.027*i),-.069+i*.037,-.139),.0026,WHITE,Kit.SOLID)
		var tip := _joint(head,Vector3(s*.108,.082,.0))
		ears.append(tip)
		var ear := Kit.new()
		ear.rod(Vector3.ZERO,Vector3(.037*s,.141,.0),.076,TOFFEE,Kit.SOLID,6,.005)
		ear.rod(Vector3(.0,.027,-.024),Vector3(.025*s,.114,-.018),.044,PINK,Kit.SOLID,6,.003)
		ear.done(tip,palette.coat,"Ear")
		for z: float in [-.136,.181]:
			var paw := _joint(self,Vector3(s*.097,.227,z))
			paws.append(paw)
			var leg := Kit.new()
			leg.rod(Vector3.ZERO,Vector3(.0,-.184,.0),.065,GINGER,Kit.SOLID,8,.039)
			leg.oval(Vector3(.0,-.184,-.018),Vector3(.055,.045,.074),WHITE,Kit.SOLID,8)
			leg.done(paw,palette.coat,"Paw")
	gaze.done(eyes,palette.coat,"Eyes")
	face.done(head,palette.coat,"Whiskers")
	var anchor := spine
	for i in 7:
		var joint := _joint(anchor,Vector3(.0,.052,.211) if i==0 else Vector3(.0,.0,.072))
		var tuft := Kit.new()
		var tint := WHITE if i>4 else (GINGER if i%2==0 else TOFFEE)
		if i<6:
			tuft.rod(Vector3.ZERO,Vector3(.0,.0,.075),.042,tint,Kit.SOLID,8,.041)
		tuft.oval(Vector3.ZERO,Vector3.ONE*.044,tint,Kit.SOLID,8)
		tuft.done(joint,palette.coat,"Tail")
		anchor = joint
		tail.append(joint)
	var shadow := Kit.new()
	shadow.cast(Vector3(.0,.037,.0),.728,1.12,.548)
	shadow.done(self,palette.coat,"Shade",palette.shadow)


func pose(at: Vector2,velocity: Vector2,look: Vector2,level: int,fright: float,
		sleeping: bool,dt: float) -> void:
	_clock += dt
	var d := velocity.length()
	var speed := smoothstep(.071,1.297,d)
	var dir := at.direction_to(look).lerp(velocity.normalized(),speed)
	var aim := atan2(-dir.x,-dir.y)
	_yaw = lerp_angle(_yaw,aim,1.-exp(-13.69*dt))
	position = Plan.world(at,level,.0)
	rotation.y = _yaw
	phase += dt*(3.44+d*6.894)
	_care = move_toward(_care,1. if sleeping else .0,dt*2.)
	spine.position.y = .252+.008*cos(_clock*3.27)+.016*speed*sin(phase*2.)-.094*_care
	spine.rotation.x = .116*sin(phase)*speed
	head.rotation.y = .171*sin(_clock*2.237)
	head.rotation.z = .127*sin(_clock*3.718+fright)
	head.rotation.x = lerpf(.177+.044*sin(_clock*3.97),-.334,_care)
	eyes.scale.y = maxf(.04,(1.-_care)*(1.-.946*pow(maxf(.0,cos(_clock*2.48)),154.)))
	for i in tail.size():
		tail[i].rotation.x = -.34-.092*sin(_clock*4.91+i*.267) if i<4 else -.207
		tail[i].rotation.y = .187*sin(_clock*3.326+i*.432)
	for i in paws.size():
		var gait := phase+(PI if i in [1,2] else .0)
		paws[i].rotation.x = .487*speed*sin(gait)
		paws[i].position.y = .227+.054*speed*maxf(.0,cos(gait))
		paws[i].visible = _care<.499
	for i in ears.size():
		ears[i].rotation.x = -.19+.194*sin(_clock*4.166+i)-.44*fright

