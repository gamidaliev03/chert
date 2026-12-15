extends RefCounted

const Mall := preload("res://sim/mall_accounts.gd")
const Wardrobe := preload("res://sim/hero_wardrobe.gd")
const FittingRoom := preload("res://ui/fitting_room.gd")
const Goods := preload("res://core/regional_trade.gd")
const PLACES := {"brod_projects":"Казна Брода", "brod_bus":"Автобусный парк", "brod_cross":"Подстанция", "brod_builders":"Строители", "brod_home":"Ремонт домов",
	"hero":"Артём", "town_hall":"Казна города", "store":"Универмаг", "food_court":"Раздача в ТЦ",
	"fairground":"Старая ярмарка", "bank":"Банк", "jobs":"Касса подработок",
	"delivery":"Разгрузка", "receiving":"Приёмка", "pawnshop":"Ломбард",
	"fishers_satchel_cash":"Барсетка Орлова", "do_poluchki":"До получки",
	"mfo":"Микрозаймы", "restaurant":"Ресторан", "sales":"Торговая касса"}

static func party(game: Node, who: String) -> String:
	if who.begins_with("mall_"):
		return "ТРЦ «Пузырчатый конь»"
	if PLACES.has(who):
		return PLACES[who]
	var story = game.friday
	if story.active:
		if story.population.people.has(who):
			return str(story.population.people[who].name)
		if story.region != null and story.region.venues.records.has(who):
			return str(story.region.venues.records[who].name)
	return "Касса заведения"

static func display(game: Node, page := 0) -> void:
	var data: Dictionary = game.dinner.state
	var contents := PackedStringArray()
	if game.friday.active:
		var invitation:Dictionary=data.get("infamy",{}).get("story",{}).get("seats",{}).get("invitation",{})
		if int(invitation.get("until",0))>game.friday.absolute_minute:
			var token:String={"tea":"Талон на чай","concert":"Билет на концерт","rematch":"Пропуск на реванш"}.get(invitation.get("kind",""),"Талон")
			contents.append(token+" · "+str(invitation.get("name","попутчик")))
		for item: Dictionary in game.friday.week.state.items.values():
			if item.holder == "hero":
				contents.append(str(item.name))
		for parcel: Dictionary in data.get("regional_merchandise", {}).values():
			if parcel.status in ["basket", "paid", "unpaid"]:
				var title: String = Goods.GOODS[parcel.sku].title
				contents.append(title if parcel.get("settled", false) else title + " · без чека")
		for item: Dictionary in data.get("horse_malls", {}).get("items", {}).values():
			if item.holder == "hero" and Mall.STOCK.has(item.sku):
				contents.append(str(Mall.STOCK[item.sku][1]) + (" · без чека" if item.status in ["unpaid","basket"] else ""))
		if not data.get("mayor",{}).get("owner_crates",{}).is_empty():
			contents.append("Пузырчатый конь · заводской ящик, 6 бутылок")
		if data.get("lost_effects", {}).get("bag") == "hero":
			contents.append("Барсетка Ильи Орлова")
		var gear: Dictionary = data.get("street_conflicts", {})
		if int(gear.get("charges", 0)) > 0:
			contents.append("«Гастролёр» · заряды %d" % int(gear.charges))
		if gear.get("bar", false):
			contents.append("Театральная арматура")
	if data.get("jacket") == "hero":
		contents.append("Куртка Санька")
	var body := "Наличные %d ₽   ·   На карте %d ₽\nВещи: %s" % [
		int(data.cash), int(data.card), ", ".join(contents) if not contents.is_empty() else "пусто"]
	var summary:Dictionary=data.get("statement_archive",{})
	if not summary.is_empty() and page==0:
		body+="\nАрхив %d операций    +%d ₽    −%d ₽"%[summary.count,summary.income,summary.spent]
	var transfers: Array = data.get("transfers", [])
	var personal := transfers.filter(func(row: Dictionary) -> bool: return row.from == "hero" or row.to == "hero")
	var end := personal.size() - page * 5
	if end > 0:
		body += "\n\nДвижение денег"
	for i in range(end - 1, maxi(0, end - 5) - 1, -1):
		var row: Dictionary = personal[i]
		var outgoing: bool = row.from == "hero"
		var minute := posmod(int(row.minute), 1440)
		body += "\nДень %d  %02d:%02d   %s%d ₽   %s" % [row.day, minute / 60, minute % 60,
			"−" if outgoing else "+", row.amount, party(game, row.to if outgoing else row.from)]
	var rows: Array = []
	if game.friday.region != null and not game.friday.region.malls.accounts.carried().is_empty():
		rows.append(["Покупки · осмотреть и использовать", purchases.bind(game,0)])
	if not Wardrobe.owned(data.get("horse_malls", {})).is_empty():
		rows.append(["Гардероб", wardrobe.bind(game)])
	if end > 5:
		rows.append(["Предыдущие операции", display.bind(game, page + 1)])
	if page > 0:
		rows.append(["Более свежие операции", display.bind(game, page - 1)])
	rows.append(["Убрать вещи", game._close])
	game._open("pockets", "КАРМАНЫ", "Кошелёк и вещи", body, rows)

