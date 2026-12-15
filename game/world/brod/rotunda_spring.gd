extends RefCounted
## The foundry made a miniature sun above two copper spills. Water follows
## eight parabolic paths into an upper cup and falls back into the basin.
const B := preload("res://world/brod/urban_mesh.gd")
const WET := preload("res://world/brod/rotunda_water.gdshader")
const GOLD := Color("#efb446")
const LIGHT := Color("#ffe9a7")
const BRONZE := Color("#945833")
const INK := Color("#193d48")
const ENAMEL := Color("#137879")
const SEA := Color("#379f9c")
const STONE := Color("#efd2a1")
const WATER := .395
const TOP := 1.232
const STEPS := 40
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _flow := PackedVector2Array()
var _kind := PackedVector2Array()
var _faces := PackedInt32Array()


func build(host: Node3D, b: B) -> ShaderMaterial:
	b.frame(Vector3.ZERO)
	_basin(b)
	_pillar(b)
	_equinox(b)
	_pool(2.067,WATER,0)
	_pool(.665,TOP,1)
	for i in 8:
		var a := i*TAU/8.
		var r := Vector3(cos(a),.0,sin(a))
		var place := r*1.947+Vector3.UP*.494
		# Each stream starts in a bronze nozzle, clear of the stone lip.
		var toe := place+Vector3.DOWN*.145
		b.rod(toe,place,.071,INK,B.METAL,8,.055)
		var throat := place+Vector3.UP*.061-r*.027
		b.rod(place,throat,.056,GOLD,B.METAL,8,.048)
		_jet(r,throat,a)
		_overflow(r,a)
		for k in 3:
			_spray(r*1.079+Vector3.UP*WATER,a+k*2.091,.008+.004*float(k%2),.17*k)
			if k<2:
				_spray(r*.558+Vector3.UP*TOP,a*2.44+k*1.22,.008,.3*k)
	return _finish(host)


func _solid(b: B, low: float, high: float, radius: float, label: String) -> void:
	var hull := CylinderShape3D.new()
	hull.radius = radius
	hull.height = high-low
	var shape := CollisionShape3D.new()
	shape.name = label
	shape.shape = hull
	shape.position.y = (high+low)*.5
	b.body.add_child(shape)


func _basin(b: B) -> void:
	# The walker can climb the rim and wade in the water. The collision
	# mesh describes both faces of the hollow edge, not a lid over the pool.
	b.rod(Vector3.ZERO,Vector3.UP*.142,2.283,ENAMEL,B.PLASTER,STEPS,2.28)
	_solid(b,.0,.142,2.28,"Basin floor")
	b.rod(Vector3.ZERO,Vector3.UP*.093,2.338,INK,B.PLASTER,STEPS,2.325,false)
	b.rod(Vector3.UP*.089,Vector3.UP*.147,2.325,STONE,B.PLASTER,STEPS,2.245,false)
	b.rod(Vector3.UP*.143,Vector3.UP*.186,2.245,GOLD,B.METAL,STEPS,2.235,false)
	b.rod(Vector3.UP*.183,Vector3.UP*.39,2.23,ENAMEL,B.PLASTER,STEPS,2.244,false)
	b.rod(Vector3.UP*.377,Vector3.UP*.422,2.245,GOLD,B.METAL,STEPS,2.299,false)
	b.rod(Vector3.UP*.41,Vector3.UP*.489,2.31,STONE,B.PLASTER,STEPS,2.331,false)
	b.rod(Vector3.UP*.488,Vector3.UP*.521,2.332,STONE.lightened(.13),B.PLASTER,STEPS,2.29,false)
	var faces := PackedVector3Array()
	for i in STEPS:
		var a := float(i)*TAU/STEPS
		var count := TAU/STEPS
		var prev := Vector3(cos(a),.0,sin(a))
		var next := Vector3(cos(a+count),.0,sin(a+count))
		var up := Vector3.UP*.522
		var stone := STONE.lightened(.01+.074*sin(i*1.45))
		b.quad(prev*2.291+up,next*2.291+up,next*2.036+up,prev*2.036+up,Vector3.UP,
			B.PLASTER,Vector2.ONE,stone)
		b.quad(prev*2.037+up,next*2.037+up,next*2.037+Vector3.UP*.14,prev*2.037+Vector3.UP*.14,
			-prev-next,B.PLASTER,Vector2.ONE,SEA)
		# Narrow radial joints between individual limestone copings.
		var edge := Vector3(-prev.z,.0,prev.x)*.0057
		b.quad(prev*2.288+up+Vector3.UP*.001,prev*2.288+up+Vector3.UP*.001+edge,
			prev*2.039+up+Vector3.UP*.001+edge,prev*2.039+up+Vector3.UP*.001,
			Vector3.UP,B.SOLID,Vector2.ONE,Color("#917655"))
		var tint := GOLD if i%5==0 else SEA
		var mid := (prev+next).normalized()
		var tangent := Vector3(-mid.z,.0,mid.x)*.083
		var rhombus := mid*2.247+Vector3.UP*.283
		b.quad(rhombus+tangent,rhombus+Vector3.UP*.078,rhombus-tangent,rhombus-Vector3.UP*.078,
			mid,B.METAL,Vector2.ONE,tint)
		var inner := prev*2.034+up
		var rim := prev*2.316+up
		var rim_next := next*2.316+up
		var inner_next := next*2.034+up
		var depth := Vector3.DOWN*.511
		faces.append_array(PackedVector3Array([inner,rim,rim_next,inner,rim_next,inner_next,
			rim,rim+depth,rim_next+depth,rim,rim_next+depth,rim_next,
			inner,inner_next,inner_next+depth,inner,inner_next+depth,inner+depth]))
	var rim_shape := ConcavePolygonShape3D.new()
	rim_shape.set_faces(faces)
	rim_shape.backface_collision = true
	var collision := CollisionShape3D.new()
	collision.name = "Hollow stone coping"
	collision.shape = rim_shape
	b.body.add_child(collision)


