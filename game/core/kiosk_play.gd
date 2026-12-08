extends RefCounted

const Business := preload("res://sim/rural_kiosk.gd")
const Art := preload("res://world/lipki_grill.gd")
const Reach := preload("res://core/interaction_reach.gd")
const PREFIX := "retail/lipki/grill_"
const POINTS := {"window": Art.WINDOW, "crates": Art.CRATES, "cash": Art.CASHBOX, "oven": Art.GRILL}
const PROMPTS := {
	"window": "К окну шаурмы",
	"crates": "Ящики поставщика",
	"cash": "К денежному ящику",
	"oven": "К грилю",
	"guest": "Поговорить с покупателем",
	"neighbor": "К сменщику"
}
var parent: WeakRef
var sim: Business
var actors: Dictionary = {}
var actor_roles: Dictionary = {}
var advert_heard := false
var voiced_guest := ""
var minute_seen := -1


func _init(trade) -> void:
	parent = weakref(trade)
	sim = Business.new(trade.story)


func _trade():
	return parent.get_ref()


func _now() -> int:
	return int(_trade().story.absolute_minute)


func _name(id: String) -> String:
	return str(sim.population.people[id].name)


func _origin() -> Vector3:
	return _trade().region.regions.site(Business.SITE)


func _open(now: int) -> bool:
	return now >= Business.opens(now) and now < Business.closes(now)


func step() -> void:
	var trade = _trade()
	var now := _now()
	var nearby: bool = trade.active_town == "lipki" and trade.story.room.is_empty()
	if not nearby and not sim.state.owned:
		clear()
		return
	if now != minute_seen:
		minute_seen = now
		if sim.tick(now):
			trade.story.phone.advance(now)
			trade.game._save()
	if not nearby:
		clear()
		return
	var wanted := {}
	var s := sim.state
	var prepared := trade.game.get_tree().get_first_node_in_group("kiosk_prepared_wrap") as Node3D
	if is_instance_valid(prepared):
		prepared.visible = bool(s.get("wrapped", false))
	if not s.owned and _open(now):
		wanted[s.seller] = {"role": "cook", "at": Art.COOK}
	if Business.worker_at(s, now):
		wanted[s.worker] = {
			"role": "cook" if s.shift.status == "hired" else "neighbor",
			"at": Art.COOK if s.shift.status == "hired" else Art.NEIGHBOR
		}
	var visit := Business.guest(s, now)
	if not visit.is_empty():
		var elapsed := float(visit.phase) + fposmod(float(trade.story.absolute_minute), 1.0)
		var t := (
			clampf(elapsed / 3., 0., 1.)
			if elapsed < 18.0
			else 1. - clampf((elapsed - 18.) / 4., 0., 1.)
		)
		wanted[visit.id] = {
			"role": "guest", "at": Art.PATH.lerp(Art.HANDOFF, t), "moving": t < .999
		}
	for id: String in actors.keys():
		if not wanted.has(id):
			_remove(id)
	for id: String in wanted:
		var target: Dictionary = wanted[id]
		var actor: Node3D = actors.get(id)
		if not is_instance_valid(actor):
			trade.story.street_people.withdraw([id])
			actor = trade.story.street_people.create_resident(sim.population.people[id])
			actor.reparent(trade.region.regions, false)
			actors[id] = actor
		actor_roles[id] = target.role
		actor.position = _origin() + Vector3(target.at)
		actor.rotation.y = (
			PI if target.role == "cook" else (0. if visit.get("phase", 0) < 18 else PI)
		)
		actor.call("pose", 1.2 if target.get("moving", false) else 0., false, .15)
		var held: Array = [
			str(target.role),
			str(visit.get("key", "")),
			sim.state.receipts.has(visit.get("key", ""))
		]
		if actor.get_meta("kiosk_prop", []) != held:
			actor.set_meta("kiosk_prop", held)
			actor.call(
				"hold",
				(
					"kiosk_wrap"
					if target.role == "guest" and held[2]
					else ("receipt" if target.role == "cook" else "")
				)
			)


func _remove(id: String) -> void:
	var actor: Node3D = actors[id]
	actor.hide()
	actor.queue_free()
	actors.erase(id)
	actor_roles.erase(id)


func clear() -> void:
	advert_heard = false
	for id: String in actors.keys():
		_remove(id)


