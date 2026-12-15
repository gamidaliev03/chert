extends RefCounted

# Each address is resolved by the same 3D world as the actual shop or bus stop.
# No coordinates are serialized. A carried object and the people present are
# properties of the scene, not additional permanent copies of that object/NPC.
const CHAPTERS := [
	"Сказано на весь двор", "Стол под лестницей", "Хватай звезду",
	"Коробка без дна", "На троих", "Бесплатная реклама",
	"Двенадцать стульев", "С чужих слов", "У мамы всё записано",
	"Первая печать", "Вторая печать", "Третья печать",
	"На обороте", "Билет на одного", "До последнего гудка",
]
const MAIN := {
	"invite": ["taxi_stand", "Санёк у таксистов", "Найди Санька у таксистов", ["sanya", "driver_kostya"]],
	"list": ["food_court", "Рита в ТЦ", "Найди Риту под лестницей ТЦ", ["rita", "lekha"]],
	"crane": ["fairground", "Кран на ярмарке", "Достань звезду на ярмарке", ["varya"]],
	"load": ["food_court", "Лёха с коробкой", "Верни магнит Лёхе в ТЦ", ["lekha", "rita"]],
	"deliver": ["store", "Лавка «Хлеб»", "Отнеси коробку к лавке «Хлеб»", ["brod.195"]],
	"split": ["food_court", "Расчёт под лестницей", "Раздели с Ритой 1 200 ₽", ["rita", "lekha"]],
	"car": ["taxi_stand", "Костя у машины", "Возьми афиши у Кости", ["driver_kostya"]],
	"chairs": ["brod_market", "Киоск Тимура", "Поговори с Тимуром на рынке", ["timur"]],
	"report": ["precinct", "Дежурная часть", "Дай объяснение Лаврину", ["officer_lavrin"]],
	"home": ["family_door", "Валентина у дома", "Найди маму у подъезда", ["valentina"]],
	"reveal": ["food_court", "Стол под лестницей", "Покажи Рите три печати", ["rita", "lekha"]],
	"pickup": ["family_door", "Валентина с кастрюлей", "Забери маму у подъезда", ["valentina"]],
	"cashier": ["banquet_desk", "Михалыч у кассы", "Найди кассу на причале", ["mikhailych"]],
	"table": ["banquet_table", "Общий стол", "Скажи тост за общим столом", ["valentina", "rita", "sanya", "lekha", "olya"]],
	"horn": ["banquet_horn", "Штурвал катера", "Поднимись на борт и дай гудок", ["mikhailych"]],
	"shore": ["banquet_desk", "Касса понтона", "Верни капитану талон", ["mikhailych"]],
}
const POSTERS := [
	["poster_pole", "Остановка «Садовая»", "Мимо остановки на Садовой", ["brod.044"]],
	["poster_gate", "Подстанция скорой", "Мимо ворот подстанции", ["brod.045"]],
	["poster_stop", "Автостанция", "До автостанции", ["brod.046"]],
]
const ROUTES := {
	"depot": ["Билет без места", "Заводское", "zavodskoe_rail_station",
		"Рабочая электричка. В пачке билетов один пассажир числится дважды."],
	"linen": ["Полотенце с гербом", "Липки", "lipki_station",
		"В бане Липок шьют флаги. У хозяйки пропал лучший отрез."],
	"fish": ["Уха без рыбы", "Рыжий Яр", "yar_station",
		"Рыбаки хотят видеть улов. Договорись с Михалычем на мосту."],
	"flowers": ["Зонтик на двоих", "Цветущий Сад", "sad_station",
		"Женя передаёт букет в гостиницу Куниса. На открытке знакомая фамилия."],
	"music": ["Белая сторона", "Кунис", "bereg_station",
		"Виниловую пластинку нужно поставить в клубе. На второй стороне записан тост."],
	"garage": ["Последний рейс", "Ольховка", "olkhovka_station",
		"Петрович ищет автобус с пропавшим пассажиром. Ищи его у гаража."],
	"island": ["Второй экземпляр", "Остров адвокатуры", "advokatura_pier",
		"Адвокат встретит тебя у трапа. Паром идёт с Южной набережной. Билет на остров включает обратный рейс."],
}
const JOURNEYS := {
	"depot": ["platform", "Контролёр у платформы", "Найди контролёра в Заводском", ["zavodskoe.024"]],
	"linen": ["bath_lobby", "Семейная баня", "Зайди к хозяйке бани в Липках", ["lipki.025"]],
	"linen_find": ["bath_bench", "Скамейка у лавки", "Загляни под скамейку у лавки", []],
	"linen_return": ["bath_lobby", "Семейная баня", "Верни свёрток хозяйке бани", ["lipki.025"]],
	"fish": ["fish_market", "Михалыч у моста", "Удочка ждёт в Рыжем Яру", ["mikhailych"]],
	"flowers": ["greenhouse", "Женя в теплицах", "Забери цветы у Жени", ["zhenya"]],
	"flowers_hotel": ["hotel", "Оля у гостиницы", "Довези букет в Кунис", ["olya"]],
	"music": ["record_store", "Звук и свет", "Забери пластинку в Кунисе", ["bereg.024"]],
	"music_club": ["club_bereg", "Клуб у набережной", "Передай запись Оле в клубе", ["olya"]],
	"garage": ["garage", "Гараж Петровича", "Найди гараж в Ольховке", ["petrovich"]],
	"garage_stop": ["garage_stop", "Сумка из автобуса", "Осмотри остановку Ольховки", []],
	"garage_return": ["garage", "Гараж Петровича", "Вернись в гараж с сумкой", ["petrovich"]],
	"island": ["island_landing", "Адвокат у трапа", "Найди адвоката у парома", ["kosa.021"]],
}
const ACTOR_NAMES := {
	"sanya": "Санёк", "driver_kostya": "Костя", "rita": "Рита", "lekha": "Лёха",
	"varya": "Тётя Варя", "brod.195": "Продавец", "timur": "Тимур",
	"officer_lavrin": "Юрий Лаврин", "valentina": "Валентина", "mikhailych": "Михалыч",
	"olya": "Оля", "zhenya": "Женя", "petrovich": "Петрович",
	"zavodskoe.024": "Контролёр", "lipki.025": "Банная смена",
	"bereg.024": "Звукорежиссёр", "kosa.021": "Адвокат",
}
const WITHHOLD := ["depot_short", "linen_sell", "fish_soup", "flowers_gift", "music_ad", "garage_rent", "island_sale"]


