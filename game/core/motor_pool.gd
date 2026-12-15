extends RefCounted

const Friends:=preload("res://vehicles/friends/catalog.gd")
const Car := preload("res://core/car.gd")
const Ledger := preload("res://sim/ledger.gd")
const HOURS := preload("res://sim/unpaid/settlement.gd")
# Park facing along the kerb. Driving off used to cut directly across
# both streams of pedestrians on the pavement.
const YARD:=Vector3(3.06,.055,203.32)
const YARD_YAW:=-.083
const OLD_YARD:=Vector3(.74,.06,203.88)
const OLD_START:=Vector3(-.43,.038,201.8)
const STATION := Vector3(0,.035,152)
const SALES_BAY := Vector3(-306,0.,283)
const PRICE := 36500
const BRAKES := 2800
const NAMES := {"sedan":"заёмная легковая", "ambulance":"служебная 03-12", "private":"синий «Спутник»"}
var vehicles := {}

func setup(game, original: Car) -> void:
	vehicles.sedan = original
	for id: String in ["ambulance","private"]:
		var vehicle := Car.new()
		vehicle.profile = "ambulance" if id == "ambulance" else "sedan"
		game.add_child(vehicle)
		vehicles[id] = vehicle
		if id == "private":
			vehicle.paint_private()
	for id:String in Friends.DRIVERS:
		var vehicle:=Car.new()
		vehicle.friend_id=id
		vehicle.name="Car_"+id
		game.add_child(vehicle)
		vehicles[id]=vehicle
	reset(game,false)

func reset(game, campaign: bool) -> void:
	game.car = vehicles.sedan
	for id: String in vehicles:
		var vehicle: Car = vehicles[id]
		vehicle.set_condition(0,false)
		vehicle.position = STATION if id == "ambulance" else (SALES_BAY if id == "private" else Car.START)
		vehicle.rotation.y = PI if id == "ambulance" else 0.0
		if Friends.DRIVERS.has(id):
			vehicle.position=Friends.DRIVERS[id][3]
			vehicle.rotation.y=Friends.DRIVERS[id][4]
			for hinge:String in ["DoorLeft","DoorRight"]:
				var door:Node3D=vehicle._model.find_child(hinge,true,false)
				if door:
					door.rotation.y=.0
		vehicle.reset_motion()
		vehicle.visible = campaign or id == "sedan"
		vehicle.collision_layer = Car.VEHICLE_LAYER if vehicle.visible else 0

func active_id(game) -> String:
	return str(vehicles.find_key(game.car))

func snapshot(game) -> Dictionary:
	var data := {"active":active_id(game)}
	for id: String in vehicles:
		if vehicles[id] != game.car:
			data[id] = vehicles[id].save_state()
	return data

func restore(game, save: Dictionary) -> void:
	var fleet: Dictionary = save.get("fleet",{})
	reset(game,save.get("friday",{}).get("campaign_mode",false))
	game.car = vehicles.get(fleet.get("active","sedan"),vehicles.sedan)
	for id: String in vehicles:
		var vehicle: Car = vehicles[id]
		if vehicle != game.car:
			vehicle.restore_state(fleet.get(id,{}))
			# Only migrate an untouched yard opening. Authored positions
			# and any cars a player actually moved keep their exact pose.
			if id=="cherry" and game.hurry and game.player.position.distance_to(OLD_YARD)<.09 and vehicle.position.distance_to(OLD_START)<.09 and absf(vehicle.speed)<.01 and int(game.dinner.state.get("infamy",{}).get("vehicles",{}).get("cherry",{}).get("times",0))==0:
				vehicle.position=Friends.DRIVERS[id][3]
				vehicle.rotation.y=Friends.DRIVERS[id][4]
				vehicle.reset_motion()
				game.player.position=YARD
				game.player.heading=YARD_YAW
				game.player.visual.rotation.y=game.player.heading
		var record := condition(game,id)
		vehicle.set_condition(int(record.get("damage",0)),bool(record.get("brakes",false)))

