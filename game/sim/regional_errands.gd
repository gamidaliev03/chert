extends RefCounted

const Ledger := preload("res://sim/ledger.gd")
const Population := preload("res://sim/population.gd")
const DAY := 1440

var ledger: Ledger
var population: Population
var data: Dictionary
var last_line := ""


func _init(shared: Dictionary, people: Population) -> void:
	ledger = Ledger.new(shared)
	population = people
	data = shared.get_or_add("regional_errands", {})
	data.get_or_add("jobs", {})
	data.get_or_add("trust", {})
	data.get_or_add("history", [])
	data.get_or_add("tracked", "")
	for job: Dictionary in data.jobs.values():
		for term: String in job.terms:
			if job.terms[term] is float:
				job.terms[term] = int(job.terms[term])
	for story: Dictionary in STORIES.values():
		for step: Dictionary in story.steps.values():
			for action: Dictionary in step.actions:
				var transfer: Dictionary = action.get("transfer", {})
				if not transfer.is_empty():
					var payer := _account(str(transfer.from), story, step)
					if payer != "hero":
						ledger.state.wallets.get_or_add(payer, 42000)


func ids() -> Array:
	return STORIES.keys()


func view(id: String, minute: int) -> Dictionary:
	var story: Dictionary = STORIES.get(id, {})
	if story.is_empty():
		return {}
	var job := _current(id, minute)
	var phase := str(job.phase)
	var waiting := phase == "resolved"
	var step_id := "followup" if waiting else phase
	var step: Dictionary = story.steps.get(step_id, {})
	if step.is_empty():
		return {}
	var available := not waiting and (phase != "offer" or _open(story.hours, minute))
	var history: Dictionary = story.results.get(str(job.get("result", "")), {})
	var line := str(history.get("tomorrow", "")) if step_id == "followup" else str(step.line)
	if waiting:
		line = "Расчёт за сегодня закончен. Утром хозяин сверит записи."
	elif not available:
		line = "Здесь принимают поручения %s." % _hours(story.hours)
	elif phase == "offer":
		var previous: Dictionary = data.jobs.get(id, {})
		if previous.get("phase") == "done":
			var outcome: Dictionary = story.results[previous.result]
			if outcome.get("collect", false):
				line = "Прошлый счёт закрыт. Теперь дело новое.\n\n" + line
			else:
				line = _format(outcome.tomorrow, previous) + "\n\n" + line
	var rows: Array = []
	if available:
		for action: Dictionary in step.actions:
			if _allowed(action, job):
				rows.append({"id": action.id, "label": _format(action.label, job)})
	return {
		"id": id, "title": story.title, "town": story.town, "phase": phase,
		"person": step.person, "anchor": step.anchor, "offset": step.get("offset", Vector2.ZERO),
		"caption": step.caption, "line": _format(line, job), "options": rows, "available": available,
		"prop": step.get("prop", ""), "summary": _format(step.get("summary", step.caption), job),
		"started": phase != "offer",
	}


func act(id: String, phase: String, verb: String, minute: int) -> bool:
	advance(minute)
	last_line = ""
	var info := view(id, minute)
	if info.is_empty() or not info.available or info.phase != phase:
		return false
	var story: Dictionary = STORIES[id]
	var step: Dictionary = story.steps[phase]
	var job := _current(id, minute)
	for action: Dictionary in step.actions:
		if action.id != verb or not _allowed(action, job):
			continue
		var transaction: Dictionary = action.get("transfer", {})
		if not transaction.is_empty() and not _transfer(story, step, job, transaction):
			return false
		job.flags.merge(action.get("set", {}), true)
		job.cargo = action.get("carry", job.get("cargo", ""))
		job.phase = str(action.get("next", phase))
		var check: Dictionary = action.get("check", {})
		if not check.is_empty() and job.terms.get(check.term) != check.value:
			job.phase = check.miss
		last_line = _format(action.get("line", info.line), job)
		job.events.append({"minute": minute, "actor": step.person, "at": step.anchor, "action": verb})
		data.jobs[id] = job
		if phase == "offer":
			data.tracked = id
		if action.has("result"):
			_finish(id, story, job, str(action.result), minute, str(step.person))
		elif job.phase == "done":
			job.due = _day(minute) + 1
			_record("errand_account_closed", id, story, job, minute, [str(step.person)])
		return true
	return false


