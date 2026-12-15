extends RefCounted

## One city, one wallet. A run works on a compact read-only plan. The live
## ledger is touched once, after the player crosses a real finish line.
const Rep := preload("res://sim/infamy.gd")
const Voters := preload("res://sim/council/voters.gd")
const FIELD := "council"
const ACCOUNT := "brod_projects"
const STEPS := ["chair","roofs","flash","race","shift","square"]
const BRIEF := {
	"chair":["Кресло освободилось","fairground","Зам на ярмарке",
		"Прокати Сметанина сквозь ленты. На финише слева народ, справа конверт.",21],
	"roofs":["Квадратные осадки","brod_old_courts","Кран во дворе",
		"Веди крюк над дворами. Закрой крышу дома или достань навес для зама.",41],
	"flash":["Кто крайний","taxi_stand","Оля снимает",
		"Дождись, когда рамка поймает Сметанина. Или поставь перед камерой своих.",24],
	"race":["Мягкая посадка","kunis_hall","Гонка за печатью",
		"Обойди зама на кресле. Печать Брода уедет либо к людям, либо в твой карман.",38],
	"shift":["На ладони","brod_plaza","Пульт главы Брода",
		"Разведи колонны по заявкам. Золотой выезд ведёт на личный парад.",52],
	"square":["Город против Зуева","brod_plaza","Площадь заполнилась",
		"Разберись с тремя волнами жалоб. Верни ключ от города или удержи кресло.",35]
}
const FINALS := {
	"crown":["СУКА","Оставил себе и город, и сиденье. Имя тебе дали те, за чей счёт ты доехал."],
	"parade":["Главный по креслам","Ключ у тебя. У Оли остались все негативы. Площадь обещает прийти ещё раз."],
	"mayor":["Дежурный по Броду","Тебя оставили мэром на испытательный срок. Испытывать будет весь город."],
	"home":["Без места","Ключ у жителей. На Садовой для тебя разогрели суп. Старые долги от этого не остыли."],
	"returned":["Город забирает своё","Отдал ключ жителям. Из золотого трона во дворе сделали вазон. Зацвёл."],
	"recall":["Досрочные выборы","Кресло поехало дальше без тебя. Оля оставила микрофон на площади до следующей встречи."]
}


static func _snapshot(rep: Rep) -> Rep:
	if rep==null:
		return Rep.new({})
	# verdict() includes all accrued interest. A radar hint must not advance
	# a live microloan, not even when the absolute minute has just changed.
	var read := rep.state.duplicate()
	read.contracts = rep.state.contracts.duplicate(true)
	return Rep.new(read)


static func _prior(rep: Rep) -> Dictionary:
	var raw: Variant = rep.book.story.get(FIELD,{})
	if not raw is Dictionary or not raw.get("done",{}) is Dictionary:
		return {}
	return raw


static func _status(rep: Rep, case: Dictionary) -> Dictionary:
	var record := _prior(rep)
	var done: Dictionary = record.get("done",{})
	var ix := 0
	while ix<STEPS.size() and done.has(STEPS[ix]):
		ix += 1
	var completed := ix==STEPS.size()
	var key := str(STEPS[mini(ix,STEPS.size()-1)])
	var extras := []
	if completed:
		key = "square" if case.eligible and not case.crown else "shift"
		extras = ["shift" if key=="square" else "square"]
	elif key=="square":
		extras = ["shift"]
	var brief: Array = BRIEF[key]
	var request := str(brief[2])
	var clue := str(brief[3])
	if completed:
		if key=="shift":
			request = "Вернуться на дежурство"
			clue = "У пульта новые заявки. На площади можно вновь встретиться с жителями."
		else:
			request = "Город выбрал тебе имя"
			clue = "На площади собрались люди, которым ты должен. Дойди до ключа и удержи кресло."
	return {"key":key,"title":brief[0],"place":brief[1],"hook":request,"hint":clue,
		"index":STEPS.find(key)+1,"total":STEPS.size(),"completed":completed,"passed":ix,"alternatives":extras,
		"ending":str(record.get("ending","")),"eligible":case.eligible,"checklist":case.checklist,
		"crowned":case.crown,"residents":case.people.size(),"official":bool(record.get("official",false)),
		"budget":rep.ledger.balance(ACCOUNT),"services":record.get("services",{}).duplicate(),
		"term":int(record.get("term",0)),"forms":int(record.get("forms",0))}


static func status(rep: Rep) -> Dictionary:
	var read := _snapshot(rep)
	return _status(read,read.verdict())


