extends SceneTree

const Leisure = preload("res://sim/leisure.gd")

var failures: int

func _initialize() -> void:
	_casino()
	_poker()
	_fishing()
	_karaoke()
	_kunis_karaoke()
	if failures == 0:
		print("Leisure: slots/chips, poker, fishing, timing and twelve distinct Kunis songs passed.")
	quit(failures)

func _check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)

func _casino() -> void:
	var activity := Leisure.new({})
	_check(is_equal_approx(activity.casino_terms().winning_chance, 0.10), "Published chance matches reel weights")
	_check(not activity.start_spin(100), "Cannot play without chips")
	_check(activity.buy_chips(10000), "Only in-game rubles buy chips")
	_check(activity.ledger.balance("hero") == 90000, "Chip purchase is an actual ledger transfer")
	_check(not activity.start_spin(73), "Only displayed stakes are available")
	_check(activity.start_spin(100), "Stake accepted")
	_check(activity.state.chips == 9900 and not activity.cash_out(100), "Pending spin debits stake and blocks cash-out until result")
	var loaded := Leisure.new(JSON.parse_string(JSON.stringify(activity.shared)))
	var original := activity.show_spin()
	var resumed := loaded.show_spin()
	_check(",".join(original.reels) == ",".join(resumed.reels) and resumed.reels.size() == 3,
		"Pending reels do not change during reload")
	_check(int(original.payout) == int(resumed.payout) and int(original.bet) == int(resumed.bet),
		"Pending stake and winnings stay the same during reload")
	_check(loaded.show_spin().is_empty(), "A spin never pays twice")
	var wins := 0
	for index in range(50):
		var before := int(loaded.state.chips)
		_check(loaded.start_spin(50), "Has enough chips to start")
		var result := loaded.show_spin()
		_check(loaded.state.chips == before - 50 + int(result.payout), "Displayed result agrees with chips")
		if int(result.payout) > 0:
			wins += 1
			_check(result.reels[0] == result.reels[1] and result.reels[1] == result.reels[2], "Winning symbols form a visible row")
	_check(wins > 0 and wins < 50, "Seed produces win and loss")
	var chips := int(loaded.state.chips)
	_check(loaded.cash_out(chips) and loaded.state.chips == 0, "Cashier redeems remaining chips")
	_check(loaded.ledger.balance("hero") == 90000 + chips, "Cash-out adds exact chip value")

func _fishing() -> void:
	var activity := Leisure.new({})
	_check(activity.cast("deep", 500.0), "Known depth is selectable")
	_check(activity.hook(500.0).reason == "early", "Reeling before the bite fails")
	_check(activity.cast("deep", 501.0), "Can recast after missing")
	var bite := float(activity.state.cast.bite)
	var loaded := Leisure.new(JSON.parse_string(JSON.stringify(activity.shared)))
	_check(loaded.fishing_cue(bite - 0.1) == "waiting", "Bite moment survives a save")
	_check(loaded.fishing_cue(bite + 0.1) == "bite", "Cue opens at bite")
	var fish := loaded.hook(bite + 0.1)
	_check(fish.caught and fish.species == "Лещ" and loaded.fish_inventory(bite).size() == 1, "Successful hook yields unique fish")
	_check(loaded.sell_fish(fish.id, bite + 50.0) == 550, "Fish sale credits quoted price")
	_check(loaded.sell_fish(fish.id, bite + 50.0) == 0, "Sold fish cannot be sold twice")
	_check(loaded.cast("bank", 600.0), "Fishing can resume")
	bite = float(loaded.state.cast.bite)
	fish = loaded.hook(bite + 1.0)
	_check(loaded.sell_fish(fish.id, bite + 1442.0) == 0, "Buyer refuses stale fish")
	_check(loaded.take_fish_for_meal(fish.id), "Catch can be consumed as an alternative")
	_check(loaded.fish_inventory(bite + 1442.0).is_empty(), "No duplicate item after consumption")

