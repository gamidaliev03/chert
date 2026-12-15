extends Node3D
## Live articulated shoppers use the same bank, lifts and lane coordinate
## as the cart. No spring loading decorative bodies in the Godot physics server.
const Physics:=preload("res://sim/cart_physics.gd")
const Actor:=preload("res://characters/street_skin.gd")
const Wardrobe:=preload("res://characters/wardrobe.gd")
const LOOKS:=["retired","courier","tenant","foreman","student","neighbour"]
const AGE:=[68,21,42,51,23,47]
const WEAR:=["#ce4971","#148a89","#ff914c","#2558cb","#43be95","#ef7732"]
const NAMES:=["Зоя","Игорь","Вера","Фёдор","Инна","Павел"]
const ITEMS:=["crew_bag","parcel","flowers","phone","disc","crew_bag"]
const LINES:=["aunt","shop","bag","bread","girl","milk"]
var body:Array[Actor]=[]
var marks:Array[Node3D]=[]
var shadows:Array[MeshInstance3D]=[]
var owner_index:=PackedInt32Array()


func build() -> void:
	var shadow:=PlaneMesh.new()
	shadow.size=Vector2(1.,.81)
	var m:=ShaderMaterial.new()
	m.shader=preload("res://characters/scooter_shadow.gdshader")
	shadow.material=m
	owner_index.resize(LOOKS.size())
	owner_index.fill(-1)
	for i:int in LOOKS.size():
		var a:=Actor.new()
		add_child(a)
		body.append(a)
		var badge:="cart.neighbour.%d"%i
		var look:=Wardrobe.look({"id":badge,"name":NAMES[i],"age":AGE[i]})
		look.coat=Color(WEAR[i])
		a.setup(LOOKS[i])
		a.proportions(look.height,look.width,look.build)
		a.personality(badge,AGE[i])
		a.batch_street_rig(look)
		a.set_person_solid(false)
		a.collision_layer=0
		a.collision_mask=0
		a.hold(ITEMS[i])
		a.hide()
		var shadow_spot:=MeshInstance3D.new()
		shadow_spot.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shadow_spot)
		shadow_spot.mesh=shadow
		shadows.append(shadow_spot)
		var marker:=Node3D.new()
		marks.append(marker)
		add_child(marker)
		var icon:=Label3D.new()
		icon.text="!"
		icon.font=preload("res://ui/fonts/GolosText.ttf")
		icon.font_size=98
		icon.modulate=Color("#fff47c")
		icon.pixel_size=.007
		icon.outline_size=21
		icon.outline_modulate=Color("#8b3326")
		icon.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		icon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		marker.add_child(icon)
		marker.hide()


func reset() -> void:
	owner_index.fill(-1)
	for i:int in body.size():
		body[i].hide()
		marks[i].hide()
		shadows[i].hide()
		body[i].hold(ITEMS[i])


func knocked(index:int) -> Actor:
	var i:=index%body.size()
	var a:=body[i]
	a.gesture("flinch")
	a.hold("")
	return a


func tick(dt:float,sim:Physics) -> void:
	var crowd:=sim.crossing.people
	var shown:=0
	for index:int in crowd.size():
		var item:Dictionary=crowd[index]
		var s:float=item.s
		var gap:=s-sim.s
		if gap< -16. or gap>84.:
			continue
		var ix:int=item.choice
		if shown & (1<<ix):
			continue
		shown|=(1<<ix)
		var a:=body[ix]
		var foot:=shadows[ix]
		var stand:=sim.road.frame(s)
		var x:float=item.x
		var toward:=stand.x*float(item.side)
		var side:float=item.side
		var running:bool=item.state=="chase"
		var up:float=item.lift
		var jump:bool=item.state=="fly"
		if owner_index[ix]!=index:
			a.hold(ITEMS[ix])
			a.show()
			foot.show()
			a.rotation=Vector3.ZERO
			a.rotation.y=atan2(toward.x,toward.z)
			owner_index[ix]=index
		a.position=item.at
		var pace:=absf(float(item.u))
		if item.state=="look" or item.state=="land" or item.state=="end":
			toward=a.position-sim.transform().origin
		if jump:
			toward=stand.z.rotated(Vector3.UP,float(item.spin))
			pace=1.
		if running:
			pace=4.58
			toward=stand.z
		var yaw:=atan2(toward.x,toward.z)
		a.rotation.y=rotate_toward(a.rotation.y,yaw,dt*(16. if jump else 8.))
		a.rotation.z=side*item.roll*.79
		a.rotation.x=-float(item.bow)*.38+.34*float(item.roll)
		if item.alarm>.1 and not jump:
			a.set_meta("look_at_point",sim.transform().origin+Vector3.UP*1.1)
		elif a.has_meta("look_at_point"):
			a.remove_meta("look_at_point")
		a.locomotion(item.jump if jump else .0,not jump,.0,.0)
		a.crouch(item.bow>.28)
		a.walk_at(pace,gap*gap,dt)
		if jump:
			var blend:=clampf(up*3.,.0,1.)
			for j:int in 2:
				var sign_arm:float=j*2.-1.
				a._arms[j].rotation.z=sign_arm*blend*(1.98+.24*sin(item.age*12.))
				a._legs[j].rotation.x=sign_arm*.79*blend
				a._knees[j].rotation.x=-.63*blend
			a._sync_pose()
		foot.transform=Transform3D(stand,sim.road.pos(s,x,.042+sim.road.rise(s,x)))
		foot.scale=Vector3.ONE/maxf(1.,1.+up*.43)
		marks[ix].visible=item.alarm>.0 and gap> -5. and not jump
		if marks[ix].visible:
			marks[ix].position=a.position+Vector3.UP*(2.22+.092*sin(item.age*20.))
	for i:int in body.size():
		if not (shown & (1<<i)):
			marks[i].hide()
			shadows[i].hide()
			body[i].hide()
