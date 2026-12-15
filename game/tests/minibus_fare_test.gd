extends SceneTree
const Fare:=preload("res://sim/minibus/fare.gd")
var errors:=0
var n:=0

func _ok(yes:bool,word:String)->void:
	n+=1
	if not yes:
		errors+=1
		push_error(word)


func _initialize()->void:
	var data:={"minute":480}
	var rep:=Fare.Rep.new(data)
	var people:=Fare.Population.new(data)
	var record:=Fare.new(rep,people)
	var locked:={"sanya":true,"galya":true,"lida":true,"timur":true}
	_ok(record.plan("brod","bereg","0",20,{"driver_kostya":true}).is_empty(),"Костя на вызове такси")
	var visited:={}
	var counted:=0
	var empty:=0
	for k in 72:
		data.minute=480+k*113
		var sheet:=record.plan("brod","bereg" if k%2==0 else "brod","23",13,locked)
		_ok(not sheet.is_empty(),"Нужен рейс "+str(data.minute))
		if sheet.is_empty():
			break
		var trip:=Fare.Party.new(sheet,people.people)
		var seats:={}
		for person:Dictionary in trip.people:
			_ok(not locked.has(person.id) and not seats.has(person.id),"Копия пассажира")
			seats[person.id]=true
			visited[person.id]=true
			_ok(not record._on_duty(person.id),"Пассажир на работе")
		_ok(seats.size()==5,"Заняты места")
		var before:=rep.ledger.balance("hero")
		var left:=trip.result("left")
		_ok(record.settle(left).is_empty() and rep.ledger.balance("hero")==before,"Отмена")
		var fare:Dictionary
		if k%4==0:
			for j in 5:
				trip.assist(j,87)
			fare=trip.result("arrived")
		else:
			var index:=k%5
			var owner:String=trip.people[index].id
			var previous:=record._purse(owner)
			trip.admit(index)
			if k%4==1:
				trip.keep()
				fare=trip.result("arrived")
			elif k%4==2:
				trip.notice(index)
				fare=trip.result("reported")
			else:
				trip.notice(index)
				trip.keep()
				trip.fight="won"
				fare=trip.result("arrived")
			var changed:=fare.duplicate(true)
			changed.attempts[0].amount+=1
			_ok(record.settle(changed).is_empty() and record._purse(owner)==previous,"Подмена суммы")
			if fare.attempts[0].amount==0:
				empty+=1
			else:
				counted+=1
		var receipt:=record.settle(fare)
		_ok(not receipt.is_empty(),"Рейс с результатом")
		_ok(rep.ledger.balance("hero")==before+fare.bonus+fare.loot,"Только одно списание")
		_ok(record.settle(fare).is_empty() and rep.ledger.balance("hero")==before+fare.bonus+fare.loot,"Нельзя повторно выдать чек")
		if k%4!=0:
			var id:String=fare.attempts[0].id
			_ok(record.history.people[id].attempted,"Воспоминание о кошельке")
			if int(fare.loot)>0:
				_ok(rep.ledger.balance(id)==record._purse(id) and record._purse(id)>=0,"Реальные деньги")
			if k%4==1:
				_ok(not receipt.trouble and fare.witnesses.is_empty(),"Без свидетелей")
			else:
				_ok(receipt.trouble and record.memory(id)!="","Запомнили по имени")
		_ok(Fare.valid(record.history),"История")
	_ok(visited.size()>12 and counted>0 and empty>0,"Меняются лица и остаток")
	var copy=JSON.parse_string(JSON.stringify(data))
	_ok(Fare.valid(copy.infamy.story.seats) and copy.infamy.story.seats.papers.size()<=18 and copy.infamy.story.seats.people.size()<=56,"Длительная игра")
	_ok(not Fare.valid({"invitation":{"id":"lida"}}),"Неполное приглашение")
	_ok(not Fare.valid({"court":[]}),"Ошибочная форма документа")
	_ok(not Fare.valid({"court":{"who":"lida","seen":[],"jail":true}}),"В журнале нет пассажира")
	_ok(Fare.valid({"court":{"who":"lida","seen":["lida","sanya"],"jail":true}}),"Настоящее заявление")
	var next:=Fare.new(Fare.Rep.new(copy),people)
	_ok(int(next.history.runs)==72,"Продолжение")
	print("Маршрутка · ",next.history.runs," поездок, ",visited.size()," жителей, ",counted," с деньгами, ",empty," пустых. Проверок ",n,", ошибок ",errors)
	quit(1 if errors else 0)
