extends "res://tests/street_reactions_test.gd"

const Sheet:=preload("res://sim/door_accounts.gd")
const Vice:=preload("res://sim/infamy.gd")
const HOUSE:="garden_00"

func _run() -> void:
	game=Main.instantiate()
	game.slot=MemorySlot.new()
	root.add_child(game)
	game.get_window().focus_exited.disconnect(game._focus_lost)
	game._begin(true)
	game.set_process(false)
	game.set_physics_process(false)
	story=game.friday
	street=story.street_people
	reactions=street.reactions
	await story._change_room("home",false)
	if game.mode=="modal":
		game._close()
	story.absolute_minute=680.
	story.intro_shown=true
	game.minutes=680.
	game.visit_was_inside=false
	game.traffic.set_physics_process(false)
	floor_body=_block(STAGE+Vector3.DOWN*.1,Vector3(50.,.20,71.))
	await _reset()
	game.porch._bind()
	game.road._bind()
	var official:=""
	for id:String in story.population.patrol_profiles:
		if id.begins_with("brod."):
			official=id
			break
	_check(not official.is_empty(),"Есть участковый на дежурстве")
	var who:=_walker(official,Vector3(4.,0.,.0))
	street.actors[official].kind="patrol"
	await physics_frame
	var book=game.porch.account
	var saved_seed=book.rep.state.get("population_seed",0)
	var asks:=0
	var see:=-1
	var ignore:=-1
	var unit:={"id":HOUSE,"address":"Садовая, 12","tv_event":{"owner":"porch.garden_00.04","owner_name":"Яша",
		"id":HOUSE+"/4","address":"Садовая, 12","seen":[],"model":2,"condition":87},"loot":{"kind":"tv","condition":87,"model":2}}
	book.begin(HOUSE)
	book.finish(unit)
	for i:int in 2000:
		book.held().erase("patrol")
		book.rep.state.population_seed=i
		var result:int=book.question(official)
		asks+=result
		if result==1:
			see=i
		else:
			ignore=i
	_check(asks>910 and asks<1090 and see>=0 and ignore>=0,"Один шанс из двух")
	print("Телевизор у патруля  ",asks," / 2000")
	book.rep.state.population_seed=ignore
	book.held().erase("patrol")
	game._update_props()
	var wall:=_block(STAGE+Vector3(2.,1.2,.0),Vector3(.15,2.5,2.1))
	await physics_frame
	_check(not game.porch._watch() and not book.held().has("patrol"),"За стеной не увидели")
	wall.queue_free()
	await physics_frame
	_check(not game.porch._watch() and book.question(official)==-1,"Прошёл, не бросаем каждый кадр")
	var restored:=Sheet.new(Vice.new(game.slot.snapshot.dinner))
	_check(restored.question(official)==-1 and restored.held().patrol[official]==0,"Решение осталось после сохранения")
	book.rep.state.population_seed=see
	book.held().erase("patrol")
	who.position.x+=5.
	_check(not game.porch._watch() and not book.held().has("patrol"),"Через дорогу не заметили")
	who.position.x-=5.
	if not game.porch._watch():
		_check(false,"Второй патруль остановил")
		quit(1)
		return
	_check(game.road.approach() and game.road.state.active().reason=="receiver","Проверка, а не автоавария")
	_check(game.road.state.active().officer==official and book.held().known,"Есть свидетель")
	var cash:int=game.infamy.ledger.balance("hero")
	game.road.reset()
	game.road._bind()
	_check(game.road.approach() and game.road._point.distance_to(STAGE)<.01,"Проверка восстанавливается перед вопросом")
	Input.action_press("act")
	for n:int in 160:
		game.road.step(DT)
	Input.action_release("act")
	_check(game.road.state.phase()=="court" and game.road.last.sentence==0,"Можно добровольно вернуть")
	_check(book.held().is_empty() and not game.player.carrying_set,"Обе руки свободны")
	_check(game.infamy.ledger.balance("hero")==cash-1150,"Разовый штраф")
	for n:int in 255:
		game.road.step(DT)
	_check(not game.road.live(),"Вернулись к задаче")
	await _offers(official,unit)
	cash=game.infamy.ledger.balance("hero")+1150
	book.begin(HOUSE)
	book.finish(unit)
	book.rep.state.population_seed=see
	game._update_props()
	_check(game.porch._watch(),"Другой телевизор проверяется независимо")
	game.player.position.z-=10.
	for n:int in 60:
		game.road.step(DT)
	_check(game.road.state.phase()=="court" and game.road.last.sentence>0,"Побег доводит до приговора")
	_check(book.held().is_empty() and game.infamy.ledger.balance("hero")==cash-1150-6200,"Один штраф и возврат вещи")
	book.rep.state.population_seed=saved_seed
	game.queue_free()
	await process_frame
	await process_frame
	if failures==0:
		print("Патруль  ·  встреча за углом, возврат, побег, штраф и срок")
	quit(int(failures>0))


