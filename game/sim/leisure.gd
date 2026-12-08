extends RefCounted

const Ledger = preload("res://sim/ledger.gd")
const KaraokeBook := preload("res://sim/karaoke_book.gd")

const BETS := [50, 100, 250, 500]
const SUITS := ["♣", "♦", "♥", "♠"]
const POKER_HANDS := ["Старшая карта", "Пара", "Две пары", "Тройка", "Стрит",
	"Флеш", "Фулл-хаус", "Каре", "Стрит-флеш"]
const SYMBOLS := [
	{"id": "tea", "name": "Чай", "weight": 40, "multiplier": 6},
	{"id": "fish", "name": "Рыба", "weight": 30, "multiplier": 12},
	{"id": "bell", "name": "Колокол", "weight": 20, "multiplier": 18},
	{"id": "star", "name": "Звезда", "weight": 10, "multiplier": 60},
]

const WATERS := {
	"bank": {"title": "У берега", "species": "Плотва", "value": 180, "window": 7.0},
	"mid": {"title": "На середине", "species": "Окунь", "value": 330, "window": 5.0},
	"deep": {"title": "У дна", "species": "Лещ", "value": 550, "window": 3.5},
}

const SONGS := {
	"sadovaya": {
		"title": "На Садовой", "bpm": 100, "line": "На Садовой мокрый свет. / До последнего билет.",
		"keys": [0, 1, 2, 1, 0, 3, 2, 0, 1, 2, 3, 0],
		"notes": [60, 64, 67, 64, 60, 69, 67, 60, 64, 67, 69, 60],
	},
	"pier": {
		"title": "У старого причала", "bpm": 115, "line": "Ветер гонит по воде / облака к моей звезде.",
		"keys": [3, 2, 0, 1, 3, 3, 2, 0, 3, 1, 2, 0],
		"notes": [69, 67, 60, 64, 69, 69, 67, 60, 69, 64, 67, 60],
	},
}

var ledger: Ledger
var shared: Dictionary
var state: Dictionary

func _init(data: Dictionary) -> void:
	shared = data
	ledger = Ledger.new(data)
	state = data.get_or_add("leisure", {
		"chips": 0, "spin_serial": 0, "pending_spin": {}, "last_spin": {},
		"cast_serial": 0, "cast": {}, "fish": {}, "song": {}, "scores": {},
	})
	ledger.state.wallets.get_or_add("casino", 250000)
	ledger.state.wallets.get_or_add("fish_market", 30000)
	state.get_or_add("poker_serial", 0)
	state.get_or_add("poker", {})
	state.get_or_add("last_poker", {})
	state.get_or_add("seen_bluffs", 0)
	state.get_or_add("song_serial", 0)

func casino_terms() -> Dictionary:
	var chance := 0.0
	for symbol in SYMBOLS:
		chance += pow(float(symbol.weight) / 100.0, 3)
	return {
		"chips": int(state.chips), "bets": BETS.duplicate(), "winning_chance": chance,
		"symbols": SYMBOLS.duplicate(true), "last": state.last_spin.duplicate(true),
	}

func buy_chips(amount: int) -> bool:
	if spin_pending() or not state.poker.is_empty() or not ledger.transfer("hero", "casino", amount, "casino_chips"):
		return false
	state.chips += amount
	return true

func cash_out(amount: int) -> bool:
	if spin_pending() or not state.poker.is_empty() or amount <= 0 or int(state.chips) < amount:
		return false
	if not ledger.transfer("casino", "hero", amount, "chips_redeemed"):
		return false
	state.chips -= amount
	return true

func start_spin(bet: int) -> bool:
	if bet not in BETS or spin_pending() or not state.poker.is_empty() or bet > int(state.chips):
		return false
	var max_payout := bet * int(SYMBOLS.back().multiplier)
	if ledger.balance("casino") - int(state.chips) + bet < max_payout:
		return false
	state.chips -= bet
	state.spin_serial += 1
	var rng := _rng(int(state.spin_serial), 413)
	var reels: Array[String] = []
	for index in range(3):
		reels.append(_symbol(rng))
	var payout := 0
	if reels[0] == reels[1] and reels[1] == reels[2]:
		for symbol in SYMBOLS:
			if symbol.id == reels[0]:
				payout = bet * int(symbol.multiplier)
				break
	state.pending_spin = {"id": int(state.spin_serial), "bet": bet, "reels": reels, "payout": payout}
	return true

