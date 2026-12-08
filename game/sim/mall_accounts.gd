extends RefCounted

const Population := preload("res://sim/population.gd")
const Ledger := preload("res://sim/ledger.gd")
const Reputation := preload("res://sim/reputation.gd")
const Freight := preload("res://sim/factory_freight.gd")
const Catalog := preload("res://world/malls/catalog.gd")
const TOWNS := Catalog.TOWNS
const DEPARTMENTS := {"food":"Гипермаркет «Запас хода»", "wear":"Одежда «Конь в пальто»",
	"homeware":"Всё для дома «Стремя»", "electronics":"Электротовары «Сигнал»"}
# Код отдела определяет полку, остальные значения — название, цена, действие в инвентаре.
const STOCK := {
	"bread":["food","Бородинский хлеб",64,"meal"], "cheese":["food","Сыр артели",310,"meal"],
	"water":["food","Вода «Подкова»",55,"water"], "tea":["food","Холодный чай «Финиш»",98,"water"],
	"pear":["food","Груши из местных садов",125,"meal"], "biscuit":["food","Печенье «Овсяный жокей»",85,"meal"],
	"horse_beer":["food","Пиво «Пузырчатый конь»",180,"beer"],
	"jacket":["wear","Олимпийка «Три копыта»",2480,"clothes"], "cap":["wear","Кепка с конём",820,"clothes"],
	"shirt":["wear","Рубашка в клетку",1590,"clothes"], "socks":["wear","Носки для ночной смены",180,"clothes"],
	"coat":["wear","Рабочая куртка пивоваров",2690,"clothes"], "scarf":["wear","Шарф «Кунис»",640,"clothes"],
	"soap":["homeware","Кусковое мыло «Луг»",45,"shower"], "brush":["homeware","Щётка дорожная",85,"brush"],
	"cup":["homeware","Эмалированная кружка",240,"merch"], "thermos":["homeware","Термос «Табун»",870,"merch"],
	"poster":["homeware","Эмалированная табличка завода",390,"merch"], "lunchbox":["homeware","Контейнер с подковой",230,"merch"],
	"speaker":["electronics","Карманный приёмник",970,"merch"], "light":["electronics","Фонарь «Смена»",590,"merch"],
	"clock":["electronics","Будильник с гудком",780,"merch"], "earphones":["electronics","Наушники «Дорожные»",450,"merch"],
	"wire":["electronics","Кабель для Чёртофона",215,"merch"], "battery":["electronics","Батарейки для радио",120,"merch"],
}
const SHIFTS := {"brod":[8,22], "yar":[9,21], "plyos":[7,20], "bereg":[10,24]}
var book: Dictionary
var shared: Dictionary
var people: Population
var ledger: Ledger
var reputation: Reputation
var freight: Freight

func _init(data: Dictionary, populace: Population) -> void:
	shared = data
	people = populace
	ledger = Ledger.new(data)
	reputation = Reputation.new(data)
	freight = Freight.new(data)
	book = shared.get_or_add("horse_malls", {"serial":0, "items":{}, "shelves":{}, "crews":{}, "jobs":{}, "recent":{}})
	for town: String in TOWNS:
		reputation.register_site(town, "mall_" + town, "ТРЦ «Пузырчатый конь» · " + str(TOWNS[town].name))
		ledger.state.wallets.get_or_add("mall_" + town, 24000)

func open(town: String, minute: int) -> bool:
	var hour := posmod(minute, 1440) / 60
	return SHIFTS.has(town) and hour >= SHIFTS[town][0] and hour < SHIFTS[town][1]

func shift(town: String) -> String:
	return "%02d:00–%02d:00" % SHIFTS[town]

func price(town: String, sku: String) -> int:
	return int(STOCK[sku][2]) + posmod((town + sku).hash(), 9) * 5

func on_shelf(town: String, sku: String, minute: int) -> int:
	if sku == "horse_beer":
		return freight.available("mall_" + town)
	var day := floori(float(minute) / 1440)
	var stock: Dictionary = book.shelves.get_or_add(town + "/" + sku, {"day":day, "units":4})
	if day > int(stock.day):
		stock.units = mini(6, int(stock.units) + 2 * (day - int(stock.day)))
		stock.day = day
	return int(stock.units)

func take(town: String, sku: String, minute: int) -> String:
	if not open(town, minute) or not STOCK.has(sku) or on_shelf(town, sku, minute) <= 0:
		return ""
	if carried("basket").size() >= 7:
		return ""
	var factory := ""
	if sku == "horse_beer":
		factory = freight.take_one("mall_" + town)
		if factory.is_empty():
			return ""
	else:
		book.shelves[town + "/" + sku].units -= 1
	book.serial += 1
	var id := "horse-%d" % int(book.serial)
	book.items[id] = {"sku":sku,"price":price(town, sku),"town":town,"holder":"hero","status":"basket","at":minute,"factory":factory}
	return id


func return_item(id: String, minute: int) -> bool:
	var item: Dictionary = book.items.get(id, {})
	if item.get("status") != "basket" or item.get("holder") != "hero":
		return false
	if item.sku == "horse_beer":
		freight.return_one("mall_" + str(item.town), str(item.factory))
	else:
		on_shelf(str(item.town), str(item.sku), minute)
		book.shelves[str(item.town) + "/" + str(item.sku)].units += 1
	item.status = "returned"
	item.holder = "mall_" + str(item.town)
	return true

func carried(status := "") -> Array:
	var ids := []
	for id: String in book.items:
		var item: Dictionary = book.items[id]
		if item.holder == "hero" and (status.is_empty() or item.status == status):
			ids.append(id)
	return ids

