extends SceneTree

const Campaign := preload("res://sim/campaign.gd")
const Story := preload("res://sim/serial_scenes.gd")
const Population := preload("res://sim/population.gd")
const Week := preload("res://sim/first_week.gd")
const Missions := preload("res://sim/regional_missions.gd")
const Transit := preload("res://sim/transport.gd")
const Serial := preload("res://sim/serial.gd")
const WhatIf := preload("res://sim/serial_what_if.gd")
const Mayor := preload("res://sim/mayor.gd")
const CLEAN := {
	"linen": ["linen_take", "towel", "linen_help"],
	"depot": ["play_print"],
	"fish": ["play_fish"],
	"flowers": ["flowers_take", "flowers_deliver"],
	"music": ["music_take", "play_music"],
	"garage": ["garage_search", "garage_pick", "garage_honest"],
	"island": ["island_walk"],
}
const PROVOKE := {
	"linen": ["linen_take", "banner", "linen_sell"],
	"depot": ["depot_short"],
	"fish": ["fish_soup"],
	"flowers": ["flowers_take", "flowers_gift"],
	"music": ["music_take", "music_ad"],
	"garage": ["garage_search", "garage_pick", "garage_rent"],
	"island": ["island_walk"],
}

var failures := 0


func _initialize() -> void:
	for id: String in ["together", "alone", "surprise", "picnic", "skim"]:
		_test_ending(id)
	_test_every_route()
	_test_recovery()
	_test_old_contract()
	_test_pay_for_everyone()
	_test_tickets()
	if failures == 0:
		print("За мой счёт · 15 глав, все 5 исходов, 210 порядков поездок, последствия и повторная загрузка.")
	quit(failures)


func check(ok: bool, details: String) -> void:
	if not ok:
		failures += 1
		if failures < 12:
			push_error(details)


func restored(snapshot: Dictionary) -> Serial:
	var data: Dictionary = JSON.parse_string(JSON.stringify(snapshot))
	var people := Population.new(data)
	var game := Campaign.new(data)
	return Serial.new(game, Week.new(game, people), Missions.new(game, Transit.new(data), people))


func start(pay: bool, empty := false) -> Serial:
	var game := Campaign.new({"friday_promises": {"mother": "help" if pay else "dodge",
		"club": "guest" if pay else "sponsor", "boss": "kick"}})
	game.advance(515)
	game.apply("leave_job", "kick")
	game.record_distrust("ambulance_chief", "Пересменка", "ambulance_chief")
	game.state.wallets.tolya = 2000
	game.state.wallets.olya = 3000
	for lender: String in ["tolya", "olya"]:
		var amount := 700 if lender == "tolya" else 500
		var id := game.ledger.issue(lender, "hero", "neighbor", amount, 515, {"site": "office"})
		if pay:
			game.ledger.repay(id, "hero", amount, 520)
	if empty:
		game.apply("treat_guests", "do_poluchki")
	game.advance(Campaign.FIRST_DEADLINE)
	check(game.progress.intro == "passed", "Prologue passed")
	return restored(game.state)


func play(run: Serial, verb: String) -> void:
	var before := run.stamp()
	var revision := int(run.data.revision)
	var ok := run.act(before, verb)
	check(ok, before + " · " + verb + " · " + str(run.menu()) + run.last_line)
	if not ok:
		return
	check(revision + 1 == int(run.data.revision), "Revision must move exactly once")
	var before_cash := run.cash()
	check(not run.act(before, verb), "Stale event refused")
	check(run.cash() == before_cash, "No payment replay")


func city(run: Serial, kind: bool) -> void:
	play(run, "promise" if kind else "collect")
	play(run, "list" if kind else "borrow")
	play(run, "play_crane" if kind else "sweep")
	play(run, "usual" if kind else "rush")
	check(not run.delivery_received(), "No goods delivered on paper")
	run.campaign.advance(run.now() + 12)
	check(run.week.act("food_court", "company_favor", "cargo-1"), "Loaded box reached the shop")
	check(run.delivery_received() and not run.delivery_received(), "One receipt only")
	play(run, "fair" if kind else "keep_rita_share")
	play(run, "walk" if kind else "borrow_car")
	check(not run.post(2, false), "Dropping out of order rejected")
	for i in 3:
		check(run.post(i, not kind), "Physical poster %d" % i)
	play(run, "drivers" if kind else "pocket")
	play(run, "own_role" if kind else "name_everyone")
	play(run, "truth" if kind else "hide")
	check(run.chapter() == 10 and run.data.phase == "route", "Regional tasks unlock")
	check(run.fund() == 40000, "First grant in escrow")


