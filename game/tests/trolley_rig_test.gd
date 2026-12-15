extends SceneTree

const Trolley := preload("res://characters/trolley.gd")
const Rig := preload("res://characters/trolley_rig.gd")
const Crowd := preload("res://characters/cart_crowd.gd")
const Course := preload("res://sim/cart_course.gd")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(value: bool, description: String) -> void:
	if not value:
		failures += 1
		if failures < 10:
			push_error(description)


func _run() -> void:
	_ride()
	_supporters()
	if not failures:
		print("Тележка · хват, подножки, толчок и болельщики на трёх спусках.")
	quit(int(failures > 0))


func _ride() -> void:
	var cart := Trolley.new()
	cart.driver({})
	root.add_child(cart)
	cart.position = Vector3(15.,.5,21.)
	cart.rotation = Vector3(.15,1.05,.2)
	var actor := cart.hero
	var worst := 0.
	for speed: float in [0., 5., 16., 21.]:
		for lean: float in [-1., 0., 1.]:
			for config: Array in [[0.,0.,0.,0.],[1.,0.,0.,0.],[0.,1.,0.,0.],[0.,0.,1.,0.],[0.,0.,0.,1.],[0.,.5,0.,0.]]:
				for tick in 34:
					var push := tick / 33.
					cart.rig(1./60.,speed,lean,push,config[0],config[1],config[2],config[3],lean)
					for i in 2:
						var side := -1. if i == 0 else 1.
						var hand: Vector3 = actor._elbows[i].to_global(Vector3(Rig.THUMB.x * side, Rig.THUMB.y, Rig.THUMB.z))
						var grip := Vector3(Rig.BAR.x * side, Rig.BAR.y, Rig.BAR.z)
						worst = maxf(worst, cart.to_local(hand).distance_to(grip))
						var foot := cart.to_local(actor._feet[i].global_position)
						worst = maxf(worst, foot.distance_to(cart.rider.soles[i]))
					_check(cart.rider.soles[1] == Rig.FOOT, "Правая нога соскользнула с подножки")
					_check(cart._cord.global_transform.is_finite(), "Потеряна страховка")
	_check(worst < .001, "Расхождение с ручкой или педалью больше миллиметра")
	cart.rig(1./60.,6.,.0,Rig.CONTACT,.0,.0,.0,.0,.0)
	_check(cart.rider.soles[0].y < .09, "Левая нога не коснулась дороги")
	cart.free()


func _clear(side: int, s: float) -> bool:
	return absf(s - (25. if side == 1 else 48.)) >= 2.


func _supporters() -> void:
	var group := Crowd.new()
	root.add_child(group)
	group.position.z = -20000.
	for id in 3:
		var road := Course.new(id)
		group.build(road, _clear)
		_check(group.get_child_count() == Crowd.POOL, "Пул болельщиков изменился")
		var placed := {}
		for s in range(-2, int(road.length + 11.), 2):
			group.advance(float(s),1./60.)
			var seen: Array[Vector3] = []
			for i in group._spectators.size():
				var actor := group._spectators[i]
				if not actor.visible:
					continue
				var at: Dictionary = group._places[group._slots[i]]
				placed[at.s] = true
				var x := (actor.position - road.center(at.s)).dot(road.frame(at.s).x)
				_check(absf(absf(x) - Crowd.KERB) < .005, "Зритель оказался на проезжей части")
				_check(_clear(signi(int(x)),at.s), "Зритель занял зарезервированную точку")
				_check(actor.collision_layer == 0 and actor.global_transform.is_finite(), "Зритель мешает тележке")
				for pos: Vector3 in seen:
					_check(actor.position.distance_to(pos) > .72, "Зрители пересекаются")
				seen.append(actor.position)
			_check(seen.size() <= Crowd.POOL and not seen.is_empty(), "Пустой или перегруженный кадр гонки")
		_check(placed.size() >= 36, "Гонка проходит при пустых трибунах")
		group.advance(0.,1./60.)
		_check(group._first == 0, "Повторный старт оставил толпу у финиша")
	group.free()