static func plan(source: Rep, options: Dictionary = {}, population = null) -> Dictionary:
	var rep := _snapshot(source)
	var case := rep.verdict()
	var current := _status(rep,case)
	var practice := bool(options.get("practice",false)) or source==null
	var key := str(options.get("key",current.key))
	if not STEPS.has(key) or not practice and key!=current.key and key not in current.alternatives:
		return {}
	var info: Array = BRIEF[key]
	var book := _prior(rep)
	var all := Voters.new(rep,population).prepare()
	var former: Dictionary = rep.state.get("mayor",{})
	var serial: Dictionary = rep.state.get("serial",{})
	var prior := {
		"boat":str(serial.get("ending","")),
		"kunis":former.get("office_holder")=="hero",
		"wages":str(former.get("payroll",{}).get("status","")),
		"roof":int(book.get("homes",0)),
		"photos":int(book.get("proof",0)),
		"parade":int(book.get("parade",0)),
		"services":current.services.duplicate(),
		"treasury":int(current.budget),
		"late":int(rep.ledger.credit.cash_score(rep.now()).overdue),
		"trust":int(book.get("approval",0)),
	}
	all.merge({"key":key,"title":info[0],"place":info[1],"hint":info[3],
		"minutes":int(info[4]),"term":current.term,"turn":current.forms,
		"number":STEPS.find(key)+1,"practice":practice,
		"easy":bool(options.get("easy",false)) and not bool(options.get("hard",false)),
		"hard":bool(options.get("hard",false)),"prior":prior,"ready":case.eligible,
		"crowned":case.crown,"replay":book.get("done",{}).has(key),
		"problems":case.checklist,"grievances":case.people.size()})
	return all


static func ending(plan_data: Dictionary, keep: bool) -> String:
	if keep and plan_data.ready and plan_data.protesters.size()>=8 and not plan_data.practice:
		return "crown"
	var trusted := int(plan_data.prior.trust)>=4
	if keep:
		return "mayor" if trusted else "parade"
	return "returned" if trusted else "home"


static func _receipt(rep: Rep, entry: Dictionary, outcome: String, stats: Dictionary) -> Dictionary:
	return {"key":entry.key,"title":entry.title,"outcome":outcome,"won":outcome=="won","changed":false,
		"stars":clampi(int(stats.get("stars",0)),0,3) if outcome=="won" else 0,
		"seconds":snappedf(float(stats.get("seconds",.0)),.01),"score":maxi(0,int(stats.get("score",0))),
		"minutes":0,"cash":0,"rounds":int(stats.get("rounds",0)),
		"protesters":entry.protesters.duplicate() if entry.key=="square" else [],
		"ending":"","crowned":rep.crowned(),"headline":entry.title,"line":"",
		"next":status(rep),"practice":entry.practice,"retries":int(stats.get("retries",0)),
		"for_city":int(stats.get("public",0)),"for_self":int(stats.get("private",0)),
		"kept":bool(stats.get("keep",false)),"exposed":stats.get("exposed",[]).duplicate()}


static func _pay(rep: Rep, target: String, amount: int, cause: String) -> int:
	var allowed := mini(amount,rep.ledger.balance(ACCOUNT))
	if allowed>0 and rep.ledger.transfer(ACCOUNT,target,allowed,"brod/"+cause,target=="hero"):
		return allowed
	return 0


static func _fund(rep: Rep, record: Dictionary) -> void:
	# Commission one round of public works from the same employment fund as
	# the city's other jobs, without overdrawing or touching Kunis payroll.
	if record.has("grant"):
		return
	var reserve := mini(38400,floori(maxf(.0,rep.ledger.balance("jobs")-40000.)*.2))
	if reserve>0 and not rep.ledger.transfer("jobs",ACCOUNT,reserve,"brod/projects"):
		reserve = 0
	record.grant = reserve


static func _black_mark(rep: Rep, id: String, kind: String, victim: String, caption: String,
		place: String, nearby: Array, bill := 0) -> bool:
	var key := "council/"+id
	if rep.has(key) or rep.book.acts.size()>=384:
		return false
	return rep.act(key,kind,victim,caption,nearby,bill,place,"bereg" if place=="kunis_hall" else "brod")


static func _divert(rep: Rep, amount: int, cause: String, id: String, kind: String,
		victim: String, caption: String, place: String, nearby: Array) -> int:
	# The claim and the cash must always agree, including the last space in
	# a full infamy book and the last few roubles of a depleted public fund.
	var allowed := mini(amount,rep.ledger.balance(ACCOUNT))
	if not _black_mark(rep,id,kind,victim,caption,place,nearby,allowed):
		return 0
	return _pay(rep,"hero",allowed,cause)