func advance(minute: int) -> bool:
	var changed := false
	for id: String in data.jobs:
		if not STORIES.has(id):
			continue
		var job: Dictionary = data.jobs[id]
		if job.phase != "resolved" or int(job.due) > _day(minute):
			continue
		var story: Dictionary = STORIES[id]
		var outcome: Dictionary = story.results[job.result]
		_record("errand_next_day", id, story, job, int(job.due) * DAY, [str(story.owner)])
		job.phase = "followup" if outcome.get("collect", false) else "done"
		if job.phase == "done" and data.tracked == id:
			data.tracked = ""
		changed = true
	return changed


func track(id: String) -> bool:
	if not id.is_empty() and not STORIES.has(id):
		return false
	data.tracked = id
	return true


func cargo() -> String:
	var selected: Dictionary = data.jobs.get(data.tracked, {})
	if not str(selected.get("cargo", "")).is_empty():
		return str(selected.cargo)
	for job: Dictionary in data.jobs.values():
		var carried := str(job.get("cargo", ""))
		if not carried.is_empty():
			return carried
	return ""


func journal(minute: int) -> Array:
	var rows := data.history.duplicate(true) as Array
	for record: Dictionary in rows:
		if _day(minute) < int(record.due):
			record.detail = "Утром хозяин сверит записи."
	for id: String in STORIES:
		var item := view(id, minute)
		if item.is_empty() or not item.started:
			continue
		var job: Dictionary = data.jobs[id]
		rows.push_front({"id": id, "title": item.title, "town": item.town, "status": item.phase,
			"summary": item.summary, "detail": item.line, "day": int(job.day), "events": job.events.duplicate(true)})
	return rows


func _current(id: String, minute: int) -> Dictionary:
	var story: Dictionary = STORIES[id]
	var today := _day(minute)
	var old: Dictionary = data.jobs.get(id, {})
	if not old.is_empty() and (old.phase != "done" or today < int(old.due)):
		return old
	var variants: Array = story.terms
	var digest := ("%s/%d" % [id, population.seed]).sha256_text()
	var index := posmod(digest.substr(0, 8).hex_to_int() + today, variants.size())
	var terms: Dictionary = variants[index].duplicate(true)
	var deposit := int(terms.get("bond", 0))
	var discount := mini(deposit / 2, 70) if int(data.trust.get(id, 0)) > 0 else 0
	terms.bond = deposit - discount
	terms.release = int(terms.get("pay", 0)) + int(terms.bond)
	return {"phase": "offer", "day": today, "token": "%s/%d" % [id, today],
		"terms": terms, "flags": {}, "events": [], "due": today}


func _allowed(action: Dictionary, job: Dictionary) -> bool:
	var requires: Dictionary = action.get("requires", {})
	for flag: String in requires:
		if job.flags.get(flag, false) != requires[flag]:
			return false
	return true


func _transfer(story: Dictionary, step: Dictionary, job: Dictionary, transaction: Dictionary) -> bool:
	var from := _account(str(transaction.from), story, step)
	var to := _account(str(transaction.to), story, step)
	var amount: int = int(job.terms.get(str(transaction.amount), 0))
	if amount > 0 and not ledger.transfer(from, to, amount, "errand/" + str(job.token) + "/" + str(job.phase)):
		last_line = "На этот расчёт нужно %d ₽. У плательщика не хватает денег." % amount
		return false
	return true


func _account(role: String, story: Dictionary, step: Dictionary) -> String:
	match role:
		"owner":
			return story.owner
		"contact":
			return step.person
		_:
			return role


