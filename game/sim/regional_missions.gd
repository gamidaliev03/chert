extends RefCounted

const Campaign = preload("res://sim/campaign.gd")
const Transport = preload("res://sim/transport.gd")
const Population = preload("res://sim/population.gd")

const PLACES := {
	"apartment": "САДОВАЯ, 12", "pawnshop": "ЛОМБАРД", "greenhouse": "ТЕПЛИЦЫ ЖЕНИ",
	"hotel": "ГОСТИНИЦА У МОРЯ", "garage": "ГАРАЖ ПЕТРОВИЧА",
	"record_store": "ЗВУК И СВЕТ", "club_bereg": "КЛУБ У НАБЕРЕЖНОЙ",
	"island_office": "АДВОКАТУРА",
}

var campaign: Campaign
var transport: Transport
var population: Population
var state: Dictionary
var last_line: String

func _init(story: Campaign, transit: Transport, citizens: Population) -> void:
	campaign = story
	transport = transit
	population = citizens
	state = campaign.state.get_or_add("regional_missions", {
		"earrings": "apartment", "pledged_by_hero": false, "mother_agreed": false, "lawsuit_docs": [],
		"forgiven": false, "bouquet": "zhenya", "bouquet_accepted": false, "contact_lesson": false,
		"garage_since": -1, "records": "record_store", "club_deal": false, "club_ready": false,
	})

