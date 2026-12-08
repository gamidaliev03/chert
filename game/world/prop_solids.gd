extends RefCounted

# A rigid frame and unscaled collision shapes keep the web and desktop physics backends aligned.
static func segment(body: StaticBody3D, a: Vector3, b: Vector3, diameter: float) -> void:
	var delta := b - a
	var shape := CylinderShape3D.new()
	shape.radius = diameter * 0.5
	shape.height = delta.length()
	var holder := CollisionShape3D.new()
	holder.shape = shape
	holder.transform = Transform3D(Basis(Quaternion(Vector3.UP, delta.normalized())), (a + b) * 0.5)
	body.add_child(holder)

static func box(body: StaticBody3D, point: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var holder := CollisionShape3D.new()
	holder.shape = shape
	holder.transform = Transform3D(basis, point)
	body.add_child(holder)

const ROCK_SIZES := [Vector3(2.18,1.10,1.55),Vector3(1.29,.71,.95),Vector3(1.64,.89,1.19)]
const RIM := [Vector2(-.47,-.12),Vector2(-.28,-.43),Vector2(.09,-.48),Vector2(.43,-.29),
	Vector2(.5,.10),Vector2(.31,.42),Vector2(-.10,.50),Vector2(-.43,.29)]
static var _rock_visual: ArrayMesh
static var _rock_shapes := {}

static func _points() -> PackedVector3Array:
	var points := PackedVector3Array()
	for ring in [Vector3(.75,0.,0.),Vector3(1.,.35,0.),Vector3(.68,.79,-.035)]:
		for p: Vector2 in RIM:
			points.append(Vector3(p.x*ring.x+ring.z,ring.y,p.y*ring.x))
	points.append(Vector3(-.09,1.,.06))
	return points

static func rock_mesh() -> ArrayMesh:
	if _rock_visual != null:
		return _rock_visual
	var points := _points()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for i in RIM.size():
		var j := (i+1)%RIM.size()
		for k in 2:
			var a := i+8*k
			var b := j+8*k
			for index: int in [a,b,a+8,b,b+8,a+8]:
				surface.add_vertex(points[index])
		for index: int in [i+16,j+16,24]:
			surface.add_vertex(points[index])
	for k in range(1,RIM.size()-1):
		for index: int in [0,k+1,k]:
			surface.add_vertex(points[index])
	surface.generate_normals()
	surface.index()
	_rock_visual = surface.commit()
	return _rock_visual

static func rock(body: StaticBody3D, at: Vector3, yaw: float, variant: int) -> void:
	if not _rock_shapes.has(variant):
		var points := _points()
		for i in points.size():
			points[i] *= ROCK_SIZES[variant]
		var hull := ConvexPolygonShape3D.new()
		hull.points = points
		_rock_shapes[variant] = hull
	var holder := CollisionShape3D.new()
	holder.shape = _rock_shapes[variant]
	holder.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	body.add_child(holder)


static var _rock_material: ShaderMaterial

static func rock_material() -> ShaderMaterial:
	if _rock_material == null:
		_rock_material = ShaderMaterial.new()
		_rock_material.shader = preload("res://art/river_stone/limestone.gdshader")
		_rock_material.set_shader_parameter("mineral",preload("res://art/river_stone/limestone.webp"))
	return _rock_material
