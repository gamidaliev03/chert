extends "res://tests/serial_walk.gd"

# Opt-in long regression. Use --fixed-fps 60 and an unlimited tick count.
# No player saves, scene jumps, injected money or forced town completions.
# godot --headless --fixed-fps 60 --path game --script res://tests/serial_tour_walk.gd


func _run_episode() -> void:
	await super._run_episode()
	if failures:
		return
	game._close()
	await process_frame
	await physics_frame
	var towns: Array = serial.tour.NEWS.keys()
	towns.erase("bereg")
	towns.append("bereg")
	for id: String in towns:
		serial.select_town(id)
		for verb in ["take", "trick", "keep", "credit"]:
			if not await _step(verb):
				return
		if game.panel != "serial_refusal":
			_check(false, "Нет отказа " + id + " · " + game.panel)
			return
		if id == "bereg":
			_press(0)
			if not await _assembly() or not await _step("credit"):
				return
		else:
			game._close()
		if not story.campaign.reputation.data.qualified.has(id):
			_check(false, "Отказ не засчитан в " + id)
			return
		print("✓ %d/20 · %s" % [story.campaign.reputation.count(), id])
	_check(game.panel == "reputation_final" and story.campaign.reputation.won(), "Герой удостоен титула")
	_check(serial.epilogue().id == "surprise", "Финал на катере сохранился")
	_check(story.hygiene.body.hp > 0, "На маршруте хватило воды и еды")
	print("От двора до 20/20 · %d кадров, %d рейсов" % [frames, rides])


func _assembly() -> bool:
	for round_id in 2:
		for gate in 5:
			if not await _step("public"):
				return false
			if game.panel != "brewery":
				_check(false, "Не нашли проходную %d · %s" % [gate + 1, game.context])
				return false
			game._close()
		if not await _step("public"):
			return false
		if game.panel != "mayor":
			_check(false, "Не нашли мэра · " + game.context)
			return false
		_press(round_id)
		game._close()
	_check(world.mayor.state.betrayed, "Подписи собраны, кабинет занят")
	return failures == 0
