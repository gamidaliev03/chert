extends SceneTree

const Incidents = preload("res://sim/incidents.gd")

var failures := 0


func _initialize() -> void:
	_seed_and_memory()
	_calls_statements_and_search()
	_two_victims()
	_legacy_key()
	_bail_and_return()
	_refusal()
	_pawned()
	_missing_inventory()
	_casualty_states()
	_fatal_evidence_and_evasion()
	_verdict_and_real_sentence()
	if failures == 0:
		print("Incidents: 11 scenarios passed, including casualty, fatal evidence, evasion, saved verdict and real sentence.")
	quit(failures)


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)


func _reload(system: Incidents) -> Incidents:
	var restored: Dictionary = JSON.parse_string(JSON.stringify(system.state))
	return Incidents.new(restored)


func _seed_and_memory() -> void:
	var first := Incidents.new({"population_seed": 78351})
	var reordered := Incidents.new({"population_seed": 78351})
	var reported := 0
	for number in range(400):
		var encounter := "old-street-%d" % number
		var result := first.finish_fight("vasya", encounter, [], {}, 1271)
		if result.will_report:
			reported += 1
	for number in range(399, -1, -1):
		var encounter := "old-street-%d" % number
		var repeated := reordered.finish_fight("vasya", encounter, [], {}, 1280)
		var original_key := Incidents.incident_id(encounter, "vasya")
		_check(repeated.roll == first.data.events[original_key].roll, "Fights are stable across creation order")
	_check(reported >= 56 and reported <= 105, "Fixed test seed has a roughly one-fifth reporting share")

	var recorded := first.finish_fight("gennady", "green-door",
		["petya", {"id": "lida", "appearance": "Бордовая куртка", "identity": "hero"}],
		{"site": "club", "appearance": "Тёмная кепка"}, 1301)
	var same_event := first.finish_fight("gennady", "green-door", ["outsider"],
		{"site": "station", "identity": "hero"}, 1500)
	_check(same_event == recorded, "Repeat click cannot modify the completed fight")
	recorded.will_report = not recorded.will_report
	var loaded := _reload(first)
	_check(loaded.data.events[recorded.id].will_report != recorded.will_report, "Returned event is a copy and cannot reroll")
	_check(loaded.memory("green-door", "gennady").description.appearance == "Тёмная кепка", "Victim's seen appearance survives roundtrip")
	_check(loaded.memory("green-door", "petya").description == {"site": "club"}, "Unnamed observer only knows the place")
	_check(loaded.memory("green-door", "lida").description.identity == "hero", "Person who recognized the hero keeps their own fact")
	_check(loaded.memory("green-door", "outsider").is_empty(), "New witness is never inferred on reload")
	var high_seed := Incidents.new({"population_seed": 7823985318059423779})
	var high_seed_loaded := _reload(high_seed)
	_check(high_seed.data.seed == high_seed_loaded.data.seed, "JSON roundtrip keeps the full-width incident seed")
	var before := high_seed.finish_fight("guest", "new_after_load", [], {}, 1540)
	var after := high_seed_loaded.finish_fight("guest", "new_after_load", [], {}, 1540)
	_check(before.roll == after.roll, "Future rolls also match after reloading a 64-bit seed")