static func target(run) -> Dictionary:
	var phase := str(run.data.phase)
	var row: Array = MAIN.get(phase, [])
	var stop := "brod_station"
	if phase == "route":
		var selected := str(run.data.selected)
		var step := str(run.data.route_steps.get(selected, selected))
		row = JOURNEYS.get(step, [])
		if not row.is_empty():
			stop = "bereg_station" if step == "flowers_hotel" else str(ROUTES[selected][2])
	elif phase == "posters":
		row = POSTERS[clampi(int(run.data.flags.get("posted", 0)), 0, POSTERS.size() - 1)]
	elif phase in ["cashier", "table", "horn", "shore"]:
		stop = "brod_pier"
	if row.is_empty():
		return {}
	return {"site": row[0], "name": row[1], "objective": row[2], "people": row[3],
		"speaker": row[3][0] if not row[3].is_empty() else "", "stop": stop}


static func scene(run) -> Dictionary:
	var f: Dictionary = run.data.flags
	var w: Dictionary = run.week.state
	var rows: Array = []
	var body := ""
	var title := ""
	match str(run.data.phase):
		"invite":
			body = "Санёк включает запись. Твой голос гремит на всю стоянку.\n«Завалю смену — вывезу весь двор на катере. За мой счёт!»\n— Я в списке первый. Костя уже отменил халтуру."
			if run.campaign.progress.job_decision.get("outcome") == "kick":
				body += " Начальник просил передать, что у него тоже след остался."
			rows = [["promise", "«За мой. Рите так и передай»"]]
			if run.ledger.balance("sanya") >= 500:
				rows.append(["collect", "Взять с Санька 500 ₽ за бронь"])
			else:
				body += "\nСанёк показывает пустой кошелёк. «Только без предоплаты, ладно?»"
		"list":
			body = "— Двенадцать мест. Я записала одиннадцать фамилий. Последнее место попросят отдельно.\nРита переворачивает лист. На месте печати дырка в форме звезды."
			if f.get("sanya_paid", false):
				body += " «Санёк уже скинул тебе деньги. Не делай круглые глаза»."
			rows = [["list", "Взять лист и узнать про звезду"]]
			if run.rita_can_lend():
				rows.append(["borrow", "Занять у Риты 500 ₽ до послезавтра"])
		"crane":
			body = "— У нас на ярмарке кто что поймал, тот с тем и ушёл. Я, например, с мужем. Шесть лет уже не могу обменять.\nПод стеклом крутится красная звезда с магнитом."
			if w.items.magnet.holder == "hero":
				body = "— Ты же уже забрал звезду. Дай сюда ведомость, прижмём."
				rows = [["found", "Поставить оттиск своим магнитом"]]
			else:
				rows = [["play_crane", "Поймать звезду в автомате"], ["sweep", "Подмести павильон за звезду"]]
		"load":
			body = "— Лист под пресс, звезду сверху. Вон твой оттиск. А теперь помоги отнести коробку до «Хлеба». За разгрузку дадут 1 200 на троих."
			if w.favor_done:
				body = "— Ту коробку в «Хлебе» приняли. Теперь давай наконец посчитаемся."
				rows = [["receipt", "Показать квитанцию от разгрузки"]]
			elif not run.task_free():
				body += "\nУ тебя уже есть дело. Закончи его или отмени в журнале."
			else:
				rows = [["rush", "«За минуту!» · премия 300 ₽"], ["usual", "«Без гонок, там же посуда»"]]
		"split":
			body = "— Раз, два, три. Лёхе, тебе и мне. Смотри, как легко считается.\nРита отошла за пакетами. Лёха ждёт у выхода."
			if w.promised_shares.has("favor"):
				body = "Рита достаёт старый чек. «За разгрузку мы уже считались. Напомнить, как?»"
				rows = [["remember", "Свериться со старым чеком"]]
			else:
				rows = [["fair", "Каждому по 400 ₽"], ["keep_rita_share", "Сложить две доли себе · 800 ₽"]]
		"car":
			body = "— Афиши клеить поздно. Я в каждой точке оставил по человеку. Покажешь рулон на ходу и махнёшь рукой.\nОт Садовой мимо подстанции до автостанции. Пешком тоже можно."
			if w.vehicle.is_empty() and not w.keys_revoked:
				rows.append(["borrow_car", "Взять ключи у Кости · машина у ТЦ"])
			elif run.week.has_transport():
				rows.append(["my_car", "«Машина у меня уже есть»"])
			rows.append(["walk", "Идти пешком с афишами"])
		"chairs":
			body = "— Дюжина складных стульев. Один оставлю себе. На чём я, по-твоему, весь день сижу?\nТимур суёт тебе конверт с 5 000 ₽ на доставку. «Понесёшь сам — сэкономим»."
			if f.get("wheel", false):
				body += " «В багажник всё влезет. Я уже мерил»."
			if run.ledger.balance("timur") < 5000:
				body = "Тимур открывает пустую кассу. «Стулья в машину я уже отнёс. Обратно из принципа не понесу»."
				rows = [["drivers", "Отправить стулья с попуткой"]]
			else:
				rows = [["drivers", "Передать 5 000 ₽ грузчикам"], ["pocket", "Взять 5 000 ₽ в долг · вернуть 5 500 ₽"]]
		"report":
			body = "— Зуев, на подстанцию пришло одиннадцать заявок на выходной. Причина одна — «морские учения». Кто придумал?\nЛаврин прикрывает ладонью смешок."
			if not w.statements.is_empty():
				body = "— Нашёл твоё объяснение в старом деле. Про учения там ни слова. С кем ты это всё затеял?"
			rows = [["own_role", "«Учения мои. Остальные поверили»"], ["name_everyone", "Продиктовать Лаврину весь список"], ["silent", "«Заявление надо в двух экземплярах?»"]]
		"home":
			body = "— Погоди, шарф поправлю. Вот. Теперь видно, что ты взрослый самостоятельный человек.\nВалентина отдаёт старый конверт кассы взаимопомощи. «Сорок тысяч на прогулку. Ещё три печати по двадцать — и поплывёте»."
			var earrings := str(run.missions.state.earrings)
			if earrings == "station_bail":
				body += " «Залог за тебя я уже оставила»."
			elif earrings == "pawnshop":
				body += " «Шкатулка пустая. Что скажешь?»"
			rows = [["truth", "Показать список и рассказать про деньги"], ["hide", "Спрятать список. «Своих везу»"]]
		"route":
			return _regional(run)
		"reveal":
			body = "Рита переворачивает билет. «В. Зуева. Проработала на раздаче двадцать восемь лет. Ни разу не была на воде».\n— Мы скинулись, чтобы впервые вывезти твою маму. А ты решил, что провожаем тебя?"
			if int(run.data.trust.get("rita", 0)) < 0:
				body += " «И все недостачи я записала»."
			rows = [["front", "Вписать маму первой"], ["reverse", "Зачеркнуть «В.» и вписать «А.»"]]
			if run.state.get("friday_promises", {}).get("mother") == "dodge":
				body += "\nЛёха показывает сообщение. «А с чего это я повезу кастрюлю?»"
				rows.append(["delegate", "Уговорить Лёху забрать маму"])
		"pickup":
			body = "— Сынок, я уже три раза переоделась. Всё думала, ты за рулём будешь или с сумками. Бери кастрюлю, я крышку придержу."
			if run.state.get("friday_promises", {}).get("mother") == "help":
				body += " «Вообще-то ты ещё в пятницу обещал за мной заехать»."
			rows = [["escort", "Отвезти маму на причал"], ["ditch", "«Я на минуту. Ты езжай сама»"]]
			if run.data.cases.get("garage", {}).get("outcome") == "garage_honest":
				body += "\nС улицы два коротких гудка. Петрович, как и обещал, подогнал машину."
				rows.insert(1, ["petrovich", "Помочь маме сесть в машину Петровича"])
		"cashier":
			return _desk(run)
		"table":
			body = "Мама уже раскладывает бутерброды. «А где сесть, чтобы не мешать? У вас же праздник».\nМихалыч протянул единственный билет. По нему можно взять на борт ещё одиннадцать человек."
			if f.get("self_paid", false):
				body = "Рита возвращает деньги в конверт. «Чек на сто тысяч. За его счёт. Вы посмотрите, у Санька даже запись кончилась от удивления».\nМама прячет глаза. «А что же ты теперь до получки есть будешь?»"
			rows = [["together", "Взять весь двор. Мама первая"], ["alone", "«Катер на одного. Ошибка кассы»"]]
			if run.trusted():
				rows.append(["surprise", "Отдать маме штурвал и фотоаппарат"])
			elif f.get("ticket") != "front":
				body += "\nУ штурвала место только для первого в списке. Там твоё имя."
			elif int(run.data.trust.get("valentina", 0)) <= 0:
				body += "\nМама качает головой. «За штурвал? После всего этого я лучше здесь посижу»."
			else:
				body += "\nКлюч от штурвала у Риты. «Тём, я тебе уже один раз доверилась»."
		"horn":
			body = "От штурвала ещё видно стол. Рука Михалыча замерла над швартовым."
			body += " На борту только ты и капитан." if f.guest == "alone" else " Мама спрятала билет в рукав."
			rows = [["horn", "Дать гудок и отчалить"], ["change", "Передумать и вернуться к столу"]]
		"shore":
			body = "— Бронь не возвращаю. Остальное пересчитаем при всех. У этих людей, между прочим, термосы с собой. Можно и здесь погулять."
			rows = [["picnic", "Вернуть остаток в общую кассу"]]
			if run.fund() > 0:
				rows.append(["skim", "Записать себе «накладные» · %s ₽" % money(mini(10000, run.fund()))])
			rows.append(["back", "Снова попросить катер"])
	return {"title": title, "body": body, "rows": rows}


