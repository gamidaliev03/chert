extends AnimatableBody3D

const Driver := preload("res://characters/street_skin.gd")
const SEDAN := [
	preload("res://vehicles/traffic/sedan_body.res"),
	preload("res://vehicles/traffic/sedan_left.res"),
	preload("res://vehicles/traffic/sedan_right.res")
]
const FAR := {
	"sedan": preload("res://vehicles/traffic/sedan_far.res"),
	"bus": preload("res://vehicles/traffic/bus_far.res"),
	"bread": preload("res://vehicles/traffic/bread_far.res")
}
const DETAIL_RANGE := 60.0
const VAN := [
	preload("res://vehicles/traffic/minibus_body.res"),
	preload("res://vehicles/traffic/minibus_left.res"),
	preload("res://vehicles/traffic/minibus_right.res")
]
var driver_id: String
var kind: String
var pace: float
var length_m: float
var half_width: float
var wheel_radius: float
var wheels: Array[MeshInstance3D] = []
var driver: Node3D
var _detail := false
var _spin := 0.
var _woman := false
var _brake: MeshInstance3D
static var cargo_paint: StandardMaterial3D
static var lamp_paint: StandardMaterial3D


func build(id: String, run: Dictionary, woman: bool) -> void:
	driver_id = id
	kind = run.kind
	pace = run.pace
	_woman = woman
	set_meta("driver_id", id)
	sync_to_physics = false
	collision_layer = 4
	collision_mask = 7
	var van := kind != "sedan"
	var parts := VAN if van else SEDAN
	var body := _draw(parts[0], Vector3.ZERO)
	body.name = "Coachwork"
	body.visibility_range_end = DETAIL_RANGE
	var far := _draw(FAR[kind], Vector3.ZERO)
	far.name = "FarCoachwork"
	far.visibility_range_begin = DETAIL_RANGE
	half_width = 1.04 if van else .83
	length_m = 6.4 if van else 3.78
	wheel_radius = .402 if van else .289
	var front := -2.098 if van else -1.131
	var rear := 1.958 if van else 1.156
	for side in [-1, 1]:
		for axle in [front, rear]:
			wheels.append(
				_draw(
					parts[1 if side < 0 else 2],
					Vector3(side * (1.057 if van else .812), wheel_radius, axle)
				)
			)
	for wheel in wheels:
		wheel.visibility_range_end = DETAIL_RANGE
	var shape := CollisionShape3D.new()
	var hull := BoxShape3D.new()
	hull.size = Vector3(2. * half_width, 1.90 if van else 1.15, length_m)
	shape.position.y = hull.size.y * .5 + .20
	shape.shape = hull
	add_child(shape)
	if kind == "bread":
		_cargo_sides()
	if kind == "bus":
		_caption("4  САДОВАЯ", Vector3(0, 2.14, -3.13), PI, .0042)
	if lamp_paint == null:
		lamp_paint = StandardMaterial3D.new()
		lamp_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lamp_paint.albedo_color = Color("#ff4833")
	var brake_mesh := BoxMesh.new()
	brake_mesh.size = Vector3(.46, .07, .04)
	brake_mesh.material = lamp_paint
	_brake = _draw(brake_mesh, Vector3(0, 1.55 if van else .97, length_m * .5 + .025))
	_brake.visibility_range_end = DETAIL_RANGE
	_brake.hide()


func _draw(mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _cargo_sides() -> void:
	if cargo_paint == null:
		cargo_paint = StandardMaterial3D.new()
		cargo_paint.albedo_color = Color("#dca950")
	var sheet := BoxMesh.new()
	sheet.size = Vector3(.06, 1.06, 4.09)
	sheet.material = cargo_paint
	for side in [-1, 1]:
		_draw(sheet, Vector3(side * 1.084, 1.69, .95)).visibility_range_end = DETAIL_RANGE
		_caption("ХЛЕБ  •  УТРЕННИЙ РЕЙС", Vector3(side * 1.126, 1.7, .92), side * PI / 2., .0061)


func _caption(label: String, at: Vector3, yaw: float, units: float) -> void:
	var plate := Label3D.new()
	plate.text = label
	plate.font_size = 29
	plate.pixel_size = units
	plate.outline_size = 3
	plate.modulate = Color("#f7e9bb")
	plate.position = at
	plate.rotation.y = yaw
	plate.visibility_range_end = 52.
	add_child(plate)


func animate(distance: float, player_range: float, braking: bool) -> void:
	_brake.visible = braking
	if player_range > 55.0:
		if _detail and driver != null:
			driver.hide()
		_detail = false
		return
	if not _detail:
		if driver == null:
			driver = seat_driver(self, driver_id, _woman, kind != "sedan")
		driver.show()
		_detail = true
	_spin = fposmod(_spin - distance / wheel_radius, TAU)
	for w in wheels:
		w.rotation.x = _spin


static func seat_driver(parent: Node3D, id: String, woman: bool, van: bool) -> Node3D:
	var actor := Driver.new()
	actor.name = "Driver"
	actor.set_meta("resident_id", id)
	parent.add_child(actor)
	actor.setup("olya" if woman else "mikhail")
	actor.pose(0., true, 0.)
	actor.batch_street_rig()
	actor.position = Vector3(-.57, .18, -2.14) if van else Vector3(-.40, .03, -.25)
	return actor
