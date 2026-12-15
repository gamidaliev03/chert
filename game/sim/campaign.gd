extends RefCounted

const Ledger = preload("res://sim/ledger.gd")
const Reputation = preload("res://sim/reputation.gd")

const FIRST_MORNING := 8 * 60
const FIRST_DEADLINE := FIRST_MORNING + 1440
const OFFICE_CALLS := [10 * 60, 14 * 60]
const OFFICE_LINES := [
	"Бригада ждёт у подстанции. Ключ от бокса у тебя?",
	"Второй вызов. Поставь машину в бокс и зайди ко мне.",
]
const SERVICES := {
	"terrace": {"amount": 35000, "vendor": "do_poluchki"},
	"banquet": {"amount": 15000, "vendor": "do_poluchki"},
	"club_opening": {"amount": 50000, "vendor": "club"},
}
const SHIFT_INCOME := {
	"taxi": 700, "bus": 650, "ambulance": 900, "fishing": 550, "courier": 620,
}
const REGIONAL_MISSIONS := ["m07", "m08", "m09", "m10", "m11", "depot", "fish", "linen"]

var state: Dictionary
var progress: Dictionary
var ledger: Ledger
var reputation: Reputation

func _init(shared: Dictionary) -> void:
	state = shared
	ledger = Ledger.new(shared)
	reputation = Reputation.new(shared)
	progress = state.get_or_add("campaign", {
		"intro": "active", "employed": true, "key": "hero", "calls": [],
		"missed": 0, "services": {}, "ending": "",
		"jobs": {"job": "", "day": 0, "streak": 0, "completed": {}},
		"missions": {}, "known": {}, "region_count": 0, "resources": {}, "reputation": 0,
		"dock_paid": 0, "caught": false, "boarded": false,
	})
	progress.get_or_add("job", "ambulance_driver")
	progress.get_or_add("job_decision", {})
	progress.get_or_add("distrust", {})
	if progress.ending in ["escaped", "clean", "paid_everyone"]:
		progress.ending = ""

func advance(minute: int) -> bool:
	if minute < int(state.get("minute", FIRST_MORNING)):
		return false
	state.minute = minute
	state.day = maxi(1, 1 + floori(float(minute - FIRST_MORNING) / 1440.0))
	ledger.accrue(minute)
	if _check_reputation() or progress.intro != "active":
		return true
	if progress.employed:
		_update_office_calls(minute)
	if minute >= FIRST_DEADLINE:
		if not progress.has("overtime") or intro_requirements().values().count(true)==3:
			_finish_intro()
			if progress.intro=="passed":
				progress.signed_at=minute
	return true

# Missing the 08:00 meeting is a real outcome in the campaign model.
# The playable city offers a make-up shift without replacing the run.
func continue_late() -> bool:
	if progress.intro!="failed" or progress.ending!="month_employee":
		return false
	progress.overtime=_minute()
	progress.intro="active"
	progress.ending=""
	return true


func apply(action: String, detail: String = "") -> bool:
	if action == "resume_free_play" and progress.ending == "ordinary":
		progress.ordinary_seen = true
		progress.ending = ""
		return true
	if action == "resume_free_play" and progress.ending == "reputation":
		progress.ending = ""
		progress.reputation_seen = true
		return true
	if progress.ending != "":
		return false
	match action:
		"return_key":
			if progress.key != "hero":
				return false
			progress.key = "substation"
			_mark_mission("m01", "key_returned")
			return true
		"leave_job":
			return _leave_job(detail if detail in ["kick", "walkout"] else "resigned")
		"break_shift":
			if not progress.job_decision.is_empty():
				return false
			progress.job_decision = {"outcome": "shift_broken", "source": "ambulance_chief", "minute": _minute()}
			_mark_mission("m01", "shift_broken")
			return true
		"talk_boss":
			return int(progress.missed) >= 2 and _leave_job("dismissed")
		"record_distrust":
			return record_distrust(detail, "Отказывается доверять после поступка героя.", detail)
		"answer_boss":
			return _answer_boss()
		"book_service":
			return _book_service(detail)
		"treat_guests":
			if progress.intro != "active" or detail not in ["do_poluchki", "club"]:
				return false
			return ledger.transfer("hero", detail, ledger.balance("hero"), "treat_guests")
		"meet":
			if detail.is_empty() or progress.known.has(detail):
				return false
			progress.known[detail] = true
			return true
		"captured":
			if progress.caught:
				return false
			progress.caught = true
			return true
		"dock_payment":
			return _dock_payment(detail == "passenger_fund")
		"board":
			if not can_board() or progress.boarded:
				return false
			progress.boarded = true
			return true
		"horn":
			if not progress.boarded or progress.get("sailed", false):
				return false
			progress.sailed = true
			progress.boarded = false
			return true
		"family_dinner":
			if not ready_for_family() or progress.get("family_visited", false):
				return false
			progress.family_visited = true
			return true
		"reputation_check":
			return _check_reputation()
	return false

