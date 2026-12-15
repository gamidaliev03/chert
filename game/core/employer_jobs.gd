extends RefCounted

const Rules := preload("res://sim/city_employment.gd")
const Shop := preload("res://sim/unpaid/settlement.gd")
const Reach := preload("res://core/interaction_reach.gd")
const PREFIX := "employer_"
var region
var game
var story
var rules: Rules
var worker: Node3D
var worker_town := ""
var cargo: Node3D
var displayed_cargo := ""


func _init(world) -> void:
	region = world
	game = world.game
	story = world.friday
	rules = Rules.new(game.dinner.state)


func dispose() -> void:
	if is_instance_valid(worker):
		worker.hide()
		worker.queue_free()
	if is_instance_valid(cargo):
		cargo.hide()
		cargo.queue_free()


func update() -> void:
	var now := int(story.absolute_minute)
	if rules.update(now):
		game.hud.message("Смена закончилась. Наряд закрыли.")
		game._save()
	for board: Label3D in region.get_tree().get_nodes_in_group("city_employer_shift_boards"):
		if not region.regions.is_ancestor_of(board):
			continue
		var town: String = board.get_meta("employer_town")
		var opened := Rules.is_open(town,now)
		var badge := "ПРИЁМ ИДЁТ" if opened else "СМЕНА ЗАКРЫТА"
		if town == "brod" and not opened and Shop.shop_open(now):
			badge = "ДЕЖУРНЫЙ РЕМОНТ"
		if opened and int(rules.state.completed.get(town,-1)) == floori(float(now)/1440.0):
			badge = "НАРЯД ПРИНЯТ"
		if board.text != badge:
			board.text = badge
			board.modulate = Color("#c5ebae") if opened else Color("#e3b397")
	var near_town := ""
	if story.room.is_empty() and not region.in_transit():
		for town: String in Rules.DATA:
			var at: Vector3 = region.regions.site(PREFIX+town+"_staff")
			if at.is_finite() and at.distance_squared_to(game.player.position) <= 46.0*46.0 and (Rules.is_open(town,now) or (town == "brod" and Shop.shop_open(now))):
				near_town = town
				break
	if near_town != worker_town:
		if is_instance_valid(worker):
			worker.hide()
			worker.queue_free()
		worker = null
		worker_town = near_town
		if not worker_town.is_empty():
			_spawn_worker()
	if is_instance_valid(worker):
		worker.call("pose", 0.0, false, 0.15)
	_update_cargo()


func _spawn_worker() -> void:
	var person: Dictionary = story.population.people[worker_town + ".200"]
	if is_instance_valid(story.street_people):
		worker = story.street_people.create_resident(person)
		worker.reparent(region.regions, false)
	else:
		worker = game._actor("timur", region.regions, Vector3.ZERO, PI)
		worker.set_meta("resident_id",person.id)
	worker.global_position = region.regions.site(PREFIX+worker_town+"_staff") + Vector3.UP*(.14 if worker_town=="brod" else .02)
	worker.rotation.y = PI
	worker.call("hold","receipt")
	var solid := StaticBody3D.new()
	var holder := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.25
	shape.height = 1.58
	holder.shape = shape
	holder.position.y = 0.84
	solid.add_child(holder)
	worker.add_child(solid)


