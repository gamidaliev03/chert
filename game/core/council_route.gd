extends RefCounted
## Six real appointments. No journal entry can start an episode. Every
## invitation is checked twice, including a clear line from the player's feet
## to the actual speaker. The scene's receipt has already paid the ledger.
const Journal := preload("res://sim/council/journal.gd")
const Reach := preload("res://core/interaction_reach.gd")
const Citizen := preload("res://core/council/player.gd")
const Crest := preload("res://core/council/crest.gd")
const K := preload("res://core/council/kit.gd")
const B := K.B
const PREFIX := "council/"
const MEET := {
	"chair":{"who":"smetanin","at":Vector3(4.04,.0,-1.26),"stop":"brod_sadovaya","yaw":1.51,
		"where":"Ярмарка","spot":"на аллее между полосатыми палатками","call":"hall_meet",
		"sign":"ВЫЕЗДНОЙ ПРИЁМ","invitation":"Кресло освободилось. Надо докатить."},
	"roofs":{"who":"valentina","at":Vector3(-4.56,.0,-.65),"stop":"brod_station","yaw":-2.56,
		"where":"Старые дворы","spot":"на дорожке между домами, с зонтом","call":"hall_yard",
		"sign":"ТЕЧЁТ КРЫША","invitation":"У нас в спальне теперь кухня. Туда кастрюли переставили."},
	"flash":{"who":"olya","at":Vector3(.88,.0,5.09),"stop":"brod_market","yaw":.81,
		"where":"Стоянка такси","spot":"на тротуаре у рынка, южнее таксистов","call":"hall_camera",
		"sign":"СЪЁМКА","invitation":"Три кадра. Хорошо подумай, кого поставишь рядом с унитазом."},
	"race":{"who":"smetanin","at":Vector3(4.78,.0,2.16),"stop":"bereg_station","yaw":-2.39,
		"where":"Мэрия Куниса","spot":"справа от крыльца, с красной бабочкой","call":"hall_challenge",
		"sign":"МЭРСКИЙ ЗАЕЗД","invitation":"Выборы пройдут в три поворота. Подпись на финише."},
	"shift":{"who":"clerk","at":Vector3(5.31,.0,-.41),"stop":"brod_station","yaw":1.86,
		"where":"Круглая площадь","spot":"в восточной части площади, у красной приёмной","call":"",
		"sign":"ПРИЁМНАЯ","invitation":"Звонки идут с утра. Откройте мост хоть кому-нибудь."},
	"square":{"who":"olya","at":Vector3(-4.58,.0,.27),"stop":"brod_station","yaw":-1.4,
		"where":"Круглая площадь","spot":"на западной дорожке, у прямого эфира","call":"hall_hail",
		"sign":"ПРЯМОЙ ЭФИР","invitation":"Зуев, выходи. Сегодня вопросы задаёт двор."}
}
const PEOPLE := {
	"smetanin":["Сметанин","Аркадий Палыч Сметанин",55,"receipt"],
	"valentina":["Мама","Валентина",52,""],
	"olya":["Оля","Оля",26,"phone"],
	"clerk":["Секретарь","Галина Борисовна",45,"dossier"],
	"runner":["Курьер","Борис Тарасов",29,"receipt"]
}
const SPACE := 1 | 2 | 4 | 8
const RANGE := 2.23
const VISIT := PREFIX+"visit/"
const QUEUE := {
	"bus":["driver_kostya","bus","ДАЙТЕ РЕЙС","Мой автобус уехал на парад. Пассажиры пока идут пешком."],
	"cross":["ambulance_chief","cross","ВЕРНИТЕ СКОРУЮ","С мигалкой на парад? Нам в больницу нечем доехать."],
	"home":["valentina","home","ГДЕ БРИГАДА?","Тём, мне бы один грузовик. С флажками я сама разберусь."]
}
var game
var actors: Dictionary = {}
var visitors: Dictionary = {}
var _public_stamp := ""
var _paint: ShaderMaterial
var _stamp := ""
var _cached := {}
var _search := .0
var _last_at := Vector3.INF
var _elapsed := .0
var _calls := {}
var _token := 0
var _running := ""
var _cooldown := .0
var _last := {}


func _init(owner) -> void:
	game = owner


func _ready() -> bool:
	if game.infamy==null or not is_instance_valid(game.friday) or not game.friday.active:
		return false
	return is_instance_valid(game.friday.region) and game.friday.campaign!=null \
		and game.friday.campaign.progress.intro=="passed"


func _record() -> Dictionary:
	if game.infamy==null:
		return {}
	var value: Variant = game.infamy.book.story.get(Journal.FIELD,{})
	return value if value is Dictionary else {}


func _writable() -> Dictionary:
	var record := _record()
	game.infamy.book.story[Journal.FIELD] = record
	return record


func _view(fresh := false) -> Dictionary:
	if not _ready():
		return {}
	var rep = game.infamy
	var mark := "%s:%d:%d:%d:%d"%[rep.get_instance_id(),int(_record().get("forms",0)),
		rep.book.acts.size(),rep.state.contracts.size(),rep.now()]
	if fresh or _stamp!=mark:
		_cached = Journal.status(rep)
		_stamp = mark
	return _cached


func _unlocked(key: String) -> bool:
	var done: Dictionary = _record().get("done",{})
	for stage: String in Journal.STEPS:
		if not done.has(stage):
			return key==stage or stage=="square" and key=="shift"
	return key in ["shift","square"]


func _selected() -> String:
	var record := _record()
	var requested := str(record.get("pin",""))
	if not requested.is_empty() and _unlocked(requested):
		return requested
	var done: Dictionary = record.get("done",{})
	for key: String in Journal.STEPS:
		if not done.has(key):
			return key
	return str(_view().get("key","shift"))


func _tracked() -> bool:
	return _ready() and not str(_record().get("pin","")).is_empty()


func _address(key: String) -> Dictionary:
	return {"site":str(Journal.BRIEF[key][1]),"name":str(MEET[key].where),"stop":str(MEET[key].stop)}


func _point(key: String) -> Vector3:
	var actor: Citizen = actors.get(key,{}).get("actor")
	if is_instance_valid(actor) and actor.is_visible_in_tree():
		return actor.global_position
	var world = game.friday.region
	var point: Vector3 = world.point(str(Journal.BRIEF[key][1]))
	if not point.is_finite():
		return Vector3.INF
	return world.serial.nav.ground(point+Vector3(MEET[key].at))


func _speaker(key: String) -> String:
	return str(actors.get(key,{}).get("who",MEET[key].who))


func _name(key: String) -> String:
	return str(PEOPLE[_speaker(key)][0])


