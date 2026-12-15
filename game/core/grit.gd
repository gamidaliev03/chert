extends RefCounted

## Each burst takes one terrain sample. Solve for the exact time of impact
## within a frame, then spend its *remainder* on the reflected trajectory.
## No per-grain physics queries or piles of sleeping rigid bodies in the city.
const DOWN := Vector3.DOWN * 9.81
const TINY := .00001

static func fly(f: Dictionary, seconds: float) -> int:
	if f.rest:
		return 0
	var g := float(f.gravity)
	var p: Vector3 = f.pos
	var v: Vector3 = f.v
	var plane: Plane = f.bed
	var n := plane.normal
	var a := DOWN if g == 9.81 else Vector3.DOWN * g
	var hits := 0
	var left := seconds
	var rate := g * n.y
	while left > TINY:
		var end := p + (v + a * (.5 * left)) * left
		if rate <= .001 or plane.distance_to(end) >= 0.:
			p = end
			v += a * left
			break
		var d := maxf(.0, plane.distance_to(p))
		var up := v.dot(n)
		var root := sqrt(up * up + 2. * rate * d)
		var when := (root + up) / rate if up >= .0 else 2. * d / maxf(TINY, root - up)
		when = clampf(when, .0, left)
		p = plane.project(p + (v + a * (.5 * when)) * when)
		v += a * when
		hits += 1
		f.bounces += 1
		var lift := -v.dot(n) * float(f.elastic)
		if lift < .34 or f.bounces >= 3:
			v = Vector3.ZERO
			f.rest = true
			break
		v = v.slide(n) * float(f.glide) + n * lift
		left -= when
	f.pos = p
	f.v = v
	return hits


static func star() -> ArrayMesh:
	# Two disjoint bands and a bright centre, no overlapping coplanar faces.
	var stream := SurfaceTool.new()
	stream.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 10:
		var a := Vector3.UP.rotated(Vector3.FORWARD, PI * i / 5.) * (.5 if i % 2 == 0 else .235)
		var b := Vector3.UP.rotated(Vector3.FORWARD, PI * (i + 1) / 5.) * (.5 if i % 2 else .235)
		var ring := [a, b, b * .77, a, b * .77, a * .77]
		stream.set_color(Color(.32, .115, .047))
		for pt in ring:
			stream.add_vertex(pt)
		stream.set_color(Color.WHITE)
		stream.add_vertex(a * .77)
		stream.add_vertex(b * .77)
		stream.set_color(Color(1., 1., .88))
		stream.add_vertex(Vector3.ZERO)
	var mesh := stream.commit()
	var ink := StandardMaterial3D.new()
	ink.vertex_color_use_as_albedo = true
	ink.vertex_color_is_srgb = true
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, ink)
	return mesh
