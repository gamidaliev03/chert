extends RefCounted

const Story := preload("res://sim/serial_scenes.gd")
const OUTCOMES := {
	"alone": ["Частный рейс", "1 пассажир из 12",
		"Катер сделал круг по бухте. На обратном пути ты махал с борта. Мама помахала в ответ, но, как потом выяснилось, она отгоняла осу."],
	"together": ["Места хватило", "Двенадцать человек. Один билет.",
		"Рита протянула маме общее фото. Та два раза пересчитала всех по головам. «Одиннадцать. Тём, мы кого-то на берегу забыли!» — «Мам, а себя ты посчитала?»"],
	"surprise": ["Первый отпуск", "Капитан Валентина",
		"Мама впервые увидела с воды дом, где прожила двадцать восемь лет. «А у нас, оказывается, с кухни на маяк вид. Надо же было шторку отодвинуть»."],
	"picnic": ["Береговой флот", "Двенадцать складных стульев",
		"Костя встал на ящик, свернул газету в подзорную трубу и отдал команду к отплытию. Вы полчаса плыли на стульях. Санька укачало."],
	"skim": ["Представительские расходы", "Взял за организацию",
		"Ты вернул талон и выписал себе премию. Рита попросила вывернуть карманы. Ты вывернул один. «Тём, а вторая рука у тебя зачем за спиной?»"],
}
const GUESTS := ["valentina", "rita", "sanya", "lekha", "olya"]


static func act(run, verb: String) -> bool:
	var f: Dictionary = run.data.flags
	match str(run.data.phase):
		"reveal":
			f.ticket = "front" if verb == "delegate" else verb
			run.campaign.apply("meet", "mikhailych")
			run.campaign.use_resource("mikhailych", "charter")
			run.campaign.use_resource("rita", "guest_roll")
			if verb == "delegate" and int(run.week.state.trust.get("lekha", 0)) >= 0 and f.report != "name_everyone":
				f.escort = "lekha"
				run.trust("lekha", 1, "Лёха согласился заехать за Валентиной к Садовой.")
				run.finish("cashier", verb, "Лёха заберёт маму. Тебя ждут на причале.", 5)
				_arrange(run)
			else:
				var text := "Ты вписал маму первой. Забери её на Садовой."
				if verb == "delegate":
					text = "Лёха отказался быть извозчиком. Придётся заехать самому."
				if verb == "reverse":
					text = "Твоё имя на билете. Маму всё равно нужно забрать."
				run.finish("pickup", verb, text, 12 if verb == "reverse" else 1)
		"pickup":
			f.escort = verb
			var line := ""
			if verb == "escort":
				run.trust("valentina", 3, "Артём вернулся за Валентиной и помог с кастрюлей.")
				line = "Мама рядом. На Садовой садитесь на автобус до набережной."
			elif verb == "petrovich":
				run.trust("valentina", 2, "Артём помог Валентине сесть к Петровичу. Кастрюля заняла второе место.")
				line = "Петрович отвезёт маму к столу. Встреться с ней на набережной."
			else:
				run.trust("valentina", -3, "Артём оставил маму с кастрюлей у подъезда.")
				run.data.standing = mini(100, int(run.data.standing) + 9)
				line = "Валентина поедет сама. Гости собираются на причале."
			_arrange(run)
			run.last_line = line
		"reckoning":
			return _answer(run, verb)
		"cashier":
			# Only the first visit counts. A deposit cannot turn into a
			# second 50,000 or disappear when a player changes their mind.
			if not run.data.has("at_desk"):
				run.data.at_desk = _snapshot(run)
			if verb == "stay":
				run.data.phase = "shore"
				run.last_line = "Зайди к капитану и реши, куда отправить остаток."
				return true
			if verb == "self_pay":
				# Two ordinary, ledger-backed 50k instalments. Nobody else's
				# share can be passed off as a personal gift.
				var missing := int(run.diverted())
				if not run.prepared() or int(run.campaign.progress.dock_paid) != 0 or run.cash() < 100000 + missing:
					return false
				if not run.campaign.apply("dock_payment") or not run.campaign.apply("dock_payment"):
					return false
				if missing > 0:
					run.ledger.transfer("hero", "depot_union", missing, "reimburse_stamps")
				for c: Dictionary in run.data.claims:
					if c.answer == "donate" and int(c.amount) > 0:
						run.ledger.transfer("passenger_fund", c.person, int(c.amount), "give_back_share")
				f.self_paid = true
				f.returned_grants = missing + int(run.fund())
				run.trust("rita", 2, "Артём оплатил катер сам и сдал все деньги в кассу взаимопомощи.")
				run.trust("sanya", 2, "Санёк снял, как Артём сдержал слово, данное на стоянке.")
			elif verb == "pay":
				if not run.prepared() or not run.campaign.apply("dock_payment", "passenger_fund"):
					return false
				if int(run.campaign.progress.dock_paid) < 100000:
					run.last_line = "Бронь внесена. Ещё половина до посадки."
					return true
			if not run.campaign.can_board():
				run.last_line = "Михалыч ещё не получил всю сумму."
				return false
			var left := int(run.fund())
			if left > 0:
				run.ledger.transfer("passenger_fund", "depot_union", left, "return_change")
			if f.get("self_paid", false):
				run.finish("table", "self_pay", "Сто тысяч из своего кармана. Рита несёт нетронутый конверт к столу.", 0)
			else:
				run.finish("table", "ticket", "Катер оплачен. Один билет на всех. Вернись к столу.", 1)
		"table":
			f.guest = verb
			run.data.phase = "horn"
			run.last_line = "Ещё можно передумать. Окончательный выбор у штурвала."
		"horn":
			if verb == "change":
				run.data.phase = "table"
				run.last_line = "Никто пока не уехал. Вернись к гостям."
				return true
			if not run.campaign.can_board():
				return false
			if not run.campaign.progress.boarded and not run.campaign.apply("board"):
				return false
			if not run.campaign.apply("horn"):
				return false
			var choice := str(f.guest)
			if choice == "alone":
				run.trust("valentina", -7, "Артём заплатил за весь двор, а поехал один." if f.get("self_paid", false) else "Артём за счёт всего двора прокатился один.")
			elif choice == "surprise":
				run.trust("valentina", 5, "Артём уступил матери место у штурвала.")
			_finish(run, choice)
		"shore":
			if not run.data.has("at_desk"):
				run.data.at_desk = _snapshot(run)
			if verb == "back":
				run.data.phase = "cashier"
				run.last_line = "Решил всё-таки плыть."
				return true
			var premium := mini(10000, int(run.fund())) if verb == "skim" else 0
			if premium > 0:
				if not run.ledger.transfer("passenger_fund", "hero", premium, "party_commission"):
					return false
				f.premium = premium
				run.trust("rita", -5, "Артём сам назначил себе премию из денег на катер.")
			if run.fund() > 0:
				run.ledger.transfer("passenger_fund", "depot_union", run.fund(), "refund_grant")
			run.finish("shore", "stay", "Стол остался на пирсе. Деньги за катер пересчитаны.", 0)
			_finish(run, verb)
	return true