func _block() -> String:
	if not _ready():
		return "Сначала закончи смену"
	if game.episodes.active() or game.mode not in ["play","modal"]:
		return "Сначала закончи дело"
	if game.driving or game.player.seated:
		return "Подойди пешком"
	if not game.friday.room.is_empty() or game.visit_was_inside:
		return "Выйди на улицу"
	var pending := str(game.infamy.book.story.get("court",{}).get("current",{}).get("phase",""))
	if game.road.live() or pending in ["scene","pursuit","court","zone"] \
			or game.friday.conflict.active() or game.friday.conflict.serving_sentence():
		return "Сначала разберись с патрулём"
	if not game.patrol.chase.is_empty():
		return "Взыскатели идут за тобой"
	var tv: Dictionary = game.infamy.book.story.get("landing",{}).get("items",{}).get("tv",{})
	if game.porch.carried() or game.porch.busy() or game.player.carrying_set or tv.get("place","")=="hands":
		return "Сначала пристрой телевизор"
	var world = game.friday.region
	if world.in_transit() or world.rotor.riding():
		return "Сначала выйди из транспорта"
	if world.serial.prop() in ["parcel","crew_bag","star"]:
		return "Сначала отнеси груз"
	if world.leisure.fishing or world.lost.inspecting_yard or game.street_games.active():
		return "Сначала закончи дело"
	for id: String in world.pursuit.cast:
		if world.pursuit.tracks.get(id,{}).get("mode","") in ["pursue","caught"]:
			return "С тобой хотят рассчитаться"
	return ""


func _near(key: String) -> bool:
	if not actors.has(key):
		return false
	var actor: Citizen = actors[key].actor
	if not is_instance_valid(actor) or not actor.is_visible_in_tree() or actor.is_queued_for_deletion():
		return false
	var pos: Vector3 = game.player.global_position
	return pos.distance_squared_to(actor.global_position)<RANGE*RANGE and \
		absf(pos.y-actor.global_position.y)<1.09 and Reach.clear(game.get_world_3d(),pos,actor.global_position)


func spot() -> String:
	if actors.is_empty() or _cooldown>.0 or game.mode!="play":
		return ""
	for key: String in actors:
		if _near(key) and _unlocked(key) and _block().is_empty():
			return PREFIX+key
	for booth: String in visitors:
		if _close_enough(booth) and _block().is_empty():
			return VISIT+booth
	return ""


func prompt(id: String) -> String:
	if id.begins_with(VISIT):
		var visitor: Dictionary = visitors.get(id.trim_prefix(VISIT),{})
		if visitor.is_empty():
			return ""
		var invite := "Расписка" if int(visitor.info.amount)>0 else "Послушать"
		return "E   ·   %s   /   %s"%[str(visitor.info.name),invite]
	var key := id.trim_prefix(PREFIX)
	if not id.begins_with(PREFIX) or not MEET.has(key):
		return ""
	return "E   ·   %s   /   %s"%[_name(key),str(Journal.BRIEF[key][0])]


func interact(id: String) -> bool:
	if id.begins_with(VISIT):
		return _talk_to(id.trim_prefix(VISIT))
	if not id.begins_with(PREFIX):
		return false
	var key := id.trim_prefix(PREFIX)
	if not MEET.has(key) or not _ready() or not _unlocked(key):
		return false
	if not _near(key) or _cooldown>.0 or game.mode!="play":
		return false
	var block := _block()
	if not block.is_empty():
		game.hud.message(block)
		return false
	_token += 1
	_running = key
	var options := {"key":key,"easy":bool(_record().get("assist",false))}
	if not game.episodes.open("council",_settle.bind(_token),options):
		_running = ""
		return false
	return true


# Never borrow a resident already walking with the player, confronting a
# debtor, or busy in another chapter. Deliver the same invitation by hand.
func _elsewhere(who: String) -> bool:
	var story = game.friday
	var world = story.region
	if world.serial.cast.cast.has(who) or world.pursuit.cast.has(who):
		return true
	if story.conflict.incidents.unavailable(who) or story.conflict.covers(who):
		return true
	if story.street_people!=null:
		if story.street_people.actors.has(who) or story.street_people._reserved.has(who):
			return true
	return false


func _floor(at: Vector3) -> Vector3:
	var probe := PhysicsRayQueryParameters3D.create(at+Vector3.UP*1.08,at-Vector3.UP*1.19,1)
	probe.hit_from_inside = true
	var hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(probe)
	if hit.is_empty() or float(hit.normal.y)<.84 or absf(at.y-hit.position.y)>.49:
		return Vector3.INF
	var ground: Vector3 = hit.position
	var plaza: Vector3 = game.friday.region.point("brod_plaza")
	if plaza.is_finite() and plaza.distance_squared_to(ground)<11.7*11.7:
		# The raised circular paving is a visual layer on top of the
		# terrain. At the western footpath the real collider sits higher.
		ground.y = maxf(ground.y,plaza.y+.092)
	return ground+Vector3.UP*.013


func _free(at: Vector3, radius := .375, height := 1.89) -> bool:
	if not at.is_finite():
		return false
	var hull := CapsuleShape3D.new()
	hull.radius = radius
	hull.height = height
	var test := PhysicsShapeQueryParameters3D.new()
	test.shape = hull
	test.collision_mask = SPACE
	test.transform = Transform3D(Basis.IDENTITY,at+Vector3.UP*(height*.5+.064))
	return game.get_world_3d().direct_space_state.intersect_shape(test,1).is_empty()


func _foot(key: String) -> Vector3:
	var anchor := _point(key)
	if not anchor.is_finite():
		return Vector3.INF
	var offset: Vector3 = MEET[key].at
	var side := offset.normalized().rotated(Vector3.UP,PI*.5)
	var world: World3D = game.get_world_3d()
	for delta: Vector2 in [Vector2.ZERO,Vector2(1,0),Vector2(-1,0),Vector2(.75,.91),
			Vector2(-.75,.91),Vector2(1.83,.24),Vector2(-1.83,.24),Vector2(1.8,1.69),Vector2(-1.8,1.69)]:
		var spot := _floor(anchor+side*delta.x+offset.normalized()*delta.y)
		var ceiling := 2.38 if key=="roofs" else 1.92
		if not _free(spot,.408,ceiling) or not Reach.clear(world,spot,anchor):
			continue
		var exits := 0
		for j in 6:
			var walk := _floor(spot+Vector3.FORWARD.rotated(Vector3.UP,float(j)*PI/3.)*1.27)
			if _free(walk,.327) and Reach.clear(world,spot,walk):
				exits += 1
			if exits==2:
				return spot
	# Wait for the stream and try again on the next scan. No floating
	# fallback on a roof or inside a car, even on a newly loaded save.
	return Vector3.INF


