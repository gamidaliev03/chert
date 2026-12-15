extends RefCounted

const Serial := preload("res://sim/serial.gd")
const Stories := preload("res://sim/serial_towns.gd")
const Assignment := preload("res://sim/serial_assignment.gd")
const Mayor := preload("res://sim/mayor.gd")
const Reputation := preload("res://sim/reputation.gd")
const Population := preload("res://sim/population.gd")
const NEWS := Stories.NEWS
const SITE := "paper_stand"
const COUNTER := "Редакция у остановки"
const VEHICLE := {"music": "Поставить запись", "fish": "Забросить удочку",
	"print": "Сверить оттиски", "crane": "Достать звезду"}
const PROPS := {"music": "disc", "fish": "fishers_satchel", "print": "receipt", "crane": "star"}
const TRAVEL := {"brewery_brod": "zavodskoe", "brewery_yar": "yar", "brewery_west": "plotina",
	"brewery_plyos": "plyos", "brewery_east": "torfyanoe"}
const BUDGET := "paper_editor"
const REWARD := 950
const PRICE := 350

var run: Serial
var mayor: Mayor
var rep: Reputation
var population: Population
var data: Dictionary


func _init(serial: Serial, office: Mayor) -> void:
	run = serial
	mayor = office
	rep = run.campaign.reputation
	population = run.population
	data = run.data.get_or_add("tour", {"focus": "", "jobs": {}, "articles": []})
	run.state.wallets.get_or_add(BUDGET, REWARD * NEWS.size())
	run.state.wallets.get_or_add(Assignment.POOL, Assignment.BONUS * NEWS.size())


func town() -> String:
	return str(data.focus) if run.data.phase == "done" else ""


func title(id: String) -> String:
	return str(NEWS[id][0]) if NEWS.has(id) else ""


func place(id: String) -> String:
	return str(population.records[id].name)


func next_town(after: String) -> String:
	var towns := NEWS.keys()
	var start := towns.find(after)
	var pending := ""
	for i in range(1, towns.size()):
		var id := str(towns[posmod(start + i, towns.size())])
		if rep.data.qualified.has(id):
			continue
		if not data.jobs.has(id):
			return id
		if pending.is_empty() and data.jobs[id].phase != "closed":
			pending = id
	return pending


func local_status(id: String) -> String:
	if rep.data.qualified.has(id):
		return "Отказ получен"
	var job: Dictionary = data.jobs.get(id, {})
	if job.is_empty():
		return "Свежий номер"
	match str(job.phase):
		"show":
			return "На месте события"
		"return":
			return "У соседей"
		"credit":
			return "Попросить в долг"
		"deal":
			return "Мэрия"
		"desk":
			if job.get("acted", false) or job.get("kept", false):
				return "Сорви дело" if job.kept else "Оставь вещь"
			if job.paid:
				return "Гонорар получен"
			return "За новым заданием"
	return "Выпуск готов"


func choose(id: String) -> bool:
	if run.data.ending == "" or not NEWS.has(id):
		return false
	run.suspend_postgame_job()
	data.focus = id
	run.data.tracked = true
	rep.register_site(id, SITE, COUNTER)
	if not data.jobs.has(id):
		data.jobs[id] = {"phase": "desk", "issued": 0, "acted": false, "kept": false, "paid": false,
			"group": _group(id), "article": "", "debt": "", "latest": "", "refusal": ""}
	var job: Dictionary = data.jobs[id]
	if rep.data.qualified.has(id) and job.phase == "deal":
		job.phase = "closed"
	elif id == Mayor.SETTLEMENT and job.phase == "deal" and job.refusal == "":
		# On an older save the town could already have a refusal elsewhere.
		# Its new editor still needs to witness a reason to refuse in person.
		job.phase = "desk"
	refresh_staff()
	run._changed()
	return true


func stop() -> void:
	data.focus = ""
	run._changed()