func show_spin() -> Dictionary:
	if state.pending_spin.is_empty():
		return {}
	var result: Dictionary = state.pending_spin
	state.chips += int(result.payout)
	state.last_spin = result
	state.pending_spin = {}
	return result.duplicate(true)

func spin_pending() -> bool:
	return not state.pending_spin.is_empty()

func poker_table() -> Dictionary:
	var round: Dictionary = state.poker
	return {
		"bet": int(round.get("bet", 0)), "chips": int(state.chips), "bets": BETS.duplicate(),
		"hand": _card_names(round.get("hand", [])), "board": _card_names(round.get("board", [])),
		"sanya_agreed": round.get("sanya_agreed", false), "last": state.last_poker.duplicate(true),
		"rules": "У каждого две закрытые карты. На столе три общие. Выигрывает лучшая комбинация из пяти карт. Блеф удваивает твою ставку, если Тимур остаётся. Можно сбросить карты.",
	}

func start_poker(bet: int) -> bool:
	if bet not in BETS or not state.poker.is_empty() or spin_pending() or int(state.chips) < bet:
		return false
	if ledger.balance("casino") - int(state.chips) < bet * 4:
		return false
	state.chips -= bet
	state.poker_serial += 1
	var deck: Array[int] = []
	for card in range(52):
		deck.append(card)
	var rng := _rng(int(state.poker_serial), 743)
	var dealt: Array[int] = []
	for index in range(7):
		var position := rng.randi_range(0, deck.size() - 1)
		dealt.append(deck[position])
		deck.remove_at(position)
	state.poker = {
		"id": state.poker_serial, "bet": bet, "hand": dealt.slice(0, 2),
		"rival": dealt.slice(2, 4), "board": dealt.slice(4), "sanya_agreed": false,
	}
	return true

func offer_sanya_share() -> bool:
	var round: Dictionary = state.poker
	if round.is_empty() or round.sanya_agreed or ledger.balance("sanya") < int(round.bet):
		return false
	if shared.get("personal_distrust", {}).has("sanya"):
		return false
	round.sanya_agreed = true
	return true

func poker_play(action: String) -> Dictionary:
	var round: Dictionary = state.poker
	if round.is_empty() or action not in ["show", "fold", "bluff", "setup"]:
		return {}
	var bet := int(round.bet)
	var pot := 2 * bet
	var player_hand := _poker_score(round.hand + round.board)
	var rival_hand := _poker_score(round.rival + round.board)
	var outcome := "folded"
	var payout := 0
	var setup := action == "setup"
	var rival_folded := false
	if action == "bluff":
		if int(state.chips) < bet:
			return {}
		state.chips -= bet
		var rng := _rng(int(round.id), 631)
		var courage := mini(75, int(rival_hand.category) * 22 + int(state.seen_bluffs) * 8)
		rival_folded = rng.randi_range(1, 100) > courage + 12
		pot += bet if rival_folded else 2 * bet
		if not rival_folded:
			state.seen_bluffs += 1
	if setup:
		if not round.sanya_agreed or not ledger.transfer("sanya", "casino", bet, "poker_partner_stake"):
			return {}
		pot += bet
		var distrust: Dictionary = shared.get_or_add("personal_distrust", {})
		distrust.sanya = {"source": "sanya", "minute": int(shared.get("minute", 0)),
			"reason": "Пустил мою ставку под чужую игру и убрал меня из расчёта."}
	if action != "fold":
		if rival_folded or int(player_hand.score) > int(rival_hand.score):
			outcome = "rival_folded" if rival_folded else "won"
			payout = pot
		elif int(player_hand.score) == int(rival_hand.score):
			outcome = "split"
			payout = floori(float(pot) / 2.0)
		else:
			outcome = "lost"
	state.chips += payout
	state.last_poker = {
		"action": action, "outcome": outcome, "payout": payout, "pot": pot,
		"hand": POKER_HANDS[int(player_hand.category)],
		"rival_hand": POKER_HANDS[int(rival_hand.category)] if not rival_folded and action != "fold" else "",
		"rival": _card_names(round.rival) if not rival_folded and action != "fold" else [],
		"sanya_remembers": setup,
	}
	state.poker = {}
	return state.last_poker.duplicate()