func _offers(id:String,unit:Dictionary) -> void:
	var book=game.porch.account
	var guard=game.road
	var court=guard.state
	var ledger=game.infamy.ledger
	var balance:int=ledger.balance("hero")
	var seed:=0
	while seed<2048:
		game.infamy.state.population_seed=seed
		if court.accepts(id,"cash") and court.accepts(id,"tv"):
			break
		seed+=1
	_check(seed<2048,"У знакомого патрульного можно предложить оба варианта")
	book.begin(HOUSE)
	book.finish(unit)
	game._update_props()
	_check(court.check_set(id,book.held().owner,STAGE,book.held().label),"Открыто дело")
	guard._point=STAGE
	var price:int=court.price()
	_check(ledger.transfer("hero","family_fund",balance,"test"),"Проверка без наличных")
	Input.action_press("provoke")
	for n:int in 78:
		guard.step(DT)
	Input.action_release("provoke")
	guard.step(DT)
	_check(guard.approach() and guard._answer=="Не хватает денег" and ledger.balance("hero")==0,"С пустым конвертом время остаётся")
	ledger.transfer("family_fund","hero",balance,"test")
	Input.action_press("provoke")
	for n:int in 81:
		guard.step(DT)
	Input.action_release("provoke")
	_check(not guard.live() and ledger.balance("hero")==balance-price,"Конверт передан за удержание Q")
	_check(book.held().known and game.player.carrying_set,"Предмет и память хозяина остались")
	_check(court.offer(book,"cash").is_empty(),"Двойная оплата невозможна")
	var score:int=game.infamy.book.currency
	_check(court.check_set(id,book.held().owner,STAGE,book.held().label) and court.price()==price+450,"Следующий конверт дороже")
	guard._point=STAGE
	for n:int in 2048:
		game.infamy.state.population_seed=n
		if not court.accepts(id,"cash"):
			break
	Input.action_press("provoke")
	for n:int in 90:
		guard.step(DT)
	Input.action_release("provoke")
	guard.step(DT)
	_check(guard.approach() and court.active().declined.has("cash") and ledger.balance("hero")==balance-price,"Отказ без списания")
	game.tactile.activate()
	game.tactile._refresh(true)
	for target:String in ["road_help","road_deal","road_item"]:
		var control:Dictionary=game.tactile.hot.get(target,{})
		_check(not control.is_empty() and game.tactile._button_at(control.at)==target,"Доступно касание "+target)
	game.tactile._press(5,"road_item")
	for n:int in 86:
		guard.step(DT)
	game.tactile._lift(5)
	_check(not guard.live() and guard._touch.is_empty(),"Вещь сдана патрулю")
	_check(book.held().is_empty() and not game.player.carrying_set and ledger.balance("hero")==balance-price,"После передачи вместо денег предмета нет")
	_check(court.data.envelopes[id].tv==1 and court.data.envelopes[id].money==price,"Отдельный счёт у каждого патрульного")
	_check(game.infamy.book.currency==score,"Ранг не растёт от повторной взятки")
	_check(not game.infamy.book.acts["missing/garden_00/4"].back,"Отдали не хозяину")
	var restore:=Sheet.new(Vice.new(game.slot.snapshot.dinner))
	_check(restore.held().is_empty() and restore.file.history[0].place==id,"Цепочка сохранилась")
	_check(street.actors[id].actor._prop_kind.begins_with("tv/"),"Полученный телевизор на руках")
	print("Конверт, пустой кошелёк, отказ и передача телевизора касанием · ",price)
	await physics_frame

