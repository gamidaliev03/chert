extends Node3D
# One multimesh for every ballot, wake, coupon and ribbon on the square.
const K := preload("res://core/council/kit.gd")
const Ground := preload("res://core/collectors/ground.gdshader")
const CAP := 228
var data: MultiMesh
var items: Array[Dictionary] = []
var random := RandomNumberGenerator.new()
var calm := false
var wet := false
var rain: MultiMesh
var falling := PackedVector3Array()


static func disc(parent: Node3D, width: float, color: Color, edge := 1., shape := 1, size_y := .0, shade := .0) -> MeshInstance3D:
	var mark := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(width, size_y if size_y>.0 else width)
	var ink := ShaderMaterial.new()
	ink.shader = Ground
	ink.set_shader_parameter("shape",shape)
	ink.set_shader_parameter("hue",color)
	ink.set_shader_parameter("amount",edge)
	ink.set_shader_parameter("shadow",shade)
	mark.mesh = plane
	mark.material_override = ink
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mark)
	mark.position.y = .026
	return mark


static func shadow(parent: Node3D, width: float, length: float, shade := .53) -> MeshInstance3D:
	var contact := disc(parent,width,K.INK,.0,0,length,shade)
	contact.position.y = .022
	return contact


static func glow(mark: MeshInstance3D, clock: float, tune := .0, hue := Color.TRANSPARENT) -> void:
	mark.material_override.set_shader_parameter("spin",clock)
	mark.material_override.set_shader_parameter("strength",tune)
	if hue.a>.0:
		mark.material_override.set_shader_parameter("hue",hue)


func _batch(limit: int, alpha: bool) -> MultiMesh:
	var array := MultiMesh.new()
	var shard := BoxMesh.new()
	shard.size = Vector3.ONE
	var ink := StandardMaterial3D.new()
	ink.vertex_color_use_as_albedo = true
	if alpha:
		ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shard.material = ink
	array.transform_format = MultiMesh.TRANSFORM_3D
	array.use_colors = true
	array.instance_count = limit
	array.visible_instance_count = 0
	array.mesh = shard
	var holder := MultiMeshInstance3D.new()
	holder.multimesh = array
	holder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(holder)
	return array


func build(reduced: bool, rainstorm := false) -> void:
	random.seed = 147
	calm = reduced
	data = _batch(CAP,false)
	wet = rainstorm
	if wet:
		var count := 42 if calm else 185
		rain = _batch(count,true)
		for i in count:
			falling.append(Vector3(random.randf_range(-10.,10.),random.randf_range(.0,11.),random.randf_range(-7.,5.)))
			rain.set_instance_color(i,Color(.71,.88,1.,random.randf_range(.18,.38)))
		rain.visible_instance_count = count


func spray(origin: Vector3, hue: Color, count: int, style := "burst", speed := 1.) -> void:
	if calm:
		count = mini(9,count)
	for i in mini(count,CAP-items.size()):
		var direction := random.randf_range(.0,TAU)
		var wide := random.randf_range(.59,3.67)*speed
		var life := random.randf_range(.31,.76)
		var velocity := Vector3(cos(direction)*wide,random.randf_range(1.,4.06),sin(direction)*wide)
		var tint := hue if i%3 else K.WHITE
		var scale_rot := Vector3(.074,.024,.036)
		var acceleration := 11.
		if style in ["firework","paper"]:
			life *= 3.46
			scale_rot = Vector3(.09,.01,.189)
			acceleration = 7.42
			velocity.y = random.randf_range(4.,7.8)
			tint = K.PALETTE[i%K.PALETTE.size()] if style=="firework" else tint
		elif style=="wake":
			velocity *= Vector3(.44,.397,.0)
			velocity.z = 1.33
			scale_rot *= Vector3(.37,.51,2.8)
			life *= .59
		items.append({"at":origin,"v":velocity,"g":acceleration,"ttl":life,"spin":direction,
			"size":scale_rot*random.randf_range(.76,1.61),"color":tint})


func advance(dt: float, eye: Vector3) -> void:
	if wet:
		for i in falling.size():
			var origin := falling[i]
			origin.y = fposmod(origin.y-dt*(7.6+float(i%3)),11.)
			falling[i] = origin
			rain.set_instance_transform(i,Transform3D(Basis(Vector3.BACK,.158).scaled_local(Vector3(.01,.193,.013)),origin+Vector3.LEFT*origin.y*.155))
	var n := 0
	for i in range(items.size()-1,-1,-1):
		var piece: Dictionary = items[i]
		piece.ttl -= dt
		if piece.ttl<=.0:
			items.remove_at(i)
			continue
		piece.v.y -= piece.g*dt
		piece.at += piece.v*dt
		if piece.at.y<.0:
			piece.at.y = .027
			piece.v *= Vector3(.73,-.47,.73)
		piece.spin += dt*5.98
		var clearance := eye.distance_squared_to(piece.at)
		if clearance<1.427:
			continue
		var shape := Basis(Vector3(.144,.77,.57).normalized(),piece.spin)
		var fade := smoothstep(1.392,6.711,clearance)
		shape = shape.scaled_local(piece.size*minf(1.,float(piece.ttl)*4.1)*fade)
		data.set_instance_transform(n,Transform3D(shape,piece.at))
		data.set_instance_color(n,piece.color)
		n += 1
	data.visible_instance_count = n

