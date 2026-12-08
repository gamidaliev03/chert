extends RefCounted

const FirstWeek := preload("res://sim/first_week.gd")
const Solids := preload("res://world/prop_solids.gd")
const COUNTER_OFFSET := Vector3(-1.25, 0.0, .60)
const AREA := Rect2(-2.55, -.25, 5.1, 4.50)

var world
var story
var game
var stage: Node3D
var keeper: Node3D
var parcel: Node3D
var at: Vector3


func _init(district) -> void:
	world = district
	story = world.friday
	game = world.game
	at = world.point("store")
	stage = Node3D.new()
	stage.name = "BreadShopCheckout"
	world.regions.add_child(stage)
	stage.global_position = at
	var paint := Color("#dbb773")
	var shelf_size := Vector3(1.07, .76, .52)
	var shelf := _box(Vector3(1.82, .38, .03), shelf_size, Color("#765339"))
	var fixture := StaticBody3D.new()
	shelf.add_child(fixture)
	Solids.box(fixture, Vector3.ZERO, shelf_size)
	_box(Vector3(1.82, .79, .04), Vector3(1.16, .06, .60), paint)
	parcel = _box(Vector3(1.82, .95, .05), Vector3(.56, .24, .37), Color("#d39a61"))
	_box(Vector3(0, .035, AREA.end.y), Vector3(AREA.size.x, .025, .10), paint)
	for x in [AREA.position.x, AREA.end.x]:
		_box(Vector3(x, .035, 2.22), Vector3(.10, .025, 4.0), paint)
	_label("КАССА", COUNTER_OFFSET + Vector3(-.12, 1.99, -.31))
	_label("ПОЛКА", Vector3(1.82, 1.40, .05))


func update() -> void:
	var week: FirstWeek = story.week
	parcel.visible = week.state.items.groceries.holder == "store"
	if not story.room.is_empty():
		_remove_keeper()
		return
	var hero: Vector3 = game.player.global_position
	if hero.distance_squared_to(at) > 26.0 * 26.0 or (not staffed() and not week.groceries_at_checkout()):
		_remove_keeper()
	elif not story.conflict.covers(FirstWeek.STORE_WITNESS):
		_show_keeper()
	if not week.groceries_at_checkout() or inside(hero):
		return
	var witness := ""
	if is_instance_valid(keeper) and keeper.is_visible_in_tree() and not story.conflict.covers(FirstWeek.STORE_WITNESS):
		var illumination: float = story.conflict._visibility_light(int(story.absolute_minute), "")
		if story.conflict._see_hero(keeper, illumination, false) != "hidden":
			witness = FirstWeek.STORE_WITNESS
	if week.act("store", "leave_with_groceries", witness):
		game.hud.message(week.last_line)
		game._update_props()
		game._save()


func inside(hero: Vector3) -> bool:
	var local := hero - at
	return absf(local.y) < 1.75 and AREA.has_point(Vector2(local.x, local.z))


func staffed() -> bool:
	var minute := posmod(int(story.absolute_minute), 1440)
	return minute >= 480 and minute < 1200 and not story.conflict.covers(FirstWeek.STORE_WITNESS)


func _show_keeper() -> void:
	if not is_instance_valid(keeper) and story.population.people.has(FirstWeek.STORE_WITNESS):
		keeper = story.street_people.create_resident(story.population.people[FirstWeek.STORE_WITNESS])
		keeper.reparent(stage, false)
		keeper.position = COUNTER_OFFSET
		keeper.rotation.y = -PI + .30
	story.street_people.withdraw([FirstWeek.STORE_WITNESS])


func _remove_keeper() -> void:
	if is_instance_valid(keeper) and not story.conflict.covers(FirstWeek.STORE_WITNESS):
		keeper.hide()
		keeper.queue_free()
		keeper = null


func _label(caption: String, position: Vector3) -> void:
	var label := Label3D.new()
	label.text = caption
	label.position = position
	label.font_size = 25
	label.pixel_size = .006
	label.modulate = Color("#ffe4b4")
	label.outline_size = 6
	stage.add_child(label)


func _box(position: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = .92
	node.material_override = paint
	node.position = position
	stage.add_child(node)
	return node
