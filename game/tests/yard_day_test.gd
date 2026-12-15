extends SceneTree
const Rep:=preload("res://sim/infamy.gd")
const Day:=preload("res://sim/yard_day.gd")
var rep:Rep
var daily:Day
var count:=0
var errors:=0

func check(ok:bool,text:String) -> void:
	count+=1
	if not ok:
		errors+=1
		push_error(text)


func play(key:String,harm:bool) -> Dictionary:
	check(daily.choose(key),"Select "+key)
	var q:=daily.running()
	var where:=Vector3(1.,0,160.)
	match key:
		"pass":
			check(daily.contact("bump","timur",where,"brod").is_empty(),"No reward on contact without play")
			daily.contact("catch","sanya",where,"brod")
			check(q.phase==1,"Fruit caught")
			return daily.contact("bump" if harm else "catch","sanya",where,"brod",["rita","rita","sanya","hero"])
		"horn":
			var car:={"car":"cherry","home":not harm}
			check(daily.contact("horn","sanya",Vector3.ZERO,"brod",[],car).is_empty(),"Not at a stop")
			var a:Vector3=Day.STOPS[int(q.first)]
			var b:Vector3=Day.STOPS[int(q.other)]
			daily.contact("horn","sanya",a,"brod",[],car)
			check(q.phase==1 and daily.contact("horn","sanya",a,"brod",[],car).is_empty(),"Different places")
			daily.contact("horn","sanya",b,"brod",[],car)
			check(q.phase==2,"Two horns")
			check(daily.contact("park","olya",b,"brod",[],{"car":"plum"}).is_empty(),"No substitute at the parking bay")
			if harm:
				check(daily.contact("park","sanya",Vector3.ZERO,"brod",[],car).is_empty(),"May return to destination after a stop")
			return daily.contact("park","sanya",b,"brod",[],car)
		"air":
			check(daily.contact("trick","",Day.STOPS[0],"brod").is_empty(),"Wrong district")
			daily.contact("trick","",Day.STOPS[1],"boulevard")
			check(q.phase==1,"Club performance")
			return daily.contact("trick","",Day.STOPS[2 if harm else 0],"market" if harm else "brod",["brod.073"])
		"wake":
			var visits:={"knocks":1,"house":"sad/12","people":{"lida":"Лида"}}
			daily.contact("knocks","lida",where,"brod",[],visits)
			check(q.phase==0 and q.bells==1,"One ring")
			daily.choose("wake")
			check(daily.contact("horn","",where,"brod").is_empty(),"Parked activity")
			daily.choose("wake")
			check(daily.contact("knocks","lida",where,"brod",[],visits).is_empty(),"Same door not counted twice")
			visits.knocks=2
			visits.people={"timur":"Тимур","olya":"Оля"}
			daily.contact("knocks","lida",where,"brod",[],visits)
			check(q.phase==1 and q.bells==3,"Other doors after suspension")
			visits.tasks=1
			if harm:
				check(daily.contact("horn","",Vector3.ZERO,"brod").is_empty(),"Must be by the house")
			return daily.contact("horn" if harm else "knocks","lida",where,"brod",[],visits)
	return {}


func _initialize() -> void:
	rep=Rep.new({"minute":480})
	daily=Day.new(rep)
	check(not daily.choose("unknown"),"Only real tasks")
	check(Day.valid(daily.logbook),"Fresh")
	for day in 35:
		rep.state.minute=480+1440*day
		for key:String in Day.KINDS:
			var harm:=day%2==1
			var cash:=rep.ledger.balance("hero")
			var rank:=rep.standing()
			var result:=play(key,harm)
			check(result.get("complete",false),"Complete "+key)
			if result.is_empty():
				continue
			check(not daily.choose(key) and daily.running().is_empty(),"No farming")
			check(result.entry.bad==harm,"Correct outcome")
			if harm:
				check(rep.standing()<rank and cash==rep.ledger.balance("hero"),"Infamy only")
				if key=="pass":
					check(result.entry.seen==["rita"],"Independent source")
			else:
				check(rep.standing()==rank and cash+int(Day.DEF[key][5])==rep.ledger.balance("hero"),"Paid once")
			check(Day.valid(daily.logbook) and Rep.valid(rep.book),"Save for day %d"%day)
		var saved:Dictionary=JSON.parse_string(JSON.stringify(rep.state))
		rep=Rep.new(saved)
		daily=Day.new(rep)
		check(Day.valid(daily.logbook) and daily.done("wake"),"No repeat after load")
	check(rep.book.acts.size()==4 and daily.logbook.items.size()==16,"Bounded days")
	check(int(daily.logbook.count)==140 and int(daily.logbook.repeats)==64,"Lifetime marks survive")
	check(not Day.valid({"active":"horn"}),"Invalid save")
	check(not Day.valid({"items":[42]}),"Corrupt news")
	print("Двор · 35 игровых дней, 140 смен, %d проверок · %d ошибок"%[count,errors])
	quit(int(errors>0))
