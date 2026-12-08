extends RefCounted

const Leisure := preload("res://sim/leisure.gd")
const SYMBOLS := {"tea": "Чай", "fish": "Рыба", "bell": "Колокол", "star": "Звезда"}
var game
var rules: Leisure
var fishing := false
var singing := false
var song_time := 0.0
var note_index := -1
var casino_name := "ЗОЛОТАЯ РЫБКА"
var casino_observe := Callable()
var song_observe := Callable()


func _init(running_game: Node) -> void:
	game = running_game
	rules = Leisure.new(game.dinner.state)


func casino(title := "ЗОЛОТАЯ РЫБКА", observe := Callable()) -> void:
	casino_name = title
	casino_observe = observe
	_casino_menu()


func _casino_menu() -> void:
	var terms := rules.casino_terms()
	var body := "%d игровых фишек. Три одинаковых символа дают выигрыш. Шанс совпадения — %.0f%%." % [
		terms.chips, terms.winning_chance * 100.0,
	]
	if not terms.last.is_empty():
		var faces: Array[String] = []
		for symbol in terms.last.reels:
			faces.append(str(SYMBOLS.get(symbol, symbol)))
		body += "\n%s   ·   Ставка %d   ·   Выигрыш %d" % [
			"  |  ".join(faces), int(terms.last.bet), int(terms.last.payout),
		]
	var rows := [
		["Купить 500 фишек  ·  500 ₽", _chips.bind(false)],
		["Обменять все фишки на рубли", _chips.bind(true)],
		["Автомат", _machine], ["Покер с Тимуром", _poker], ["Отойти от кассы", game._close],
	]
	game._open("casino", casino_name, "Касса", body, rows)


func _chips(cash_out: bool) -> void:
	if cash_out:
		rules.cash_out(int(rules.state.chips))
	else:
		rules.buy_chips(500)
	game._save()
	_casino_menu()


func _machine() -> void:
	if rules.spin_pending():
		_spin_reels()
		return
	var terms := rules.casino_terms()
	var rows := []
	for bet in terms.bets:
		rows.append(["Прокрутить  ·  %d фишек" % bet, _bet.bind(int(bet))])
	rows.append(["К кассе", _casino_menu])
	game._open("casino_machine", casino_name, "Автомат",
		"Чай ×6, рыба ×12, колокол ×18, звезда ×60. На руках %d фишек." % int(terms.chips), rows)


func _bet(bet: int) -> void:
	if not rules.start_spin(bet):
		game.hud.message("Ставку не приняли. Проверь фишки.")
		return
	game._save()
	_spin_reels()


func _spin_reels() -> void:
	game._open("casino_spin", casino_name, "Чай  |  Рыба  |  Звезда", "Барабаны крутятся.", [])
	game.sound.effect("terminal")
	await game.get_tree().create_timer(0.92).timeout
	if not is_instance_valid(game):
		return
	var result := rules.show_spin()
	if casino_observe.is_valid() and not result.is_empty():
		casino_observe.call("slots", "Автомат принял %d фишек. Выплата %d." % [result.bet, result.payout])
	game._save()
	if game.panel == "casino_spin" and not result.is_empty():
		_casino_menu()


func _poker() -> void:
	var state := rules.poker_table()
	var rows := []
	var body: String = state.rules
	if not state.hand.is_empty():
		body = "Рука %s. Стол %s. Ставка %d." % [" ".join(state.hand), " ".join(state.board), int(state.bet)]
		rows = [
			["Вскрыть карты", _poker_play.bind("show")], ["Блефануть", _poker_play.bind("bluff")],
			["Сбросить", _poker_play.bind("fold")],
		]
		if state.sanya_agreed:
			rows.append(["Оставить долю Санька себе", _poker_play.bind("setup")])
		else:
			rows.append(["Позвать Санька в долю", _enlist])
	else:
		if not state.last.is_empty():
			body += "\nВ прошлой раздаче тебе начислили %d фишек." % int(state.last.get("payout", 0))
		for bet in state.bets:
			rows.append(["Сесть за стол  ·  %d фишек" % bet, _poker_start.bind(int(bet))])
		rows.append(["К кассе", _casino_menu])
	game._open("poker", casino_name, "Покер", body, rows)


func _poker_start(bet: int) -> void:
	if not rules.start_poker(bet):
		game.hud.message("Для этой ставки не хватает фишек.")
	game._save()
	_poker()