static func _desk(run) -> Dictionary:
	var paid := int(run.campaign.progress.dock_paid)
	var common := int(run.fund())
	var need := maxi(0, 100000 - paid - common)
	var ship_ok: bool = run.prepared()
	var rows := []
	var body := "— За катер сто тысяч. Половина бронь, вторая перед посадкой. Хоть все двенадцать, хоть один с билетом.\nКасса двора · %s ₽. Внесено · %s ₽." % [money(common), money(paid)]
	if run.campaign.progress.get("sailed", false):
		return {"title": "Михалыч", "body": "— На твоё имя рейс уже погашен. Видишь там белую полосу на воде? А стол ещё до вечера твой.",
			"rows": [["stay", "Устроить праздник на берегу"]]}
	if not ship_ok:
		body += " Нужны три печати и услуги трёх друзей. Проверь список в телефоне."
	elif paid >= 100000:
		rows.append(["seat", "Забрать билет на борт"])
	else:
		if paid == 0:
			body += " Бронь не возвращается."
		if need > 0:
			body += "\nИз твоего кармана потребуется %s ₽." % money(need)
		if run.cash() >= need:
			var own := maxi(0, 50000 - common)
			var label := "Оплатить бронь" if paid == 0 else "Закрыть остаток"
			label += " · 50 000 ₽ из кассы" if own == 0 else " · %s ₽ из кассы и %s ₽ своих" % [money(50000 - own), money(own)]
			rows.append(["pay", label])
		else:
			body += " Своих денег не хватает. Можешь остаться на берегу."
		if paid == 0:
			var pocket := int(run.diverted())
			var own := 100000 + pocket
			if run.cash() >= own:
				body += "\nИли выполни обещание. Двор получит деньги обратно."
				if pocket > 0:
					body += " Из твоего кармана ещё %s ₽ за отложенные себе печати." % money(pocket)
				rows.append(["self_pay", "«За мой счёт». Заплатить лично · %s ₽" % money(own)])
			else:
				body += "\nДо оплаты целиком за свой счёт не хватает %s ₽." % money(own - run.cash())
	if paid < 100000 or not ship_ok:
		rows.append(["stay", "Устроить праздник на берегу"])
	return {"title": "Михалыч", "body": body, "rows": rows}


