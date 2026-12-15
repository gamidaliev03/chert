extends "res://tests/serial_test.gd"

# Compare each live physical choice with the legacy menu and its stamp.
# Also cover narrow branches that require a particular old-save inventory.
const Plan:=preload("res://core/passage/plan.gd")
const Supply:=Plan.Supplies
var pages:=0
var actions:={}
var active:={}
var transactions:=0


func _initialize() -> void:
	for id: String in ["together","alone","surprise","picnic","skim"]:
		_test_ending(id)
	_test_old_contract()
	_test_pay_for_everyone()
	_other_saves()
	_spending()
	for key:String in Plan.CARDS:
		check(actions.has(key),"Нет условия для "+key)
	check(active.size()==Plan.CARDS.size(),"Каждое решение применено через rules.act")
	print("Катер · %d наборов · %d доступных действий · %d разных совершённых · %d чеков" % [pages,actions.size(),active.size(),transactions])
	quit(failures)


func play(run: Serial, verb: String) -> void:
	_compare(run)
	active[verb]=true
	super.play(run,verb)


func _compare(run:Serial) -> void:
	var menu:=run.menu()
	var plan:=Plan.get_plan({"rules":run},menu)
	check(not plan.is_empty() and plan.choices.size()==menu.rows.size(),"Совпадение строк "+run.stamp())
	if plan.is_empty():
		return
	pages+=1
	for i in menu.rows.size():
		var verb:=str(menu.rows[i][0])
		var card:=plan.choices[i] as Dictionary
		check(card.verb==verb and card.explain.size()==3 and not card.explain[2].is_empty(),"Выбор "+verb)
		check(run.can_act(run.stamp(),verb),"Допустимая опция "+verb)
		if verb in Story.WITHHOLD:
			check(card.note=="+5 000 ₽" and card.tone==-1,"Видна премия "+verb)
		if verb=="pay":
			check(not card.note.is_empty(),"Сумма и источник")
		actions[verb]=true


func _other_saves() -> void:
	var own:=start(true)
	for action:String in ["promise","list","play_crane","usual"]:
		play(own,action)
	check(own.week.act("food_court","company_favor","parcel 9") and own.delivery_received(),"Квитанция")
	play(own,"fair")
	own.week.state.vehicle="crew_car"
	play(own,"my_car")
	for i in 3:
		check(own.post(i,true),"Своя машина и афиша")
	play(own,"drivers")
	play(own,"silent")
	var run:=start(true)
	city(run,true)
	for id:String in Plan.LOCATIONS:
		var branch:=restored(run.state)
		check(branch.select_route(id),"Назначение "+id)
		_compare(branch)
		if id=="flowers":
			branch.missions.state.bouquet="olya"
			play(branch,"flowers_take")
			var copy:=restored(branch.state)
			play(copy,"flowers_copy")
			play(branch,"flowers_account")
			check(copy.cash()==branch.cash()+5000,"Плата за уже купленный букет")
		elif id in ["island","garage","depot"]:
			var destination:=str(Story.ROUTES[id][2])
			var kind:=str({"island":"ferry","garage":"bus","depot":"train"}[id])
			branch.missions.transport.state.journeys.append({"passenger":"hero","to":destination,"kind":kind,"minute":branch.now()})
			if id=="island":
				# Pending, overdue personal bank debt documented at home.
				var contract:=branch.ledger.issue("bank","hero","bank",20000,branch.now()-30000,{"site":"bank"})
				branch.missions.state.lawsuit_docs.append(contract)
				var stamp:=restored(branch.state)
				var copy:=restored(branch.state)
				play(branch,"island_bank")
				play(stamp,"island_stamp")
				play(copy,"island_sale")
			elif id=="garage":
				play(branch,"garage_bus")
				play(branch,"garage_rent")
			else:
				play(branch,"depot_ride")
		else:
			for verb:String in PROVOKE[id]:
				play(branch,verb)
	for id:String in ["music","garage","fish"]:
		trip(run,id,true)
	var ally:=restored(run.state)
	ally.state.friday_promises.mother="dodge"
	play(ally,"delegate")
	run.state.friday_promises={"mother":"help"}
	play(run,"front")
	play(run,"escort")
	for i in 14:
		if run.data.phase!="reckoning":
			break
		play(run,str(run.menu().rows[0][0]))
	check(run.data.phase=="cashier","На причале")
	check(run.campaign.apply("dock_payment","passenger_fund") and run.campaign.apply("dock_payment","passenger_fund"),"Бронь из старого прохождения")
	play(run,"seat")


func _spending() -> void:
	var frame:=start(true)
	for mask in 64:
		var run:=restored(frame.state)
		var before:=run.cash()
		var tally:=0
		for j in Supply.PRODUCTS.size():
			if (mask&(1<<j))==0:
				continue
			var id:=str(Supply.PRODUCTS.keys()[j])
			var cost:=int(Supply.PRODUCTS[id][1])
			var key:=run.stamp()
			var afford:=run.cash()>=cost
			check(Supply.order(run,key,id)==afford,"Проверка средств "+id)
			if afford:
				transactions+=1
				tally+=cost
				check(not Supply.order(run,key,id) and not Supply.order(run,run.stamp(),id),"Оплата только раз "+id)
		run=restored(run.state)
		check(Supply.total(run)==tally and run.cash()==before-tally and run.fund()==0,"Кошелёк "+str(mask))
		check(run.data.history.is_empty() and run.data.phase=="invite","Покупки не пишут главы")
		check(not Supply.order(run,run.stamp(),"fake"),"Нет чужого товара")
