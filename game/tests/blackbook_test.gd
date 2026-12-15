extends "res://tests/serial_play_test.gd"

func _run_episode() -> void:
	game._close()
	var fav=game.infamy
	fav.act("field/cherry","ride","sanya","Взял мою машину")
	var prior=fav.ledger.liability(fav.now())
	var key:String=fav.ledger.issue("club","hero","tab",5100,fav.now(),{"site":"club"})
	_check(fav.ledger.credit.mark_passport(key,"club","Афиша"),"Взяли паспорт")
	var journal=game.blackbook
	journal.enter()
	_check(game.mode=="blackbook","Открытие")
	_check(journal.report.passport.site=="club","В залоге")
	journal._select(1)
	journal._run()
	_check(fav.grade("wheels")==1,"Прокачали рывок")
	journal._trigger("next")
	_check(journal.notes.size()==2,"Толя за смену и клуб")
	for i in journal.notes.size():
		if journal.notes[i].id==key:
			journal._select(i)
			break
	journal._trigger("use")
	var old=int(fav.ledger.balance("hero"))
	_check(journal.confirm==key and not fav.ledger.credit.document().is_empty(),"Без списания до проверки")
	journal._trigger("exit")
	_check(journal.confirm=="" and game.mode=="blackbook","Отмена")
	journal._trigger("use")
	journal._trigger("use")
	_check(journal.confirm=="" and journal.report.passport.is_empty() and journal.notes.size()==1 and fav.ledger.liability(fav.now())==prior,"Возврат")
	_check(fav.ledger.balance("hero")==old-5100,"Платёж один")
	journal._trigger("next")
	_check(journal.people.size()>=1,"Санёк помнит")
	journal._trigger("exit")
	_check(game.mode=="play" and fav.ledger.credit.document().is_empty(),"Выход")
	if failures==0: print("Блокнот, разовый платёж, выдача паспорта и навыки проверены.")