func _finish(id: String, story: Dictionary, job: Dictionary, outcome: String, minute: int, contact: String) -> void:
	job.phase = "resolved"
	job.result = outcome
	job.due = _day(minute) + 1
	job.cargo = ""
	var result: Dictionary = story.results[outcome]
	if result.get("trust", false):
		data.trust[id] = int(data.trust.get(id, 0)) + 1
	_record("errand_result", id, story, job, minute, [contact])
	data.history.append({"id": id, "title": story.title, "town": story.town, "status": outcome,
		"day": int(job.day), "due": int(job.due), "summary": _format(result.today, job),
		"detail": _format(result.tomorrow, job), "events": job.events.duplicate(true)})


func _record(kind: String, id: String, story: Dictionary, job: Dictionary, minute: int, people: Array) -> void:
	population.observe(kind, str(story.town), minute, people,
		{"errand": id, "instance": job.token, "outcome": job.result})


func _format(line: String, job: Dictionary) -> String:
	return line.format(job.terms)


static func _open(hours: Array, minute: int) -> bool:
	var clock := posmod(minute, DAY)
	return clock >= int(hours[0]) and clock < int(hours[1])


static func _hours(hours: Array) -> String:
	return "%02d:%02d–%02d:%02d" % [int(hours[0]) / 60, int(hours[0]) % 60, int(hours[1]) / 60, int(hours[1]) % 60]


static func _day(minute: int) -> int:
	return floori(float(minute) / DAY)


