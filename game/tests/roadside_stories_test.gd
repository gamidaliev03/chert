extends SceneTree

const Stories := preload("res://sim/roadside_stories.gd")
const Population := preload("res://sim/population.gd")
const Campaign := preload("res://sim/campaign.gd")


class Fixtures:
	extends RefCounted
	var campaign
	var population

	func _init(shared: Dictionary) -> void:
		campaign = Campaign.new(shared)
		population = Population.new(shared)


var failures := 0


func _initialize() -> void:
	var shared: Dictionary = {}
	var host := Fixtures.new(shared)
	var journal := Stories.new(host)
	var ledger = host.campaign.ledger
	var initial: int = ledger.balance("hero")
	check(journal.activate(320).is_empty(), "Roadside begins after dawn")
	var post := journal.activate(480)
	check(
		post.kind == "gauge" and post.place == "lipki" and post.people == ["galya"],
		"Forest resident on Friday"
	)
	check(journal.meet(480) and journal.promise(481), "Accepted promise")
	check(
		ledger.balance(post.escrow) == 240 and ledger.balance("hero") == initial,
		"Reserve belongs to the task until handover"
	)
	check(
		not journal.promise(482) and not journal.settle(482),
		"No duplicate promises or payment before reading"
	)
	check(journal.collect(487), "Read the physical gauge")
	shared = JSON.parse_string(JSON.stringify(shared))
	host = Fixtures.new(shared)
	journal = Stories.new(host)
	ledger = host.campaign.ledger
	check(journal.settle(496) and not journal.settle(496), "Only one payout after save and load")
	check(
		ledger.balance("hero") == initial + 240 and ledger.balance(post.escrow) == 0,
		"Transfer reaches player and empties reserve"
	)
	var pair := journal.activate(1440 + 500)
	check(
		pair.kind == "lunch" and pair.people.size() == 2 and pair.people[0] != pair.people[1],
		"Two distinct local adults"
	)
	var first: String = pair.people[0]
	check(journal.meet(1940) and journal.promise(1940), "Two locals accept a roadside promise")
	var donor_balance: int = ledger.balance(first)
	journal.tick(pair.deadline)
	check(
		pair.stage == "broken" and journal.state.tracking == false,
		"Marker closes on an expired promise"
	)
	check(
		ledger.balance(first) == donor_balance + 180 and ledger.balance(pair.escrow) == 0,
		"Unclaimed 180 rubles return to the locals"
	)
	check(
		(
			shared.street_contacts[first].roadside_word == "broken"
			and host.campaign.progress.distrust.has(first)
		),
		"Named local keeps the memory"
	)
	journal.activate(1440 * 3 + 500)
	journal.meet(1440 * 3 + 500)
	check(
		journal.pay(1440 * 3 + 500) and not journal.pay(1440 * 3 + 501),
		"Bus fare is optional and paid once"
	)
	check(ledger.balance("hero") == initial + 140, "Fare charged exactly once")
	journal.activate(1440 * 4 + 500)
	journal.meet(1440 * 4 + 500)
	journal.decline(1440 * 4 + 500)
	check(
		journal.state.current.stage == "declined" and not journal.promise(1440 * 4 + 501),
		"Peaceful decline closes the invitation"
	)
	print("ROADSIDE_STORIES ", failures)
	quit(failures)


func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ", label)
	if not ok:
		failures += 1