func _post(key: String, spot: Vector3, yaw: float) -> StaticBody3D:
	var point := Vector3.INF
	for lateral: float in [1.24,-1.24,1.67,-1.67]:
		var delta := Vector3(lateral,.0,.32).rotated(Vector3.UP,yaw)
		var where := _floor(spot+delta)
		if _free(where,.45,2.47) and Reach.clear(game.get_world_3d(),where,spot):
			point = where
			break
	if not point.is_finite():
		return null
	var post := StaticBody3D.new()
	post.name = ("Пропуск "+str(MEET[key].sign)).validate_node_name()
	game.friday.region.add_child(post)
	post.global_position = point
	post.rotation.y = yaw
	post.collision_layer = 8
	post.collision_mask = 0
	var leg := CollisionShape3D.new()
	var pole := CylinderShape3D.new()
	pole.radius = .159
	pole.height = 2.23
	leg.shape = pole
	leg.position.y = 1.14
	post.add_child(leg)
	var b := B.new()
	var base := K.RED if key in ["shift","roofs"] else (K.PLUM if key in ["race","chair"] else K.TEAL)
	b.rod(Vector3.ZERO,Vector3.UP*.16,.279,K.INK,B.METAL,16,.196)
	b.rod(Vector3.UP*.15,Vector3.UP*.18,.201,K.GOLD,B.METAL,16)
	b.rod(Vector3.UP*.16,Vector3.UP*2.74,.037,K.INK,B.METAL,9)
	b.rod(Vector3.UP*1.77,Vector3.UP*1.87,.059,K.GOLD,B.METAL,9)
	b.box(Vector3(.0,2.08,.0),Vector3(1.17,.411,.098),B.METAL,K.GOLD)
	for face: float in [-1.,1.]:
		b.box(Vector3(.0,2.08,.056*face),Vector3(1.102,.354,.032),B.SOLID,base.darkened(.14))
		b.sign_text(post,Vector3(.0,2.058,.078*face),str(MEET[key].sign),.079,K.PAPER,
			PI if face<.0 else .0)
		b.rod(Vector3(.0,2.43,.038*face),Vector3(.0,2.43,.071*face),.184,K.AMBER,B.METAL,18)
		b.rod(Vector3(.0,2.43,.073*face),Vector3(.0,2.43,.083*face),.16,K.PLUM,B.CLOTH,18)
		K.key(b,Vector3(.0,2.452,.113*face),.173,K.LIGHT)
	for i in 3:
		b.oval(Vector3(.0,1.56-i*.153,.0),Vector3(.075,.058,.075),K.LIGHT,B.BULB)
	b.rod(Vector3.UP*2.73,Vector3(.0,2.77,-.432),.035,K.INK,B.METAL,8)
	b.rod(Vector3(.0,2.71,-.413),Vector3(.0,2.779,-.413),.158,K.GILT,B.METAL,11,.067)
	b.oval(Vector3(.0,2.685,-.413),Vector3(.105,.054,.105),K.LIGHT,B.BULB,8)
	b.finish(post,_paint)
	var lamp := OmniLight3D.new()
	lamp.name = "Lamp"
	lamp.light_color = Color("#ffdfaa")
	lamp.shadow_enabled = false
	lamp.omni_range = 4.17
	lamp.omni_attenuation = 1.27
	lamp.position = Vector3(.0,2.574,-.42)
	lamp.hide()
	post.add_child(lamp)
	return post


func _folder(guest: Citizen) -> Node3D:
	# A red file with the city seal and two loose applications. Its origin
	# is the right thumb on the bound edge, not the centre of the cover.
	var file := K.node(guest,Vector3.ZERO,"Заявки на сегодня")
	var b := B.new()
	b.box(Vector3(-.115,.026,.0),Vector3(.214,.294,.028),B.SOLID,K.PAPER)
	for side: float in [-1.,1.]:
		b.box(Vector3(-.115,.026,side*.017),Vector3(.225,.306,.008),B.CLOTH,K.RED.darkened(.21))
	b.box(Vector3(-.003,.026,.0),Vector3(.012,.306,.042),B.CLOTH,K.RED)
	b.box(Vector3(-.095,.157,.0),Vector3(.159,.09,.003),B.SOLID,K.PAPER)
	b.box(Vector3(-.062,.155,.006),Vector3(.045,.105,.003),B.SOLID,K.GOLD)
	b.rod(Vector3(-.115,.051,-.021),Vector3(-.115,.051,-.024),.057,K.GOLD,B.METAL,14)
	b.rod(Vector3(-.115,.051,-.024),Vector3(-.115,.051,-.027),.049,K.RED,B.CLOTH,14)
	K.key(b,Vector3(-.115,.057,-.034),.057,K.LIGHT)
	for i in 2:
		b.box(Vector3(-.115,-.044-.019*i,-.024),Vector3(.104-.032*i,.008,.003),B.SOLID,K.GOLD)
	b.finish(file,_paint)
	return file


func _place(key: String) -> void:
	var at := _foot(key)
	if not at.is_finite():
		return
	var who := str(MEET[key].who)
	if _elsewhere(who):
		who = "runner"
	var person: Array = PEOPLE[who]
	var face: Dictionary = game.friday.population.current_profile(who)
	var guest := Citizen.new()
	game.friday.region.add_child(guest)
	if not _paint:
		_paint = K.Paint.frontage()
	var profile := {"id":who,"name":person[1],"real_name":str(face.get("name",person[1])),
		"age":int(face.get("age",person[2]))}
	guest.cast(profile,_paint,{})
	guest.global_position = at
	guest.rotation.y = float(MEET[key].yaw)
	var file: Node3D
	if who=="clerk":
		file = _folder(guest)
		file.hide()
	else:
		guest.hold(person[3])
	guest.set_person_solid(true)
	guest.set_meta("resident_id",who)
	if who=="valentina":
		guest.shelter(true,true,Color("#e48639"))
	guest.pose(.0,false,.23)
	var stand := _post(key,at,guest.rotation.y)
	actors[key] = {"actor":guest,"post":stand,"who":who,"prop":str(person[3]),"near":false,"file":file,
		"lamp":stand.get_node("Lamp") if stand else null,"wave":.0,"step":.0,"next":.0,"film":.0}


func _retire(key: String) -> void:
	if not actors.has(key):
		return
	for part in ["actor","post"]:
		var instance = actors[key][part]
		if not is_instance_valid(instance):
			continue
		if instance==game.sound.lip_actor:
			game.sound.hush()
		instance.hide()
		instance.collision_layer = 0
		instance.queue_free()
	actors.erase(key)


