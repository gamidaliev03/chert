extends RefCounted

## Two short lines accompany the resident's spoken introduction. The
## booklet remains available for full dialogue and the neighbouring shops.
const Story := preload("res://sim/serial_scenes.gd")
const OPEN := {
	"invite":["boat","САНЁК ВКЛЮЧИЛ ЗАПИСЬ","«Весь двор на катер за мой счёт!»"],
	"list":["star","РИТА  ·  11 ИЗ 12","На списке нужна печать-звезда"],
	"crane":["star","ТЁТЯ ВАРЯ  ·  ЯРМАРКА","Кто поймал, того и звезда"],
	"load":["box","ЛЁХА  ·  ЛАВКА «ХЛЕБ»","За доставку 1 200 ₽ на троих"],
	"split":["cash","РИТА  ·  1 200 ₽","Лёхе, тебе и мне"],
	"car":["route","КОСТЯ  ·  ТРИ АФИШИ","Садовая, скорая, автостанция"],
	"chairs":["chairs","ТИМУР  ·  12 СТУЛЬЕВ","Кто оплатит доставку?"],
	"report":["people","ЛАВРИН  ·  11 ЗАЯВОК","Кто придумал морские учения?"],
	"home":["mother","ВАЛЕНТИНА  ·  40 000 ₽","Ещё три печати по 20 000 ₽"],
	"depot":["pin","КОНТРОЛЁР","У одного места два корешка"],
	"linen":["towel","БАННАЯ СМЕНА","С флагштока торчит полотенце"],
	"linen_find":["flag","ЛИПКИ  ·  СКАМЕЙКА","У полотенца запах эвкалипта"],
	"linen_return":["towel","БАННАЯ СМЕНА","Флагу пора на флагшток"],
	"fish":["fish","МИХАЛЫЧ  ·  НА МОСТУ","Без рыбы сварю афишу!"],
	"flowers":["flower","ЖЕНЯ  ·  ЦВЕТУЩИЙ САД","Белые цветы в отель Куниса"],
	"flowers_hotel":["flower","ОЛЯ  ·  ГОСТИНИЦА","На открытке фамилия Зуевой"],
	"music":["disc","КУНИС  ·  СТУДИЯ","Мама поёт на первой стороне"],
	"music_club":["disc","В КЛУБЕ","Мамин голос или реклама?"],
	"garage":["bus","ПЕТРОВИЧ  ·  ГАРАЖИ","В автобусе забыли сумку"],
	"garage_stop":["bag","У ОСТАНОВКИ","На подкладке буквы «В. З.»"],
	"garage_return":["mother","ПЕТРОВИЧ","Это сумка твоей мамы"],
	"island":["seal","АДВОКАТ  ·  ПРИЧАЛ","Один билет на всех гостей"],
	"reveal":["mother","РИТА  ·  ОБОРОТ БИЛЕТА","Мы хотели вывезти твою маму"],
	"pickup":["mother","ВАЛЕНТИНА  ·  У ПОДЪЕЗДА","Сынок, придержи кастрюлю"],
	"table":["people","ОДИН БИЛЕТ НА ВЕСЬ ДВОР","Кого берём на борт?"],
	"horn":["boat","У ШТУРВАЛА","После гудка выбор окончательный"],
	"shore":["chairs","МИХАЛЫЧ  ·  ПИКНИК НА ПИРСЕ","Кому вернуть остаток кассы?"],
}
const CLAIMS := {
	"clean":["check","ДЕНЬГИ СОШЛИСЬ","Капитан ждёт у кассы"],
	"share":["cash","РИТИНА ДОЛЯ","Кто забрал мои 400 ₽?"],
	"window":["cash","БРОНЬ САНЬКА","За что я отдал 500 ₽?"],
	"promise":["person","ЛЁХА НЕ ЗНАЛ","За мамой обещал заехать ты"],
	"mother":["mother","САДОВАЯ","Я с ночи ждала у двери"],
	"list":["quiet","ЗВОНОК ОТ ЛАВРИНА","Кто дал ему мой номер?"],
	"guest":["pin","МЕСТО ДЛЯ ОЛИ","Покажи мою фамилию"],
	"sponsor":["flag","РЕКЛАМА КЛУБА","Куда повесишь вывеску?"],
	"fuel":["wheel","ДОЛГ ТОЛЕ","Я тебе на бензин давал"],
	"freight":["chairs","СТУЛЬЯ ТИМУРА","Грузчикам заплатил я"],
	"flowers":["flower","ЧУЖОЙ БУКЕТ","На открытке имя твоей мамы"],
	"depot":["person","ДВА КОРЕШКА","Ребёнок остался без места"],
	"linen":["towel","МЕТКА НА ТКАНИ","Мы купили своё полотенце?"],
	"music":["disc","ВМЕСТО МАМИНОЙ ПЕСНИ","На записи поёт конь"],
	"fish":["soup","ПУСТАЯ КАСТРЮЛЯ","А куда делась рыба?"],
	"garage":["bag","ЗА ХРАНЕНИЕ","Записать это в долг?"],
	"island":["seal","ДОГОВОР","Где экземпляр кассы?"],
}


