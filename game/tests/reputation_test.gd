extends SceneTree

const Reputation = preload("res://sim/reputation.gd")
const Dinner = preload("res://sim/dinner.gd")
const Campaign = preload("res://sim/campaign.gd")
const Mayor = preload("res://sim/mayor.gd")

var failures: int

func _initialize() -> void:
	_dinner(true, false)
	_dinner(false, false)
	_dinner(true, true)
	_different_acts()
	_finish(false)
	_finish(true)
	if failures == 0:
		print("Reputation: 6 scenarios passed (direct, unseen, paid, evidence chains, clean title, detention before title).")
	quit(failures)

func _check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)

func _dinner(seen: bool, paid: bool) -> void:
	var dinner := Dinner.new()
	dinner.apply("visit")
	dinner.apply("seat")
	dinner.apply("order", "cutlet")
	dinner.apply("serve")
	if paid:
		dinner.apply("pay")
	dinner.apply("leave", "" if seen else "unseen")
	var rep := Reputation.new(dinner.state)
	var ought_refuse := seen and not paid
	_check(rep.site_status("brod", "do_poluchki") == "neutral", "A staff decision is hidden until discovered")
	_check(not dinner.apply("ask_credit"), "Credit request requires approaching the provider")
	dinner.apply("next_day")
	dinner.state = JSON.parse_string(JSON.stringify(dinner.state))
	rep = Reputation.new(dinner.state)
	dinner.apply("visit")
	_check(dinner.apply("ask_credit"), "Ask Lida physically on return")
	_check(dinner.state.credit_result.allowed != ought_refuse, "Lida only refuses a witnessed walkout")
	_check(rep.site_status("brod", "do_poluchki") == ("red" if ought_refuse else "neutral"), "Refusal reveals the exact venue")
	_check(rep.count() == 0, "One walked-out bill is insufficient to mark the settlement")
	_check(rep.site_status("brod", "market") == "neutral", "Different businesses keep separate standings")

func _different_acts() -> void:
	var data: Dictionary = {}
	var rep := Reputation.new(data)
	var went := "evening-bill"
	rep.record("brod", "do_poluchki", "lida", "walkout", went)
	rep.record("brod", "garage", "petrovich", "walkout", "open-garage-tab")
	_check(rep.inform_circle("brod", "commerce", "lida", went), "First circle received the event directly")
	_check(not rep.inform_circle("brod", "neighbors", "lida", went), "One person cannot stand for two circles")
	_check(not rep.inform_circle("brod", "gathering", "friend", went), "Uninformed resident can't stand for a circle")
	_check(rep.record("brod", "yard", "friend", "walkout", went, "rumor", "lida", "call"), "A named resident picks up a sourced rumor")
	_check(rep.inform_circle("brod", "neighbors", "friend", went), "Neighbor circle contains the new resident")
	_check(rep.record("brod", "taxi_stand", "driver", "walkout", went, "rumor", "friend", "conversation"), "A second named resident can repeat what was actually said")
	_check(rep.inform_circle("brod", "gathering", "driver", went), "Gathering circle received the same incident")
	rep.decide("brod", "do_poluchki", "lida")
	_check(rep.reveal("brod", "do_poluchki", "lida", "warning"), "Warning discloses decision")
	_check(rep.site_status("brod", "do_poluchki") == "red", "A previously hidden red mark is now visible")
	_check(rep.count() == 0, "Warning is not a refusal and two walkouts remain one category")
	rep.request_credit("brod", "do_poluchki", "lida")
	_check(rep.count() == 0, "Actual refusal is still insufficient with repeated walkouts")
	rep.record("brod", "yard", "friend", "broken_promise", "late-delivery")
	_check(rep.count() == 1, "A different act with real refusal and all circles closes the town")
	_check(rep.denied_greeting("brod", "driver"), "The person who heard the story may withhold a greeting")
	_check(not rep.denied_greeting("brod", "stranger"), "Unknown residents do not magically recognize the hero")
	_check(rep.request_credit("brod", "market", "stranger").allowed, "Provider who cannot recognize the hero may extend credit")
	_check(not rep.request_credit("brod", "market", "known_clerk", true).allowed, "Recognized hero is subject to the settlement rule")
	var loaded := Reputation.new(JSON.parse_string(JSON.stringify(data)))
	_check(loaded.count() == 1 and loaded.map()[0].circles.neighbors.channel == "call", "Sources and disclosure survive JSON")

func _finish(detained: bool) -> void:
	var campaign := Campaign.new({"incidents":{"ever_detained":detained}})
	campaign.apply("leave_job")
	campaign.record_distrust("lida", "Не вернул ключ", "lida")
	var loan := campaign.ledger.issue("lida", "hero", "neighbor", 500, Campaign.FIRST_MORNING)
	campaign.ledger.repay(loan, "hero", 500, Campaign.FIRST_MORNING)
	campaign.apply("treat_guests", "do_poluchki")
	campaign.advance(Campaign.FIRST_DEADLINE)
	var rep := campaign.reputation
	for place in rep.map():
		var service: Dictionary = place.sites[0]
		var event: String = "%s-service" % place.id
		rep.record(place.id, service.id, "clerk", "unpaid_tab", event)
		rep.inform_circle(place.id, "commerce", "clerk", event)
		rep.record(place.id, "yard", "neighbor", "unpaid_tab", event, "rumor", "clerk", "call")
		rep.inform_circle(place.id, "neighbors", "neighbor", event)
		rep.record(place.id, "taxi_stand", "driver", "broken_promise", "%s-promise" % place.id)
		rep.record(place.id, "taxi_stand", "driver", "unpaid_tab", event, "rumor", "neighbor", "conversation")
		rep.inform_circle(place.id, "gathering", "driver", event)
		if place.id == "kosa":
			_check(rep.count() == 19 and not rep.won(), "The twentieth town still requires a real refusal")
			campaign.ledger.transfer("jobs", "hero", 100000, "test_funds")
			_check(not campaign.apply("reputation_check"), "Money and 19 settlements do not unlock the title")
			campaign.ledger.transfer("hero", "dock", 100000, "test_spend")
		rep.request_credit(place.id, service.id, "clerk")
		if place.id == "bereg":
			var mayor := Mayor.new(campaign.state)
			mayor.advance(Mayor.ACTIVE_SECONDS)
			for brewery in Mayor.BREWERIES:
				mayor.visit_brewery(brewery)
			mayor.accept_deal()
			for brewery in Mayor.BREWERIES:
				mayor.verify_brewery(brewery)
			_check(mayor.resolve("betray"), "Kunis also requires the final choice with the mayor")
	_check(rep.count() == 20 and rep.won(), "Twenty closures wins with the empty wallet")
	_check(rep.win_scene().settlement == "kosa", "End scene carries the final real refusal site")
	_check(campaign.apply("reputation_check") and campaign.ending_title() == "ЧЁРТ", "One reputation condition awards the main win")
	var expected := "" if detained else "И не попался"
	_check(campaign.ending_subtitle() == expected, "Actual detention before the last refusal changes the same title")
	campaign.state.incidents.ever_detained = true
	_check(campaign.ending_subtitle() == expected, "Later detention cannot rewrite the original award")
	var loaded := Reputation.new(JSON.parse_string(JSON.stringify(rep.state)))
	_check(loaded.won() and loaded.count() == 20, "Winner survives browser serialization")
	_check(campaign.apply("resume_free_play"), "After titles game resumes")
	_check(campaign.finish_shift("taxi", "taxi-after-titles"), "Normal actions work after the win")
	_check(not campaign.apply("reputation_check"), "Titles are never triggered twice")