func _scan(here: Vector3) -> void:
	for key: String in actors.keys():
		var row: Dictionary = actors[key]
		if not _unlocked(key) or not is_instance_valid(row.actor) \
				or here.distance_squared_to(row.actor.global_position)>58.*58. or _elsewhere(row.who):
			_retire(key)
	var todo := ["shift","square"] if _unlocked("square") else [_selected()]
	for key: String in todo:
		if not actors.has(key) and here.distance_squared_to(_point(key))<48.*48.:
			_place(key)
	_reception(here)


func _act(key: String, row: Dictionary, here: Vector3, dt: float) -> void:
	var actor: Citizen = row.actor
	row.step = float(row.step)+dt
	if _elapsed<float(row.next):
		return
	dt = float(row.step)
	row.step = .0
	var rel := here-actor.global_position
	var dist := rel.length()
	row.next = _elapsed+(.089 if dist>24. else (.039 if dist>13. else .0))
	if is_instance_valid(row.lamp):
		var sunlight := K.Paint.daylight(float(game.minutes)/60.)
		var level := (1.-smoothstep(.12,.70,sunlight))*(1.-smoothstep(17.,28.,dist))
		row.lamp.visible = level>.008
		row.lamp.light_energy = level*1.35
	var nearby := dist<9.5 and absf(rel.y)<2.4
	var target := float(MEET[key].yaw)
	if nearby and dist>.4:
		actor.glance(here+Vector3.UP*1.51)
		target = atan2(-rel.x,-rel.z)
	elif actor.has_meta("look_at_point"):
		actor.remove_meta("look_at_point")
	actor.rotation.y = rotate_toward(actor.rotation.y,target,dt*2.94)
	if dist<6.8 and not row.near and Reach.clear(game.get_world_3d(),here,actor.global_position):
		row.near = true
		actor.gesture("nod" if row.who in ["valentina","olya"] else "wave")
		var clip := str(MEET[key].call)
		if row.who==MEET[key].who and _elapsed>=float(_calls.get(key,.0)) and game.sound.line_id.is_empty() \
				and not clip.is_empty() and _block().is_empty():
			game.sound.dialogue(clip,actor)
			_calls[key] = _elapsed+42.
		elif row.who=="runner":
			game.hud.message("Курьер   ·   %s передаёт приглашение"%str(PEOPLE[MEET[key].who][0]))
		row.wave = _elapsed+6.
	if dist>12.5:
		row.near = false
	if row.who=="olya":
		var amount := 1. if nearby or sin(_elapsed*.89)>.2 else .0
		row.film = move_toward(float(row.film),amount,dt*2.76)
		actor.set_meta("street_response",{"move":"film","time":_elapsed,"weight":row.film})
	elif row.near and _elapsed>float(row.wave):
		actor.gesture("nod" if dist<3. or row.who=="valentina" else "wave")
		row.wave = _elapsed+6.7
	actor.pose(.0,false,dt)
	if is_instance_valid(row.file):
		var file: Node3D = row.file
		var lean := (1.-smoothstep(2.17,5.8,dist))*(.56+.44*sin(_elapsed*2.8))
		actor._grasp(1.,.46+lean*.20,1.62+lean*.038,.13,.083)
		actor._sync()
		file.rotation = Vector3(.24+.21*lean,-.25+.1*lean,.146)
		file.global_position = actor.palm()
		file.show()


func update(delta: float) -> void:
	if not _ready() or not game.friday.room.is_empty() or game.visit_was_inside:
		for key: String in actors.keys():
			_retire(key)
		_clear_reception()
		_search = .0
		return
	if game.mode!="play":
		return
	_elapsed += delta
	_cooldown = maxf(.0,_cooldown-delta)
	_search -= delta
	var here: Vector3 = game.player.global_position
	if _search<=.0 or here.distance_squared_to(_last_at)>12.*12.:
		_search = .31
		_last_at = here
		_scan(here)
	for key: String in actors:
		if is_instance_valid(actors[key].actor):
			_act(key,actors[key],here,delta)
	for row: Dictionary in visitors.values():
		if is_instance_valid(row.actor):
			_petition(row,here,delta)


func stop() -> void:
	if _running!="" and game.episodes.key=="council":
		game.episodes.stop()
	_token += 1
	_running = ""
	for key: String in actors.keys():
		_retire(key)
	_clear_reception()
	_paint = null
	_stamp = ""
	_cached.clear()
	_last_at = Vector3.INF
	_search = .0
	_elapsed = .0
	_calls.clear()
	_cooldown = .0
	_last.clear()


# Suburban services and transfers come from the live timetable. Changing
# jobs only unpins the route. Nobody sells or cancels a ticket on this page.
func _leg(key: String) -> Dictionary:
	var route = game.friday.region.serial.nav
	return route.next_stop(_address(key),true)


func _corner(key: String, here: Vector3, stop: Dictionary) -> Dictionary:
	if game.driving or stop.has("riding"):
		return {}
	# Between the shopping gallery and the arcade in Kunis there is one
	# unbroken lane running north. Reach it from the clear gap by the bus.
	var hall: Vector3 = game.friday.region.point("kunis_hall")
	if hall.is_finite() and here.distance_squared_to(hall)<75.*75.:
		var d := here-hall
		if key=="race" and stop.is_empty():
			if d.x>28. and d.z>17.7:
				return {"name":"К переулку","at":hall+Vector3(30.5,.0,15.82)}
			if d.x>10.3:
				return {"name":"За галерею","at":hall+Vector3(9.02,.0,15.82)}
			if d.z>6.45:
				return {"name":"К мэрии","at":hall+Vector3(9.02,.0,4.66)}
		elif stop.get("from","")=="bereg_station":
			if d.x<13. and d.z<14.38:
				return {"name":"Вдоль галереи","at":hall+Vector3(9.02,.0,15.82)}
			if d.x<29. and d.z>10.1:
				return {"name":"К автобусу","at":hall+Vector3(30.5,.0,15.82)}
	if not stop.is_empty() or absf(here.x)>126. or here.z<10. or here.z>290.:
		return {}
	# The old courts have a through street west of Sadovaya. Cutting the
	# corner diagonally would lead through the fenced sports ground.
	if key=="roofs":
		if here.z>205. and here.x> -47.1:
			return {"name":"Южный проезд","at":Vector3(-48.65,.0,237.85)}
		if here.z>94. and here.x> -57.2:
			return {"name":"Вдоль дворов","at":Vector3(-48.65,.0,92.4)}
		if here.x> -76.7 and here.z>68. and here.z<112.:
			return {"name":"Мимо будки","at":Vector3(-78.44,.0,90.4)}
	if key=="flash" and here.z<114.:
		if here.x< -18.4:
			return {"name":"К переходу","at":Vector3(-16.75,.0,46.9)}
		if here.x<.86:
			return {"name":"К лавке","at":Vector3(2.42,.0,46.9)}
	if key in ["shift","square"] and here.z<69. and here.x> -47.1:
		if here.x> -3. and here.z<45.53:
			return {"name":"За остановку","at":Vector3(2.42,.0,47.18)}
		return {"name":"К Старым дворам","at":Vector3(-48.63,.0,46.62)}
	return {}