func panel(site: String) -> Dictionary:
	if campaign.progress.intro != "passed" or campaign.progress.ending != "" or (not PLACES.has(site) and site != "family"):
		return {}
	if site not in ["apartment", "pawnshop", "family"] and not campaign.progress.missions.has("m06"):
		return {}
	var line: String
	var options: Array = []
	match site:
		"apartment":
			line = "Валентина проверяет коробочку на комоде и перебирает бумаги."
			if state.earrings == "apartment" and not state.forgiven:
				options.append(["Взять коробочку с серьгами", "take_earrings"])
				options.append(["Спросить про семейную историю серёг", "talk_earrings"])
			elif state.earrings == "hero":
				options.append(["Лично вернуть серьги", "return_earrings"])
			elif state.earrings == "pawnshop" and not state.forgiven:
				options.append(["Рассказать, где серьги", "confess"])
			elif state.earrings == "station_bail":
				line = "Коробочка пуста. Серёжки записали в залог в дежурной части."
			var family := str(state.get("family_contract", ""))
			if family.is_empty() and (not state.pledged_by_hero or state.forgiven):
				options.append(["Попросить маму взять 20 000 ₽ на ремонт стиралки", "ask_family"])
			elif not family.is_empty():
				var due := campaign.ledger.amount_due(family, _now())
				if due > 0:
					options.append(["Закрыть семейный кредит · %d ₽" % due, "repay_family"])
				if int(state.get("mother_paid", 0)) > 0 and not state.get("family_refunded", false):
					line = "Валентина кладёт перед тобой квитанцию. «Вот мои деньги за твою стиралку. Машинка, кстати, до сих пор прыгает»."
					options.append(["Вернуть маме её %d ₽" % int(state.mother_paid), "refund_mother"])
				elif state.get("family_repaired", false):
					line = "Валентина запускает отжим. Впервые за год машинка стоит на месте."
				elif due == 0:
					line = "«Кредит закрыл. А мастер когда придёт?»"
				if not state.get("family_repaired", false):
					options.append(["Оплатить мастера и ремонт · 12 000 ₽", "repair_washer"])
			options.append(["Собрать действующие договоры", "collect_docs"])
			if not state.mother_agreed and (state.forgiven or not state.pledged_by_hero):
				options.append(["Предложить маме поехать на остров", "invite_mother"])
		"family":
			if not campaign.ledger.credit.document().is_empty():
				return {"title":"СЕМЕЙНЫЙ КРЕДИТ","line":"«Тём, без паспорта нас развернут. Он где-то в «"+str(campaign.ledger.credit.document().name)+"»?»","options":[]}
			line = "«Двадцать тысяч на меня, подпись твоя тоже. Через три дня банку двадцать три. Двенадцать отдашь мастеру. Остальное придержи на платёж». Валентина придвигает телефон."
			if str(state.get("family_contract", "")).is_empty() and (not state.pledged_by_hero or state.forgiven):
				options.append(["Обещать платить и забрать деньги", "accept_family"])
		"pawnshop":
			line = "Оценщик протирает стекло. Под стеклом лежит подушечка для серёг."
			if state.earrings == "hero" and not state.pledged_by_hero:
				options.append(["Заложить серьги за 4 200 ₽", "pawn"])
			elif state.earrings == "pawnshop":
				options.append(["Выкупить серьги за 4 700 ₽", "buyback"])
		"greenhouse":
			line = "Женя накрывает букет старой газетой. «Они в гостинице его до дождя ждут»."
			if not state.bouquet_accepted:
				options.append(["Взять букет для гостиницы", "take_bouquet"])
			elif state.bouquet == "olya" and not state.contact_lesson:
				options.append(["Вернуть Жене 1 200 ₽ за букет", "compensate_bouquet"])
				options.append(["Помочь Жене с сортировкой вместо платы", "help_zhenya"])
		"hotel":
			line = "В холле пахнет мокрыми цветами. У окна Оля ищет зарядку."
			if state.bouquet == "hero":
				options.append(["Сдать букет администратору за 1 600 ₽", "deliver_bouquet"])
				options.append(["Подарить букет Оле", "gift_bouquet"])
		"garage":
			line = "Петрович держит пустую коробку от ключей. На асфальте мешки с песком."
			if state.garage_since < 0:
				options.append(["Договориться встретить Петровича у последнего автобуса", "garage_arrange"])
			elif not campaign.progress.missions.has("m09"):
				if transport.arrived_at("hero", "tumannyi_log_station", "bus", int(state.garage_since)):
					options.append(["Успеть поговорить с Петровичем после автобуса", "garage_bus"])
				if int(_now() - state.garage_since) >= 1440:
					options.append(["Зайти за Петровичем на следующее утро", "garage_morning"])
		"record_store":
			line = "У двери стоит подписанная коробка пластинок для диджея."
			if state.records == "record_store":
				options.append(["Забрать коробку пластинок", "pickup_records"])
		"club_bereg":
			line = "У пульта диджей. Оля проверяет, видно ли столы с танцпола."
			if not state.club_deal and not state.club_ready:
				options.append(["Договориться о доле в кассе", "club_agree"])
			if state.records == "hero":
				options.append(["Передать диджею пластинки", "deliver_records"])
			if state.club_ready and not campaign.progress.missions.has("m10"):
				options.append(["Выйти к гостям и провести начало вечера", "host_club"])
				options.append(["Принять бесплатный зал для компании", "free_club"])
		"island_office":
			line = "Адвокат кладёт на стол папку. «Все договоры, которые принесли, сейчас сверим»."
			if transport.arrived_at("hero", "advokatura_pier", "ferry") and not campaign.progress.missions.has("m11"):
				if campaign.ledger.consultation_available(_now()) and _has_bank_docs():
					options.append(["Подписать документы по личным банковским кредитам", "sign_bank"])
				options.append(["Закончить консультацию без списания", "consult"])
	return {"title": PLACES.get(site, "СЕМЕЙНЫЙ КРЕДИТ"), "line": line, "options": options}

