extends SceneTree

const Reputation:=preload("res://sim/infamy.gd")
const Ledger:=preload("res://sim/ledger.gd")
var failures:=0

func _initialize() -> void:
	var data:={"minute":480}
	var game:=Reputation.new(data)
	_ok(game.ledger.balance("hero")==100000,"Cash plus card")
	_ok(game.standing()==0 and game.licensed()==0,"First morning")
	_ok(not game.buy("legs"),"Can't spend an empty balance")
	_ok(game.act("car/cherry","ride","sanya","Вишня",["test","test","hero"]),"First drive")
	_ok(not game.act("car/cherry","ride","sanya","Вишня"),"Repeated drive")
	_ok(game.standing()<=-6 and game.licensed()==1,"Infamy up")
	_ok(game.buy("wheels") and not game.buy("wheels"),"First upgrade")
	_ok(game.price("wheels")==8 and game.book.currency==2,"Balance")
	_ok(game.crash("cherry","sanya",0,40)==15910,"One big dent")
	var car:=game.car("cherry")
	_ok(car.cost==15910 and game.liability()==15910 and game.garage_bill("cherry")==15910,"One bill")
	var id:String=car.bill
	_ok(data.contracts[id].due==595,"Actual clock deadline")
	_ok(game.crash("cherry","sanya",40,40)==0 and game.liability()==15910,"No phantom charges")
	_ok(game.crash("cherry","sanya",40,58)==6732 and data.contracts.size()==1 and car.bill==id,"Same receipt")
	_ok(game.garage_bill("cherry")==22642 and data.contracts[id].due==595,"New dent doesn't buy time")
	_ok(game.chase_due(594).is_empty() and game.chase_due(595).id==id,"Collectors after grace")
	_ok(game.ledger.repay(id,"hero",5000,595)==5000 and not game.chase_due(595).is_empty(),"Partial payment")
	var restored:Dictionary=JSON.parse_string(JSON.stringify(data))
	game=Reputation.new(restored)
	_ok(Reputation.valid(game.book) and game.claims().has("sanya") and game.liability()==17642,"State round trip")
	_ok(game.ledger.repay(id,"hero",99999,598)==17642 and game.garage_bill("cherry")==0,"Settled")
	_ok(game.chase_due(599).is_empty() and game.ledger.balance("hero")==77358,"Bank balance")
	game.repair("car/cherry")
	game.repair("scratch/cherry")
	_ok(game.grade("wheels")==1 and game.licensed()>=1,"Keep learned skill")
	for k in 35:
		game.act("crowd/"+str(k),"pass","neighbor"+str(k),"Не заплатил")
	_ok(game.tier()==6,"Cap")
	for key:String in Reputation.SKILLS:
		while game.grade(key)<3:
			if not game.buy(key):
				_ok(false,"Budget "+key)
				break
		_ok(not game.buy(key),"Skill cap")
	_ok(game.book.currency>=0 and not game.buy("xx") and game.bonus(500)==150,"No phantom skill")
	_ok(not Reputation.valid({"learned":{"basket":4}}),"Respect limits")
	print("Кузов 40% 15 910 ₽, второй удар +6 732 ₽. Четыре ветки по три ранга. Ошибок ",failures)
	quit(failures)

func _ok(value:bool,case:String) -> void:
	if not value:
		failures+=1
		push_error(case)