func place_showroom(game,landscape) -> void:
	# The rolling countryside is generated from each party's seed. Old saves
	# had one constant altitude and could put the car above or below the road.
	var vehicle:Car=vehicles.private
	var x:=SALES_BAY.x
	var z:=SALES_BAY.z
	if Vector2(vehicle.position.x-x,vehicle.position.z-z).length()>.035 or absf(vehicle.speed)>.15:
		return
	var floor_y:float=landscape.height_at(x,z)+.102
	if game.car==vehicle and game.driving and absf(vehicle.position.y-floor_y)<.15:
		return
	vehicle.position.y=floor_y
	vehicle.reset_motion()
	var p:=Vector3(landscape.height_at(x-1.,z)-landscape.height_at(x+1.,z),2.,landscape.height_at(x,z-1.)-landscape.height_at(x,z+1.))
	vehicle.set_road_plane(vehicle.global_basis.inverse()*p.normalized(),true)
	if game.car==vehicle and game.driving:
		game.player.position=vehicle.position


func condition(game,id: String) -> Dictionary:
	if id == "sedan":
		return game.dinner.state.get_or_add("vehicle_condition",{})
	return game.dinner.state.get_or_add("fleet_repairs",{}).get_or_add(id,{})

func nearest(game) -> Car:
	var best := 2.75 * 2.75
	var selected: Car
	for id: String in vehicles:
		var v: Car = vehicles[id]
		if not v.visible:
			continue
		var d := v.position.distance_squared_to(game.player.position)
		if d < best and preload("res://core/interaction_reach.gd").clear(game.get_world_3d(),game.player.position,v.position):
			best = d
			selected = v
	return selected

func enterable(game, vehicle: Car) -> bool:
	if vehicle == null:
		return false
	if not vehicle.friend_id.is_empty():
		return game.friday.active and game.friday.room.is_empty() and not game.visit_was_inside and not game.friday.conflict.active()
	if vehicle == vehicles.ambulance:
		return game.friday.active and (game.friday.campaign.progress.employed or game.dinner.state.get("issued_van",false))
	if vehicle == vehicles.private:
		return game.dinner.state.get("owns_sputnik",false)
	return game.friday.region == null or game.friday.region.can_use_car()

func impact(game, speed: float) -> String:
	var id := active_id(game)
	var record := condition(game,id)
	var old := clampi(int(record.get("damage",0)),0,100)
	var damage := mini(100,old+roundi(speed*2.4))
	record.damage = damage
	var minute := int(game.friday.absolute_minute) if game.friday.active else int(game.minutes)
	record.last_impact = minute
	game.car.set_condition(damage,record.get("brakes",false))
	var line := "Удар. Состояние кузова %d%%." % (100-damage)
	if Friends.DRIVERS.has(id) and game.friday.active and damage>old:
		var owner:String=Friends.DRIVERS[id][0]
		var cost:int=game.infamy.crash(id,owner,old,damage)
		if cost>0:
			game.friday.phone.advance(minute)
			game.keys._say(id,"Кузов   ·   +%d ₽ долга"%cost,"road_dent" if game.keys.notice_time<1. else "")
			line="Ремонт   ·   %d ₽    /    Кузов %d%%"%[game.infamy.garage_bill(id),100-damage]
	if id == "ambulance" and damage > old:
		var charge := (damage-old)*35
		var contract := Ledger.new(game.dinner.state).issue("brod_dispatch","hero","tab",charge,minute,{"site":"brod_dispatch"})
		if not contract.is_empty():
			game.friday.phone.advance(minute)
			line += " Штраф за служебную машину %d ₽. Сам ремонт отдельно." % charge
	return line

func _parked(game, stand: Vector3) -> String:
	var nearest_id := ""
	var best := 10.5 * 10.5
	for id: String in vehicles:
		var vehicle: Car = vehicles[id]
		if id == "private" and not game.dinner.state.get("owns_sputnik",false):
			continue
		var d := vehicle.position.distance_squared_to(stand)
		if vehicle.visible and d < best and absf(vehicle.speed)<.5:
			nearest_id=id
			best=d
	return nearest_id

func _at_counter(game) -> bool:
	var world = game.friday.region
	return world != null and not game.driving and world.employer_jobs.nearest()=="employer_brod" and HOURS.shop_open(int(game.friday.absolute_minute))