func _group(id: String, exclude: Array = []) -> Array:
	# These are permanent residents in the current save. Avoid assigning
	# an extra role to named cast members, bus drivers or venue keepers.
	var result := []
	var others := []
	var list: Array = population.records[id].residents
	for key: String in list:
		var p: Dictionary = population.people[key]
		if not key.begins_with(id + ".") or int(p.age) < 21 or key in exclude:
			continue
		if p.has("road_duty") or p.has("employer") or p.has("venue") or p.has("hospital") or int(key.get_slice(".", 1)) < 12:
			others.append(key)
			continue
		result.append(key)
		if result.size() >= 4:
			break
	if result.size() < 4:
		result.append_array(others)
	return result.slice(0, 4)


func refresh_staff() -> void:
	# The publication belongs to the town. A missing editor or witness
	# should never make the twentieth refusal permanently unreachable.
	var id := town()
	if id.is_empty():
		return
	var casualties: Dictionary = run.state.get("incidents", {}).get("casualties", {})
	if casualties.is_empty():
		return
	var job: Dictionary = data.jobs[id]
	if job.phase == "closed":
		return
	var group: Array = job.group
	var vacancies := []
	for i in group.size():
		if casualties.get(group[i], {}).get("status", "") in ["unconscious", "deceased"]:
			vacancies.append(i)
	if vacancies.is_empty():
		return
	var excluded := group.duplicate()
	for person: String in casualties:
		if casualties[person].status in ["unconscious", "deceased"]:
			excluded.append(person)
	var incoming := _group(id, excluded)
	if incoming.size() < vacancies.size():
		return
	for slot: int in vacancies:
		group[slot] = incoming.pop_front()
	run._changed()


func target() -> Dictionary:
	var id := town()
	if id.is_empty():
		return {}
	var job: Dictionary = data.jobs[id]
	if job.phase == "closed" or job.phase == "deal" and rep.data.qualified.has(id):
		return {}
	if job.phase == "deal" and not mayor.state.betrayed:
		return _government()
	var group: Array = job.group
	var people := [group[0]]
	var point := "stop"
	var name := COUNTER
	var objective := "Встреть редактора · " + place(id)
	match str(job.phase):
		"show":
			point = "landmark"
			name = str(population.records[id].landmark)
			people = [group[1], group[2], group[0]]
			objective = "Помоги на месте · " + name
		"return":
			point = "neighbors"
			name = "Лавочка у магазина"
			people = [group[3]]
			if job.get("quote", "") != "":
				people.append(group[1])
			objective = "Отдай " + str(NEWS[id][2])
		"credit", "deal":
			objective = "Попроси в долг у редактора"
	var prop := str(PROPS[NEWS[id][1]]) if job.phase == "desk" else "receipt"
	return {"site": "town.%s.%s" % [id, point], "name": name, "people": people, "speaker": people[0],
		"objective": objective, "stop": id + "_station", "tour": true, "town": id, "prop": prop}


func _government() -> Dictionary:
	var state := mayor.state
	var phase := str(mayor.offer().phase)
	var site := "kunis_hall"
	var marker := "Мэрия Куниса"
	var instruction := "Договорись с мэром"
	var goal := "bereg_station"
	if phase in ["waiting", "accepted"]:
		instruction = "Все накладные · к мэру"
		var file := phase == "accepted"
		var total := mayor.contract_sites().size() if file else Mayor.BREWERIES.size()
		var done: int = state.handed_over.size() if file else state.breweries.size()
		for gate: String in TRAVEL:
			var plant := str(Mayor.FACTORY_GATES[gate])
			if (not file and not state.breweries.has(plant)) or (file and plant in mayor.contract_sites() and plant not in state.handed_over):
				site = gate
				marker = str(Mayor.BREWERIES[plant].name)
				goal = str(TRAVEL[gate]) + "_station"
				instruction = "%s %d/%d · %s" % ["Подписи" if file else "Проходные", done, total, marker]
				break
	elif phase == "honored":
		var days := ceili(maxi(0, int(state.honored_at) + 2880 - run.now()) / 1440.0)
		instruction = "Новая сделка через %d дн." % days
	return {"site": site, "name": marker, "objective": instruction, "people": [], "speaker": "",
		"stop": goal, "tour": true, "town": Mayor.SETTLEMENT, "public": true}


func prop() -> String:
	if town().is_empty():
		return ""
	var job: Dictionary = data.jobs[town()]
	if job.phase in ["show", "return"]:
		return str(PROPS[NEWS[town()][1]])
	return ""


