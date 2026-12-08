extends RefCounted

const Reach := preload("res://core/interaction_reach.gd")
const PREFIX := "station_wc/"
const COST := 30
var region
var game
var story
var tickets: Dictionary
var actor: Node3D
var active_town := ""

func _init(world) -> void:
	region = world
	game = world.game
	story = world.friday
	tickets = world.shared.get_or_add("lavatory_tickets",{})

func booked(id: String) -> bool:
	return not active_town.is_empty() and id == active_town+".047"

func update() -> void:
	var town := ""
	if story.room.is_empty():
		var place := str(region.regions.settlement_at(game.player.position))
		if game.player.position.distance_to(region.point("wc_"+place))<34:
			town=place
	if town==active_town:
		return
	if is_instance_valid(actor):
		if not story.conflict.covers(active_town+".047"):
			actor.queue_free()
		actor=null
	active_town=town
	if town.is_empty() or story.conflict.incidents.unavailable(town+".047"):
		return
	var id := town+".047"
	var at: Vector3 = region.point("wc_"+town) + Vector3(1.12,0,-.75)
	at.y = region.regions.height_at(at.x,at.z)+.03
	actor = story.street_people.take_actor(id)
	if is_instance_valid(actor):
		actor.reparent(region,true)
	else:
		actor=game._actor("valentina",region,at,0)
		actor.set_meta("resident_id",id)

func spot() -> String:
	if active_town.is_empty() or not is_instance_valid(actor) or not actor.is_visible_in_tree() or story.conflict.covers(active_town+".047"):
		return ""
	var door: Vector3=region.point("wc_"+active_town)
	return PREFIX+active_town if door.distance_to(game.player.position)<2.2 and Reach.clear(game.get_world_3d(),game.player.position,door) else ""

func panel(key: String) -> bool:
	if key != spot():
		return false
	var town := active_town
	var id := town+".047"
	var name := str(story.population.people[id].name)
	game._open("wc_counter","ПРИВОКЗАЛЬНЫЙ ТУАЛЕТ",name,"«Тридцать рублей. Бумага входит. Умывальник справа».",
		[["Заплатить 30 ₽",_pay.bind(town,false)],["Попросить в долг до завтра",_pay.bind(town,true)],["Отойти",game._close]])
	return true

func _pay(town: String, credit: bool) -> void:
	if spot() != PREFIX+town:
		game._close()
		return
	var provider := town+".047"
	var now := int(story.absolute_minute)
	var paid: Dictionary=tickets.get(town,{})
	var ledger = story.campaign.ledger
	if int(paid.get("at",-100)) + 10 > now:
		game._close()
		game.hud.message("Твой билет ещё действует, умывальник свободен.")
		return
	if credit:
		var result: Dictionary = story.campaign.reputation.request_credit(town,"toilet",provider,true)
		if not result.allowed:
			var cause := str(result.get("cause",""))
			if cause.is_empty():
				cause="За прошлые обещания здесь больше не поручаются."
			game._open("wc_refusal","ОТКАЗ В ДОЛГ",str(story.population.people[provider].name),"«Деньги вперёд». "+cause,
				[["Заплатить 30 ₽",_pay.bind(town,false)],["Уйти",game._close]])
			game._save()
			return
		var contract: String=ledger.issue(provider,"hero","tab",COST,now,{"site":provider})
		if contract.is_empty():
			return
		ledger.state.contracts[contract].meeting="wc_"+town
		story.phone.advance(now)
	elif not ledger.transfer("hero",provider,COST,"lavatory_ticket"):
		game._close()
		game.hud.message("За вход просят 30 ₽.")
		return
	tickets[town]={"at":now,"provider":provider,"credit":credit}
	story.population.observe("lavatory_tab" if credit else "lavatory_paid","wc_"+town,now,[provider])
	story.hygiene.body.skin=maxf(0,float(story.hygiene.body.skin)-8)
	game._close()
	game.hud.message("Кассир записала номер и протянула билет. Умылся у крана." if credit else "Кассир оторвала билет. Умылся у крана.")
	game._save()
