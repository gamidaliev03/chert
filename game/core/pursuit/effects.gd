extends Node3D
## Bounded particle pools. The world-space tyre prints keep their own
## sampled pitch at either bridge height, even as the player changes view.
const Race:=preload("race.gd")
const A:=preload("atelier.gd")
const Road:=A.Road
const PRINTS:=128
const CLOUDS:=92
const BEADS:=266
const COLORS:=[A.VERMILION,A.GOLD,A.LEAF,A.ROSE,A.PETROL,A.MILK]
var road:Road
var _clouds:MultiMesh
var _streaks:MultiMesh
var _beads:MultiMesh
var _mist:Array[Dictionary]=[]
var _bits:Array[Dictionary]=[]
var _prints:Array[Dictionary]=[]
var _last:=Vector3.INF
var _last_heading:=.0
var _rng:=RandomNumberGenerator.new()
var _wait:=.0
var _quiet:=false
var _budget:=false


func build(stock:A,reduced:bool,low:bool) -> void:
	name="RoadSpray"
	road=stock.road
	_rng.seed=439615
	_quiet=reduced
	_budget=low
	var mist:=ShaderMaterial.new()
	mist.shader=preload("mist.gdshader")
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE
	quad.material=mist
	_clouds=_pool(quad,CLOUDS,"Mist")
	var paint:=StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo=true
	paint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var plane:=PlaneMesh.new()
	plane.size=Vector2.ONE
	plane.material=paint
	_streaks=_pool(plane,PRINTS,"Rubber")
	var shell:=StandardMaterial3D.new()
	shell.vertex_color_use_as_albedo=true
	shell.roughness=.34
	shell.metallic=.108
	var pellet:=SphereMesh.new()
	pellet.radius=.5
	pellet.height=1.
	pellet.radial_segments=5
	pellet.rings=2
	pellet.material=shell
	_beads=_pool(pellet,BEADS,"Produce")


func _pool(mesh:Mesh,capacity:int,label:String) -> MultiMesh:
	var data:=MultiMesh.new()
	data.transform_format=MultiMesh.TRANSFORM_3D
	data.use_colors=true
	data.mesh=mesh
	data.instance_count=capacity
	data.visible_instance_count=0
	var draw:=MultiMeshInstance3D.new()
	draw.name=label
	draw.multimesh=data
	draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(draw)
	return data


func reset() -> void:
	_mist.clear()
	_bits.clear()
	_prints.clear()
	_last=Vector3.INF
	_wait=.0
	for batch:MultiMesh in [_clouds,_beads,_streaks]:
		batch.visible_instance_count=0


func _puff(p:Vector3,v:Vector3,duration:float,size:float,color:Color) -> void:
	if _mist.size()>=CLOUDS:
		_mist.pop_front()
	_mist.append({"p":p,"v":v,"left":duration,"full":duration,"size":size,"paint":color})


func _bead(p:Vector3,v:Vector3,size:Vector3,paint:Color,duration:float,ground:float,
		gravity:float=13.) -> void:
	if _bits.size()>=BEADS:
		return
	_bits.append({"p":p,"v":v,"scale":size,"paint":paint,"left":duration,"height":ground,
			"gravity":gravity,"rot":_rng.randf_range(-PI,PI),"spin":_rng.randf_range(-10.,10.)})


func react(race:Race,event:Dictionary) -> void:
	var hero:=race.hero
	var floor:=road.height(hero.s,hero.x)
	var pos:=Road.to3(hero.p,floor)
	var f:=Road.to3(Road.forward(hero.yaw))
	var right:=Road.to3(Road.right(hero.yaw))
	var count:=16 if _budget else 32
	if _quiet:
		count=7
	match event.event:
		"crate":
			var spec:Array=Race.BOXES[event.index]
			var p:=road.pos(spec[0],spec[1],.599)
			var fruit:bool=spec[2]==1
			for i in (count if fruit else count/2):
				var v:=f*_rng.randf_range(4.,11.)+right*_rng.randf_range(-7.,7.)+Vector3.UP*_rng.randf_range(1.,7.)
				var scale:=Vector3.ONE*_rng.randf_range(.153,.333) if fruit else Vector3(.11,.07,.36)
				var tint:Color=COLORS[i%3] if fruit else A.VERMILION if i%2 else A.MILK
				_bead(p,v,scale,tint,1.534,floor)
			for i in 5:
				_puff(p,f*3.+right*_rng.randf_range(-2.,2.)+Vector3.UP*i*.447,.611,1.433,Color(1.,.664,.284,.47))
		"hit":
			var p:=pos-Road.to3(event.normal)*.793+Vector3.UP*.461
			for i in count/2:
				var v:=f*_rng.randf_range(.0,7.)+right*_rng.randf_range(-4.,4.)+Vector3.UP*_rng.randf_range(1.,4.)
				_bead(p,v,Vector3(.046,.039,.211),A.GOLD if i%2 else A.MILK,.412,floor)
			_puff(p,Vector3.UP*.791,.439,1.916,Color(.88,.75,.61,.71))
		"boost":
			for i in count/2:
				var dir:=1. if i%2==0 else -1.
				var v:=-f*_rng.randf_range(1.,4.)+right*dir*_rng.randf_range(.12,1.93)+Vector3.UP*_rng.randf_range(.04,1.119)
				_puff(pos-f*1.918+right*dir*.648+Vector3.UP*.26,v,.371,.776,Color(.43,.99,.892,.532))
		"signal","check","won":
			var win:bool=event.event=="won"
			var parry:bool=event.event=="signal"
			var base:=pos+f*7.41
			if parry:
				var s:float=Road.FRIENDS[event.index]
				base=road.pos(s,road.side_at(event.index,hero.s,hero.x)*(road.width(s)+.91))
			for i in (count*(3 if win else 1)):
				var dir:=1. if i%2==0 else -1.
				var offset:=right*dir*(.217 if parry else 4.913)
				var v:=-right*dir*_rng.randf_range(.481,5.239)+f*_rng.randf_range(-2.,8.)+Vector3.UP*_rng.randf_range(2.433,7.)
				_bead(base+offset+Vector3.UP*1.587,v,Vector3(.063,.042,.248),COLORS[i%6],1.952,base.y,7.529)