func finish_shift(job: String, receipt: String) -> bool:
	if progress.intro != "passed" or progress.ending != "" or not SHIFT_INCOME.has(job):
		return false
	if receipt.is_empty() or progress.jobs.completed.has(receipt):
		return false
	if not ledger.transfer("jobs", "hero", int(SHIFT_INCOME[job]), job):
		return false
	ledger.tip(int(SHIFT_INCOME[job]),job)
	var day: int = int(state.day)
	var work: Dictionary = progress.jobs
	work.completed[receipt] = day
	if work.job == job and int(work.day) == day:
		return true
	if work.job == job and int(work.day) == day - 1:
		work.streak += 1
	else:
		work.streak = 1
	work.job = job
	work.day = day
	if int(work.streak) >= 4 and not progress.get("ordinary_seen", false):
		progress.ending = "ordinary"
	return true

func complete_mission(id: String, outcome: String) -> bool:
	if progress.intro != "passed" or progress.ending != "" or outcome.is_empty():
		return false
	if progress.missions.has(id):
		return false
	match id:
		"m03":
			# A repaid Friday bill does not erase the signed promise to the twelve guests.
			var signed: bool = state.get("serial", {}).get("flags", {}).has("invitation") and _made_obligation()
			if progress.known.size() < 2 or (ledger.liability(_minute()) <= 0 and not signed):
				return false
		"m04":
			if not progress.missions.has("m03"):
				return false
		"m05", "m06":
			if not progress.missions.has("m04"):
				return false
		_:
			if not REGIONAL_MISSIONS.has(id) or not progress.missions.has("m06"):
				return false
			progress.region_count += 1
	_mark_mission(id, outcome)
	if outcome in ["windfall", "shifted_cost", "deal"]:
		progress.reputation = mini(100, int(progress.reputation) + 10)
	return true

func use_resource(owner: String, resource: String) -> bool:
	if owner.is_empty() or resource.is_empty() or not progress.known.has(owner):
		return false
	var owned: Dictionary = progress.resources.get_or_add(owner, {})
	if owned.has(resource):
		return false
	owned[resource] = _minute()
	progress.reputation = mini(100, int(progress.reputation) + 5)
	return true

func can_board() -> bool:
	return (
		int(progress.dock_paid) == 100000
		and not progress.get("sailed", false)
		and int(progress.reputation) >= 60
		and progress.resources.size() >= 3
		and int(progress.region_count) >= 3
		and progress.missions.has("m06")
	)

func ready_for_family() -> bool:
	return (
		int(progress.region_count) >= 3
		and progress.intro == "passed"
		and ledger.liability(_minute()) == 0
		and ledger.balance("hero") >= 25000
	)

func intro_line() -> String:
	var requirements := intro_requirements()
	var missing: Array[String] = []
	if not requirements.job:
		missing.append("уйти со смены скорой")
	if not requirements.obligation:
		missing.append("создать настоящее обязательство")
	if not requirements.distrust:
		missing.append("заслужить чьё-то недоверие")
	match str(progress.intro):
		"passed":
			return "Бригада уехала без тебя. Долг остался, и кое-кто это запомнил."
		"failed":
			return "Пятница закончилась. Не успел %s." % ", ".join(missing)
	if progress.has("overtime"):
		return "Ключ сдан. Ответь Саньку." if missing.is_empty() else "Подмена без срока. Нужно %s."%", ".join(missing)
	if missing.is_empty():
		return "Всё устроено. Итог в субботу, в 08:00. Осталось %s." % _remaining_time()
	return "До субботы, 08:00, %s. Осталось %s." % [_remaining_time(), ", ".join(missing)]