func marker() -> Dictionary:
	if not _tracked() or not game.friday.room.is_empty():
		return {}
	var key := _selected()
	var hop := _leg(key)
	var turn := _corner(key,game.player.global_position,hop)
	if not turn.is_empty():
		return turn
	if not hop.is_empty():
		return hop
	var at := _point(key)
	if not at.is_finite():
		return {}
	return {"name":"%s · %s"%[_name(key),MEET[key].where],"at":at}


func objective() -> String:
	if not _tracked():
		return ""
	if not game.friday.room.is_empty():
		return "Выйди на улицу"
	var key := _selected()
	if _near(key):
		var reason := _block()
		if reason!="":
			return reason
		return "%s · %s"%[_name(key),Journal.BRIEF[key][0]]
	var route = game.friday.region.serial.nav
	var instruction := str(route.instruction(_address(key),true))
	if not instruction.is_empty():
		return instruction
	return "%s · %s"%[_name(key),str(MEET[key].where)]


func chapter_label() -> String:
	if not _tracked():
		return ""
	var key := _selected()
	if _record().get("done",{}).has("square"):
		return "Мэрия   ·   "+("Прямой эфир" if key=="square" else "Приёмная")
	return "Мэрия %d/%d   ·   %s"%[Journal.STEPS.find(key)+1,Journal.STEPS.size(),Journal.BRIEF[key][0]]


func chapter_fraction() -> float:
	if not _tracked():
		return -1.
	if _record().get("done",{}).has("square"):
		return 1.
	return (Journal.STEPS.find(_selected())+.5)/float(Journal.STEPS.size())


func chapter_status() -> String:
	if not _tracked():
		return ""
	var status := _view()
	if status.passed==0:
		return "Выездной приём   ·   Ярмарка"
	return "Казна %d ₽   ·   Претензии %d"%[status.budget,status.residents]


func travel_goal(stop: String) -> String:
	if not _tracked():
		return ""
	return str(game.friday.region.serial.nav.target_hop(_address(_selected()),stop))


func track(enable := true, key := "") -> void:
	if not enable:
		_record().erase("pin")
		return
	if not _ready() or key!="" and not _unlocked(key):
		return
	game.switch_pin("council")
	var record := _writable()
	record.pin = _selected() if key=="" else key
	game.dinner.state.erase("chosen_street")
	var world = game.friday.region
	for field in ["refusal_pin","map_venue","brod_destination","night_destination",
			"person_destination","garage_pin","trade_destination"]:
		world.state.erase(field)
	world.errands.rules.track("")
	world.roadside.story.state.tracking = false
	world.malls.accounts.book.erase("destination")
	world.property.registry.records.pin = ""
	game.friday.conflict.state.fairground_pin = false
	_search = .0


func _pin(key: String) -> void:
	track(key!="",key)
	game._close()
	game._save()
	game.hud.message(objective() if key!="" else "Мэрия   ·   маршрут убран")


func phone_rows() -> Array:
	if not _ready():
		return []
	var status := _view()
	if status.completed:
		var name := "Заседание на площади" if status.eligible and not status.crowned else "Приёмная на Круглой"
		return [[name+"   ·   мэрия",journal]]
	return [["Город против Зуева   ·   %d / %d"%[status.index,status.total],journal]]


func _assist() -> void:
	var record := _writable()
	record.assist = not bool(record.get("assist",false))
	journal()
	game._save()


func _verdict() -> void:
	var status := _view(true)
	if status.is_empty():
		return
	var lines := PackedStringArray()
	for row: Array in status.checklist:
		var ready := int(row[1])>=int(row[2])
		var measure := "%d / %d"%[int(row[1]),int(row[2])]
		if int(row[2])==1:
			measure = "да" if ready else "нет"
		lines.append("%s   %s   ·   %s"%["✓" if ready else "○",row[0],measure])
	var lead := "Три раунда на площади. Когда город отдаст тебе ключ, оставь его себе."
	if status.crowned:
		lead = "Звание уже присудили. Решение осталось в протоколе."
	elif not status.eligible:
		lead = "Для встречи на площади хватит одной смены. Для последнего звания нужны все восемь пунктов."
	game._open("council_verdict","МЭРИЯ   /   ВЫСШЕЕ ЗВАНИЕ","СУКА",lead+"\n\n"+"\n".join(lines),
		[["В приёмную",journal],["На улицу",game._close]])


func _dispatch(index: int) -> void:
	var news: Array = _record().get("news",[])
	if index<0 or index>=news.size():
		journal()
		return
	var row: Dictionary = news[index]
	var rows := []
	if index>0:
		rows.append(["Предыдущий выпуск",_dispatch.bind(index-1)])
	if index+1<news.size():
		rows.append(["Следующий выпуск",_dispatch.bind(index+1)])
	rows.append(["В приёмную",journal])
	var t := int(row.minute)
	var day := 1+floori((t-preload("res://sim/campaign.gd").FIRST_MORNING)/1440.)
	var date := "ДЕНЬ %d   ·   %02d:%02d"%[maxi(1,day),floori((t%1440)/60.),t%60]
	game._open("council_news","ОЛЯ   /   "+date,str(row.title),
		"%s\n\nВ кадре   ·   %s"%[str(row.text),str(row.shot)],rows)