func _pillar(b: B) -> void:
	b.rod(Vector3.UP*.14,Vector3.UP*.467,.46,INK,B.PLASTER,20,.42)
	b.rod(Vector3.UP*.455,Vector3.UP*.51,.425,GOLD,B.METAL,20,.372)
	b.rod(Vector3.UP*.51,Vector3.UP*.876,.365,ENAMEL,B.METAL,18,.209)
	b.rod(Vector3.UP*.846,Vector3.UP*.921,.247,GOLD,B.METAL,18,.251)
	b.rod(Vector3.UP*.91,Vector3.UP*1.038,.25,SEA,B.METAL,24,.532)
	b.rod(Vector3.UP*1.03,Vector3.UP*1.171,.531,ENAMEL,B.METAL,24,.718)
	b.rod(Vector3.UP*1.167,Vector3.UP*1.229,.715,GOLD,B.METAL,24,.731)
	b.rod(Vector3.UP*1.227,Vector3.UP*1.229,.685,SEA,B.SOLID,24)
	for i in 8:
		var a := TAU*(i+.5)/8.
		var dir := Vector3(cos(a),.0,sin(a))
		b.rod(dir*.327+Vector3.UP*.53,dir*.199+Vector3.UP*.857,.043,GOLD,B.METAL,6,.026,false)
		b.oval(dir*.659+Vector3.UP*1.149,Vector3(.065,.075,.065),LIGHT,B.BULB,6)
	_solid(b,.14,.903,.358,"Pedestal")
	_solid(b,.903,1.054,.461,"Cup stem")
	_solid(b,1.054,TOP,.695,"Copper cup")


func _equinox(b: B) -> void:
	# The sculpture faces the southern gate and the two municipal desks.
	b.rod(Vector3.UP*1.195,Vector3.UP*1.418,.243,BRONZE,B.METAL,12,.192)
	b.rod(Vector3.UP*1.406,Vector3.UP*1.483,.219,GOLD,B.METAL,12,.223)
	var p := Vector3.UP*2.272
	b.oval(p,Vector3(.355,.355,.355),Color("#c8782c"),B.BULB,12)
	for k in 24:
		var a := TAU*k/24.
		var dir := Vector3(cos(a),sin(a),0.)
		var mid := Vector3(cos(a+PI/24.),sin(a+PI/24.),0.)
		var next := Vector3(cos(a+PI/12.),sin(a+PI/12.),0.)
		b.rod(p+dir*.415,p+next*.415,.041,GOLD,B.METAL,6,.041,false)
		b.rod(p+dir*.812,p+next*.812,.031,ENAMEL,B.METAL,6,.031,false)
		var tip := p+mid*(.785 if k%2 else .626)
		for z: float in [-1.,1.]:
			var ridge := p+mid*.531+Vector3.BACK*.054*z
			var normal := Vector3.BACK*z
			b.quad(p+dir*.411,tip,ridge,ridge,normal-.31*mid,B.METAL,Vector2.ONE,GOLD)
			b.quad(p+next*.411,tip,ridge,ridge,normal+.21*mid,B.METAL,Vector2.ONE,BRONZE.lightened(.166))
		if k%6==0:
			b.oval(p+dir*.812,Vector3.ONE*.056,GOLD,B.METAL,6)
	# The tilted brass orbit is riveted to the upper and lower sockets.
	# In front view neither brace runs across the face of the sun.
	for side: float in [-1.,1.]:
		var start := Vector3.UP*1.461
		for i in 10:
			var t := (i+1)*PI/10.
			var end := Vector3(side*.716*sin(t),2.272-.811*cos(t),-side*.382*sin(t))
			b.rod(start,end,.027,GOLD,B.METAL,6,.027,false)
			start = end
	_solid(b,TOP,1.491,.217,"Sundial foot")
	var disk := CylinderShape3D.new()
	disk.radius = .812
	disk.height = .217
	var crest := CollisionShape3D.new()
	crest.name = "Sun"
	crest.shape = disk
	crest.position = p
	crest.rotation.x = PI*.5
	b.body.add_child(crest)
	var ball := SphereShape3D.new()
	ball.radius = .36
	var orb := CollisionShape3D.new()
	orb.name = "Solar orb"
	orb.position = p
	orb.shape = ball
	b.body.add_child(orb)