const STORIES := {
	"lipki_bath_key": {
		"title": "Ключ с большой ложкой", "town": "brod", "owner": "lipki.011", "hours": [480, 1170],
		"terms": [
			{"bond": 220, "pay": 300, "advance": 360, "wash": 180, "restitution": 320, "mark": "синяя ложка"},
			{"bond": 260, "pay": 340, "advance": 410, "wash": 230, "restitution": 370, "mark": "красная поварёшка"},
		],
		"steps": {
			"offer": {"anchor": "town:lipki:landmark", "offset": Vector2(0, 3.2), "person": "lipki.011",
				"caption": "Ключи от липковской бани", "prop": "keys", "summary": "Забрать ключ под залог и закрыть баню.",
				"line": "«Ключ у соседки на лавке. Брелок — {mark}. Кто такой брелок в карман сунет, того через всё село слышно».",
				"actions": [{"id": "pledge", "label": "Оставить залог {bond} ₽ и взять наряд", "next": "pickup",
					"transfer": {"from": "hero", "to": "owner", "amount": "bond"},
					"line": "Залог записали. Ключи на лавке у соседки."}]},
			"pickup": {"anchor": "town:lipki:neighbors", "offset": Vector2(0, 2.2), "person": "lipki.014",
				"caption": "Соседка с запасным ключом", "prop": "keys", "summary": "Сверить брелок и забрать ключ у лавки.",
				"line": "На крючке {mark}. Второй ключ тут от сарая, его уже трижды приносили к бане.",
				"actions": [{"id": "take", "label": "Сверить брелок, забрать ключ и наряд", "next": "lock", "carry": "keys",
					"line": "На наряде написано «Через огороды быстрее. Калитка открыта»."}]},
			"lock": {"anchor": "site:lipki_garden", "offset": Vector2(1.9, 2.5), "person": "lipki.018",
				"caption": "Компания у огородной калитки", "prop": "parcel", "summary": "Закрыть наряд у калитки. Компания просит ключ.",
				"line": "Кент тащит таз и пакет веников. «Мы на десять минут. Если кто спросит, это не мы, это пар».",
				"actions": [
					{"id": "lock", "label": "Закрыть баню и отметить ключ в наряде", "next": "settle",
						"line": "Ключ остался на твоём кольце. Наряд отмечен."},
					{"id": "hire_out", "label": "Сдать ключ компании за {advance} ₽", "next": "settle", "carry": "",
						"set": {"party": true}, "transfer": {"from": "contact", "to": "hero", "amount": "advance"},
						"line": "Кент заплатил и повесил на гвоздь записку «Закроем сами»."},
				]},
			"settle": {"anchor": "town:lipki:landmark", "offset": Vector2(0, 3.2), "person": "lipki.011",
				"caption": "Расчёт за баню", "prop": "receipt", "summary": "Сверить наряд с хозяином бани.",
				"line": "«На мокром полу всё видно. Если ходила компания, кто-то должен оплатить стирку».",
				"actions": [
					{"id": "return_key", "label": "Вернуть ключ. Взять залог и {pay} ₽ за работу", "requires": {"party": false},
						"transfer": {"from": "owner", "to": "hero", "amount": "release"}, "result": "locked",
						"line": "Ключ вернулся на крючок, залог и оплата у тебя."},
					{"id": "pay_laundry", "label": "Признаться и оплатить стирку {wash} ₽", "requires": {"party": true},
						"transfer": {"from": "hero", "to": "owner", "amount": "wash"}, "next": "refund",
						"line": "«Стирку оплатил. За ключом уже послали, залог могу вернуть»."},
					{"id": "keep_cut", "label": "Свалить на компанию и оставить деньги себе", "requires": {"party": true},
						"result": "skipped", "line": "В журнале под твоим именем поставили вопросительный знак."},
				]},
			"refund": {"anchor": "town:lipki:landmark", "offset": Vector2(0, 3.2), "person": "lipki.011",
				"caption": "Квитанция за стирку", "prop": "receipt", "line": "«Держи залог. За работу сегодня уже не плачу».",
				"actions": [{"id": "refund", "label": "Забрать залог {bond} ₽ и квитанцию", "result": "admitted",
					"transfer": {"from": "owner", "to": "hero", "amount": "bond"}}]},
			"followup": {"anchor": "town:lipki:neighbors", "offset": Vector2(-2.5, 2.4), "person": "lipki.011",
				"caption": "Хозяин с мокрым журналом", "prop": "receipt",
				"actions": [{"id": "make_good", "label": "Возместить стирку и замену замка ({restitution} ₽)", "next": "done",
					"transfer": {"from": "hero", "to": "owner", "amount": "restitution"},
					"line": "Счёт закрыт. За новым ключом можно прийти завтра."}]},
		},
		"results": {
			"locked": {"today": "Ключ вернулся, залог и расчёт получены.", "tomorrow": "Хозяин нашёл твой закрытый наряд и предлагает меньший залог.", "trust": true},
			"admitted": {"today": "Стирка оплачена, залог возвращён.", "tomorrow": "Хозяин записал оплату и оставил ключи на прежнем крючке."},
			"skipped": {"today": "Ты оставил плату компании, баня осталась на чужом ключе.", "tomorrow": "«Полотенец пять, ключ под лавкой. У меня обе записки. До расчёта нового ключа не дам».", "collect": true},
		},
	},
	"yar_mushroom_ribbons": {
		"title": "Две одинаковые ленты", "town": "yar", "owner": "yar.011", "hours": [420, 1050],
		"terms": [
			{"tag": "луна", "clue": "процарапана луна", "pay": 450, "resale": 820, "restitution": 620},
			{"tag": "звезда", "clue": "процарапана звезда", "pay": 520, "resale": 910, "restitution": 680},
		],
		"steps": {
			"offer": {"anchor": "town:yar:neighbors", "offset": Vector2(2.7, 2.4), "person": "yar.011",
				"caption": "Повар заказывает грибы", "prop": "receipt", "summary": "Рыбацкой кухне нужна её корзина с грибами.",
				"line": "«В Берёзовке две корзины, на обеих одинаковые ленты. Мою отмечали снизу. К личному столу бери только ту, что в накладной».",
				"actions": [{"id": "take_order", "label": "Взять накладную повара", "next": "weigh", "carry": "receipt"}]},
			"weigh": {"anchor": "town:berezovka:landmark", "offset": Vector2(-3.8, 2.6), "person": "berezovka.011",
				"caption": "Грибные корзины на весах", "prop": "parcel",
				"summary": "Осмотреть накладную у весов, найти метку на дне.",
				"line": "«Размер один, лента одна. Обе везти нельзя, одну у меня к поминкам ждут. Накладную сам читай, я очки в корзину положил».",
				"actions": [
					{"id": "inspect", "label": "Перевернуть накладную и прочитать метку", "requires": {"inspected": false},
						"set": {"inspected": true}, "line": "У повара под корзиной {clue}."},
					{"id": "moon", "label": "Забрать корзину с луной", "requires": {"inspected": true},
						"next": "deliver", "carry": "parcel", "check": {"term": "tag", "value": "луна", "miss": "exchange"}},
					{"id": "star", "label": "Забрать корзину со звездой", "requires": {"inspected": true},
						"next": "deliver", "carry": "parcel", "check": {"term": "tag", "value": "звезда", "miss": "exchange"}},
					{"id": "sell_both", "label": "Продать обе закупщику за {resale} ₽ наличными",
						"transfer": {"from": "contact", "to": "hero", "amount": "resale"}, "result": "resold",
						"line": "Закупщик увёз обе. На весах остались ленты и твоя подпись."},
				]},
			"exchange": {"anchor": "town:berezovka:neighbors", "offset": Vector2(-2.7, 2.2), "person": "berezovka.015",
				"caption": "Не та корзина у лавки", "prop": "parcel",
				"line": "«Перевернули корзину. Это наша. Вот нужная с меткой {tag}. Замени, пока повар не пустил чужие грибы в суп».",
				"actions": [{"id": "swap", "label": "Вернуть чужую корзину и забрать нужную", "next": "deliver"}]},
			"deliver": {"anchor": "town:yar:neighbors", "offset": Vector2(2.7, 2.4), "person": "yar.011",
				"caption": "Грибы для кухни", "prop": "receipt",
				"line": "«Ленту оставь на гвозде. Дно совпало с накладной, грибы наши».",
				"actions": [{"id": "deliver", "label": "Передать корзину и получить {pay} ₽", "result": "delivered",
					"transfer": {"from": "owner", "to": "hero", "amount": "pay"}}]},
			"followup": {"anchor": "stop:yar_station", "offset": Vector2(4.5, 3.8), "person": "yar.011",
				"caption": "Повар сверил две накладные", "prop": "receipt",
				"actions": [{"id": "replace", "label": "Оплатить новую закупку ({restitution} ₽)", "next": "done",
					"transfer": {"from": "hero", "to": "owner", "amount": "restitution"},
					"line": "Повар вычеркнул сумму из книги. Запись о двух корзинах оставил."}]},
		},
		"results": {
			"delivered": {"today": "На кухню ушла корзина с нужной меткой.", "tomorrow": "Повар подварил соус и записал тебя как поставщика, который читает накладные."},
			"resold": {"today": "Закупщик рассчитался за обе корзины.", "tomorrow": "«Закупщик пришёл с двумя одинаковыми лентами. Сегодня готовим без грибов. Новую закупку оплатишь ты».", "collect": true},
		},
	},
	"plyos_two_guest_lists": {
		"title": "Один автобус, два списка", "town": "plyos", "owner": "plyos.011", "hours": [570, 1260],
		"terms": [
			{"first": 450, "second": 520, "ride": 330, "extra": 670, "restitution": 560, "group": "школьный кружок"},
			{"first": 490, "second": 590, "ride": 380, "extra": 750, "restitution": 640, "group": "соседи из общежития"},
		],
		"steps": {
			"offer": {"anchor": "town:plyos:neighbors", "offset": Vector2(-2.6, 2.7), "person": "plyos.011",
				"caption": "Организатор поездки к обсерватории", "prop": "receipt",
				"line": "«В Выселках ждут ночную экскурсию. Автобус один, мест по списку. Сначала поговори с теми, кто собирался ехать».",
				"actions": [{"id": "take_board", "label": "Забрать ведомость поездки", "next": "first_group", "carry": "receipt"}]},
			"first_group": {"anchor": "stop:vyselki_station", "offset": Vector2(-3.5, 4.4), "person": "vyselki.011",
				"caption": "Первая группа у остановки", "prop": "receipt",
				"line": "«Вместе впишемся. Вы только до купола довезите. Первый бинокль замёрз, пока автобус ждали».",
				"actions": [{"id": "promise_first", "label": "Записать всех и взять аванс {first} ₽", "next": "second_group",
					"transfer": {"from": "contact", "to": "hero", "amount": "first"}}]},
			"second_group": {"anchor": "town:vyselki:landmark", "offset": Vector2(3.1, 3.0), "person": "vyselki.015",
				"caption": "Ещё один список у обсерватории", "prop": "receipt",
				"line": "С другой стороны ждут {group}. «Платим отдельно. Нам сказали, весь автобус пока свободен». Ты знаешь, кому уже обещал места.",
				"actions": [
					{"id": "refuse_second", "label": "Сказать, что рейс уже обещан, и отказаться от аванса", "next": "dispatch",
						"line": "Второй список остался у группы. Первый у тебя."},
					{"id": "promise_second", "label": "Пообещать те же места и взять ещё {second} ₽", "next": "dispatch",
						"transfer": {"from": "contact", "to": "hero", "amount": "second"}, "set": {"double": true},
						"line": "Теперь у тебя два списка на одни сиденья и два аванса."},
				]},
			"dispatch": {"anchor": "stop:plyos_station", "offset": Vector2(-4.5, 3.5), "person": "plyos.011",
				"caption": "Сдача ведомости у автовокзала", "prop": "receipt",
				"line": "«Кого везём? Если списков два, лучше скажи при мне. Следующий круг стоит отдельно».",
				"actions": [
					{"id": "pay_one", "label": "Оплатить рейс первой группы ({ride} ₽)", "requires": {"double": false},
						"transfer": {"from": "hero", "to": "owner", "amount": "ride"}, "result": "single"},
					{"id": "pay_both", "label": "Показать оба списка и оплатить два рейса ({extra} ₽)", "requires": {"double": true},
						"transfer": {"from": "hero", "to": "owner", "amount": "extra"}, "result": "double_honored"},
					{"id": "vanish", "label": "Спрятать ведомость и уйти с авансом", "result": "missing_bus",
						"line": "У водителя осталась пустая ведомость, а у групп твоя фамилия."},
				]},
			"followup": {"anchor": "town:plyos:neighbors", "offset": Vector2(3.0, 2.7), "person": "plyos.011",
				"caption": "Организатор со списками после ночи", "prop": "receipt",
				"actions": [{"id": "make_good", "label": "Возместить сорванный выезд ({restitution} ₽)", "next": "done",
					"transfer": {"from": "hero", "to": "owner", "amount": "restitution"}}]},
		},
		"results": {
			"single": {"today": "Первый рейс оплачен, второй ты обещать не стал.", "tomorrow": "Организатор принёс фотографию первой группы и приколол её к ведомости."},
			"double_honored": {"today": "Оба аванса пошли на два отдельных рейса.", "tomorrow": "У организатора два билета на разные рейсы. Он помнит второй список и что ты его всё-таки оплатил."},
			"missing_bus": {"today": "Аванс остался у тебя, выезд остался без оплаты.", "tomorrow": "«До обсерватории ехать было не на чем. Списки у меня. Пока не возместишь поездку, второй ведомости не дам».", "collect": true},
		},
	},
	"log_film_in_carriage": {
		"title": "Кино в вагончике", "town": "tumannyi_log", "owner": "tumannyi_log.011", "hours": [720, 1320],
		"terms": [
			{"advance": 490, "electric": 280, "cloth": 140, "restitution": 430, "fault": "розетка греется даже без проектора"},
			{"advance": 550, "electric": 320, "cloth": 170, "restitution": 480, "fault": "удлинитель искрит от чайника"},
		],
		"steps": {
			"offer": {"anchor": "town:tumannyi_log:neighbors", "offset": Vector2(3.0, 3.3), "person": "tumannyi_log.011",
				"caption": "Механик планирует кинопоказ", "prop": "receipt",
				"line": "«В Торфяном ждут фильм. Коробка в вагончике, а лавка даёт свет по квитанции. Вот деньги на вечер. Остаток твой, если покажете кино».",
				"actions": [{"id": "take_float", "label": "Взять проекторный наряд и {advance} ₽", "next": "carriage",
					"transfer": {"from": "owner", "to": "hero", "amount": "advance"}}]},
			"carriage": {"anchor": "town:torfyanoe:landmark", "offset": Vector2(-3.6, 2.8), "person": "torfyanoe.012",
				"caption": "Проектор у вагончика", "prop": "parcel",
				"line": "«На коробке написано „Мелодрама“. Внутри запасной ремень. В записке сказано, что {fault}. Посмотри, что предлагает лавка».",
				"actions": [{"id": "check_socket", "label": "Осмотреть проектор, забрать квитанцию лавки", "next": "bill", "carry": "parcel"}]},
			"bill": {"anchor": "town:torfyanoe:neighbors", "offset": Vector2(-3.3, 2.9), "person": "torfyanoe.015",
				"caption": "Лавка со счётом за электричество", "prop": "receipt",
				"line": "«Из лавки проведу отдельный кабель за {electric} ₽. За такую розетку я не подпишусь. Или берите полотно на стену: во дворе уже есть отдельное питание».",
				"actions": [
					{"id": "pay_power", "label": "Оплатить отдельный кабель ({electric} ₽)", "next": "inside_show",
						"transfer": {"from": "hero", "to": "contact", "amount": "electric"}},
					{"id": "rent_cloth", "label": "Взять полотно во двор за {cloth} ₽", "next": "yard_show",
						"transfer": {"from": "hero", "to": "contact", "amount": "cloth"}},
					{"id": "keep_float", "label": "Оставить проектор в коробке и забрать весь аванс",
						"result": "abandoned", "line": "Коробка осталась у вагона. Денег механика у лавки не было."},
				]},
			"inside_show": {"anchor": "town:torfyanoe:landmark", "offset": Vector2(-3.6, 2.8), "person": "torfyanoe.012",
				"caption": "Экран в вагончике", "prop": "parcel",
				"line": "«Чайник теперь на другом конце улицы. Подай свет, у нас первый ряд уже ногами дверь держит».",
				"actions": [{"id": "start", "label": "Подключить отдельное питание и запустить показ", "result": "carriage_show"}]},
			"yard_show": {"anchor": "stop:torfyanoe_station", "offset": Vector2(3.4, 5.0), "person": "torfyanoe.013",
				"caption": "Кино на белой стене во дворе", "prop": "parcel",
				"line": "«Скамейки вынесли. Если картинка перевёрнута, все решили, что так и снято».",
				"actions": [{"id": "start", "label": "Натянуть полотно и запустить проектор во дворе", "result": "yard_show"}]},
			"followup": {"anchor": "town:tumannyi_log:landmark", "offset": Vector2(-3.1, 3.1), "person": "tumannyi_log.011",
				"caption": "Механик с пустой афишей", "prop": "receipt",
				"actions": [{"id": "return_float", "label": "Вернуть деньги за отмену ({restitution} ₽)", "next": "done",
					"transfer": {"from": "hero", "to": "owner", "amount": "restitution"}}]},
		},
		"results": {
			"carriage_show": {"today": "Кино прошло в вагончике на отдельном кабеле.", "tomorrow": "Механик сверил квитанцию за кабель и оставил в афише вагончик."},
			"yard_show": {"today": "Фильм показали на белой стене во дворе.", "tomorrow": "Механик передвинул афишу к выходу во двор. Плата за полотно записана отдельно."},
			"abandoned": {"today": "Фильм отменён, аванс у тебя.", "tomorrow": "«По квитанции лавка денег не видела. Зрители сидели без фильма. Дальше без расчёта проектор не дам».", "collect": true},
		},
	},
	"kunis_fish_invoice": {
		"title": "Уха на два адреса", "town": "bereg", "owner": "bereg.011", "hours": [390, 1080],
		"terms": [
			{"pay": 620, "side": 390, "restitution": 870, "catch": "лещ и судак"},
			{"pay": 710, "side": 470, "restitution": 980, "catch": "линь и щука"},
		],
		"steps": {
			"offer": {"anchor": "town:bereg:neighbors", "offset": Vector2(-3.2, 3.7), "person": "bereg.011",
				"caption": "Кухня ждёт рыбу из Бухты", "prop": "receipt",
				"line": "«Заказ — {catch}. Ящик уже выписан на кухню. На причале любят предложить цену выше, но с подписью продавца адрес можно исправить».",
				"actions": [{"id": "invoice", "label": "Взять заказ и доверенность на поставку", "next": "pier", "carry": "receipt"}]},
			"pier": {"anchor": "town:bukhta:landmark", "offset": Vector2(-3.1, 2.6), "person": "bukhta.010",
				"caption": "Ящик у рыбного причала", "prop": "parcel",
				"line": "«На этикетке {catch}. Тут сосед вёз пустой ящик в другую кухню и спрашивал, не перепутали ли адрес».",
				"actions": [{"id": "check", "label": "Сверить ящик с заказом и принять груз", "next": "rival", "carry": "parcel"}]},
			"rival": {"anchor": "town:bukhta:neighbors", "offset": Vector2(-2.7, 2.8), "person": "bukhta.015",
				"caption": "Другой покупатель у лавки", "prop": "receipt",
				"line": "«Мне тоже рыба нужна. Если соседней кухне отдать ящик, в Кунисе можно показать старую накладную. Я за молчание плачу. Или сходи к поставщику за подписью».",
				"actions": [
					{"id": "original", "label": "Везти по исходному заказу", "next": "town_delivery"},
					{"id": "consent", "label": "Сходить к поставщику и запросить новый адрес", "next": "counter_sign"},
					{"id": "side_sale", "label": "Оставить ящик за {side} ₽ без подписи",
						"transfer": {"from": "contact", "to": "hero", "amount": "side"}, "result": "diverted",
						"line": "Покупатель забрал ящик и не забыл твою фамилию из накладной."},
				]},
			"counter_sign": {"anchor": "town:bukhta:landmark", "offset": Vector2(-3.1, 2.6), "person": "bukhta.010",
				"caption": "Поставщик может изменить накладную", "prop": "receipt",
				"line": "«Подпишу новую. Ящик делить не надо. Старый заказ закрой печатью, иначе в Кунисе ждут до обеда».",
				"actions": [{"id": "sign", "label": "Получить подпись и закрыть исходный заказ", "next": "authorized"}]},
			"authorized": {"anchor": "town:bukhta:neighbors", "offset": Vector2(-2.7, 2.8), "person": "bukhta.015",
				"caption": "Доставка по подписанному адресу", "prop": "receipt",
				"line": "«Вот теперь всё есть. За дорогу заплачу сразу, старый заказ поставщик отменил».",
				"actions": [{"id": "give", "label": "Сдать ящик по новой накладной, взять {side} ₽",
					"transfer": {"from": "contact", "to": "hero", "amount": "side"}, "result": "authorized"}]},
			"town_delivery": {"anchor": "town:bereg:neighbors", "offset": Vector2(-3.2, 3.7), "person": "bereg.011",
				"caption": "Кунисская кухня принимает груз", "prop": "receipt",
				"line": "«Этикетка совпала. Если пока в посуду поставишь, дети решат, что это аквариум».",
				"actions": [{"id": "give", "label": "Сдать груз по заказу и получить {pay} ₽",
					"transfer": {"from": "owner", "to": "hero", "amount": "pay"}, "result": "accepted"}]},
			"followup": {"anchor": "town:bereg:landmark", "offset": Vector2(-3.4, 3.2), "person": "bereg.011",
				"caption": "Повар с недоставленной накладной", "prop": "receipt",
				"actions": [{"id": "make_good", "label": "Возместить пропавшую поставку ({restitution} ₽)", "next": "done",
					"transfer": {"from": "hero", "to": "owner", "amount": "restitution"}}]},
		},
		"results": {
			"accepted": {"today": "Рыба доехала до кухни Куниса по исходному заказу.", "tomorrow": "На кухне записали вес ящика. Повар помнит поставку по твоей подписи."},
			"authorized": {"today": "Заказ закрыт, ящик доставлен по новому подписанному адресу.", "tomorrow": "Повар получил вторую накладную и вычеркнул доставку. Долг не записал."},
			"diverted": {"today": "Ты отдал ящик без подписи, забрал плату и оставил исходный заказ открытым.", "tomorrow": "«На рынке показали этикетку с твоей подписью. Ящик видели, кухни он не дошёл. Следующую поставку не доверю до расчёта».", "collect": true},
		},
	},
}
