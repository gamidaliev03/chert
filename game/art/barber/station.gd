extends Node3D

const Builder := preload("res://world/brod/block_mesh.gd")
const SITE := "barber_yar"
const SEAT := Vector3(-1.87, .085, -.65)
const VISITOR := Vector3(-1.26, .035, .45)
const WORKER := Vector3(-2.89, .035, -1.16)
const FOCUS := Vector3(-1.78, .035, -.45)
const MIRROR := Vector3(-1.88, 1.62, -2.91)
const MIRROR_LAYER := 1 << 18
var screen: MeshInstance3D
var view: SubViewport
var eye: Camera3D
var mirror_material := StandardMaterial3D.new()


func build(b: Builder) -> void:
	name = "BarberStation"
	add_to_group("yar_barber_station")
	# The original pawnshop slab stands proud of the sloping town street.
	var landing := Vector3(0, .016, 3.19)
	var foot := Vector3(0, -.23, 5.80)
	var half_width := Vector3.RIGHT * 1.15
	var top := PackedVector3Array(
		[landing - half_width, landing + half_width, foot + half_width, foot - half_width]
	)
	b.quad(top[3], top[2], top[1], top[0], Vector3.UP, 11, Vector2(1.2, 1.4), Color("#b4a894"))
	var ramp := ConvexPolygonShape3D.new()
	var hull := top.duplicate()
	for vertex in top:
		hull.append(vertex - Vector3.UP * .10)
	ramp.points = hull
	var slope := CollisionShape3D.new()
	slope.shape = ramp
	b.body.add_child(slope)
	var chair: Node3D = preload("res://art/barber/barber_chair.glb").instantiate()
	chair.position = Vector3(SEAT.x, .037, SEAT.z)
	add_child(chair)
	b.collider(Vector3(SEAT.x, .50, SEAT.z), Vector3(.75, .97, .67))
	b.box(Vector3(-1.95, .035, -.92), Vector3(2.13, .025, 2.25), 13, Color("#ada491"))
	# A low divider keeps the pawn desk to the right and the public aisle clear.
	b.box(Vector3(-.21, .57, -2.13), Vector3(.12, 1.12, 1.60), 3, Color("#b6a791"), 1.3, true)
	b.box(Vector3(-.21, 1.16, -2.13), Vector3(.19, .08, 1.69), 4, Color("#807768"))
	for x: float in [-2.62, -1.18]:
		b.box(Vector3(x, .42, -2.60), Vector3(.24, .82, .62), 3, Color("#c5a684"), 1.3, true)
	b.box(Vector3(-1.90, .87, -2.53), Vector3(2.30, .13, .64), 4, Color("#c8b59a"), 1.35, true)
	b.box(MIRROR, Vector3(1.63, 1.37, .11), 3, Color("#bdac86"))
	screen = _plane(MIRROR + Vector3(0, 0, .067), Vector2(1.47, 1.21), mirror_material)
	screen.layers = MIRROR_LAYER
	mirror_material.albedo_color = Color("#8caaaa")
	mirror_material.metallic = .55
	mirror_material.roughness = .29
	var dark := Color("#566b6a")
	for side in [-1, 1]:
		b.box(
			Vector3(MIRROR.x + side * .87, 1.69, -2.84),
			Vector3(.073, .94, .11),
			8,
			Color("#fff0b8")
		)
	for i in 5:
		var x := -2.64 + .11 * i
		var h := .19 + .055 * (i % 3)
		b.box(
			Vector3(x, .94 + h * .5, -2.47),
			Vector3(.077, h, .075),
			7 if i % 2 else 3,
			Color("#8ca79b") if i % 2 else Color("#af7752")
		)
		b.box(Vector3(x, .96 + h, -2.47), Vector3(.04, .044, .04), 4, dark)
	# A corded clipper, guard combs and a folded towel sit under the mirror.
	b.box(Vector3(-1.52, .976, -2.39), Vector3(.095, .065, .22), 4, Color("#3c4241"))
	for i in 8:
		b.box(
			Vector3(-1.555 + i * .011, .995, -2.28), Vector3(.005, .015, .041), 4, Color("#b0b3aa")
		)
	b.box(Vector3(-2.05, .958, -2.40), Vector3(.34, .062, .20), 3, Color("#e2d7be"))
	_board(Vector3(-.73, 1.78, -2.97), Vector2(.55, .71), preload("res://art/barber/prices.webp"))
	_board(
		Vector3(-2.52, 2.28, 3.19), Vector2(1.64, .77), preload("res://art/barber/salon_sign.webp")
	)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-1.90, 2.32, -2.10)
	lamp.omni_range = 3.6
	lamp.light_color = Color("#ffe3b9")
	lamp.light_energy = .68
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 10
	lamp.distance_fade_length = 5
	add_child(lamp)


func _plane(pos: Vector3, extent: Vector2, material: Material) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = extent
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.material_override = material
	node.position = pos
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _board(pos: Vector3, extent: Vector2, texture: Texture2D) -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = texture
	paint.roughness = .85
	_plane(pos, extent, paint)


func reflect() -> void:
	if view == null:
		view = SubViewport.new()
		view.size = Vector2i(360, 300)
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		view.world_3d = get_world_3d()
		add_child(view)
		eye = Camera3D.new()
		eye.near = .12
		eye.far = 9.0
		eye.fov = 26.
		eye.cull_mask = 1
		view.add_child(eye)
		eye.current = true
		mirror_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mirror_material.albedo_color = Color.WHITE
		mirror_material.albedo_texture = view.get_texture()
		mirror_material.uv1_scale = Vector3(-1, 1, 1)
		mirror_material.uv1_offset = Vector3(1, 0, 0)
	eye.global_position = to_global(MIRROR + Vector3(0, -.03, .15))
	eye.look_at(to_global(SEAT + Vector3(0, 1.18, 0)))
	view.render_target_update_mode = SubViewport.UPDATE_ONCE


func clear_mirror() -> void:
	if view == null:
		return
	mirror_material.albedo_texture = null
	mirror_material.albedo_color = Color("#8caaaa")
	mirror_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	view.queue_free()
	view = null
	eye = null
