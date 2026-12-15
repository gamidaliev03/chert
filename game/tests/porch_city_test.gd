extends "res://tests/serial_play_test.gd"

## Public input only for door entry. The alternate receipts are supplied by
## House.run in the companion 18k-frame test. Here we stress the boundary.
const Grip:=preload("res://characters/tv_grip.gd")
const Sheet:=preload("res://sim/door_accounts.gd")
const Rep:=preload("res://sim/infamy.gd")
const ADDRESS:="garden_00"


func _key(code:int,frames:int=1) -> void:
	var e:=InputEventKey.new()
	e.physical_keycode=code
	e.pressed=true
	game._unhandled_input(e)
	for n in frames:
		game.episodes.step(1./60.)
	e.pressed=false
	game._unhandled_input(e)


func _run_episode() -> void:
	game._close()
	game.get_window().focus_exited.disconnect(game._focus_lost)
	game.set_process_unhandled_input(false)
	game.visit_was_inside=false
	var p=game.player
	var at:=Vector3(-8.15,.031,208.195)
	p.position=at
	await physics_frame
	game.porch.step(.21)
	_check(game.porch.report().id==ADDRESS,"Садовая 12 видна со стороны тротуара")
	_key(KEY_N)
	if not game.episodes.active():
		_check(false,"N у входа открывает 3D-подъезд")
		return
	var scene=game.episodes.host
	_check(game.mode=="tenement" and not p.visible,"Общая камера передала управление подъезду")
	game.episodes.focus_lost()
	_check(scene.paused,"Потеря фокуса ставит задание на паузу")
	_key(KEY_ESCAPE)
	_key(KEY_A,33)
	_key(KEY_W,15)
	_key(KEY_E,132)
	_check(scene.report().target=="enter","Дверь соседки открылась")
	_key(KEY_ESCAPE)
	_key(KEY_2)
	_check(not game.episodes.active() and game.mode=="play" and p.visible,"Вернулись на Садовую")
	var card=game.porch.account
	_check(card.file.count==1 and card.file.last.knocks==1,"Использован один чек")
	_check(game.slot.checkpoint.dinner.infamy.story.landing.count==1,"Подъезд в сохранении")
	var house:Dictionary=game.infamy.book.story.neighbors
	var current:=int(game.infamy.ledger.balance("hero"))
	var owner:="porch.garden_00.04"
	var bill:={"key":"porch_tab/"+owner,"owner":owner,"caption":"Яша • Садовая, 12.","seen":[],"amount":600}
	var charge:={"id":ADDRESS,"earned":960,"spent":120,"claims":[bill],"favors":[{"owner":owner,
		"kind":"disc","amount":360,"name":"Яша","flat":4,"id":ADDRESS+"/4"}]}
	card.begin(ADDRESS)
	var slip=card.finish(charge)
	_check(slip.change==840 and int(game.infamy.ledger.balance("hero"))==current+840,"Выдано только чистое начисление")
	_check(card.finish(charge).is_empty() and card.file.pick,"Пластинка получена один раз")
	var id:=str(game.infamy.book.acts[bill.key].bill)
	_check(game.infamy.ledger.amount_due(id,game.infamy.now())==600,"Чужой долг записан на нужное имя")
	card.begin(ADDRESS)
	card.finish({"id":ADDRESS,"repayments":[{"id":id,"amount":600}]})
	_check(game.infamy.ledger.amount_due(id,game.infamy.now())==0 and game.infamy.book.acts[bill.key].back,"Возврат у двери закрыл тот же долг")
	house["tv:garden_00/4"]={"lost":true}
	var loot:={"id":ADDRESS,"address":"Садовая, 12","tv_event":{"owner":owner,"owner_name":"Яша","id":ADDRESS+"/4","address":"Садовая, 12",
		"seen":["rita"],"model":2,"condition":87},"loot":{"kind":"tv","condition":87,"model":2}}
	card.begin(ADDRESS)
	game.porch._back(loot)
	_check(card.held().condition==87 and p.carrying_set and p.visual._prop_kind=="tv/2/87","Вынес тот же телевизор")
	var previous:int=game.infamy.book.currency
	_check(game.infamy.claims().has(owner),"Знакомая заметила пропажу")
	await _hands()
	var restored:=Sheet.new(Rep.new(game.slot.checkpoint.dinner))
	_check(restored.prop()=="tv/2/87" and int(restored.rep.book.currency)==previous,"После перезагрузки предмет один")
	_check(not restored.back("another_block"),"Возврат в другой подъезд невозможен")
	var car=game.motor_pool.vehicles.cherry
	p.position=car.to_global(Vector3(-1.62,.025,.3))
	await physics_frame
	game.porch.step(.22)
	_check(game.porch.action=="load","У двери машины появляется укладка")
	_key(KEY_N)
	for i in 51:
		game.porch.step(1./60.)
	_check(card.held().is_empty() and card.file.items.tv.place=="cherry" and not p.carrying_set,"Освободил руки для поездки")
	_check(not card.shift("plum"),"Из другой машины ничего не получить")
	_key(KEY_N)
	for i in 51:
		game.porch.step(1./60.)
	_check(card.prop()=="tv/2/87" and p.carrying_set,"Взял из своей машины")
	p.position=at
	await physics_frame
	game.porch.step(.22)
	_check(game.porch.action=="return","Дом узнал владельца")
	_key(KEY_N)
	_check(card.held().is_empty() and not p.carrying_set and not house.has("tv:garden_00/4"),"Телевизор у хозяина")
	_check(game.infamy.book.acts["missing/garden_00/4"].back,"Претензия закрыта")
	print("Подъезд города, живой ввод, чек, долг, память, хват, погрузка, повторное сохранение и возврат")


func _hands() -> void:
	var hero=game.player.visual
	var set_prop:Node3D=hero._prop.get_child(0)
	var worst:=.0
	for n:int in 132:
		hero.rotation.y+=.045
		hero.pose(2.95,false,1./60.)
		for j:int in 2:
			var sign_x:=1. if j else -1.
			var actual:Vector3=hero._elbows[j].to_global(Grip.PALMS[j])
			var target:=set_prop.to_global(Vector3(-sign_x*.363,.110,-.093))
			worst=maxf(worst,target.distance_to(actual))
	print("Расхождение хвата экрана  ",snappedf(worst*1000.,.1)," мм")
	_check(worst<.024,"Обе ладони прижаты к корпусу на шаге")
	await process_frame

