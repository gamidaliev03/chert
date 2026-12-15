extends "res://world/brod/urban_mesh.gd"
## Static sections share the same physics body as their visual batch. Distant
## and near sections can be culled independently without losing the solids.
const CREAM := Color("#ffebbe")
const OCHRE := Color("#f4b440")
const CHARCOAL := Color("#243947")
const SEA := Color("#167b7b")
const RED := Color("#ca4228")
const PALE := Color("#f7efe1")
const INK := Color("#26323b")

# Fixed winding, no transient PackedVector3Array per face. This is the hot
# path when an incoming coach streams its first street.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, tile: int, repeat: Vector2, tint: Color, luminous := 0., walk := false) -> void:
	var offset := vertices.size()
	var n := (rotation * normal).normalized()
	var reverse := (c-a).cross(d-b).dot(normal) > .0
	vertices.append(origin+rotation*a)
	vertices.append(origin+rotation*b)
	vertices.append(origin+rotation*c)
	vertices.append(origin+rotation*d)
	var info := Vector2(tile,luminous)
	for i in 4:
		normals.append(n)
		colors.append(tint)
		uv2.append(info)
	var high := repeat-Vector2(.0001,.0001)
	uv.append(Vector2(0,high.y))
	uv.append(high)
	uv.append(Vector2(high.x,0))
	uv.append(Vector2.ZERO)
	var k := offset+2 if reverse else offset+1
	var t := offset+1 if reverse else offset+2
	indices.append(offset)
	indices.append(k)
	indices.append(t)
	indices.append(offset)
	indices.append(offset+3 if reverse else offset+2)
	indices.append(offset+2 if reverse else offset+3)
	if walk:
		for i in range(indices.size()-6,indices.size()):
			walk_faces.append(vertices[indices[i]])


func open_box(center: Vector3, size: Vector3, tile: int, tint: Color) -> void:
	# Include the underside of a projecting canopy, balcony or roof.
	box(center,size,tile,tint)
	var edge := center-Vector3.UP*size.y*.5
	var x := Vector3.RIGHT*size.x*.5
	var z := Vector3.BACK*size.z*.5
	quad(edge-x-z,edge+x-z,edge+x+z,edge-x+z,Vector3.DOWN,tile,Vector2.ONE,tint.darkened(.21))


func word(host: Node3D, at: Vector3, title: String, height: float, width: float, color := CREAM, distance := 43., yaw := .0) -> Label3D:
	var label := sign_text(host,at,title,height,color,yaw)
	var span := label.font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,label.font_size).x
	label.pixel_size = minf(label.pixel_size,width/maxf(span,1.))
	label.visibility_range_end = distance
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return label


func _detail_levels() -> Dictionary:
	return {}


func publish(host: Node3D, id: String, material: Material, distance: float, shadows := true) -> void:
	if not indices.is_empty():
		flush_draw(host,material,id,shadows)
		var draw := host.get_child(-1) as MeshInstance3D
		draw.visibility_range_end = distance
		draw.visibility_range_end_margin = 4.
	finish(host,material)
	if is_instance_valid(body):
		body.name = id+"Solid"
		body.add_to_group("town_solids")
