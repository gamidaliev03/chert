extends RefCounted

const Shops := preload("res://world/trade_pavilions.gd")
const Reach := preload("res://core/interaction_reach.gd")
const KioskPlay := preload("res://core/kiosk_play.gd")
var kiosk: KioskPlay
const MfoDesk := preload("res://core/mfo_desk.gd")
const BarberPlay := preload("res://core/barber_play.gd")
var barber: BarberPlay
var mfo: MfoDesk

const Perception := preload("res://sim/perception.gd")
const GOODS := {"tea":{"title":"чай «Два гуся»","price":420},"sweater":{"title":"полосатый свитер","price":1380},"stew":{"title":"банка тушёнки","price":260},"water":{"title":"бутылка минералки","price":60}}
const POS := {"tea":Vector3(-1.86,.03,.53),"sweater":Vector3(-1.86,.03,-1.70),"till":Vector3(1.8,.03,-.13),"stew":Vector3(-1.48,.03,2.24),"water":Vector3(1.58,.03,1.90)}
var region
var game
var story
var parcels: Dictionary
var basket: Array[String] = []
var staff: Node3D
var active_town := ""
var clerk_id := ""
var scan_at := Vector3.INF
var scan_hour := -1

func _init(world) -> void:
	region = world
	game = world.game
	story = world.friday
	kiosk = KioskPlay.new(self)
	mfo = MfoDesk.new(self)
	barber = BarberPlay.new(self)
	parcels = world.shared.get_or_add("regional_merchandise", {})
	for key: String in parcels:
		if parcels[key].status == "basket":
			basket.append(key)
	for town: String in Shops.ADDRESSES:
		story.campaign.reputation.register_site(town,"trade_"+town,Shops.ADDRESSES[town].name)
		if not Shops.ADDRESSES[town].get("shop",false):
			story.campaign.ledger.state.wallets.get_or_add("trade_"+town, 27000)

func is_open(town: String) -> bool:
	var hour := posmod(int(story.absolute_minute / 60.0),24)
	return hour >= int(Shops.ADDRESSES[town].opens) and hour < int(Shops.ADDRESSES[town].closes)

func item_id(town: String, sku: String) -> String:
	return "%s/%s/%d" % [town,sku,floori(story.absolute_minute/1440.0)]

func update() -> void:
	var at: Vector3 = game.player.position
	var hour := floori(story.absolute_minute/60.0)
	if at.distance_squared_to(scan_at) >= 4.0 or scan_hour != hour:
		scan_at = at
		scan_hour = hour
		var next := ""
		for town: String in Shops.ADDRESSES:
			if at.distance_squared_to(region.regions.site("trade_"+town)) <= 42.0*42.0:
				next = town
				break
		if next != active_town or (is_instance_valid(staff) != (not next.is_empty() and is_open(next))):
			dispose()
			active_town = next
			if not next.is_empty() and is_open(next):
				clerk_id = next + ".049"
				var person: Dictionary = story.population.people[clerk_id]
				staff = story.street_people.create_resident(person)
				staff.reparent(region.regions, false)
				staff.position = region.regions.site("trade_"+next) + Vector3(1.85,.04,-2.25)
				staff.rotation.y = PI
		refresh_shelves()
	kiosk.step()
	mfo.sync_actor()
	barber.sync()
	if is_instance_valid(staff):
		staff.call("pose",0.0,false,.15)
	# Passing the doorway with goods ends the visit. Carrying an unpaid parcel is a persistent choice.
	for index in range(basket.size()-1,-1,-1):
		var key := basket[index]
		var item: Dictionary = parcels[key]
		var origin: Vector3 = region.regions.site("trade_"+str(item.town))
		var local := at - origin
		if absf(local.x) > 3.9 or local.z > 3.45 or local.z < -3.2 or absf(local.y) > 4.0:
			basket.remove_at(index)
			item.status = "unpaid"
			item.left_at = int(story.absolute_minute)
			if _seen(str(item.town), at):
				var event: int = story.population.observe("unpaid_basket",str(item.town),int(story.absolute_minute),[clerk_id],{"parcel":key})
				item.witness = clerk_id
				item.event = event
				var site := "trade_"+str(item.town)
				story.campaign.reputation.record(item.town,site,clerk_id,"walkout",key)
				story.campaign.reputation.decide(item.town,site,clerk_id)
				game.hud.message("Из магазина окликнули: «Мужчина! Чек-то пустой!»")
			game._save()

