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
var song_scope := Callable()
var song_venue := ""
var song_title := ""
var song_cue: Dictionary = {}
var song_notice := ""
var song_judgment := ""
var song_voice: AudioStreamPlayer
var notes: Dictionary = {}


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
	game._open("casino_spin", casino_name, "Чай  |  Рыба  |  Звезда", "Барабаны крутятся.", [
		["Отойти от автомата", game._close],
	])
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
		rows.append(["Встать из-за стола", _poker_play.bind("fold", false)])
	else:
		if not state.last.is_empty():
			body += "\nВ прошлой раздаче тебе начислили %d фишек." % int(state.last.get("payout", 0))
		for bet in state.bets:
			rows.append(["Сесть за стол  ·  %d фишек" % bet, _poker_start.bind(int(bet))])
		rows.append(["К кассе", _casino_menu])
		rows.append(["Встать из-за стола", game._close])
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


func _poker_play(kind: String, stay := true) -> void:
	var result := rules.poker_play(kind)
	if not result.is_empty():
		var line := "Раздача закончена. Получено %d фишек." % int(result.get("payout", 0))
		game.hud.message(line)
		if casino_observe.is_valid():
			casino_observe.call(kind, line)
	game._save()
	if stay:
		_poker()
	else:
		game._close()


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


func karaoke(title := "ПОЛНОЧЬ", observe := Callable(), venue := "", scope := Callable()) -> void:
	song_observe = observe
	song_scope = scope
	song_venue = venue
	song_title = title
	_karaoke_menu()


func _karaoke_menu() -> void:
	var body := "Нажимай 1–4, когда отсчёт дойдёт до нуля. Строка куплета и следующая клавиша появятся на сцене."
	var rows: Array = []
	var unfinished: Dictionary = rules.state.song
	if unfinished.is_empty():
		for id: String in rules.songs_for(song_venue):
			var chart := rules.song_chart(id)
			var fee := int(chart.fee)
			var price := "%d ₽" % fee if fee > 0 else "без доплаты"
			rows.append(["%s · %s" % [chart.title, price], _begin_song.bind(id)])
	else:
		var chart := rules.song_chart(str(unfinished.id))
		if str(unfinished.get("venue", "")) == song_venue and not chart.is_empty():
			rows.append(["Продолжить «%s»" % chart.title, _begin_song.bind(str(unfinished.id))])
		rows.append(["Снять незаконченный номер", _abandon_song])
	rows.append(["Спуститься со сцены", game._close])
	game._open("karaoke", song_title, "Караоке", body, rows)


func _begin_song(id: String) -> void:
	if song_scope.is_valid() and not song_scope.call():
		return
	var unfinished: Dictionary = rules.state.song
	if unfinished.is_empty():
		if not rules.start_song(id, song_venue):
			game.hud.message("Не удалось заказать куплет. Проверь деньги.")
			return
	elif str(unfinished.id) != id or str(unfinished.get("venue", "")) != song_venue:
		return
	song_time = float(rules.state.song.progress)
	note_index = -1
	song_notice = ""
	song_judgment = ""
	singing = true
	var chart := rules.song_chart(id)
	for beat: Dictionary in chart.beats:
		_note_stream(int(beat.note))
		if float(beat.at) < song_time - .12:
			note_index = int(beat.index)
	game._close()
	_update_cue(rules.song_progress(song_time))
	game._save()


func _abandon_song() -> void:
	rules.leave_stage()
	game._save()
	_karaoke_menu()


func advance(delta: float) -> void:
	if not singing:
		return
	if song_scope.is_valid() and not song_scope.call():
		singing = false
		song_cue = {}
		game.hud.message("Куплет поставлен на паузу. Можно продолжить у микрофона.")
		game._save()
		return
	song_time += delta
	var chart := rules.song_progress(song_time)
	if chart.is_empty():
		singing = false
		song_cue = {}
	elif song_time >= float(chart.duration):
		var result := rules.finish_song(song_time)
		singing = false
		song_cue = {}
		var line := "«%s» · %d/%d нот · точность %d%%." % [result.title, result.hit_count, result.total, result.accuracy]
		game.hud.message(line)
		if song_observe.is_valid():
			song_observe.call(result)
		song_observe = Callable()
		game._save()
	else:
		_update_cue(chart)


func sing(key: int) -> bool:
	if not singing or key not in [0, 1, 2, 3]:
		return false
	var result := rules.sing(key, song_time)
	var judgments := {"perfect": "Точно", "good": "В ритме", "wrong": "Другая нота", "early": "Мимо такта"}
	song_judgment = str(judgments.get(result, ""))
	return true


func rhythm_status() -> Dictionary:
	if not singing:
		return {}
	var info := song_cue.duplicate()
	info.song = str(rules.state.song.get("id", ""))
	info.elapsed = song_time
	info.judgment = song_judgment
	return info


func _update_cue(chart: Dictionary) -> void:
	song_cue = {}
	for beat: Dictionary in chart.beats:
		var at := float(beat.at)
		var index := int(beat.index)
		if song_time >= at and index > note_index:
			note_index = index
			play_stage_note(int(beat.note))
		if song_cue.is_empty() and song_time <= at + .18 and not chart.hits.has(str(index)):
			song_cue = {"next": index, "key": int(beat.key) + 1, "at": at}
	if song_cue.is_empty():
		return
	var lines: PackedStringArray = str(chart.line).split(" / ")
	var verse := mini(lines.size() - 1, int(float(song_cue.next) * lines.size() / chart.beats.size()))
	var remaining := maxf(0.0, float(song_cue.at) - song_time)
	var countdown := "через %.1f с" % remaining if remaining > .08 else "сейчас"
	var notice := "%s\n[%d]  %s%s" % [
		lines[verse], int(song_cue.key), countdown,
		"   •   " + song_judgment if not song_judgment.is_empty() else "",
	]
	if notice != song_notice:
		song_notice = notice
		game.hud.message(notice)


func _note_stream(midi: int) -> AudioStreamWAV:
	if notes.has(midi):
		return notes[midi]
	const SAMPLE_RATE := 16000
	const SAMPLE_COUNT := 3600
	var hz := 440.0 * pow(2.0, (midi - 69.0) / 12.0)
	var pcm := PackedByteArray()
	pcm.resize(SAMPLE_COUNT * 2)
	for sample in SAMPLE_COUNT:
		var time := float(sample) / SAMPLE_RATE
		var phase := time * hz * TAU
		var envelope := minf(1.0, time * 160.0) * exp(-time * 14.0)
		var wave := (.83 * sin(phase) + .17 * sin(2.0 * phase)) * envelope
		pcm.encode_s16(sample * 2, roundi(25000.0 * wave))
	var audio := AudioStreamWAV.new()
	audio.format = AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate = SAMPLE_RATE
	audio.data = pcm
	notes[midi] = audio
	return audio


func play_stage_note(midi: int) -> void:
	if not is_instance_valid(song_voice):
		song_voice = AudioStreamPlayer.new()
		song_voice.bus = "Music"
		song_voice.volume_db = -20.0
		game.add_child(song_voice)
	song_voice.stream = _note_stream(midi)
	song_voice.play()
