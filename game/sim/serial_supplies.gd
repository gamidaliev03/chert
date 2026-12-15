extends RefCounted

## The party has an optional, personal shopping list. None of its purchases
## can use the union fund, create a contract or replace either deposit.
const Story := preload("res://sim/serial_scenes.gd")
const PRODUCTS := {
	"snacks":["Пироги в дорогу",2400,"food_court","Сытный обед уже сейчас","Артём накормил смену и сам поел в дорогу."],
	"shawl":["Мамин шарф",4200,"clothing","Мама наденет его на прогулку","Валентина накинула шарф. Тот самый, что она примеряла каждую весну."],
	"dessert":["Большой торт",9800,"food_court","Десерт всем на пирсе","Рита разложила двенадцать ложек. «Хоть раз ты и правда угостил всех»."],
	"speakers":["Музыка",18600,"club","Вальс в финале, в клубе легче","Звукорежиссёр привёз колонки на причал и выставил Артёму медленный ритм."],
	"lights":["Гирлянды",24800,"dock","Огни над столом и на борту","От причала до самого носа протянули гирлянды сигнальных флажков."],
	"streamers":["Конфетти",46800,"dock","Цветной дождь под финал","Для проводов заказали бумажную метель. Санёк взял с собой совок."],
}
const ACTIONS := {
	"snacks":["catch",3],"shawl":["fold",2],"dessert":["balance",1],
	"speakers":["music",3],"lights":["pin",3],"streamers":["press",1],
}


static func open(run) -> bool:
	return run.campaign.progress.intro=="passed" and str(run.campaign.progress.ending)=="" and str(run.data.ending)=="" and run.data.phase not in ["deliver","posters","done"]


static func owned(run, id: String) -> bool:
	return run.data.get("orders",{}).has(id)


static func total(run) -> int:
	var spent:=0
	for id: String in run.data.get("orders",{}):
		if PRODUCTS.has(id):
			spent+=int(PRODUCTS[id][1])
	return spent


static func order(run, key: String, id: String) -> bool:
	if not PRODUCTS.has(id) or run.stamp()!=key or not open(run) or owned(run,id):
		return false
	var product: Array=PRODUCTS[id]
	var amount:=int(product[1])
	if not run.ledger.transfer("hero",str(product[2]),amount,"party_order_"+id):
		return false
	var orders: Dictionary=run.data.get_or_add("orders",{})
	orders[id]={"paid":amount,"minute":int(run.now())}
	match id:
		"snacks":
			run.week.eat("meal")
		"shawl":
			run.trust("valentina",1,str(product[4]))
		"dessert":
			run.trust("rita",1,str(product[4]))
	run.last_line=str(product[4])
	run._changed()
	return true


static func balance(run, id: String) -> Array:
	var available:=int(run.cash())
	var cost:=int(PRODUCTS[id][1])
	var title:="СВОИХ %s ₽" % Story.money(available)
	if owned(run,id):
		return ["check","УЖЕ ОПЛАЧЕНО",str(PRODUCTS[id][3])]
	if cost>available:
		return ["cash",title,"Не хватает %s ₽" % Story.money(cost-available)]
	return ["cash","ЦЕНА %s ₽   ·   ОСТАНЕТСЯ %s ₽" % [Story.money(cost),Story.money(available-cost)],str(PRODUCTS[id][3])]
