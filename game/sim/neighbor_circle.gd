extends RefCounted

const Population := preload("res://sim/population.gd")
const Campaign := preload("res://sim/campaign.gd")
const Contacts := preload("res://sim/intercity_contacts.gd")
const DAY := 1440
const EVENTS := {
	"party_trick": -3, "party_favor": 3, "party_news": 0,
	"street_fare": 1, "street_phone": 1, "groceries_help": 1,
	"street_change": 1, "street_miscalculation": 0, "street_package": 1,
	"street_debt_repaid": 2, "neighbor_late": -2, "neighbor_return": 1,
	"neighbor_delivered": 3, "neighbor_short": -4, "neighbor_kept": -4,
	"neighbor_expired": -4, "neighbor_repaired": 1,
}
# Each wish in the saved census has a concrete private project and a reason
# for this particular payment. The receiver is drawn from the household's
# actual acquaintances, never from a second roster of disposable quest NPCs.
const PROJECTS := [
	{
		"title": "Ещё один круг", "purpose": "за колесо и две камеры", "amount": 670, "fee": 110,
		"line": "У меня велосипед с одной педалью. Вниз с горки ещё ничего. Домой приходится везти его на себе.",
		"ask": "Нашлось колесо от такой же «Камы». Через пару дней его приварят к тележке.",
		"thanks": "Сошлось. Передай, что колесо с барашками. Ключ больше не нужен.",
		"caught": "На ценнике мелом написано. Что, мел тоже подорожал?",
	},
	{
		"title": "Два места у сцены", "purpose": "за билеты на концерт", "amount": 1040, "fee": 180,
		"line": "Наши в клубе играют. Барабанщик мой сосед сверху. Очень хочу послушать его со стороны.",
		"ask": "Два билета отложены до завтрашнего вечера. На второе место голосованием выбрали мою маму.",
		"thanks": "Вот и хорошо. Первые два ряда теперь целиком из нашего подъезда.",
		"caught": "Сейчас узнаем, сколько за билет. Мама у меня в кассе работает.",
	},
	{
		"title": "Огурцы на весь двор", "purpose": "за рассаду и ящики", "amount": 490, "fee": 90,
		"line": "На кухне перец, в спальне помидоры. За столом одно место осталось. Скоро кабачки попросятся.",
		"ask": "Под рассаду сколотили ящики. Надо расплатиться, а я на другой конец города бегу.",
		"thanks": "До копейки. Первый огурец твой, остальные по списку.",
		"caught": "За каждый ящик одна сумма. Давай считать, пока все на месте.",
	},
	{
		"title": "К воде на рассвете", "purpose": "за два места на катере", "amount": 850, "fee": 140,
		"line": "На заставке телефона море. Из окна лужа. На воскресенье всё-таки хочу воды побольше.",
		"ask": "Договорились с капитаном на утренний рейс. Места держат без кассы, по знакомству.",
		"thanks": "Отлично. Подпишу конверт и отнесу капитану. Будут два места на носу.",
		"caught": "Капитан рядом. Говорит, комиссия у него только за перевес.",
	},
	{
		"title": "Под брезентом", "purpose": "за починку лодки", "amount": 760, "fee": 130,
		"line": "С прошлого лета лодка на двух табуретках. Из хорошего, ни разу не утонула.",
		"ask": "Лодка наконец держит воду с правильной стороны. Передашь за заплатки?",
		"thanks": "Сходится. Настолько хорошая заплатка, что лодку теперь жалко мочить.",
		"caught": "Смотри-ка, течь теперь в конверте. Эту чем латать?",
	},
	{
		"title": "Банк на кухне", "purpose": "за общий набор домино", "amount": 380, "fee": 80,
		"line": "По средам играем на кухне. Не хватает одной костяшки. Дубль шесть у нас теперь пуговица.",
		"ask": "Всем двором скинулись на приличное домино. Отнеси наш взнос, тебя тоже запишут в очередь.",
		"thanks": "Теперь у нас два комплекта. Если за соседним столом спорят, пересаживайся.",
		"caught": "В домино играешь? Тебе и без костяшек легко считать в свою пользу.",
	},
]

var people: Population
var campaign: Campaign
var contacts: Contacts
var shared: Dictionary
var state: Dictionary