func _wheels(race:Race,dt:float) -> void:
	var car:=race.hero
	var speed:=absf(car.speed)
	var p:=Road.to3(car.p,road.height(car.s,car.x))
	var f:=Road.to3(Road.forward(car.yaw))
	var r:=Road.to3(Road.right(car.yaw))
	var axle:=p-f*1.14
	_wait-=dt
	if _wait<=.0 and speed>4.:
		_wait=.052 if _budget else .033
		for side:int in [-1,1]:
			var wheel:=axle+r*side*.796+Vector3.UP*.137
			if car.wet:
				_puff(wheel,r*side*1.29+Vector3.UP*.756,.535,1.113,Color(.712,.872,.994,.613))
				for i in (3 if _quiet else 10):
					var v:=r*side*_rng.randf_range(.437,3.689)+Vector3.UP*_rng.randf_range(.564,4.148)-f*_rng.randf_range(.13,2.535)
					_bead(wheel,v,Vector3.ONE*_rng.randf_range(.031,.091),Color("#d1ecfb") if i%3 else Color("#ffe9be"),.609,p.y)
			elif car.skid>.311:
				_puff(wheel,r*side*.931+Vector3.UP*_rng.randf_range(.45,1.44),.712,1.554,Color(.763,.721,.626,.733*car.skid))
			elif car.burn>.0 and not _quiet:
				_puff(wheel-f*.716,Vector3.UP*.219-f*3.132,.29,.661,Color(.194,.879,.937,.384))
	if _last.is_finite() and _last.distance_to(axle)<3.67 and speed>3.1:
		var wet:=car.wet
		var smoke:=car.skid>.463 or car.sliding or car.braking
		if wet or smoke:
			for side:int in [-1,1]:
				var a:=_last+Road.to3(Road.right(_last_heading))*side*.792
				var b:=axle+r*side*.792
				var mid:=(a+b)*.5
				var lift:=road.height(car.s-1.14,car.x)-p.y
				mid.y+=lift+.028
				var diff:=b-a
				var line_len:=diff.length()
				if line_len<.02:
					continue
				var transform:=Basis.looking_at(diff.normalized(),Vector3.UP)*Basis.from_scale(Vector3(.193,1.,line_len+.047))
				if _prints.size()>=PRINTS:
					_prints.pop_front()
				_prints.append({"pose":Transform3D(transform,mid),"left":2.07,"shade":Color("#36576a") if wet else Color("#11121a")})
	_last=axle
	_last_heading=car.yaw


func advance(race:Race,dt:float,live:bool) -> void:
	if live:
		_wheels(race,dt)
	var count:=0
	for i in range(_mist.size()-1,-1,-1):
		var cloud:Dictionary=_mist[i]
		cloud.left-=dt
		if cloud.left<=.0:
			_mist.remove_at(i)
			continue
		cloud.p+=cloud.v*dt
		var fraction:float=cloud.left/cloud.full
		var size:float=cloud.size*(1.41-fraction)
		var scale:=Vector3(size*1.324,size,1.)
		var color:Color=cloud.paint
		color.a*=fraction
		_clouds.set_instance_transform(count,Transform3D(Basis.from_scale(scale),cloud.p))
		_clouds.set_instance_color(count,color)
		count+=1
	_clouds.visible_instance_count=count
	count=0
	for i in range(_bits.size()-1,-1,-1):
		var bead:Dictionary=_bits[i]
		bead.left-=dt
		if bead.left<=.0:
			_bits.remove_at(i)
			continue
		bead.p+=bead.v*dt
		bead.v.y-=dt*bead.gravity
		if bead.p.y<bead.height+.06:
			bead.p.y=bead.height+.061
			bead.v.y=absf(bead.v.y)*.458
			bead.v*=.823
		bead.rot+=bead.spin*dt
		var spin:=Basis(Vector3(1.,.623,.973).normalized(),bead.rot)
		var scale:Vector3=bead.scale*minf(1.,bead.left*5.)
		_beads.set_instance_transform(count,Transform3D(spin*Basis.from_scale(scale),bead.p))
		_beads.set_instance_color(count,bead.paint)
		count+=1
	_beads.visible_instance_count=count
	count=0
	for i in range(_prints.size()-1,-1,-1):
		var trail:Dictionary=_prints[i]
		trail.left-=dt
		if trail.left<=.0:
			_prints.remove_at(i)
			continue
		var color:Color=trail.shade
		color.a=minf(.57,trail.left*.379)
		_streaks.set_instance_transform(count,trail.pose)
		_streaks.set_instance_color(count,color)
		count+=1
	_streaks.visible_instance_count=count