static func _regional(run) -> Dictionary:
	var id := str(run.data.selected)
	var step := str(run.data.route_steps.get(id, id))
	var rows := []
	var body := ""
	var regional: Dictionary = run.missions.state
	match step:
		"depot":
			body = "— Наш ревизор нашёл в ведомости двенадцать мест и одиннадцать человек. Положи корешок на свет. На каждом свой компостер."
			if run.arrived("zavodskoe_rail_station", "train"):
				body += " «Раз на электричке приехал, свой билет тоже приложи»."
				rows.append(["depot_ride", "Сверить с билетом электрички"])
			rows.append(["play_print", "Совместить два оттиска"])
			rows.append(["depot_short", "Унести второй корешок · 5 000 ₽"])
		"linen":
			body = "— В подшивочной кто-то повесил вместо флага полотенце. Мужик в баню пришёл и унёс флаг. Поищи у скамейки, там вся смена остывает."
			rows = [["linen_take", "Осмотреть двор бани"]]
		"linen_find":
			body = "Под скамейкой два свёртка. На одном золотая бахрома, другой пахнет эвкалиптом. После стирки это единственная улика."
			rows = [["towel", "Взять свёрток с эвкалиптом"], ["banner", "Взять свёрток с бахромой"]]
		"linen_return":
			body = "— Ну хоть теперь кто-нибудь у нас по назначению вытрется?"
			if run.data.flags.get("cloth") == "banner":
				body += " Из кармана торчит герб Липок."
			rows = [["linen_help", "Развернуть ткань и помочь смене"], ["linen_sell", "Продать свёрток бане как новый · 5 000 ₽"]]
		"fish":
			body = "— Афишу читал? «Уха на борту». Поймай хоть что-то, а то буду варить афишу.\nМихалыч кладёт на ладонь тёплую от солнца катушку."
			rows = [["play_fish", "Вытащить рыбу"], ["fish_soup", "«Напиши в меню бульон» · 5 000 ₽"]]
		"flowers":
			body = "— Белые в гостиницу. Карточка снизу, не переворачивай. Женщина двадцать восемь лет всех кормила. Хоть раз пусть её обслужат."
			if regional.bouquet != "zhenya":
				body = "Женя сверяет прошлый заказ. «Значит, с букетом ты уже разобрался. У Оли в гостинице осталась копия»."
			rows = [["flowers_take", "Поехать в гостиницу Куниса"]]
		"flowers_hotel":
			body = "— На открытке «Зуевой». Вы с мамой на одну фамилию заказывали?\nОля уже нашла вазу в холле."
			if regional.bouquet == "hero":
				rows = [["flowers_deliver", "Сдать букет по адресу · 1 600 ₽"], ["flowers_gift", "Подарить Оле чужие цветы · 5 000 ₽"]]
			else:
				rows = [["flowers_copy", "Сверить квитанцию с копией"]]
				if regional.bouquet == "olya":
					body = "Оля показывает карточку. «Цветы ты уже отдал мне. А на гостиницу-то что записывать?»"
					rows = [["flowers_account", "Признать ошибку и передать весь грант"], ["flowers_copy", "Подписать копию · взять 5 000 ₽"]]
		"music":
			body = "— Запись голоса твоей матери. Прислони ухо, она поёт пока моет пол. С другой стороны реклама. Диджей в клубе крутит какую скажешь."
			rows = [["music_take", "Доставить пластинку в клуб"]]
		"music_club":
			body = "— Совместишь удар с риской — мамин голос пойдёт в зал. Промахнёшься, крутим «Пузырчатого коня». У них, кстати, гонорар."
			rows = [["play_music", "Свести пластинки"], ["music_ad", "Поставить рекламу · 5 000 ₽"]]
		"garage":
			body = "— Двенадцатого пассажира потеряли. А сумка его осталась в последнем автобусе. Карманы там двойные, не поленись."
			rows = [["garage_search", "Найти сумку на остановке"]]
			if run.arrived("olkhovka_station", "bus"):
				rows.push_front(["garage_bus", "Показать свой билет и спросить водителя"])
		"garage_stop":
			body = "На сумке буквы «В. З.». Под подкладкой пакетик лаврового листа и бумажка с датой. Твоя первая смена на скорой."
			rows = [["garage_pick", "Забрать сумку к Петровичу"]]
		"garage_return":
			body = "— Ну, нашёл пассажира? Сумка с тобой, а человек что, опять у плиты?"
			var good := "Отправить сумку маме" if run.data.ending != "" else "Попросить забрать маму от подъезда"
			rows = [["garage_honest", good], ["garage_rent", "Потребовать «за хранение» · 5 000 ₽"]]
		"island":
			body = "— В договоре один билет на группу. Первый, кто подаст гудок, и будет считаться организатором.\nАдвокат разворачивает второй лист. «За прогулку расписывались без вас»."
			if run.arrived("advokatura_pier", "ferry"):
				rows = [["island_stamp", "Сверить подписи на причале"], ["island_sale", "Унести экземпляр кассы · 5 000 ₽"]]
				if run.missions.panel("island_office").get("options", []).any(func(o): return o[1] == "sign_bank"):
					rows.push_front(["island_bank", "Разобрать личные кредиты"])
					body += "\nТолько сейчас можно списать кредиты без поручителей и залога. Подпишешь лист без них, и дело закроют."
				elif not run.campaign.progress.missions.has("m11"):
					body += "\nВыписка завершит консультацию. Для списания нужны договоры из дома и два личных кредита или один просроченный."
			else:
				if not run.campaign.progress.missions.has("m11"):
					body += "\nВыписка завершит консультацию. Для списания личных кредитов сначала возьми договоры дома и вернись на пароме."
				rows = [["island_walk", "Взять выписку без списания долгов"]]
	if run.data.ending == "":
		for choice: Array in rows:
			if choice[0] in WITHHOLD or (choice[0] == "flowers_copy" and regional.bouquet == "olya"):
				body += "\nЕсли возьмёшь 5 000 ₽ из гранта, на катер придёт только 15 000 ₽. При посадке недостачу покроешь сам."
				break
	return {"title": "", "body": body, "rows": rows}


static func money(amount: int) -> String:
	var out := str(amount)
	for i in range(out.length() - 3, 0, -3):
		out = out.insert(i, " ")
	return out
