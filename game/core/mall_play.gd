extends RefCounted

const Accounts := preload("res://sim/mall_accounts.gd")
const Reach := preload("res://core/interaction_reach.gd")
const PREFIX := "mall/"
const NODES := ["food","wear","homeware","electronics","cash","crew","dispatch","entry"]
const LABELS := {"entry":"Вход и план ТРЦ","cash":"Касса гипермаркета","crew":"Компания у фудкорта","dispatch":"Приёмка товара"}
var world
var game
var story
var accounts: Accounts
var cast := {}
var town := ""
var entered := ""
var tick := 0.0

func _init(region) -> void:
	world = region
	game = region.game
	story = region.friday
	accounts = Accounts.new(game.dinner.state, story.population)
	entered = str(accounts.book.get("browsing", ""))

func at(city: String, department: String) -> Vector3:
	return world.regions.site("mall_" + city + ("" if department == "entry" else "_" + department))

func booked(id: String) -> bool:
	for city: String in Accounts.TOWNS:
		if id in _cast_ids(city):
			return accounts.open(city, int(story.absolute_minute))
	return false

func _cast_ids(city: String) -> Array:
	return [city+".191",city+".193",city+".194",_clerk(city)]

func _offset(id: String) -> Vector3:
	if id.ends_with(".193"):
		return Vector3(-2.5,0,.1)
	if id.ends_with(".194"):
		return Vector3(.7,0,2.25)
	return Vector3.ZERO

func _clerk(city: String) -> String:
	return "%s.192" % city

func _name(id: String) -> String:
	return str(story.population.people.get(id, {}).get("name", "Дежурный"))

func _distance(key: String) -> float:
	return game.player.global_position.distance_to(at(town,key))

func update(delta: float) -> void:
	tick += delta
	if tick < .12:
		return
	var elapsed := tick
	tick = 0.0
	var minute := int(story.absolute_minute)
	accounts.advance(minute)
	var near := ""
	if story.room.is_empty():
		for city: String in Accounts.TOWNS:
			var front := at(city,"entry")
			if front.is_finite() and game.player.global_position.distance_squared_to(front) < 92.0 * 92.0:
				near = city
				break
	if not entered.is_empty():
		var plot: Dictionary = world.regions.malls.plot(entered)
		var local: Vector3 = plot.basis.inverse() * (game.player.global_position - Vector3(plot.origin))
		var outside := absf(local.x) > Accounts.Catalog.WIDTH * .5 + 1.2 or absf(local.z) > Accounts.Catalog.DEPTH * .5 + 1.2
		if near != entered or outside:
			var clerk := _clerk(entered)
			var witnessed := ""
			if cast.has(clerk) and is_instance_valid(cast[clerk]) and _sees(cast[clerk]):
				witnessed = clerk
			if accounts.leave(entered, witnessed, minute):
				game.hud.message("Кассир окликнул тебя у выхода." if witnessed != "" else "Товар остался у тебя без чека.")
			entered = ""
			accounts.book.browsing = ""
			game._save()
	if near != town:
		dispose()
		town = near
	if town == "":
		return
	var open := accounts.open(town, minute)
	var plot: Dictionary = world.regions.malls.plot(town)
	for id: String in _cast_ids(town):
		var job: Dictionary = accounts.book.jobs.get(id,{})
		var wait: bool = job.get("stage") in ["on_way","waiting"]
		if (not open and not wait) or story.conflict.incidents.unavailable(id):
			if cast.has(id) and not story.conflict.covers(id):
				cast[id].queue_free()
				cast.erase(id)
			continue
		if story.conflict.covers(id):
			continue
		var crew: bool = id != _clerk(town)
		var origin := at(town,"crew" if crew else "cash")
		var offset: Vector3 = plot.basis * _offset(id)
		origin += offset
		var dest := origin
		if crew and wait:
			var end := at(town,"dispatch") + offset*.58
			var duration := maxf(1, int(job.ready) - int(job.began))
			var t := clampf((float(story.absolute_minute)-int(job.began))/duration, 0, 1)
			dest = origin.lerp(end, t)
		if not dest.is_finite():
			continue
		if not cast.has(id):
			var actor: Node3D = _borrow_actor(id)
			if actor == null:
				actor = game._actor("olya" if _female(id) else ("sanya" if crew else "boss"), world, dest, PI)
				actor.set_meta("resident_id", id)
			else:
				actor.reparent(world)
			cast[id] = actor
		var actor: Node3D = cast[id]
		var old := actor.position
		actor.call("step_on_foot", dest, 2.1 * elapsed)
		var change := actor.position - old
		if change.length() > .01:
			actor.rotation.y = atan2(-change.x,-change.z)
		elif actor.position.distance_to(game.player.position) < 6:
			var facing: Vector3 = game.player.position - actor.position
			actor.rotation.y = rotate_toward(actor.rotation.y, atan2(-facing.x,-facing.z), elapsed * 2.2)
		actor.call("pose", change.length() / elapsed, false, elapsed)

