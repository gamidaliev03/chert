extends "res://world/brod/block_mesh.gd"

## Trim, street furniture, crockery, planting and luminous fittings share a
## frontage batch. Local +Z always points out of a shop or house.
const SOLID := 32
const FLAT := 33
const SHOP := 34
const GARAGE := 35
const BRICK := 36
const PLASTER := 37
const TIMBER := 38
const CLOTH := 39
const BULB := 40
const METAL := 41
const FOLIAGE := 43
const BLOOM := 44
const TRACK := 45
const IRON := Color("#294853")
const LIGHT := Color("#f9e4c1")
const WOOD := Color("#925237")
const STONE := Color("#d7bca0")
const YELLOW := Color("#ffb853")
var bulbs: Array[Vector3] = []


func beam(a: Vector3, b: Vector3, width: float, shade: Color, height := .0, kind := SOLID) -> void:
	var direction := b-a
	if direction.length_squared()<.000001:
		return
	var save_origin := origin
	var save_rotation := rotation
	origin = world(a.lerp(b,.5))
	rotation *= Basis(Quaternion(Vector3.UP,direction.normalized()))
	var length := direction.length()
	var thick := height if height > 0. else width
	box(Vector3.ZERO,Vector3(width,length,thick),kind,shade)
	var x := Vector3.RIGHT * width * .5
	var z := Vector3.BACK * thick * .5
	var end := Vector3.DOWN * length * .5
	quad(end-x-z,end+x-z,end+x+z,end-x+z,Vector3.DOWN,kind,Vector2.ONE,shade)
	origin = save_origin
	rotation = save_rotation


func rod(a: Vector3,b: Vector3,r: float,shade: Color,kind := SOLID,sides := 8,end_r := -1.,caps := true) -> void:
	var axis := (b-a).normalized()
	if axis == Vector3.ZERO:
		return
	var right := axis.cross(Vector3.RIGHT if absf(axis.x)<.75 else Vector3.UP).normalized()
	var forward := axis.cross(right)
	var last := right
	var r2 := r if end_r < 0. else end_r
	for i in range(1,sides+1):
		var angle := i*TAU/sides
		var v := right*cos(angle)+forward*sin(angle)
		var n := ((last+v)*.5 + axis*((r-r2)/maxf(.0001,a.distance_to(b)))).normalized()
		quad(a+last*r,a+v*r,b+v*r2,b+last*r2,n,kind,Vector2.ONE,shade)
		if caps and i>sides/2 and sides%2==0:
			# Fan spanning opposite edges, two triangles at a time.
			var segment := i-sides/2
			var angle_a := (sides/2-segment)*TAU/sides
			var angle_b := (sides/2-segment+1)*TAU/sides
			var prev_mirror := right*cos(angle_b)+forward*sin(angle_b)
			var mirror := right*cos(angle_a)+forward*sin(angle_a)
			quad(a+last*r,a+v*r,a+mirror*r,a+prev_mirror*r,-axis,kind,Vector2.ONE,shade)
			quad(b+last*r2,b+v*r2,b+mirror*r2,b+prev_mirror*r2,axis,kind,Vector2.ONE,shade)
		last = v


func oval(at: Vector3, radii: Vector3, shade: Color, kind := SOLID, sides := 6) -> void:
	if kind == BULB:
		bulbs.append(world(at))
	if sides >= 8:
		_rounded(at,radii,shade,kind,sides)
		return
	var top := at + Vector3.UP*radii.y
	var bottom := at - Vector3.UP*radii.y
	var last := Vector3.RIGHT
	for i in range(1,sides+1):
		var angle := i*TAU/sides
		var v := Vector3(cos(angle),0.,sin(angle))
		var n := (v+last)*.5
		var a := at + last*radii
		var b := at + v*radii
		var inset := .34 if sides>=8 else .22
		var c := b.lerp(top,inset)
		var d := a.lerp(top,inset)
		quad(a,b,c,d,n,kind,Vector2.ONE,shade)
		quad(d,c,top,top,n+Vector3.UP,kind,Vector2.ONE,shade)
		quad(a,b,bottom,bottom,n+Vector3.DOWN,kind,Vector2.ONE,shade)
		last = v


func _rounded(at: Vector3,radii: Vector3,shade: Color,kind: int,sides: int) -> void:
	var rings := 6 if sides <= 10 else 8
	for row in rings:
		var v0 := -PI*.5+PI*float(row)/rings
		var v1 := -PI*.5+PI*float(row+1)/rings
		var last := Vector3.RIGHT
		for i in range(1,sides+1):
			var angle := TAU*float(i)/sides
			var next := Vector3(cos(angle),0.,sin(angle))
			var a := (last*cos(v0)+Vector3.UP*sin(v0))*radii
			var b := (next*cos(v0)+Vector3.UP*sin(v0))*radii
			var c := (next*cos(v1)+Vector3.UP*sin(v1))*radii
			var d := (last*cos(v1)+Vector3.UP*sin(v1))*radii
			quad(at+a,at+b,at+c,at+d,(a+b+c+d)/(radii*radii),kind,Vector2.ONE,shade)
			last = next