func intro_requirements() -> Dictionary:
	return {
		"job": not progress.employed,
		"obligation": _made_obligation(),
		"distrust": not progress.distrust.is_empty() or not state.get("personal_distrust", {}).is_empty() or not reputation.data.decisions.is_empty(),
	}

func record_distrust(person: String, reason: String, source: String) -> bool:
	if person.is_empty() or reason.is_empty() or source.is_empty() or progress.distrust.has(person):
		return false
	progress.distrust[person] = {"reason": reason, "source": source, "minute": _minute()}
	return true

func ending_title() -> String:
	return {
		"month_employee": "Сотрудник месяца", "ordinary": "Нормальный человек",
		"reputation": "ЧЁРТ",
	}.get(progress.ending, "")

func ending_subtitle() -> String:
	if progress.ending == "reputation" and reputation.win_scene().get("evaded_capture",not progress.caught):
		return "И не попался"
	return ""

func _check_reputation() -> bool:
	if progress.ending != "" or progress.get("reputation_seen", false) or not reputation.won():
		return false
	progress.ending = "reputation"
	return true

func _update_office_calls(minute: int) -> void:
	for index in range(OFFICE_CALLS.size()):
		var due := int(OFFICE_CALLS[index])
		if minute < due:
			break
		if progress.calls.size() == index:
			progress.calls.append({"due": due, "status": "ringing", "line": OFFICE_LINES[index]})
		var call: Dictionary = progress.calls[index]
		if minute >= due + 60 and call.status == "ringing":
			call.status = "missed"
			progress.missed += 1

func _answer_boss() -> bool:
	for call in progress.calls:
		if call.status == "ringing":
			call.status = "answered"
			return true
	return false

func _leave_job(outcome: String) -> bool:
	if not progress.employed:
		return false
	progress.employed = false
	progress.key = "substation"
	progress.job_decision = {"outcome": outcome, "source": "ambulance_chief", "minute": _minute()}
	_mark_mission("m01", outcome)
	return true

func _book_service(service: String) -> bool:
	if not SERVICES.has(service) or progress.services.has(service):
		return false
	var offer: Dictionary = SERVICES[service]
	if not ledger.transfer("hero", str(offer.vendor), int(offer.amount), service):
		return false
	progress.services[service] = _minute()
	return true

func _finish_intro() -> void:
	var requirements := intro_requirements()
	if requirements.obligation:
		_mark_mission("m02", "obligation")
	if requirements.job and requirements.obligation and requirements.distrust:
		progress.intro = "passed"
		return
	progress.intro = "failed"
	progress.ending = "month_employee"

func _mark_mission(id: String, outcome: String) -> void:
	progress.missions[id] = {"outcome": outcome, "minute": _minute()}

func _dock_payment(use_passengers := false) -> bool:
	if int(progress.region_count) < 3 or not progress.missions.has("m06"):
		return false
	var remainder: int = 100000 - int(progress.dock_paid)
	var installment: int = mini(remainder, 50000)
	var common := mini(installment, ledger.balance("passenger_fund")) if use_passengers else 0
	var personal := installment - common
	if installment <= 0 or ledger.balance("hero") < personal:
		return false
	if common > 0:
		ledger.transfer("passenger_fund", "dock", common, "dock_group")
	if personal > 0:
		ledger.transfer("hero", "dock", personal, "dock_package")
	progress.dock_paid += installment
	return true

func _made_obligation() -> bool:
	if int(state.get("debt", 0)) > 0:
		return true
	for event in state.get("events", []):
		if event.kind == "owed" and int(event.details.get("amount", 0)) > 0:
			return true
	for contract in ledger.state.contracts.values():
		if contract.borrower == "hero" and int(contract.original) > 0 and int(contract.issued) >= FIRST_MORNING:
			return true
	return false

func _minute() -> int:
	return int(state.get("minute", FIRST_MORNING))

func _remaining_time() -> String:
	var left: int = maxi(0, FIRST_DEADLINE - _minute())
	return "%d ч %02d мин" % [floori(float(left) / 60.0), left % 60]