static func _arrange(run) -> void:
	var old: Dictionary = run.state.get("friday_promises", {})
	var f: Dictionary = run.data.flags
	var line := ""
	if f.get("rita_short", false):
		_claim(run, "share", "rita", "— Я три часа коробки таскала. Кто убрал со стола мои четыреста? Лёха, ты же видел, как я отошла.", 400)
	if f.get("sanya_paid", false):
		_claim(run, "window", "sanya", "— Костя сказал, места бесплатные. А я тогда за что тебе пятьсот отдал? Чтобы открыть окно?", 500)
	if old.get("mother") == "dodge" and f.escort != "lekha":
		_claim(run, "promise", "lekha", "— Ты маме в пятницу что сказал? Что я за ней заеду. Мне хотя бы смайлик пришли в следующий раз, когда мне куда-то надо.", 0)
	elif old.get("mother") == "help" and f.escort != "escort":
		line = "— А ведь я кастрюлю с ночи поставила у двери. Думала, мы вместе поедем."
		if f.escort == "ditch":
			line += " Соседу пришлось до автобуса меня провожать."
		else:
			line += " Столько всего хотела тебе по дороге рассказать."
		_claim(run, "mother", "valentina", line, 0)
	if f.report == "name_everyone":
		_claim(run, "list", "lekha", "— На мой телефон участковый звонил. Говорит, я тут учениями командую. Кто ему мой номер оставил?", 0)
	if old.get("club") in ["sponsor", "guest"]:
		var sponsor: bool = old.club == "sponsor"
		line = "— Пятьсот ты у меня в пятницу взял. А вот куда вешать вывеску клуба, не сказал. Михалыч говорит, что я перепутала катер." if sponsor else "— Дай посмотреть на список. Я здесь где? За место у окна я ещё в пятницу пятьсот дала."
		_claim(run, str(old.club), "olya", line, 0, _contract(run, "olya"))
	if old.get("boss") in ["fuel", "kick"]:
		var id := _contract(run, "tolya")
		if not id.is_empty():
			line = "— Толя с подстанции просил зачитать. «На топливо тебе я дал. А ты, выходит, в катер залил?»"
			if old.boss == "kick":
				line += " Начальник передал, что стоя ему теперь удобнее работать."
			_claim(run, "fuel", "driver_kostya", line, 0, id)
	var timur := str(f.get("timur_contract", ""))
	if run.ledger.amount_due(timur, run.now()) > 0:
		_claim(run, "freight", "timur", "— Я уже и стул принёс, и грузчикам сам заплатил. Говори, где мой аванс?", 0, timur)
	for key: String in run.data.cases:
		if int(run.data.cases[key].pocket) <= 0:
			continue
		match key:
			"flowers":
				_claim(run, "flowers", "olya", "Оля ставит на стол твой букет. Валентина читает открытку вслух. «Любимой В. Зуевой». Оля спрашивает, давно ли ты зовёшь её Валей.", 0)
			"depot":
				_claim(run, "depot", "driver_kostya", "— За мной женщина с ребёнком шла до самого причала. Показала второй корешок на это же место. Два километра объяснял, что у катера нет верхней полки.", 0)
			"linen":
				_claim(run, "linen", "lipki.025", "— Нашла прачка метку. Выходит, мы за свой же свёрток заплатили? Тогда с тебя очередь за полотенцами в понедельник.", 0)
			"music":
				_claim(run, "music", "valentina", "— Мне из клуба прислали запись. Ну, думаю, наконец услышу себя молодой. А там конь поёт. Похоже, конечно, но всё равно обидно.", 0)
			"fish":
				_claim(run, "fish", "mikhailych", "— Вот кастрюля. Ты лично объясни всем, почему в ухе отражается дно. Я своё отражение обычно только во время бритья вижу.", 0)
			"garage":
				_claim(run, "garage", "petrovich", "— Я тебе за хранение сумки заплатил. Внутри тетрадь твоей матери. В тетради — сколько ты ей должен. Прямо сюда вписать?", 0)
			"island":
				_claim(run, "island", "kosa.021", "— Я на пароме быстрее доехал, чем ты на берегу оправдание придумал. Копия для кассы у кого?", 0)
	if run.data.claims.is_empty():
		_claim(run, "clean", "rita", "— Деньги сошлись. Я даже позвала второго человека пересчитать, потому что первый был ты.", 0)
	run.data.phase = "reckoning"