func lamp_post(at: Vector3, side := 1.) -> void:
	rod(at,at+Vector3.UP*.37,.124,IRON,METAL,8,.086)
	rod(at+Vector3.UP*.35,at+Vector3.UP*4.05,.069,IRON,METAL,8,.045)
	rod(at+Vector3.UP*.34,at+Vector3.UP*.40,.10,YELLOW)
	var last := at+Vector3(0,3.86,0)
	for i in range(1,9):
		var t := i/8.
		var point := at+Vector3(1.42*side*t,3.86+.47*sin(t*PI)+t*.22,0.)
		beam(last,point,.061,IRON)
		last = point
	beam(last,last+Vector3.DOWN*.23,.051,IRON)
	rod(last+Vector3.DOWN*.30,last+Vector3.DOWN*.19,.29,IRON,METAL,10,.11)
	rod(last+Vector3.DOWN*.34,last+Vector3.DOWN*.30,.29,YELLOW,SOLID,10)
	oval(last+Vector3.DOWN*.34,Vector3(.22,.17,.22),Color("#ffcd72"),BULB,10)


func string_lights(a: Vector3,b: Vector3,sag: float,count: int,bulbs := true) -> void:
	var last := a
	var shades := [Color("#ffc35b"),Color("#ffdf8a"),Color("#ff9b3f"),Color("#ffe0a2")]
	for i in range(1,count+1):
		var t := float(i)/float(count)
		var x := a.lerp(b,t)+Vector3.DOWN*sag*4.*t*(1.-t)
		beam(last,x,.018,IRON)
		last = x
		if bulbs and i<count:
			var p := x+Vector3.DOWN*(.13 if i%2 else .19)
			beam(x,p,.034,IRON)
			oval(p+Vector3.DOWN*.045,Vector3(.069,.09,.069),shades[i%4],BULB)


func flower_box(at: Vector3,width: float,shade: Color,petals: Color,high := false) -> void:
	var h := .37 if high else .17
	var depth := .54 if high else .26
	var flesh := Color("#345931")
	box(at+Vector3.UP*h*.5,Vector3(width,h,depth),PLASTER,shade)
	box(at+Vector3.UP*h,Vector3(width+.055,.044,depth+.042),SOLID,shade.lightened(.13))
	box(at+Vector3.UP*(h+.028),Vector3(width-.033,.020,depth-.034),SOLID,Color("#54412e"))
	var count := maxi(3,ceili(width/.24))
	for i in count:
		var t := (i+.5)/count
		var p := at+Vector3(width*(t-.5),h+.093+.033*sin(i*3.),.022*sin(i*4.))
		var leaf := flesh.lerp(Color("#73932a"),.43+.40*cos(i*2.5))
		var radius := .21 if high else .127
		oval(p,Vector3(radius,radius*.87,radius),leaf,FOLIAGE,6)
		var bud := p+Vector3(.062*cos(i*1.95),radius*(.71+.23*sin(i)),.063)
		var tint := petals.lightened(.14+.09*sin(i*1.41))
		_flower(bud,.072 if high else .057,i*2.13,tint)
		_flower(p+Vector3(-.056,.042,radius*.98),.051,i*1.46,petals)
		if high:
			_flower(p+Vector3(-.05,.149,-.13),.076,i*1.52,petals.lightened(.28))
		for j in 5:
			var offset := Vector3(cos(j*1.3+i),.32+.42*sin(j*1.42),sin(j*1.3+i))
			var apex := p+offset*radius*1.285
			var mid := p.lerp(apex,.66)+Vector3.UP*.086
			var side := offset.cross(Vector3.UP)*radius*.254
			quad(p,mid-side,apex,mid+side,Vector3.UP+offset,FOLIAGE,Vector2.ONE,leaf.lightened(.08*(j%4)))


func bench(at: Vector3,width := 1.9,solid := true) -> void:
	for side: int in [-1,1]:
		var p := at + Vector3.RIGHT*(width*.39*side)
		for z in [-.18,.18]:
			box(p+Vector3(.0,.22,z),Vector3(.06,.45,.065),METAL,IRON)
		beam(p+Vector3(0.,.43,-.27),p+Vector3(0.,.43,.27),.078,IRON)
		beam(p+Vector3(0.,.43,-.26),p+Vector3(0.,.91,-.32),.056,IRON)
	for i in 4:
		box(at+Vector3(0.,.47,.071*(2*i-3)),Vector3(width,.055,.124),TIMBER,WOOD.lightened(.035*i))
	for i in 3:
		box(at+Vector3(0.,.605+.132*i,-.239-.019*i),Vector3(width,.11,.054),TIMBER,WOOD.lightened(.049*i))
	if solid:
		collider(at+Vector3(0.,.36,0.),Vector3(width,.72,.55))