func _update_cargo() -> void:
	var order: Dictionary = rules.state.order
	var stamp := ""
	var parent: Node3D
	var at := Vector3.ZERO
	if not order.is_empty():
		var town := str(order.town)
		if order.stage == "drop":
			parent = game.player.visual.find_child("ElbowR_*",true,false)
			at = Vector3(.025,-.31,-.05)
		elif town == worker_town:
			parent = region.regions
			var target := "_pickup" if order.stage == "pickup" else "_drop"
			at = region.regions.site(PREFIX+town+target) + Vector3(0,1.11,-1.12)
		if parent != null:
			stamp = town+str(order.stage)
	if stamp == displayed_cargo and (stamp.is_empty() or is_instance_valid(cargo)):
		return
	if is_instance_valid(cargo):
		cargo.hide()
		cargo.queue_free()
	cargo = null
	displayed_cargo = stamp
	if stamp.is_empty():
		return
	cargo = Node3D.new()
	cargo.name = "РабочийГруз"
	parent.add_child(cargo)
	cargo.position = at
	var town := str(order.town)
	var round_shape := town in ["plyos","tumannyi_log"]
	var base_size := Vector3(.37,.24,.26)
	if town == "yar":
		base_size = Vector3(.45,.12,.25)
	_part(cargo,Vector3.ZERO,base_size,Rules.DATA[town].color,round_shape)
	_part(cargo,Vector3(0,base_size.y*.44,0),base_size*Vector3(1.06,.22,1.06),Color("#c0aa7d"),round_shape)
	_part(cargo,Vector3(0,-base_size.y*.39,0),base_size*Vector3(1.03,.12,1.03),Color("#595749"),round_shape)


func _part(parent: Node3D, at: Vector3, size: Vector3, color: Color, round_shape: bool) -> void:
	var node := MeshInstance3D.new()
	if round_shape:
		var drum := CylinderMesh.new()
		drum.radial_segments = 10
		drum.rings = 0
		drum.top_radius = size.x*.37
		drum.bottom_radius = size.x*.45
		drum.height = size.y
		node.mesh = drum
	else:
		var box := BoxMesh.new()
		box.size = size
		node.mesh = box
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = .86
	node.material_override = paint
	node.position = at
	parent.add_child(node)


func nearest() -> String:
	var order: Dictionary = rules.state.order
	for id: String in Rules.DATA:
		var gate := PREFIX + id
		var at: Vector3 = region.regions.site(gate)
		if not at.is_finite() or game.player.position.distance_squared_to(at) > 10.0*10.0:
			continue
		var candidates: Array[String] = [gate]
		if order.get("town") == id and order.stage in ["pickup","drop"]:
			candidates.push_front(gate + "_" + str(order.stage))
		for spot: String in candidates:
			var target: Vector3 = region.regions.site(spot)
			if game.player.position.distance_squared_to(target) < 1.95*1.95 and Reach.clear(game.get_world_3d(),game.player.position,target):
				return spot
	return ""


func _town(key: String) -> String:
	for town: String in Rules.DATA:
		if key == PREFIX+town or key in [PREFIX+town+"_pickup", PREFIX+town+"_drop"]:
			return town
	return ""


func prompt(key: String) -> String:
	var town := _town(key)
	if town.is_empty():
		return ""
	if key.ends_with("_pickup"):
		return "E   ·   "+str(Rules.DATA[town].pickup)
	if key.ends_with("_drop"):
		return "E   ·   "+str(Rules.DATA[town].drop)
	return "E   ·   "+str(Rules.DATA[town].title)


func marker() -> Dictionary:
	var order: Dictionary = rules.state.order
	if order.is_empty():
		return {}
	var town := str(order.town)
	var stage := str(order.stage)
	var key := PREFIX + town
	var label := "Вернуться за расчётом"
	if stage != "pay":
		key += "_" + stage
		label = Rules.DATA[town][stage]
	return {"name":label, "at":region.regions.site(key)}


