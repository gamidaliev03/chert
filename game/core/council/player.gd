extends "res://characters/street_skin.gd"

# Use the actual resident rigs. Local space on these rigs points along -Z,
# shoulders bend around X, and the held prop is parented to the right hand.
const Kit := preload("res://core/council/kit.gd")
const Meshes := Kit.B
const Wardrobe := preload("res://characters/wardrobe.gd")
const Groom := preload("res://art/barber/hero_groom.gd")
const Yard := preload("res://core/zone/company.gd")
const Guests := preload("res://core/zone/record.gd")
const STYLING := {
	"smetanin":{"model":"mayor","height":1.014,"width":1.17,"build":1.23,"coat":Color("#592556"), "jeans":Color("#362839"),"hair":Color("#c6c4bb"),"uniform":false},
	"mayor":{"model":"mayor"},"inspector":{"model":"inspector"},"hospital":{"model":"boss"}
}
var identity := ""
var title := ""
var phase := .0
var emblem: Node3D
var upper: Node3D
var film: Node3D
var ribbon: Node3D
var _stagger := .0


func cast(info: Dictionary, paint: Material, apparel: Dictionary, order := .0) -> void:
	identity = str(info.id)
	title = str(info.name)
	name = title.validate_node_name()
	set_person_solid(false)
	collision_layer = 0
	collision_mask = 0
	phase = fposmod(float(identity.hash())*.53+order,TAU)
	var person := {"id":identity,"name":info.get("real_name",title),"age":info.get("age",36),"patrol":info.get("patrol",false)}
	var outfit: Dictionary = STYLING.get(identity,Wardrobe.look(person))
	if identity in Guests.HOST.values():
		var role: String = Guests.HOST.find_key(identity)
		var shape: Array = Yard.ROLES[role]
		outfit = {"model":shape[0],"height":shape[4],"width":shape[5],"build":lerpf(1.,shape[5],.8),
			"coat":Color(shape[2]),"hair":Color(shape[3]),"jeans":Color("#303f5d"),"uniform":role=="gate"}
		person.age = shape[1]
	setup(outfit.model)
	if identity=="hero":
		Groom.apply(self,apparel.get("grooming",{}))
		Groom.outfit(self,apparel.get("horse_malls",{}))
	else:
		personality(identity,55 if identity=="smetanin" else int(person.age))
		proportions(float(outfit.get("height",1.)),float(outfit.get("width",1.)),float(outfit.get("build",1.)))
		batch_street_rig(outfit)
		if _body:
			_body.lod_bias = .75
	if identity=="smetanin":
		_treasurer(paint)
	pose(.0,false,.013)


func _treasurer(paint: Material) -> void:
	# Cravat in place of the tie, rosette, curled moustache and a theatrical
	# silver wave distinguish the deputy from the old mayor of Kunis.
	var bow := Meshes.new()
	for side: float in [-1.,1.]:
		bow.rod(Vector3(.0,.433,-.155),Vector3(side*.103,.426,-.169),.027,Kit.RED,Meshes.CLOTH,9,.064)
		bow.oval(Vector3(side*.07,.469,-.178),Vector3(.022,.009,.008),Kit.GOLD,Meshes.METAL,6)
	bow.oval(Vector3(.0,.434,-.186),Vector3(.032,.03,.026),Kit.GOLD,Meshes.METAL,9)
	bow.oval(Vector3(-.121,.335,-.154),Vector3(.056,.056,.01),Kit.RED,Meshes.CLOTH,12)
	Kit.star(bow,Vector3(-.121,.335,-.17),.044,Kit.LIGHT,.0)
	bow.finish(_chest,paint)
	var trims := Meshes.new()
	var silver := Color("#b8aca0")
	for side: float in [-1.,1.]:
		trims.rod(Vector3(.0,.081,-.127),Vector3(side*.052,.067,-.123),.019,Kit.WOOD,Meshes.SOLID,8,.013)
		trims.rod(Vector3(side*.052,.067,-.123),Vector3(side*.08,.097,-.117),.013,Kit.WOOD,Meshes.SOLID,8,.003)
		trims.oval(Vector3(side*.083,.171,-.03),Vector3(.042,.068,.069),silver,Meshes.SOLID,11)
	for i in 4:
		trims.oval(Vector3(-.065+i*.036,.214+sin(i)*.012,-.057),Vector3(.051,.055,.091),silver.lightened(i*.056),Meshes.SOLID,10)
	trims.finish(_head,paint)


