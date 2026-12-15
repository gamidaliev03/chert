extends Node3D
## Cosmetic effects live under the course root. Never sample the campaign's
## RNG for particles, so a pad splash cannot change a bystander's schedule.
const Physics:=preload("res://sim/cart_physics.gd")
const Cargo:=preload("res://sim/cart_load.gd")
const Goods:=preload("res://world/pushcart/goods.gd")
const Trolley:=preload("res://characters/trolley.gd")
const Track:=preload("res://sim/cart_course.gd")
const COLORS:=[Color("#fff198"),Color("#ff5838"),Color("#4cdfbb"),Color("#66d7ff"),Color("#ef4787")]
const LIMIT:=164
var set_items:=Goods.new()
var road:Track
var trolley:=Trolley.new()
var shoppers:=preload("res://world/pushcart/mob.gd").new()
var blob:=MeshInstance3D.new()
var balls:Array[MeshInstance3D]=[]
var props:Array[MeshInstance3D]=[]
var tossed:Array[Dictionary]=[]
var chunks:Array[Dictionary]=[]
var pieces:=MultiMesh.new()
var rand:=RandomNumberGenerator.new()
var clock:=.0
var reduced:=false
var _scatter_clock:=.0


func build(course:Track,look:Dictionary,calm:bool) -> void:
	road=course
	reduced=calm
	add_child(shoppers)
	shoppers.build()
	add_child(trolley)
	trolley.driver(look)
	for i:int in Cargo.N:
		var body:=MeshInstance3D.new()
		body.mesh=set_items.fruits[Cargo.STYLES[i]]
		trolley.add_child(body)
		balls.append(body)
	var plane:=PlaneMesh.new()
	var shade:=ShaderMaterial.new()
	shade.shader=preload("res://characters/scooter_shadow.gdshader")
	plane.material=shade
	plane.size=Vector2(2.15,3.72)
	blob.mesh=plane
	add_child(blob)
	blob.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for p:Dictionary in road.props:
		var item:=MeshInstance3D.new()
		var pose:=Transform3D(road.frame(p.s),road.pos(p.s,p.x))
		item.visibility_range_end=132.
		match p.kind:
			"crate":
				item.mesh=set_items.crates(p.w)
				item.transform=pose
			"ramp":
				item.mesh=set_items.ramp(road,p)
			"coin":
				item.mesh=set_items.token
				item.position=road.pos(p.s,p.x,p.y)
				item.visibility_range_end=78.
				item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"boost":
				item.mesh=set_items.pad(road,p)
				item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"water":
				item.mesh=set_items.puddle(road,p)
				item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(item)
		props.append(item)
	var cluster:=MultiMeshInstance3D.new()
	pieces.transform_format=MultiMesh.TRANSFORM_3D
	pieces.use_colors=true
	var model:=BoxMesh.new()
	var basic:=StandardMaterial3D.new()
	basic.vertex_color_use_as_albedo=true
	basic.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	model.material=basic
	pieces.mesh=model
	pieces.instance_count=LIMIT
	pieces.visible_instance_count=0
	cluster.multimesh=pieces
	cluster.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cluster)
	restart()


func restart() -> void:
	shoppers.reset()
	for prop:MeshInstance3D in props:
		prop.show()
	for tossed_piece:Dictionary in tossed:
		if tossed_piece.trash:
			tossed_piece.mesh.queue_free()
	tossed.clear()
	for ball:MeshInstance3D in balls:
		if ball.get_parent()!=trolley:
			ball.reparent(trolley,false)
		ball.show()
		ball.scale=Vector3.ONE
	chunks.clear()
	pieces.visible_instance_count=0
	rand.seed=27047+road.id
	clock=.0
	_scatter_clock=.0


func _dust(at:Vector3,v:Vector3,shade:Color,size:Vector3,life:float,g:=13.) -> void:
	if chunks.size()>=LIMIT:
		return
	var axis:=Vector3(rand.randf_range(-1.,1.),rand.randf_range(.2,1.),rand.randf_range(-1.,1.)).normalized()
	chunks.append({"at":at,"v":v,"g":g,"life":life,"total":life,"axis":axis,"paint":shade,"size":size,"spin":rand.randf_range(-8.,8.),"rot":rand.randf_range(0.,TAU)})