func panel(game, note := "") -> void:
	if not _at_counter(game):
		return
	var counter = game.episodes.scenes.unpaid
	if counter.refused("garage"):
		return
	var stand: Vector3 = game.friday.region.regions.site("employer_brod")
	var id := _parked(game,stand)
	var options := []
	var body := "Останови машину у проходной, выйди и подойди к мастеру."
	if not id.is_empty():
		var record := condition(game,id)
		var damage := int(record.get("damage",0))
		body = "%s · кузов %d%%. %s" % [str(Friends.DRIVERS[id][2] if Friends.DRIVERS.has(id) else NAMES[id]).capitalize(),100-damage,"Тормоза усилены." if record.get("brakes",false) else "Штатные тормоза."]
		if id == "ambulance" and damage > 0:
			body += " Штраф диспетчерской в стоимость ремонта не входит."
		if damage>0:
			var cost:int=game.infamy.garage_bill(id) if Friends.DRIVERS.has(id) else -1
			options.append([("Кузов · оплачено" if cost==0 else ("Выправить кузов · %d ₽" % (cost if cost>0 else damage*28+180))),service.bind(game,id,"repair")])
			if cost != 0 and counter.available("garage"):
				options.append(["Выправить и сбежать · долг %d ₽" % (cost if cost>0 else damage*28+180), service.bind(game,id,"repair",true)])
		if not record.get("brakes",false) and id=="private":
			options.append(["Установить колодки «Спуск» · %d ₽" % BRAKES,service.bind(game,id,"brakes")])
			if counter.available("garage"):
				options.append(["Поставить колодки и сбежать · долг %d ₽" % BRAKES, service.bind(game,id,"brakes",true)])
	if not game.dinner.state.get("owns_sputnik",false):
		options.append(["Купить синий «Спутник» · %d ₽" % PRICE,service.bind(game,"private","buy")])
	options.append(["Вернуться во двор",game._close])
	game._open("motor_shop","БРОДСКИЙ АВТОРЕМОНТ","У ворот мастера",body + ("\n"+note if not note.is_empty() else ""),options)

func service(game,id: String,action: String, run := false) -> void:
	if not _at_counter(game):
		return
	var counter = game.episodes.scenes.unpaid
	if counter.refused("garage") or (run and (action == "buy" or not counter.available("garage"))):
		return
	var record := condition(game,id)
	var ledger := Ledger.new(game.dinner.state)
	var cost := 0
	match action:
		"buy":
			if game.dinner.state.get("owns_sputnik",false):
				return
			cost=PRICE
		"repair","brakes":
			if _parked(game,game.friday.region.regions.site("employer_brod"))!=id:
				return
			if action=="repair" and int(record.get("damage",0))>0:
				cost=int(record.damage)*28+180
			elif action=="brakes" and id=="private" and not record.get("brakes",false):
				cost=BRAKES
	if cost<=0:
		return
	var invoice:int=game.infamy.garage_bill(id) if action=="repair" and Friends.DRIVERS.has(id) else -1
	var settled:=false
	if run:
		if invoice == 0:
			return
		var bill: String = game.infamy.car(id).bill if invoice > 0 else ""
		var order: String = counter.work(id, action, invoice if invoice > 0 else cost, bill)
		if order.is_empty():
			return
		record.erase("last_receipt")
		record.work_order = order
	elif invoice>=0:
		cost=invoice
		var vehicle:Dictionary=game.infamy.car(id)
		settled=cost==0 or ledger.repay(vehicle.bill,"hero",cost,int(game.friday.absolute_minute))==cost
		if settled:
			vehicle.condition=0
			vehicle.settled=vehicle.get("cost",0)
			game.friday.phone.advance(int(game.friday.absolute_minute))
			game.infamy.repair("scratch/"+id)
	else:
		settled=ledger.transfer("hero","brod_garage",cost,"garage_"+action)
	if not run and not settled:
		panel(game,"Мастер вернул терминал. На счёте не хватает денег.")
		return
	match action:
		"buy": game.dinner.state.owns_sputnik=true
		"repair": record.damage=0
		"brakes": record.brakes=true
	vehicles[id].set_condition(record.get("damage",0),record.get("brakes",false))
	if run:
		counter.begin()
		return
	if cost == 0:
		game._save()
		panel(game,"Счёт уже погашен. Кузов выправлен, второй раз платить не надо.")
		return
	record.last_receipt={"service":action,"paid":cost,"minute":int(game.friday.absolute_minute)}
	game.sound.effect("terminal")
	game._save()
	panel(game,"Ключи у тебя. Машина стоит справа от ворот." if action=="buy" else "Мастер отдал чек на %d ₽." % cost)
