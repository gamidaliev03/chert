extends SceneTree
const Account:=preload("res://sim/night_account.gd")
const Standing:=preload("res://sim/infamy.gd")
const Book:=preload("res://core/nightlife/book.gd")
const Trouble:=preload("res://core/nightlife/aftermath.gd")
var failures:=0
var count:=0


func _assert(ok:bool,why:String) -> void:
	count+=1
	if not ok:
		failures+=1
		push_error(why)


func _initialize() -> void:
	var state:={"minute":1344}
	var standing:=Standing.new(state)
	var account:=Account.new(standing)
	var ledger:=standing.ledger
	var bank:="kunis_night_mednyy_krug"
	account.stamp(1344)
	_assert(account.badge(1520) and not account.badge(1800),"Один браслет до утра")
	var o:=account.options(bank,"bereg","casino","bereg.169")
	var n:=int(account.book.turn)
	o.on_money=account.post.bind(n)
	var book:=Book.new(o)
	var original:=book.balance
	var house:=book.bank
	_assert(not account.post(100,"club",n),"Вне казино нет выплат")
	_assert(not account.post(-original-1,"poker",n),"Нет отрицательных рублей")
	_assert(not account.post(1,"slots",n+1),"Чужой чек")
	for delta:int in [-320,-240,110,2100,-80]:
		_assert(book.pay(delta,"poker"),"Казино провело запись")
		_assert(book.balance==ledger.balance("hero"),"Фактические деньги")
		_assert(book.bank+book.balance==original+house,"Баланс кассы и героя")
	book.record("poker","won",88,"cards","Расчёт",11)
	var check:=book.receipt("poker")
	var paid:=account.settle(check,n)
	_assert(paid.change==1570 and ledger.balance("hero")==original+1570,"Расчёт однократный")
	_assert(account.settle(check,n).is_empty() and not account.post(1,"poker",n),"Повторная выплата исключена")
	var now:Dictionary=JSON.parse_string(JSON.stringify(state))
	standing=Standing.new(now)
	account=Account.new(standing)
	ledger=standing.ledger
	o=account.options(bank,"bereg","casino","bereg.169")
	_assert(o.highest==88 and o.visits==1 and o.bank==house-1570,"Касса после загрузки")
	n=int(account.book.turn)
	book=Book.new(o)
	book.record("roulette","lost",13,"cards","Тихая игра",8)
	var incident:=Trouble.blank()
	incident.merge({"started":true,"guard":true,"broken":2,"witnesses":["bereg.155"],"items":[{"price":80},{"price":115}],"damage":195},true)
	book.disturbance=incident
	check=book.receipt("roulette")
	var tally:=account.settle(check,n)
	_assert(tally.damage==195 and account.debt(bank)==195 and account.debt(Account.CLUB)==0,"След помнит только эта касса")
	var event:Dictionary=standing.book.acts.get("night-floor/"+str(n),{})
	_assert(event.seen.has("bereg.155") and event.seen.has("bereg.169"),"Очевидцы")
	_assert(not account.settle(check,n) and account.debt(bank)==195,"Нет повторного счёта")
	_assert(account.settle_one(tally.bill)==195 and account.settle_one(tally.bill)==0,"Можно закрыть ровно раз")
	_assert(ledger.balance("hero")==original+1375 and account.debt(bank)==0,"После расчёта можно в зал")
	for i in 40:
		o=account.options(Account.CLUB,"brod","club","olya")
		n=int(account.book.turn)
		book=Book.new(o)
		book.record("club","played",i,"music","Снова",3)
		account.settle(book.receipt("club"),n)
	_assert(account.book.diary.size()==16 and account.book.ranks.size()==2,"История ограничена")
	_assert(Standing.valid(standing.book),"Сохранение принимается")
	print("Nightlife accounts ",count," checks, ",failures," failures")
	quit(failures)