func decorations(paint: Material) -> void:
	# A medallion made from the brass city seal.
	emblem = Kit.node(_chest,Vector3(.0,.164,-.141))
	var fittings := Meshes.new()
	for side: float in [-1.,1.]:
		for i in 8:
			var t := i/7.
			var p := Vector3(side*(.008+t*.12),.058+t*.31,.0+pow(t,5.)*.052)
			fittings.oval(p,Vector3(.024,.033,.014),Kit.GOLD if i%2 else Kit.LIGHT,Meshes.METAL,7)
	fittings.finish(emblem,paint)
	var pendant := Meshes.new()
	pendant.rod(Vector3.BACK*.014,Vector3.FORWARD*.024,.088,Kit.GOLD,Meshes.METAL,20)
	pendant.rod(Vector3.FORWARD*.024,Vector3.FORWARD*.031,.071,Kit.RUBY,Meshes.METAL,20)
	Kit.star(pendant,Vector3.FORWARD*.04,.068,Kit.LIGHT,.0)
	ribbon = Kit.node(emblem)
	pendant.finish(ribbon,paint)


func _grip(which: int) -> Vector3:
	return Vector3(-.011 if which==0 else .011,-.284,-.035)


func palm(which := 1) -> Vector3:
	return _elbows[which].to_global(_grip(which))


# The fairground trolley, tripod and levers have a fixed hand span. Solve
# both arm segments after breathing, footsteps and lever motion each frame.
# Work in the chest's frame to keep the rig's own shoulder width and twist.
func _reach(which: int, goal: Vector3) -> void:
	var elbow := Vector3(-.426 if which==0 else .426,-1.,.09)
	StreetReach._aim(_arms[which],_elbows[which],_grip(which),goal,_chest.global_basis*elbow,1.)


func grips(left: Vector3, right: Vector3) -> void:
	_reach(0,left)
	_reach(1,right)
	_sync()


func shoulder(which: int) -> Vector3:
	return _arms[which].global_position


func pass_key(which: int, target: Vector3, weight: float) -> void:
	if weight<=.0:
		return
	var elbow := Vector3(-.43 if which==0 else .43,-1.,.162)
	StreetReach._aim(_arms[which],_elbows[which],_grip(which),target,_chest.global_basis*elbow,weight)
	_sync()


func crown_band() -> Vector3:
	return _head.to_global(Vector3(.0,.207,-.022))


func face() -> Vector3:
	return _head.to_global(Vector3.UP*.116+Vector3.FORWARD*.11)


func body() -> Vector3:
	return _chest.to_global(Vector3.UP*.234)


func glance(point: Vector3) -> void:
	set_meta("look_at_point",point)


func _sync() -> void:
	if _skeleton!=null:
		_sync_pose()


func _grasp(side: float, lift: float, reach: float, out := .0, width := .0) -> void:
	var hand := 0 if side<.0 else 1
	_arms[hand].rotation = Vector3(lift,out*side,width*side)
	_elbows[hand].rotation = Vector3(reach,-out*side,-.034*side)


func _settle(seated: bool, dt: float) -> void:
	if seated and _sit<.011:
		pose(.0,true,.74)
	pose(.0,seated,dt)


func _stride_chair(leg: int, drive: float, recovery: float, speed: float, lift: float) -> void:
	var thigh := _legs[leg]
	var shin := _knees[leg]
	var boot := _feet[leg]
	var step := minf(1.,absf(lift)*2.218)
	var forward := .457+.102*drive*speed+.058*step
	var rise := speed*maxf(.0,recovery)
	var clear := .146*rise+.144*step
	var down := _hips.position.y+thigh.position.y+.124-Stride.ANKLE-clear
	var target := _hips.to_global(thigh.position+Vector3(.0,-down,-forward))
	StreetReach._aim(thigh,shin,boot.position,target,_hips.global_basis*Vector3.FORWARD,1.)
	boot.basis = shin.global_basis.inverse()*_hips.global_basis*Basis(Vector3.RIGHT,.278*rise+.316*step)


func wheel(clock: float, dt: float, power: float, tilt: float, spin: float, brake := false, award := .0) -> void:
	_settle(true,dt)
	var strength := clampf(power,.0,1.)
	_chest.rotation.z += tilt
	_head.rotation.y = _head.rotation.y*.4+tilt*.54
	_chest.rotation.x -= strength*.32-.188*absf(spin)
	_head.rotation.z -= tilt*.46
	for side: float in [-1.,1.]:
		var i := 0 if side<.0 else 1
		var drive := sin(clock*12.+(PI if i==0 else .0))
		if brake:
			_grasp(side,.71,.35,.0,.38)
			_legs[i].rotation.x -= .28
			_knees[i].rotation.x *= .6
		else:
			_grasp(side,.18+drive*.77*strength,.81+.31*strength,.0,.28+absf(spin)*.89)
			if identity=="hero":
				_stride_chair(i,drive,cos(clock*12.+i*PI),strength,spin)
			else:
				_legs[i].rotation.x += .197*drive*strength
				_knees[i].rotation.x += (.27*sin(clock*12.+i*PI-.64)-.13)*strength+.36*absf(spin)
	if _talk_left>.0 and not brake:
		var emphasis := sin(clock*4.9)
		_grasp(1.,.89+emphasis*.24,1.18+.421*emphasis,.0,.363)
		_chest.rotation.y += .173*emphasis
	if award>.0:
		_arms[1].rotation = _arms[1].rotation.lerp(Vector3(1.323,.0,.52),award)
		_elbows[1].rotation = _elbows[1].rotation.lerp(Vector3(1.156,.0,.086),award)
	_sync()