func journal() -> void:
	if not _ready() or game.mode not in ["play","modal"]:
		return
	var status := _view(true)
	var key := _selected()
	var loc: Dictionary = MEET[key]
	var person := _name(key)
	var brief: Array = Journal.BRIEF[key]
	var lines := PackedStringArray()
	var rows := []
	if not status.completed:
		lines.append("«%s»"%str(loc.invitation))
		lines.append("%s   ·   %s, %s."%[person,loc.where,loc.spot])
	else:
		var title := str(Journal.FINALS.get(status.ending,["Круглая площадь"])[0])
		lines.append("%s   ·   срок у пульта %d"%[title,status.term])
		lines.append("На Круглой два приёма. Восточнее фонтана выдают заявки. На западной дорожке Оля ведёт эфир.")
	if status.passed>0:
		lines.append("Остаток в казне   %d ₽   ·   людей с претензиями   %d"%[status.budget,status.residents])
	var note: String = game.friday.region.serial.nav.text(_address(key),true)
	if not note.is_empty():
		lines.append(note)
	if status.completed or key=="square":
		rows.append(["К Оле   ·   площадь",_pin.bind("square")])
		rows.append(["К секретарю   ·   смена",_pin.bind("shift")])
	else:
		rows.append(["На карте   ·   %s"%person,_pin.bind(key)])
	if _tracked():
		rows.append(["Убрать маршрут",_pin.bind("")])
	if not bulletin().is_empty():
		rows.append(["Новости Оли",_dispatch.bind(_record().news.size()-1)])
	rows.append(["Высшее звание   ·   условия",_verdict])
	rows.append(["Помощь   ·   "+("включена" if _record().get("assist",false) else "выключена"),_assist])
	rows.append(["На улицу",game._close])
	var page := "ГОРОД ПРОТИВ ЗУЕВА   /   %d ИЗ %d"%[1+Journal.STEPS.find(key),status.total]
	if status.completed:
		page = "ГОРОД ПРОТИВ ЗУЕВА   /   ПОСЛЕ ВЫБОРОВ"
	game._open("council_book",page,"Выездной приём" if status.completed else str(brief[0]),
		"\n\n".join(lines),rows)


func bulletin() -> Dictionary:
	return _record().get("bulletin",{}).duplicate(true)


func _publish(receipt: Dictionary) -> void:
	if not receipt.changed or not receipt.won and receipt.ending!="recall":
		return
	var record := _record()
	var key := str(receipt.key)
	var subjects := ["hero"]
	var title := ""
	var text := ""
	var shot := ""
	var angle := "own" if receipt.kept else "city"
	var negative := bool(receipt.kept)
	match key:
		"chair":
			subjects += ["smetanin","timur"]
			shot = "Парадное кресло с бачком"
			if receipt.kept:
				title = "Кресло уплыло вместе с выручкой"
				text = "Артём Зуев укатил зама за кулисы. Тимур пересчитал кассу и попросил нас придержать запись."
			else:
				title = "На ярмарке у мэрии появился трон"
				text = "Зуев докатил Сметанина до людей. Сидя на золотом унитазе, зам пообещал закрыть протечки в пяти домах."
		"roofs":
			subjects += ["valentina","smetanin"]
			var homes := int(record.homes)
			var pavilions := int(record.canopy)
			negative = pavilions>0
			angle = "%d-%d"%[homes,pavilions]
			shot = "Фото из Старых дворов. Крыши на домах   %d из 5"%homes
			if pavilions>0:
				title = "Сметанин вышел сухим"
				text = "Пока соседи собирали дождь в тазы, Зуев занялся павильоном зама. Ушло секций на его навес — %d."%pavilions
			else:
				title = "Ведро вернули на кухню" if homes==5 else "Кран уехал на обед"
				text = "Валентина проводила кран из двора. %s"%("Соседи впервые за неделю сушат зонты." if homes==5 else "Под открытым небом ещё %d из пяти домов."%(5-homes))
		"flash":
			var accused: Array = record.get("exposed",[])
			subjects += accused
			if int(record.proof)>0:
				subjects.append("smetanin")
			negative = not accused.is_empty()
			angle = "-".join(accused) if negative else "proof"
			shot = "Три отпечатка. На %d виден Сметанин"%int(record.proof)
			title = "Друзья Зуева попали в кадр" if negative else "Зам в трёх экземплярах"
			if negative:
				var people := PackedStringArray()
				for id: String in accused:
					people.append(str(Journal.Voters.CAST.get(id,"знакомый Артёма")))
				text = "Артём навёл камеру на своих. На фото — %s. Подпись «отвечают за расходы» оспорили все, кто узнал себя."%", ".join(people)
			else:
				text = "Три раза я просила снять распорядителя бюджета. Три раза мне принесли одного Сметанина. Печать Брода увезли в Кунис."
		"race":
			subjects += ["smetanin"]
			title = "У Брода новый рулевой"
			shot = "Лента у дверей мэрии Куниса"
			if receipt.kept:
				title = "Первый у печати. Первый у кассы"
				text = "В конце заезда Зуев потянулся за мэрской долей. Запись с финиша уже в редакции."
			else:
				text = "Артём обошёл заместителя на офисном кресле. Печать Брода передали ему, Сметанину досталась гарантия на колёсики."
		"shift":
			var own := int(receipt.for_self)
			var sent := int(receipt.for_city)
			angle = "%d-%d"%[sent,own]
			negative = own>0
			shot = "Камера у моста. На службу — %d, на парад — %d"%[sent,own]
			if negative:
				title = "Парад по заявкам одного человека"
				text = "Зуев отправил часть машин к собственной трибуне. Снимали из хвоста колонны. Там ждали совсем другую машину."
			else:
				title = "Открыли мост, а с ним и приёмную"
				text = "Выехали по заявкам. Среди тех, кому сегодня уступили дорогу, чиновников не заметили."
		"square":
			var ending := str(receipt.ending)
			angle = ending
			subjects += receipt.protesters
			negative = ending in ["crown","parade","recall"]
			shot = "Первая шеренга на Круглой. Личных претензий — %d"%receipt.protesters.size()
			title = str(Journal.FINALS[ending][0])
			text = str({
				"crown":"Жители трижды потребовали ответа. Зуев оставил себе город. В ответ ему присвоили звание. Микрофон с площади на минуту пришлось убрать.",
				"parade":"Зуев ушёл с ключом. Передал, что работает на благо города. Город вышел проводить его с плакатами.",
				"home":"Зуев вернул ключ и свернул к Садовой. Расписки остались в руках у тех, кто их принёс.",
				"mayor":"Артём удержался в кресле. Уже после эфира спросил у меня, сколько на площади стоит парковка.",
				"returned":"Зуев отдал ключ людям. На троне возле микрофона начали высаживать петунии. Весной проверим всхожесть.",
				"recall":"Кресло уехало со сцены без Артёма. Микрофон оставляем на месте. Двор требует нового заседания."
			}[ending])
	var id := "council/"+key+"/"+angle
	var news: Array = record.get_or_add("news",[])
	for i in range(news.size()-1,-1,-1):
		if news[i].get("id","")==id:
			news.remove_at(i)
	var item := {"id":id,"chapter":key,"title":title,"text":text,"minute":game.infamy.now(),
		"reporter":"olya","subjects":subjects,"place":Journal.BRIEF[key][1],"shot":shot,"negative":negative}
	news.append(item)
	while news.size()>8:
		news.pop_front()
	record.bulletin = item.duplicate(true)


