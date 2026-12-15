extends RefCounted

## What the player can put a hand on. All the choices come from the live
## simulation, including special cases on a second visit and personal loans.
## Each row is a short label, a physical prop, a motion, repetitions and tone.
const Story := preload("res://sim/serial_scenes.gd")
const Finale := preload("res://sim/serial_finale.gd")
const Brief := preload("res://core/passage/brief.gd")
const Supplies := preload("res://sim/serial_supplies.gd")
const CARDS := {
	"promise": ["Везу бесплатно", "phone", "listen", 1, 1],
	"collect": ["Взять за место", "deposit", "listen", 1, -1],
	"list": ["Список мест", "manifest", "slide", 1, 1],
	"borrow": ["Занять у Риты", "loan", "slide", 1, 0],
	"play_crane": ["Зацепить звезду", "hoist", "crane", 1, 1],
	"sweep": ["За уборку", "brush", "sweep", 2, 1],
	"found": ["Моя звезда", "star", "press", 1, 1],
	"rush": ["С премией", "fast_box", "press", 1, 0],
	"usual": ["Аккуратно", "box", "press", 1, 1],
	"receipt": ["Квитанция", "receipt", "slide", 1, 1],
	"fair": ["Поровну", "shares", "split", 3, 1],
	"keep_rita_share": ["Себе две доли", "double", "split", 3, -1],
	"remember": ["Старый чек", "bill", "slide", 1, 0],
	"borrow_car": ["Ключи Кости", "keys", "throw", 1, 0],
	"my_car": ["Своя машина", "wheel", "turn", 1, 0],
	"walk": ["Афиши в руки", "poster", "unroll", 1, 1],
	"drivers": ["Грузчикам", "chairs", "cart", 1, 1],
	"pocket": ["В карман", "pocket", "cart", 1, -1],
	"own_role": ["Моя затея", "badge", "stamp", 1, 1],
	"name_everyone": ["Весь список", "names", "stamp", 1, -1],
	"silent": ["Пустой бланк", "blank", "stamp", 1, 0],
	"truth": ["Показать маме", "manifest", "fold", 2, 1],
	"hide": ["Спрятать", "secret", "fold", 2, -1],
	"depot_ride": ["Мой билет", "pass", "punch", 1, 1],
	"play_print": ["Найти пару", "tickets", "punch", 2, 1],
	"depot_short": ["Унести корешок", "stub", "tear", 1, -1],
	"linen_take": ["Сушилка", "wash", "turn", 1, 0],
	"towel": ["Эвкалипт", "towel", "unroll", 1, 0],
	"banner": ["Бахрома", "banner", "unroll", 1, 0],
	"linen_help": ["Развесить", "lines", "pin", 3, 1],
	"linen_sell": ["Продать чужое", "roll", "fold", 2, -1],
	"play_fish": ["Тянуть леску", "fish", "fish", 1, 1],
	"fish_soup": ["Один бульон", "ladle", "scoop", 2, -1],
	"flowers_take": ["Собрать букет", "flower", "catch", 3, 1],
	"flowers_deliver": ["В гостиницу", "bouquet", "balance", 1, 1],
	"flowers_gift": ["Подарить Оле", "roses", "balance", 1, -1],
	"flowers_copy": ["Копия", "receipt", "stamp", 1, 0],
	"flowers_account": ["Признаться", "letter", "fold", 1, 1],
	"music_take": ["Достать пластинку", "sleeve", "unroll", 1, 1],
	"play_music": ["Тост", "vinyl", "music", 3, 1],
	"music_ad": ["Реклама", "advert", "music", 3, -1],
	"garage_search": ["Автобус", "bus", "drive", 1, 0],
	"garage_bus": ["Мой билет", "pass", "punch", 1, 1],
	"garage_pick": ["Открыть сумку", "bag", "zip", 1, 1],
	"garage_honest": ["Вернуть сумку", "bag", "throw", 1, 1],
	"garage_rent": ["За хранение", "tagged_bag", "throw", 1, -1],
	"island_stamp": ["Обе подписи", "deed", "stamp", 2, 1],
	"island_sale": ["Забрать копию", "duplicate", "tear", 1, -1],
	"island_bank": ["Списать долги", "credit", "tear", 2, 1],
	"island_walk": ["Выписка", "extract", "stamp", 1, 0],
	"front": ["Мама первая", "mother", "seal", 3, 1],
	"reverse": ["Себя первым", "hero", "seal", 3, -1],
	"delegate": ["Доверить Лёхе", "friend", "seal", 3, 1],
	"escort": ["Проводить", "pot", "balance", 1, 1],
	"petrovich": ["К Петровичу", "bus", "drive", 1, 1],
	"ditch": ["Пусть едет сама", "lid", "balance", 1, -1],
	"clear": ["Показать чек", "receipt", "slide", 1, 1],
	"payback": ["Вернуть лично", "repay", "split", 1, 1],
	"donate": ["В общую кассу", "fund", "split", 1, 1],
	"keep": ["Исполнить", "pass", "throw", 1, 1],
	"blame": ["Свалить вину", "names", "throw", 1, -1],
	"dodge": ["Якобы звонок", "phone", "listen", 1, -1],
	"seat": ["Билет на борт", "boarding", "punch", 1, 1],
	"pay": ["Оплатить", "fund", "pay", 1, 1],
	"self_pay": ["За свой счёт", "wallet", "pay", 2, 1],
	"stay": ["На берегу", "picnic", "turn", 1, 0],
	"together": ["Весь двор", "crowd", "seats", 3, 1],
	"alone": ["Только я", "cabin", "seats", 1, -1],
	"surprise": ["Мама у руля", "camera", "seats", 2, 1],
	"horn": ["Отчалить", "horn", "horn", 1, 1],
	"change": ["К столу", "helm", "turn", 1, 0],
	"picnic": ["Вернуть деньги", "picnic", "pay", 1, 1],
	"skim": ["Взять себе", "pocket", "pay", 1, -1],
	"back": ["Снова к кассе", "boarding", "slide", 1, 0],
}
const STAGES := {
	"invite":"Запись у таксистов", "list":"Двенадцатое место", "crane":"Звезда с ярмарки", "load":"Пресс Лёхи",
	"split":"Три доли", "car":"Афиши Кости", "chairs":"Стулья Тимура", "report":"Объяснительная",
	"home":"Список пассажиров", "routes":"К следующей печати", "depot":"Билет без места",
	"linen":"Двор бани", "linen_find":"Какой свёрток?", "linen_return":"Эвкалипт и бахрома",
	"fish":"Уха без рыбы", "flowers":"Цветы для гостиницы", "flowers_hotel":"Открытка для Оли",
	"music":"Тост в конверте", "music_club":"На проигрывателе", "garage":"Автобус Петровича",
	"garage_stop":"Знакомые буквы", "garage_return":"Потерянная сумка", "island":"Лист адвоката",
	"reveal":"Три печати", "pickup":"С мамой на причал", "reckoning":"У общего стола",
	"cashier":"Касса на причале", "table":"Кому достанется рейс?", "horn":"Последний гудок", "shore":"Вместо катера",
}
const LOCATIONS := {
	"depot":"tickets", "linen":"towel", "fish":"fish", "flowers":"bouquet", "music":"vinyl", "garage":"bus", "island":"deed",
}
const RESTITUTION := {
	"flowers":"Букет маме", "depot":"Место ребёнку", "linen":"Забрать бельё", "music":"Песня с мамой",
	"fish":"Подать чай", "garage":"Сверить долги", "island":"Вернуть копию", "guest":"Место Оле", "sponsor":"Вывесить рекламу",
}
const PROOF := {
	"share":"shares", "window":"deposit", "clean":"manifest", "rita":"loan", "borrow":"loan", "timur":"chairs",
	"ticket":"pass", "guest":"bouquet", "sponsor":"advert", "list":"names", "freight":"chairs", "fuel":"keys", "mother":"pot", "shift":"badge", "promise":"phone",
}
const CAPTIONS := {
	"promise":"За мой счёт", "collect":"+500 ₽", "list":"12 мест", "borrow":"+500 ₽ в долг",
	"rush":"Премия 300 ₽", "usual":"Без спешки", "fair":"400 ₽", "keep_rita_share":"800 ₽",
	"walk":"Пешком", "borrow_car":"У ТЦ", "my_car":"За руль", "pocket":"Долг 5 500 ₽",
	"name_everyone":"4 имени", "own_role":"За себя", "silent":"Без подписи", "alone":"1 билет",
	"together":"12 мест", "surprise":"Штурвал", "horn":"Финал", "change":"Передумать",
	"picnic":"В кассу", "seat":"Бронь оплачена", "stay":"Без катера", "back":"Капитан",
	"play_fish":"Живой улов", "play_print":"Два оттиска", "play_music":"3 ноты",
}


