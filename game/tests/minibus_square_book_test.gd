extends SceneTree
const Fare:=preload("res://sim/minibus/fare.gd")
const Ticket:=Fare.Postcard
var errors:=0
var checks:=0
var unique:={}
var kinds:={}
var scores:=0
var legacy:=0
var restored:=0
var renewed:=0
var unpaid:=0


func _ok(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors+=1
		if errors<14:
			push_error(label)


func _drive(book:Fare,n:int)->void:
	var firm:=book.rep
	var minute:=firm.now()
	var seats:=book.plan("brod","brod" if n%3 else "bereg","23",17+n%6)
	_ok(seats.size()>0,"Есть попутчики")
	if seats.is_empty():
		return
	var party:=Fare.Party.new(seats,book.people.people)
	var expected:=0
	match n%8:
		0,1,2,3,4:
			expected=n%8
			for i in expected+1:
				party.assist(i,90)
		5,6:
			for i in 5:
				party.assist(i,98)
			expected=n%4
			party.present(expected)
		7:
			for i in 5:
				if party.people[i].reaction=="fight":
					expected=i
					party.admit(i)
					party.notice(i)
					party.keep()
					party.fight="won"
					break
	var fee:=party.result("arrived")
	var receipt:=book.settle(fee)
	if receipt.is_empty() or book.history.invitation.is_empty():
		_ok(false,"Не выдана открытка "+str(n))
		return
	var h:=book.history
	var until:=Ticket.midnight(minute+int(seats.minutes))
	var offered:Dictionary=h.invitation
	var passenger:Dictionary=party.people[expected]
	var who:String=passenger.id
	var kind:String=offered.kind
	kinds[kind]=int(kinds.get(kind,0))+1
	unique[who]=true
	_ok(offered.id==who and offered.name==passenger.name and offered.seat==expected,"Тот же человек и место")
	_ok(int(offered.until)==until,"Срок до следующей полуночи от прибытия")
	firm.state.minute=minute+int(seats.minutes)
	var profile:=Ticket.profile(h,book.people)
	_ok(profile.face==passenger.face and profile.woman==passenger.woman and profile.age==passenger.age,"Возраст и лицо "+str(passenger))
	if n%7==0:
		# These are the exact four original fields plus the old +24h time.
		h.invitation={"id":who,"kind":kind,"name":passenger.name,"to":fee.to,"until":minute+1440}
		offered=h.invitation
		legacy+=1
		var recovered:=Ticket.profile(h,book.people)
		_ok(not recovered.is_empty() and recovered.serial==h.runs and recovered.id==who,"Билет первой версии")
	if n%4==0:
		var copy:Dictionary=JSON.parse_string(JSON.stringify(h))
		_ok(Fare.valid(copy) and Ticket.live(copy).id==who and Ticket.profile(copy,book.people).serial==h.runs,"JSON кандидата")
		restored+=1
	_ok(not Ticket.renew(h,firm.now()),"Нельзя продлить заранее")
	var score:int=[408,637,713,866,900,1000][n%6]
	var stars:=Ticket.grade(score)
	var result:={"state":"won","kind":kind,"id":who,"serial":int(h.runs),"score":score,"stars":stars}
	var before:=firm.ledger.balance("hero")
	var owner:=book._purse(who)
	var jobs:=firm.ledger.balance("jobs")
	for key:String in ["id","serial","score","stars","state","kind"]:
		var invalid:=result.duplicate()
		invalid[key]={"id":"hero","serial":int(h.runs)-1,"kind":"other","score":1001,"state":"left","stars":-1}[key]
		_ok(Ticket.settle(h,firm,invalid).is_empty() and not h.invitation.is_empty(),"Несовпадение квитанции "+key)
	if n%5==0:
		firm.state.minute=offered.until
		_ok(Ticket.settle(h,firm,result).is_empty(),"Срок истёк")
		_ok(Ticket.renew(h,firm.now()) and offered.renewed==1 and offered.until==Ticket.midnight(firm.now()),"Перенос до следующей полуночи")
		renewed+=1
	var prize:=Ticket.settle(h,firm,result)
	_ok(not prize.is_empty() and h.invitation.is_empty(),"Успешная встреча")
	if prize.is_empty():
		return
	var due:=Ticket.amount(kind,stars)
	var money:=due if jobs>=due else 0
	scores+=money
	unpaid+=int(money==0)
	_ok(int(prize.paid)==money and firm.ledger.balance("hero")-before==money and jobs-firm.ledger.balance("jobs")==money,"Двойная запись выплаты")
	_ok(book._purse(who)==owner,"Кошелёк гостя не изменился")
	_ok(str(book.memory(who))==str(Ticket.RETURN[kind]),"Личное воспоминание")
	_ok(h.papers.back().from==who and h.papers.back().to=="driver_kostya","Сосед рассказал Косте")
	_ok(Fare.valid(h) and h.papers.size()<=18 and h.people.size()<=56,"Ограниченный журнал")
	var previous:Dictionary=h.square.duplicate(true)
	_ok(Ticket.settle(h,firm,result).is_empty(),"Повтор после завершения")
	h.invitation=offered
	_ok(Ticket.live(h).is_empty() and Ticket.settle(h,firm,result).is_empty() and previous==h.square,"Повтор из старой открытки")
	h.invitation={}
	if n%4==0:
		var clone:Dictionary=JSON.parse_string(JSON.stringify(h))
		_ok(Fare.valid(clone) and clone.square.paid==money and Ticket.live(clone).is_empty(),"Перенос после встречи")
		clone.square.paid=9951
		_ok(not Fare.valid(clone),"Повреждённая сумма")
		clone.square=previous
		clone.square.best="bad"
		_ok(not Fare.valid(clone),"Повреждённый рекорд")
	if money==0:
		_ok(int(prize.stars)==stars,"Звёзды при пустой кассе")


func _initialize()->void:
	var data:={"minute":1436,"population_seed":37412457}
	var residents:=Fare.Population.new(data)
	var book:=Fare.new(Fare.Rep.new(data),residents)
	_ok(Fare.valid({}),"Совместимость")
	for n in 744:
		data.minute=int(data.minute)+(n%57)*3
		_drive(book,n)
		if n%78==0:
			data=JSON.parse_string(JSON.stringify(data))
			residents=Fare.Population.new(data)
			book=Fare.new(Fare.Rep.new(data),residents)
	_ok(book.history.square.visits==744 and unpaid>0 and book.history.square.best.size()==3,"Непрерывность истории")
	print("Встречи · ",book.history.square.visits," рейсов / ",kinds,", жителей ",unique.size(),", старых ",legacy,", переносов ",restored,", продлений ",renewed,", выплачено ",scores,", без денег в кассе ",unpaid,". Проверок ",checks,", ошибок ",errors)
	quit(1 if errors>0 else 0)