func _borrow_actor(id: String) -> Node3D:
	if not is_instance_valid(story.street_people) or not story.street_people.actors.has(id):
		return null
	var actor: Node3D = story.street_people.actors[id].actor
	story.street_people.actors.erase(id)
	return actor

func _female(id: String) -> bool:
	var first := _name(id).get_slice(" ",0)
	return first in story.population.FEMALE

func _sees(actor: Node3D) -> bool:
	var diff: Vector3 = game.player.position - actor.position
	return diff.length() <= 22.0 and -actor.global_basis.z.dot(diff.normalized()) > .08 and Reach.clear(game.get_world_3d(), actor.position, game.player.position)

func dispose() -> void:
	for id: String in cast:
		if is_instance_valid(cast[id]):
			cast[id].queue_free()
	cast.clear()

func spot() -> String:
	if town.is_empty() or game.driving or not story.room.is_empty():
		return ""
	var best := ""
	var d := 2.25
	for department: String in NODES:
		var pos := at(town, department)
		if department == "crew":
			for id: String in cast:
				if id == _clerk(town) or accounts.book.jobs.get(id,{}).get("stage") == "waiting":
					continue
				var person_at: Vector3 = cast[id].global_position
				var gap: float = game.player.position.distance_to(person_at)
				if gap < d and Reach.clear(game.get_world_3d(),game.player.position,person_at):
					d = gap
					best = PREFIX + town + "/crew/" + id
			continue
		var dist: float = game.player.position.distance_to(pos)
		if dist < d and Reach.clear(game.get_world_3d(),game.player.position,pos):
			d = dist
			best = PREFIX + town + "/" + department
	return best

func prompt(key: String) -> String:
	var dept := key.get_slice("/",2)
	if dept == "crew":
		return "E · Поговорить · " + _name(key.get_slice("/",3))
	return "E · " + str(Accounts.DEPARTMENTS.get(dept,LABELS.get(dept,"ТРЦ")))

