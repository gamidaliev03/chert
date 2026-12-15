extends "res://tests/serial_play_test.gd"

const Rider:=preload("res://core/minibus/minibus.gd")
var ride: Rider


func _key(k:Key)->void:
	var press:=InputEventKey.new()
	press.physical_keycode=k
	press.keycode=k
	press.pressed=true
	game._unhandled_input(press)
	press.pressed=false
	game._unhandled_input(press)


func _state(name:String,frames:=1100)->bool:
	for step in frames:
		if ride.active() and ride.ride.mode==name:
			return true
		if not ride.active():
			break
		game.episodes.step(1./30.)
	_check(false,"Недоступно "+name+"  "+str(game.mode)+"  "+str(ride.report().get("state","")))
	return false


func _close_ride()->void:
	if not _state("slip"):
		return
	for i in 10:
		game.episodes.step(1./30.)
	var token:int=game.episodes.serial
	_key(KEY_E)
	var wealth:int=game.infamy.ledger.balance("hero")
	game.episodes._finished({"outcome":"jailed"},token)
	_check(game.mode=="play" and not game.episodes.active(),"Управление возвращено")
	_check(game.infamy.ledger.balance("hero")==wealth,"Нет повторного расчёта")


func _depart(id:String)->bool:
	game.trips.menu()
	_check(game.panel=="city_link" and not game.trips.cabin,"Маршрут по умолчанию")
	_key(KEY_B)
	_check(game.trips.cabin,"Переключатель салона")
	game.trips.go(id)
	_check(game.mode=="minibus" and ride.active(),"Пассажир зашёл в салон "+game.cabin.blocker())
	return ride.active()


func _run_episode()->void:
	await physics_frame
	await physics_frame
	ride=game.episodes.scenes.minibus
	var home:Vector3=story.rooms.door("home")+Vector3(.0,.07,1.33)
	game.player.global_position=home
	game.player.stop()
	var when:float=story.absolute_minute
	var cash:int=game.infamy.ledger.balance("hero")
	if not _depart("center"):
		return
	_key(KEY_ESCAPE)
	_key(KEY_DOWN)
	_key(KEY_DOWN)
	_key(KEY_E)
	_check(not ride.active() and story.absolute_minute==when and game.player.global_position.is_equal_approx(home),"Вышел до отправления")
	_check(game.cabin.report().count==0,"Не засчитать паузу")
	if not _depart("center"):
		return
	var duration:=ride.ride.party.minutes
	_key(KEY_F)
	_close_ride()
	_check(game.cabin.report().count==1,"Один рейс")
	_check(absf(story.absolute_minute-when-duration)<.1,"Минуты один раз")
	_check(game.player.global_position.distance_to(game.trips.LOCAL.center[1])<1.3,"Сошёл у рынка")
	_check(game.infamy.ledger.balance("hero")==cash,"Бесплатная развозка")
	await physics_frame
	var service=world.transport
	var station:Vector3=world.regions.stop("brod_sadovaya")
	game.player.global_position=station
	service._buy("brod_sadovaya","brod_pier")
	service._wait_at_stop("brod_sadovaya")
	service._board("brod_sadovaya")
	_check(service.riding(),"Билет на настоящий городской автобус")
	if not service.riding():
		return
	var fare:int=game.infamy.ledger.balance("hero")
	var actual:Dictionary=service.tickets.state.riders.hero
	var arrival:=int(actual.arrive)
	service.passenger_action()
	_check(game.panel=="regional_passenger","Меню на месте")
	_check(game.hud.choices.size()==4,"Еда и салон доступны на одном рейсе")
	_press(1)
	_check(game.mode=="modal" and not ride.active(),"Второй пункт по-прежнему открывает буфет")
	_press(game.hud.choices.size()-1)
	_check(game.panel=="regional_passenger","Возврат от буфета к пассажирам")
	_press(2)
	_check(ride.active(),"Сел на маршрут по билету")
	if not ride.active():
		return
	_key(KEY_F)
	_close_ride()
	_check(int(story.absolute_minute)==arrival,"Ровно до времени прибытия")
	_check(not service.riding() and game.player.visual.visible,"Одна высадка")
	_check(game.infamy.ledger.balance("hero")==fare and fare<cash,"Билет списан ровно раз")
	_check(game.cabin.report().count==2,"Город и рейсовый автобус имеют общую память")
	await physics_frame
	if not _depart("home"):
		return
	if not _state("aisle"):
		return
	var selected:=-1
	for j in 5:
		if ride.ride.party.people[j].reaction=="reported":
			selected=j
			break
	_key((KEY_1+selected) as Key)
	if not _state("aisle"):
		return
	var name:String=ride.ride.party.people[ride.ride.selected].id
	_key(KEY_Q)
	_key(KEY_E)
	if not _state("caught"):
		return
	_close_ride()
	_check(game.road.live() and game.road.state.phase()=="court","Уголовное дело в основном мире")
	var report:Dictionary=game.road.state.active()
	_check(report.get("reason")=="bus" and report.get("victims",[]).has(name),"Правильная жалоба")
	_check(game.cabin.report().latest.trouble and not game.cabin.report().pending,"Применить на конечной")
	var fined:int=game.infamy.ledger.balance("hero")
	game.cabin.advance()
	_check(game.infamy.ledger.balance("hero")==fined and fined<fare,"Нет повторного штрафа")
	for frame in 120:
		game.road.step(.04)
	_check(not game.road.live(),"Можно продолжать после штрафа")
	_check(game.player.global_position.distance_to(home)<3.,"Вернулись на Садовую")
	var snapshot:Dictionary=game.slot.load_latest()
	_check(not snapshot.is_empty(),"История вошла в запись")
	print("Шаттл · отмена, город, билет, высадка, патруль. Списано ",cash-fined," ₽, ошибок ",failures)