func _calls_statements_and_search() -> void:
	var system := Incidents.new({"population_seed": 11})
	var accepted := ""
	var declined := ""
	for number in range(80):
		var encounter := "alley-%d" % number
		var event := system.finish_fight("guest", encounter, ["neighbor", {"id": "lida", "identity": "hero"}],
			{"site": "yard", "appearance": "Бордовая куртка"}, 850)
		if event.will_report and accepted == "":
			accepted = encounter
		elif not event.will_report and declined == "":
			declined = encounter
	if accepted == "" or declined == "":
		_check(false, "Fixture found both deterministic outcomes")
		return
	_check(not system.call_police(declined, "guest", 852), "A victim who declined never calls on repeat click")
	_check(not system.file_statement(declined, "guest", 854), "No formal case from the declined reporter")
	_check(not system.call_police(declined, "outsider", 856), "Uninformed offsite resident cannot report")
	_check(system.call_police(declined, "neighbor", 860), "A real witness can call separately")
	_check(system.search_status(declined) == "awaiting_statement" and system.case_record(declined).is_empty(),
		"Call and opening a case are different actions")
	_check(not system.call_police(declined, "neighbor", 861), "Duplicate call suppressed")
	_check(system.file_statement(declined, "neighbor", 862), "Witness can give a statement")
	_check(system.case_record(declined).suspect == "" and system.search_status(declined) == "area",
		"Location-only testimony starts a search with no name")
	_check(system.call_police(accepted, "guest", 866) and system.file_statement(accepted, "guest", 867),
		"Reporting victim can call and make a statement later")
	_check(system.search_status(accepted) == "description" and system.case_record(accepted).suspect == "",
		"A description is not an identification")
	_check(not system.begin_detention(accepted, "officer", "hero", 868), "Cannot detain until recognized")
	_check(system.file_statement(accepted, "lida", 869), "Second witness files independently")
	_check(system.search_status(accepted) == "named" and system.case_record(accepted).suspect == "hero",
		"Name appears only after the witness who knows it speaks")
	_check(not system.identify(accepted, "officer", "other", 870), "A different person cannot match a known name")
	_check(system.identify(accepted, "officer", "hero", 871), "Game scene can confirm direct recognition")
	_check(not system.begin_detention(accepted, "other_officer", "hero", 873), "Unrelated officer cannot claim the observation")
	_check(system.begin_detention(accepted, "officer", "hero", 874), "Confirmed case can start detention")
	_check(not system.begin_detention(accepted, "officer", "hero", 875), "Detention starts once for the case")


func _two_victims() -> void:
	var system := Incidents.new({"population_seed": 11})
	var scene := "after-closing"
	var first := system.finish_fight("guest_one", scene,
		[{"id": "lida", "appearance": "Бордовая куртка", "identity": "hero"}],
		{"site": "club_entry", "appearance": "Бордовая куртка"}, 1150)
	var second := system.finish_fight("guest_two", scene,
		[{"id": "sanya", "appearance": "Синяя куртка"}],
		{"site": "club_entry", "appearance": "Синяя куртка"}, 1150)
	var first_id: String = first.id
	var second_id: String = second.id
	_check(first_id != second_id and first.encounter == second.encounter, "Two victims in one scene have separate keys")
	_check(system.finish_fight("guest_one", scene, ["sanya"], "ошибка", 1158) == first,
		"Retry of the first victim does not acquire the second witness")
	_check(system.finish_fight("guest_two", scene, ["lida"], "", 1158) == second,
		"Retry of the second victim preserves its own roll and witness")
	_check(not system.call_police(scene, "lida", 1160), "Ambiguous shared scene ID cannot file an arbitrary case")
	_check(not system.call_police(first_id, "sanya", 1160), "Witness to second event cannot call for the first")
	_check(not system.file_statement(second_id, "lida", 1160), "Witness to first event cannot testify about the second")
	_check(system.call_police(first_id, "lida", 1161), "First witness calls for the corresponding victim")
	_check(system.call_police(second_id, "sanya", 1162), "Second witness independently calls for the other victim")
	system = _reload(system)
	_check(system.file_statement(first_id, "lida", 1164), "First statement stays attributable after save")
	_check(system.file_statement(second_id, "sanya", 1165), "Second statement stays attributable after save")
	var first_case := system.case_record(first_id)
	var second_case := system.case_record(second_id)
	_check(first_case.victim == "guest_one" and first_case.statements.lida.id == first_id,
		"First formal case attaches the witness report to the first victim")
	_check(second_case.victim == "guest_two" and second_case.statements.sanya.id == second_id,
		"Second formal case attaches the witness report to the second victim")
	_check(first_case.suspect == "hero" and second_case.suspect == "",
		"The named suspect from the first case is not copied into the second")
	_check(system.memory(first_id, "sanya").is_empty() and system.memory(second_id, "lida").is_empty(),
		"No witness memory crosses between victims")
	_check(system.identify(first_id, "officer", "hero", 1170)
		and system.begin_detention(first_id, "officer", "hero", 1171)
		and system.advance(1291), "First case detains and releases independently")
	_check(system.case_record(first_id).status == "released" and system.case_record(second_id).search == "description",
		"Release in the first case cannot end the other case's search")