func interact(key: String) -> bool:
	if key != spot():
		return false
	var dept := key.get_slice("/",2)
	var rows := []
	var now := int(story.absolute_minute)
	var text := ""
	var title := str(Accounts.DEPARTMENTS.get(dept,LABELS.get(dept,"ТРЦ")))
	var id := key.get_slice("/",3)
	var close := not accounts.open(town, now)
	if dept == "entry":
		text = "Гипермаркет и фудкорт на первом этаже. Одежда, товары для дома и электроника на втором. Касса у выхода. Часы работы " + accounts.shift(town) + "."
	elif dept == "cash":
		var total := accounts.bill(town)
		text = "К оплате %d ₽. Касса закрывает и корзины, набранные перед окончанием смены." % total
		if total > 0:
			rows.append(["Оплатить корзину · %d ₽" % total, _checkout])
			if cast.has(_clerk(town)):
				rows.append(["Попросить записать на завтра", _borrow_cart])
	elif close and dept not in ["crew","dispatch"]:
		text = "Отдел закрыт. Расписание " + accounts.shift(town) + "."
	elif Accounts.DEPARTMENTS.has(dept):
		text = "Выбери товар с полки. На первом этаже можно рассчитаться за всю корзину."
		for sku: String in Accounts.STOCK:
			if Accounts.STOCK[sku][0] == dept and accounts.on_shelf(town,sku,now)>0:
				rows.append(["%s · %d ₽" % [Accounts.STOCK[sku][1],accounts.price(town,sku)], _take.bind(sku,dept)])
	elif dept == "crew":
		title = _name(id)
		var friend: Dictionary = accounts.book.crews.get(id,{})
		var job: Dictionary = accounts.book.jobs.get(id,{})
		if friend.is_empty():
			text = "«Сюда пока ходят автобусы, домой успеем. Ты к кому?»"
			if id.ends_with(".193"):
				text = "«Ночью разгружаю фуры, днём преподаю физру. Садись, пока скамейку не увезли»."
			elif id.ends_with(".194"):
				text = "«Мне бы до последней электрички управиться. Ты с нижней набережной?»"
			rows.append(["Назваться и познакомиться", _friend.bind(id)])
		elif int(friend.trust) < 0:
			text = "«Я помню ту приёмку. Потеряй мой номер»."
		elif job.get("stage") in ["on_way","waiting"]:
			text = "«У рампы встретимся. Мои %d рублей за мной оставь»." % int(job.due_share)
		elif int(friend.last_day) == floori(now/1440.0):
			text = "«На сегодня хватит. Завтра к открытию заглядывай»."
		else:
			text = "Товар у служебной рампы. За разгрузку платят 680 ₽. Компания ещё знает про оставленный без оплаты пакет. За него предлагают 1 100 ₽. Доля напарника в обоих случаях %d ₽." % accounts.crew_share(id)
			rows.append(["Вместе разгрузить поставку",_send.bind(id,"shift")])
			rows.append(["Подговорить забрать чужой пакет",_send.bind(id,"parcel")])
	elif dept == "dispatch":
		text = "У рампы выдают заработок. Оценщик принимает одежду и вещи. С чеком цена выше."
		for partner: String in cast:
			var job: Dictionary = accounts.book.jobs.get(partner,{})
			if job.get("stage") == "waiting" and cast[partner].position.distance_to(at(town,"dispatch")) <= 3.5:
				rows.append(["Сверить долю · " + _name(partner), _share_offer.bind(partner)])
		if not close and not world.mayor.state.owner_crates.is_empty():
			rows.append(["Продать заводской ящик · 540 ₽",_sell_crate])
		if not close and accounts.carried().any(func(item: String): return accounts.offer(item) > 0):
			rows.append(["Предложить вещи оценщику", _appraise.bind(0)])
	rows.append(["Отойти",game._close])
	game._open("mall_"+dept,"ТРЦ «ПУЗЫРЧАТЫЙ КОНЬ» · "+str(Accounts.TOWNS[town].name).to_upper(),title,text,rows)
	return true

func _sell_crate() -> void:
	var ok: bool=world.mayor.sell_crate("mall_"+town)
	game._close()
	game._update_props()
	game._save()
	game.hud.message("Ящик приняли. В кассе выдали 540 ₽." if ok else "Приёмка не смогла оплатить партию.")

func _appraise(page: int) -> void:
	var ready := accounts.carried().filter(func(item: String): return accounts.offer(item) > 0)
	var rows := []
	for id: String in ready.slice(page*6,page*6+6):
		var item: Dictionary = accounts.book.items[id]
		rows.append(["%s · %d ₽" % [Accounts.STOCK[item.sku][1],accounts.offer(id)],_sell.bind(id)])
	if ready.size() > page*6+6:
		rows.append(["Дальше",_appraise.bind(page+1)])
	if page > 0:
		rows.append(["Назад",_appraise.bind(page-1)])
	rows.append(["Закончить",game._close])
	game._open("mall_appraisal","ПРИЁМКА","Оценщик","Цена указана за одну вещь.",rows)

func _sell(id: String) -> void:
	var ok := accounts.sell(town,id,int(story.absolute_minute))
	game._close()
	game._save()
	game.hud.message("Оценщик пересчитал деньги и убрал вещь." if ok else "Сделка не состоялась.")

func _share_offer(id: String) -> void:
	var job: Dictionary = accounts.book.jobs[id]
	var rows := [["Отдать долю · себе %d ₽" % (int(job.fee)-int(job.due_share)),_settle.bind(id,"share")],
		["Забрать всё · %d ₽" % job.fee,_settle.bind(id,"keep")]]
	if job.kind == "parcel":
		rows.append(["Оставить пакет и назвать его в участке",_track_report.bind(id)])
	rows.append(["Отойти",game._close])
	game._open("mall_split","ПРИЁМКА",_name(id),"«Моя доля — %d ₽, мы так договорились»." % int(job.due_share),rows)