func _section(at: Vector3, normal: Vector3, stream: Vector2, kind: float, seed_angle: float) -> void:
	_points.append(at)
	_normals.append(normal)
	_flow.append(stream)
	_kind.append(Vector2(kind,seed_angle))


func _join(a: int, b: int, c: int, d: int) -> void:
	_faces.append_array(PackedInt32Array([a,b,c,c,d,a]))


func _pool(radius: float, y: float, index: int) -> void:
	var source := _points.size()
	_section(Vector3.UP*y,Vector3.UP,Vector2.ZERO,index,.0)
	for i in STEPS:
		var a := i*TAU/STEPS
		var r := Vector3(cos(a),.0,sin(a))
		_section(r*radius+Vector3.UP*y,Vector3.UP,Vector2.ZERO,index,.0)
		_faces.append_array(PackedInt32Array([source,source+1+i,source+1+(i+1)%STEPS]))


func _jet(dir: Vector3, source: Vector3, heading: float) -> void:
	var finish := dir*.561+Vector3.UP*TOP
	var across := dir.cross(Vector3.UP)
	# Horizontal speed is constant. The vertical derivative rotates the
	# jet's elliptical cross section through the apex, keeping its width.
	for i in 15:
		var t := i/14.
		var point := source.lerp(finish,t)+Vector3.UP*(4.04*t*(1.-t))
		var up := across.cross(finish-source+Vector3.UP*4.04*(1.-2.*t)).normalized()
		var width := .034-.012*t
		var root := _points.size()
		for j in 4:
			var a := TAU*j/4.
			var face := across*cos(a)+up*sin(a)
			_section(point+face*width,face,Vector2(t,.51+.48*cos(a)),2.,heading)
			if i>0:
				var next := (j+1)%4
				_join(root+j-4,root+next-4,root+next,root+j)


func _overflow(dir: Vector3, heading: float) -> void:
	var across := dir.cross(Vector3.UP)
	for i in 9:
		var t := i/8.
		var p := dir*(.65+.429*t)+Vector3.UP*(TOP+.014*(1.-t)-(TOP-WATER)*t*t)
		var normal := (dir*(TOP-WATER)*2.*t+Vector3.UP*.429).normalized()
		var root := _points.size()
		for k in 3:
			var transverse := (k-1)*(.079-.036*sin(t*PI))
			_section(p+across*transverse-normal*absf(transverse)*.21,
				(normal+across*transverse*3.).normalized(),Vector2(t,absf(k-1.)),3.,heading)
			if i>0 and k<2:
				_join(root+k-3,root+k-2,root+k+1,root+k)


func _spray(p: Vector3, a: float, radius: float, offset: float) -> void:
	var root := _points.size()
	for v: Vector3 in [Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD,Vector3.UP*1.85,Vector3.DOWN*1.85]:
		_section(p+v*radius,v.normalized(),Vector2(offset,.0),4.,a)
	for k in 4:
		_join(root+k,root+4,root+(k+1)%4,root+5)


func _finish(host: Node3D) -> ShaderMaterial:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_TEX_UV] = _flow
	arrays[Mesh.ARRAY_TEX_UV2] = _kind
	arrays[Mesh.ARRAY_INDEX] = _faces
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var material := ShaderMaterial.new()
	material.shader = WET
	var jets := MeshInstance3D.new()
	jets.name = "Eight jets"
	jets.mesh = mesh
	jets.material_override = material
	jets.extra_cull_margin = .237
	jets.visibility_range_end = 96.
	jets.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(jets)
	return material