func canopy(at: Vector3,width: float,depth: float,col: Color,pitch := .34) -> void:
	var count := maxi(3,roundi(width/.33))
	if count%2 == 0:
		count += 1
	var step := width/count
	var span := Vector3(0.,-pitch,depth)
	var n := Vector3(0.,depth,pitch).normalized()
	for i in count:
		var a := at+Vector3.RIGHT*(step*i-width*.5)
		var b := a+Vector3.RIGHT*step
		var tint := col if i%2==0 else LIGHT
		quad(a,b,b+span,a+span,n,SOLID,Vector2.ONE,tint)
		quad(a,b,b+span,a+span,-n,SOLID,Vector2.ONE,tint.darkened(.33))
		box((a+b)*.5+span+Vector3.DOWN*.061,Vector3(step,.13,.042),SOLID,tint)
	for side: int in [-1,1]:
		var p := at + Vector3.RIGHT*side*(width*.5-.02)
		beam(p+Vector3.DOWN*.67,p+span,.042,IRON)


func sign_text(parent: Node3D,at: Vector3,caption: String,h: float,shade: Color,angle := .0,outline := 0) -> Label3D:
	var label := Label3D.new()
	label.text = caption
	label.font_size = 60
	label.pixel_size = h/46.
	label.modulate = shade
	label.outline_size = outline
	label.outline_modulate = Color("#281e1b")
	label.double_sided = false
	label.font = preload("res://ui/fonts/GolosText.ttf")
	label.visibility_range_end = 53.
	label.transform = Transform3D(rotation*Basis(Vector3.UP,angle),world(at))
	parent.add_child(label)
	return label


static func haloes(parent: Node3D,spots: Array[Vector3],size: float,material: ShaderMaterial) -> void:
	if spots.is_empty() or DisplayServer.get_name() == "headless":
		return
	var quad_mesh := QuadMesh.new()
	quad_mesh.size = Vector2.ONE
	quad_mesh.material = material
	var lights := MultiMesh.new()
	lights.transform_format = MultiMesh.TRANSFORM_3D
	lights.mesh = quad_mesh
	lights.instance_count = spots.size()
	for i in spots.size():
		lights.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),spots[i]))
	var draw := MultiMeshInstance3D.new()
	draw.name = "WarmHaloes"
	draw.add_to_group("brod_haloes")
	draw.multimesh = lights
	draw.extra_cull_margin = size
	draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(draw)


func _flower(p: Vector3,radius: float,angle: float,tint: Color) -> void:
	var n := Vector3(.4*sin(angle),.67,.78*cos(angle*.41)).normalized()
	var u := n.cross(Vector3.RIGHT).normalized()
	var v := n.cross(u)
	for i in 5:
		var a := angle+i*TAU*.2
		var ray := (u*cos(a)+v*sin(a))*radius
		var side := n.cross(ray)*.394
		var mid := p+ray*.63
		quad(p,mid-side,p+ray,mid+side,n,BLOOM,Vector2.ONE,tint.lightened(.052*(i%3)))
	var dot := p+n*.004
	u *= radius*.221
	v *= radius*.221
	quad(dot+u,dot+v,dot-u,dot-v,n,BLOOM,Vector2.ONE,YELLOW)


const NEAR := .028
const MID := .064
const FAR := .181


func _detail_levels() -> Dictionary:
	# Keep every tessellated ground patch at every range. Facades, vegetation
	# and fittings share a vertex buffer, with coarser lists of visible faces.
	if indices.size()<4000 or DisplayServer.get_name()=="headless":
		return {}
	var medium := PackedInt32Array()
	var far := PackedInt32Array()
	var close := PackedInt32Array()
	var offset := 0
	while offset < indices.size():
		if ground_ranges.has(offset):
			var end: int = ground_ranges[offset]
			var patch := indices.slice(offset,end)
			close.append_array(patch)
			medium.append_array(patch)
			far.append_array(patch)
			offset = end
			continue
		var i := indices[offset]
		var u := vertices[i+2]-vertices[i]
		var v := vertices[i+3]-vertices[i+1]
		var area_squared := u.cross(v).length_squared()*.25
		var extent := maxf(u.length_squared(),v.length_squared())
		offset += 6
		if area_squared<.000012 and extent<.16:
			continue
		var face := indices.slice(offset-6,offset)
		close.append_array(face)
		if area_squared>.00049 or extent>1.21:
			medium.append_array(face)
		if area_squared>.0225 or extent>6.76:
			far.append_array(face)
	var lods := {}
	if not close.is_empty() and close.size()<indices.size():
		lods[NEAR] = close
	if not medium.is_empty() and medium.size()<close.size():
		lods[MID] = medium
	if not far.is_empty() and far.size()<medium.size():
		lods[FAR] = far
	return lods


func _prepare_draw(draw: MeshInstance3D,lods: Dictionary) -> void:
	if not lods.has(MID):
		return
	draw.lod_bias = .68
	# Window trim and planters cast solid shadows. Their tiny bevels and
	# petals stay in the colour pass only. No normals or UVs needed here.
	var shadow := ArrayMesh.new()
	var streams := []
	streams.resize(Mesh.ARRAY_MAX)
	streams[Mesh.ARRAY_VERTEX] = vertices
	streams[Mesh.ARRAY_INDEX] = lods[MID]
	shadow.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,streams)
	var caster := MeshInstance3D.new()
	caster.name = "Silhouette"
	caster.mesh = shadow
	caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	draw.add_child(caster)
