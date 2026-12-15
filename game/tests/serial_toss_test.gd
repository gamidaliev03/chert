extends SceneTree

const Toss := preload("res://sim/serial_toss.gd")
const Ledger := preload("res://sim/ledger.gd")
var failures := 0


func _initialize() -> void:
	var ledger := Ledger.new({})
	var before := ledger.balance("hero")
	var game := Toss.new(ledger)
	game.start()
	game.pull()
	game.tick(.25)
	game.stop()
	check(not game.release() and game.book.rounds == 0, "Уход не даёт результат")
	for frame in [.01, .0166666667, .0333, .10, .28]:
		game.start()
		for index in 3:
			throw_at(game, index, frame)
			check(game.shots.back() == index, "Попал в буёк %d при шаге %.3f" % [index, frame])
		check(game.score == 8 and game.book.trio and game.book.best >= game.score, "Три разных цели и бонус")
		check(ledger.balance("hero") == before + Toss.STAKE, "Единственный денежный приз")
		check(game.book.paid and ledger.balance(Toss.CASHIER) == 0, "Приз выдан из кассы")
		ledger = Ledger.new(JSON.parse_string(JSON.stringify(ledger.state)))
		game = Toss.new(ledger)
	game.start()
	for i in 3:
		throw_at(game, 2, .08)
	check(game.book.best == 9 and int(game.book.rounds) == 6, "Новый рекорд после загрузки")
	check(game.prize == 0, "За повторный рекорд денег нет")
	game.start()
	for i in 3:
		check(game.pull() and not game.pull(), "Не удваивать заряд")
		game.yaw = Toss.LIMIT
		game.tick(.21)
		check(game.release() and not game.release(), "Нельзя выпустить два круга за один раз")
		while game.stage in ["flight", "splash", "hit"]:
			game.tick(.08)
	check(game.score == 0 and game.shots == [-1, -1, -1], "Три промаха заканчивают партию")
	if failures == 0:
		print("Круговая порука · 5 шагов времени, три разных буйка, рекорд, уход, одиночный приз, промахи")
	quit(failures)


# Solve for a moving buoy using the same public trajectory markers that are
# shown to the player, then hold for that duration and release normally.
static func aim(game: Toss, index: int) -> Dictionary:
	var best := INF
	var result := {}
	var original := game.force
	var yaw := game.yaw
	for j in range(2, 100):
		game.force = j * .01
		var flight := game.guide_time()
		var charge := game.force / .74
		var target := game.buoy(index, game.clock + charge + flight)
		var flat := target - Toss.GRIP - Vector3.RIGHT*game.wind*flight*flight*.5
		game.yaw = clampf(atan2(-flat.x, flat.z), -Toss.LIMIT, Toss.LIMIT)
		var at := game.guide_point(1.)
		var distance := Vector2(at.x - target.x, at.z - target.z).length()
		if distance < best:
			best = distance
			result = {"yaw": game.yaw, "charge": charge}
	game.force = original
	game.yaw = yaw
	return result


func throw_at(game: Toss, index: int, step: float) -> void:
	var solution := aim(game, index)
	game.yaw = solution.yaw
	check(game.pull(), "Начать замах")
	var left := float(solution.charge)
	while left > 0.:
		game.tick(minf(step, left))
		left -= step
	check(game.release(), "Бросок")
	while game.stage in ["flight", "splash", "hit"]:
		game.tick(step)


func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error(label)

