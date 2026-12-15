extends RefCounted

## Hook after Serial.act has accepted a decision. The old ledger remains the
## sole owner of tickets, advances and debts. Nothing here withdraws cash.
const Finale := preload("res://sim/serial_finale.gd")
const Plan := preload("res://core/passage/plan.gd")
const HOME := {
	"collect":["pass","sanya","Взял с Санька деньги за обещанное бесплатное место"],
	"keep_rita_share":["share","rita","Оставил себе долю Риты за разгрузку"],
	"pocket":["cart","timur","Спрятал аванс на доставку стульев"],
	"name_everyone":["badge","lekha","Продиктовал Лаврину фамилии всего двора"],
	"hide":["brag","valentina","Спрятал от мамы список пассажиров"],
	"reverse":["greed","valentina","Переписал мамино первое место на себя"],
	"ditch":["street","valentina","Бросил маму с кастрюлей у подъезда"],
	"skim":["greed","mikhailych","Взял накладные за несостоявшийся рейс"],
	"horn":["greed","valentina","Уплыл на общем катере один"],
}
const WHERE := {
	"depot":"zavodskoe","linen":"lipki","fish":"yar","flowers":"bereg",
	"music":"bereg","garage":"olkhovka","island":"kosa",
}
const SETTLED := {
	"share":"keep_rita_share","freight":"pocket","list":"name_everyone","window":"collect",
}


static func witness(serial, scene: Dictionary) -> Dictionary:
	var people := []
	for id: String in scene.get("people",[]):
		var person := serial.cast.cast.get(id) as Node3D
		if is_instance_valid(person) and person.is_visible_in_tree():
			people.append(id)
	var current := Finale._current(serial.rules) if serial.rules.data.phase=="reckoning" else {}
	return {"phase":Plan.phase(serial),"resident":str(current.get("person","")),"claim":str(current.get("key","")),
		"stop":str(scene.get("site","yard")),"people":people,"route":str(serial.rules.data.selected)}


static func write(serial, before: Dictionary, verb: String, proof: Dictionary) -> void:
	var data: Dictionary = serial.rules.data
	if proof.get("done",false):
		record(data,verb,proof)
	var marks = serial.game.get("infamy")
	if not marks:
		return
	var audience: Array = before.people
	var route := str(before.route)
	var claim := str(before.claim)
	var job := str(before.phase)
	var entry := str(before.stop)
	var id := "passage/"+verb
	if verb in ["payback","donate","clear","keep"] and not claim.is_empty():
		var old := "passage/"+str(SETTLED.get(claim,"seal/"+claim))
		if marks.has(old):
			marks.repair(old)
	if verb=="self_pay":
		for source: String in data.cases:
			marks.repair("passage/seal/"+source)
	if verb=="horn" and data.ending!="alone":
		return
	if verb=="collect" and not data.flags.get("sanya_paid",false):
		return
	if verb=="keep_rita_share" and not data.flags.get("rita_short",false):
		return
	if verb=="pocket" and str(data.flags.get("timur_contract","")).is_empty():
		return
	if HOME.has(verb):
		var fact: Array = HOME[verb]
		marks.act(id,str(fact[0]),str(fact[1]),str(fact[2]),audience,0,entry,"brod")
	elif verb in ["blame","dodge"] and not claim.is_empty():
		var owner := str(before.resident)
		var line := "Свалил вину на соседа" if verb=="blame" else "Притворился, что звонят, когда попросили объяснений"
		marks.act("passage/claim/"+claim,"rumour",owner,line,audience,0,entry,"brod")
	elif WHERE.has(route) and data.cases.has(route):
		var job_result: Dictionary = data.cases[route]
		if int(job_result.pocket)>0 and job_result.outcome==verb:
			var owner := str(job_result.person)
			var act_title := str(Plan.STAGES.get(job,job)).to_lower()
			var caption := "Взял 5 000 ₽ из гранта за печать · "+act_title
			marks.act("passage/seal/"+route,"greed",owner,caption,audience,0,entry,str(WHERE[route]))


static func record(data: Dictionary, verb: String, proof: Dictionary) -> bool:
	if not Plan.CARDS.has(verb) or not proof.get("done",false):
		return false
	var duration := float(proof.get("time",0.))
	if duration<=.0 or not is_finite(duration):
		return false
	var book: Dictionary = data.get_or_add("hands",{})
	var previous: Dictionary = book.get(verb,{})
	var misses := int(proof.get("misses",0))
	var best_time := float(previous.get("best",INF))
	var best_misses := int(previous.get("misses",99999))
	var better := misses<best_misses or (misses==best_misses and duration<best_time)
	book[verb] = {"runs":int(previous.get("runs",0))+1,
		"best":snappedf(duration,.01) if better else best_time,"misses":misses if better else best_misses,
		"last":snappedf(duration,.01),"help":bool(proof.get("assisted",false)) if better else bool(previous.get("help",false))}
	return better