func trip(run: Serial, id: String, clean := true) -> void:
	check(run.select_route(id), "Can mark trip " + id)
	for action: String in (CLEAN if clean else PROVOKE)[id]:
		play(run, action)
	check(run.data.cases.has(id) and not run.select_route(id), "Single stamp " + id)


func _test_ending(id: String) -> void:
	var clean := id in ["together", "surprise", "picnic"]
	var run := start(clean, clean)
	city(run, clean)
	run = restored(run.state)
	check(run.select_route("flowers"), "Start delivery")
	play(run, "flowers_take")
	trip(run, "depot", clean)
	trip(run, "linen", clean)
	run = restored(run.state)
	check(run.select_route("flowers") and run.target().site == "hotel", "Mid-order switch persists")
	play(run, "flowers_deliver" if clean else "flowers_gift")
	check(run.fund() == (100000 if clean else 85000), "Three grants minus cuts")
	check(run.chapter() == 13 and run.prepared(), "Crew and regional requirements before invitation")
	play(run, "front" if clean else "reverse")
	play(run, "escort" if clean else "ditch")
	run = restored(run.state)
	var repeats := 10
	while run.data.phase == "reckoning" and repeats > 0:
		repeats -= 1
		var options: Array = run.menu().rows.map(func(o): return o[0])
		if id == "alone" and options.has("donate"):
			var fund := run.fund()
			play(run, "donate")
			check(run.fund() > fund, "Delivery contribution reduces the remaining cost")
		elif id == "skim" and options.has("blame"):
			play(run, "blame")
		elif id == "alone" and options.has("dodge"):
			play(run, "dodge")
		else:
			play(run, str(options[0]))
	check(run.data.phase == "cashier", "No permanent guests in front of cashier")
	if id in ["picnic", "skim"]:
		play(run, "stay")
		play(run, "back")
		play(run, "stay")
		play(run, id)
		check(not run.campaign.progress.get("sailed", false), "A shore party is not a voyage")
	else:
		var own := run.cash()
		var shortfall := 100000 - run.fund()
		play(run, "pay")
		run = restored(run.state)
		check(int(run.campaign.progress.dock_paid) == 50000, "Deposit restored")
		play(run, "pay")
		check(run.cash() == own - shortfall and run.fund() == 0, "Final payment debited correctly")
		play(run, "together")
		play(run, "change")
		play(run, id)
		play(run, "horn")
		check(run.campaign.progress.sailed, "Horn in campaign")
	run = restored(run.state)
	check(run.data.phase == "done" and run.data.ending == id and run.data.history.size() == 15, "Finale " + id)
	check(run.data.result.id == id and not run.data.result.lines.is_empty(), "Personal epilogue " + id)
	_compare_preview(run, "shore" if id in ["picnic", "skim"] else "collective")
	if not clean:
		check(WhatIf.preview(run.data.at_desk, "collective", "surprise").is_empty(), "Нельзя придумать доверие задним числом")
	check(not run.campaign.reputation.won(), "The story never fakes 20/20")
	check(run.campaign.progress.ending == "", "Free play after a party")
	var office := Mayor.new(run.state)
	for factory: String in Mayor.BREWERIES:
		office.visit_brewery(factory)
	check(office.offer().phase == "open" and office.accept_deal(), "Mayor can call after a real story")
	for factory: String in Mayor.BREWERIES:
		office.verify_brewery(factory)
	check(office.resolve("honor"), "Five payrolls can be closed on the same invitation")
	var previous_result := JSON.stringify(run.data.result)
	for bonus: String in ["fish", "garage", "music", "island"]:
		trip(run, bonus, clean)
	check(run.data.history.size() == 15 and JSON.stringify(run.data.result) == previous_result, "Side stories do not rewrite an ending")


func _test_every_route() -> void:
	var first := start(true, true)
	city(first, true)
	var cases := 0
	# Reuse the static census; the journal, all memories and wallets are
	# restored independently for every permutation.
	for a: String in CLEAN:
		for b: String in CLEAN:
			for c: String in CLEAN:
				if a == b or b == c or a == c:
					continue
				var data := first.state.duplicate(true)
				var game := Campaign.new(data)
				var people := first.population
				var base := people.state
				people.state = data
				var run := Serial.new(game, Week.new(game, people), Missions.new(game, Transit.new(data), people))
				for id: String in [a,b,c]:
					trip(run, id)
				check(run.prepared() and run.fund() == 100000, "No stranded path " + a + b + c)
				people.state = base
				cases += 1
	check(cases == 210, "All ordered choices")


