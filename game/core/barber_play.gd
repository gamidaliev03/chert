extends RefCounted

const Station := preload("res://art/barber/station.gd")
const Look := preload("res://art/barber/hero_groom.gd")
const Reach := preload("res://core/interaction_reach.gd")
const PREFIX := "retail/yar/barber"
const OPTIONS := {
	"buzz": {"label": "Под машинку", "price": 350, "minutes": 12},
	"polka": {"label": "Полька с пробором", "price": 650, "minutes": 22}
}


class Hours:
	extends RefCounted

	func is_open(_venue: String, minute: int) -> bool:
		var day_min := posmod(minute, 1440)
		return day_min >= 540 and day_min < 1200


var manager: WeakRef
var station: Station
var employee: Node3D
var state: Dictionary
var clerk: String
var calendar := Hours.new()


func _init(trade) -> void:
	manager = weakref(trade)
	state = trade.game.dinner.state.get_or_add("grooming", {})
	state.get_or_add("cut", "original")
	state.get_or_add("cap", true)
	state.get_or_add("seat", false)
	state.get_or_add("revision", 0)
	var pop = trade.story.population
	clerk = str(state.get("barber", ""))
	if not pop.people.has(clerk):
		for candidate: String in ["yar.197", "yar.198", "yar.196", "yar.195"]:
			if pop.people.has(candidate) and not pop.venue_duties.has(candidate):
				clerk = candidate
				break
		state.barber = clerk
	if pop.people.has(clerk):
		trade.story.campaign.ledger.state.wallets.get_or_add(clerk, int(pop.people[clerk].wallet))
		pop.assign_venue_host(
			clerk, Station.SITE, pop.people[clerk].name, "Мастер мужского зала «Вихор»", calendar
		)


func sync() -> void:
	var trade = manager.get_ref()
	if trade.active_town != "yar":
		return
	if not is_instance_valid(station):
		station = trade.region.get_tree().get_first_node_in_group("yar_barber_station") as Station
		if station == null:
			return
	if is_open() and not is_instance_valid(employee) and not clerk.is_empty():
		employee = trade.story.street_people.create_resident(trade.story.population.people[clerk])
		employee.call("hold", "")
		employee.reparent(station, false)
		employee.position = Station.WORKER
		employee.look_at(station.to_global(Station.SEAT), Vector3.UP, true)
		employee.rotation = Vector3(0, employee.rotation.y + PI, 0)
	elif not is_open() and is_instance_valid(employee):
		employee.hide()
		employee.queue_free()
		employee = null
	if state.seat and not is_sitting():
		state.seat = false
	elif is_sitting() and station.view == null:
		_pose()
		station.reflect()


func clear() -> void:
	if is_instance_valid(employee):
		employee.hide()
		employee.queue_free()
	employee = null
	if is_instance_valid(station):
		station.clear_mirror()
	station = null


func is_open() -> bool:
	return calendar.is_open(Station.SITE, int(manager.get_ref().story.absolute_minute))


func is_sitting() -> bool:
	if not bool(state.seat) or not is_instance_valid(station):
		return false
	var hero = manager.get_ref().game.player
	return hero.seated and hero.position.distance_squared_to(station.to_global(Station.SEAT)) < .4


func spot() -> String:
	var trade = manager.get_ref()
	if trade.active_town != "yar" or not is_instance_valid(station) or trade.game.driving:
		return ""
	if is_sitting():
		return PREFIX
	var at: Vector3 = trade.game.player.position
	for approach: Vector3 in [Station.VISITOR, Station.SEAT + Vector3(.89, 0, -.10)]:
		var entry := station.to_global(approach)
		if (
			at.distance_squared_to(entry) < 1.12 * 1.12
			and Reach.clear(trade.game.get_world_3d(), at, entry)
		):
			return PREFIX
	return ""


func prompt() -> String:
	return "E   ·   У зеркала / встать" if is_sitting() else "E   ·   Кресло парикмахера"