func _card_names(cards: Array) -> Array[String]:
	var names: Array[String] = []
	for card in cards:
		var rank := floori(float(card) / 4.0) + 2
		var name := str({11: "В", 12: "Д", 13: "К", 14: "Т"}.get(rank, rank))
		names.append(name + SUITS[int(card) % 4])
	return names

func _poker_score(cards: Array) -> Dictionary:
	var ranks: Dictionary = {}
	var sorted: Array[int] = []
	var first_suit: int = int(cards[0]) % 4
	var flush: bool = true
	for card in cards:
		var rank := floori(float(card) / 4.0) + 2
		sorted.append(rank)
		ranks[rank] = int(ranks.get(rank, 0)) + 1
		flush = flush and int(card) % 4 == first_suit
	sorted.sort()
	sorted.reverse()
	var straight := 0
	if ranks.size() == 5:
		if sorted[0] - sorted.back() == 4:
			straight = sorted[0]
		elif sorted == [14, 5, 4, 3, 2]:
			straight = 5
	var pair: Array[int] = []
	var kicker: Array[int] = []
	var four := 0
	var triple := 0
	for rank in sorted:
		match int(ranks[rank]):
			4:
				four = rank
			3:
				triple = rank
			2:
				if not pair.has(rank):
					pair.append(rank)
			1:
				kicker.append(rank)
	if straight > 0 and flush:
		return _encode_hand(8, [straight])
	if four > 0:
		return _encode_hand(7, [four] + kicker)
	if triple > 0 and pair.size() == 1:
		return _encode_hand(6, [triple] + pair)
	if flush:
		return _encode_hand(5, sorted)
	if straight > 0:
		return _encode_hand(4, [straight])
	if triple > 0:
		return _encode_hand(3, [triple] + kicker)
	if not pair.is_empty():
		return _encode_hand(pair.size(), pair + kicker)
	return _encode_hand(0, sorted)

func _encode_hand(category: int, ranked: Array) -> Dictionary:
	var score := category
	for index in range(5):
		score *= 15
		if index < ranked.size():
			score += int(ranked[index])
	return {"category": category, "score": score}

func cast(depth: String, absolute_minute: float) -> bool:
	if not WATERS.has(depth) or not state.cast.is_empty():
		return false
	state.cast_serial += 1
	var rng := _rng(int(state.cast_serial), 239)
	var bite_at := absolute_minute + rng.randf_range(4.0, 12.0)
	state.cast = {"id": int(state.cast_serial), "depth": depth, "bite": bite_at,
		"until": bite_at + float(WATERS[depth].window)}
	return true

func fishing_cue(absolute_minute: float) -> String:
	if state.cast.is_empty():
		return "idle"
	if absolute_minute < float(state.cast.bite):
		return "waiting"
	if absolute_minute <= float(state.cast.until):
		return "bite"
	return "missed"

func hook(absolute_minute: float) -> Dictionary:
	var cue := fishing_cue(absolute_minute)
	if cue == "idle":
		return {}
	var cast_info: Dictionary = state.cast
	state.cast = {}
	if cue != "bite":
		return {"caught": false, "reason": "early" if cue == "waiting" else "late"}
	var water: Dictionary = WATERS[cast_info.depth]
	var id := "fish-%d" % int(cast_info.id)
	state.fish[id] = {"id": id, "species": water.species, "value": int(water.value),
		"caught_at": absolute_minute, "owner": "hero", "used": false}
	var result: Dictionary = state.fish[id].duplicate()
	result.caught = true
	return result

func drop_line() -> void:
	state.cast = {}

func fish_inventory(absolute_minute: float) -> Array[Dictionary]:
	var available: Array[Dictionary] = []
	for fish in state.fish.values():
		if fish.owner == "hero" and not fish.used:
			var item: Dictionary = fish.duplicate(true)
			item.fresh = absolute_minute < float(fish.caught_at) + 1440.0
			available.append(item)
	return available

func sell_fish(id: String, absolute_minute: float) -> int:
	var fish: Dictionary = state.fish.get(id, {})
	if fish.is_empty() or fish.owner != "hero" or fish.used:
		return 0
	var value: int = int(fish.value) if absolute_minute < float(fish.caught_at) + 1440.0 else 0
	if not ledger.transfer("fish_market", "hero", value, "fish_%s" % id):
		return 0
	fish.owner = "fish_market"
	fish.used = true
	return value