func spot() -> String:
	var trade = _trade()
	if trade.active_town != "lipki" or trade.game.driving or trade.game.player.seated:
		return ""
	var origin := _origin()
	var at: Vector3 = trade.game.player.position
	var closest := 1.16 * 1.16
	var chosen := ""
	for key: String in POINTS:
		var pt := origin + Vector3(POINTS[key])
		var d := at.distance_squared_to(pt)
		if d < closest and Reach.clear(trade.game.get_world_3d(), at, pt):
			closest = d
			chosen = key
	for id: String in actors:
		var role: String = actor_roles[id]
		if role not in ["guest", "neighbor"]:
			continue
		var actor: Node3D = actors[id]
		var d := at.distance_squared_to(actor.position)
		if d < closest and Reach.clear(trade.game.get_world_3d(), at, actor.position):
			closest = d
			chosen = role
	return PREFIX + chosen if not chosen.is_empty() else ""


func prompt(id: String) -> String:
	return "E   ·   " + str(PROMPTS[id.trim_prefix(PREFIX)])


func _show(kind: String, title: String, text: String, rows: Array) -> void:
	rows.append(["Отойти", _trade().game._close])
	_trade().game._open("grill_" + kind, Business.TITLE, title, text, rows)


func panel(id: String) -> bool:
	if id != spot():
		return false
	var key := id.trim_prefix(PREFIX)
	var s := sim.state
	var now := _now()
	var rows := []
	var line := ""
	var title := ""
	match key:
		"window":
			title = "Окно у сельмага"
			if not advert_heard and _open(now):
				_trade().game.sound.speak("grill_ad")
				advert_heard = true
			line = "По будням 09–19, в выходные 12–21. Соус один, названия на выбор."
			if not _open(now):
				line += " Сегодня окно закрыто."
			elif not s.owned:
				line += (
					" %s продаёт готовую точку вместе с оборудованием и остатком продуктов."
					% _name(s.seller)
				)
				rows.append(["Взять шаурму и поесть · 210 ₽", _act.bind(key, "snack")])
				rows.append(["Посмотреть условия покупки", _deed])
			else:
				line += " Ты хозяин. Чтобы работать самому, сверни порцию у гриля слева и отдай её человеку у окна. Ящики поставщика и касса справа."
				if s.get("wrapped", false):
					rows.append(["Съесть свою готовую порцию", _act.bind(key, "snack")])
				if sim.campaign.progress.distrust.has(s.worker):
					line += " %s больше не берёт твои смены." % _name(s.worker)
				elif s.shift.is_empty() or s.shift.status == "paid":
					rows.append(["Позвать сменщика · 360 ₽ до закрытия", _act.bind(key, "hire")])
		"crates":
			title = "Ящики поставщика"
			line = (
				"В ящике 6 порций за 420 ₽. Поставка по будням с 07 до 15, в выходные с 10 до 16. Сейчас в запасе %d."
				% int(s.stock)
			)
			if s.owned and Business.supplier_open(now):
				rows.append(["Оплатить ящик из своих денег", _act.bind(key, "restock")])
		"oven":
			title = "Гриль и доска"
			line = (
				"Капуста, мясо, лаваш. Осталось %d наборов. Готовых у окна: %d."
				% [s.stock, 1 if s.get("wrapped", false) else 0]
			)
			if s.owned and _open(now) and not s.get("wrapped", false):
				rows.append(["Срезать мясо и завернуть порцию", _act.bind(key, "wrap")])
		"guest":
			var visit := Business.guest(s, now)
			if visit.is_empty():
				return false
			title = _name(visit.id)
			if voiced_guest != str(visit.key) and not s.receipts.has(visit.key):
				_trade().game.sound.speak(_voice("grill_guest", visit.id))
				voiced_guest = str(visit.key)
			if s.receipts.has(visit.key):
				line = "«Горячая! Так и поеду в автобусе, обеими руками». За эту покупку уже уплачено."
			elif visit.phase < 3:
				line = "«Сейчас подойду к окну. Можно с хрустящим краешком?»"
			else:
				line = "«Одну с собой за 210. Если скажут, что я здесь обедаю каждый день, им не верь. В воскресенье я прихожу позже»."
				if s.owned:
					rows.append(
						["Передать готовую шаурму · 210 ₽", _act.bind(key, "serve", visit.key)]
					)
		"cash", "neighbor":
			title = _name(s.worker) if key == "neighbor" else "Денежный ящик"
			if not s.owned:
				line = "Ключи у владельца."
			else:
				line = (
					"В кассе %d ₽. Выручка за время владения %d ₽. На поставки потрачено %d ₽. Себе забрано %d ₽."
					% [sim.ledger.balance(Business.TILL), s.gross, s.supplies, s.drawn]
				)
				if key == "cash" and sim.ledger.balance(Business.TILL) > 0:
					rows.append(["Переложить выручку в свой кошелёк", _act.bind(key, "draw")])
				if not s.shift.is_empty():
					var owed: int = sim.ledger.amount_due(s.shift.contract, now)
					line += (
						"\n%s · смена до %s, к выплате %d ₽."
						% [_name(s.worker), _trade().story._deadline(s.shift.ends), owed]
					)
					if owed > 0:
						rows.append(
							["Рассчитаться из кассы · %d ₽" % owed, _act.bind(key, "wage_till")]
						)
						rows.append(
							[
								"Рассчитаться из своего кошелька · %d ₽" % owed,
								_act.bind(key, "wage_hero")
							]
						)
						if s.shift.status != "cheated" and now >= int(s.shift.start) + 10:
							rows.append(
								[
									"Сказать, что касса пустая, и удержать зарплату",
									_act.bind(key, "cheat")
								]
							)
					if s.shift.status == "cheated":
						line += " «За свою смену я приду завтра в полдень к лавке. Номер твой у меня записан»."
	_show(key, title, line, rows)
	return true