func _poker() -> void:
	var activity := Leisure.new({})
	activity.buy_chips(1000)
	_check(activity.start_poker(100), "Poker starts with a table stake")
	var table := activity.poker_table()
	_check(table.hand.size() == 2 and table.board.size() == 3 and not table.has("rival"), "Visible cards respect the five-card rules")
	_check(not activity.start_spin(100) and not activity.cash_out(100), "Poker holds the table while the hand is unresolved")
	var loaded := Leisure.new(JSON.parse_string(JSON.stringify(activity.shared)))
	_check(",".join(loaded.poker_table().hand) == ",".join(table.hand), "Card order survives reload")
	var before := int(loaded.state.chips)
	var bluff := loaded.poker_play("bluff")
	_check(loaded.state.chips == before - 100 + int(bluff.payout), "Bluff requires a real raise")
	_check(bluff.outcome in ["won", "lost", "rival_folded", "split"], "Opponent may fold or show down")
	_check(loaded.poker_play("bluff").is_empty(), "Poker round pays no second time")
	_check(loaded.start_poker(100), "Another round can start")
	_check(loaded.poker_play("setup").is_empty(), "Sanya must agree before risking his money")
	_check(loaded.offer_sanya_share(), "Sanya can consent before the player's decision")
	var ally_balance := loaded.ledger.balance("sanya")
	var betrayal := loaded.poker_play("setup")
	_check(betrayal.sanya_remembers and loaded.ledger.balance("sanya") == ally_balance - 100, "Betrayal changes both money and memory")
	_check(loaded.shared.personal_distrust.has("sanya"), "Sanya's response persists")
	_check(loaded._poker_score([48, 12, 8, 4, 0]).category == 8, "Ace can complete the lowest straight flush")

func _karaoke() -> void:
	var activity := Leisure.new({})
	_check(activity.start_song("sadovaya"), "Choose an original song")
	var chart := activity.song_chart("sadovaya")
	for beat in chart.beats:
		_check(activity.sing(int(beat.key), float(beat.at)) == "perfect", "Correct timed note")
	var loaded := Leisure.new(JSON.parse_string(JSON.stringify(activity.shared)))
	var final := loaded.finish_song(float(chart.duration))
	_check(final.accuracy == 100 and final.best == 100, "Full combo after save is recorded")
	_check(loaded.finish_song(float(chart.duration)).is_empty(), "Song cannot be settled twice")
	_check(loaded.start_song("sadovaya"), "Can replay song")
	_check(loaded.sing(3, 1.0) == "wrong", "Wrong note is recorded")
	_check(loaded.finish_song(float(chart.duration)).best == 100, "Poor replay doesn't erase best score")

func _kunis_karaoke() -> void:
	var activity := Leisure.new({})
	var night: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/data/kunis_night_places.json"))
	var rhythms := {}
	var verses := {}
	var local_count := 0
	for venue: Dictionary in night.places:
		if venue.kind != "karaoke":
			continue
		local_count += 1
		var id := str(venue.id)
		var chart := activity.song_chart(id)
		_check(not chart.is_empty() and activity.songs_for(id)[0] == id, "Signature song is listed at " + id)
		if chart.is_empty():
			continue
		var rhythm := JSON.stringify(chart.beats)
		_check(not rhythms.has(rhythm) and not verses.has(chart.line), "Distinct notes and verse at " + id)
		rhythms[rhythm] = true
		verses[chart.line] = true
		var balance := activity.ledger.balance("hero")
		_check(not activity.start_song(id, "wrong_room") and activity.start_song(id, id), "Local booking at " + id)
		_check(activity.ledger.balance("hero") == balance - int(chart.fee), "Correct song price at " + id)
		var first: Dictionary = chart.beats.front()
		activity.sing(int(first.key), float(first.at))
		activity = Leisure.new(JSON.parse_string(JSON.stringify(activity.shared)))
		_check(not activity.start_song(id, id) and float(activity.state.song.progress) == float(first.at)
			and activity.ledger.balance("hero") == balance - int(chart.fee), "Resume holds the note and receipt at " + id)
		for beat: Dictionary in chart.beats.slice(1):
			_check(activity.sing(int(beat.key), float(beat.at)) == "perfect", "Real rhythm at " + id)
		var result := activity.finish_song(float(chart.duration))
		_check(result.id == id and result.accuracy == 100 and result.hit_count == chart.beats.size(),
			"Unique completion at " + id)
	_check(local_count == 12 and rhythms.size() == 12 and verses.size() == 12, "Twelve distinct night venues")