func _settle(receipt: Dictionary, token: int) -> void:
	if token!=_token or _running=="" or _running!=receipt.get("key",""):
		return
	_token += 1
	var key := _running
	_running = ""
	_cooldown = .35
	_stamp = ""
	_search = .0
	if not _ready():
		return
	# Journal.apply has just made the one and only transfer, and checked the
	# claimants at the pre-settlement minute. Advance the real clock now.
	var story = game.friday
	var duration := maxi(0,int(receipt.get("minutes",0)))
	if duration>0:
		story.absolute_minute += duration
		game.minutes = fposmod(story.absolute_minute,1440.)
		story._step_clock()
	var record := _record()
	var hint := ""
	if receipt.changed:
		_publish(receipt)
		if receipt.won and key=="square":
			record.erase("pin")
			hint = str(receipt.headline)+"   ·   приёмная остаётся на Круглой"
		elif receipt.won:
			var next := "square" if key=="shift" else str(receipt.next.key)
			record.pin = next
			hint = "%s   ·   %s"%[_name(next),MEET[next].where]
			if int(receipt.cash)>0:
				hint = "+%d ₽   ·   "%int(receipt.cash)+hint
		else:
			record.pin = key
			hint = "Попробуй снова   ·   "+_name(key)
	_last = {"key":key,"outcome":str(receipt.outcome),"minutes":duration,
		"cash":int(receipt.cash),"stars":int(receipt.stars),"ending":str(receipt.ending)}
	if not _unlocked(key):
		_retire(key)
	if game.mode=="modal" and game.panel=="":
		game._close()
	if game.mode=="play" and not hint.is_empty():
		game.hud.message(hint)
	game._save()


func report() -> Dictionary:
	if not _ready():
		return {}
	var status := _view()
	var key := _selected()
	var where := _point(key)
	var visible := {}
	for id: String in actors:
		var row: Dictionary = actors[id]
		if not is_instance_valid(row.actor):
			continue
		var p: Vector3 = row.actor.global_position
		visible[id] = {"id":row.who,"name":_name(id),"at":[p.x,p.y,p.z],"prop":row.prop,
			"filming":float(row.film)>.61,"near":_near(id)}
	var point := marker()
	var reception := {}
	for booth: String in visitors:
		var v: Dictionary = visitors[booth]
		if is_instance_valid(v.actor):
			var foot: Vector3 = v.actor.global_position
			reception[booth] = {"id":v.info.id,"name":v.info.name,"amount":v.info.amount,
				"caption":v.info.caption,"sign":v.info.sign,"at":[foot.x,foot.y,foot.z]}
	var aim := {}
	if not point.is_empty():
		var p: Vector3 = point.at
		aim = {"name":str(point.name),"at":[p.x,p.y,p.z],"from":str(point.get("from","")),
			"to":str(point.get("to",""))}
	return {"key":key,"title":Journal.BRIEF[key][0],"place":Journal.BRIEF[key][1],
		"speaker":_speaker(key),"at":[where.x,where.y,where.z] if where.is_finite() else [],
		"tracked":_tracked(),"passed":status.passed,"completed":status.completed,"ending":status.ending,
		"official":status.official,"eligible":status.eligible,"crowned":status.crowned,"budget":status.budget,
		"people":status.residents,"forms":status.forms,"actors":visible,"spot":spot(),"marker":aim,
		"last":_last.duplicate(),"bulletin":bulletin(),"visitors":reception,"assist":bool(_record().get("assist",false))}


# After the election one neighbour takes the microphone each morning.
# Opposite them, the person affected by the last shift waits at dispatch.
# These are live claimants. Polling never opens a contract or ages a loan.
func _can_visit(id: String) -> bool:
	if id in ["","hero","olya","mayor","mayor_kunis","smetanin"] or id in Journal.Voters.EMPLOYERS:
		return false
	if _elsewhere(id):
		return false
	# Someone can be expected across town before the street renderer has
	# streamed their model. Don't put them at the microphone while the HUD
	# explicitly promises that person is waiting at the taxi rank.
	var world = game.friday.region
	var booked: Dictionary = world.serial._target
	if booked.get("speaker","")==id or id in booked.get("people",[]) or world.state.task.get("person","")==id:
		return false
	if id=="lekha" and is_instance_valid(world.crew.partner) and world.crew.partner.is_visible_in_tree():
		return false
	if id in Journal.Voters.GUESTS or id in ["zhenya","arsen","tolya"]:
		return true
	if not game.friday.population.current_profile(id).is_empty():
		return true
	return game.infamy.book.story.get("neighbors",{}).get("cast",{}).has(id)


func _services(voters: Journal.Voters, turn: int) -> Dictionary:
	var recent: Dictionary = _record().get("last_duty",{})
	var waiting := []
	var done := []
	for task: String in QUEUE:
		var person := str(QUEUE[task][0])
		if not _can_visit(person):
			continue
		if int(recent.get("denied",{}).get(task,0))>0:
			waiting.append(task)
		elif int(recent.get("service",{}).get(task,0))==2 and not voters.charges.has(person):
			done.append(task)
	var available := waiting if not waiting.is_empty() else done
	if available.is_empty():
		return {}
	var task: String = available[posmod(turn,available.size())]
	var stage: Array = QUEUE[task]
	var person: String = stage[0]
	var info := voters._voter(person,"",not waiting.is_empty())
	info.icon = stage[1]
	info.voice = ""
	info.prop = ""
	if waiting.is_empty():
		info.sign = str({"bus":"ЕСТЬ РЕЙС","cross":"УСПЕЛИ","home":"СУХО!"}[task])
		info.caption = str({"bus":"Оба автобуса пришли. Можем даже трон до дома довезти.",
			"cross":"Обе бригады вернулись вовремя. С утра ещё раз проверю журнал.",
			"home":"Две бригады за день. Я им уже и пирожков напекла."}[task])
	else:
		info.sign = stage[2]
		info.caption = str(stage[3])
		if int(info.amount)>0:
			info.caption += "   ·   %d ₽"%int(info.amount)
	return info


func _podium(voters: Journal.Voters, turn: int, skip: String) -> Dictionary:
	var owed := []
	var actual := []
	var guests := []
	for person: String in voters.charges:
		var claim: Dictionary = voters.charges[person]
		if person==skip or not _can_visit(person):
			continue
		if int(claim.amount)>0:
			owed.append(person)
		else:
			actual.append(person)
	# Even after clearing every claim, the people in this save still
	# attend. A supporter can never be counted against the player.
	var pool := owed if not owed.is_empty() else actual
	if not pool.is_empty():
		pool.sort()
		return voters.charges[pool[posmod(turn,pool.size())]].duplicate(true)
	for id: String in Journal.Voters.GUESTS:
		if id!=skip and _can_visit(id) and not voters.charges.has(id):
			guests.append(id)
	if guests.is_empty():
		return {}
	return voters._voter(guests[posmod(turn,guests.size())],"",false)