func _seen(town: String, at: Vector3) -> bool:
	if town != active_town or not is_instance_valid(staff):
		return false
	var clear := Reach.clear(game.get_world_3d(),staff.position,at)
	return Perception.evaluate(staff.position,-staff.basis.z,at,-game.player.visual.basis.z, .9,clear,game.player.crouched) != "hidden"

func refresh_shelves() -> void:
	if active_town.is_empty():
		return
	for goods: Node3D in region.get_tree().get_nodes_in_group("trade_stock"):
		var town: String = goods.get_meta("trade_town")
		if town == active_town:
			goods.visible = not parcels.has(item_id(town,goods.get_meta("trade_sku")))

func dispose() -> void:
	barber.clear()
	kiosk.clear()
	mfo.clear()
	if is_instance_valid(staff):
		staff.hide()
		staff.queue_free()
	staff = null
	clerk_id = ""

func spot() -> String:
	var grill_spot := kiosk.spot()
	if not grill_spot.is_empty(): return grill_spot
	var hair_spot := barber.spot()
	if not hair_spot.is_empty(): return hair_spot
	var mfo_spot := mfo.spot()
	if not mfo_spot.is_empty(): return mfo_spot
	if active_town.is_empty():
		return ""
	var origin: Vector3 = region.regions.site("trade_"+active_town)
	var at: Vector3 = game.player.position
	var spots := ["tea","sweater","stew","water","till"] if Shops.ADDRESSES[active_town].get("shop",false) else ["till"]
	var best := 1.42 * 1.42
	var selected := ""
	for place: String in spots:
		var target: Vector3 = origin+Vector3(POS[place])
		var sq := at.distance_squared_to(target)
		if sq < best and Reach.clear(game.get_world_3d(),at,target):
			best = sq
			selected = "retail/"+active_town+"/"+place
	return selected

func prompt(id: String) -> String:
	if id.begins_with(KioskPlay.PREFIX): return kiosk.prompt(id)
	if id==BarberPlay.PREFIX: return barber.prompt()
	if id.begins_with(MfoDesk.PREFIX): return mfo.prompt(id)
	var place := id.get_slice("/",2)
	return "E   ·   К прилавку" if place=="till" else "E   ·   " + str(GOODS[place].title)

func panel(id: String) -> bool:
	if id.begins_with(KioskPlay.PREFIX): return kiosk.panel(id)
	if id==BarberPlay.PREFIX: return barber.panel()
	if id.begins_with(MfoDesk.PREFIX): return mfo.panel(id)
	if spot()!=id:
		return false
	var town := id.get_slice("/",1)
	var place := id.get_slice("/",2)
	var data: Dictionary = Shops.ADDRESSES[town]
	var rows := []
	var line := ""
	if not is_open(town):
		line = "На стойке табличка: с %02d:00 до %02d:00." % [data.opens,data.closes]
	elif place != "till":
		line = "%s, %d ₽. Касса по другую сторону прохода." % [GOODS[place].title.capitalize(), GOODS[place].price]
		if not parcels.has(item_id(town,place)):
			rows.append(["Взять с полки",_take.bind(id,town,place)])
		else:
			line = "Остался ценник. Новая партия будет завтра."
	elif data.get("shop",false):
		line = "Кассир ждёт товары. У двери кто-то повесил объявление: «Чай к чаю покупаем в Рыжем Яру»."
		for key: String in parcels:
			var item: Dictionary = parcels[key]
			if item.town == town and not item.get("settled",false) and item.status in ["basket","unpaid","sold","consumed"]:
				rows.append(["Оплатить %s · %d ₽" % [GOODS[item.sku].title, GOODS[item.sku].price],_pay.bind(id,key)])
	else:
		line = "Принимают одежду и закрытые упаковки. «Чай считаем по весу, историю про бабушку можете оставить себе»."
		for key: String in parcels:
			var item: Dictionary = parcels[key]
			if item.status in ["paid","unpaid"]:
				rows.append(["Сдать %s · %d ₽" % [GOODS[item.sku].title, _offer(town,item.sku)],_sell.bind(id,town,key)])
	rows.append(["Отойти",game._close])
	game._open("regional_trade",str(data.name),str({"tea":"Полка с чаем","sweater":"Трикотаж","water":"Холодная вода","stew":"Бакалея","till":"Прилавок"}[place]),line,rows)
	return true

func _take(id: String,town: String,sku: String) -> void:
	var key := item_id(town,sku)
	if spot()!=id or not is_open(town) or parcels.has(key):
		return
	parcels[key] = {"town":town,"sku":sku,"status":"basket","settled":false,"taken":int(story.absolute_minute)}
	basket.append(key)
	refresh_shelves()
	game._close()
	game.hud.message("В руках %s. Касса справа от полок." % GOODS[sku].title)
	game._save()