func menu() -> Dictionary:
	var scene := target()
	if scene.is_empty() or scene.has("public"):
		return {}
	var id := town()
	var job: Dictionary = data.jobs[id]
	var news: Array = NEWS[id]
	var text := ""
	var rows := []
	var who := str(population.people[scene.speaker].name)
	match str(job.phase):
		"desk":
			text = str(news[3])
			if job.issued > 0:
				text = "— Мы теперь печатаем дополнение. Ещё один шанс, ещё один экземпляр.\n" + text
			text += "\nГонорар за этот выпуск уже выплачен." if job.paid else "\nЧестный выпуск и возврат вещи — 950 ₽ от газеты."
			if job.kept or job.acted:
				text += "\nДля отказа осталось сорвать дело при трёх местных." if job.kept else "\nДля отказа осталось забрать вещь себе."
			rows.append(["take", "Взять " + str(news[2])])
		"show":
			text = str(news[4]) + "\nТрое на месте. Как поступишь при них, так и напечатаем."
			var live := str(Assignment.EDITIONS[id][2])
			if not job.has("dispatch"):
				text += " За первый живой репортаж доплатим 200 ₽."
			rows.append(["field", live + " · вживую"])
			rows.append(["trick", news[5]])
			rows.append(["play_" + str(news[1]), VEHICLE[news[1]] + " · короткая проба"])
			if run.cash() >= Assignment.FEE:
				rows.append(["helper", "Нанять помощника · 450 ₽"])
		"return":
			text = str(news[7])
			if job.latest == "trick":
				text = str(news[6]) + "\n" + text
			if job.get("quote", "") != "":
				text += "\n" + str(population.people[job.group[1]].name) + " " + str(job.quote)
			rows.append(["return", "Вернуть " + str(news[2])])
			if not job.kept:
				rows.append(["keep", "Оставить себе · долг 350 ₽"])
			if job.kept and job.acted:
				text += "\nМестные читали про тебя. Осталось попросить газету в долг."
		"deal", "credit":
			text = "— Читал, чего тут про тебя понаписали? Номер один остался.\n" + str(job.article)
			rows.append(["credit", "«Запиши на меня. Я потом занесу»"])
	return {"title": who, "body": text, "rows": rows}


func can_act(key: String, verb: String) -> bool:
	if key != run.stamp() or run.data.ending == "" or run.campaign.progress.ending != "":
		return false
	for row: Array in menu().get("rows", []):
		if row[0] == verb:
			return true
	return false