func _init(population: Population, story: Campaign) -> void:
	people = population
	campaign = story
	shared = campaign.state
	contacts = Contacts.new(shared, people)
	state = shared.get_or_add("neighbor_circle", {})
	state.get_or_add("active", {})
	state.get_or_add("history", {})
	state.get_or_add("loans", {})


func project(id: String) -> Dictionary:
	var wish := str(people.current_profile(id).get("wish", ""))
	return PROJECTS[maxi(0, Population.WISHES.find(wish))]


func met(id: String) -> bool:
	return contacts.street.get(id, {}).has("met")


func introduce(id: String, place: String, now: int) -> bool:
	if id == "hero" or not people.people.has(id):
		return false
	if contacts.introduce(id, place, now):
		campaign.apply("meet", id)
		_wallet(id)
		return true
	_wallet(id)
	return false


func trust(id: String) -> int:
	var local := int(shared.get("relations", {}).get(id, {}).get("trust", 0))
	return local + int(shared.get("serial", {}).get("trust", {}).get(id, 0))


func _adjust(id: String, change: int) -> void:
	var all: Dictionary = shared.get_or_add("relations", {})
	var relation: Dictionary = all.get_or_add(id, {"trust": 0, "resentment": 0, "fear": 0, "obligation": 0})
	relation.trust = clampi(int(relation.get("trust", 0)) + change, -50, 50)
	if change < 0:
		relation.resentment = mini(50, int(relation.get("resentment", 0)) - change)


func _wallet(id: String) -> int:
	var amount := int(people.current_profile(id).get("wallet", 0))
	if id not in ["hero", "sanya"]:
		shared.wallets.get_or_add(id, amount)
	return campaign.ledger.balance(id)


func _ordinary(id: String) -> bool:
	var p := people.current_profile(id)
	return (not p.is_empty() and id.begins_with(str(p.settlement) + ".")
		and not p.get("patrol", false) and not p.has("employer")
		and condition(id) not in ["unconscious", "deceased"])


func condition(id: String) -> String:
	return str(shared.get("incidents", {}).get("casualties", {}).get(id, {}).get("status", ""))


func fact(id: String, minute: int, trouble_only := false) -> Dictionary:
	var reports: Array = shared.region_memories.get(id, [])
	var answer := {}
	var best := -INF
	var cleared := {}
	for i in range(reports.size() - 1, -1, -1):
		var memory: Dictionary = reports[i]
		var index := int(memory.event) - 1
		if index < 0 or index >= shared.region_events.size() or int(memory.minute) > minute or float(memory.confidence) < .4:
			continue
		var event: Dictionary = shared.region_events[index]
		var kind: String = event.kind
		var age := minute - int(event.minute)
		if age < 0 or age >= DAY * 3 or not EVENTS.has(kind) or str(event.details.get("line", "")).is_empty():
			continue
		var attitude := int(EVENTS[kind])
		var details: Dictionary = event.details
		var obligation := str(details.get("owner", details.get("contract", "")))
		if not obligation.is_empty():
			if kind in ["neighbor_repaired", "neighbor_return"]:
				cleared[obligation] = true
			elif attitude < 0 and cleared.has(obligation):
				continue
		if trouble_only and attitude >= 0:
			continue
		var direct := str(memory.source) == id
		var priority := float(absi(attitude)) * 520.0 - age + (600.0 if direct else 0.0)
		if priority <= best:
			continue
		best = priority
		answer = {
			"source": str(memory.source), "direct": direct, "event": event,
			"attitude": attitude, "confidence": float(memory.confidence),
			"line": str(event.details.line),
		}
	return answer


func source_line(news: Dictionary) -> String:
	if news.is_empty():
		return ""
	if news.direct:
		return "Мне пересказывать не надо, я всё помню. %s" % news.line
	var source: Dictionary = people.current_profile(str(news.source))
	return "Вот от кого я это знаю — %s. Слово в слово. «%s»" % [
		str(source.get("name", "соседи")), news.line]


func exchange(a: String, b: String, place: String, minute: int) -> bool:
	# Other incidents (restaurants, unreturned tools) retain the original
	# inter-city rules. All retellings share the same per-pair cooldown.
	var changed := contacts.exchange(a, b, place, minute)
	for pair in [[a, b], [b, a]]:
		var news := fact(pair[0], minute)
		if news.is_empty():
			continue
		var event: Dictionary = news.event
		if not people.share(pair[0], pair[1], minute, int(event.id)):
			continue
		changed = true
		var incident := str(event.details.get("incident", ""))
		var town := str(event.details.get("town", ""))
		if not incident.is_empty() and int(news.attitude) < 0 and people.people[pair[1]].settlement == town:
			campaign.reputation.record(town, "yard", pair[1], "broken_promise", incident,
				"rumor", pair[0], "conversation")
	return changed


