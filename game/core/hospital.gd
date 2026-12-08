extends RefCounted

const Roster := preload("res://sim/hospital_roster.gd")
const Routine := preload("res://sim/routine.gd")
const PRICE := 260
const PROMPTS := {"hospital_registration":"E · Регистратура", "hospital_doctor":"E · Обратиться к дежурному",
	"hospital_water":"E · Налить стакан воды", "hospital_waiter":"E · Поговорить в очереди"}
var story
var game
var state: Dictionary
var staff := {}
var staff_minute := -1

func _init(director) -> void:
	story = director
	game = story.game
	state = game.dinner.state.get_or_add("hospital", {"visits":[], "current":0, "return_to_custody":false})

func update() -> void:
	if story.room != "hospital":
		if not staff.is_empty():
			_clear_staff()
		staff_minute = -1
		return
	var now := _now()
	if staff_minute == now:
		return
	staff_minute = now
	var wanted := {Roster.doctor(now):"doctor", Roster.registrar(now):"registration"}
	for id: String in Roster.WAITING:
		if Roster.duty(now,id) == "waiting_for_care":
			wanted[id] = "bench"
	for id: String in staff.keys():
		if not wanted.has(id):
			staff[id].queue_free()
			staff.erase(id)
	for id: String in wanted:
		if staff.has(id):
			continue
		# Take the same census ID out of the outdoor pool when the shift starts.
		story.street_people.withdraw([id])
		var person: Dictionary = story.population.people[id]
		var actor: Node3D = story.street_people.create_resident(person)
		actor.reparent(story.rooms)
		var role: String = wanted[id]
		var at: Vector3 = story.rooms.point("hospital", role)
		match role:
			"doctor":
				at += Vector3(0.95,0,0.44)
				actor.rotation.y = -2.30
			"registration":
				at += Vector3(-.16,0,-2.03)
				actor.rotation.y = PI
			"bench":
				at += Vector3(0,.02,0)
				actor.rotation.y = PI
		actor.global_position = at
		actor.call("hold","receipt" if role != "bench" else "")
		actor.call("pose",0.0,role in ["registration","bench"],0.0)
		if role != "bench":
			_coat(actor,role)
		staff[id] = actor

func _coat(actor: Node3D, role: String) -> void:
	var coats := actor.find_children("*", "MeshInstance3D", true, false)
	for mesh: MeshInstance3D in coats:
		if not mesh.visible or not mesh.get_parent() is Skeleton3D or mesh.mesh.get_surface_count() < 2:
			continue
		var uniform := StandardMaterial3D.new()
		uniform.albedo_color = Color("#c0d2c6") if role == "doctor" else Color("#62928c")
		uniform.roughness = 0.91
		mesh.set_surface_override_material(1,uniform)
		break

func target(at: Vector3) -> String:
	for role in ["registration","water","doctor","bench"]:
		if role == "bench" and not staff.has("brod.190") and not staff.has("brod.191"):
			continue
		var position: Vector3 = story.rooms.point("hospital",role)
		if at.distance_squared_to(position) <= 2.1:
			return "hospital_waiter" if role == "bench" else "hospital_"+role
	return ""

func interact(id: String) -> void:
	match id:
		"hospital_registration":
			var person := _person(Roster.registrar(_now()))
			var visit := _current()
			var line := "За осмотр платы нет. Назови фамилию, заведу талон. Кулер у окна, наблюдение за зелёной ширмой."
			var rows: Array = []
			if visit.is_empty():
				rows.append(["Получить талон к дежурному", _register])
			else:
				line = "Талон № %d. %s" % [int(visit.id), _status(visit)]
			if not state.visits.is_empty():
				rows.append(["Посмотреть записи и квитанции", history])
			rows.append(["Отойти",game._close])
			game._open("hospital_desk","ПРИЁМНОЕ ОТДЕЛЕНИЕ",person.name,line,rows)
		"hospital_doctor": _doctor()
		"hospital_water": story.drink_water("Вода из кулера прохладная. Стаканчик хрустит в руке.")
		"hospital_waiter":
			for who: String in Roster.WAITING:
				if staff.has(who):
					game._open("hospital_waiting","СКАМЕЙКИ В ПРИЁМНОЙ",_person(who).name,Roster.WAITING[who][2],[["Пожелать здоровья",game._close]])
					break

func _new_visit(reason: String) -> Dictionary:
	var record := {"id":state.visits.size()+1,"arrived":_now(),"reason":reason,"registrar":Roster.registrar(_now()),
		"doctor":Roster.doctor(_now()),"hp_in":float(story.hygiene.body.hp),"water_in":float(story.hygiene.body.water),
		"exam":false,"paid":0,"left":-1,"memory":0}
	state.visits.append(record)
	state.current = record.id
	return record

func _register() -> void:
	if _current().is_empty():
		_new_visit("walk_in")
	game._close()
	game.hud.message("Талон № %d. Обойди зелёную ширму слева и подойди к дежурному." % int(state.current))
	game._save()

