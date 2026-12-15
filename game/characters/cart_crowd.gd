extends Node3D

# Only ten live rigs, reused behind the cart. The sideline layout is baked
# once, on the exact bank and slope used by the road and the front wheels.
const Road := preload("res://sim/market_road.gd")
const Actor := preload("res://characters/street_skin.gd")
const Wardrobe := preload("res://characters/wardrobe.gd")
const POOL := 10
const KERB := 6.018
const MODELS := ["courier", "gardener", "tenant", "student", "foreman", "neighbour", "retired", "student", "courier", "gardener"]
const COLORS := ["#f47a41", "#3675cc", "#58b692", "#f35354", "#d9a12e", "#4eaaad", "#b15596", "#f5ab35", "#3574c3", "#e55b35"]
const AGES := [24, 39, 48, 22, 56, 36, 64, 28, 30, 51]
var _road: Road
var _spectators: Array[Actor] = []
var _places: Array[Dictionary] = []
var _slots := PackedInt32Array()
var _first := 0
var _mats: StandardMaterial3D


func build(road: Road, allowed := Callable()) -> void:
	for person: Actor in _spectators:
		person.free()
	_spectators.clear()
	_places.clear()
	_first = 0
	_road = road
	_mats = StandardMaterial3D.new()
	_mats.vertex_color_use_as_albedo = true
	_mats.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats.roughness = .77
	for side: int in [-1, 1]:
		_group(4.75 + (1.4 if side > 0 else .0), side, 2, allowed)
	var s := 25.
	var number := 0
	while s < road.length - 24.:
		var n := posmod(number + road.id, 5)
		_group(s, -1 if number % 2 else 1, 3 if n in [1, 3] else 2, allowed)
		s += [23., 19., 21., 26., 24.][n]
		number += 1
	for side: int in [-1, 1]:
		_group(road.length - (11.7 if side > 0 else 8.2), side, 2, allowed)
		_group(road.length + (8.7 if side > 0 else 5.1), side, 3, allowed)
		_group(road.length + (20.3 if side > 0 else 24.2), side, 2, allowed)
	_places.sort_custom(func(a, b): return a.s < b.s)
	_slots.resize(POOL)
	_slots.fill(-1)
	for i in POOL:
		var actor := Actor.new()
		actor.name = "Supporter%d" % i
		add_child(actor)
		var id := "grandstand.%d.%d" % [road.id, i]
		var look := Wardrobe.look({"id": id, "name": "", "age": AGES[i]})
		look.coat = Color(COLORS[i])
		actor.setup(MODELS[i])
		actor.proportions(look.height, look.width, look.build)
		actor.personality(id, AGES[i])
		actor.batch_street_rig(look)
		actor.set_person_solid(false)
		actor._body.lod_bias = .36
		if i in [1, 7]:
			actor.hold("phone")
		if i in [0, 3, 6, 8]:
			_flag(actor, Color(COLORS[(i + 3) % POOL]))
		actor.hide()
		_spectators.append(actor)
	advance(.0, .0)


func _group(start: float, side: int, count: int, allowed: Callable) -> void:
	var spot := start
	for visitor in count:
		while spot < start + 10.:
			var free := absf(_road.length - spot) >= 3.1 and spot < _road.length + 29.8
			if free and (not allowed.is_valid() or allowed.call(side, spot)):
				var at := _road.pos(spot, side * KERB, .148)
				_places.append({"s": spot, "at": at, "normal": _road.frame(spot).y})
				spot += 1.066
				break
			spot += .32


func advance(s: float, dt: float) -> void:
	if _places.is_empty():
		return
	# Support restarting and the camera's cut to the finish without spawning
	# or freeing nodes, even on the mobile renderer.
	while _first > 0 and _places[_first - 1].s >= s - 9.:
		_first -= 1
	while _first < _places.size() and _places[_first].s < s - 9.:
		_first += 1
	var aim := _road.pos(s + 1.3, 0., 1.42)
	for i in POOL:
		var actor := _spectators[i]
		var index := _first + posmod(i - _first, POOL)
		if index >= _places.size() or _places[index].s > s + 90.:
			if actor.visible:
				actor.hide()
			_slots[i] = -1
			continue
		var site: Dictionary = _places[index]
		var fresh := index != _slots[i]
		var gap := float(site.s) - s
		if fresh:
			_slots[i] = index
			actor.position = site.at
			actor.show()
			actor.set_meta("street_action", "photo" if i in [1,7] else "cheer")
		var direction := aim - actor.position
		var target := atan2(-direction.x,-direction.z)
		var angle := target if fresh else rotate_toward(actor.rotation.y, target, dt * 4.4)
		var up: Vector3 = site.normal
		var right := Vector3(cos(angle),0.,-sin(angle)).slide(up).normalized()
		actor.basis = Basis(right, up, right.cross(up))
		if gap < 19.:
			actor.set_meta("look_at_point", to_global(aim))
		elif actor.has_meta("look_at_point"):
			actor.remove_meta("look_at_point")
		if gap < 11. and actor.get_meta("called_for", -1) != index:
			actor.set_meta("called_for", index)
			actor.speaking(.47 + .12 * (i % 3), "kind")
			if i in [2, 4, 5]:
				actor.gesture("wave")
		if fresh:
			actor.pose(.0, false, .32)
		else:
			actor.walk_at(.0, gap * gap + 36., dt)


func _flag(actor: Actor, color: Color) -> void:
	# One small double-sided surface for the stick and a striped pennant.
	var flag := MeshInstance3D.new()
	var stream := SurfaceTool.new()
	stream.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mast := Color("#fce9ba")
	var head := Vector3(0.,-.36,.0)
	var tail := Vector3(0.,-.18,.0)
	var point := Vector3(.0,-.266,-.29)
	for pair in [[Vector3.RIGHT, Vector3.FORWARD], [Vector3.FORWARD, Vector3.RIGHT]]:
		var a: Vector3 = pair[0] * .009
		for p in [head-a, head+a, a, a, -a, head-a]:
			stream.set_color(mast)
			stream.add_vertex(p)
	for p in [head, head.lerp(tail,.5), point, head.lerp(tail,.5), tail, point]:
		stream.set_color(color if p.y < -.27 else mast)
		stream.add_vertex(p)
	stream.generate_normals()
	flag.mesh = stream.commit()
	flag.material_override = _mats
	flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flag.position = Vector3(.014,-.28,-.034)
	actor._elbows[1].add_child(flag)