func bill(town: String) -> int:
	var total := 0
	for id: String in carried("basket"):
		if book.items[id].town == town:
			total += int(book.items[id].price)
	return total

func checkout(town: String, minute: int) -> bool:
	var total := bill(town)
	if total <= 0 or not ledger.transfer("hero", "mall_" + town, total, "mall_receipt"):
		return false
	for id: String in carried("basket"):
		var item: Dictionary = book.items[id]
		if item.town == town:
			item.status = "paid"
			item.paid_at = minute
	return true

func defer_payment(town: String, clerk: String, minute: int) -> String:
	var site := "mall_" + town
	var total := bill(town)
	if total == 0 or total > 15000:
		return ""
	var verdict := reputation.request_credit(town,site,clerk,true)
	if not verdict.allowed:
		return "refused"
	var contract := ledger.issue(site,"hero","tab",total,minute,{"site":site})
	if contract.is_empty():
		return ""
	for id: String in carried("basket"):
		var item: Dictionary = book.items[id]
		if item.town == town:
			item.status = "credit"
			item.contract = contract
			item.paid_at = minute
	people.observe("mall_credit",site,minute,[clerk],{"contract":contract})
	return contract

func leave(town: String, clerk: String, minute: int) -> bool:
	var batch := []
	for id: String in carried("basket"):
		var item: Dictionary = book.items[id]
		if item.town == town:
			item.status = "unpaid"
			item.left = minute
			item.witness = clerk
			batch.append(id)
	if not batch.is_empty() and not clerk.is_empty():
		var event := people.observe("mall_walkout", "mall_" + town, minute, [clerk], {"items":batch})
		reputation.record(town, "mall_" + town, clerk, "walkout", "mall-%s" % event)
		reputation.decide(town, "mall_" + town, clerk)
	return not batch.is_empty()

func consume(id: String, minute: int) -> bool:
	var item: Dictionary = book.items.get(id, {})
	if item.get("holder") != "hero" or item.status not in ["paid","unpaid","share","credit"]:
		return false
	item.holder = "used"
	item.used_at = minute
	return true

func offer(id: String) -> int:
	var item: Dictionary = book.items.get(id, {})
	if item.get("holder") != "hero" or item.get("status") not in ["paid","unpaid"]:
		return 0
	if STOCK[item.sku][3] not in ["clothes","merch"]:
		return 0
	return maxi(1, floori(float(item.price) * (.45 if item.status == "paid" else .25)))

func sell(town: String, id: String, minute: int) -> bool:
	var amount := offer(id)
	if amount == 0 or not open(town, minute) or not ledger.transfer("mall_"+town, "hero", amount, "mall_buyback"):
		return false
	var item: Dictionary = book.items[id]
	item.holder = "mall_"+town
	item.resold_at = minute
	item.resold_for = amount
	people.observe("mall_item_resold", item.holder, minute, [town+".192"], {"item":id, "receipt":item.status == "paid"})
	return true

func crew_share(id: String) -> int:
	return 280 if id.ends_with(".191") else (350 if id.ends_with(".193") else 220)

func know(town: String, id: String, minute: int) -> bool:
	if not open(town, minute) or id not in [town+".191",town+".193",town+".194"] or book.crews.has(id) or not people.people.has(id):
		return false
	book.crews[id] = {"town":town, "met":minute, "trust":1, "last_day":-1}
	people.observe("mall_introduction", "mall_"+town, minute, [id])
	return true

func send(town: String, id: String, kind: String, minute: int) -> bool:
	var friend: Dictionary = book.crews.get(id, {})
	if not open(town, minute) or friend.get("town","") != town or int(friend.get("trust",0)) < 1:
		return false
	var day := floori(float(minute) / 1440)
	if int(friend.last_day) >= day or book.jobs.has(id) and book.jobs[id].stage in ["on_way","waiting"]:
		return false
	if kind not in ["shift","parcel"]:
		return false
	friend.last_day = day
	book.jobs[id] = {"kind":kind,"stage":"on_way","town":town,"began":minute,"ready":minute+12,
		"partner":id,"due_share":crew_share(id),"fee":680 if kind == "shift" else 1100}
	people.observe("mall_joint_plan", "mall_"+town, minute, [id], {"kind":kind})
	return true

func advance(minute: int) -> void:
	for id: String in book.jobs:
		var job: Dictionary = book.jobs[id]
		if job.stage == "on_way" and minute >= int(job.ready):
			job.stage = "waiting"
			people.observe("mall_partner_arrived", "mall_"+str(job.town), int(job.ready), [id], {"kind":job.kind})

func settle(id: String, outcome: String, minute: int) -> bool:
	var job: Dictionary = book.jobs.get(id,{})
	if job.get("stage") != "waiting" or outcome not in ["share","keep","report"]:
		return false
	var town := str(job.town)
	if outcome == "report" and job.kind != "parcel":
		return false
	if outcome != "report":
		var shop := "mall_" + town
		if ledger.balance(shop) < int(job.fee):
			return false
		var partner_share := int(job.due_share) if outcome == "share" else 0
		if partner_share:
			ledger.transfer(shop, id, partner_share, "mall_partner_share")
		ledger.transfer(shop, "hero", int(job.fee) - partner_share, "mall_joint_job")
	book.crews[id].trust += 2 if outcome == "share" else -5
	job.stage = outcome
	job.settled = minute
	if outcome == "report" and job.kind == "parcel":
		job.statement = {"named":id,"witness":"hero","at":minute,"site":"precinct"}
	var event := people.observe("mall_partner_" + outcome, "mall_"+town, minute, [id], {"job":job.kind})
	if outcome != "share":
		reputation.record(town, "mall_"+town, id, "broken_promise", "mall-%d" % event)
	return true