func _voice(base: String, person: String) -> String:
	var first := _name(person).get_slice(" ", 0)
	return base + ("_f" if first in sim.population.FEMALE else "_m")


func _deed() -> void:
	_show(
		"deed",
		"Передача торговой точки",
		(
			"14 000 ₽ из своего кошелька. Получишь киоск, гриль и %d порций сырья. Деньги из старой кассы заберёт прежний владелец. Доход появится, когда покупатель расплатится."
			% sim.state.stock
		),
		[["Купить киоск за 14 000 ₽", _act.bind("window", "buy")]]
	)


func _act(key: String, what: String, visit_key := "") -> void:
	if spot() != PREFIX + key:
		return
	var ok := false
	var note := ""
	var now := _now()
	match what:
		"buy":
			ok = sim.buy(now)
			note = "Точка твоя. Приготовь первую порцию у бокового гриля."
		"snack":
			ok = sim.snack(now)
			if ok:
				_trade().story.week.eat("meal")
			note = "Шаурма горячая. Голод отступил."
		"restock":
			ok = sim.restock(now)
			note = "Принят ящик. Шесть наборов в запасе."
		"wrap":
			ok = sim.wrap_order(now)
			note = "Одна горячая порция готова. Передай её покупателю у окна."
		"serve":
			ok = Business.guest(sim.state, now).get("key", "") == visit_key and sim.serve(now)
			note = "Покупатель забрал шаурму. В кассу поступило 210 ₽."
		"draw":
			var amount := sim.withdraw(now)
			ok = amount > 0
			note = "Из кассы в кошелёк переложено %d ₽." % amount
		"hire":
			ok = sim.hire(now)
			note = (
				"%s выходит к грилю. Зарплата и срок сохранены в Чёртофоне."
				% _name(sim.state.worker)
			)
		"wage_till", "wage_hero":
			ok = sim.pay(now, what == "wage_till")
			note = "Сменщик получил свои деньги."
		"cheat":
			ok = sim.withhold(now)
			note = "Сменщик ушёл без денег. Завтра в 12:00 он придёт за расчётом к киоску."
	if ok:
		_trade().story.phone.advance(now)
		if what == "hire":
			_trade().story.phone.remember_where(sim.state.worker, Business.SITE, sim.state.worker)
		elif what == "cheat":
			_trade().game.sound.speak(_voice("grill_wage", sim.state.worker))
		_trade().game._save()
		if what in ["buy", "draw", "serve", "wage_till", "wage_hero"]:
			_trade().game.sound.effect("terminal")
		step()
	else:
		note = "Сделка не состоялась. Проверь остаток денег, продуктов и время на табличке."
	_show("receipt", PROMPTS[key], note, [])