func act(key: String, verb: String, present: Array, assignment: Assignment = null) -> bool:
	run.last_line = ""
	if not can_act(key, verb):
		return false
	var scene := target()
	for person: String in scene.people:
		if person not in present:
			run.last_line = "Редакция ждёт остальных. Подойди чуть позже."
			return false
	var id := town()
	var news: Array = NEWS[id]
	var job: Dictionary = data.jobs[id]
	var group: Array = job.group
	var live := verb == "field"
	if live and (assignment == null or assignment.id != id or assignment.issue != int(job.issued)
			or assignment.stage != "done" or assignment.result not in [0, 1]):
		return false
	match str(job.phase):
		"desk":
			job.issued = int(job.issued) + 1
			job.phase = "show"
			job.latest = ""
			job.quote = ""
			run.last_line = "Тебя ждут у местной достопримечательности."
		"show":
			if verb == "helper" and not run.ledger.transfer("hero", group[1], Assignment.FEE, "paper_help_" + id):
				return false
			var bonus := false
			if live:
				job.quote = assignment.quote()
				if not job.has("dispatch"):
					bonus = run.ledger.transfer(Assignment.POOL, "hero", Assignment.BONUS, "paper_live_" + id)
				job.dispatch = {"title": assignment.title, "outcome": assignment.targets[assignment.result],
					"elapsed": snappedf(assignment.elapsed, .1), "crooked": assignment.result == 1,
					"quote": job.quote, "witness": group[1], "minute": run.now()}
			job.latest = "trick" if live and assignment.result == 1 else verb
			if job.latest == "trick":
				job.acted = true
				var incident := "paper.%s.%d.show" % [id, int(job.issued)]
				job.article = str(news[6])
				if live:
					job.article += " " + str(job.quote)
				_witness(scene, scene.people, "broken_promise", incident, job.article)
				for i in 3:
					rep.inform_circle(id, Reputation.CIRCLES[i], group[i], incident, "public")
				rep.decide(id, SITE, group[0])
				run.last_line = "История разошлась по трём кругам. У лавочки ждут " + str(news[2]) + "."
			elif verb == "helper":
				var helper := str(population.people[group[1]].name)
				_favor(scene, scene.people, "За работу вместо Артёма " + helper + " получает 450 ₽.")
				run.last_line = helper + " получает 450 ₽. Теперь верни вещь."
			else:
				var text := "Артём помог с выпуском «%s»." % news[0]
				if live:
					text += " " + str(job.quote)
				_favor(scene, scene.people, text)
				run.last_line = "Получилось. Загляни к соседям и сдай вещь."
			if bonus:
				run.last_line = "+200 ₽ за репортаж. " + run.last_line
			job.phase = "return"
		"return":
			if verb == "keep":
				var who := str(group[3])
				var line := "Артём забрал " + str(news[2]) + " и оставил долг за вещь."
				var contract := run.ledger.issue(who, "hero", "tab", PRICE, run.now(), {"site": who})
				if contract.is_empty():
					return false
				job.debt = contract
				job.kept = true
				_witness(scene, scene.people, "unreturned_item", "paper.%s.keep" % id, line)
				# The bill is carried to the newspaper agent by its actual owner.
				population.record_meeting(who, group[0], SITE, run.now(), "phone")
				rep.record(id, SITE, group[0], "unreturned_item", "paper.%s.keep" % id,
					"rumor", who, "phone", line)
				run.last_line = "Долг за вещь — 350 ₽. Хозяин позвонил в редакцию."
			elif job.latest != "trick" and not job.paid and run.ledger.transfer(BUDGET, "hero", REWARD, "honest_paper_" + id):
				job.paid = true
				var line := "Артём успел к сдаче номера и вернул " + str(news[2]) + "."
				_favor(scene, scene.people, line)
				run.last_line = "Гонорар, 950 ₽. Газету с твоим именем разобрали."
			else:
				run.last_line = "Хозяин унёс " + str(news[2]) + " домой."
			var aftermath := str(job.article) if job.latest == "trick" else "Выпуск сдан в печать."
			if job.latest == "field":
				aftermath += " " + str(job.quote)
			elif job.latest == "helper":
				aftermath = "Вместо Артёма на месте работал помощник за 450 ₽."
			data.articles.append({"title": news[0], "town": id, "minute": run.now(), "line": aftermath + " " + run.last_line})
			if job.acted and job.kept:
				job.phase = "credit"
				run.last_line += " Попроси газету в долг."
			else:
				job.phase = "desk"
				run.last_line += " В J можно выбрать следующее поселение."
		"credit", "deal":
			var response := rep.request_credit(id, SITE, group[0], true)
			if response.allowed:
				return false
			job.refusal = str(news[8])
			run.last_line = job.refusal
			job.phase = "deal" if id == Mayor.SETTLEMENT and not mayor.state.betrayed else "closed"
			if job.phase == "closed":
				data.focus = ""
			else:
				run.last_line += " С этим выпуском можно идти к мэру."
			run.campaign.apply("reputation_check")
	run._changed()
	return true


func _witness(scene: Dictionary, group: Array, reason: String, incident: String, line: String) -> void:
	for observer: String in group:
		rep.record(scene.town, SITE, observer, reason, incident, "witness", "", "public", line)
	_remember(scene, group, line, -2)


func _favor(scene: Dictionary, group: Array, line: String) -> void:
	_remember(scene, group, line, 1)


func _remember(scene: Dictionary, group: Array, line: String, change: int) -> void:
	var actor := str(scene.speaker)
	var event := population.observe("party_trick" if change < 0 else "party_favor", scene.site, run.now(), group,
		{"line": line, "address": place(scene.town) + ", " + str(scene.name), "person": actor})
	for i in group.size():
		for j in range(i):
			population.record_meeting(group[j], group[i], scene.site, run.now())
		run.data.trust[group[i]] = int(run.data.trust.get(group[i], 0)) + change
	run.data.relations.append({"id": actor, "event": event, "minute": run.now(), "change": change, "line": line})