func bill(id: String, now: int) -> Dictionary:
	# Fixed for the day, including after reloading or walking round the block.
	var index := posmod(id.hash() + floori(float(now) / DAY), 155)
	var first := 79 + index
	var second := 38 + posmod(index * 7, 51)
	var due := 500 - first - second
	var choices := [due + 20, due - 10]
	choices.insert(index % 3, due)
	return {"bread": second, "tea": first, "change": due, "choices": choices}


func help(id: String, bus: bool, place: String, now: int, task := "phone", answer := 0) -> bool:
	if not met(id) or angry(id):
		return false
	if task not in ["change", "package", "phone"]:
		return false
	var day := floori(now / float(DAY))
	var memory: Dictionary = contacts.street[id]
	if int(memory.get("last_help", -1)) == day:
		return false
	if bus and not campaign.ledger.transfer("hero", id, 40, "bus_fare"):
		return false
	memory.last_help = day
	var event := "street_fare" if bus else "street_" + task
	if event == "street_change" and answer != int(bill(id, now).change):
		event = "street_miscalculation"
	var reports := {
		"street_fare": "Артём выручил с проездом, когда не хватало сорока рублей.",
		"street_phone": "Артём дал позвонить домой, когда сел телефон.",
		"street_change": "Артём заметил, что в магазине недодали сдачу.",
		"street_miscalculation": "Артём хотел помочь со сдачей, но сам запутался в цифрах.",
		"street_package": "Артём помог перевязать коробку. Довёз бы ещё до дома!",
	}
	people.observe(event, place, now, [id], {"line":reports[event]})
	if event != "street_miscalculation":
		_adjust(id, 3)
	return true


func angry(id: String) -> bool:
	return (campaign.progress.distrust.has(id) or shared.get("personal_distrust", {}).has(id)
		or contacts.street.get(id, {}).get("fought", false) or trust(id) < -2)


func refusal(id: String, now: int) -> String:
	var p := people.current_profile(id)
	if p.is_empty() or not met(id):
		return "Мы хоть знакомы?"
	if angry(id) or campaign.reputation.denied_greeting(str(p.settlement), id):
		return "У нас с тобой расчёт простой. Ты своё слово уже давал."
	if contacts.heard_trouble(id, now):
		return "Уже слышно, как ты по счетам платишь. Я пока пас."
	var news := fact(id, now, true)
	if not news.is_empty() and (news.direct or trust(id) < 12):
		return "И после этого ты просишь денег? " + str(news.line)
	if p.get("patrol", false):
		return "Мы в патруле денег в долг не даём."
	if not _ordinary(id) and str(p.settlement) != "forest":
		return "Давай сначала закроем наши общие дела."
	var memory: Dictionary = contacts.street[id]
	if int(memory.get("last_credit", -1)) == floori(float(now) / DAY):
		return "Второй раз за день? У меня ещё и свои расходы есть."
	if p.limit == Population.LIMITS[2] and people.at(now, id).get("purpose") in ["to_work", "work_errand"]:
		return "Сейчас на работу. Загляни домой после смены."
	var goodwill := trust(id)
	if not news.is_empty():
		goodwill -= 2
	var known := fact(id, now)
	if int(known.get("attitude", 0)) >= 3:
		goodwill += 3
	if goodwill < 3 and (p.limit == Population.LIMITS[3] or posmod(id.hash(), 3) != 0):
		return "Имя я твоё уже знаю. А выручишь ли ты меня, когда мне понадобится?"
	if _wallet(id) < 500:
		return "Да у меня до получки меньше пятисот. Чем тут поможешь?"
	return ""


func credit_limit(id: String, now: int) -> int:
	if not refusal(id, now).is_empty():
		return 0
	var limit := 500
	if trust(id) >= 10:
		limit = 1500
	if trust(id) >= 16 and int(contacts.street[id].get("punctual", 0)) > 0:
		limit = 3000
	return mini(limit, floori(_wallet(id) / 500.0) * 500)


