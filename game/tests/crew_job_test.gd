extends SceneTree

const Campaign = preload("res://sim/campaign.gd")
const Population = preload("res://sim/population.gd")
const CrewJob = preload("res://sim/crew_job.gd")

var failures: int

func _initialize() -> void:
	_outcome("fair", 600, 600, CrewJob.FOUNDRY, "crew_split_confirmed")
	_outcome("keep", 1200, 0, CrewJob.FOUNDRY, "crew_kept_share")
	_outcome("sell", 1500, 0, CrewJob.COOPERATIVE, "crew_sold_ledger")
	_insufficient()
	if failures == 0:
		print("Crew job: fair share, withheld share, rival sale, late discovery, save and atomic payout passed.")
	quit(failures)

func _outcome(choice: String, hero: int, partner: int, site: String, learned: String) -> void:
	var job := _new_job({})
	var initial_hero := job.campaign.ledger.balance("hero")
	var initial_partner := job.campaign.ledger.balance("lekha")
	_check(job.stage == "new" and job.current().id == CrewJob.ID, "One stable job identity")
	_check(not job.choose(choice, site, 600), "Cannot charge or collect before accepting")
	_check(job.invite(600) and not job.invite(600), "Invitation can be accepted only once")
	_check(not job.arrive(CrewJob.FOLLOWUP, 608), "Physical foundry stop is required")
	job = _reload(job)
	_check(job.arrive(CrewJob.FOUNDRY, 610), "Foundry visit hands over the ledger")
	_check(job.current().paper_holder == "hero" and job.stage == "ready", "Physical ledger has unique custody")
	_check(job.campaign.ledger.balance("hero") == initial_hero, "No money before completion")
	_check(job.campaign.ledger.state.transfers.is_empty(), "Invitation and collection don't write transfers")
	var wrong_site := CrewJob.FOUNDRY if site == CrewJob.COOPERATIVE else CrewJob.COOPERATIVE
	_check(not job.choose(choice, wrong_site, 611), "Settlement requires the relevant workshop")
	job = _reload(job)
	_check(job.choose(choice, site, 612), "Selected outcome completes at the proper site")
	_check(job.campaign.ledger.balance("hero") - initial_hero == hero, "Hero receives the promised payout")
	_check(job.campaign.ledger.balance("lekha") - initial_partner == partner, "Partner's actual share matches choice")
	_check(job.campaign.ledger.state.transfers.back().minute == 612, "The transfer uses the same game minute")
	_check(job.current().paper_holder == site and job.stage == "settled", "Transferred ledger stays with the recipient")
	_check(not job.campaign.state.get("personal_distrust", {}).has("lekha"), "He hasn't learned of private payment yet")
	_check(not _knows(job, "lekha", "crew_paid"), "Population contains no leaked private payment memory")
	job = _reload(job)
	_check(not job.choose(choice, site, 613), "Reload cannot pay a settled job again")
	_check(job.confront(CrewJob.FOLLOWUP, 731).is_empty(), "Early meeting does not reveal the evidence")
	_check(job.confront(site, 732).is_empty(), "Reveal is limited to the designated encounter")
	var reveal := job.confront(CrewJob.FOLLOWUP, 732)
	_check(reveal.get("kind") == learned and _knows(job, "lekha", learned), "Only the late encounter gives Lekha the true outcome")
	_check(not reveal.reason.is_empty() if choice != "fair" else reveal.reason.is_empty(), "Betrayal reasons are distinct from fair payment")
	_check(job.campaign.state.get("personal_distrust", {}).has("lekha") == (choice != "fair"), "Trust changes only on discovery of betrayal")
	_check(_reload(job).confront(CrewJob.FOLLOWUP, 900).is_empty(), "The evidence is not learned again after reload")

func _insufficient() -> void:
	var job := _new_job({})
	job.invite(600)
	job.arrive(CrewJob.FOUNDRY, 610)
	job.campaign.ledger.state.wallets[CrewJob.FOUNDRY] = 1000
	_check(not job.choose("fair", CrewJob.FOUNDRY, 611), "A workshop with insufficient funds cannot pay half the agreement")
	_check(job.stage == "ready" and job.campaign.ledger.state.transfers.is_empty(), "Failed payout leaves mission and both balances intact")
	_check(job.choose("sell", CrewJob.COOPERATIVE, 620), "Alternate workshop still available after a failed payout")

func _knows(job: CrewJob, actor: String, kind: String) -> bool:
	for memory in job.campaign.state.region_memories.get(actor, []):
		if job.campaign.state.region_events[int(memory.event) - 1].kind == kind:
			return true
	return false

func _reload(job: CrewJob) -> CrewJob:
	return _new_job(JSON.parse_string(JSON.stringify(job.campaign.state)))

func _new_job(data: Dictionary) -> CrewJob:
	return CrewJob.new(Campaign.new(data), Population.new(data))

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
