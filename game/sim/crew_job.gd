extends RefCounted

const Campaign = preload("res://sim/campaign.gd")
const Population = preload("res://sim/population.gd")

const ID := "lekha_workshop_ledger"
const TITLE := "Лёха, ведомость мастерских"
const FOUNDRY := "brod_foundry"
const COOPERATIVE := "brod_cooperative"
const FOLLOWUP := "taxi_stand"
const PARTNER := "lekha"
const FOLLOWUP_DELAY := 120

const TERMS := {
	"fair": {
		"site": FOUNDRY, "hero": 600, "partner": 600, "kind": "crew_split_confirmed", "reason": "",
		"line": "В кассе ведомость сошлась. Шестьсот тебе, шестьсот осталось мне.",
	},
	"keep": {
		"site": FOUNDRY, "hero": 1200, "partner": 0, "kind": "crew_kept_share",
		"reason": "Лёха увидел расчётный лист и узнал, что герой получил его половину.",
		"line": "На такси мне ведомость показали. Ты обе доли забрал. Где мои шестьсот?",
	},
	"sell": {
		"site": COOPERATIVE, "hero": 1500, "partner": 0, "kind": "crew_sold_ledger",
		"reason": "На стоянке Лёха узнал по экземпляру ведомости, что герой передал её соседней артели.",
		"line": "На стоянке всплыла наша ведомость с печатью соседней артели. Ты её туда сам отнёс?",
	},
}

var campaign: Campaign
var population: Population
var state: Dictionary
var stage: String:
	get:
		return str(state.stage)


func _init(story: Campaign, people: Population) -> void:
	campaign = story
	population = people
	var jobs: Dictionary = campaign.state.get_or_add("crew_jobs", {})
	state = jobs.get_or_add(ID, {
		"id": ID, "stage": "new", "minute": -1, "paper_holder": FOUNDRY, "resolution": {},
		"followup": {}, "events": [],
	})
	campaign.ledger.state.wallets.get_or_add(FOUNDRY, 1200)
	campaign.ledger.state.wallets.get_or_add(COOPERATIVE, 1500)


func current() -> Dictionary:
	return state.duplicate(true)


func invite(minute: int) -> bool:
	if stage != "new" or not _valid_time(minute):
		return false
	state.stage = "invited"
	_record("crew_invitation", "food_court", minute, [PARTNER, "hero"])
	return true


func arrive(site: String, minute: int) -> bool:
	if stage != "invited" or site != FOUNDRY or not _valid_time(minute):
		return false
	state.stage = "ready"
	state.paper_holder = "hero"
	_record("crew_ledger_collected", site, minute, ["hero"])
	return true


func choose(outcome: String, site: String, minute: int) -> bool:
	if stage != "ready" or state.paper_holder != "hero" or not TERMS.has(outcome) or not _valid_time(minute):
		return false
	var terms: Dictionary = TERMS[outcome]
	if site != terms.site:
		return false
	var own: int = int(terms.hero)
	var partner: int = int(terms.partner)
	if campaign.ledger.balance(site) < own + partner:
		return false
	if minute > int(campaign.state.get("minute", 0)) and not campaign.advance(minute):
		return false
	campaign.ledger.transfer(site, "hero", own, ID + "/" + outcome)
	if partner > 0:
		campaign.ledger.transfer(site, PARTNER, partner, ID + "/partner_share")
	state.stage = "settled"
	state.paper_holder = site
	state.resolution = {
		"outcome": outcome, "site": site, "minute": minute, "credited": own, "partner": partner,
	}
	_record("crew_paid", site, minute, ["hero"], state.resolution)
	return true


func confront(site: String, minute: int) -> Dictionary:
	if stage != "settled" or not state.followup.is_empty() or site != FOLLOWUP or not _valid_time(minute):
		return {}
	if minute < int(state.resolution.minute) + FOLLOWUP_DELAY:
		return {}
	var terms: Dictionary = TERMS[state.resolution.outcome]
	var evidence := "расчётный лист" if state.resolution.site == FOUNDRY else "экземпляр ведомости с печатью артели"
	var reason: String = terms.reason
	var event := _record(str(terms.kind), site, minute, [PARTNER, "hero"], {
		"payment": state.resolution.credited, "partner": state.resolution.partner,
		"evidence": evidence, "reason": reason,
	})
	state.followup = {"event": event, "kind": terms.kind, "line": terms.line, "reason": reason, "minute": minute}
	if not reason.is_empty():
		var distrust: Dictionary = campaign.state.get_or_add("personal_distrust", {})
		distrust[PARTNER] = {"source": evidence, "reason": reason, "minute": minute}
	return state.followup.duplicate()


func _valid_time(minute: int) -> bool:
	return minute >= int(state.minute) and minute >= int(campaign.state.get("minute", 0))


func _record(kind: String, site: String, minute: int, observers: Array, details: Dictionary = {}) -> int:
	var facts := details.duplicate(true)
	facts.job = ID
	var event := population.observe(kind, site, minute, observers, facts)
	state.minute = minute
	state.events.append(event)
	return event
