extends SceneTree

const Campaign = preload("res://sim/campaign.gd")
const Population = preload("res://sim/population.gd")
const Week = preload("res://sim/first_week.gd")
const Actions = preload("res://core/first_week_actions.gd")

class Director:
	extends RefCounted
	var week: Week
	var activity := ""

	func start_taxi_shift() -> void:
		activity = "taxi"

	func start_company_favor() -> void:
		activity = "favor"

class Game:
	extends RefCounted
	var rows: Array = []
	var saves: int
	var closed: bool

	func _open(_id: String, _kicker: String, _title: String, _body: String, choices: Array) -> void:
		rows = choices
		closed = false

	func _close() -> void:
		closed = true

	func _save() -> void:
		saves += 1

var failed: bool

func _initialize() -> void:
	var story := Campaign.new({})
	var director := Director.new()
	director.week = Week.new(story, Population.new(story.state))
	var game := Game.new()
	var actions := Actions.new(director, game)
	_check(not actions.panel("taxi_stand"), "No first-week job service before intro")
	story.apply("leave_job", "kick")
	story.ledger.issue("lida", "hero", "neighbor", 500, Campaign.FIRST_MORNING)
	story.record_distrust("lida", "Вышел со счётом", "lida")
	story.advance(Campaign.FIRST_DEADLINE)
	_check(actions.panel("taxi_stand"), "Taxi stand opens after intro")
	var before := story.ledger.balance("hero")
	_check(_choose(game, "Взять короткий рейс"), "Taxi choice delegates to physical mission")
	_check(director.activity == "taxi" and game.closed, "Menu closes and mission starts")
	_check(story.ledger.balance("hero") == before, "Choosing a route does not pay before completion")
	_check(actions.taxi_finished("trip-1"), "Finishing physical trip pays")
	_check(story.ledger.balance("hero") == before + 700 and game.saves == 1, "Completed route pays and saves")
	_check(actions.panel("fairground") and _choose(game, "Поднять"), "Magnet route uses a unique pickup and menu refresh")
	_check(director.week.items().magnet.holder == "hero" and game.saves == 2, "Unique pickup saves")
	_check(not actions.panel("missing_place"), "Unknown 3D marker ignored")
	if not failed:
		print("First-week runtime panels: physical launch, payout, pickup and saving passed.")
	quit(int(failed))

func _choose(game: Game, prefix: String) -> bool:
	for row in game.rows:
		if str(row[0]).begins_with(prefix):
			row[1].call()
			return true
	return false

func _check(condition: bool, description: String) -> void:
	if not condition:
		failed = true
		push_error(description)