func issue(id: String, amount: int, place: String, now: int) -> String:
	if amount < 500 or amount % 500 != 0 or amount > credit_limit(id, now):
		return ""
	for debt: Dictionary in shared.contracts.values():
		if debt.lender == id and debt.borrower == "hero" and str(debt.closed).is_empty():
			return ""
	var contract := campaign.ledger.issue(id, "hero", "neighbor", amount, now, {"site": place})
	if contract.is_empty():
		return ""
	var p := people.current_profile(id)
	shared.contracts[contract].meeting = str(p.home_id)
	shared.get_or_add("npc_phone_names", {})[id] = p.name
	state.loans[id] = contract
	contacts.street[id].last_credit = floori(float(now) / DAY)
	contacts.street[id].address_known = true
	people.observe("street_credit_issued", place, now, [id], {"amount": amount, "contract": contract})
	return contract


func check_clock(now: int) -> bool:
	var changed := false
	if not state.active.is_empty() and now > int(state.active.due):
		_close("expired", now, 0)
		changed = true
	for id: String in state.loans.keys():
		var contract: Dictionary = shared.contracts.get(state.loans[id], {})
		if contract.is_empty():
			state.loans.erase(id)
			continue
		var closed := not str(contract.closed).is_empty()
		if not closed and now <= int(contract.due):
			continue
		if (not closed or not contract.settled_on_time) and not contract.get("neighbor_late", false):
			contract.neighbor_late = true
			_adjust(id, -7)
			people.observe("neighbor_late", contract.site, int(contract.due) + 1, [id],
				{"contract":contract.id, "line": "Артём занял %d ₽ на два дня и пропустил срок." % int(contract.original)})
			changed = true
		if closed:
			var prompt := bool(contract.settled_on_time)
			_adjust(id, 5 if prompt else 2)
			if prompt:
				var memory: Dictionary = contacts.street.get_or_add(id, {})
				memory.punctual = int(memory.get("punctual", 0)) + 1
			var line := "Артём вернул все %d ₽ к сроку." if prompt else "Артём всё-таки принёс %d ₽. Лучше поздно, чем никогда."
			people.observe("street_debt_repaid" if prompt else "neighbor_return",
				contract.site, int(contract.closed_at), [id], {"contract":contract.id, "line": line % int(contract.original)})
			state.loans.erase(id)
			changed = true
	return changed


func _recipient(owner: String, now: int, due: int) -> String:
	var local := people.current_profile(owner)
	if local.is_empty():
		return ""
	var family: Array = people.homes[local.home_id].residents
	# A late-night errand is offered only if the door is open tonight too.
	# Some neighbours now walk home after the last bus.
	var late := posmod(now, DAY) >= 21 * 60 or posmod(now, DAY) < 6 * 60
	for contact in [owner] + family:
		for id: String in people.people[contact].acquaintances:
			if (_ordinary(id) and people.people[id].settlement == local.settlement and not id in family
				and not angry(id) and repair_for(id).is_empty()
				and (not late or people.at(now, id).get("activity") == "home")
				and people.at(due - 5, id).get("activity") == "home"):
				return id
	return ""


func offer(id: String, now: int) -> Dictionary:
	if (not _ordinary(id) or not met(id) or trust(id) < 3 or angry(id)
		or not state.active.is_empty() or state.history.has(id)
		or campaign.progress.intro != "passed" or not fact(id, now, true).is_empty()):
		return {}
	var due := (floori(float(now) / DAY) + 1) * DAY + 23 * 60 + 55
	var contact := _recipient(id, now, due)
	if contact.is_empty():
		return {}
	var from := people.current_profile(id)
	var to := people.current_profile(contact)
	var plan := project(id)
	var amount := mini(int(plan.amount), floori((_wallet(id) - int(plan.fee)) / 10.0) * 10)
	if amount < 160:
		return {}
	return {
		"owner": id, "recipient": contact, "home": str(to.home_id), "town": str(from.settlement),
		"amount": amount, "fee": int(plan.fee), "purpose": str(plan.purpose), "title": str(plan.title),
		"accepted": now, "due": due,
	}


