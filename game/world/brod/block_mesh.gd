extends RefCounted

# All coordinates in one streamed tile share one mesh, one material and one static body.
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
var ground_ranges := {}
var walk_faces := PackedVector3Array()
var body := StaticBody3D.new()
var origin := Vector3.ZERO
var rotation := Basis.IDENTITY

func frame(at: Vector3, angle := 0.0) -> void:
	origin = at
	rotation = Basis(Vector3.UP, angle)

func world(p: Vector3) -> Vector3:
	return origin + rotation * p

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, tile: int, repeat: Vector2, tint: Color, luminous := 0.0, walk := false) -> void:
	var offset := vertices.size()
	var norm := (rotation * normal).normalized()
	var ps := PackedVector3Array([world(a),world(b),world(c),world(d)])
	for v in ps:
		vertices.append(v)
		normals.append(norm)
		uv2.append(Vector2(tile,luminous))
		colors.append(tint)
	var hi := repeat - Vector2(.0001,.0001)
	uv.append_array(PackedVector2Array([Vector2(0,hi.y),hi,Vector2(hi.x,0),Vector2.ZERO]))
	var reverse := (ps[2]-ps[0]).cross(ps[3]-ps[1]).dot(norm) > 0
	for i: int in ([0,2,1,0,3,2] if reverse else [0,1,2,0,2,3]):
		indices.append(offset+i)
		if walk:
			walk_faces.append(ps[i])

func ground(polygon: PackedVector3Array, tile: int, tint: Color, collision: bool,source: Vector2,flank: Vector2) -> void:
	var start := vertices.size()
	var offset := indices.size()
	for point in polygon:
		vertices.append(point)
		normals.append(Vector3.UP)
		uv.append(Vector2(point.x,point.z)*.39)
		var lane := (Vector2(point.x,point.z)-source).dot(flank)/flank.length_squared() if tile==25 else 0.0
		uv2.append(Vector2(tile,lane))
		colors.append(tint)
	for i in range(1,polygon.size()-1):
		var cross := (polygon[i]-polygon[0]).cross(polygon[i+1]-polygon[0]).y
		if absf(cross)<.00001:
			continue
		for index: int in [0,i,i+1] if cross<0.0 else [0,i+1,i]:
			indices.append(start+index)
			if collision:
				walk_faces.append(polygon[index])
	if offset < indices.size():
		ground_ranges[offset] = indices.size()

func box(center: Vector3, size: Vector3, tile: int, tint: Color, scale_uv := 2.3, solid := false) -> void:
	var lo := center-size*.5
	var hi := center+size*.5
	var end := Vector2(size.x,size.y)/scale_uv
	var side := Vector2(size.z,size.y)/scale_uv
	quad(Vector3(lo.x,lo.y,lo.z),Vector3(hi.x,lo.y,lo.z),Vector3(hi.x,hi.y,lo.z),Vector3(lo.x,hi.y,lo.z),Vector3.FORWARD,tile,end,tint)
	quad(Vector3(hi.x,lo.y,hi.z),Vector3(lo.x,lo.y,hi.z),Vector3(lo.x,hi.y,hi.z),Vector3(hi.x,hi.y,hi.z),Vector3.BACK,tile,end,tint)
	quad(Vector3(lo.x,lo.y,hi.z),Vector3(lo.x,lo.y,lo.z),Vector3(lo.x,hi.y,lo.z),Vector3(lo.x,hi.y,hi.z),Vector3.LEFT,tile,side,tint)
	quad(Vector3(hi.x,lo.y,lo.z),Vector3(hi.x,lo.y,hi.z),Vector3(hi.x,hi.y,hi.z),Vector3(hi.x,hi.y,lo.z),Vector3.RIGHT,tile,side,tint)
	quad(Vector3(lo.x,hi.y,lo.z),Vector3(hi.x,hi.y,lo.z),Vector3(hi.x,hi.y,hi.z),Vector3(lo.x,hi.y,hi.z),Vector3.UP,tile,Vector2(size.x,size.z)/scale_uv,tint)
	if solid:
		collider(center,size)

func collider(center: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var holder := CollisionShape3D.new()
	holder.shape = shape
	holder.transform = Transform3D(rotation,world(center))
	body.add_child(holder)

func panel(x: float,y: float,z: float,w: float,h: float,tile: int,tint: Color,face := -1,lit := 0.0) -> void:
	var half := w*.5 * face
	quad(Vector3(x-half,y,z),Vector3(x+half,y,z),Vector3(x+half,y+h,z),Vector3(x-half,y+h,z),Vector3(0,0,face),tile,Vector2.ONE,tint,lit)

func _detail_levels() -> Dictionary:
	return {}


func _prepare_draw(_draw: MeshInstance3D,_lods: Dictionary) -> void:
	pass


# Visual sections can be culled independently. They continue to share the
# original collision body, path faces and order of physical shapes.
func flush_draw(parent: Node3D,material: Material,label: String,shadow := true) -> void:
	if indices.is_empty():
		return
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=vertices
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_COLOR]=colors
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_TEX_UV2]=uv2
	a[Mesh.ARRAY_INDEX]=indices
	var mesh := ArrayMesh.new()
	var lods := _detail_levels()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],lods)
	mesh.surface_set_material(0,material)
	var draw := MeshInstance3D.new()
	draw.name = label
	draw.mesh = mesh
	if shadow:
		_prepare_draw(draw,lods)
	else:
		draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(draw)
	vertices.clear()
	normals.clear()
	colors.clear()
	uv.clear()
	uv2.clear()
	indices.clear()
	ground_ranges.clear()


func finish(parent: Node3D, material: Material) -> void:
	flush_draw(parent,material,"BrodFrontages")
	if not walk_faces.is_empty():
		var path := ConcavePolygonShape3D.new()
		path.set_faces(walk_faces)
		var shape := CollisionShape3D.new()
		shape.shape = path
		body.add_child(shape)
	if body.get_child_count() == 0:
		body.free()
	else:
		body.name = "BrodStreetCollision"
		parent.add_child(body)