static func wardrobe(game: Node) -> void:
	var data: Dictionary = game.dinner.state
	var book: Dictionary = data.horse_malls
	var fitted := Wardrobe.worn(book)
	var clothes := Wardrobe.owned(book)
	var rows := []
	var wearing := PackedStringArray()
	for sku: String in Wardrobe.SLOT:
		if not clothes.has(sku):
			continue
		var selected: bool = fitted.get(Wardrobe.SLOT[sku]) == sku
		if sku == "cap" and not bool(data.get("grooming", {}).get("cap", true)):
			selected = false
		var label := str(Mall.STOCK[sku][1])
		if selected:
			wearing.append(label)
		var verb := "Снять" if selected else "Надеть"
		rows.append([verb + " · " + label, change_clothes.bind(game, sku, selected)])
	if not fitted.has("top"):
		wearing.insert(0, "Олимпийка «Луч»")
	rows.append(["Привычная одежда Артёма", change_clothes.bind(game, "", false)])
	rows.append(["К кошельку", display.bind(game)])
	var text := "Сейчас на тебе " + ", ".join(wearing) + ".\nВерх можно сочетать с кепкой, шарфом и носками."
	var previous: FittingRoom
	if is_instance_valid(game.hud.overlay):
		previous = game.hud.overlay.get_node_or_null("TryOn") as FittingRoom
	game._open("wardrobe", "КАРМАНЫ", "Гардероб", text, rows)
	if DisplayServer.get_name() != "headless":
		var model := FittingRoom.new()
		if is_instance_valid(previous):
			model.facing = previous.facing
		model.install(game.hud.overlay, data, game.hud.reduced)

static func change_clothes(game: Node, sku: String, remove: bool) -> void:
	if sku.is_empty():
		Wardrobe.original(game.dinner.state)
	elif not Wardrobe.change(game.dinner.state, sku, remove):
		return
	game._update_props()
	game._save()
	wardrobe(game)

static func purchases(game: Node, page: int) -> void:
	var malls = game.friday.region.malls
	var owned: Array = malls.accounts.carried()
	var rows := []
	for key: String in owned.slice(page * 6, page * 6 + 6):
		var item: Dictionary = malls.accounts.book.items[key]
		var name := str(Mall.STOCK[item.sku][1])
		rows.append([name + " · " + ("в корзине" if item.status == "basket" else "осмотреть"), detail.bind(game,key)])
	if owned.size() > page * 6 + 6:
		rows.append(["Дальше", purchases.bind(game,page+1)])
	if page > 0:
		rows.append(["Назад", purchases.bind(game,page-1)])
	rows.append(["К кошельку", display.bind(game)])
	game._open("mall_bag","КАРМАНЫ","Покупки","У каждой вещи есть хозяин и цена.",rows)

static func detail(game: Node, key: String) -> void:
	var malls = game.friday.region.malls
	var item: Dictionary = malls.accounts.book.items[key]
	var sku: String = item.sku
	var type: String = Mall.STOCK[sku][3]
	var caption: String = {"meal":"Съесть", "water":"Выпить","clothes":"Надеть","shower":"Помыться","brush":"Почистить зубы","beer":"Выпить"}.get(type,"")
	var rows := []
	var text := "%d ₽ · %s" % [item.price, {"basket":"лежит в корзине", "paid":"оплачено", "unpaid":"ушёл без оплаты", "share":"твоя доля", "credit":"записано в долг"}.get(item.status, "вещь в руках")]
	if item.status == "basket" and malls.town == item.town and malls.spot() == "mall/%s/%s" % [item.town,Mall.STOCK[sku][0]]:
		rows.append(["Вернуть на эту полку", return_to_shelf.bind(game,key)])
	if item.status != "basket" and not caption.is_empty():
		rows.append([caption, use_item.bind(game,key)])
	elif item.status != "basket":
		if sku == "speaker":
			rows.append(["Включить или выключить приёмник", portable_radio.bind(game)])
		text += "\nВ приёмке ТРЦ можно предложить эту вещь оценщику."
	rows.append(["Назад", purchases.bind(game,0)])
	game._open("mall_item","ПОКУПКИ",str(Mall.STOCK[sku][1]),text,rows)

static func return_to_shelf(game: Node, key: String) -> void:
	var malls = game.friday.region.malls
	if malls.accounts.return_item(key,int(game.friday.absolute_minute)):
		game._save()
	game._close()
	game.hud.message("Товар снова на полке.")

static func portable_radio(game: Node) -> void:
	game.dinner.state.pocket_radio = not bool(game.dinner.state.get("pocket_radio",false))
	game.sound.portable = game.dinner.state.pocket_radio
	game.sound._radio_music()
	game._close()
	game._save()

static func use_item(game: Node, key: String) -> void:
	var story = game.friday
	var accounts = story.region.malls.accounts
	var item: Dictionary = accounts.book.items[key]
	var kind := str(Mall.STOCK[item.sku][3])
	var private_place: bool = story.room == "home" or game.player.position.distance_to(story.region.point("river_camp")) <= 9
	if kind in ["shower","brush"] and not private_place:
		game._close()
		game.hud.message("Нужна вода. Умыться можно дома или в лагере у реки.")
		return
	if not accounts.consume(key,int(story.absolute_minute)):
		return
	match kind:
		"water": story.hygiene.hydrate()
		"meal": story.week.eat("sandwich")
		"beer": story.hygiene.apply("beer")
		"clothes":
			story.hygiene.apply("clothes")
			Wardrobe.first_fitting(game.dinner.state, str(item.sku))
			game._update_props()
		_: story.hygiene.apply(kind)
	game._save()
	game._close()
	if kind == "clothes":
		game.hud.message("Надето · %s. Сменить можно в гардеробе." % Mall.STOCK[item.sku][1])
	else:
		game.hud.message("В руках: %s." % Mall.STOCK[item.sku][1])