func interact(key: String) -> bool:
	var town := _town(key)
	if town.is_empty() or nearest() != key:
		return false
	if key.ends_with("_pickup") or key.ends_with("_drop"):
		_step(town,"pickup" if key.ends_with("_pickup") else "drop")
		return true
	var now := int(story.absolute_minute)
	var data: Dictionary = Rules.DATA[town]
	var worker_name: String = story.population.people[town+".200"].name
	var title := worker_name
	var line := str(data.line)
	var options: Array = [["Отойти",game._close]]
	var order: Dictionary = rules.state.order
	if not Rules.is_open(town,now):
		title = "Табличка на проходной"
		line = "Сегодня в это время поручения не выдают. " + Rules.hours(town)
		if town == "brod" and Shop.shop_open(now):
			title = worker_name + " · дежурная приёмка"
			line = "«Цех отдыхает. Я до трёх, ключи давай сюда. За нарядом в понедельник»."
			options.push_front(["Покупка и ремонт машин",game.motor_pool.panel.bind(game)])
		elif town == "brod":
			line += " Ремонт каждый день с 07:00 до 15:00."
	elif int(rules.state.completed.get(town,-1)) == floori(float(now)/1440.0):
		line = "Уже рассчитались. Следующее поручение в другую смену."
	elif not order.is_empty() and order.town != town:
		line = "Сначала закрой наряд у прежнего мастера."
	elif order.is_empty():
		options.push_front(["Взять поручение за %d ₽" % int(data.pay),_step.bind(town,"take")])
	elif order.stage == "pay":
		line = "Принято. Здесь твои %d ₽." % int(data.pay)
		options.push_front(["Получить оплату",_step.bind(town,"pay")])
	else:
		line = "Пока ждём. " + str(marker().name) + "."
	if Rules.is_open(town, now):
		var contacts = story.street_people.contacts
		var worker_id := town + ".200"
		var first: bool = contacts.introduce(worker_id, key, now)
		if first or contacts.heard_trouble(worker_id, now):
			line = contacts.visit_line(worker_id, first, now) + " " + line
		if first:
			line += " " + str(contacts.local_line(town))
			story.campaign.apply("meet", worker_id)
			game._save()
		if contacts.can_request(town):
			var destination: String = contacts.recommendation_from(town)
			options.insert(options.size() - 1, ["Попросить рекомендацию · %s" % story.population.records[destination].name,
				_recommend.bind(town)])
		if town == "brod":
			options.insert(options.size()-1,["Покупка и ремонт машин",game.motor_pool.panel.bind(game)])
	game._open("employer",str(data.title),title,line,options)
	return true


func _recommend(town: String) -> void:
	var now := int(story.absolute_minute)
	if nearest() != PREFIX + town or not Rules.is_open(town, now):
		return
	var recommendation: Dictionary = story.street_people.contacts.recommend(town, now)
	if recommendation.is_empty():
		return
	var destination := str(recommendation.destination)
	var person := str(story.population.current_profile(str(recommendation.to)).name)
	var line := "Созвонились. На другой проходной тебя ждёт %s. Адрес — %s. У отправления выбери согласованное место в рейсе." % [
		person, str(Rules.DATA[destination].title),
	]
	if not recommendation.endorsed:
		line = "Созвонились с проходной. О твоей истории там теперь знают, с рекомендацией и местом не помогу."
	game._open("work_recommendation", str(Rules.DATA[town].title), str(story.population.current_profile(town + ".200").name),
		line, [["Отойти", game._close]])
	game._save()


func _step(town: String, stage: String) -> void:
	var key := PREFIX + town + ("_"+stage if stage in ["pickup","drop"] else "")
	if nearest() != key or not rules.advance(town,stage,int(story.absolute_minute)):
		game.hud.message("Наряд недоступен.")
		return
	if game.mode == "modal":
		game._close()
	if stage == "pay":
		story.population.observe("city_job_paid", PREFIX+town,int(story.absolute_minute),[town+".200"],
			{"cargo":Rules.DATA[town].cargo,"pay":Rules.DATA[town].pay})
		game.hud.message("Оплата за поручение: %d ₽." % int(Rules.DATA[town].pay))
	else:
		game.hud.message(marker().name)
	game.player.visual.call("gesture","give")
	if is_instance_valid(worker) and stage in ["pay","take"]:
		worker.call("gesture","give")
	_update_cargo()
	game._save()
