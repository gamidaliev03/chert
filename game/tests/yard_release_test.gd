extends "res://tests/serial_play_test.gd"

## Both systems of justice have to hand the same player back to the city.
## A reload after the signature cannot mint a second pardon or skill point.
const Incidents:=preload("res://sim/incidents.gd")
const Release:=preload("res://sim/after_yard.gd")


func _tap(code:int) -> void:
	var key:=InputEventKey.new()
	key.physical_keycode=code
	key.pressed=true
	game.episodes.input(key)
	key.pressed=false
	game.episodes.input(key)


func _sign() -> void:
	var host=game.episodes.host
	_check(game.mode=="zone" and game.episodes.key=="zone" and host.active(),"Двор открыт из суда")
	if not host:
		return
	_tap(KEY_ENTER)
	_tap(KEY_M)
	for _j in 15:
		if host.chapter.selection()=="go_gate":
			break
		_tap(KEY_DOWN)
	_tap(KEY_E)
	for _n in 655:
		if host.chapter.mode!="walk":
			break
		game.episodes.step(1./60.)
	_check(host.chapter.mode=="talk","Артём дошёл до ворот")
	_tap(KEY_DOWN)
	_tap(KEY_E)
	_tap(KEY_DOWN)
	_tap(KEY_E)
	_tap(KEY_E)
	_check(host.chapter.mode=="stamp","Бланк объяснения")
	for _n in 560:
		if host.chapter.mode!="stamp":
			break
		game.episodes.step(1./60.)
		var press=host.chapter.action
		if host.chapter.mode=="stamp" and press.press<=.0 and absf(press.stamp_spot-press.stamp_x)<.143:
			_tap(KEY_SPACE)
	_check(host.chapter.page=="sign","Подпись потребовала подтверждения")
	_tap(KEY_DOWN)
	_tap(KEY_E)
	_tap(KEY_E)
	game.episodes.step(.1)
	_tap(KEY_E)
	_tap(KEY_E)
	game.episodes.step(.02)


func _run_episode() -> void:
	game._close()
	game.road._bind()
	var rep=game.infamy
	var paper=rep.ledger.credit
	var law=game.road.state
	var start:=int(story.absolute_minute)
	law.hit("timur",13.,["sanya","rita"],"cherry",game.player.position,.0)
	game.road._convict(true)
	game.road._judgment(4.)
	if game.episodes.active():
		_sign()
	_check(game.mode=="play" and not game.episodes.active() and not game.road.live(),"Возврат из колонии")
	var history:Dictionary=rep.book.story.get("zone_history",{})
	_check(history.get("times",0)==1 and not history.authority and history.told.has("sanya"),"Названные знакомые запомнили донос")
	_check(paper.obligation("sanya").reaction=="confront","Имя попало к пассажиру")
	_check(not rep.book.story.has("zone_session"),"После освобождения нет второй зоны")
	if law.data.log.is_empty():
		_check(false,"Закрытое дело в журнале инспектора")
		return
	var card:Dictionary=law.data.log.front()
	var result:Dictionary=game.episodes.last
	var points:=int(rep.book.currency)
	_check(card.told.has("rita") and card.credit>0 and card.served>0,"Результат в деле")
	_check(int(story.absolute_minute)==start+int(card.served) and int(card.served)+int(card.credit)==int(card.sentence),"Часы с учётом подписи")
	_check(not Release.settle(rep,card.key,result,card.served) and int(rep.book.currency)==points,"Нельзя выплатить дважды")
	_check(game.slot.checkpoint.dinner.infamy.story.zone_history.told.has("sanya"),"Запись попала в слот")
	await process_frame
	await process_frame
	_old_case()
	if game.episodes.active():
		_sign()
	var trial=story.conflict.incidents
	_check(trial.data.prison.is_empty() and not game.episodes.active() and int(history.times)==2,"Тот же двор из старой игры")
	_check(history.told.has("lida") and not history.told.has(Incidents.DISPATCH),"В списке свидетели, без диспетчера")
	_check(story.room=="custody" and story.rooms._custody_gate.position.x>1.0,"Открыт выход в город")
	_check(game.slot.checkpoint.dinner.incidents.prison.is_empty(),"Срок не возвращается при загрузке")
	_check(game.get_viewport().get_camera_3d()==game.camera,"Камера возвратилась в город")
	_check(int(history.times)==2 and int(history.total)>0,"Карта сроков")
	var apology:={"outcome":"won","title":"Авторитет двора","amends":"olya","allies":["zone_mitya"],
		"remembered":["olya"],"authority":true,"respect":8,"keepsake":"Вторая ложка"}
	rep.act("town/olya","cart","olya","Зацепил по дороге",[])
	_check(Release.settle(rep,"street/letter",apology,1440),"Письмо домой")
	_check(paper.obligation("olya").reaction=="warm" and paper.obligation("sanya").reaction=="confront","Прощение не стирает чужие воспоминания")
	_check(history.authority and history.allies.has("zone_mitya") and rep.book.souvenirs.has("second_spoon"),"Двор помнит друзей и приз")
	print("Два приговора · сыграно до ворот · независимые дела · досрочный выход, свидетели, письмо, подарок")


func _old_case() -> void:
	var minute:=int(story.absolute_minute)
	for n in 64:
		var m:=Incidents.new({"population_seed":89})
		var id:="sentence-%d"%n
		m.fall_unconscious("guest",id,10,minute-310)
		var event:=m.finish_fatal("guest",id,[{"id":"lida","identity":"hero"}],{"site":"club"},minute-309)
		m.file_statement(event.id,"lida",minute-271)
		m.identify(event.id,"officer","hero",minute-245)
		m.begin_detention(event.id,"officer","hero",minute-120)
		m.advance(minute,20)
		if m.data.prison.is_empty():
			continue
		game.dinner.state.incidents=m.data
		story.conflict.incidents.data=m.data
		story.room="custody"
		story.rooms.custody_released(false)
		game.player.position=story.rooms.point("custody","gate")
		story.conflict.show_prison_result()
		_check(game.episodes.active() and game.episodes.host.chapter.book.card.case.begins_with("street/"),"Приговор из старой игры")
		return
	_check(false,"Дело суда")