static func _claim(run, key: String, who: String, text: String, amount: int, contract := "") -> void:
	run.data.claims.append({"key": key, "person": who, "line": text, "amount": amount, "contract": contract, "answer": ""})


static func _contract(run, lender: String) -> String:
	for c: Dictionary in run.state.contracts.values():
		if c.lender == lender and c.borrower == "hero" and c.closed == "":
			return str(c.id)
	return ""


static func _current(run) -> Dictionary:
	for claim: Dictionary in run.data.claims:
		if claim.answer == "":
			return claim
	return {}


static func target(run) -> Dictionary:
	var first := str(_current(run).get("person", "rita"))
	var guests := [first]
	for id: String in GUESTS:
		if id != first and guests.size() < 5:
			guests.append(id)
	return {"site": "banquet_table", "name": "Стол у катера", "objective": "Уладь дела за столом у катера",
		"people": guests, "speaker": first, "stop": "brod_pier"}


static func _amount(run, entry: Dictionary) -> int:
	return int(run.ledger.amount_due(entry.contract, run.now())) if entry.contract != "" else int(entry.amount)


static func scene(run) -> Dictionary:
	var entry := _current(run)
	var body := str(entry.line)
	var rows := []
	var due := _amount(run, entry)
	if entry.key == "clean":
		return {"title": "Рита", "body": body, "rows": [["clear", "Идти с Ритой в кассу"]]}
	if entry.contract != "" and due == 0:
		body = "— Вижу отметку об оплате. Умеешь удивлять."
		rows.append(["clear", "Показать квитанцию"])
	elif due > 0:
		if run.cash() >= due:
			rows.append(["payback", "Вернуть лично · %s ₽" % Story.money(due)])
			if entry.key in ["share", "window"] and run.fund() < 100000:
				rows.append(["donate", "Пустить деньги на катер · %s ₽" % Story.money(due)])
		else:
			body += "\nС тебя %s ₽. Сейчас их нет." % Story.money(due)
	if entry.key == "guest":
		rows.append(["keep", "Отдать Оле своё место у окна"])
	elif entry.key == "sponsor":
		rows.append(["keep", "Вывесить рекламу «Полночи»"])
	elif entry.key in ["promise", "mother", "list"]:
		rows.append(["keep", "Признаться при всех и извиниться"])
	elif Story.ROUTES.has(entry.key):
		rows.append(["keep", {
			"flowers": "Попросить Олю вручить букет маме",
			"depot": "Уступить место у окна ребёнку",
			"linen": "Кивнуть. Взять грязное бельё",
			"music": "Отдать маме пластинку и спеть вместе",
			"fish": "Переименовать уху в чай",
			"garage": "Сесть с мамой и сверить долги",
			"island": "Вернуть копию, расписаться у всех на виду",
		}[entry.key]])
	if entry.person != "lekha":
		rows.append(["blame", "«Это всё Лёха решал»"])
	else:
		rows.append(["blame", "«Санёк сам так сказал»"])
	rows.append(["dodge", "Сделать вид, что тебе звонят"])
	return {"title": Story.ACTOR_NAMES.get(entry.person, "За столом"), "body": body, "rows": rows}