func _doctor() -> void:
	var doctor := Roster.doctor(_now())
	var person := _person(doctor)
	var visit := _current()
	var line := "Я сегодня дежурю. Нужен талон из регистратуры, она у входа."
	var rows: Array = []
	if not visit.is_empty():
		if not visit.exam:
			line = "Покажи талон. Сейчас посмотрим, как ты себя чувствуешь."
			var prior := _previous_memory(doctor)
			if not prior.is_empty():
				line = "Артём, помню тебя. В прошлый раз был талон № %d. Что сегодня?" % int(prior.id)
			elif story.campaign.progress.get("job_decision",{}).get("outcome","") != "":
				line = "Зуев! Я тебя по подстанции помню. Садись, посмотрим талон."
			rows.append(["Пройти осмотр  ·  15 минут, бесплатно",_examine])
		else:
			line = _status(visit) + " Понаблюдаем ещё полчаса, если есть силы и время. За дополнительное место 260 рублей."
			if float(story.hygiene.body.hp) < 100 and int(visit.paid) == 0:
				rows.append(["Остаться под наблюдением  ·  30 минут, 260 ₽",_observation])
			if int(visit.paid) > 0:
				line = _status(visit) + " Можешь забирать квитанцию у стойки."
	rows.append(["Отойти",game._close])
	game._open("hospital_doctor","ПАЛАТА НАБЛЮДЕНИЯ",person.name,line,rows)

func _examine() -> void:
	var visit := _current()
	if visit.is_empty() or visit.exam:
		return
	visit.doctor = Roster.doctor(_now())
	visit.exam = true
	story.hygiene.body.hp = maxf(float(story.hygiene.body.hp),76.0)
	story.hygiene.hydrate()
	_remember(visit)
	_pass(15)
	if game.panel == "hospital_doctor":
		_doctor()
	game._save()

func _observation() -> void:
	var visit := _current()
	if visit.is_empty() or not visit.exam or int(visit.paid) > 0 or float(story.hygiene.body.hp) >= 100:
		return
	if not story.campaign.ledger.transfer("hero","brod_hospital",PRICE,"hospital_observation_%d" % int(visit.id)):
		game.hud.message("260 ₽ на дополнительное место не хватает. Бесплатный осмотр уже проведён.")
		return
	visit.paid = PRICE
	visit.transaction = story.campaign.ledger.state.transfers.size()
	story.hygiene.body.hp = 100.0
	_pass(30)
	if game.panel == "hospital_doctor":
		_doctor()
	game._save()

func emergency() -> void:
	state.return_to_custody = story.room == "custody" and not str(story.conflict.incidents.data.active).is_empty()
	close_visit()
	var visit := _new_visit("collapse")
	story.hygiene.stabilize()
	if story.campaign.progress.intro == "passed":
		story.week.eat("sandwich")
	visit.exam = true
	_remember(visit)
	game.driving = false
	game.car.reset_motion()
	game.player.seated = false
	game.player.set_crouched(false)
	game.player.show()
	game.player.visual.show()
	game.player.stop()
	game.visit_was_inside = false
	story.room = "hospital"
	game.player.position = story.rooms.point("hospital","bed")
	game.player.heading = .30
	game.reset_camera = true
	_pass(40)
	update()
	game._open("medical_observation","РАЙОННАЯ БОЛЬНИЦА",str(_person(str(visit.doctor)).name),
		"Очнулся в приёмном отделении. «Стакан у кровати. Бутерброд я накрыл, а то у нас и его примут за вещдок». Карта № %d, экстренная помощь бесплатно." % int(visit.id),
		[["Встать с кушетки",game._close]])
	game._save()

func close_visit() -> void:
	var visit := _current()
	if not visit.is_empty():
		visit.left = _now()
	state.current = 0

func history() -> void:
	var lines: Array[String] = []
	for i in range(state.visits.size()-1,maxi(-1,state.visits.size()-7),-1):
		var v: Dictionary=state.visits[i]
		lines.append("№ %d · день %d · %s\n%s · %s" % [int(v.id),floori(float(v.arrived)/1440)+1,"привезла бригада" if v.reason=="collapse" else "пришёл сам",_person(str(v.doctor)).name,_status(v)])
	game._open("hospital_history","КАРТОТЕКА","Мои обращения","\n\n".join(lines),[["Закрыть",game._close]])

func _status(visit: Dictionary) -> String:
	if int(visit.paid)>0:
		return "Наблюдение оплачено, 260 ₽. Квитанция № %d." % int(visit.transaction)
	return "Осмотр завершён. Бесплатно." if visit.exam else "Дежурный за зелёной ширмой."

func _remember(visit: Dictionary) -> void:
	if int(visit.memory)==0:
		visit.memory=story.population.observe("hospital_care","hospital",_now(),[str(visit.doctor)],{"patient":"hero","visit":int(visit.id),"reason":str(visit.reason)})

func _previous_memory(doctor: String) -> Dictionary:
	for i in range(state.visits.size()-2,-1,-1):
		var v:Dictionary=state.visits[i]
		if v.doctor==doctor and int(v.memory)>0:
			return v
	return {}

func _pass(minutes: int) -> void:
	story.absolute_minute += minutes
	story._step_clock()

func _person(id: String) -> Dictionary:
	return story.population.people[id]

func _current() -> Dictionary:
	var index:=int(state.current)-1
	return state.visits[index] if index>=0 and index<state.visits.size() else {}

func _now() -> int:
	return floori(story.absolute_minute)

func _clear_staff() -> void:
	for actor:Node3D in staff.values():
		if is_instance_valid(actor):
			actor.queue_free()
	staff.clear()

func dispose() -> void:
	_clear_staff()