func _stand_by(booth: String, info: Dictionary) -> void:
	var plaza: Vector3 = game.friday.region.point("brod_plaza")
	var location := Vector3.INF
	var side := 1. if booth=="shift" else -1.
	for delta: Vector2 in [Vector2(5.004,2.631),Vector2(4.56,3.13),Vector2(5.78,2.971),
			Vector2(3.92,3.519),Vector2(4.81,3.796)]:
		var proposed := _floor(plaza+Vector3(delta.x,.0,delta.y)*side)
		if not _free(proposed,.68,2.33) or not Reach.clear(game.get_world_3d(),proposed,plaza):
			continue
		location = proposed
		break
	if not location.is_finite():
		return
	var region = game.friday.region
	var actor := Citizen.new()
	region.add_child(actor)
	actor.cast(info,_paint,{})
	actor.global_position = location
	actor.rotation.y = side*.5*PI
	actor.set_meta("resident_id",info.id)
	actor.set_person_solid(true)
	var board: Node3D
	if str(info.get("prop",""))!="":
		actor.hold(str(info.prop))
	else:
		board = Crest.board(actor,_paint,info,side>.0,true)
		board.scale = Vector3.ONE*.714
	var row := {"actor":actor,"info":info,"board":board,"side":side,"step":.0,"next":.0}
	visitors[booth] = row
	_petition(row,game.player.global_position,.15)


func _leave_queue(booth: String) -> void:
	var guest: Citizen = visitors.get(booth,{}).get("actor")
	if is_instance_valid(guest):
		if game.sound.lip_actor==guest:
			game.sound.hush()
		guest.hide()
		guest.set_person_solid(false)
		guest.queue_free()
	visitors.erase(booth)


func _clear_reception() -> void:
	for booth: String in visitors.keys():
		_leave_queue(booth)
	_public_stamp = ""


func _reception(here: Vector3) -> void:
	var record := _record()
	if not record.get("done",{}).has("square") or not actors.has("square") \
			or game.friday.region.point("brod_plaza").distance_squared_to(here)>42.*42.:
		_clear_reception()
		return
	var rep = game.infamy
	var day := int(rep.state.get("day",1))
	var serial = game.friday.region.serial
	var stamp := "%d/%d/%d/%d/%d/%d"%[day,int(record.forms),rep.book.acts.size(),
		rep.state.transfers.size(),floori(rep.now()/10.),int(serial.rules.data.revision)]
	for row: Dictionary in visitors.values():
		if not is_instance_valid(row.actor) or not _can_visit(str(row.info.id)):
			_public_stamp = ""
			break
	if stamp==_public_stamp:
		return
	var voters := Journal.Voters.new(Journal._snapshot(rep),game.friday.population)
	var service := _services(voters,day+int(record.get("term",0)))
	var show := _podium(voters,day,str(service.get("id","")))
	var guests := {"shift":service,"square":show}
	var candidates := []
	for booth: String in guests:
		var next: Dictionary = guests[booth]
		if visitors.get(booth,{}).get("info",{})==next and (next.is_empty() or is_instance_valid(visitors[booth].actor)):
			continue
		_leave_queue(booth)
		if not next.is_empty():
			candidates.append(booth)
	for booth: String in candidates:
		_stand_by(booth,guests[booth])
	# A parked car can occupy the whole arrival strip. A vacancy is
	# temporary and must not last until the next ten-minute update.
	for booth: String in candidates:
		if not visitors.has(booth):
			_public_stamp = ""
			return
	_public_stamp = stamp


func _petition(row: Dictionary, here: Vector3, dt: float) -> void:
	row.step = float(row.step)+dt
	if _elapsed<float(row.next):
		return
	dt = float(row.step)
	row.step = .0
	var actor: Citizen = row.actor
	var rel := here-actor.global_position
	var dist := rel.length()
	row.next = _elapsed+(.137 if dist>24. else (.043 if dist>10. else .0))
	var yaw := float(row.side)*PI*.5
	if dist<6. and dist>.48:
		yaw = atan2(-rel.x,-rel.z)
		actor.glance(here+Vector3.UP*1.47)
	elif actor.has_meta("look_at_point"):
		actor.remove_meta("look_at_point")
	actor.rotation.y = rotate_toward(actor.rotation.y,yaw,dt*2.96)
	var board: Node3D = row.board
	if not is_instance_valid(board):
		actor.pose(.0,false,dt)
		return
	# One neighbour at a time. They rest the sign between calls and
	# gesture with the free hand when Zuev approaches the counter.
	var tone := 1.-smoothstep(2.,6.5,dist)
	var beat := sin(_elapsed*(2.92+actor.phase*.094)+actor.phase)
	var beckon := smoothstep(.38,1.,sin(_elapsed*1.68+actor.phase))*tone
	actor.pose(.0,false,dt)
	actor._chest.rotation.z += .043*beat
	actor._chest.rotation.x -= .098*beckon
	actor._grasp(1.,.48+.134*beat+.32*beckon,1.01+.132*beat,.0,.876+.068*beat)
	actor._grasp(-1.,.121+.693*beckon,.273+.817*beckon,.05,.129+.236*beckon)
	actor._sync()
	var tilt := .109*sin(_elapsed*3.06+actor.phase)
	board.rotation = Vector3(-.113,PI,.137+tilt)
	board.global_position = actor.palm()+board.global_basis*Vector3.BACK*.05


func _close_enough(booth: String) -> bool:
	if not visitors.has(booth):
		return false
	var person: Citizen = visitors[booth].actor
	var p: Vector3 = game.player.global_position
	return is_instance_valid(person) and person.is_visible_in_tree() and \
		p.distance_squared_to(person.global_position)<1.89*1.89 and \
		Reach.clear(game.get_world_3d(),p,person.global_position)


func _talk_to(booth: String) -> bool:
	if game.mode!="play" or not _close_enough(booth) or not _block().is_empty():
		return false
	var row: Dictionary = visitors[booth]
	var info: Dictionary = row.info
	if int(info.amount)>0:
		for debt: Dictionary in game.friday.phone.registry():
			if debt.kind=="contract" and debt.creditor==info.id and int(debt.amount)>0:
				# The ordinary confirmation and repayment live in the phone.
				# This contact grants no money or special exemption.
				game.friday._debt(debt)
				return true
	_public_stamp = ""
	_cooldown = .7
	game.hud.message("%s   ·   %s"%[str(info.name),str(info.caption)])
	if str(info.voice)!="" and game.sound.line_id.is_empty():
		game.sound.dialogue("hall_"+str(info.voice),row.actor,"curious")
	else:
		row.actor.speaking(2.4,"curious")
	return true