func _pay(id: String,key: String) -> void:
	var item: Dictionary = parcels[key]
	if spot()!=id or not is_open(item.town) or item.get("settled",false):
		return
	if not story.campaign.ledger.transfer("hero","trade_"+str(item.town),GOODS[item.sku].price,"retail_receipt_"+key):
		game.hud.message("На оплату не хватает денег.")
		return
	basket.erase(key)
	item.settled = true
	if item.status not in ["sold","consumed"]:
		item.status = "paid"
	game._close()
	game.hud.message("Чек оплачен. Кассир подвинул сдачу.")
	game._save()

func _offer(town: String,sku: String) -> int:
	return roundi(float(GOODS[sku].price) * float(Shops.ADDRESSES[town].rate))

func _sell(id: String,town: String,key: String) -> void:
	var item: Dictionary = parcels[key]
	if spot()!=id or not is_open(town) or item.status not in ["unpaid","paid"]:
		return
	var offer := _offer(town,item.sku)
	if not story.campaign.ledger.transfer("trade_"+town,"hero",offer,"retail_sale_"+key):
		game.hud.message("Оценщик показал пустую кассу.")
		return
	item.status = "sold"
	item.sold_to = town
	item.sold_at = int(story.absolute_minute)
	game._close()
	game.hud.message("Оценщик выдал %d ₽ и забрал вещь." % offer)
	game._save()

func _consume(key: String) -> void:
	var item: Dictionary = parcels[key]
	if item.status not in ["paid","unpaid"] or item.sku not in ["water","stew"]:
		return
	item.status = "consumed"
	if item.sku == "water":
		story.drink_water("Бутылка зашипела.")
	else:
		story.week.eat("meal")
		game._close()
		game.hud.message("Тушёнка холодная, зато сытная.")
		game._save()

func directory() -> void:
	var rows := []
	var offered := {}
	for key: String in parcels:
		var item: Dictionary = parcels[key]
		if item.sku not in ["water","stew"] or offered.has(item.sku) or item.status not in ["paid","unpaid"]:
			continue
		offered[item.sku] = true
		rows.append(["Выпить минералку" if item.sku=="water" else "Съесть тушёнку",_consume.bind(key)])
	rows.append(["Липки · Шаурма «У поворота»",_pin.bind(KioskPlay.Business.SITE)])
	for town: String in Shops.ADDRESSES:
		var data: Dictionary = Shops.ADDRESSES[town]
		rows.append(["%s · %s" % [story.population.records[town].name, (str(data.name)+" / БыстроГрош") if town=="plyos" else data.name],_pin.bind(town)])
	rows.append(["Закрыть",game._close])
	game._open("retail_addresses","ЧЁРТОФОН","Магазины и приёмки","В лавках пополняют полки утром. В каждом ломбарде свой оценщик и свой курс.",rows)

func _pin(town: String) -> void:
	region.state.erase("garage_pin")
	region.state.trade_destination = town
	game._close()
	game._save()

func pin_mfo() -> void:
	_pin(MfoDesk.Counter.SITE)

func pin_garage() -> void:
	region.state["garage_pin"] = true
	region.state.trade_destination = ""
	game._close()
	game.hud.message("Бродский авторемонт. Мастер у проходной с 07:00 до 15:00.")
	game._save()


func marker() -> Dictionary:
	if region.state.get("garage_pin",false):
		var stand: Vector3 = region.regions.site("employer_brod")
		if game.player.position.distance_squared_to(stand)>5.0:
			return {"name":"Бродский авторемонт · мастер", "at":stand}
		region.state.erase("garage_pin")
	var town: String = region.state.get("trade_destination","")
	if town == KioskPlay.Business.SITE:
		var window: Vector3 = region.regions.site(town) + KioskPlay.Art.WINDOW
		if window.distance_squared_to(game.player.position) >= 3.0:
			return {"at":window,"name":KioskPlay.Business.TITLE}
		region.state.erase("trade_destination")
		return {}
	if town == MfoDesk.Counter.SITE:
		var desk: Vector3 = region.regions.site(town)
		if desk.distance_squared_to(game.player.position) >= 2.0:
			return {"at":desk,"name":MfoDesk.Counter.TITLE}
		region.state.erase("trade_destination")
		return {}
	if not Shops.ADDRESSES.has(town):
		return {}
	var pos: Vector3 = region.regions.site("trade_"+town)
	if pos.distance_squared_to(game.player.position)<16.0:
		region.state.erase("trade_destination")
		return {}
	return {"at":pos,"name": Shops.ADDRESSES[town].name}