func panel() -> bool:
	if spot() != PREFIX:
		return false
	var trade = manager.get_ref()
	var g = trade.game
	var title := str(trade.story.population.people.get(clerk, {}).get("name", "Мастер"))
	if not is_sitting():
		if not is_open():
			g._open(
				"barber",
				"ВИХОР",
				"Мужской зал",
				"На дверях расписание: с 09:00 до 20:00.",
				[["Отойти", g._close]]
			)
		else:
			var welcome := "Садись к зеркалу."
			if OPTIONS.has(str(state.cut)):
				welcome = "Помню тебя. В прошлый раз делали «%s»." % OPTIONS[state.cut].label
			var offer := welcome + " Под машинку — 350 ₽, полька с пробором — 650 ₽."
			g._open("barber", "ВИХОР", title, offer, [["Сесть в кресло", _sit], ["Отойти", g._close]])
		return true
	var revision := int(state.revision)
	var rows: Array = []
	if is_open():
		for id: String in OPTIONS:
			if state.cut != id:
				rows.append(
					["%s · %d ₽" % [OPTIONS[id].label, OPTIONS[id].price], _cut.bind(id, revision)]
				)
	rows.append(["Надеть кепку" if not state.cap else "Снять кепку", toggle_cap])
	rows.append(["Посмотреть в зеркало", _mirror])
	rows.append(["Встать", _stand])
	var saved: String = OPTIONS.get(state.cut, {}).get("label", "Как отросло")
	g._open(
		"barber_chair",
		"МУЖСКОЙ ЗАЛ",
		title,
		(
			"Твоя стрижка — %s. В кошельке %d ₽."
			% [saved, trade.story.campaign.ledger.balance("hero")]
		),
		rows
	)
	return true


func _pose() -> void:
	var g = manager.get_ref().game
	g.player.position = station.to_global(Station.SEAT)
	g.player.heading = 0.
	g.player.visual.rotation.y = 0.
	g.player.visual.call("pose", 0., true, 0.)
	Look.apply(g.player.visual, state)


func _sit() -> void:
	if spot() != PREFIX or not is_open() or is_sitting():
		return
	var g = manager.get_ref().game
	g.player.stop()
	g.player.set_crouched(false)
	g.player.seated = true
	state.seat = true
	_pose()
	g._close()
	frame_camera(g.camera)
	station.reflect()
	g._save()


func frame_camera(cam: Camera3D) -> bool:
	if not is_sitting():
		return false
	cam.global_position = station.to_global(Vector3(-.75, 1.55, .24))
	cam.look_at(station.to_global(Vector3(-1.90, 1.23, -1.39)))
	return true


func _cut(id: String, revision: int) -> void:
	if (
		not is_sitting()
		or not is_open()
		or not OPTIONS.has(id)
		or state.cut == id
		or int(state.revision) != revision
	):
		return
	var trade = manager.get_ref()
	var g = trade.game
	var item: Dictionary = OPTIONS[id]
	if not trade.story.campaign.ledger.transfer(
		"hero", clerk, int(item.price), "haircut_%d_%s" % [revision + 1, id]
	):
		g.hud.message("На стрижку не хватает денег.")
		g._close()
		return
	state.cut = id
	state.cap = false
	state.revision = revision + 1
	Look.apply(g.player.visual, state)
	trade.story.population.observe(
		"barber_haircut",
		Station.SITE,
		int(trade.story.absolute_minute),
		[clerk],
		{"cut": id, "receipt": trade.story.campaign.ledger.state.transfers.size()}
	)
	trade.story.absolute_minute += float(item.minutes)
	trade.story.advance(0.)
	g._close()
	g.sound.effect("barber_clip")
	if is_sitting():
		station.reflect()
		frame_camera(g.camera)
		g.hud.message("Готово. " + str(item.label) + ". Кепка снята. E — зеркало, кепка или выход.")
	g._save()


func toggle_cap() -> void:
	if not is_sitting():
		return
	var g = manager.get_ref().game
	state.cap = not state.cap
	Look.apply(g.player.visual, state)
	g._close()
	station.reflect()
	frame_camera(g.camera)
	g._save()


func _mirror() -> void:
	if not is_sitting():
		return
	var g = manager.get_ref().game
	g._close()
	frame_camera(g.camera)
	station.reflect()


func _stand() -> void:
	if not is_sitting():
		return
	var g = manager.get_ref().game
	var at := station.to_global(Station.VISITOR)
	var free := PhysicsShapeQueryParameters3D.new()
	free.shape = g.player.capsule
	free.collision_mask = 5
	free.transform.origin = at + Vector3.UP * .88
	if not g.get_world_3d().direct_space_state.intersect_shape(free, 1).is_empty():
		g.hud.message("У кресла тесно. Попробуй встать ещё раз.")
		return
	g.player.seated = false
	state.seat = false
	g.player.position = at
	g.player.stop()
	g.player.heading = PI
	g.player.visual.rotation.y = PI
	g.reset_camera = true
	station.clear_mirror()
	g._close()
	g._save()