static func _answer(run, verb: String) -> bool:
	var entry := _current(run)
	var who := str(entry.person)
	var due := _amount(run, entry)
	var name := str(Story.ACTOR_NAMES.get(who, "Гость"))
	var resolution := ""
	var severity := 0
	match verb:
		"clear":
			resolution = "В кассе всё сошлось."
		"payback":
			if entry.contract != "":
				if run.ledger.repay(entry.contract, "hero", due, run.now()) != due:
					return false
			elif not run.ledger.transfer("hero", who, due, "party_refund_" + str(entry.key)):
				return false
			resolution = "Артём вернул %d ₽ при всех." % due
			severity = 4
		"donate":
			if not run.deposit("hero", due, "Отдали в кассу · " + name):
				return false
			resolution = "Артём по договорённости внёс %d ₽ в общую кассу." % due
			severity = 1
		"keep":
			resolution = "Артём извинился перед гостями за то, что давал обещания за других."
			if entry.key == "sponsor":
				run.data.flags.sponsor = true
				resolution = "Артём разрешил вывесить рекламу «Полночи». Михалыч сдвинул её за борт."
				run.trust("mikhailych", -2, "Артём пообещал клубу место для рекламы на чужом катере.")
			elif entry.key == "guest":
				run.data.flags.guest_olya = true
				resolution = "Артём уступил своё место Оле."
			elif Story.ROUTES.has(entry.key):
				resolution = {
					"flowers": "Оля сама подарила Валентине букет. Артём держал вазу.",
					"depot": "Артём согласился ехать стоя. Ребёнку досталось место у окна.",
					"linen": "У Артёма в руках оказались два мешка. Один с бельём, второй с чеками.",
					"music": "Валентина начала песню. Сын помнил только припев и громче всех ждал его.",
					"fish": "Вместо ухи Артём разлил по кружкам крепкий чай с укропом.",
					"garage": "На последнем листе тетради Артём нашёл расписку за первую двойку.",
					"island": "На глазах двора Артём вернул адвокату второй экземпляр.",
				}[entry.key]
				run.data.flags["resolved_" + str(entry.key)] = true
				if entry.key == "flowers":
					run.trust("valentina", 2, resolution)
			severity = 2
		"blame":
			var victim := "sanya" if who == "lekha" else "lekha"
			entry.scapegoat = victim
			var id_name := str(Story.ACTOR_NAMES[victim])
			resolution = "Артём свалил вину на друга. %s слышал каждое слово." % id_name
			run.trust(victim, -5, resolution)
			run.week.state.trust[victim] = int(run.week.state.trust.get(victim, 0)) - 12
			if victim == "lekha":
				run.week.state.bag_revoked = true
			severity = -1
		"dodge":
			resolution = "Артём ушёл от разговора. %s заметил%s, что экран телефона не горел." % [name, "а" if who in ["olya", "valentina", "rita"] else ""]
			severity = -3
	if entry.key == "list":
		run.week.state.trust.lekha = int(run.week.state.trust.get("lekha", 0)) - (2 if verb == "keep" else 8)
	if due > 0 and entry.contract == "" and verb in ["blame", "dodge"]:
		var id: String = run.ledger.issue(who, "hero", "tab", due, run.now(), {"site": who})
		if not id.is_empty():
			run.state.contracts[id].meeting = "brod_pier"
			run.state.contracts[id].purpose = "party_refund"
			entry.contract = id
	entry.answer = verb
	entry.result = resolution
	entry.minute = run.now()
	run.trust(who, severity, resolution, "Южная набережная")
	if severity < 0:
		run.data.standing = mini(100, int(run.data.standing) + 5)
	run.last_line = resolution
	if _current(run).is_empty():
		run.data.phase = "cashier"
		run.last_line += " Михалыч ждёт у кассы."
	return true