static func phase(serial) -> String:
	var data: Dictionary = serial.rules.data
	if data.phase!="route":
		return str(data.phase)
	return str(data.route_steps.get(data.selected,data.selected))


static func get_plan(serial, menu: Dictionary, routes := false) -> Dictionary:
	var key := "routes" if routes else phase(serial)
	var claim := str(Finale._current(serial.rules).get("key","")) if key=="reckoning" else ""
	var options: Array[Dictionary] = []
	if routes:
		for id: String in serial.rules.route_ids():
			var city := str(Story.ROUTES[id][1])
			var recipe := [city,LOCATIONS[id],"route",1,0]
			options.append(_option(recipe,id,str(Story.ROUTES[id][0])))
	else:
		for row: Array in menu.get("rows",[]):
			var verb := str(row[0])
			if not CARDS.has(verb):
				return {}
			var recipe: Array = CARDS[verb].duplicate()
			var note := str(CAPTIONS.get(verb,""))
			var label := str(row[1])
			if verb=="keep":
				recipe[0] = str(RESTITUTION.get(claim,"Исполнить"))
				recipe[1] = str(LOCATIONS.get(claim,PROOF.get(claim,"pass")))
			if verb=="blame":
				recipe[0] = "Свалить на Санька" if "Санёк" in label else "Свалить на Лёху"
			if verb=="clear" and claim=="clean":
				recipe[0] = "С Ритой к кассе"
				recipe[1] = "manifest"
			if verb=="flowers_copy" and "5 000" in label:
				recipe[4] = -1
			if verb=="horn" and serial.rules.data.flags.get("guest")=="alone":
				recipe[4]=-1
			if verb=="pay":
				recipe[0] = "Бронь" if int(serial.rules.campaign.progress.dock_paid)==0 else "Остаток"
				var own := maxi(0,50000-int(serial.rules.fund()))
				note = "Из кассы 50 000 ₽" if not own else "%s ₽ + своих %s ₽" % [Story.money(50000-own),Story.money(own)]
			elif verb in ["payback","donate","skim","self_pay"] and label.contains(" · "):
				note = ("+" if verb=="skim" else "−")+str(label.split(" · ")[-1])
			elif note.is_empty() and label.contains(" · "):
				note = label.split(" · ")[-1]
				if int(recipe[4])<0 and note.ends_with(" ₽"):
					note = "+"+note
			if verb in Story.WITHHOLD or (verb=="flowers_copy" and recipe[4]==-1):
				note="+5 000 ₽"
			options.append(_option(recipe,verb,note))
	if options.is_empty():
		return {}
	for option in options:
		option.explain=Brief.motive(serial.rules,key,str(option.verb),claim)
		option.ease=option.verb=="play_music" and Supplies.owned(serial.rules,"speakers")
	var heading := str(STAGES.get(key,serial.rules.title()))
	if key=="reckoning" and menu.get("title","")!="":
		heading = str(menu.title)
	return {"id":key,"chapter":serial.rules.chapter(),"claim":claim,"title":heading,
		"evidence":str(LOCATIONS.get(claim,PROOF.get(claim,"pass"))),"choices":options,"routes":routes}