func _compare_preview(run: Serial, plan: String) -> void:
	var before := JSON.stringify(run.state)
	var photo: Dictionary = run.data.at_desk
	var result := WhatIf.preview(photo, plan, run.data.ending)
	check(not result.is_empty() and result.get("cash") == run.cash(), "Верный расчёт кошелька " + run.data.ending)
	check(result.get("paid") == run.campaign.progress.dock_paid, "Верный расчёт у причала")
	check(result.get("body") == run.data.result.body, "Совпадает финальная реплика")
	check(result.get("lines", []) == run.data.result.lines.slice(0, -1), "Друзья помнят обещания")
	check(WhatIf.preview(photo, "own", "skim").is_empty(), "Нельзя получить комиссию за свой билет")
	check(WhatIf.preview(photo, "unknown", "together").is_empty(), "Отвергнуть несуществующий ответ")
	for key: String in WhatIf.plans(photo):
		for choice: String in WhatIf.TITLES:
			WhatIf.preview(photo, key, choice)
	check(before == JSON.stringify(run.state), "Просмотр ничего не меняет в сохранении")


func _test_recovery() -> void:
	var run := start(true)
	for i in 4:
		run.campaign.advance(run.now() + 1440)
		run.campaign.finish_shift("taxi", "day-" + str(i))
	check(run.campaign.progress.ending == "ordinary", "Worker's ending still triggers")
	check(run.campaign.apply("resume_free_play"), "Can return to story")
	run.campaign.advance(run.now() + 1440)
	run.campaign.finish_shift("taxi", "recovered")
	check(run.campaign.progress.ending == "", "No infinite replay")
	city(run, true)


func _test_old_contract() -> void:
	var run := start(true)
	run.week.act("fairground", "take_magnet")
	for id: String in ["sanya", "driver_kostya"]:
		run.week.act("taxi_stand", "meet", id)
	for id: String in ["rita", "lekha"]:
		run.week.act("food_court", "meet", id)
	run.week.act("food_court", "company_favor", "legacy")
	run.week.act("food_court", "company_share", "keep_rita_share")
	var balance := run.cash()
	for verb: String in ["promise", "list", "found", "receipt", "remember"]:
		play(run, verb)
	check(run.cash() == balance and run.data.flags.rita_short, "No second payout on legacy save")


func _test_pay_for_everyone() -> void:
	var run := start(true)
	city(run, false)
	check(run.week.state.incident == "", "Заявление об учениях не сочиняет пропажу товара")
	for id in ["garage", "depot", "flowers"]:
		trip(run, id, id == "garage")
	play(run, "front")
	play(run, "petrovich")
	var met := []
	while run.data.phase == "reckoning":
		for c: Dictionary in run.data.claims:
			if c.answer == "":
				met.append(c.key)
				break
		var verbs: Array = run.menu().rows.map(func(x): return x[0])
		if "donate" in verbs:
			play(run, "donate")
		elif "keep" in verbs:
			play(run, "keep")
		else:
			play(run, verbs[0])
	check(met.has("flowers") and met.has("depot"), "Обе истории вскрылись за столом")
	var before := run.cash()
	check(run.diverted() == 10000 and before >= 110000, "Присвоенные гранты")
	check(run.campaign.progress.dock_paid == 0, "Стол ещё не оплачен")
	var low := restored(run.state)
	low.ledger.transfer("hero", "food_court", low.cash() - 109999, "meal")
	check(not low.act(low.stamp(), "self_pay") and low.campaign.progress.dock_paid == 0, "Недостача не даёт начать полную оплату")
	play(run, "self_pay")
	check(run.cash() == before - 110000, "Личные деньги и полное возмещение грантов")
	check(run.fund() == 0 and run.ledger.balance("depot_union") == 100000, "Гранты вернулись в фонд")
	check(run.data.flags.self_paid and run.data.flags.returned_grants == 100000, "Рита записала возврат")
	play(run, "together")
	play(run, "horn")
	check("100 000 ₽" in " ".join(run.data.result.lines), "Своё обещание сдержал")
	_compare_preview(run, "own")
	var fee := WhatIf.preview(run.data.at_desk, "deposit", "skim")
	check(fee.paid == 50000 and fee.cash == before + 10000, "Бронь не возвращается при отказе")


func _test_tickets() -> void:
	var transit := Transit.new({"cash":0, "card":0})
	check(transit.take_mail("hero", "brod_pier", "advokatura_pier", 500), "Broke passenger can carry mail")
	check(transit.cancel("hero") and not transit.cancel("hero"), "Cancel one reservation")
	check(transit.ledger.balance("hero") == 0, "No phantom payout")
	transit.ledger.state.card = 230
	check(transit.buy("hero", "brod_pier", "advokatura_pier", 500), "Regular ticket")
	check(transit.cancel("hero") and transit.ledger.balance("hero") == 230, "Refund once")
	check(transit.buy("hero", "brod_station", "bereg_station", 501), "Freed ticket can be reassigned")
	check(transit.board("hero", "brod_station", 715) and not transit.cancel("hero"), "Can't cancel onboard")
