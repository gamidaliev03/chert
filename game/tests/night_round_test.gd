extends "res://tests/serial_play_test.gd"

const Nights:=preload("res://core/nightlife/nightlife.gd")
const Account:=preload("res://sim/night_account.gd")
var venue:Nights
var checks:=0


func _check(ok:bool,why:String) -> void:
	checks+=1
	super._check(ok,why)


func _key(k:Key) -> void:
	var e:=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=true
	game._unhandled_input(e)
	e.pressed=false
	game._unhandled_input(e)


func _tick(n:int) -> void:
	for j in n:
		if venue.active():
			game.episodes.step(1./30.)


func _floor(option:int) -> bool:
	story.room="club"
	game.player.position=story.rooms.point("club","dance")
	game._close()
	_check(story.target(game.player.global_position)=="dance","Точка на сцене")
	story.interact("dance")
	if game.panel!="night_floor":
		_check(false,"Танцпол оказался закрыт "+game.panel)
		return false
	_press(option)
	return true


func _release() -> bool:
	_key(KEY_BACKSPACE)
	if game.episodes.active() or not game.hud.visible or not game.camera.current:
		_check(false,"Эпизод не отдал управление игре")
		return false
	return true


func _run_episode() -> void:
	var ledger=game.infamy.ledger
	venue=game.episodes.scenes.nightlife
	story.absolute_minute=2600
	story._step_clock()
	var cash:int=ledger.balance("hero")
	if not _floor(0):
		return
	_check(venue.active() and venue.turn.id=="club","Танцы")
	_check(game.nights.paid() and ledger.balance("hero")==cash-300,"Один вход")
	_key(KEY_ESCAPE)
	_check(venue.paused,"Пауза")
	_key(KEY_ESCAPE)
	for next:String in ["karaoke","vinyl","billiards","bar"]:
		_key(KEY_R)
		_tick(2)
		_check(venue.turn.id==next,"Соседний зал "+next)
	_key(KEY_E)
	_tick(55)
	_key(KEY_E)
	_tick(5)
	var token:int=game.episodes.serial
	if not _release():
		return
	_check(game.panel=="night_receipt","Спор на чеке")
	if game.panel!="night_receipt":
		return
	var balance:int=ledger.balance("hero")
	game.episodes._finished(game.episodes.last,token)
	_check(ledger.balance("hero")==balance and game.nights.bills.book.diary.size()==1,"Нет второго итога")
	_press(0)
	_check(game.nights.walk.active(),"До двери")
	_check(game.player.visual._prop_kind=="cake","Поднос в руках")
	await physics_frame
	game.player.visual.call("pose",1.6,false,.05)
	var tray:Node3D=game.player.visual._prop.get_child(0)
	_check(tray.global_position.distance_to(game.player.position+Vector3.UP)<.62,"Торт у рук")
	game._save()
	var slot:Dictionary=game.slot.load_latest()
	_check(slot.dinner.infamy.story.nightlife.way.fruit==3,"Торт в сохранении")
	game.nights.reset()
	game.nights.resume()
	_check(game.nights.walk.active() and game.nights.walk.trip.fruit==3,"Перезагрузка в пути")
	game.nights.walk.step(.033)
	story.room=""
	var gate:Vector3=story.rooms.door("club")
	game.player.position=gate+Vector3.BACK
	game.nights.walk.step(.033)
	game.player.position=story.rooms.door("home")
	game.nights.walk.step(.033)
	_check(not game.nights.walk.active() and not game.nights.bills.book.finish.won,"На маршрутке нельзя выиграть пешком")
	if not _floor(3):
		return
	_check(venue.active() and venue.turn.id=="billiards","Бильярд")
	_check(ledger.balance("hero")==cash-300,"Второй браслет не нужен")
	_key(KEY_G)
	_key(KEY_E)
	_tick(950)
	if not _release():
		return
	var tab:Dictionary=game.nights.bills.book.diary.front()
	_check(tab.confetti and game.panel=="night_receipt","Охрана запомнила шум")
	var held:=int(tab.damage)
	_check(game.nights.bills.debt(Account.CLUB)==held,"Один счёт")
	game._close()
	if held>0:
		story.interact("dance")
		_check(game.panel=="night_owed","Нельзя зайти с неоплаченным счётом")
		_press(0)
		_check(game.nights.bills.debt(Account.CLUB)==0 and ledger.balance("hero")==cash-300-held,"Закрыли старый счёт")
	if not _floor(4):
		return
	_check(game.panel=="night_party","Компания в малом зале")
	_press(0)
	_check(venue.active() and venue.turn.id=="cabaret","Кабаре")
	_check(venue.book.company.code=="night_maya" and venue.book.company.people.size()==3,"Свои знакомые")
	_key(KEY_E)
	_tick(1620)
	if not _release():
		return
	var club:Dictionary=game.nights.bills.book.company
	if club.is_empty():
		_check(false,"Должна ждать компания "+str(game.episodes.last))
		return
	_check(game.panel=="night_receipt" and club.next=="karaoke","Приглашение в караоке")
	var first:int=ledger.balance("hero")
	_press(0)
	_check(venue.active() and venue.turn.id=="karaoke" and venue.book.company.code=="night_maya","Дуэт")
	_check(ledger.balance("hero")==first-1750,"За компанию один раз")
	if not _release():
		return
	if not _floor(4):
		return
	_press(0)
	_check(venue.active() and ledger.balance("hero")==first-1750,"Повторный вход по приглашению без второго списания")
	_release()
	await process_frame
	print("Полночь и погоня за тортом · ",checks," проверок, ",failures," ошибок")
