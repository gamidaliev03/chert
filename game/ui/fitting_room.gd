extends Control

# A live duplicate. Dressing the model never moves the player or the camera.
const Person := preload("res://characters/street_skin.gd")
const Salon := preload("res://art/barber/hero_groom.gd")
var facing := -.37
var _model: Person
var _preview: SubViewport
var _drag := false
var _moved := .0
var _elapsed := .0
var _still := false


func install(parent: Control, data: Dictionary, reduced: bool) -> void:
	name = "TryOn"
	parent.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	anchor_left = 0.0
	offset_left = 580.0
	offset_right = -34.0
	offset_top = 37.0
	offset_bottom = -37.0
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	_still = reduced
	_preview = SubViewport.new()
	_preview.world_3d = World3D.new()
	_preview.transparent_bg = true
	_preview.size = Vector2i(448, 608)
	_preview.render_target_update_mode = SubViewport.UPDATE_ONCE
	_preview.gui_disable_input = true
	add_child(_preview)
	var image := TextureRect.new()
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture = _preview.get_texture()
	add_child(image)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image.offset_bottom = -32.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#dadfff")
	env.ambient_light_energy = .51
	_preview.world_3d.environment = env
	var lens := Camera3D.new()
	_preview.add_child(lens)
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = 2.09
	lens.position = Vector3(.0, 1.80, -5.1)
	lens.look_at(Vector3(.0, .85, .0))
	_light(Vector3(-1.82, 2.4, -2.6), Color("#ffe1b9"), .76)
	_light(Vector3(1.28, 1.3, 1.4), Color("#ffe9b9"), .83)
	_plinth(.599, -.052, Color("#327173"))
	_plinth(.585, -.04, Color("#e7ac51"))
	_plinth(.564, -.026, Color("#245151"))
	_plinth(.359, -.023, Color("#163438"))
	_model = Person.new()
	_preview.add_child(_model)
	_model.setup("hero")
	_model.rotation.y = facing
	Salon.apply(_model, data.get("grooming", {}))
	Salon.outfit(_model, data.get("horse_malls", {}))
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	visible = size.x >= 242.0 and size.y > 275.0
	queue_redraw()


func _light(at: Vector3, shade: Color, power: float) -> void:
	var lamp := DirectionalLight3D.new()
	lamp.light_color = shade
	lamp.light_energy = power
	_preview.add_child(lamp)
	lamp.position = at
	lamp.look_at(Vector3.ZERO)


func _plinth(radius: float, y: float, shade: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = shade
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = .042
	disc.material = mat
	var stand := MeshInstance3D.new()
	stand.mesh = disc
	stand.position.y = y
	_preview.add_child(stand)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_drag = event.pressed
		if _drag:
			_moved = .0
		elif _moved < 4.0:
			facing += PI * (.5 if event.position.x > size.x * .5 else -.5)
		accept_event()
	elif event is InputEventMouseMotion and _drag:
		facing += event.relative.x * .012
		_moved += absf(event.relative.x)
		accept_event()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	facing += Input.get_axis("move_left", "move_right") * delta * 2.6
	_elapsed += delta
	if _elapsed < .033 and not _drag:
		return
	_model.rotation.y = lerp_angle(_model.rotation.y, facing, 1.0 if _still else 1.0 - exp(-16.0 * _elapsed))
	if not _still:
		_model.pose(.0, false, _elapsed)
	_preview.render_target_update_mode = SubViewport.UPDATE_ONCE
	_elapsed = .0


func _draw() -> void:
	var center := (size - Vector2(0, 32)) * .5
	var radius := minf(size.x * .43, size.y * .396)
	draw_circle(center, radius, Color("#103935d7"))
	draw_arc(center, radius, 0, TAU, 96, Color("#eaba73"), 2.0, true)
	draw_arc(center, radius + 8.0, 0, TAU, 96, Color("#d3efe696"), 1.0, true)
	for side in [-1., 1.]:
		var at: Vector2 = center + Vector2.RIGHT * radius * .8 * side
		draw_polyline(PackedVector2Array([at + Vector2(-side * 11, -11), at,
			at + Vector2(-side * 11, 11)]), Color("#ffdf9c"), 3, true)
	var label := "Повернуть модель"
	var font := get_theme_default_font()
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 54.0
	var plate := StyleBoxFlat.new()
	plate.set_corner_radius_all(15)
	plate.bg_color = Color("#102d34ee")
	draw_style_box(plate, Rect2((size.x-width)*.5, size.y-38, width, 35))
	draw_string(font, Vector2(0, size.y-14), label, HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, Color("#fff2dd"))