func push(dt: float, speed: float, lean: float) -> void:
	pose(minf(speed*.68,5.1),false,dt)
	var stride := clampf(speed*.24,.0,1.)
	_chest.rotation.x = -.358-stride*.211
	_chest.rotation.y *= .24
	_chest.rotation.z = lean*.33
	_head.rotation.x = -.55*_chest.rotation.x
	for side: float in [-1.,1.]:
		_grasp(side,.928+.05*stride,.702+.53*stride,.0,.125)


func govern(clock: float, dt: float, swing: float, stamp: float, lift: float, salute: float, drop: float) -> void:
	_settle(true,dt)
	_chest.rotation.z -= swing*.225
	_chest.rotation.x -= .19*stamp+.153*drop
	_head.rotation.y += swing*.39
	_chest.rotation.y += .21*stamp
	_grasp(-1.,.42+.376*lift,.62+.73*salute,.0,.382+.251*lift)
	_grasp(1.,.91+1.72*salute+1.13*lift-.44*stamp,.62+.22*lift-.45*stamp,.02,.18+salute*.871)
	for i in 2:
		_legs[i].rotation.x += (.28*lift-.174*drop)+sin(clock*5.2+i*PI)*.128
		_knees[i].rotation.x += lift*.422
	if ribbon:
		ribbon.rotation.z = .168*sin(clock*4.1)+.27*swing
		ribbon.rotation.x = .32*lift
	_sync()


func lever(dt: float, distance: Vector2, weight: float) -> void:
	pose(.0,false,dt)
	_chest.rotation.x = -.345-.15*weight+.115*distance.y
	_chest.rotation.y *= .396
	_chest.rotation.z = -distance.x*.15
	for side: float in [-1.,1.]:
		_grasp(side,.645+.181*distance.y,.765+.331*weight,.0,.124+distance.x*.092*side)


func lens(dt: float, speed: float, high: float, shutter: float) -> void:
	pose(minf(2.55,speed*.64),false,dt)
	_chest.rotation.x = -.182-.26*high
	_chest.rotation.y *= .297
	_head.rotation.x = -.174-.035*high
	_hips.position.y -= .114*high
	for side: float in [-1.,1.]:
		var i := 0 if side<.0 else 1
		_grasp(side,.832+.096*high,1.552+.172*shutter,.157,.068)
		_legs[i].rotation.x += high*.676
		_knees[i].rotation.x -= high*1.162
		_feet[i].rotation.x += high*.486


func dismount(dt: float, progress: float, time_since: float) -> void:
	pose(.0,false,dt)
	var flight := sin(progress*PI)
	var plant := sin(PI*clampf(time_since/.297,.0,1.))
	_hips.position.y -= .107*plant
	_chest.rotation.x -= .329*flight+.273*plant
	for i in 2:
		var spring := .501*plant+flight*(.374 if i==1 else .867)
		_legs[i].rotation.x += spring
		_knees[i].rotation.x -= 2.*spring
		_feet[i].rotation.x += spring
		_arms[i].rotation.z += (-1. if i==0 else 1.)*flight*.727
	_sync()


func picket(clock: float, dt: float, speed: float, chant: float, poster: bool, turn := .0) -> void:
	# Keep each protester on a different beat. A close-up speaker lowers the
	# placard and opens their left hand towards the protagonist.
	_stagger += dt
	if _stagger<.04 and _stagger<.5 and speed<.01 and absf(turn)<.05:
		return
	pose(speed,false,_stagger)
	_stagger = .0
	var accent := sin((4.085+phase*.246)*clock+phase)
	var wave := smoothstep(.0,1.,chant+accent*.187)
	_chest.rotation.x -= .134*wave
	_chest.rotation.z += .091*accent*chant
	_head.rotation.x += .156*wave
	if poster:
		_grasp(1.,.59+wave*.26,.61+.293*accent,.0,1.16+.117*accent)
	if turn>.005:
		_grasp(-1.,.87+.573*absf(accent),.475,.12,.277)
	else:
		_grasp(-1.,.28+.42*wave+accent*.263,.26+wave*1.18,.076,.201+.76*wave)
	_sync()