func accept(id: String, recipient: String, now: int) -> bool:
	var job := offer(id, now)
	if job.is_empty() or job.recipient != recipient:
		return false
	_wallet(recipient)
	if not campaign.ledger.transfer(id, "hero", int(job.amount) + int(job.fee), "neighbor_envelope"):
		return false
	state.active = job
	people.record_meeting(id, recipient, job.town, now, "call")
	people.observe("neighbor_expect", job.town, now, [id, recipient],
		{"amount": job.amount, "person": recipient, "owner": id, "due": job.due})
	return true


func deliver(recipient: String, choice: String, now: int) -> bool:
	var job: Dictionary = state.active
	if job.is_empty() or job.recipient != recipient or choice not in ["delivered", "short", "kept"]:
		return false
	if condition(recipient) in ["unconscious", "deceased"]:
		return false
	if now > int(job.due):
		check_clock(now)
		return false
	var payment := quote(job, choice)
	if payment > 0 and not campaign.ledger.transfer("hero", recipient, payment, "neighbor_handover"):
		return false
	_close(choice, now, payment)
	return true


func refund(recipient: String, now: int) -> bool:
	# If a recipient died after accepting the job, the door will never
	# answer again. A bank refund to the sender closes that obligation.
	if condition(recipient) != "deceased":
		return false
	var pending: bool = state.active.get("recipient", "") == recipient
	var job: Dictionary = state.active if pending else repair_for(recipient)
	if job.is_empty():
		return false
	var value := int(job.amount) + int(job.fee) if pending else int(job.balance)
	if not campaign.ledger.transfer("hero", job.owner, value, "neighbor_refund"):
		return false
	job.balance = 0
	job.refunded = now
	if pending:
		job.outcome = "returned"
		job.closed = now
		job.paid = 0
		state.history[job.owner] = job
		state.active = {}
	else:
		job.repaired = now
		if condition(job.owner) != "deceased":
			people.observe("neighbor_repaired", job.home, now, [job.owner],
				{"line":"Артём вернул недостачу на счёт отправителя.", "owner":job.owner})
	return true


func quote(job: Dictionary, choice: String) -> int:
	var amount := int(job.amount)
	match choice:
		"delivered":
			return amount
		"short":
			return amount - mini(250, floori(amount / 20.0) * 10)
	return 0


func _close(outcome: String, now: int, paid: int) -> void:
	var job: Dictionary = state.active
	var owner: String = job.owner
	var recipient: String = job.recipient
	job.outcome = outcome
	job.paid = paid
	job.balance = int(job.amount) - paid
	job.closed = now
	var center: Dictionary = people.people[owner]
	var incident := "neighbor/" + owner
	var line := "Артём вовремя передал %d ₽ %s." % [job.amount, job.purpose]
	if outcome == "delivered":
		_adjust(owner, 11)
		_adjust(recipient, 9)
	else:
		line = {
			"expired": "Артём взял %d ₽ %s и пропал." % [job.amount, job.purpose],
			"short": "Артём недодал %d ₽. Сказал, что это комиссия." % job.balance,
			"kept": "Артём оставил себе %d ₽ %s." % [job.amount, job.purpose],
		}[outcome]
		_adjust(owner, -18)
		_adjust(recipient, -13)
		for witness in [owner, recipient]:
			campaign.record_distrust(witness, line, owner)
		campaign.reputation.record(center.settlement, "yard", owner, "broken_promise", incident,
			"witness", "", "call", line)
		campaign.reputation.inform_circle(center.settlement, "neighbors", owner, incident, "call")
	# They compare the sum over the phone. Only they hear the outcome.
	people.observe("neighbor_" + outcome, job.home, now, [owner, recipient],
		{"owner":owner, "person":recipient, "town":job.town, "incident":incident, "line":line})
	state.history[owner] = job
	state.active = {}


func repair_for(recipient: String) -> Dictionary:
	for job: Dictionary in state.history.values():
		if job.recipient == recipient and int(job.balance) > 0:
			return job
	return {}


func repair(recipient: String, now: int) -> bool:
	var job := repair_for(recipient)
	if job.is_empty() or not campaign.ledger.transfer("hero", recipient, int(job.balance), "neighbor_repair"):
		return false
	job.paid = int(job.amount)
	job.balance = 0
	job.repaired = now
	_adjust(job.owner, 5)
	_adjust(recipient, 6)
	people.observe("neighbor_repaired", job.home, now, [job.owner, recipient],
		{"line":"Артём принёс недостающие деньги. Мы в расчёте.", "owner":job.owner})
	return true
