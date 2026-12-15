extends RefCounted
## Read-only impressions of the existing campaign. Never call an accrual,
## document() or repair() while assembling a conversation. The court owns
## every change to the outside world after release.
const Record:=preload("record.gd")


static func _line(place:String,text:String,token:String,owner:String="") -> Dictionary:
	return {"place":place,"text":text,"token":token,"owner":owner}


static func for_yard(rep,labels:Dictionary) -> Dictionary:
	if rep==null or rep.get("book")==null or rep.get("state")==null:
		return {}
	var shared:Dictionary=rep.state
	var acts:Dictionary=rep.book.get("acts",{})
	var rows:={}
	var paid_by_friend:bool=shared.get("meal","")=="sanya_paid" or bool(shared.get("serial",{}).get("flags",{}).get("sanya_paid",false))
	if paid_by_friend:
		rows.tray=_line("Закусочная","Санёк за твой обед уже платил. Значит, сегодня ты разносишь, а он ест?","bill","sanya")
	elif shared.get("meal","")=="left_unpaid":
		rows.tray=_line("Закусочная","Посуду из-под твоего обеда давно вымыли, а чек до сих пор лежит у кассы. За чей счёт гулял?","bill","lida")
	elif shared.get("meal","")=="paid":
		rows.tray=_line("Закусочная","Говорят, в закусочной сам за себя заплатил. Я бы такое в газете напечатала.","bill")
	for id:String in acts:
		var entry:Dictionary=acts[id]
		if entry.get("back",false):
			continue
		var who:=str(entry.get("owner",""))
		var actor:=str(labels.get(who,Record.CONTACTS.get(who,Record.ROLES.get(who,"Знакомый"))))
		var kind:=str(entry.get("kind",""))
		var caption:=str(entry.get("caption","")).to_lower()
		if "смартфон" in caption or "телефон" in caption and kind in ["grab","goods","pawn","lease","jewel"]:
			rows.pairs=_line("Чужая вещь","И сюда уже дошла история про телефон. Это тебя за него спрашивают?","phone",who)
		match kind:
			"ride":
				if who=="sanya":
					rows.table=_line("Гараж","Так это ты у Санька машину увёл? Он до сих пор вторым ключом открывает подъезд.","car",who)
				elif not rows.has("table"):
					rows.table=_line("Гараж","«%s». Знакомое имя? В Броде спрашивают, когда ты машину вернёшь."%actor,"car",who)
			"cart","stunt":
				rows.get_or_add("pairs",_line("Рынок","Тебя в тележке с горки видали. Она хоть с рублём была?","wheel",who))
			"night","dine","pot","share":
				rows.get_or_add("tray",_line("За чужой счёт","«%s» — на кого счёт оставил? За чужой стол и здесь бесплатно не сядешь."%actor,"bill",who))
			"family":
				rows.post=_line("Дом","На материнское письмо марка не нужна. Ей ты сам когда в последний раз писал?","home","valentina")
			"resist":
				if id=="court/record":
					rows.get_or_add("gate",_line("Суд","В этой папке твоя судимость. Срок отбудешь, запись останется.","file","officer_lavrin"))
			"inform":
				rows.get_or_add("gate",_line("Старое дело","Твой почерк я уже встречала. Снова перечислять знакомых будем?","file",who))
			"stall","alarm","goods","grab":
				rows.get_or_add("post",_line("Торговый центр","С рынка пишут про чужой товар. Прежде чем просить прощения, вспомни, кому должен.","bill",who))
	var credit={}
	if rep.get("ledger")!=null and rep.ledger.get("credit")!=null and rep.ledger.credit.has_method("cash_score"):
		credit=rep.ledger.credit.cash_score(int(shared.get("minute",0)))
	if int(credit.get("overdue",0))>0:
		rows.gate=_line("Кредитная история","Твой рейтинг %d. Видишь эту просрочку? Дни здесь тоже посчитают."%int(credit.score),"file")
	if int(credit.get("liability",0))>0:
		rows.beat=_line("Долги в телефоне","В телефоне на %d ₽ долгов, а ты на концерт? Тогда у нас сегодня платный вход."%int(credit.liability),"phone")
	for debt:Dictionary in shared.get("contracts",{}).values():
		if debt.get("borrower","")!="hero" or debt.get("closed","")!="":
			continue
		var product:=str(debt.get("product",debt.get("item",debt.get("purpose","")))).to_lower()
		var cash:=int(debt.get("principal",0))+int(debt.get("interest",0))
		if cash>0 and ("телефон" in product or "смартфон" in product or "phone" in product):
			rows.pairs=_line("Телефон","За телефон ещё %d ₽ отдавать. Звонилка стоит столько же, сколько я за полгода получу."%cash,"phone")
		if debt.get("lender","")=="valentina":
			rows.post=_line("Дом","Долг матери в одном письме не вернёшь. Хотя бы напиши ей, что помнишь.","home","valentina")
	if shared.get("serial",{}).get("flags",{}).get("ride_for_mother",false):
		rows.post=_line("Причал","И это ты маму на катере хотел прокатить? Напиши ей хоть одну хорошую новость.","home","valentina")
	return rows