func act(site: String, action: String) -> bool:
	var allowed: bool = false
	for option in panel(site).get("options", []):
		if option[1] == action:
			allowed = true
			break
	if not allowed:
		return false
	last_line = ""
	match action:
		"ask_family":
			return true
		"accept_family":
			var id := campaign.ledger.issue("bank", "valentina", "bank", 20000, _now(), {"guarantor":"hero", "consent":true, "site":"home"})
			if id.is_empty():
				return false
			campaign.ledger.transfer("valentina", "hero", 20000, "family_loan_proceeds", true)
			state.family_contract = id
			population.observe("family_loan_promised", "home", _now(), ["valentina"], {"contract":id})
			last_line = "Валентина перевела 20 000 ₽. Номер банка и срок записаны в Чёртофон."
		"repay_family":
			var id := str(state.family_contract)
			if campaign.ledger.repay(id, "hero", campaign.ledger.amount_due(id, _now()), _now()) <= 0:
				last_line = "На полный платёж денег не хватает. Часть можно внести в Чёртофоне."
				return false
			population.observe("family_loan_settled", "home", _now(), ["valentina"], {"contract":id})
			last_line = "Мама сложила оплаченную квитанцию в шкатулку."
		"repair_washer":
			if not campaign.ledger.transfer("hero", "washer_service", 12000, "family_repair"):
				last_line = "Мастер ждёт 12 000 ₽ за ремонт."
				return false
			state.family_repaired = true
			last_line = "Мастер забрал деньги. Мама поставила стирку."
			population.observe("family_washer_repaired", "home", _now(), ["valentina"], {})
		"refund_mother":
			if not campaign.ledger.transfer("hero", "valentina", int(state.mother_paid), "family_refund"):
				last_line = "На возврат её денег пока не хватает."
				return false
			state.family_refunded = true
			last_line = "«Сошлось». Валентина пересчитала деньги и убрала квитанцию."
			population.observe("family_refunded", "home", _now(), ["valentina"], {})
		"take_earrings":
			state.earrings = "hero"
			last_line = "Коробочка лежит у тебя в кармане."
		"talk_earrings", "return_earrings":
			state.earrings = "apartment"
			state.forgiven = true
			last_line = "«Помню первый поезд в Брод. Я в этих серьгах ехала, билет зажала в рукаве»."
			_event("m07", "restored", site, ["valentina"])
		"confess":
			state.forgiven = true
			last_line = "«Квитанцию хотя бы сохранил? Ладно. У меня есть время до выходных»."
			_event("m07", "confessed", site, ["valentina"])
		"pawn":
			var ledger := campaign.ledger
			if not ledger.state.wallets.has("pawnshop"):
				ledger.state.wallets.pawnshop = 12000
			if not ledger.transfer("pawnshop", "hero", 4200, "earrings_pledge"):
				return false
			state.earrings = "pawnshop"
			state.pledged_by_hero = true
			state.earrings_receipt = "receipt-149"
			last_line = "Оценщик отсчитал 4 200 ₽ и выдал квитанцию №149."
		"buyback":
			if not campaign.ledger.transfer("hero", "pawnshop", 4700, "earrings_buyback"):
				return false
			state.earrings = "hero"
			state.erase("earrings_receipt")
			last_line = "Оценщик вернул коробочку. Её ещё надо отнести домой."
		"collect_docs":
			state.lawsuit_docs.clear()
			for contract in campaign.ledger.state.contracts.values():
				if contract.closed == "" and ("hero" in [contract.borrower, contract.guarantor] or contract.borrower == "valentina"):
					state.lawsuit_docs.append(str(contract.id))
			last_line = "В папке договоров: %d." % state.lawsuit_docs.size()
		"invite_mother":
			state.mother_agreed = true
			last_line = "«На причале встретимся. Только посади меня у борта»."
		"take_bouquet":
			state.bouquet_accepted = true
			state.bouquet = "hero"
			last_line = "Женя передал букет. Его ждут в гостинице Куниса."
		"deliver_bouquet":
			if not campaign.ledger.state.wallets.has("hotel"):
				campaign.ledger.state.wallets.hotel = 16000
			if not campaign.ledger.transfer("hotel", "hero", 1600, "bouquet_delivery"):
				return false
			state.bouquet = "hotel"
			state.contact_lesson = true
			_event("m08", "delivered", site, ["zhenya"])
			last_line = "Букет приняли и заплатили 1 600 ₽. Женя пришлёт адрес телефонной лавки."
		"gift_bouquet":
			state.bouquet = "olya"
			campaign.apply("meet", "olya")
			campaign.use_resource("olya", "hotel_access")
			_event("m08", "shifted_cost", site, ["olya"])
			last_line = "Оля забрала букет. В гостинице осталась квитанция о недоставке."
		"compensate_bouquet", "help_zhenya":
			if action == "compensate_bouquet":
				if not campaign.ledger.transfer("hero", "zhenya", 1200, "bouquet_compensation"):
					return false
			state.contact_lesson = true
			last_line = "«Договорились. Я пришлю адрес телефонной лавки»."
		"garage_arrange":
			state.garage_since = _now()
			campaign.apply("meet", "petrovich")
			last_line = "Петрович ждёт после автобуса у гаража. Утром он снова будет на месте."
		"garage_bus":
			_event("m09", "caught_bus", site, ["petrovich"])
			last_line = "«Всё-таки доехал. Держи ключ от сарая, мне он уже не нужен»."
			campaign.use_resource("petrovich", "shed")
		"garage_morning":
			_event("m09", "next_morning", site, ["petrovich"])
			last_line = "«Вчера последний рейс ушёл. Утром меньше шума. Заходи»."
		"pickup_records":
			state.records = "hero"
			last_line = "Ты взял коробку. Адрес клуба написан на конверте верхней пластинки."
		"deliver_records":
			state.records = "dj"
			state.club_ready = true
			last_line = "Диджей ставит первую пластинку. В зале включается танцпол."
		"club_agree":
			state.club_deal = true
			last_line = "Диджей согласен отдать 20 000 ₽, если ты запустишь вечер."
		"host_club":
			if state.club_deal and campaign.ledger.transfer("club", "hero", 20000, "club_share"):
				_event("m10", "windfall", site, ["olya"])
				last_line = "Первые гости вышли на танцпол. Диджей отдал согласованные 20 000 ₽."
			else:
				_event("m10", "hosted", site, ["olya"])
				last_line = "Гости остались танцевать. Утром пульт нужно вернуть диджею."
		"free_club":
			campaign.apply("meet", "olya")
			campaign.use_resource("olya", "club_room")
			_event("m10", "shifted_cost", site, ["olya"])
			last_line = "Оля оставляет компании зал и сама договаривается с охраной."
		"sign_bank":
			var cleared: Array[String] = campaign.ledger.discharge_personal_bank(_now(), state.lawsuit_docs)
			var left := campaign.ledger.liability(_now())
			last_line = "Закрыто личных необеспеченных договоров: %d. Остаток обязательств: %d ₽." % [cleared.size(), left]
			_event("m11", "debt_relief" if not cleared.is_empty() else "consulted", site, ["valentina"] if state.mother_agreed else [])
		"consult":
			_event("m11", "consulted", site, ["valentina"] if state.mother_agreed else [])
			last_line = "Адвокат записал, как добраться до причала и к кому обратиться по оставшимся долгам."
	return true

func _event(id: String, outcome: String, site: String, witnesses: Array) -> void:
	if campaign.complete_mission(id, outcome):
		population.observe(outcome, site, _now(), witnesses, {"mission": id})

func _has_bank_docs() -> bool:
	for id in state.lawsuit_docs:
		var contract: Dictionary = campaign.ledger.state.contracts.get(id, {})
		if contract.get("kind", "") == "bank" and contract.get("closed", "?") == "":
			return true
	return false

func _now() -> int:
	return int(campaign.state.get("minute", 0))


func advance_family(minute: int) -> void:
	var id := str(state.get("family_contract", ""))
	if id.is_empty() or state.has("mother_paid"):
		return
	var contract: Dictionary = campaign.ledger.state.contracts.get(id, {})
	if contract.is_empty() or contract.closed != "" or minute <= int(contract.due):
		return
	var amount := mini(2400, campaign.ledger.balance("valentina"))
	var paid := campaign.ledger.repay(id, "valentina", amount, minute)
	state.mother_paid = paid
	population.observe("family_loan_overdue", "home", minute, ["valentina"], {"contract":id, "paid":paid})