func _legacy_key() -> void:
	var system := _held("hero")
	var key := Incidents.incident_id("club_exit", "guest")
	var old_save: Dictionary = JSON.parse_string(JSON.stringify(system.state))
	var previous: Dictionary = old_save.incidents
	for section in ["events", "cases", "detentions"]:
		var entry: Dictionary = previous[section][key]
		entry.id = "club_exit"
		entry.erase("encounter")
		previous[section] = {"club_exit": entry}
	previous.active = "club_exit"
	previous.erase("encounters")
	system = Incidents.new(old_save)
	_check(system.data.active == key and system.detention_record(key).state == "held",
		"Existing one-victim save is migrated without losing detention")
	_check(system.case_record(key).statements.lida.id == key, "Legacy statement migrates along with its case")
	_check(system.advance(1075) and system.case_record(key).status == "released",
		"Migrated detention still has the free timed release")


func _held(location: String) -> Incidents:
	var shared := {"population_seed": 89}
	if not location.is_empty():
		shared.regional_missions = {"earrings": location, "earrings_owner": "valentina",
			"earrings_id": Incidents.EARRINGS_ID}
	var system := Incidents.new(shared)
	system.finish_fight("guest", "club_exit", [{"id": "lida", "appearance": "Тёмная кепка"}],
		{"site": "club"}, 930)
	_check(system.file_statement("club_exit", "lida", 940), "Fixture witness filed")
	_check(system.identify("club_exit", "officer", "hero", 950), "Fixture officer identified")
	_check(system.begin_detention("club_exit", "officer", "hero", 955), "Fixture detention started")
	return system


func _bail_and_return() -> void:
	var system := _held("hero")
	var incident := "club_exit"
	var item := Incidents.EARRINGS_ID
	_check(system.bail_status(incident, item, 958) == "need_consent", "Bail requires owner consent")
	_check(not system.release_with_earrings(incident, item, 958), "Holding the item alone is not enough")
	_check(not system.request_bail_consent(incident, "hero", item, true, 959), "Consent must come from the actual owner")
	_check(not system.request_bail_consent(incident, "valentina", "fake", true, 960), "Cannot substitute another item ID")
	_check(system.request_bail_consent(incident, "valentina", item, true, 962), "Owner accepts this pledge")
	_check(not system.release_with_earrings(incident, item, 961), "Consent cannot be used retroactively")
	system = _reload(system)
	_check(system.bail_status(incident, item, 969) == "ready", "Valid bail option persists after save")
	_check(system.release_with_earrings(incident, item, 970), "Authorized unique item releases hero")
	_check(system.state.regional_missions.earrings == Incidents.PLEDGE_LOCATION, "Regional inventory transferred to station")
	_check(not system.release_with_earrings(incident, item, 971), "Double click cannot duplicate a pledge")
	_check(not system.advance(1500), "Waiting cannot release a hero who already left")
	_check(not system.return_earrings(incident, "valentina", item, 1029), "Pledge return time is enforced")
	_check(not system.return_earrings(incident, "hero", item, 1030), "Pledge goes to its owner")
	_check(system.return_earrings(incident, "valentina", item, 1030), "Owner can retrieve the same pair")
	_check(not system.return_earrings(incident, "valentina", item, 1031), "Duplicate return rejected")
	_check(system.state.regional_missions.earrings == "apartment", "Original item returned to its existing inventory")
	_check(system.case_record(incident).status == "released" and system.search_status(incident) == "inactive",
		"Case survives release and its active search ends")
	_check(system.data.ever_detained and system.memory(incident, "lida").description.appearance == "Тёмная кепка",
		"Being caught and the witness memory survive early release")
	_check(not system.begin_detention(incident, "officer", "hero", 1100), "Same episode cannot detain again")


func _refusal() -> void:
	var system := _held("apartment")
	var incident := "club_exit"
	var item := Incidents.EARRINGS_ID
	_check(system.request_bail_consent(incident, "valentina", item, false, 956), "Owner refusal recorded")
	_check(not system.request_bail_consent(incident, "valentina", item, true, 960), "Repeat click cannot replace refusal")
	_check(system.bail_status(incident, item, 960) == "refused" and not system.release_with_earrings(incident, item, 960),
		"Refusal makes pledge impossible")
	system = _reload(system)
	_check(not system.advance(1074), "Detention remains until the deadline")
	_check(system.advance(1075), "Waiting provides a free route out")
	_check(system.detention_record(incident).release.mode == "time", "Release method saved")
	_check(system.state.regional_missions.earrings == "apartment" and system.data.pledges.is_empty(),
		"Free exit does not transfer or recreate items")