func _enlist() -> void:
	var agreed := rules.offer_sanya_share()
	game.hud.message("Санёк согласился зайти в долю." if agreed else "Санёк отказался.")
	game._save()
	_poker()


func _poker_play(kind: String) -> void:
	var result := rules.poker_play(kind)
	if not result.is_empty():
		var line := "Раздача закончена. Получено %d фишек." % int(result.get("payout", 0))
		game.hud.message(line)
		if casino_observe.is_valid():
			casino_observe.call(kind, line)
	game._save()
	_poker()


func camp() -> void:
	var rows := [["Закинуть у берега", _cast.bind("bank")], ["Закинуть подальше", _cast.bind("mid")]]
	for fish: Dictionary in rules.fish_inventory(game.friday.absolute_minute):
		rows.append(["Сварить уху", _cook.bind(str(fish.id))])
		rows.append(["Продать улов", _sell.bind(str(fish.id))])
		break
	rows.append(["Остаться у воды", _camp_sleep])
	rows.append(["Умыться и почистить зубы", _camp_clean])
	rows.append(["Налить из походного термоса", game.friday.drink_water.bind("Тёплая вода пахнет чаем.")])
	rows.append(["Отойти от костра", game._close])
	game._open("camp", "БЕРЕГ", "Речной лагерь", "Холодная вода у кромки. Возле палатки лежит пара сухих поленьев.", rows)


func _cast(depth: String) -> void:
	if rules.cast(depth, game.friday.absolute_minute):
		fishing = true
		game._close()
		game.hud.message("Смотри на воду. Подсекай на E, когда поплавок уйдёт.")
		game._save()


func fishing_prompt() -> String:
	if not fishing:
		return ""
	match rules.fishing_cue(game.friday.absolute_minute):
		"bite":
			return "E   ·   Клюёт. Подсекай"
		"missed":
			return "E   ·   Вымотать леску"
	return "Жди поклёвки"


func reel() -> void:
	if not fishing:
		return
	var result := rules.hook(game.friday.absolute_minute)
	fishing = false
	rules.drop_line()
	if result.is_empty() or not result.has("species"):
		game.hud.message("Рыба сорвалась.")
	else:
		game.hud.message("На крючке — %s." % result.species)
	game._save()


func _cook(id: String) -> void:
	if rules.take_fish_for_meal(id):
		game.friday.week.eat("meal")
		game.hud.message("Уха готова. Горячая еда прибавила сытости.")
	game._close()
	game._save()


func _sell(id: String) -> void:
	var amount := rules.sell_fish(id, game.friday.absolute_minute)
	game.hud.message("Рыбак забрал улов за %d ₽." % amount)
	game._close()
	game._save()


func _camp_sleep() -> void:
	game.friday.absolute_minute += 8 * 60
	game.friday.advance(0.0)
	game.hud.message("Проснулся у воды. Стало прохладнее.")
	game._close()
	game._save()


func _camp_clean() -> void:
	game.friday.hygiene.apply("shower")
	game.friday.hygiene.apply("brush")
	game.hud.message("Умылся у воды и почистил зубы.")
	game._close()
	game._save()


func karaoke(title := "ПОЛНОЧЬ", observe := Callable()) -> void:
	song_observe = observe
	game._open("karaoke", title, "Караоке", "Подхватывай ноты клавишами 1–4. Подсказка меняется в ритм песни.", [
		["На Садовой", _begin_song.bind("sadovaya")], ["У старого причала", _begin_song.bind("pier")],
		["Спуститься со сцены", game._close],
	])


func _begin_song(id: String) -> void:
	if rules.start_song(id):
		song_time = 0.0
		note_index = -1
		singing = true
		game.sound.venue_music()
		game._close()


func advance(delta: float) -> void:
	if not singing:
		return
	song_time += delta
	var note := rules.song_progress(song_time)
	if note.get("phase") == "finished" or song_time > 18.0:
		var result := rules.finish_song(song_time)
		singing = false
		var line := "Результат караоке: %d точных нот." % int(result.get("hits", 0))
		game.hud.message(line)
		if song_observe.is_valid():
			song_observe.call("song", line)
			song_observe = Callable()
		game._save()
		return
	var index := int(note.get("index", -1))
	if index >= 0 and index != note_index:
		note_index = index
		game.hud.message("Караоке   ·   %d" % (int(note.get("key", 0)) + 1))


func sing(key: int) -> bool:
	if not singing or key not in [0, 1, 2, 3]:
		return false
	rules.sing(key, song_time)
	return true