static func _mayors_share(rep: Rep, entry: Dictionary, record: Dictionary, from_despatch := false) -> int:
	if record.get("share",false):
		return 0
	record.share = true
	var own_kunis := bool(entry.prior.kunis)
	var owner := "smetanin" if own_kunis else "mayor_kunis"
	var place := "brod_plaza" if from_despatch else "kunis_hall"
	var label := "Зуев забрал долю мэра на глазах у камеры."
	var cash := _divert(rep,8700,"mayoral_share","share","mayor",owner,label,place,["olya","smetanin"])
	if not rep.has("council/invite") and not rep.has("council/roof"):
		_black_mark(rep,"signature","office","olya","Печать выдали под мою съёмку. Потом пропала смета.",place,["smetanin"])
	return cash


static func _chair(rep: Rep, entry: Dictionary, out: Dictionary, record: Dictionary) -> int:
	record.invitations = int(out.for_city)
	if out.kept:
		_divert(rep,2100,"backdoor","invite","lobby","timur",
			"Свернули за сцену. Взнос со всех киосков исчез.",entry.place,["smetanin","olya"])
		out.line = "За кулисами Сметанин выдал пропуск к городской кассе. Тимур запомнил, куда делась выручка."
		return -1
	_pay(rep,"hero",450,"parade_work")
	out.line = "Тимур вытащил Сметанина прямо к избирателям. Тот при всех пообещал новые крыши."
	return 1


static func _roofs(rep: Rep, entry: Dictionary, out: Dictionary, record: Dictionary) -> int:
	var homes := clampi(int(out.for_city),0,5)
	var roofs := clampi(int(out.for_self),0,5-homes)
	record.homes = homes
	record.canopy = roofs
	if roofs>0:
		_divert(rep,1300*roofs,"roof_garden","roof","office",entry.tenant,
			"Сметанин получил навес, а я каждый дождь выношу вёдра.",entry.place,["valentina","smetanin"])
	if homes>0:
		_pay(rep,"brod_builders",1300*homes,"repairs")
		_pay(rep,"hero",90*homes,"crane_work")
	out.line = "Закрыто крыш во дворах  %d из 5. На пульт мэра попадут заявки из остальных домов."%homes
	if roofs>0:
		out.line += " За павильон Сметанина спросят с тебя."
	return homes-2


static func _flash(rep: Rep, entry: Dictionary, out: Dictionary, record: Dictionary) -> int:
	var exposed := []
	for friend: String in entry.friends:
		if friend not in out.exposed:
			continue
		exposed.append(friend)
		_divert(rep,2130,"photo_"+friend,"flash/"+friend,"inform",friend,
			"Меня выставили крайним за золотой унитаз. Снимок у Оли.",entry.place,["olya","smetanin"])
	record.exposed = exposed
	record.proof = 3-exposed.size()
	_pay(rep,"hero",700,"photo_work")
	var names := PackedStringArray()
	for id: String in exposed:
		names.append(str(entry.crew[id].name))
	if exposed.is_empty():
		out.line = "Все три кадра со Сметаниным. Оля забрала негативы и перекрыла заму короткую дорогу."
	else:
		out.line = "В городские новости попали %s. Каждый оставил тебе счёт за клевету."%", ".join(names)
	return 2-exposed.size()*2


static func _race(rep: Rep, entry: Dictionary, out: Dictionary, record: Dictionary) -> int:
	record.official = true
	if out.kept:
		_mayors_share(rep,entry,record)
		out.line = "Мэрскую долю ты забрал вместе с печатью. Оля успела снять и этот финиш."
		return -2
	_pay(rep,"brod_builders",4800,"public_steps")
	_pay(rep,"hero",720,"public_service")
	out.line = "Сметанин уступил кресло. На площади теперь решают, какие маршруты откроются первыми."
	return 2