static func motive(run, stage: String, verb: String, claim: String) -> Array:
	var flags: Dictionary=run.data.flags
	var f: Dictionary=run.data
	if stage=="reckoning":
		return CLAIMS.get(claim,["list","ОБЩИЙ СТОЛ","Ответь при всех"])
	if stage=="routes":
		var count:=int(f.cases.size())
		var text: String=Story.ROUTES.get(verb,[""])[0]
		var action:="Продолжить" if f.route_steps.has(verb) else "Поехать"
		if f.ending!="":
			return [verb,"ДЕЛА  ·  %d / 7" % count,action+" · "+text]
		return [verb,"ПЕЧАТИ  ·  %d / 3      КАССА  ·  %s ₽" % [count,Story.money(run.fund())],text]
	if stage=="cashier":
		var paid:=int(run.campaign.progress.dock_paid)
		var common:=int(run.fund())
		var rest:=maxi(0,100000-paid-common)
		var register:="В КАССЕ %s ₽   ·   ВНЕСЛИ %s ₽" % [Story.money(common),Story.money(paid)]
		if verb=="self_pay":
			return ["cash","СВОИХ %s ₽" % Story.money(100000+run.diverted()),"Двор получит деньги обратно"]
		if verb=="stay":
			return ["chairs",register, "Бронь уже не вернуть" if paid else "Собрать гостей на берегу"]
		if verb=="seat":
			return ["boat",register,"Капитан отдаёт билет"]
		if paid==0:
			return ["cash","БРОНЬ НЕ ВЕРНУТ  ·  50 000 ₽","Позже своих %s ₽" % Story.money(rest) if rest else "Рейс за счёт общей кассы"]
		return ["cash",register,"Из кармана %s ₽" % Story.money(rest) if rest else "Рейс за счёт общей кассы"]
	if verb in Story.WITHHOLD or (verb=="flowers_copy" and run.missions.state.bouquet=="olya"):
		return ["pocket","+5 000 ₽ В КАРМАН","При посадке вернёшь из своих" if f.ending=="" else "В кассу уйдёт 15 000 ₽"]
	match verb:
		"promise":
			if run.campaign.progress.job_decision.get("outcome")=="kick":
				return ["boat","ЗАПИСЬ НА СТОЯНКЕ","«Катер для двора за мой счёт!»"]
		"collect": return ["cash","САНЁК  ·  БРОНЬ 500 ₽","Обещал бесплатно. Всё записано"]
		"borrow": return ["cash","РИТА  ·  ДАЁТ 500 ₽","Вернуть послезавтра"]
		"found": return ["star","ЯРМАРКА","У тебя уже есть звезда"]
		"rush": return ["box","ЛЁХА  ·  ДО ЛАВКИ «ХЛЕБ»","Уложись в минуту за 300 ₽"]
		"receipt": return ["check","ЛЁХА  ·  ЛАВКА «ХЛЕБ»","Коробку у тебя уже приняли"]
		"keep_rita_share": return ["pocket","СЕБЕ 800 ₽  ·  ЛЁХЕ 400 ₽","Рите ничего не останется"]
		"remember": return ["list","У ЛЕСТНИЦЫ","За коробку уже рассчитались"]
		"pocket": return ["cash","ТИМУР  ·  ВЗЯТЬ 5 000 ₽","Вернуть придётся 5 500 ₽"]
		"depot_ride": return ["pin","БИЛЕТ ЭЛЕКТРИЧКИ","Сравни со своим корешком"]
		"garage_bus": return ["bus","БИЛЕТ НА АВТОБУС","Водитель тебя запомнил"]
		"garage_honest":
			if f.ending=="":
				return ["bus","ПЕТРОВИЧ","Могу подхватить маму у дома"]
		"petrovich": return ["bus","СВОЮ СУМКУ ВЕРНУЛИ","Петрович приехал за мамой"]
		"island_walk": return ["seal","ВЫПИСКА ЗАКРОЕТ ДЕЛО","Для списания нужен паром и договоры"]
		"island_bank": return ["seal","ДОГОВОРЫ ИЗ ДОМА","Спишут личные кредиты"]
		"alone": return ["person","ТОЛЬКО ТЫ И КАПИТАН","Весь двор останется на берегу"]
		"horn":
			if flags.get("guest")=="alone":
				return ["person","ГРУППОВОЙ БИЛЕТ","Ты уедешь без мамы и друзей"]
			if flags.get("guest")=="surprise":
				return ["mother","ВАЛЕНТИНА У РУЛЯ","Мамин первый отпуск"]
		"skim": return ["pocket","ПРЕДСТАВИТЕЛЬСКИЕ РАСХОДЫ","Премия из общей кассы"]
		"picnic": return ["chairs","ВЕРНУТЬ %s ₽" % Story.money(run.fund()),"Весь двор остаётся на пирсе"]
	return OPEN.get(stage,["boat","ЗА МОЙ СЧЁТ",run.title()])