func _burst(at:Vector3,n:int,tint:Color,strength:float,gravity:=13.) -> void:
	for i:int in (n if not reduced else ceili(n*.3)):
		var vel:=Vector3(rand.randf_range(-1.,1.),rand.randf_range(.25,1.33),rand.randf_range(-1.,1.))*strength
		var hue:Color=COLORS[i%5] if tint==Color.TRANSPARENT else tint.lerp(Color.WHITE,rand.randf_range(0.,.44))
		var length:=rand.randf_range(.07,.29)
		_dust(at,vel,hue,Vector3(.048,length,.04),rand.randf_range(.36,.86),gravity)


func _fling(body:MeshInstance3D,ev:Dictionary,sim:Physics,broken:bool) -> void:
	var speed:=sim.v
	var source:Vector3=body.position
	var side:=signf((source-sim.transform().origin).dot(road.frame(ev.s).x))
	var along:=speed*rand.randf_range(.43,.87)
	var cross:=rand.randf_range(1.1,4.9)*side
	var spin:=Vector3(rand.randf_range(-1.,1.),rand.randf_range(-1.,1.),-.63).normalized()
	tossed.append({"mesh":body,"v":along,"u":cross,"s":ev.s,"x":ev.x,"y":source.y,"w":rand.randf_range(2.36,5.7),"axis":spin,"trash":broken,"ttl":2.74})


func event(ev:Dictionary,sim:Physics) -> void:
	var frame:=road.frame(ev.s)
	var at:=sim.transform().origin
	var velocity:Vector3=-frame.z*sim.v
	if ev.index>=0 and ev.type in ["crash","coin"]:
		props[ev.index].hide()
	match ev.type:
		"coin":
			var point:=props[ev.index].position
			_burst(point,12,Color("#ffc327"),3.9,6.)
			for i in 4:
				_dust(point,velocity*.59+frame.x*(i-2.)*1.7+frame.y,Color("#ffec68"),Vector3(.07,.14,.06),.54,4.)
		"bump":
			var loc:=sim.road.pos(ev.s,ev.x,1.)
			_burst(loc,27,Color("#fff4a4"),6.52,12.)
			_burst(loc,14,Color("#fb643d"),4.8,9.)
			for j:int in 5:
				var goods:=MeshInstance3D.new()
				goods.mesh=set_items.fruits[(j+ev.index)%4]
				goods.position=loc+frame*Vector3((j-2)*.18,.03*j,-.73)
				add_child(goods)
				_fling(goods,ev,sim,true)
				tossed.back().v+=sim.v*.47
				tossed.back().w+=2.66
		"loss":
			var body:MeshInstance3D=balls[ev.index]
			body.reparent(self,true)
			_fling(body,ev,sim,false)
			_burst(body.position,8,Color("#c4de43"),3.69)
		"crash":
			_burst(at+Vector3.UP*.41,22,Color("#ff833c"),5.42)
			if ev.index>=0:
				for i:int in (9 if not reduced else 4):
					var body:=MeshInstance3D.new()
					body.mesh=set_items.scraps[i%5]
					body.position=at+frame*Vector3(rand.randf_range(-.88,.88),rand.randf_range(.48,.94),-.72)
					add_child(body)
					_fling(body,ev,sim,true)
		"boost":
			_burst(at+frame.y*.32,23,Color("#3feacf"),4.22,3.)
		"land","jump":
			for sign_x:float in [-1.,1.]:
				var origin:=at+frame.x*sign_x*.29
				_burst(origin,8,Color("#e6ce9c"),2.92*ev.value,9.3)
		"splash":
			_burst(at,33,Color("#3dbdf9"),6.14,14.4)
		"finish":
			for sign_x:float in [-1.,1.]:
				for i in (66 if not reduced else 20):
					var point:=road.pos(road.length,sign_x*4.4,2.2)
					var v:=Vector3(-sign_x*rand.randf_range(2.2,6.1),rand.randf_range(1.5,7.4),rand.randf_range(-6.,5.))
					_dust(point,v,COLORS[i%5],Vector3(.108,.286,.025),rand.randf_range(1.2,2.8),5.4)