static func _shift(rep: Rep, entry: Dictionary, out: Dictionary, record: Dictionary, stats: Dictionary) -> int:
	var services: Dictionary = record.get_or_add("services",{})
	var redirects: Dictionary = record.get_or_add("redirects",{})
	var new := 0
	var red := 0
	var counts: Dictionary = stats.get("service",{})
	var losses: Dictionary = stats.get("denied",{})
	# Only this shift decides who waits at the public reception. Keep that
	# separate from the lifetime bests used to cap fees.
	var latest := {"service":{},"denied":{},"minute":rep.now()}
	var owners := {"bus":"driver_kostya","cross":"ambulance_chief","home":"valentina"}
	var texts := {"bus":"На конечной стояли люди, а наш автобус вёз мэра на парад.",
		"cross":"Вся смена ждала машину. Выдали флажки.",
		"home":"Мальчику дали целую колонну, а во дворе до сих пор течёт."}
	for service: String in owners:
		var amount := clampi(int(counts.get(service,0)),0,2)
		var missing := clampi(int(losses.get(service,0)),0,2-amount)
		latest.service[service] = amount
		latest.denied[service] = missing
		var old := int(services.get(service,0))
		services[service] = maxi(amount,old)
		var extra := maxi(0,amount-old)
		if extra>0:
			new += extra
			_pay(rep,"brod_"+service,1160*extra,"service_"+service)
			_pay(rep,"hero",125*extra,"duty_"+service)
		red += missing
		if missing>0 and not redirects.has(service):
			# Old saves have a claim but no flag. _divert honours that claim.
			# One decision per service even when no new claim fits in the book.
			redirects[service] = missing
			_divert(rep,1660*missing,"redirect_"+service,"parade/"+service,"greed",
				owners[service],texts[service],entry.place,["olya","smetanin"])
	if red>=4 and not record.get("share",false):
		_mayors_share(rep,entry,record,true)
	record.last_duty = latest
	record.parade = maxi(int(record.get("parade",0)),red)
	record.term = int(record.get("term",0))+1
	record.official = true
	out.line = "Машин по заявкам  %d. На свой парад  %d."%[out.for_city,red]
	if red>0:
		out.line += " На Круглой теперь собираются те, мимо кого ты проехал."
	else:
		out.line += " На Круглой ждут отчёта."
	return clampi(new-red,-3,3)


static func _square(rep: Rep, entry: Dictionary, out: Dictionary, record: Dictionary) -> void:
	var epilogue := ending(entry,bool(out.kept))
	if epilogue=="crown" and not rep.crowned():
		if not rep.crown(out.protesters,out):
			epilogue = "parade"
	out.crowned = rep.crowned()
	if epilogue=="crown" and out.crowned:
		_black_mark(rep,"name","boss","olya","Он оставил себе целый город. Мы оставили ему одно слово.",
			entry.place,out.protesters.slice(0,8))
	record.official = bool(out.kept)
	record.ending = epilogue
	record.petition = out.protesters.duplicate()
	record.get_or_add("finals",{}).get_or_add(epilogue,rep.now())
	out.ending = epilogue
	out.headline = FINALS[epilogue][0]
	out.line = FINALS[epilogue][1]


static func apply(source: Rep, entry: Dictionary, stats: Dictionary) -> Dictionary:
	if entry.is_empty():
		return {}
	var rep := source if source!=null else Rep.new({})
	var outcome := str(stats.get("outcome","left"))
	if outcome not in ["won","lost","left"]:
		outcome = "left"
	var result := _receipt(rep,entry,outcome,stats)
	if entry.practice:
		result.line = "Пробный выезд. У города и кошелька всё по-прежнему."
		if entry.key=="square" and result.won:
			result.ending = ending(entry,result.kept)
			result.headline = FINALS[result.ending][0]
		return result
	if outcome=="left":
		result.line = "Вернись на то же место, когда будешь готов."
		return result
	var status_now: Dictionary = result.next
	if int(status_now.forms)!=int(entry.turn) or (entry.key!=status_now.key and entry.key not in status_now.alternatives):
		result.outcome = "left"
		result.won = false
		result.line = "Это заседание уже закрыто."
		return result
	if entry.key=="square" and result.rounds<3 and result.won:
		result.won = false
		result.outcome = "lost"
	var record := _prior(rep)
	rep.book.story[FIELD] = record
	var register: Dictionary = record.get_or_add("done",{})
	var row: Dictionary = register.get(entry.key,{})
	var before := rep.ledger.balance("hero")
	if result.won:
		_fund(rep,record)
		var approval := int(record.get("approval",0))
		match str(entry.key):
			"chair":
				approval += _chair(rep,entry,result,record)
			"roofs":
				approval += _roofs(rep,entry,result,record)
			"flash":
				approval += _flash(rep,entry,result,record)
			"race":
				approval += _race(rep,entry,result,record)
			"shift":
				approval += _shift(rep,entry,result,record,stats)
			"square":
				_square(rep,entry,result,record)
		record.approval = clampi(approval,-12,12)
		result.cash = rep.ledger.balance("hero")-before
		result.minutes = int(entry.minutes)
		row.last = rep.now()
		row.runs = int(row.get("runs",0))+1
		row.score = maxi(result.score,int(row.get("score",0)))
		row.stars = maxi(result.stars,int(row.get("stars",0)))
		row.choice = "own" if result.kept else "city"
		register[entry.key] = row
	else:
		result.minutes = 6
		result.line = "Сюда можно вернуться. Одну неудачную попытку ещё не занесли в протокол."
		if entry.key=="square":
			record.official = false
			record.ending = "recall"
			result.ending = "recall"
			result.headline = FINALS.recall[0]
			result.line = FINALS.recall[1]
		record.losses = int(record.get("losses",0))+1
	record.forms = int(entry.turn)+1
	result.changed = true
	result.next = status(rep)
	return result