static func _guests(run) -> Dictionary:
	var f: Dictionary = run.data.flags
	var facts := {"escort": str(f.escort), "sponsor": bool(f.get("sponsor", false)),
		"guest_olya": bool(f.get("guest_olya", false)), "tricks": 0, "regional": "", "share": ""}
	for claim: Dictionary in run.data.claims:
		if Story.ROUTES.has(claim.key) and claim.answer == "keep" and facts.regional == "":
			facts.regional = str(claim.result)
		if claim.answer in ["dodge", "blame"]:
			facts.tricks += 1
		if claim.key == "share":
			facts.share = str(claim.answer)
	return facts


static func _snapshot(run) -> Dictionary:
	# Copy plain values, never IDs of live bindings, ledger or NPC objects.
	return {"guests": _guests(run), "debt": int(run.ledger.liability(run.now())), "cash": int(run.cash()),
		"fund": int(run.fund()), "diverted": int(run.diverted()), "paid": int(run.campaign.progress.dock_paid),
		"sailed": bool(run.campaign.progress.get("sailed", false)), "ready": bool(run.prepared()),
		"mother": int(run.data.trust.get("valentina", 0)), "rita": int(run.data.trust.get("rita", 0)),
		"first": run.data.flags.get("ticket") == "front"}


static func memories(f: Dictionary, id: String, self_paid: bool, debt: int) -> Array[String]:
	var lines: Array[String] = []
	if f.escort == "escort":
		lines.append("Подъезд опустел вовремя. Маму с кастрюлей ты забрал сам.")
	elif f.escort == "lekha":
		lines.append("Лёха сдержал данное за него слово и заехал за мамой.")
	elif f.escort == "petrovich":
		lines.append("Петрович привёз маму и опоздал в гараж. Впервые за год его похвалили за опоздание.")
	else:
		lines.append("Валентина добралась сама. Стеклянная крышка осталась в автобусе.")
	if f.get("sponsor", false):
		lines.append("На фотографиях с пирса читается только вывеска клуба «Полночь».")
	if f.get("guest_olya", false) and id == "alone":
		lines.append("Оля сняла твой пустой борт и переслала в общий чат.")
	if self_paid:
		lines.append("Двор получил свои деньги обратно. На чеке за все 100 000 ₽ одно имя — Артём Зуев.")
	if f.regional != "":
		lines.append(str(f.regional))
	if f.share != "":
		lines.append({"payback": "Рита пересчитала свои 400 ₽. На этот раз их было четыреста.",
			"donate": "Рита всё-таки получила свои 400 ₽ обратно." if self_paid else "Рита вложила свою долю в общую кассу.",
			"blame": "Лёха слышал, как на него свалили пропажу денег. Сумку он больше не даст.",
			"dodge": "Рита записала 400 ₽ в долг. Причал она запомнила."}.get(f.share, "Рита забрала ведомость."))
	if int(f.tricks) > 0:
		lines.append("Вопросов без ответа на причале · %d." % int(f.tricks))
	if debt > 0:
		lines.append("В день проводов долгов на %s ₽. Договоры остались в телефоне." % Story.money(debt))
	else:
		lines.append("Впервые за эти дни в списке долгов пусто.")
	return lines


static func _finish(run, id: String) -> void:
	var outcome: Array = OUTCOMES[id]
	var debt := int(run.ledger.liability(run.now()))
	var lines := memories(_guests(run), id, bool(run.data.flags.get("self_paid", false)), debt)
	lines.append("Про твои проводы услышали в мэрии Куниса. Двери открыты после знакомства с пятью пивоварнями.")
	run.data.ending = id
	run.finish("done", id, outcome[1], 20 if id in ["skim", "alone"] else 1)
	run.data.result = {"id": id, "title": outcome[0], "subtitle": outcome[1], "body": outcome[2], "lines": lines,
		"standing": int(run.data.standing), "debt": debt, "cases": run.data.cases.size(), "day": int(run.state.day)}
