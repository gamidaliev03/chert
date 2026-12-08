extends SceneTree

const Accounts := preload("res://sim/mall_accounts.gd")
const People := preload("res://sim/population.gd")
const Phone := preload("res://sim/phone_calls.gd")
var failed := 0

func _initialize() -> void:
	var data := {"minute":600}
	var model := Accounts.new(data,People.new(data))
	var cash := model.ledger.balance("hero")
	var restored_goods := model.take("brod","bread",600)
	check(model.return_item(restored_goods,601) and not model.return_item(restored_goods,602),"Returning an item restores exactly one unit")
	for town: String in Accounts.TOWNS:
		check(model.open(town,720) and not model.open(town,180),"Regional opening hours "+town)
		var first := model.take(town,"cap",720)
		var item: Dictionary = model.book.items[first]
		check(model.checkout(town,721) and not model.checkout(town,721),"One checkout "+town)
		cash -= int(item.price)
		var offer := model.offer(first)
		check(offer>0 and model.sell(town,first,722) and not model.sell(town,first,722),"One secondary sale "+town)
		cash+=offer
		var unpaid := model.take(town,"bread",724)
		check(model.leave(town,town+".192",725) and not model.leave(town,town+".192",725),"Exit witnessed once")
		check(model.consume(unpaid,726) and not model.consume(unpaid,726),"One use")
		var bottle := model.take(town,"water",730)
		check(model.defer_payment(town,town+".192",730)=="refused","Same cashier refuses after walkout")
		check(model.reputation.site_status(town,"mall_"+town)=="red","Door red from actual refusal")
		check(model.checkout(town,731),"Paid service after refusal")
		cash-=int(model.book.items[bottle].price)
	check(model.ledger.balance("hero")==cash,"Conserved cash")
	data=JSON.parse_string(JSON.stringify(data))
	model=Accounts.new(data,People.new(data))
	check(model.reputation.site_status("brod","mall_brod")=="red","Remembered across JSON")
	for suffix: String in [".191",".193",".194"]:
		var id: String="brod"+suffix
		check(model.know("brod",id,780) and not model.know("brod",id,780),"Stable introduction")
		check(model.send("brod",id,"shift" if suffix==".191" else "parcel",780),"Send separate partner")
		check(not model.settle(id,"share",781),"Cannot settle en route")
	model.advance(792)
	var fair_cash := model.ledger.balance("brod.191")
	check(model.settle("brod.191","share",792) and model.ledger.balance("brod.191")==fair_cash+280,"Joint wages")
	check(model.settle("brod.193","keep",792) and model.book.crews["brod.193"].trust<0,"Particular betrayed partner")
	check(model.settle("brod.194","report",793) and model.book.jobs["brod.194"].statement.named=="brod.194","Named testimony")
	check(not model.settle("brod.193","keep",795),"No repeated wage")
	var fresh := {}
	var other := Accounts.new(fresh,People.new(fresh))
	other.take("yar","bread",840)
	var contract := other.defer_payment("yar","yar.192",840)
	var phone := Phone.new(fresh)
	phone.advance(841)
	check(fresh.contracts.has(contract) and phone.registry()[0].meeting=="mall_yar","Tab records actual address")
	print("MALL_ACCOUNTS failures ",failed)
	quit(failed)

func check(ok: bool, title: String) -> void:
	if not ok:
		failed+=1
		push_error(title)