func _trail(dt:float,sim:Physics) -> void:
	if sim.v<2.9 or not sim.floor_contact or sim.finished:
		return
	var force:=maxf(sim.slip,maxf(sim.wet,maxf(sim.boost,sim.brake)))
	if force<.07:
		return
	_scatter_clock+=force*dt
	var spacing:=.081 if reduced else .024
	while _scatter_clock>spacing:
		_scatter_clock-=spacing
		var basis:=road.frame(sim.s)
		for sign_x:float in [-1.,1.]:
			var at:=sim.transform()*Vector3(.31*sign_x,.068,.58)
			var tint:=Color("#ffdf7b")
			var tail:=.23
			if sim.wet>.0:
				tint=Color("#9be9ff")
			if sim.boost>.04:
				tint=Color("#1fffe4") if rand.randf()<.77 else Color("#fffbb3")
				tail=.58
			var v:=basis*Vector3(sign_x*rand.randf_range(.52,2.),rand.randf_range(.05,2.2),rand.randf_range(1.1,4.))
			_dust(at,v,tint,Vector3(.058,tail,.05),.34,4.1)


func _advance_debris(dt:float) -> void:
	for i:int in range(tossed.size()-1,-1,-1):
		var t:Dictionary=tossed[i]
		var body:MeshInstance3D=t.mesh
		t.ttl-=dt
		if t.ttl<=.0:
			if t.trash:
				body.queue_free()
			else:
				body.hide()
			tossed.remove_at(i)
			continue
		t.w-=16.*dt
		t.y+=dt*t.w
		t.s+=dt*t.v
		t.x+=dt*t.u
		if absf(t.x)>road.span-.21:
			t.u*=-.57
			t.x=clampf(t.x,-road.span+.21,road.span-.21)
		var ground:=road.elevation(t.s,t.x)+(.084 if t.trash else .145)
		if t.y<=ground:
			t.y=ground
			t.w=absf(t.w)*.46
			t.v*=.82
			t.u*=.87
		var aim:=road.pos(t.s,t.x)
		aim.y=t.y
		body.position=body.position.lerp(aim,1.-exp(-24.*dt))
		body.rotate(t.axis,(7.+t.v*.42)*dt)
		body.scale=Vector3.ONE*maxf(.01,smoothstep(.0,.38,t.ttl))
	for i:int in range(chunks.size()-1,-1,-1):
		var p:Dictionary=chunks[i]
		p.life-=dt
		if p.life<=.0:
			chunks.remove_at(i)
			continue
		p.v.y-=dt*p.g
		p.at+=dt*p.v
		p.rot+=dt*p.spin
	for i:int in chunks.size():
		var k:Dictionary=chunks[i]
		var scale:Vector3=k.size*smoothstep(.0,.57,k.life/k.total)
		var pose:Basis=Basis(k.axis,k.rot)*Basis.from_scale(scale)
		pieces.set_instance_transform(i,Transform3D(pose,k.at))
		pieces.set_instance_color(i,k.paint)
	pieces.visible_instance_count=chunks.size()


func animate(dt:float,sim:Physics) -> void:
	clock+=dt
	shoppers.tick(dt,sim)
	trolley.transform=sim.transform()
	trolley.rig(dt,sim.v,sim.steer,sim.push,sim.brake,sim.air,sim.impact,sim.lift,sim.turn)
	for i:int in Cargo.N:
		if sim.cargo.hidden[i]==0:
			balls[i].transform=Transform3D(Basis(sim.cargo.orientation[i]),sim.cargo.position[i])
	for i:int in road.props.size():
		var spec:Dictionary=road.props[i]
		if spec.s-sim.s< -21. or spec.s-sim.s>146.:
			props[i].visible=false
			continue
		props[i].visible=not (sim.taken[i] and spec.kind in ["coin","crate"])
		if spec.kind=="coin" and absf(sim.s-spec.s)<86. and props[i].visible:
			var angle:float=clock*2.5+spec.s*.145
			var spin:=.63*sin(angle)
			var p:=road.pos(spec.s,spec.x,spec.y+.105*sin(angle*1.56))
			props[i].transform=Transform3D(road.frame(spec.s)*Basis(Vector3.UP,spin)*Basis(Vector3.BACK,sin(angle)*.112),p)
	var opacity:=clampf(1./(1.+sim.height*1.61),.15,.96)
	var shadow:=road.frame(sim.s)*Basis(Vector3.UP,-sim.pivot)*Basis.from_scale(Vector3(1.,opacity,1.))
	var foot:=road.pos(sim.s,sim.x,road.rise(sim.s,sim.x)+.039)
	blob.transform=Transform3D(shadow,foot+shadow.z*.185)
	_trail(dt,sim)
	_advance_debris(dt)

