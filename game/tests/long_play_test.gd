extends SceneTree
const Ledger:=preload("res://sim/ledger.gd")
const Tickets:=preload("res://sim/venues.gd")
const Top:=preload("res://tests/venues_test.gd")
var errors:=0


func check(ok:bool,message:String) -> void:
	if not ok:
		errors+=1
		push_error(message)


func _initialize() -> void:
	var state:={"minute":643,"cash":5000,"card":95000}
	var wallet:=Ledger.new(state)
	var loan:=wallet.issue("lida","hero","tab",507,643,{"site":"lida"})
	var money:=wallet.balance("hero")
	for i in 12000:
		check(wallet.transfer("hero","rita",7,"tea"),"Expense")
		check(wallet.transfer("rita","hero",7,"refund"),"Refund")
		if i==1300:
			state=JSON.parse_string(JSON.stringify(state))
			wallet=Ledger.new(state)
	var summary:Dictionary=state.statement_archive
	check(wallet.balance("hero")==money and wallet.amount_due(loan,643)==507,"Refunds never clear active loans")
	check(state.transfers.size()==Ledger.STATEMENT and wallet.receipt()==24000,"Bounded statement, serial stays accurate")
	check(summary.income==summary.spent and summary.rita==0,"Archived transactions net to zero")
	check(int(summary.count)==24000-Ledger.STATEMENT,"No duplicated entries after load")
	check(int(state.transfers.front().id)==int(summary.count)+1,"Archive and first line are contiguous")
	var trade:=Tickets.new(state,Top.CATALOG)
	var t:=1150
	var expect:=int(trade.quote("club","show",t).price)
	var key:=trade.buy("club","show",expect,t)
	check(not key.is_empty() and not trade.collect(key,t+6).is_empty(),"Locker order")
	trade.data.activities={"club":{"locker_ticket":key}}
	var hold:=trade.buy("club","show",expect,t)
	var first:=""
	for i in range(1,2501):
		var minute:=i*1440+t
		var price:=int(trade.quote("club","show",minute).price)
		var order:=trade.buy("club","show",price,minute)
		check(not order.is_empty(),"Order")
		if i==1:
			first=order
		check(not trade.collect(order,minute+4).is_empty(),"Service")
		check(wallet.transfer("club","hero",price,"refund"),"Balance")
		if i==80:
			state=JSON.parse_string(JSON.stringify(state))
			wallet=Ledger.new(state)
			trade=Tickets.new(state,Top.CATALOG)
	check(trade.data.orders.has(key),"Key preserved")
	check(not trade.collect(hold,t+5000).is_empty(),"Old ticket preserved")
	check(trade.collect(first,t+9000).is_empty(),"Old payout does not recur")
	check(trade.data.orders.size()<128 and trade.data.quotes.size()<=512 and trade.data.memo.club.size()<=16,"Bounded orders")
	check(int(trade.quote("club","show",t).price)==expect,"Recomputed old quotes")
	var kb:=JSON.stringify(state).to_utf8_buffer().size()/1024.
	check(kb<225.,"Save size %f"%kb)
	print("Игра без финала · 24 000 переводов, 2500 смен, осталось %d квитанций и %d билетов · %.1f КиБ · ошибок %d"%[state.transfers.size(),trade.data.orders.size(),kb,errors])
	quit(int(errors>0))