func take_fish_for_meal(id: String) -> bool:
	var fish: Dictionary = state.fish.get(id, {})
	if fish.is_empty() or fish.owner != "hero" or fish.used:
		return false
	fish.used = true
	fish.owner = ""
	return true

func song_chart(id: String) -> Dictionary:
	var metadata: Dictionary = KaraokeBook.SONGS.get(id, SONGS.get(id, {}))
	if metadata.is_empty():
		return {}
	var beats: Array[Dictionary] = []
	var interval := 60.0 / float(metadata.bpm)
	var steps: Array = metadata.get("steps", [])
	var end := 1.0
	for i in range(metadata.keys.size()):
		var key := int(metadata.keys[i])
		var beat := int(steps[i]) if not steps.is_empty() else i
		end = 1.0 + beat * interval
		var pitch := int(metadata.pitches[key]) if metadata.has("pitches") else int(metadata.notes[i])
		beats.append({
			"index": i, "at": end, "key": key, "note": pitch,
		})
	return {"id": id, "title": metadata.title, "line": metadata.line, "beats": beats,
		"fee": int(metadata.get("fee", 0)), "bpm": int(metadata.bpm), "duration": end + interval}

func songs_for(venue: String) -> Array[String]:
	var songs: Array[String] = []
	if KaraokeBook.SONGS.has(venue):
		songs.append(venue)
	songs.append_array(["sadovaya", "pier"])
	return songs

func start_song(id: String, venue := "") -> bool:
	var chart := song_chart(id)
	if chart.is_empty() or not state.song.is_empty():
		return false
	if KaraokeBook.SONGS.has(id) and venue != id:
		return false
	var serial := int(state.song_serial) + 1
	var fee := int(chart.fee)
	if fee > 0 and not ledger.transfer("hero", venue, fee, "karaoke_song_%d" % serial):
		return false
	state.song_serial = serial
	state.song = {"id": id, "venue": venue, "receipt": serial, "fee": fee,
		"hits": {}, "progress": 0.0, "errors": 0}
	return true

func song_progress(elapsed: float) -> Dictionary:
	if state.song.is_empty():
		return {}
	elapsed = maxf(elapsed, float(state.song.progress))
	state.song.progress = elapsed
	var chart := song_chart(str(state.song.id))
	for beat in chart.beats:
		var index := str(beat.index)
		if not state.song.hits.has(index) and elapsed - float(beat.at) > 0.18:
			state.song.hits[index] = 0
	chart.hits = state.song.hits.duplicate()
	chart.elapsed = elapsed
	return chart

func sing(key: int, elapsed: float) -> String:
	var chart := song_progress(elapsed)
	if chart.is_empty():
		return "idle"
	for beat in chart.beats:
		var index := str(beat.index)
		var distance := absf(float(chart.elapsed) - float(beat.at))
		if state.song.hits.has(index) or distance > 0.18:
			continue
		if int(beat.key) != key:
			state.song.hits[index] = 0
			return "wrong"
		state.song.hits[index] = 2 if distance <= 0.085 else 1
		return "perfect" if state.song.hits[index] == 2 else "good"
	state.song.errors += 1
	return "early"

func finish_song(elapsed: float) -> Dictionary:
	var chart := song_progress(elapsed)
	if chart.is_empty() or float(chart.elapsed) < float(chart.duration):
		return {}
	var hits: Dictionary = state.song.hits
	var points := 0
	var hit_count := 0
	for score in hits.values():
		points += int(score)
		if int(score) > 0:
			hit_count += 1
	points = maxi(0, points - int(state.song.errors))
	var max_points: int = chart.beats.size() * 2
	var percent := roundi(float(points) * 100.0 / float(max_points))
	var id: String = chart.id
	var previous: int = int(state.scores.get(id, 0))
	state.scores[id] = maxi(percent, previous)
	state.song = {}
	return {"id": id, "title": chart.title, "accuracy": percent, "best": int(state.scores[id]),
		"hit_count": hit_count, "total": chart.beats.size()}

func leave_stage() -> void:
	state.song = {}

func _symbol(rng: RandomNumberGenerator) -> String:
	var result := rng.randi_range(1, 100)
	for symbol in SYMBOLS:
		result -= int(symbol.weight)
		if result <= 0:
			return str(symbol.id)
	return ""

func _rng(serial: int, salt: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(shared.get("population_seed", 2451)) + serial * 104729 + salt
	return rng