func _pawned() -> void:
	var system := _held("pawnshop")
	var item := Incidents.EARRINGS_ID
	_check(system.request_bail_consent("club_exit", "valentina", item, true, 958), "Prior pawn does not manufacture a new item")
	_check(system.bail_status("club_exit", item, 959) == "pawned", "Game reports the existing pledge")
	_check(not system.release_with_earrings("club_exit", item, 960), "Pawned item is unavailable even with consent")
	_check(system.advance(1400), "Large time jump releases once")
	_check(system.detention_record("club_exit").release.minute == 1075, "Release time is the scheduled time after a jump")
	_check(system.state.regional_missions.earrings == "pawnshop", "Earlier transfer stays intact")


func _missing_inventory() -> void:
	var system := _held("")
	var item := Incidents.EARRINGS_ID
	_check(system.request_bail_consent("club_exit", "valentina", item, true, 957), "Consent can be filed before proof of possession")
	_check(system.bail_status("club_exit", item, 958) == "missing", "Older save cannot invent an inventory")
	_check(not system.release_with_earrings("club_exit", item, 959), "Missing item cannot release anybody")
	_check(system.advance(1075) and not system.advance(1076), "Free release is available and idempotent")


func _casualty_states() -> void:
	var system := Incidents.new({})
	_check(not system.fall_unconscious("guest", "threshold", 20, 1000), "HP 20 remains conscious")
	_check(system.fall_unconscious("guest", "threshold", 19, 1000), "HP 19 enters unconscious state")
	_check(system.unavailable("guest") and system.casualty("guest").status == "unconscious", "Casualty is alive")
	system = _reload(system)
	_check(system.casualty("guest").hp == 19 and system.casualty("guest").status == "unconscious", "Casualty survives reload")
	_check(system.finish_fatal("guest", "unrelated", [], {}, 1001).is_empty(), "Another encounter cannot reuse the casualty")
	_check(system.request_help("guest", "threshold", 1002), "Help is available while unconscious")
	_check(not system.request_help("guest", "threshold", 1003) and system.finish_fatal("guest", "threshold", [], {}, 1003).is_empty(),
		"Calling for help is final for this encounter")
	_check(not system.advance_cases(1019) and system.advance_cases(1020), "Assisted recovery uses its deadline")
	_check(not system.unavailable("guest") and system.casualty("guest").status == "recovered", "Recovered resident can return")
	_check(system.fall_unconscious("guest", "zero", 0, 1100), "Zero opponent HP still produces an alive casualty")
	_check(system.end_life(1102, "conflict") and not system.end_life(1103, "acute"), "Hero death is a single stored resolution")
	system = _reload(system)
	_check(int(system.data.death.minute) == 1102 and system.data.death.cause == "conflict", "Hero death survives save roundtrip")


func _fatal_evidence_and_evasion() -> void:
	var system := Incidents.new({"population_seed": 89})
	_check(system.fall_unconscious("guest", "fatal", 15, 930), "Fatal requires unconscious first")
	var event := system.finish_fatal("guest", "fatal", [{"id": "lida", "appearance": "Кепка"}],
		{"site": "club", "identity": "hero", "action": "conflict"}, 931)
	_check(event.kind == "fatal" and event.id == Incidents.incident_id("fatal", "guest"), "Fatal record attached to victim and encounter")
	_check(event.observations[Incidents.DISPATCH] == {"site": "club"} and not event.observations.has("guest"),
		"Discovery gives the place and does not invent a victim statement")
	_check(system.call_police(event.id, Incidents.DISPATCH, 940) and not system.call_police(event.id, "guest", 940),
		"Dispatch can report, deceased victim cannot")
	_check(system.file_statement(event.id, Incidents.DISPATCH, 952) and system.search_status(event.id) == "area",
		"Fatal discovery starts area search")
	_check(not system.identify(event.id, "officer", "hero", 953), "Area-only fatal report cannot establish the suspect")
	_check(system.file_statement(event.id, "lida", 953) and system.search_status(event.id) == "description",
		"Eyewitness supplies their own description")
	system = _reload(system)
	_check(system.finish_fatal("guest", "fatal", ["false_witness"], {}, 960) == system.data.events[event.id],
		"Repeat confirmation preserves fatal event and witness list")
	_check(system.casualty("guest").status == "deceased" and not system.fall_unconscious("guest", "new", 0, 1000),
		"Reload cannot return a deceased resident to a new altercation")
	_check(not system.advance_cases(1431) and system.advance_cases(1432), "Fatal search expires at its own deadline")
	_check(system.case_record(event.id).status == "evaded" and not system.identify(event.id, "officer", "hero", 1432),
		"Remaining out of search can end pursuit without detention")


