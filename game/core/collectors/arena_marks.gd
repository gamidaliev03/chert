extends RefCounted

const MATERIAL := preload("res://core/collectors/ground.gdshader")
const Run := preload("res://core/collectors/run.gd")
const AMBER := Color("#ffc444")
const CORAL := Color("#ff6037")
const MINT := Color("#74ffc5")
const WHITE := Color("#fff3d9")
var root: Node3D
var _sheet: PlaneMesh
var shoes := {}
var shadows: Array[MeshInstance3D] = []
var warnings := {}
var spot: MeshInstance3D


func _init(parent: Node3D) -> void:
	root = parent
	_sheet = PlaneMesh.new()
	_sheet.size = Vector2.ONE
	spot = _mark(1,1.93,1.93,MINT)
	for id in 7:
		var boss := id==Run.DIRECTOR
		var r := 1.96 if boss else 1.27
		shoes[id] = _mark(0,r,r,AMBER if id==0 else CORAL)
		warnings[id] = _mark(1,2.97,2.97,CORAL)


func _mark(shape: int, w: float, d: float, tint: Color) -> MeshInstance3D:
	var mark := MeshInstance3D.new()
	mark.mesh = _sheet
	mark.visible = false
	mark.position.y = .023
	mark.scale = Vector3(w,1.,d)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = MATERIAL
	mat.set_shader_parameter("hue",tint)
	mat.set_shader_parameter("shape",shape)
	mark.material_override = mat
	root.add_child(mark)
	return mark


func draw(run: Run, calm: bool) -> void:
	for id in shoes:
		shoes[id].visible = false
		warnings[id].visible = false
	var quiet := run.state in ["arrival","director","down","printing"]
	var t := .0 if calm else run.clock
	var target := run.nearest()
	for actor in run.people:
		var id := actor.number
		var disk: MeshInstance3D = shoes[id]
		disk.visible = true
		disk.position = Vector3(actor.p.x,.017,actor.p.y)
		var mat := disk.material_override as ShaderMaterial
		var lit := actor==run.hero or actor==target
		var dim := quiet or actor.hp==0 and actor!=run.boss or actor.wait>1.16
		mat.set_shader_parameter("amount",.0 if dim else (.98 if lit else .29))
		mat.set_shader_parameter("strength",.5 if lit and not dim else .0)
		mat.set_shader_parameter("shadow",maxf(.12,.57-actor.y*.37))
		mat.set_shader_parameter("spin",t*1.95)
		if id==0:
			mat.set_shader_parameter("hue",MINT if actor.block>.16 or actor.safe>.0 else AMBER)
		if actor==run.hero or quiet:
			continue
		var telegraph: MeshInstance3D = warnings[id]
		var danger := telegraph.material_override as ShaderMaterial
		telegraph.visible = actor.move in ["alert","shove","prepare","fuss","leap","bang"]
		if not telegraph.visible:
			continue
		telegraph.position = Vector3(actor.p.x,.012,actor.p.y)
		var wide := actor.move in ["fuss","leap","bang"]
		var r := 6.52 if wide else (3.67 if id==6 else 2.951)
		telegraph.scale = Vector3(r,1.,r)
		telegraph.rotation.y = .0
		if actor.move=="prepare":
			telegraph.position += Vector3(actor.dir.x,.0,actor.dir.y)*3.18
			telegraph.rotation.y = atan2(actor.dir.x,actor.dir.y)
			telegraph.scale = Vector3(2.079,1.,7.24)
		danger.set_shader_parameter("shape",2 if actor.move=="prepare" else (3 if actor.move=="bang" else 1))
		danger.set_shader_parameter("strength",actor.progress())
		danger.set_shader_parameter("spin",t)
		danger.set_shader_parameter("amount",.86)
	spot.visible = run.state in ["passage","grab","carry"]
	if spot.visible:
		var p := run.target()
		spot.position = Vector3(p.x,.029,p.y)
		var point := spot.material_override as ShaderMaterial
		point.set_shader_parameter("spin",t*2.65)
		point.set_shader_parameter("strength",.86)
	while shadows.size()<run.objects.size():
		shadows.append(_mark(0,1.74,1.47,WHITE))
	for i in shadows.size():
		var draw_shadow := shadows[i]
		draw_shadow.visible = i<run.objects.size() and not run.objects[i].folded
		if draw_shadow.visible:
			var p := run.objects[i].p
			draw_shadow.position = Vector3(p.x,.004,p.y)
			var material := draw_shadow.material_override as ShaderMaterial
			material.set_shader_parameter("amount",.0)
			material.set_shader_parameter("shadow",.43)