static func _option(recipe: Array, verb: String, caption: String) -> Dictionary:
	return {"verb":verb,"label":str(recipe[0]),"prop":str(recipe[1]),"kind":str(recipe[2]),
		"steps":int(recipe[3]),"tone":int(recipe[4]),"note":caption}


static func orders(run) -> Dictionary:
	var list: Array[Dictionary]=[]
	for code: String in Supplies.PRODUCTS:
		var entry: Array=Supplies.PRODUCTS[code]
		var action: Array=Supplies.ACTIONS[code]
		var taken:=Supplies.owned(run,code)
		var enough:=int(run.cash())>=int(entry[1])
		var price:="Оплачено" if taken else "−%s ₽" % Story.money(entry[1])
		var card:=_option([entry[0],code,action[0],action[1],1 if taken else (0 if enough else -1)],code,price)
		card.explain=Supplies.balance(run,code)
		card.locked=taken or not enough
		card.owned=taken
		list.append(card)
	return {"id":"order","chapter":run.chapter(),"claim":"","title":"К празднику","evidence":"","choices":list,"routes":false}


static func rehearsal(run, verb: String) -> Dictionary:
	if not CARDS.has(verb) or not run.data.get("hands",{}).has(verb):
		return {}
	var sample:=_option(CARDS[verb],verb,"")
	sample.tone=1
	sample.explain=["retry","ТРЕНИРОВКА","Сюжет и деньги не изменятся"]
	return {"id":"practice","chapter":run.chapter(),"claim":"","title":"Личный рекорд",
		"evidence":"","choices":[sample],"routes":false}