func _fatal_detention(encounter: String) -> Incidents:
	var system := Incidents.new({"population_seed": 89, "regional_missions": {"earrings": "hero"}})
	system.fall_unconscious("guest", encounter, 10, 930)
	var event := system.finish_fatal("guest", encounter, [{"id": "lida", "identity": "hero"}], {"site": "club"}, 931)
	_check(system.file_statement(event.id, "lida", 940) and system.identify(event.id, "officer", "hero", 950),
		"Fatal suspect is identified from real evidence")
	_check(system.begin_detention(event.id, "officer", "hero", 955), "Fatal case reaches custody")
	return system


func _verdict_and_real_sentence() -> void:
	var outcomes := {}
	for number in range(40):
		var encounter := "court-%d" % number
		var preview := _fatal_detention(encounter)
		preview.advance(1075, 19, 100_000)
		var trial: Dictionary = preview.case_record(encounter).trial
		outcomes.get_or_add(trial.verdict, encounter)
		if outcomes.size() == 2:
			break
	_check(outcomes.has("convicted") and outcomes.has("acquitted"), "Fixture has both seeded outcomes")
	if outcomes.size() != 2:
		return
	var trial_name: String = outcomes.convicted
	var under := _fatal_detention(trial_name)
	var victory := _fatal_detention(trial_name)
	_check(not under.request_bail_consent(trial_name, "valentina", Incidents.EARRINGS_ID, true, 958),
		"Serious case cannot spend a pledge")
	_check(not under.advance(1074, 19, 100_000), "Detention deadline precedes verdict")
	_check(under.advance(1075, 19, 100_000) and victory.advance(1075, 20, 100_000),
		"Sentences can follow conviction at 19 and 20 settlements")
	var first := under.case_record(trial_name)
	var second := victory.case_record(trial_name)
	_check(first.trial.roll == second.trial.roll and first.trial.roll < Incidents.CONVICTION_PERCENT,
		"Trial roll is independent of completed settlements")
	_check(first.trial.qualified_settlements == 19 and second.trial.qualified_settlements == 20,
		"Verdict records the achieved progress")
	_check(under.data.prison.release_unix == 103_600 and under.data.prison.game_until == 3955,
		"Verdict records one real hour and two game days")
	under = _reload(under)
	_check(not under.advance(90_000, 19, 103_599) and under.sentence_remaining(103_599) == 1,
		"In-game time and reload cannot shorten a real sentence")
	var saved_trial: Dictionary = under.case_record(trial_name).trial
	_check(int(saved_trial.roll) == int(first.trial.roll) and int(saved_trial.minute) == int(first.trial.minute)
		and saved_trial.verdict == first.trial.verdict and under.data.prison.release_unix == 103_600,
		"Reload preserves the exact roll and release timestamp")
	_check(under.advance(1075, 19, 103_600) and under.data.prison.is_empty(),
		"Sentence ends exactly at the real timestamp")
	var served := under.detention_record(trial_name)
	_check(served.release.mode == "served" and served.release.minute == 3955 and under.case_record(trial_name).status == "served",
		"Physical release inherits the end of the game sentence")
	var cleared := _fatal_detention(outcomes.acquitted)
	_check(cleared.advance(1075, 20, 100_000) and cleared.data.prison.is_empty()
		and cleared.case_record(outcomes.acquitted).status == "acquitted",
		"Acquittal is a reversible release at trial")