func _take(sku: String, department: String) -> void:
	if spot() != PREFIX + town + "/" + department:
		return
	var item := accounts.take(town,sku,int(story.absolute_minute))
	if not item.is_empty():
		entered = town
		accounts.book.browsing = town
		game._save()
	game._close()
	game.hud.message("%s в корзине · к оплате %d ₽" % [Accounts.STOCK[sku][1],accounts.bill(town)] if item != "" else "В корзине или на полке уже нет места.")

func _checkout() -> void:
	var ok := accounts.checkout(town,int(story.absolute_minute))
	game._save()
	game._close()
	game.hud.message("Кассир отдал чек. I — кошелёк и покупки." if ok else "На оплату корзины не хватило.")

func _borrow_cart() -> void:
	var id := accounts.defer_payment(town,_clerk(town),int(story.absolute_minute))
	game._close()
	if id == "refused":
		game.hud.message("«С прошлого раза тебя помню. Только с оплатой». Отказ появился на карте.")
	elif not id.is_empty():
		story.phone.advance(int(story.absolute_minute))
		game.hud.message("Обменялись номерами у кассы. Сумма и срок — в Чёртофоне.")
	else:
		game.hud.message("Кассир не смог записать эту корзину.")
	game._save()

func _friend(id: String) -> void:
	if accounts.know(town,id,int(story.absolute_minute)):
		game._save()
	interact(PREFIX+town+"/crew/"+id)

func _send(id: String, kind: String) -> void:
	var ok := accounts.send(town,id,kind,int(story.absolute_minute))
	if ok:
		accounts.book.destination = [town,"dispatch"]
		game._save()
	game._close()
	game.hud.message("Встреча у рампы через 12 игровых минут. Адрес на карте." if ok else "Сегодня компания больше никуда не идёт.")

func _track_report(id: String) -> void:
	accounts.book.report = id
	game._close()
	game._save()
	game.hud.message("Дежурный принимает показания в участке Брода.")

func report() -> bool:
	var id := str(accounts.book.get("report",""))
	if id.is_empty() or game.player.position.distance_to(world.point("precinct")) > 3:
		return false
	game._open("mall_statement","ПОЛИЦЕЙСКИЙ УЧАСТОК","Объяснение по пакету",
		"Дежурный выводит имя %s и спрашивает, кто предложил дело." % _name(id),
		[["Подписать и назвать напарника",_settle.bind(id,"report")],["Уйти без заявления",game._close]])
	return true

func _settle(id: String, result: String) -> void:
	if not accounts.settle(id,result,int(story.absolute_minute)):
		game._close()
		game.hud.message("Расчёт пока невозможен. Проверь ведомость у рампы.")
		return
	else:
		accounts.book.erase("destination")
		accounts.book.erase("report")
		game._save()
	game._close()
	game.hud.message({"share":"Деньги разделены. Партнёр запомнил расчёт.","keep":"Взял всё. Напарник видел ведомость.","report":"Имя в объяснении. Показания останутся в деле."}[result])

func marker() -> Dictionary:
	if accounts.book.has("report"):
		return {"name":"Дежурная часть Брода","at":world.point("precinct")}
	var selected: Array = accounts.book.get("destination",[])
	if selected.size() == 2:
		var p := at(str(selected[0]),str(selected[1]))
		if p.is_finite():
			return {"name":"ТРЦ · "+str(Accounts.TOWNS[selected[0]].name),"at":p}
	return {}

func directory() -> void:
	var rows := []
	for city: String in Accounts.TOWNS:
		rows.append(["%s · %s · %s" % [story.population.records[city].name,Accounts.TOWNS[city].name,accounts.shift(city)],_track.bind(city)])
	if accounts.book.has("destination") or accounts.book.has("report"):
		rows.append(["Снять отметку",_track.bind("")])
	rows.append(["Назад",world.map])
	game._open("mall_directory","КАРТА РЕГИОНА","ТРЦ «Пузырчатый конь»","Четыре торговых центра принадлежат пивоваренной сети.",rows)

func _track(city: String) -> void:
	accounts.book.erase("report")
	if city.is_empty():
		accounts.book.erase("destination")
	else:
		accounts.book.destination = [city,"entry"]
		world.state.erase("map_venue")
	game._close()
	game._save()
