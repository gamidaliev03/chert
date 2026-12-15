extends SceneTree

const Venues:=preload("res://sim/venues.gd")
const Infamy:=preload("res://sim/infamy.gd")
const Credit:=preload("res://sim/credit.gd")
const CATALOG:=[
	{"id":"club", "settlement":"brod", "name":"Полночь", "open":"18:00", "close":"04:00", "staff":["olya","rita"],
	"menu":[{"id":"entry","name":"Вход","price":5400,"minutes":4}]},
	{"id":"bar", "settlement":"brod", "name":"Две кружки", "open":"18:00", "close":"04:00", "staff":["lida"],
	"menu":[{"id":"entry","name":"Стол","price":1900,"minutes":1}]},
]

func _initialize() -> void:
	var state:={"minute":1180}
	var trade:=Venues.new(state,CATALOG)
	var ledger=trade.ledger
	var rep:=Infamy.new(state)
	assert(ledger.balance("hero")==100000 and ledger.credit.report(1180).score==580)
	var first:=trade.buy("club","entry",5400,1180,true,true)
	assert(first!="" and ledger.balance("hero")==100000)
	var doc:Dictionary=ledger.credit.document()
	assert(doc.name=="Полночь" and not ledger.credit.can_apply(1181,"mfo").is_empty())
	assert(ledger.issue("mfo","hero","mfo",3000,1181)=="")
	assert(ledger.issue("bank","valentina","bank",20000,1181,{"guarantor":"hero","consent":true})=="")
	assert(trade.buy("club","entry",5400,1181)=="" and trade.buy("bar","entry",1900,1181,true,true)=="")
	assert(trade.collect(first,1183).is_empty() and trade.collect(first,1184).contract==doc.contract and trade.collect(first,1184).is_empty())
	assert(trade.buy("bar","entry",1900,1186,false,false,"hero")=="")
	assert(trade.buy("bar","entry",1900,1186,false,false,"unknown")=="")
	assert(ledger.repay(doc.contract,"hero",5399,1187)==5399 and ledger.credit.document().size()>0)
	state=JSON.parse_string(JSON.stringify(state))
	assert(Credit.valid(state.credit_book))
	trade=Venues.new(state,CATALOG)
	ledger=trade.ledger
	assert(ledger.credit.document().contract==doc.contract)
	assert(ledger.repay(doc.contract,"hero",5400,1188)==1 and ledger.repay(doc.contract,"hero",5400,1189)==0)
	assert(ledger.credit.document().is_empty() and ledger.credit.history("club").last=="settled" and ledger.credit.report(1189).score>580)
	assert(ledger.credit.can_apply(1189,"bank",true)=="" and ledger.credit.history("club").spent==5400)
	assert(ledger.credit.unpaid("club").is_empty() and ledger.balance("hero")==94600)
	var friend:=trade.buy("bar","entry",1900,1191,false,false,"timur")
	assert(friend!="" and ledger.balance("timur")==16100 and ledger.balance("hero")==94600 and ledger.balance("bar")==1900)
	var claim:Dictionary=ledger.credit.unpaid("bar")
	assert(claim.lender=="timur" and ledger.credit.obligation("timur").reaction=="refuse")
	assert(ledger.credit.obligation("lida").reaction=="neutral")
	assert(trade.buy("bar","entry",1900,1192,false,false,"timur")=="")
	assert(trade.buy("club","entry",5400,1192,false,false,"timur")=="")
	state.minute=2800
	assert(ledger.credit.obligation("timur").reaction=="confront")
	assert(ledger.credit.report(2800).overdue==1 and ledger.credit.can_apply(2800,"bank")!="")
	assert(ledger.repay(claim.id,"hero",2000,2800)==1900 and ledger.credit.obligation("timur").reaction=="warm")
	var old=ledger.credit.report(2800)
	assert(old.overdue==0 and old.missed==1 and old.timely==1 and old.score<580)
	state=JSON.parse_string(JSON.stringify(state))
	trade=Venues.new(state,CATALOG)
	ledger=trade.ledger
	rep=Infamy.new(state)
	assert(ledger.credit.report(3000).score==old.score and ledger.credit.document().is_empty())
	assert(ledger.credit.obligation("timur").reaction=="warm" and ledger.balance("timur")==18000)
	rep.book.story.zone_history={"told":["timur"]}
	assert(ledger.credit.obligation("timur").reaction=="confront" and trade.buy("club","entry",5400,2840,false,false,"timur")=="")
	assert(ledger.issue("bank","valentina","bank",20000,2801,{"guarantor":"hero","consent":true})!="")
	assert(ledger.balance("valentina")==23000 and ledger.balance("hero")==92700)
	assert(ledger.credit.report(3000).liability==23000)
	assert(not Credit.valid({"venues":{"club":{"history":42}}}))
	assert(not Credit.valid({"passport":{"site":[]}}))
	print("Вход в долг, залог и частичная оплата, один билет, друг в роли пассажира, просрочка, возврат паспорта и совместная заявка проверены после 2 загрузок. История ",old)
	quit(0)
